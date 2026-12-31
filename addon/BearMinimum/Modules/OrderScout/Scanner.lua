local scannerFrame = CreateFrame("Frame")
local initialized = false
local chatFiltersRegistered = false
local lastLeadBySender = {}
local lastLeadBySignature = {}
local lastLeadByCraftSignature = {}
local lastPrivateLeadBySignature = {}
local lastScanAnalyticsBySignature = {}
local scanAnalyticsCleanupCounter = 0
local privateSuppressionCleanupCounter = 0
local suppressionCleanupCounter = 0
local StripChatMarkup
local ExtractItemLink
local GetPublicCraftItemCandidateKeyword


local Trim = BearMinimum.Trim

local function NormalizeSender(sender)
    return Trim(sender):lower()
end

local function NormalizeMessage(message)
    return Trim(message):lower():gsub("%s+", " ")
end

local function CleanupSuppressionCache(now, maxAge)
    suppressionCleanupCounter = suppressionCleanupCounter + 1
    if suppressionCleanupCounter < 50 then
        return
    end

    suppressionCleanupCounter = 0
    for key, timestamp in pairs(lastLeadBySignature) do
        if (now - timestamp) > maxAge then
            lastLeadBySignature[key] = nil
        end
    end
    for key, timestamp in pairs(lastLeadByCraftSignature) do
        if (now - timestamp) > maxAge then
            lastLeadByCraftSignature[key] = nil
        end
    end
    for key, timestamp in pairs(lastLeadBySender) do
        if (now - timestamp) > maxAge then
            lastLeadBySender[key] = nil
        end
    end
end

local function GetSuppressionCraftKey(message, leadData)
    local analysis = type(leadData) == "table" and type(leadData.craftAnalysis) == "table" and leadData.craftAnalysis or nil
    local itemID = tonumber(analysis and (analysis.itemID or analysis.itemId) or leadData and (leadData.itemID or leadData.itemId))
    if itemID and itemID > 0 then
        return "item:" .. tostring(itemID)
    end

    local label = analysis and (analysis.itemLink or analysis.itemName or analysis.query or analysis.recipeLink or analysis.recipeName)
    label = label or leadData and (leadData.itemLink or leadData.itemName or leadData.query or leadData.recipeLink or leadData.recipeName)
    if (not label or Trim(label) == "") and ExtractItemLink then
        label = ExtractItemLink(message)
    end

    label = StripChatMarkup and StripChatMarkup(label) or tostring(label or "")
    label = label:gsub("^%[", ""):gsub("%]$", "")
    label = NormalizeMessage(label)
    if label ~= "" then
        return "itemname:" .. label
    end

    local recipeID = tonumber(analysis and (analysis.recipeID or analysis.recipeId) or leadData and (leadData.recipeID or leadData.recipeId))
    if recipeID and recipeID > 0 then
        return "recipe:" .. tostring(recipeID)
    end

    return ""
end

local function ShouldSuppressLead(sender, message, leadData)
    local profile = COS_ProfileDB and COS_ProfileDB()
    if not profile then
        return false
    end

    local now = time and time() or 0
    local senderKey = NormalizeSender(sender)
    local messageKey = NormalizeMessage(message)
    local signatureKey = senderKey .. "|" .. messageKey
    local craftKey = GetSuppressionCraftKey(message, leadData)
    local craftSignatureKey = craftKey ~= "" and (senderKey .. "|" .. craftKey) or ""

    local duplicateWindow = tonumber(profile.duplicateWindowSeconds) or 60
    local senderCooldown = tonumber(profile.senderCooldownSeconds) or 15
    local maxAge = math.max(duplicateWindow, senderCooldown, 60) * 4
    CleanupSuppressionCache(now, maxAge)

    if duplicateWindow > 0 then
        local lastDuplicate = lastLeadBySignature[signatureKey]
        if lastDuplicate and (now - lastDuplicate) < duplicateWindow then
            return true
        end

        if craftSignatureKey ~= "" then
            local lastCraftDuplicate = lastLeadByCraftSignature[craftSignatureKey]
            if lastCraftDuplicate and (now - lastCraftDuplicate) < duplicateWindow then
                return true
            end
        end
    end

    if craftSignatureKey == "" and senderCooldown > 0 then
        local lastSenderLead = lastLeadBySender[senderKey]
        if lastSenderLead and (now - lastSenderLead) < senderCooldown then
            return true
        end
    end

    lastLeadBySignature[signatureKey] = now
    if craftSignatureKey ~= "" then
        lastLeadByCraftSignature[craftSignatureKey] = now
    else
        lastLeadBySender[senderKey] = now
    end
    return false
end

local CHANNEL_LOOKUP = {
    trade = "Trade",
    services = "Services",
    general = "General",
    lookingforgroup = "LookingForGroup",
}

local function ExtractSenderGUID(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "string" and value:match("^Player%-") then
            return value
        end
    end

    return nil
end

local function ExtractChatLineID(...)
    -- Event varargs start at CHAT_MSG arg3; chat line ID is arg11/select(9).
    local value = select(9, ...)
    value = tonumber(value)
    if value and value > 0 then
        return value
    end

    return nil
end

local function ExtractBNetSenderID(...)
    -- CHAT_MSG_BN_WHISPER and CHAT_MSG_BN_WHISPER_INFORM expose the
    -- Battle.net account/session id as the event's bnSenderID argument.
    -- In this handler, varargs start at event arg3, so bnSenderID is select(11, ...).
    local value = select(11, ...)
    if type(value) == "number" then
        return value
    end

    value = tonumber(value)
    return value
end

local function NormalizeChannelFromEvent(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)

        if type(value) == "string" then
            local channelText = value:lower():gsub("%s+", "")

            for token, channelName in pairs(CHANNEL_LOOKUP) do
                if channelText:find(token, 1, true) then
                    return channelName
                end
            end
        end
    end

    return nil
end

local function GetMatchedKeyword(message)
    for _, matcher in ipairs(COS_GetCompiledKeywordCache and COS_GetCompiledKeywordCache() or {}) do
        if COS_KeywordMatcherMatches and COS_KeywordMatcherMatches(matcher, message) then
            return matcher.keyword or matcher.text or ""
        end
    end

    return nil
end

local function ShouldVisuallySuppressBearMinimumChat()
    if COS_IsChatVisualSuppressionEnabled then
        return COS_IsChatVisualSuppressionEnabled()
    end

    return true
end

local function IsBearMinimumCustomerIgnored(name, extra)
    if COS_IsBearMinimumCustomerIgnored then
        return COS_IsBearMinimumCustomerIgnored(name, extra) and true or false
    end

    return false
end

local function GetHandledChannelMatch(message, ...)
    if not COS_IsEnabled or not COS_IsEnabled() then
        return nil, nil
    end

    local channelName = NormalizeChannelFromEvent(...)
    if not channelName or not COS_IsChannelSelected(channelName) then
        return nil, nil
    end

    local matchedKeyword = GetMatchedKeyword(message)
    if not matchedKeyword and GetPublicCraftItemCandidateKeyword then
        matchedKeyword = GetPublicCraftItemCandidateKeyword(message)
    end
    if not matchedKeyword then
        return nil, nil
    end

    return channelName, matchedKeyword
end

local PRIVATE_CRAFT_INTENT_PATTERNS = {
    { label = "craft", pattern = "%f[%w]craft%f[%W]" },
    { label = "crafted", pattern = "%f[%w]crafted%f[%W]" },
    { label = "crafting", pattern = "%f[%w]crafting%f[%W]" },
    { label = "recraft", pattern = "%f[%w]recraft%f[%W]" },
    { label = "recrafted", pattern = "%f[%w]recrafted%f[%W]" },
    { label = "make", pattern = "%f[%w]make%f[%W]" },
    { label = "commission", pattern = "%f[%w]commission%f[%W]" },
    { label = "personal order", pattern = "personal%s+order" },
    { label = "work order", pattern = "work%s+order" },
    { label = "crafting order", pattern = "crafting%s+order" },
    { label = "can you craft", pattern = "can%s+you%s+craft" },
    { label = "could you craft", pattern = "could%s+you%s+craft" },
    { label = "can u craft", pattern = "can%s+u%s+craft" },
    { label = "could u craft", pattern = "could%s+u%s+craft" },
    { label = "would you craft", pattern = "would%s+you%s+craft" },
    { label = "can you make", pattern = "can%s+you%s+make" },
    { label = "could you make", pattern = "could%s+you%s+make" },
    { label = "can u make", pattern = "can%s+u%s+make" },
    { label = "could u make", pattern = "could%s+u%s+make" },
    { label = "would you make", pattern = "would%s+you%s+make" },
    { label = "can you do", pattern = "can%s+you%s+do" },
    { label = "could you do", pattern = "could%s+you%s+do" },
    { label = "can u do", pattern = "can%s+u%s+do" },
    { label = "could u do", pattern = "could%s+u%s+do" },
    { label = "would you do", pattern = "would%s+you%s+do" },
    { label = "do you craft", pattern = "do%s+you%s+craft" },
    { label = "do u craft", pattern = "do%s+u%s+craft" },
    { label = "do you make", pattern = "do%s+you%s+make" },
    { label = "do u make", pattern = "do%s+u%s+make" },
    { label = "able to do", pattern = "able%s+to%s+do" },
    { label = "able to make", pattern = "able%s+to%s+make" },
    { label = "able to craft", pattern = "able%s+to%s+craft" },
    { label = "are you able to do", pattern = "are%s+you%s+able%s+to%s+do" },
    { label = "are u able to do", pattern = "are%s+u%s+able%s+to%s+do" },
    { label = "are you able to craft", pattern = "are%s+you%s+able%s+to%s+craft" },
    { label = "are u able to craft", pattern = "are%s+u%s+able%s+to%s+craft" },
}

local function GetPrivateCraftIntentMatch(message)
    local matchedKeyword = GetMatchedKeyword(message)
    if matchedKeyword then
        return matchedKeyword, "watched keyword", NormalizeMessage(StripChatMarkup(message))
    end

    local normalized = NormalizeMessage(StripChatMarkup(message))
    if normalized == "" then
        return nil, nil, normalized
    end

    for _, patternInfo in ipairs(PRIVATE_CRAFT_INTENT_PATTERNS) do
        if normalized:find(patternInfo.pattern) then
            return "whisper craft request", patternInfo.label or patternInfo.pattern, normalized
        end
    end

    return nil, nil, normalized
end

local function MessageHasPrivateCraftIntent(message)
    local matchedKeyword = GetPrivateCraftIntentMatch(message)
    return matchedKeyword
end

local function GetCraftItemCandidates(message)
    if COS_ExtractCraftItemCandidatesFromMessage then
        local candidates = COS_ExtractCraftItemCandidatesFromMessage(message)
        if type(candidates) == "table" then
            return candidates
        end
    end

    local link = ExtractItemLink(message)
    if link then
        return {
            {
                query = link,
                label = link,
                source = "item link",
            },
        }
    end

    return {}
end


local PUBLIC_CRAFT_INTENT_FALLBACK_PATTERNS = {
    { label = "craft", pattern = "%f[%w]craft%f[%W]" },
    { label = "crafter", pattern = "%f[%w]crafter%f[%W]" },
    { label = "crafting", pattern = "%f[%w]crafting%f[%W]" },
    { label = "recraft", pattern = "%f[%w]recraft%f[%W]" },
    { label = "order", pattern = "%f[%w]order%f[%W]" },
    { label = "commission", pattern = "%f[%w]commission%f[%W]" },
    { label = "fabricar", pattern = "fabric" },
    { label = "hacer", pattern = "%f[%w]hacer%f[%W]" },
    { label = "hace", pattern = "%f[%w]hace%f[%W]" },
    { label = "hago", pattern = "%f[%w]hago%f[%W]" },
    { label = "busco", pattern = "%f[%w]busco%f[%W]" },
    { label = "fazer", pattern = "%f[%w]fazer%f[%W]" },
    { label = "faço", literal = "faço" },
    { label = "procuro", pattern = "%f[%w]procuro%f[%W]" },
    { label = "fabrique", pattern = "fabriq" },
    { label = "cherche", pattern = "%f[%w]cherche%f[%W]" },
    { label = "herstellen", pattern = "herstell" },
}

local function MessageHasPublicCraftIntentFallback(message)
    local normalized = NormalizeMessage(StripChatMarkup(message))
    if normalized == "" then
        return nil
    end

    for _, patternInfo in ipairs(PUBLIC_CRAFT_INTENT_FALLBACK_PATTERNS) do
        if patternInfo.literal and normalized:find(patternInfo.literal, 1, true) then
            return patternInfo.label
        end
        if patternInfo.pattern and normalized:find(patternInfo.pattern) then
            return patternInfo.label
        end
    end

    return nil
end

GetPublicCraftItemCandidateKeyword = function(message)
    if not ExtractItemLink(message) then
        return nil
    end

    if not MessageHasPublicCraftIntentFallback(message) then
        return nil
    end

    if COS_ResolveCraftabilityForMessage then
        local resolution = COS_ResolveCraftabilityForMessage(message)
        if type(resolution) == "table" and type(resolution.bestResolution) == "table" and resolution.bestResolution.hasMatches then
            return "craftable item link"
        end
    end

    return nil
end

local NON_CRAFT_LOOKING_FOR_PATTERNS = {
    { label = "guild", pattern = "%f[%w]guild%f[%W]" },
    { label = "raiding", pattern = "%f[%w]raiding%f[%W]" },
    { label = "raid", pattern = "%f[%w]raid%f[%W]" },
    { label = "tank", pattern = "%f[%w]tank%f[%W]" },
    { label = "tanks", pattern = "%f[%w]tanks%f[%W]" },
    { label = "healer", pattern = "%f[%w]healer%f[%W]" },
    { label = "healers", pattern = "%f[%w]healers%f[%W]" },
    { label = "heals", pattern = "%f[%w]heals%f[%W]" },
    { label = "dps", pattern = "%f[%w]dps%f[%W]" },
    { label = "mythic", pattern = "%f[%w]mythic%f[%W]" },
    { label = "mythic+", pattern = "mythic%s*%+" },
    { label = "m+", pattern = "%f[%w]m%+" },
    { label = "key", pattern = "%f[%w]key%f[%W]" },
    { label = "keys", pattern = "%f[%w]keys%f[%W]" },
    { label = "dungeon", pattern = "%f[%w]dungeon%f[%W]" },
    { label = "dungeons", pattern = "%f[%w]dungeons%f[%W]" },
    { label = "arena", pattern = "%f[%w]arena%f[%W]" },
    { label = "rbg", pattern = "%f[%w]rbg%f[%W]" },
    { label = "pvp", pattern = "%f[%w]pvp%f[%W]" },
    { label = "progression", pattern = "%f[%w]progression%f[%W]" },
    { label = "prog", pattern = "%f[%w]prog%f[%W]" },
    { label = "night a week", pattern = "night%s+a%s+week" },
    { label = "nights a week", pattern = "nights%s+a%s+week" },
}

local CRAFT_LOOKING_FOR_ALLOW_PATTERNS = {
    { label = "craft", pattern = "%f[%w]craft%f[%W]" },
    { label = "crafter", pattern = "%f[%w]crafter%f[%W]" },
    { label = "crafters", pattern = "%f[%w]crafters%f[%W]" },
    { label = "crafted", pattern = "%f[%w]crafted%f[%W]" },
    { label = "crafting", pattern = "%f[%w]crafting%f[%W]" },
    { label = "recraft", pattern = "%f[%w]recraft%f[%W]" },
    { label = "recrafted", pattern = "%f[%w]recrafted%f[%W]" },
    { label = "commission", pattern = "%f[%w]commission%f[%W]" },
    { label = "personal order", pattern = "personal%s+order" },
    { label = "work order", pattern = "work%s+order" },
    { label = "crafting order", pattern = "crafting%s+order" },
    { label = "r5", pattern = "%f[%w]r5%f[%W]" },
    { label = "rank 5", pattern = "rank%s*5" },
    { label = "max rank", pattern = "max%s+rank" },
    { label = "blacksmithing", pattern = "%f[%w]blacksmithing%f[%W]" },
    { label = "blacksmith", pattern = "%f[%w]blacksmith%f[%W]" },
    { label = "tailoring", pattern = "%f[%w]tailoring%f[%W]" },
    { label = "tailor", pattern = "%f[%w]tailor%f[%W]" },
    { label = "leatherworking", pattern = "%f[%w]leatherworking%f[%W]" },
    { label = "leatherworker", pattern = "%f[%w]leatherworker%f[%W]" },
    { label = "jewelcrafting", pattern = "%f[%w]jewelcrafting%f[%W]" },
    { label = "jewelcrafter", pattern = "%f[%w]jewelcrafter%f[%W]" },
    { label = "jc", pattern = "%f[%w]jc%f[%W]" },
    { label = "inscription", pattern = "%f[%w]inscription%f[%W]" },
    { label = "scribe", pattern = "%f[%w]scribe%f[%W]" },
    { label = "alchemy", pattern = "%f[%w]alchemy%f[%W]" },
    { label = "alchemist", pattern = "%f[%w]alchemist%f[%W]" },
    { label = "enchanting", pattern = "%f[%w]enchanting%f[%W]" },
    { label = "enchanter", pattern = "%f[%w]enchanter%f[%W]" },
    { label = "engineering", pattern = "%f[%w]engineering%f[%W]" },
    { label = "engineer", pattern = "%f[%w]engineer%f[%W]" },
}

local function GetLookingForNonCraftReason(message, snapshot)
    local normalized = NormalizeMessage(StripChatMarkup(message))
    if normalized == "" then
        return nil
    end

    if type(snapshot) == "table" and (tonumber(snapshot.itemCandidateCount) or 0) > 0 then
        return nil
    end

    for _, allowInfo in ipairs(CRAFT_LOOKING_FOR_ALLOW_PATTERNS) do
        if normalized:find(allowInfo.pattern) then
            return nil
        end
    end

    local matchedNonCraft
    for _, nonCraftInfo in ipairs(NON_CRAFT_LOOKING_FOR_PATTERNS) do
        if normalized:find(nonCraftInfo.pattern) then
            matchedNonCraft = nonCraftInfo.label or nonCraftInfo.pattern
            break
        end
    end

    if not matchedNonCraft then
        return nil
    end

    if normalized:find("%f[%w]lf%f[%W]") or normalized:find("%f[%w]lfg%f[%W]") or normalized:find("%f[%w]lfm%f[%W]") or normalized:find("looking%s+for") or normalized:find("recruit") then
        return "non-crafting looking-for message: " .. matchedNonCraft
    end

    return nil
end

function COS_GetLookingForNonCraftDiagnostic(message)
    return GetLookingForNonCraftReason(message)
end

local function BuildPrivateCraftCandidatePreview(candidates, limit)
    local preview = {}
    limit = tonumber(limit) or 3

    for index, candidate in ipairs(candidates or {}) do
        if index > limit then
            break
        end

        local label = ""
        if type(candidate) == "table" then
            label = Trim(candidate.label or candidate.query)
        else
            label = Trim(candidate)
        end
        if label ~= "" then
            table.insert(preview, label)
        end
    end

    return table.concat(preview, ", ")
end

function COS_GetPrivateCraftWhisperDiagnostic(message)
    local text = tostring(message or "")
    local candidates = GetCraftItemCandidates(text)
    local hasCraftItemCandidate = #candidates > 0
    local matchedKeyword, intentLabel, normalizedText = GetPrivateCraftIntentMatch(text)
    local wouldCreatePrivateLead = hasCraftItemCandidate or matchedKeyword ~= nil

    return {
        message = text,
        normalizedText = normalizedText,
        hasCraftItemCandidate = hasCraftItemCandidate,
        itemCandidateCount = #candidates,
        itemCandidatePreview = BuildPrivateCraftCandidatePreview(candidates, 3),
        matchedKeyword = matchedKeyword,
        intentLabel = intentLabel,
        wouldCreatePrivateLead = wouldCreatePrivateLead,
        reason = hasCraftItemCandidate and (matchedKeyword and "craft item candidate with private craft intent" or "craft item candidate accepted as private craft request")
            or (matchedKeyword and "private craft intent waiting for item link" or "no detected private craft request"),
    }
end

local function CleanupPrivateSuppressionCache(now, maxAge)
    privateSuppressionCleanupCounter = privateSuppressionCleanupCounter + 1
    if privateSuppressionCleanupCounter < 50 then
        return
    end

    privateSuppressionCleanupCounter = 0
    for key, timestamp in pairs(lastPrivateLeadBySignature) do
        if (now - timestamp) > maxAge then
            lastPrivateLeadBySignature[key] = nil
        end
    end
end

local function ShouldRecordScanAnalytics(source, sender, message)
    local now = time and time() or 0
    local signatureKey = NormalizeSender(source or "scan") .. "|" .. NormalizeSender(sender) .. "|" .. NormalizeMessage(message)
    if signatureKey == "||" then
        return true
    end

    scanAnalyticsCleanupCounter = scanAnalyticsCleanupCounter + 1
    if scanAnalyticsCleanupCounter >= 50 then
        scanAnalyticsCleanupCounter = 0
        for key, timestamp in pairs(lastScanAnalyticsBySignature) do
            if (now - timestamp) > 10 then
                lastScanAnalyticsBySignature[key] = nil
            end
        end
    end

    local lastRecord = lastScanAnalyticsBySignature[signatureKey]
    if lastRecord and (now - lastRecord) < 2 then
        return false
    end

    lastScanAnalyticsBySignature[signatureKey] = now
    return true
end

local function ShouldSuppressPrivateLead(sender, message, conversationType)
    local now = time and time() or 0
    local senderKey = NormalizeSender(conversationType or "whisper") .. ":" .. NormalizeSender(sender)
    local messageKey = NormalizeMessage(message)
    local signatureKey = senderKey .. "|" .. messageKey
    local duplicateWindow = 30

    CleanupPrivateSuppressionCache(now, duplicateWindow * 4)

    local lastDuplicate = lastPrivateLeadBySignature[signatureKey]
    if lastDuplicate and (now - lastDuplicate) < duplicateWindow then
        return true
    end

    lastPrivateLeadBySignature[signatureKey] = now
    return false
end

local PENDING_CRAFT_ITEM_RESPONSE_SECONDS = 1800


local function HasPendingPrivateCraftItemRequest(record)
    if type(record) ~= "table" or record.pendingCraftItemRequest ~= true then
        return false
    end

    local requestedAt = tonumber(record.pendingCraftItemRequestTime) or 0
    if requestedAt <= 0 then
        return true
    end

    local now = time and time() or 0
    return (now - requestedAt) <= PENDING_CRAFT_ITEM_RESPONSE_SECONDS
end

local function HasPrivateCraftItemFollowupWindow(record)
    if type(record) ~= "table" then
        return false
    end

    local now = time and time() or 0
    local allowedUntil = tonumber(record.smartCraftItemFollowupAllowedUntil) or 0
    return allowedUntil > 0 and now <= allowedUntil
end

local function NormalizePrivateCraftItemKey(text)
    text = tostring(text or "")
    local itemID = text:match("Hitem:(%d+):") or text:match("item:(%d+):")
    if itemID and tonumber(itemID) then
        return "item:" .. tostring(tonumber(itemID))
    end

    local clean = StripChatMarkup(text)
    clean = clean:gsub("^%[", ""):gsub("%]$", "")
    clean = NormalizeMessage(clean)
    if clean == "" then
        return ""
    end

    return "name:" .. clean
end

local function GetPrimaryPrivateCraftItemKey(candidates)
    for _, candidate in ipairs(candidates or {}) do
        local query = type(candidate) == "table" and (candidate.query or candidate.label) or candidate
        local key = NormalizePrivateCraftItemKey(query)
        if key ~= "" then
            return key
        end
    end

    return ""
end

local function IsRepeatedPrivateCraftItemFollowup(record, candidates)
    if type(record) ~= "table" then
        return false
    end

    local lastItemKey = Trim(record.smartCraftItemFollowupLastItemKey)
    local lastItemNameKey = Trim(record.smartCraftItemFollowupLastItemNameKey)
    if lastItemKey == "" and lastItemNameKey == "" then
        return false
    end

    local itemKey = GetPrimaryPrivateCraftItemKey(candidates)
    return itemKey ~= "" and (itemKey == lastItemKey or itemKey == lastItemNameKey)
end

local function NormalizeBNetDisplayName(sender, bnetAccountID)
    local displayName = StripChatMarkup(sender)
    displayName = displayName:gsub("^%s*Battle%.net:%s*", "")
    displayName = displayName:gsub("^%s*BNet:%s*", "")
    displayName = Trim(displayName)

    if displayName == "" and bnetAccountID then
        displayName = "Battle.net " .. tostring(bnetAccountID)
    end
    if displayName == "" then
        displayName = "Battle.net Friend"
    end

    return "BNet: " .. displayName
end

local LEAD_UI_REFRESH_DELAY_SECONDS = 0.05
local LEAD_SUGGESTION_BUILD_DELAY_SECONDS = 0.05

local scheduledLeadsWindowRefresh = false
local function ScheduleLeadsWindowRefresh()
    if not BearMinimum_OrderScout_RefreshLeadsWindow then
        return
    end

    if not C_Timer or not C_Timer.After then
        BearMinimum_OrderScout_RefreshLeadsWindow()
        return
    end

    if scheduledLeadsWindowRefresh then
        return
    end

    scheduledLeadsWindowRefresh = true
    C_Timer.After(LEAD_UI_REFRESH_DELAY_SECONDS, function()
        scheduledLeadsWindowRefresh = false
        if BearMinimum_OrderScout_RefreshLeadsWindow then
            BearMinimum_OrderScout_RefreshLeadsWindow()
        end
    end)
end

local scheduledLeadSuggestionBuilds = {}
local function ScheduleLeadSuggestionBuild(lead)
    if type(lead) ~= "table" or type(lead.craftAnalysis) ~= "table" or type(lead.craftSuggestion) == "table" then
        return
    end

    if not COS_BuildSuggestedReplyForCraftabilitySnapshot then
        return
    end

    if not C_Timer or not C_Timer.After then
        lead.craftSuggestion = COS_BuildSuggestedReplyForCraftabilitySnapshot(lead.craftAnalysis, lead.sender, lead.message)
        return
    end

    local leadID = lead.id or lead
    if scheduledLeadSuggestionBuilds[leadID] then
        return
    end

    scheduledLeadSuggestionBuilds[leadID] = true
    C_Timer.After(LEAD_SUGGESTION_BUILD_DELAY_SECONDS, function()
        scheduledLeadSuggestionBuilds[leadID] = nil
        if type(lead) == "table" and type(lead.craftAnalysis) == "table" and type(lead.craftSuggestion) ~= "table" and COS_BuildSuggestedReplyForCraftabilitySnapshot then
            lead.craftSuggestion = COS_BuildSuggestedReplyForCraftabilitySnapshot(lead.craftAnalysis, lead.sender, lead.message)
        end
    end)
end

local function IsOrderScoutInstanceSuspended()
    if not IsInInstance then
        return false
    end

    local inInstance, instanceType = IsInInstance()
    return inInstance and (instanceType == "party" or instanceType == "raid")
end

local function IsBearMinimumChatAutoOpenSuppressed()
    if InCombatLockdown and InCombatLockdown() then
        return true
    end
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        return true
    end
    return IsOrderScoutInstanceSuspended()
end

local ScheduleOpenChatWorkspaceRefresh

local function OpenOrRefreshIncomingWhisperChat(customerName)
    customerName = Trim(customerName)
    if customerName == "" then
        return
    end

    if BearMinimum_UpdateMinimapUnreadAlert then
        BearMinimum_UpdateMinimapUnreadAlert()
    end

    if BearMinimum_OrderScout_IsChatTabOpen and BearMinimum_OrderScout_IsChatTabOpen() then
        if ScheduleOpenChatWorkspaceRefresh then
            ScheduleOpenChatWorkspaceRefresh(customerName)
        end
        return
    end

    if IsBearMinimumChatAutoOpenSuppressed() then
        return
    end

    if BearMinimum_OrderScout_OpenChatTab then
        BearMinimum_OrderScout_OpenChatTab(customerName)
    elseif COS_OpenPrivateChatInBearMinimum then
        COS_OpenPrivateChatInBearMinimum(customerName, false)
    end
end

local scheduledOpenChatRefreshes = {}
ScheduleOpenChatWorkspaceRefresh = function(customerName)
    customerName = Trim(customerName)

    if not C_Timer or not C_Timer.After then
        if BearMinimum_OrderScout_RefreshOpenChatWorkspace then
            BearMinimum_OrderScout_RefreshOpenChatWorkspace(customerName)
        else
            if BearMinimum_OrderScout_RefreshContactsView then
                BearMinimum_OrderScout_RefreshContactsView()
            end
            if customerName ~= "" and BearMinimum_OrderScout_RefreshCustomerHistoryView then
                BearMinimum_OrderScout_RefreshCustomerHistoryView(customerName)
            end
        end
        return
    end

    local key = customerName:lower()
    if scheduledOpenChatRefreshes[key] then
        return
    end

    scheduledOpenChatRefreshes[key] = true
    C_Timer.After(LEAD_UI_REFRESH_DELAY_SECONDS, function()
        scheduledOpenChatRefreshes[key] = nil
        if BearMinimum_OrderScout_RefreshOpenChatWorkspace then
            BearMinimum_OrderScout_RefreshOpenChatWorkspace(customerName)
            return
        end
        if BearMinimum_OrderScout_RefreshContactsView then
            BearMinimum_OrderScout_RefreshContactsView()
        end
        if customerName ~= "" and BearMinimum_OrderScout_RefreshCustomerHistoryView then
            BearMinimum_OrderScout_RefreshCustomerHistoryView(customerName)
        end
    end)
end

local function BuildPrivateWhisperLead(event, message, customerName, record, matchedKeyword, conversationType, replyTransport, bnetAccountID, senderGUID, previousCustomer, chatLineID)
    local now = time and time() or 0
    local senderClass = senderGUID and COS_ResolvePlayerClassFromGUID and COS_ResolvePlayerClassFromGUID(senderGUID, customerName) or nil

    local leadData = {
        time = now,
        event = event,
        channel = conversationType == "bnet" and "BNet Whisper" or "Whisper",
        sender = customerName or "",
        senderGUID = senderGUID,
        senderClass = senderClass,
        chatLineID = chatLineID,
        keyword = matchedKeyword or "whisper craft request",
        message = message or "",
        privateWhisperAutoReply = true,
        suppressAutoFollowUp = true,
        keepWithoutKnownCrafter = true,
        conversationType = conversationType or "character",
        replyTransport = replyTransport or "character",
        bnSenderID = bnetAccountID,
        sourceRecordName = record and record.name or nil,
        previousCustomer = previousCustomer == true,
    }

    if COS_AnalyzeLeadCraftability then
        COS_AnalyzeLeadCraftability(leadData)
    end

    return leadData
end

local function RecordPrivateCraftScan(leadData, customerName, message, outcome, reason, addedLead)
    if COS_RecordScannedCraft and ShouldRecordScanAnalytics("private_whisper", customerName, message) then
        COS_RecordScannedCraft({
            lead = addedLead or leadData,
            source = "private_whisper",
            outcome = outcome or "private_lead_added",
            suppressionReason = reason,
            leadID = addedLead and addedLead.id or nil,
        })
    end
end

local function StorePrivateCraftLead(leadData, customerName, message, analyticsOutcome, analyticsReason)
    if ShouldSuppressPrivateLead(customerName, message, leadData and leadData.conversationType or "character") then
        RecordPrivateCraftScan(leadData, customerName, message, "private_duplicate_suppressed", "duplicate private craft request")
        return nil
    end

    local addedLead = leadData
    if COS_AddMatchedMessage then
        addedLead = COS_AddMatchedMessage(leadData) or leadData
    end

    RecordPrivateCraftScan(leadData, customerName, message, analyticsOutcome or "private_lead_added", analyticsReason, addedLead)

    if COS_SendSmartCraftAutoReplyForLead then
        COS_SendSmartCraftAutoReplyForLead(addedLead or leadData)
    end

    ScheduleLeadsWindowRefresh()
    ScheduleOpenChatWorkspaceRefresh(customerName)

    return addedLead or leadData
end

local function StorePrivateCraftIntentWithoutItem(leadData, customerName, message)
    if ShouldSuppressPrivateLead(customerName, message, leadData and leadData.conversationType or "character") then
        RecordPrivateCraftScan(leadData, customerName, message, "private_duplicate_suppressed", "duplicate private craft request")
        return nil
    end

    leadData.noItemIntentOnly = true
    RecordPrivateCraftScan(leadData, customerName, message, "private_no_item_intent_only", "private craft intent waiting for item link")

    if COS_SendSmartCraftAutoReplyForLead then
        COS_SendSmartCraftAutoReplyForLead(leadData)
    end

    ScheduleOpenChatWorkspaceRefresh(customerName)
    return leadData
end

local function TryHandlePrivateCraftWhisper(event, message, customerName, record, options)
    if not COS_IsEnabled or not COS_IsEnabled() then
        return nil
    end

    customerName = Trim(customerName)
    if customerName == "" or Trim(message) == "" then
        return nil
    end

    options = type(options) == "table" and options or {}
    local conversationType = options.conversationType or "character"
    if COS_BenchListPolicyBlocksIncomingWhisper then
        local blocked, reason = COS_BenchListPolicyBlocksIncomingWhisper(customerName, {
            event = event,
            channelKey = conversationType == "bnet" and "BN_WHISPER" or "WHISPER",
            bnetAccountID = options.bnetAccountID,
            senderGUID = options.senderGUID,
        })
        if blocked then
            RecordPrivateCraftScan({ sender = customerName, event = event, channel = conversationType == "bnet" and "BNet Whisper" or "Whisper", message = message }, customerName, message, "benchlist_suppressed", reason or "BenchList policy")
            return nil
        end
    end
    local craftItemCandidates = GetCraftItemCandidates(message)
    local hasCraftItemCandidate = #craftItemCandidates > 0
    local matchedKeyword = MessageHasPrivateCraftIntent(message)

    if not hasCraftItemCandidate then
        if not matchedKeyword then
            return nil
        end

        local leadData = BuildPrivateWhisperLead(event, message, customerName, record, matchedKeyword, conversationType, options.replyTransport, options.bnetAccountID, options.senderGUID, options.previousCustomer, options.chatLineID)
        leadData.pendingCraftItemResponse = false
        return StorePrivateCraftIntentWithoutItem(leadData, customerName, message)
    end

    local pendingCraftItemResponse = false
    local privateItemFollowup = false
    if not matchedKeyword then
        pendingCraftItemResponse = HasPendingPrivateCraftItemRequest(record)
        privateItemFollowup = HasPrivateCraftItemFollowupWindow(record)

        if not pendingCraftItemResponse and not privateItemFollowup then
            -- A craftable item link is itself sufficient private-craft intent.
            -- Keep the request inside the existing scanner/lead/reply pipeline so
            -- later "sent" handling and completed-craft thank-you stay bound to
            -- the same real lead rather than a second fallback event path.
            matchedKeyword = "whisper item request"
        else
            if privateItemFollowup and not pendingCraftItemResponse and IsRepeatedPrivateCraftItemFollowup(record, craftItemCandidates) then
                if COS_RecordScannedCraft and ShouldRecordScanAnalytics("private_whisper", customerName, message) then
                    local scanLeadData = BuildPrivateWhisperLead(event, message, customerName, record, "follow-up item reply", conversationType, options.replyTransport, options.bnetAccountID, options.senderGUID, options.previousCustomer, options.chatLineID)
                    COS_RecordScannedCraft({
                        lead = scanLeadData,
                        source = "private_whisper",
                        outcome = "private_followup_duplicate_item_suppressed",
                        suppressionReason = "same item follow-up after Smart Craft reply",
                    })
                end
                return nil
            end

            matchedKeyword = pendingCraftItemResponse and "requested item reply" or "follow-up item reply"
        end
    end

    local leadData = BuildPrivateWhisperLead(event, message, customerName, record, matchedKeyword, conversationType, options.replyTransport, options.bnetAccountID, options.senderGUID, options.previousCustomer, options.chatLineID)
    leadData.pendingCraftItemResponse = pendingCraftItemResponse == true

    return StorePrivateCraftLead(leadData, customerName, message, "private_lead_added")
end

function COS_HandleChatMessage(event, message, sender, ...)
    local channelName, matchedKeyword = GetHandledChannelMatch(message, ...)
    if not channelName or not matchedKeyword then
        return false
    end

    local senderGUID = ExtractSenderGUID(...)
    local chatLineID = ExtractChatLineID(...)

    if IsBearMinimumCustomerIgnored(sender, { senderGUID = senderGUID, chatLineID = chatLineID }) then
        return true
    end

    local senderClass = COS_ResolvePlayerClassFromGUID and COS_ResolvePlayerClassFromGUID(senderGUID, sender) or nil

    local leadData = {
        time = time and time() or 0,
        event = event,
        channel = channelName,
        sender = sender or "",
        senderGUID = senderGUID,
        senderClass = senderClass,
        chatLineID = chatLineID,
        keyword = matchedKeyword,
        message = message or "",
    }

    if COS_BenchListPolicyApplyLead then
        local policy = COS_BenchListPolicyApplyLead(leadData, { event = event, channelName = channelName })
        if policy and policy.canCreateLead == false then
            if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
                COS_RecordScannedCraft({
                    lead = leadData,
                    source = "watched_channel",
                    outcome = "benchlist_suppressed",
                    suppressionReason = policy.fullIgnore and "BenchList Full Ignore" or "BenchList Silence",
                })
            end
            return true
        end
    elseif COS_BenchListPolicyBlocksLead then
        local blocked, reason = COS_BenchListPolicyBlocksLead(sender, { event = event, channelName = channelName })
        if blocked then
            if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
                COS_RecordScannedCraft({
                    lead = leadData,
                    source = "watched_channel",
                    outcome = "benchlist_suppressed",
                    suppressionReason = reason,
                })
            end
            return true
        end
    end

    if COS_AnalyzeLeadCraftability then
        COS_AnalyzeLeadCraftability(leadData, { skipSuggestion = true })
    end

    if ShouldSuppressLead(sender, message, leadData) then
        if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
            COS_RecordScannedCraft({
                lead = leadData,
                source = "watched_channel",
                outcome = "duplicate_suppressed",
                suppressionReason = "duplicate or sender cooldown",
            })
        end
        return true
    end

    local nonCraftLookingForReason = GetLookingForNonCraftReason(message, leadData.craftAnalysis)
    if nonCraftLookingForReason then
        leadData.removedNonCraftLookingFor = true
        leadData.removedNonCraftLookingForReason = nonCraftLookingForReason
        if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
            COS_RecordScannedCraft({
                lead = leadData,
                source = "watched_channel",
                outcome = "non_crafting_lf_suppressed",
                suppressionReason = nonCraftLookingForReason,
            })
        end
        return true
    end

    if COS_ShouldDiscardLeadWithoutKnownCrafter and COS_ShouldDiscardLeadWithoutKnownCrafter(leadData) then
        if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
            COS_RecordScannedCraft({
                lead = leadData,
                source = "watched_channel",
                outcome = "no_known_crafter_suppressed",
                suppressionReason = leadData.removedNoKnownCrafterReason or "no stored crafter found for detected item",
            })
        end
        return true
    end
    leadData.bearMinimumNoKnownCrafterChecked = true

    local addedLead = COS_AddMatchedMessage and COS_AddMatchedMessage(leadData) or nil
    if addedLead and COS_ShowLeadAlert then
        COS_ShowLeadAlert(addedLead)
        ScheduleLeadSuggestionBuild(addedLead)
    end

    if COS_RecordScannedCraft and ShouldRecordScanAnalytics("watched_channel", sender, message) then
        COS_RecordScannedCraft({
            lead = addedLead or leadData,
            source = "watched_channel",
            outcome = addedLead and "lead_added" or "lead_suppressed",
            suppressionReason = addedLead and nil or (leadData.removedNoKnownCrafterReason or "lead was not stored"),
            leadID = addedLead and addedLead.id or nil,
        })
    end

    if not addedLead then
        return true
    end

    ScheduleLeadsWindowRefresh()

    return true
end

local function TriggerRoutedWhisperAlert(customerName, options)
    if COS_BenchListPolicyCanNotify then
        local allowed = COS_BenchListPolicyCanNotify(customerName, options or { source = "routed_whisper_alert", channelKey = "WHISPER" })
        if not allowed then
            return
        end
    end

    if PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then
        PlaySound(SOUNDKIT.TELL_MESSAGE, "Master")
    end

    if COS_RequestClientAttention then
        COS_RequestClientAttention("whisper")
    elseif FlashClientIcon then
        FlashClientIcon()
    end
end

local function RecordWhisperEvent(event, message, otherPlayer, ...)
    otherPlayer = Trim(otherPlayer)
    if otherPlayer == "" then
        return
    end

    local senderGUID = ExtractSenderGUID(...)
    local chatLineID = ExtractChatLineID(...)
    local direction = event == "CHAT_MSG_WHISPER_INFORM" and "out" or "in"

    if IsBearMinimumCustomerIgnored(otherPlayer, { senderGUID = senderGUID, chatLineID = chatLineID }) then
        return
    end

    if direction == "in" and COS_BenchListPolicyBlocksIncomingWhisper then
        local blocked = COS_BenchListPolicyBlocksIncomingWhisper(otherPlayer, { event = event, channelKey = "WHISPER", senderGUID = senderGUID, chatLineID = chatLineID })
        if blocked then
            return
        end
    end

    if event == "CHAT_MSG_WHISPER" then
        if senderGUID and COS_ResolvePlayerClassFromGUID then
            COS_ResolvePlayerClassFromGUID(senderGUID, otherPlayer)
        end
        -- BearMinimum owns private-message display now, so every incoming
        -- normal whisper gets the same attention cue that routed customer
        -- whispers used to get.
        TriggerRoutedWhisperAlert(otherPlayer, { event = event, channelKey = "WHISPER", senderGUID = senderGUID, chatLineID = chatLineID, source = "character_whisper" })
    end

    local resolvedPlayer = COS_ResolveCustomerName and COS_ResolveCustomerName(otherPlayer) or otherPlayer
    local wasPreviousCustomer = COS_IsPreviousCustomer and COS_IsPreviousCustomer(resolvedPlayer) or false

    local record
    if COS_RecordCustomerWhisper then
        record = COS_RecordCustomerWhisper(resolvedPlayer, message, direction, time and time() or 0, {
            conversationType = "character",
            replyTransport = "character",
            senderGUID = senderGUID,
            chatLineID = chatLineID,
        })
        if record and record.name and record.name ~= "" then
            resolvedPlayer = record.name
        end
    end

    if direction == "out" and COS_MarkMatchedMessagesForCustomerResponded then
        COS_MarkMatchedMessagesForCustomerResponded(resolvedPlayer)
    end

    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    ScheduleOpenChatWorkspaceRefresh(resolvedPlayer)

    if direction == "in" then
        local readyHandled = false
        if COS_HandleCustomerReadyReply then
            readyHandled = COS_HandleCustomerReadyReply(resolvedPlayer, message, {
                conversationType = "character",
                replyTransport = "character",
                senderGUID = senderGUID,
                chatLineID = chatLineID,
            }) and true or false
        end

        if COS_ShowWhisperAlert and not readyHandled then
            COS_ShowWhisperAlert(resolvedPlayer, message, record)
        end

        TryHandlePrivateCraftWhisper(event, message, resolvedPlayer, record, {
            conversationType = "character",
            replyTransport = "character",
            senderGUID = senderGUID,
            chatLineID = chatLineID,
            previousCustomer = wasPreviousCustomer,
        })
        OpenOrRefreshIncomingWhisperChat(resolvedPlayer)
    end
end

local function RecordBNetWhisperEvent(event, message, otherPlayer, ...)
    local bnetAccountID = ExtractBNetSenderID(...)
    local chatLineID = ExtractChatLineID(...)
    if IsBearMinimumCustomerIgnored(otherPlayer, { bnSenderID = bnetAccountID, bnetDisplayName = otherPlayer, chatLineID = chatLineID }) then
        return
    end

    if event == "CHAT_MSG_BN_WHISPER" and COS_BenchListPolicyBlocksIncomingWhisper then
        local blocked = COS_BenchListPolicyBlocksIncomingWhisper(otherPlayer, { event = event, channelKey = "BN_WHISPER", bnSenderID = bnetAccountID, bnetDisplayName = otherPlayer, chatLineID = chatLineID })
        if blocked then
            return
        end
    end

    local bnetGameInfo = COS_ResolveBNetGameCharacterInfo and COS_ResolveBNetGameCharacterInfo(bnetAccountID) or nil
    local activeFullName = bnetGameInfo and StripChatMarkup(bnetGameInfo.fullName or "") or ""
    local existingRecord = bnetAccountID and COS_FindCustomerByBNetAccountID and COS_FindCustomerByBNetAccountID(bnetAccountID) or nil
    local customerName = activeFullName ~= "" and activeFullName or (existingRecord and existingRecord.name) or NormalizeBNetDisplayName(otherPlayer, bnetAccountID)
    local wasPreviousCustomer = COS_IsPreviousCustomer and COS_IsPreviousCustomer(customerName) or false
    local direction = event == "CHAT_MSG_BN_WHISPER_INFORM" and "out" or "in"
    local record

    if COS_RecordCustomerWhisper then
        record = COS_RecordCustomerWhisper(customerName, message, direction, time and time() or 0, {
            conversationType = "bnet",
            replyTransport = "bnet",
            bnSenderID = bnetAccountID,
            bnetDisplayName = StripChatMarkup(otherPlayer),
            chatLineID = chatLineID,
            bnetCharacterName = bnetGameInfo and bnetGameInfo.characterName or nil,
            bnetRealmName = bnetGameInfo and bnetGameInfo.realmName or nil,
            bnetFullName = bnetGameInfo and bnetGameInfo.fullName or nil,
            bnetGameAccountID = bnetGameInfo and bnetGameInfo.gameAccountID or nil,
            bnetClass = bnetGameInfo and bnetGameInfo.classToken or nil,
        })
        if record and record.name and record.name ~= "" then
            customerName = record.name
        end
    end

    if direction == "in" and COS_BenchListPolicyBlocksIncomingWhisper then
        local blocked = COS_BenchListPolicyBlocksIncomingWhisper(customerName, { event = event, channelKey = "BN_WHISPER", bnSenderID = bnetAccountID, bnetDisplayName = otherPlayer, chatLineID = chatLineID, record = record })
        if blocked then
            return
        end
    end

    if direction == "in" and TriggerRoutedWhisperAlert then
        TriggerRoutedWhisperAlert(customerName, { event = event, channelKey = "BN_WHISPER", bnSenderID = bnetAccountID, bnetDisplayName = otherPlayer, chatLineID = chatLineID, record = record, source = "bnet_whisper" })
    end

    if direction == "out" and COS_MarkMatchedMessagesForCustomerResponded then
        COS_MarkMatchedMessagesForCustomerResponded(customerName)
    end

    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    ScheduleOpenChatWorkspaceRefresh(customerName)

    if direction == "in" then
        local readyHandled = false
        if COS_HandleCustomerReadyReply then
            readyHandled = COS_HandleCustomerReadyReply(customerName, message, {
                conversationType = "bnet",
                replyTransport = "bnet",
                bnetAccountID = bnetAccountID,
                bnSenderID = bnetAccountID,
                chatLineID = chatLineID,
            }) and true or false
        end

        if COS_ShowWhisperAlert and not readyHandled then
            COS_ShowWhisperAlert(customerName, message, record)
        end

        TryHandlePrivateCraftWhisper(event, message, customerName, record, {
            conversationType = "bnet",
            replyTransport = "bnet",
            bnetAccountID = bnetAccountID,
            chatLineID = chatLineID,
            previousCustomer = wasPreviousCustomer,
        })
        OpenOrRefreshIncomingWhisperChat(customerName)
    end
end

StripChatMarkup = function(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("%s*[◆◇★☆✦✧♦◊❖✪✹✸]+%s*$", "")
    return Trim(text)
end

ExtractItemLink = function(text)
    return tostring(text or ""):match("(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r)")
end

local function BearMinimumChannelDisplayFilter(_, event, message, sender, ...)
    local channelName, matchedKeyword = GetHandledChannelMatch(message, ...)
    if not channelName or not matchedKeyword then
        return false
    end

    local senderGUID = ExtractSenderGUID(...)
    local chatLineID = ExtractChatLineID(...)
    if IsBearMinimumCustomerIgnored(sender, { senderGUID = senderGUID, chatLineID = chatLineID }) then
        return true
    end

    if not ShouldVisuallySuppressBearMinimumChat() then
        return false
    end

    COS_HandleChatMessage(event, message, sender, ...)
    return true
end

local function BearMinimumWhisperDisplayFilter(_, _, _, otherPlayer, ...)
    otherPlayer = Trim(otherPlayer)
    if otherPlayer == "" then
        return false
    end

    local senderGUID = ExtractSenderGUID(...)
    local chatLineID = ExtractChatLineID(...)
    if IsBearMinimumCustomerIgnored(otherPlayer, { senderGUID = senderGUID, chatLineID = chatLineID }) then
        return true
    end

    if not ShouldVisuallySuppressBearMinimumChat() then
        return false
    end

    -- BearMinimum Chat is now the private-message surface. Hide normal
    -- inbound/outbound whispers from Blizzard chat frames after OrderScout has
    -- recorded them through the event handler.
    return true
end

local function BearMinimumBNetWhisperDisplayFilter(_, _, _, otherPlayer, ...)
    otherPlayer = Trim(otherPlayer)
    if otherPlayer == "" then
        return false
    end

    local bnetAccountID = ExtractBNetSenderID(...)
    local chatLineID = ExtractChatLineID(...)
    if IsBearMinimumCustomerIgnored(otherPlayer, { bnSenderID = bnetAccountID, bnetDisplayName = otherPlayer, chatLineID = chatLineID }) then
        return true
    end

    if not ShouldVisuallySuppressBearMinimumChat() then
        return false
    end

    -- Battle.net whispers are recorded in BearMinimum Chat and should not also
    -- be duplicated in Blizzard chat frames.
    return true
end

local function BearMinimumSystemDisplayFilter(_, _, message)
    if not ShouldVisuallySuppressBearMinimumChat() then
        return false
    end

    if BearMinimum_OrderScout_RecordPersonalCraftingOrderSystemMessage(message) then
        return true
    end

    if BearMinimum_OrderScout_RecordPersonalCraftingOrderReceivedSystemMessage(message) then
        return false
    end

    return false
end

local function ExtractPlayerNameFromItemRef(linkData, linkText)
    local link = tostring(linkData or "")
    local name = link:match("^player:([^:]+)")
    if not name then
        name = link:match("^BNplayer:([^:]+)")
    end
    if not name then
        name = link:match("^BNplayerCommunity:([^:]+)")
    end

    if (not name or name == "") and linkText then
        local text = StripChatMarkup(linkText)
        name = text:match("%[([^%]]+)%]") or text
    end

    name = Trim(name)
    if name == "" then
        return nil
    end

    return name
end

local function FocusBearMinimumReplyBoxSoon()
    local function FocusNow()
        if BearMinimum_OrderScout_FocusMessageInput then
            BearMinimum_OrderScout_FocusMessageInput()
        elseif COS_FocusCustomerReplyBox then
            COS_FocusCustomerReplyBox()
        end
    end

    FocusNow()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, FocusNow)
        C_Timer.After(0.03, FocusNow)
        C_Timer.After(0.10, FocusNow)
        C_Timer.After(0.25, FocusNow)
    end
end

local lastCombatOpenWarning = 0
local function OpenBearMinimumPrivateChat(name, focusReplyBox, initialText)
    name = Trim(StripChatMarkup(name))
    if name == "" then
        return false
    end

    if InCombatLockdown and InCombatLockdown() then
        local now = time and time() or 0
        if BearMinimum and BearMinimum.Print and (lastCombatOpenWarning <= 0 or (now - lastCombatOpenWarning) > 5) then
            BearMinimum.Print("Chat: BearMinimum cannot open a whisper conversation while in combat.")
            lastCombatOpenWarning = now
        end
        return true
    end

    if BearMinimum_OpenCommunitiesWhisperConversation then
        if BearMinimum_OpenCommunitiesWhisperConversation(name, focusReplyBox ~= false, nil, initialText) then
            return true
        end
    end

    if BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper then
        BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper(name)
    elseif BearMinimum_OrderScout_OpenCustomerHistory then
        BearMinimum_OrderScout_OpenCustomerHistory(name, true)
    else
        return false
    end

    if focusReplyBox then
        FocusBearMinimumReplyBoxSoon()
    end
    return true
end

function COS_OpenPrivateChatInBearMinimum(name, focusReplyBox)
    return OpenBearMinimumPrivateChat(name, focusReplyBox ~= false)
end

local privateChatHooksInstalled = false
local originalChatFrameSendTell
local originalSendTell
local originalSendTellWithMessage
local function RegisterPrivateChatRoutingHooks()
    if privateChatHooksInstalled then
        return
    end

    privateChatHooksInstalled = true

    -- Zero-taint hook: never overwrite Blizzard's global whisper functions
    -- (overwriting ChatFrame_SendTell/SendTell/SendTellWithMessage taints whispers in PvP).
    if type(hooksecurefunc) == "function" and type(ChatFrame_SendTell) == "function" then
        hooksecurefunc("ChatFrame_SendTell", function(name)
            if not (InCombatLockdown and InCombatLockdown()) and not (C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()) then
                pcall(OpenBearMinimumPrivateChat, name, true)
            end
        end)
    end
    if true then return end

    if type(ChatFrame_SendTell) == "function" then
        originalChatFrameSendTell = ChatFrame_SendTell
        ChatFrame_SendTell = function(name, ...)
            if OpenBearMinimumPrivateChat(name, true) then
                return
            end
            return originalChatFrameSendTell(name, ...)
        end
    end

    if type(SendTell) == "function" then
        originalSendTell = SendTell
        SendTell = function(name, ...)
            if OpenBearMinimumPrivateChat(name, true) then
                return
            end
            return originalSendTell(name, ...)
        end
    end

    if type(SendTellWithMessage) == "function" then
        originalSendTellWithMessage = SendTellWithMessage
        SendTellWithMessage = function(name, text, ...)
            if OpenBearMinimumPrivateChat(name, true, text) then
                return
            end
            return originalSendTellWithMessage(name, text, ...)
        end
    end
end

local function RegisterChatDisplayFilters()
    if chatFiltersRegistered or not ChatFrame_AddMessageEventFilter then
        RegisterPrivateChatRoutingHooks()
        return
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", BearMinimumChannelDisplayFilter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", BearMinimumWhisperDisplayFilter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER_INFORM", BearMinimumWhisperDisplayFilter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_BN_WHISPER", BearMinimumBNetWhisperDisplayFilter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_BN_WHISPER_INFORM", BearMinimumBNetWhisperDisplayFilter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", BearMinimumSystemDisplayFilter)
    RegisterPrivateChatRoutingHooks()
    chatFiltersRegistered = true
end

function COS_InitScanner()
    if initialized then
        return
    end

    initialized = true
    RegisterChatDisplayFilters()
    scannerFrame:RegisterEvent("CHAT_MSG_CHANNEL")
    scannerFrame:RegisterEvent("CHAT_MSG_WHISPER")
    scannerFrame:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
    scannerFrame:RegisterEvent("CHAT_MSG_BN_WHISPER")
    scannerFrame:RegisterEvent("CHAT_MSG_BN_WHISPER_INFORM")
    scannerFrame:RegisterEvent("CHAT_MSG_SYSTEM")
    scannerFrame:RegisterEvent("CRAFTINGORDERS_DISPLAY_CRAFTER_FULFILLED_MSG")
    scannerFrame:SetScript("OnEvent", function(_, event, message, sender, ...)
        if event == "CHAT_MSG_CHANNEL" then
            if not IsOrderScoutInstanceSuspended() then
                COS_HandleChatMessage(event, message, sender, ...)
            end
        elseif event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then
            RecordWhisperEvent(event, message, sender, ...)
        elseif event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" then
            RecordBNetWhisperEvent(event, message, sender, ...)
        elseif event == "CHAT_MSG_SYSTEM" then
            if not BearMinimum_OrderScout_RecordPersonalCraftingOrderSystemMessage(message) then
                BearMinimum_OrderScout_RecordPersonalCraftingOrderReceivedSystemMessage(message)
            end
        elseif event == "CRAFTINGORDERS_DISPLAY_CRAFTER_FULFILLED_MSG" then
            BearMinimum_OrderScout_RecordPersonalCraftingOrderFulfilledEvent(message, sender, ...)
        end
    end)
end