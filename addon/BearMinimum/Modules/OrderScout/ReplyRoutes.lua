-- OrderScout route/reply helper utilities.
-- Split out of CraftResolver to keep Lua top-level local pressure low.

local Trim = BearMinimum.Trim
local StripOutgoingChatEscapes = COS_StripOutgoingChatEscapes
local CleanItemDisplayLabel = COS_CleanItemDisplayLabel
local GetSnapshotItemDisplayLabel = COS_GetSnapshotItemDisplayLabel
local GetRouteItemDisplayLabel = COS_GetRouteItemDisplayLabel
local GetRouteToonDisplayLabel = COS_GetRouteToonDisplayLabel
local NormalizeKey = COS_NormalizeKey
local SAFE_OUTGOING_WHISPER_CHUNK_LENGTH = COS_SAFE_OUTGOING_WHISPER_CHUNK_LENGTH

local function GetCurrentPlayerCharacterName()
    local name = UnitName and UnitName("player") or ""
    return StripOutgoingChatEscapes(name)
end


local function GetSnapshotItemRoutes(snapshot)
    local routes = {}
    if type(snapshot) ~= "table" then
        return routes
    end

    if type(snapshot.itemRoutes) == "table" and #snapshot.itemRoutes > 0 then
        for _, route in ipairs(snapshot.itemRoutes) do
            if type(route) == "table" and route.sendable ~= false then
                table.insert(routes, route)
            end
        end
        if #routes > 0 then
            return routes
        end
    end

    if snapshot.hasMatches then
        local route = {
            item = GetSnapshotItemDisplayLabel(snapshot),
            query = snapshot.query,
            toon = "",
            profession = StripOutgoingChatEscapes(snapshot.professionName),
            bestMatchType = snapshot.bestMatchType,
            characterName = snapshot.characterName,
            characterKey = snapshot.characterKey,
            realm = snapshot.realm,
            isCurrentCharacter = snapshot.bestMatchType == "current_character",
            isAlt = snapshot.bestMatchType == "alt",
            sendable = snapshot.craftable ~= false and snapshot.disabled ~= true and snapshot.maxRankCraftable == true,
        }

        route.toon = GetRouteToonDisplayLabel(route)
        if route.toon == "" and snapshot.bestMatchType == "current_character" then
            route.toon = GetCurrentPlayerCharacterName()
        end
        if route.item == "" then
            route.item = CleanItemDisplayLabel(snapshot.query)
        end

        table.insert(routes, route)
    end

    return routes
end

local function GetUniqueRouteValues(routes, fieldName)
    local values = {}
    local seen = {}
    for _, route in ipairs(routes or {}) do
        local value = Trim(route and route[fieldName])
        local key = NormalizeKey(value)
        if value ~= "" and not seen[key] then
            seen[key] = true
            table.insert(values, value)
        end
    end
    return values
end

local function FormatRouteItemList(routes)
    local items = {}
    local seen = {}
    for _, route in ipairs(routes or {}) do
        local item = Trim(route and (route.item or GetRouteItemDisplayLabel(route)))
        local key = NormalizeKey(item)
        if item ~= "" and not seen[key] then
            seen[key] = true
            table.insert(items, item)
        end
    end

    if #items == 0 then
        return ""
    end
    if #items == 1 then
        return items[1]
    end
    if #items == 2 then
        return items[1] .. " and " .. items[2]
    end

    local last = table.remove(items)
    return table.concat(items, ", ") .. ", and " .. last
end

local function BuildRouteListText(routes)
    local parts = {}
    for _, route in ipairs(routes or {}) do
        local item = Trim(route and (route.item or GetRouteItemDisplayLabel(route)))
        if item == "" then
            item = "that item"
        end
        local toon = Trim(route and route.toon)
        if toon == "" then
            toon = "the correct character"
        end
        table.insert(parts, item .. " to " .. toon)
    end

    return table.concat(parts, "; ")
end

local function GetMultiToonRouteGroups(snapshot)
    local routes = GetSnapshotItemRoutes(snapshot)
    if #routes <= 1 then
        return nil
    end

    local groups = {}
    local orderedGroups = {}
    for _, route in ipairs(routes) do
        local toon = Trim(route and route.toon)
        if toon == "" then
            toon = "the correct character"
        end

        local toonKey = NormalizeKey(toon)
        if toonKey == "" then
            toonKey = tostring(#orderedGroups + 1)
        end

        local group = groups[toonKey]
        if not group then
            group = {
                toon = toon,
                items = {},
                seenItems = {},
            }
            groups[toonKey] = group
            table.insert(orderedGroups, group)
        end

        local item = Trim(route and (route.item or GetRouteItemDisplayLabel(route)))
        if item == "" then
            item = "that item"
        end
        item = StripOutgoingChatEscapes(item)

        local itemKey = NormalizeKey(item)
        if itemKey ~= "" and not group.seenItems[itemKey] then
            group.seenItems[itemKey] = true
            table.insert(group.items, item)
        end
    end

    if #orderedGroups <= 1 then
        return nil
    end

    return orderedGroups
end

local function AppendHumanCraftRouteLines(messages, toon, items, maxLength)
    maxLength = tonumber(maxLength) or SAFE_OUTGOING_WHISPER_CHUNK_LENGTH
    toon = Trim(toon)
    if toon == "" then
        toon = "the correct character"
    end

    local prefix = toon .. ": "
    local maxItemLength = math.max(12, maxLength - #prefix - 1)
    local line = ""

    for _, rawItem in ipairs(items or {}) do
        local item = Trim(rawItem)
        if item == "" then
            item = "that item"
        end
        if #item > maxItemLength then
            item = TruncateText(item, maxItemLength)
        end

        if line == "" then
            line = prefix .. item
        else
            local candidate = line .. ", " .. item
            if #candidate + 1 <= maxLength then
                line = candidate
            else
                table.insert(messages, line .. ".")
                line = prefix .. item
            end
        end
    end

    if line ~= "" then
        table.insert(messages, line .. ".")
    end
end

local function BuildRouteInstructionText(snapshot)
    local routes = GetSnapshotItemRoutes(snapshot)
    if #routes == 0 then
        return ""
    end

    local toonValues = GetUniqueRouteValues(routes, "toon")
    if #routes == 1 then
        local toon = Trim(routes[1].toon)
        if toon == "" then
            toon = "the correct toon"
        end
        return "Send to " .. toon .. ". Let me know if you do."
    end

    if #toonValues == 1 then
        return "Send to " .. toonValues[1] .. ". Let me know if you do."
    end

    local routeList = BuildRouteListText(routes)
    if routeList == "" then
        return "Send those to the right toons. Let me know if you do."
    end

    return "Send those to: " .. routeList .. ". Let me know if you do."
end


COS_GetCurrentPlayerCharacterName = GetCurrentPlayerCharacterName
COS_GetSnapshotItemRoutes = GetSnapshotItemRoutes
COS_GetUniqueRouteValues = GetUniqueRouteValues
COS_FormatRouteItemList = FormatRouteItemList
COS_BuildRouteListText = BuildRouteListText
COS_GetMultiToonRouteGroups = GetMultiToonRouteGroups
COS_AppendHumanCraftRouteLines = AppendHumanCraftRouteLines
COS_BuildRouteInstructionText = BuildRouteInstructionText
