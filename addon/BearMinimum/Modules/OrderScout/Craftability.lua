-- OrderScout adapter for the shared BearMinimum.CraftDatabase resolver.
-- The local implementation remains only as a compatibility fallback.
-- No lead detection, reply generation, or UI behavior is changed here.

local UNKNOWN = "Unknown"
local Trim = BearMinimum.Trim

function COS_SanitizeOutgoingChatText(text)
    text = tostring(text or "")
    if text == "" then
        return ""
    end

    -- Convert normal WoW links to their visible label, then remove
    -- texture/atlas escapes that SendChatMessage cannot send safely.
    text = text:gsub("|c%x%x%x%x%x%x%x%x|H.-|h(.-)|h|r", "%1")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("%s+%]", "]")
    text = text:gsub("%[%s+", "[")
    text = text:gsub("%s+", " ")
    text = text:gsub("|", "")

    return Trim(text)
end

local StripOutgoingChatEscapes = COS_SanitizeOutgoingChatText


local SAFE_OUTGOING_WHISPER_CHUNK_LENGTH = 230
local SAFE_OUTGOING_WHISPER_LABELLED_CHUNK_LENGTH = 208
local SAFE_OUTGOING_WHISPER_PART_DELAY_SECONDS = 1.15

local function COS_FindOutgoingChunkSplitPoint(text, maxLength)
    text = tostring(text or "")
    maxLength = tonumber(maxLength) or SAFE_OUTGOING_WHISPER_LABELLED_CHUNK_LENGTH
    if #text <= maxLength then
        return #text
    end

    local searchLimit = math.max(1, math.min(#text, maxLength))
    local preferred = nil

    local delimiterPatterns = { ";%s+", "%.%s+", ",%s+", "%s+" }
    for _, pattern in ipairs(delimiterPatterns) do
        local startAt = 1
        while true do
            local foundStart, foundEnd = text:find(pattern, startAt)
            if not foundStart or foundStart > searchLimit then
                break
            end
            preferred = foundEnd
            startAt = foundEnd + 1
        end
        if preferred and preferred >= math.floor(maxLength * 0.45) then
            return preferred
        end
    end

    return searchLimit
end

function COS_SplitOutgoingWhisperText(text, maxLength)
    text = Trim(StripOutgoingChatEscapes(text))
    maxLength = tonumber(maxLength) or SAFE_OUTGOING_WHISPER_CHUNK_LENGTH
    if text == "" then
        return {}
    end
    if #text <= maxLength then
        return { text }
    end

    local rawChunks = {}
    local working = text
    local chunkLength = math.min(maxLength, SAFE_OUTGOING_WHISPER_LABELLED_CHUNK_LENGTH)

    while working ~= "" do
        if #working <= chunkLength then
            table.insert(rawChunks, Trim(working))
            break
        end

        local splitAt = COS_FindOutgoingChunkSplitPoint(working, chunkLength)
        if splitAt < 1 then
            splitAt = chunkLength
        end

        local chunk = Trim(working:sub(1, splitAt))
        working = Trim(working:sub(splitAt + 1))
        if chunk ~= "" then
            table.insert(rawChunks, chunk)
        end
    end

    if #rawChunks <= 1 then
        return rawChunks
    end

    local labelled = {}
    for index, chunk in ipairs(rawChunks) do
        local label = "(" .. tostring(index) .. "/" .. tostring(#rawChunks) .. ") "
        local combined = label .. chunk
        if #combined <= maxLength then
            table.insert(labelled, combined)
        else
            table.insert(labelled, label .. chunk:sub(1, math.max(1, maxLength - #label)))
        end
    end

    return labelled
end

function COS_GetOutgoingWhisperChunkDelaySeconds()
    return SAFE_OUTGOING_WHISPER_PART_DELAY_SECONDS
end

local function MessageContainsItemHyperlink(message)
    message = tostring(message or "")
    return message:find("|Hitem:", 1, true) ~= nil
end


local function IsGenericItemLabel(text)
    text = Trim(StripOutgoingChatEscapes(text))
    if text == "" then
        return false
    end

    return text:match("^Item%s+%d+$") ~= nil or text:match("^%d+$") ~= nil
end

local function CleanItemDisplayLabel(text)
    local label = StripOutgoingChatEscapes(text)
    local bracketed = label:match("^%[([^%]]+)%]$")
    if bracketed and Trim(bracketed) ~= "" then
        label = Trim(bracketed)
    end

    return label
end

local function GetSnapshotItemDisplayLabel(snapshot)
    if type(snapshot) ~= "table" then
        return ""
    end

    local candidates = {
        snapshot.itemName,
        snapshot.query,
        snapshot.recipeName,
        snapshot.itemLink,
        snapshot.recipeLink,
    }

    local fallback = ""
    for _, candidate in ipairs(candidates) do
        local label = CleanItemDisplayLabel(candidate)
        if label ~= "" then
            if not IsGenericItemLabel(label) then
                return label
            end
            if fallback == "" then
                fallback = label
            end
        end
    end

    return fallback
end

local function GetCraftDatabase()
    return BearMinimum and BearMinimum.CraftDatabase or nil
end

local function GetCurrentCharacterKey()
    if CSCD_GetCurrentCharacterKey then
        return CSCD_GetCurrentCharacterKey()
    end

    local craftDB = GetCraftDatabase()
    if craftDB and craftDB.GetCurrentCharacterKey then
        return craftDB.GetCurrentCharacterKey()
    end

    return nil
end

function COS_GetOrderScoutCurrentCharacterKey()
    return GetCurrentCharacterKey()
end

local function FindStoredCrafters(itemQuery)
    if CSCD and CSCD.FindCraftersForItem then
        return CSCD.FindCraftersForItem(itemQuery)
    end

    local craftDB = GetCraftDatabase()
    if craftDB and craftDB.FindCraftersForItem then
        return craftDB.FindCraftersForItem(itemQuery)
    end

    return {}, {
        query = Trim(itemQuery),
        itemMatches = 0,
        unavailable = true,
    }
end

local function CopyTableDeep(value, depth)
    if type(value) ~= "table" then
        return value
    end

    depth = (tonumber(depth) or 0) + 1
    if depth > 4 then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = CopyTableDeep(child, depth)
    end
    return copy
end

local function CopyResult(result)
    local copy = {}

    if type(result) ~= "table" then
        return copy
    end

    for key, value in pairs(result) do
        copy[key] = value
    end

    return copy
end

local function IsCraftabilityMatchUsable(result)
    local craftDB = GetCraftDatabase()
    if craftDB and type(craftDB.IsCraftabilityMatchUsable) == "function" then
        local ok, usable = pcall(craftDB.IsCraftabilityMatchUsable, result)
        if ok then
            return usable == true
        end
    end

    return type(result) == "table"
        and result.craftable ~= false
        and result.learned ~= false
        and result.disabled ~= true
end

local function GetMaxRankMethodRank(result)
    if type(result) ~= "table" then
        return 900000
    end

    if not IsCraftabilityMatchUsable(result) then
        return 800000
    end

    local maxRank = type(result.maxRank) == "table" and result.maxRank or nil
    local method = Trim(maxRank and maxRank.method or "")
    local reason = Trim(result.maxRankReason or (maxRank and maxRank.reason) or ""):lower()
    local cost = tonumber(result.concentrationCost or (maxRank and maxRank.concentrationCost)) or 0

    if method == "no_quality" or method == "max_mats" then
        return 0
    end

    if method == "gold_star" then
        return 100000
    end

    if method == "concentration" then
        return 200000 + cost
    end

    if method == "gold_star_concentration" then
        return 300000 + cost
    end

    -- Defensive fallback for stored scans that were already evaluated but do not
    -- carry the method field through a lookup path. The human diagnostic reason
    -- is enough to keep routing from preferring a concentration crafter over a
    -- max-mats crafter.
    if result.maxRankCraftable == true then
        if reason:find("concentration", 1, true) then
            return (reason:find("gold star", 1, true) and 300000 or 200000) + cost
        end

        if reason:find("gold star", 1, true) then
            return 100000
        end

        if reason:find("max%-quality mats") or reason:find("max quality mats") or reason:find("max mats") then
            return 0
        end

        return 400000
    end

    return 800000
end

local function GetResultPriority(result, currentCharacterKey)
    if type(result) ~= "table" then
        return 900000
    end

    local priority = GetMaxRankMethodRank(result)
    if priority < 800000 then
        -- Prefer the crafter that can reach max rank with the least extra cost.
        -- Only use current-character preference as a tie-breaker after max-mats /
        -- Gold Star / concentration requirements are compared.
        if result.characterKey == currentCharacterKey then
            priority = priority + 0
        else
            priority = priority + 1000
        end
        return priority
    end

    if result.characterKey == currentCharacterKey then
        return priority + 1000
    end

    return priority + 2000
end

local function ChooseBestMatch(results, currentCharacterKey)
    local bestMatch
    local bestPriority = 900000

    for _, result in ipairs(results or {}) do
        local priority = GetResultPriority(result, currentCharacterKey)
        if not bestMatch or priority < bestPriority then
            bestMatch = result
            bestPriority = priority
        end
    end

    return bestMatch, bestPriority
end

function COS_ResolveCraftabilityForItem(itemQuery)
    itemQuery = Trim(itemQuery)

    local craftDB = GetCraftDatabase()
    if craftDB and type(craftDB.ResolveCraftabilityForItem) == "function" then
        local ok, resolution = pcall(craftDB.ResolveCraftabilityForItem, itemQuery)
        if ok and type(resolution) == "table" then
            return CopyTableDeep(resolution, 0)
        end
    end

    local currentCharacterKey = GetCurrentCharacterKey()

    local resolution = {
        query = itemQuery,
        status = "no_query",
        hasMatches = false,
        itemMatches = 0,
        crafterCount = 0,
        currentCharacterCount = 0,
        altCount = 0,
        matches = {},
        bestMatch = nil,
        bestMatchType = nil,
    }

    if itemQuery == "" then
        return resolution
    end

    local results, meta = FindStoredCrafters(itemQuery)

    resolution.status = "not_found"
    resolution.itemMatches = tonumber(meta and meta.itemMatches) or 0
    resolution.recipeNameMatches = tonumber(meta and meta.recipeNameMatches) or 0

    for _, result in ipairs(results or {}) do
        local match = CopyResult(result)
        match.isCurrentCharacter = currentCharacterKey ~= nil and match.characterKey == currentCharacterKey

        if match.isCurrentCharacter then
            resolution.currentCharacterCount = resolution.currentCharacterCount + 1
        else
            resolution.altCount = resolution.altCount + 1
        end

        table.insert(resolution.matches, match)
    end

    resolution.crafterCount = #resolution.matches
    resolution.hasMatches = resolution.crafterCount > 0

    if not resolution.hasMatches then
        return CopyTableDeep(resolution, 0)
    end

    local bestMatch, bestPriority = ChooseBestMatch(resolution.matches, currentCharacterKey)
    resolution.bestMatch = bestMatch
    resolution.bestPriority = bestPriority

    if bestMatch then
        if bestMatch.isCurrentCharacter then
            resolution.bestMatchType = "current_character"
            resolution.status = "current_character"
        else
            resolution.bestMatchType = "alt"
            resolution.status = "alt"
        end
    end

    return CopyTableDeep(resolution, 0)
end



local function NormalizeKey(text)
    return Trim(text):lower():gsub("%s+", " ")
end

local function GetCraftabilityCandidateIdentityKey(candidate)
    local query = type(candidate) == "table" and candidate.query or candidate
    query = Trim(query)
    if query == "" then
        return ""
    end

    local itemID = query:match("|Hitem:(%d+):") or query:match("item:(%d+)") or query:match("^(%d+)$")
    if itemID and tonumber(itemID) then
        return "item:" .. tostring(tonumber(itemID))
    end

    local normalizedName = NormalizeKey(CleanItemDisplayLabel(query))
    if normalizedName == "" then
        normalizedName = NormalizeKey(query)
    end

    return normalizedName ~= "" and ("name:" .. normalizedName) or ""
end

local function AddMessageItemCandidate(candidates, seen, query, source)
    query = Trim(query)
    if query == "" then
        return
    end

    local key = NormalizeKey(query)
    if seen[key] then
        return
    end

    seen[key] = true
    table.insert(candidates, {
        query = query,
        source = source or "message",
    })
end

local function GetCraftDatabaseStore()
    if CSCD_DB then
        return CSCD_DB()
    end

    local craftDB = GetCraftDatabase()
    if craftDB and craftDB.DB then
        return craftDB.DB()
    end

    return BearMinimumDB.craft and BearMinimumDB.craft.CraftDatabase or nil
end

local function AddItemLinkCandidateWithVisibleName(candidates, seen, link, source)
    link = Trim(link)
    if link == "" then
        return
    end

    AddMessageItemCandidate(candidates, seen, link, source or "item link")

    -- Localized item links keep the same itemID even when the displayed name is
    -- not the player's client language. Add an explicit itemID candidate so
    -- CraftDB matching does not depend on the visible localized name.
    local itemID = link:match("|Hitem:(%d+):") or link:match("item:(%d+)")
    if itemID and tonumber(itemID) then
        AddMessageItemCandidate(candidates, seen, "item:" .. tostring(tonumber(itemID)), "item link id")
    end

    -- Item links can be quality-/variant-specific. Two characters may know the
    -- same displayed craft while Blizzard gives the linked item a different
    -- itemID or bonus payload. Always add the visible item name as a second
    -- candidate so routing can compare every stored crafter for that craft, not
    -- just the exact linked item variant from the current sender.
    local visibleName = CleanItemDisplayLabel(link)
    if visibleName ~= "" and not IsGenericItemLabel(visibleName) then
        AddMessageItemCandidate(candidates, seen, visibleName, "item link name")
    end
end

local function ExtractLinkedItemsFromMessage(message, candidates, seen)
    message = tostring(message or "")

    for link in message:gmatch("(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r)") do
        AddItemLinkCandidateWithVisibleName(candidates, seen, link, "item link")
    end

    -- Some chat exports or copied text can lose item rarity coloring while keeping the hyperlink.
    for link in message:gmatch("(|Hitem:[^|]+|h%[[^%]]+%]|h)") do
        AddItemLinkCandidateWithVisibleName(candidates, seen, link, "item link")
    end
end

local function ExtractBracketedItemNamesFromMessage(message, candidates, seen)
    message = tostring(message or "")
    message = message:gsub("|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r", "")
    message = message:gsub("|Hitem:[^|]+|h%[[^%]]+%]|h", "")

    for name in message:gmatch("%[([^%]]+)%]") do
        AddMessageItemCandidate(candidates, seen, name, "bracketed name")
    end
end

local function ExtractIndexedItemNamesFromMessage(message, candidates, seen)
    local db = GetCraftDatabaseStore()
    if type(db) ~= "table" or type(db.itemNameIndex) ~= "table" then
        return
    end

    message = tostring(message or "")
    message = message:gsub("|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r", "")
    message = message:gsub("|Hitem:[^|]+|h%[[^%]]+%]|h", "")

    local normalizedMessage = " " .. NormalizeKey(message) .. " "
    if normalizedMessage == "  " then
        return
    end

    local found = {}

    for normalizedName, itemNameEntry in pairs(db.itemNameIndex) do
        normalizedName = NormalizeKey(normalizedName)
        if normalizedName ~= "" and #normalizedName >= 4 and normalizedMessage:find(normalizedName, 1, true) then
            local label = itemNameEntry and itemNameEntry.itemName or normalizedName
            table.insert(found, {
                normalizedName = normalizedName,
                label = label,
            })
        end
    end

    table.sort(found, function(a, b)
        if #a.normalizedName ~= #b.normalizedName then
            return #a.normalizedName > #b.normalizedName
        end

        return tostring(a.label) < tostring(b.label)
    end)

    for _, entry in ipairs(found) do
        AddMessageItemCandidate(candidates, seen, entry.label, "stored item name")
    end
end

function COS_ExtractCraftItemCandidatesFromMessage(message)
    local candidates = {}
    local seen = {}

    ExtractLinkedItemsFromMessage(message, candidates, seen)
    ExtractBracketedItemNamesFromMessage(message, candidates, seen)

    -- Exact chat links/bracketed names are already strong candidates. Avoid the
    -- full stored-item-name index scan on those common lead paths so the alert
    -- sound/icon can appear without a visible frame hitch.
    if #candidates == 0 then
        ExtractIndexedItemNamesFromMessage(message, candidates, seen)
    end

    return candidates
end

function COS_ResolveCraftabilityForMessage(message)
    local candidates = COS_ExtractCraftItemCandidatesFromMessage(message)
    local resolution = {
        message = tostring(message or ""),
        status = "no_item_candidate",
        itemCandidateCount = #candidates,
        candidates = candidates,
        itemResolutions = {},
        bestResolution = nil,
    }

    if #candidates == 0 then
        return resolution
    end

    resolution.status = "not_found"

    local resolvedCandidateKeys = {}
    for _, candidate in ipairs(candidates) do
        local identityKey = GetCraftabilityCandidateIdentityKey(candidate)
        if identityKey == "" or not resolvedCandidateKeys[identityKey] then
            if identityKey ~= "" then
                resolvedCandidateKeys[identityKey] = true
            end

            local itemResolution = COS_ResolveCraftabilityForItem(candidate.query)
            itemResolution.candidateSource = candidate.source
            table.insert(resolution.itemResolutions, itemResolution)

            if itemResolution.hasMatches and not resolution.bestResolution then
            resolution.bestResolution = itemResolution
            resolution.bestResolutionPriority = tonumber(itemResolution.bestPriority) or 900000
            resolution.status = itemResolution.status or "matched"
            elseif itemResolution.hasMatches and resolution.bestResolution then
                local currentPriority = tonumber(resolution.bestResolutionPriority or resolution.bestResolution.bestPriority) or 900000
                local newPriority = tonumber(itemResolution.bestPriority) or 900000
                if newPriority < currentPriority then
                    resolution.bestResolution = itemResolution
                    resolution.bestResolutionPriority = newPriority
                    resolution.status = itemResolution.status or "matched"
                end
            end
        end
    end

    return resolution
end

local function CopyBestMatchToSnapshot(snapshot, itemResolution)
    if type(snapshot) ~= "table" or type(itemResolution) ~= "table" then
        return
    end

    snapshot.query = itemResolution.query
    snapshot.bestMatchType = itemResolution.bestMatchType
    snapshot.crafterCount = tonumber(itemResolution.crafterCount) or 0
    snapshot.currentCharacterCount = tonumber(itemResolution.currentCharacterCount) or 0
    snapshot.altCount = tonumber(itemResolution.altCount) or 0
    snapshot.itemMatches = tonumber(itemResolution.itemMatches) or 0
    snapshot.recipeNameMatches = tonumber(itemResolution.recipeNameMatches) or 0
    snapshot.hasMatches = itemResolution.hasMatches and true or false

    local bestMatch = itemResolution.bestMatch
    if type(bestMatch) ~= "table" then
        return
    end

    snapshot.itemID = bestMatch.itemID
    snapshot.itemName = bestMatch.itemName
    snapshot.itemLink = bestMatch.itemLink
    snapshot.recipeID = bestMatch.recipeID
    snapshot.recipeName = bestMatch.recipeName
    snapshot.recipeLink = bestMatch.recipeLink
    snapshot.characterKey = bestMatch.characterKey
    snapshot.characterName = bestMatch.characterName
    snapshot.realm = bestMatch.realm
    snapshot.faction = bestMatch.faction
    snapshot.factionName = bestMatch.factionName
    snapshot.professionName = bestMatch.professionName
    snapshot.professionKey = bestMatch.professionKey
    snapshot.learned = bestMatch.learned ~= false
    snapshot.learnedKnown = bestMatch.learnedKnown == true
    snapshot.craftable = bestMatch.craftable ~= false
    snapshot.disabled = bestMatch.disabled == true
    snapshot.supportsQualities = bestMatch.supportsQualities
    snapshot.maxQuality = bestMatch.maxQuality
    snapshot.maxRankCraftable = bestMatch.maxRankCraftable == true
    snapshot.maxRankReason = bestMatch.maxRankReason
    snapshot.concentrationCost = bestMatch.concentrationCost
    snapshot.concentrationAvailable = bestMatch.concentrationAvailable
    snapshot.numAvailable = bestMatch.numAvailable
    snapshot.matchedByRecipeName = bestMatch.matchedByRecipeName == true
end

local function GetRouteItemDisplayLabel(route)
    if type(route) ~= "table" then
        return ""
    end

    local label = GetSnapshotItemDisplayLabel(route)
    if label == "" then
        label = CleanItemDisplayLabel(route.query)
    end
    if label == "" then
        label = CleanItemDisplayLabel(route.itemLink)
    end

    return label
end

local function FormatToonRealmLabel(name, realm, key)
    name = Trim(name)
    realm = Trim(realm)
    key = Trim(key)

    if (name == "" or realm == "") and key ~= "" then
        local keyRealm, keyName = key:match("^%s*(.-)%s+%-%s+(.+)%s*$")
        if keyRealm and keyName then
            if realm == "" then realm = Trim(keyRealm) end
            if name == "" then name = Trim(keyName) end
        end
    end

    if name == "" then
        name = key
    end
    if name == "" and GetCurrentCharacterKey then
        name = Trim(GetCurrentCharacterKey())
    end

    if name ~= "" and realm ~= "" and not name:find("-", 1, true) then
        return name .. "-" .. realm
    end

    return name
end

local function GetRouteToonDisplayLabel(route)
    if type(route) ~= "table" then
        return ""
    end

    local toon = FormatToonRealmLabel(route.characterName, route.realm, route.characterKey)
    if toon == "" and route.bestMatchType == "current_character" then
        local key = GetCurrentCharacterKey and Trim(GetCurrentCharacterKey()) or ""
        toon = FormatToonRealmLabel("", "", key)
    end

    return StripOutgoingChatEscapes(toon)
end

local function BuildItemRouteFromResolution(itemResolution)
    if type(itemResolution) ~= "table" then
        return nil
    end

    local route = {
        query = itemResolution.query,
        status = itemResolution.status or "unknown",
        candidateSource = itemResolution.candidateSource,
        hasMatches = itemResolution.hasMatches == true,
        bestMatchType = itemResolution.bestMatchType,
        crafterCount = tonumber(itemResolution.crafterCount) or 0,
        currentCharacterCount = tonumber(itemResolution.currentCharacterCount) or 0,
        altCount = tonumber(itemResolution.altCount) or 0,
        itemMatches = tonumber(itemResolution.itemMatches) or 0,
        recipeNameMatches = tonumber(itemResolution.recipeNameMatches) or 0,
        bestPriority = tonumber(itemResolution.bestPriority) or 900000,
    }

    CopyBestMatchToSnapshot(route, itemResolution)

    route.item = GetRouteItemDisplayLabel(route)
    route.toon = GetRouteToonDisplayLabel(route)
    route.profession = StripOutgoingChatEscapes(route.professionName)
    route.isCurrentCharacter = route.bestMatchType == "current_character"
    route.isAlt = route.bestMatchType == "alt"
    route.sendable = route.hasMatches == true and route.craftable ~= false and route.disabled ~= true and route.maxRankCraftable == true

    return route
end

local function BuildItemRoutesForResolution(resolution)
    local routes = {}
    local byItem = {}
    local order = {}

    if type(resolution) ~= "table" or type(resolution.itemResolutions) ~= "table" then
        return routes
    end

    for _, itemResolution in ipairs(resolution.itemResolutions) do
        local route = BuildItemRouteFromResolution(itemResolution)
        if type(route) == "table" and route.sendable == true then
            local itemKey = NormalizeKey(route.item ~= "" and route.item or route.query)
            if itemKey ~= "" then
                local priority = tonumber(route.bestPriority) or tonumber(itemResolution.bestPriority) or 900000
                local current = byItem[itemKey]
                if not current then
                    byItem[itemKey] = route
                    table.insert(order, itemKey)
                elseif priority < (tonumber(current.bestPriority) or 900000) then
                    byItem[itemKey] = route
                end
            end
        end
    end

    for _, itemKey in ipairs(order) do
        if byItem[itemKey] then
            table.insert(routes, byItem[itemKey])
        end
    end

    return routes
end


function COS_BuildCraftabilityLeadSnapshot(message)
    local resolution = COS_ResolveCraftabilityForMessage(message)
    local hasLinkedItemCandidate = false
    for _, candidate in ipairs(resolution.candidates or {}) do
        if type(candidate) == "table" and (candidate.source == "item link" or MessageContainsItemHyperlink(candidate.query)) then
            hasLinkedItemCandidate = true
            break
        end
    end

    local snapshot = {
        analyzedAt = time and time() or 0,
        status = resolution.status or "unknown",
        itemCandidateCount = tonumber(resolution.itemCandidateCount) or 0,
        hasLinkedItemCandidate = hasLinkedItemCandidate,
        hasMatches = false,
        crafterCount = 0,
        currentCharacterCount = 0,
        altCount = 0,
        itemMatches = 0,
        recipeNameMatches = 0,
    }

    if resolution.bestResolution then
        CopyBestMatchToSnapshot(snapshot, resolution.bestResolution)
    elseif type(resolution.itemResolutions) == "table" and resolution.itemResolutions[1] then
        CopyBestMatchToSnapshot(snapshot, resolution.itemResolutions[1])
    end

    snapshot.itemRoutes = BuildItemRoutesForResolution(resolution)
    snapshot.itemRouteCount = #snapshot.itemRoutes
    snapshot.hasMultipleItemRoutes = snapshot.itemRouteCount > 1

    local routeToons = {}
    local routeProfessions = {}
    for _, route in ipairs(snapshot.itemRoutes) do
        if Trim(route.toon) ~= "" then
            routeToons[NormalizeKey(route.toon)] = true
        end
        if Trim(route.profession) ~= "" then
            routeProfessions[NormalizeKey(route.profession)] = true
        end
    end

    local toonCount = 0
    for _ in pairs(routeToons) do
        toonCount = toonCount + 1
    end
    local professionCount = 0
    for _ in pairs(routeProfessions) do
        professionCount = professionCount + 1
    end

    snapshot.itemRouteToonCount = toonCount
    snapshot.itemRouteProfessionCount = professionCount
    snapshot.hasMultipleRouteToons = toonCount > 1
    snapshot.hasMultipleRouteProfessions = professionCount > 1

    return snapshot
end

function COS_AnalyzeLeadCraftability(leadData, options)
    if type(leadData) ~= "table" then
        return nil
    end

    options = type(options) == "table" and options or nil

    local snapshot = COS_BuildCraftabilityLeadSnapshot(leadData.message or "")
    leadData.craftAnalysis = snapshot
    leadData.craftAnalysisCharacterKey = GetCurrentCharacterKey()

    if not (options and options.skipSuggestion) and COS_BuildSuggestedReplyForCraftabilitySnapshot then
        leadData.craftSuggestion = COS_BuildSuggestedReplyForCraftabilitySnapshot(snapshot, leadData.sender, leadData.message)
    end

    return snapshot
end

function COS_ShouldDiscardLeadWithoutKnownCrafter(leadData)
    if type(leadData) ~= "table" then
        return false
    end

    local snapshot = leadData.craftAnalysis
    if type(snapshot) ~= "table" and COS_AnalyzeLeadCraftability then
        snapshot = COS_AnalyzeLeadCraftability(leadData)
    end
    if type(snapshot) ~= "table" then
        return false
    end

    -- Keep profession/keyword-only leads so the existing No Item fallback can still help.
    -- Remove only item-specific leads where CraftDB cannot match the requested item
    -- to a known stored crafter.
    if (tonumber(snapshot.itemCandidateCount) or 0) <= 0 then
        return false
    end

    if snapshot.hasMatches then
        return false
    end

    leadData.removedNoKnownCrafter = true
    leadData.removedNoKnownCrafterAt = time and time() or 0
    leadData.removedNoKnownCrafterReason = "no stored crafter found for detected item"
    return true
end

function COS_AnalyzeRecentLeadCraftability(forceRefresh)
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = profile and profile.matchedMessages or nil
    if type(leads) ~= "table" then
        return 0
    end

    local count = 0
    for _, lead in ipairs(leads) do
        if type(lead) == "table" and (forceRefresh or type(lead.craftAnalysis) ~= "table") then
            COS_AnalyzeLeadCraftability(lead)
            count = count + 1
        end
    end

    return count
end

function COS_PrintCraftabilityMessageResolution(message)
    local resolution = COS_ResolveCraftabilityForMessage(message)

    BearMinimum.Print("OrderScout message lookup: " .. tostring(resolution.itemCandidateCount or 0) .. " item candidate(s) found.")

    if resolution.itemCandidateCount == 0 then
        BearMinimum.Print("OrderScout message: no item link, bracketed item name, or stored item name found in the test message.")
        return resolution
    end

    for _, itemResolution in ipairs(resolution.itemResolutions or {}) do
        BearMinimum.Print("OrderScout message item: " .. tostring(itemResolution.query or UNKNOWN) .. " (" .. tostring(itemResolution.candidateSource or "message") .. ") - " .. tostring(itemResolution.crafterCount or 0) .. " crafter(s), " .. tostring(itemResolution.itemMatches or 0) .. " item match(es), " .. tostring(itemResolution.recipeNameMatches or 0) .. " recipe-name match(es).")
        BearMinimum.Print(COS_FormatCraftabilityResolution(itemResolution))
    end

    if resolution.bestResolution then
        BearMinimum.Print("OrderScout message best match: " .. COS_FormatCraftabilityResolution(resolution.bestResolution))
    else
        BearMinimum.Print("OrderScout message: no stored crafter found for detected item candidate(s).")
    end

    return resolution
end


-- Public helpers used by smaller OrderScout modules and the remaining resolver.
COS_SAFE_OUTGOING_WHISPER_CHUNK_LENGTH = SAFE_OUTGOING_WHISPER_CHUNK_LENGTH
COS_StripOutgoingChatEscapes = StripOutgoingChatEscapes
COS_NormalizeKey = NormalizeKey
COS_MessageContainsItemHyperlink = MessageContainsItemHyperlink
COS_CleanItemDisplayLabel = CleanItemDisplayLabel
COS_GetSnapshotItemDisplayLabel = GetSnapshotItemDisplayLabel
COS_GetCraftDatabaseStore = GetCraftDatabaseStore
COS_GetRouteItemDisplayLabel = GetRouteItemDisplayLabel
COS_GetRouteToonDisplayLabel = GetRouteToonDisplayLabel
