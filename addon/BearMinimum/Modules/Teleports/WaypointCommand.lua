BearMinimum = BearMinimum or {}

local function Trim(value)
    if value == nil then return "" end
    return tostring(value):gsub("^%s+", ""):gsub("%s+$", "")
end

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd200BearMinimum:|r " .. message)
    end
end

local function Usage()
    Print("Usage: /way [#mapID or zone] x y [description] (also /ttway)")
end

local function ParseCoordinates(message)
    local xText, yText, tail = message:match("^(%d+%.?%d*)%s*,%s*(%d+%.?%d*)(.*)$")
    if not xText then
        xText, yText, tail = message:match("^(%d+%.?%d*)%s+(%d+%.?%d*)(.*)$")
    end
    if not xText or (tail ~= "" and not tail:match("^%s")) then return end
    return tonumber(xText), tonumber(yText), Trim(tail)
end

local function CurrentMap()
    if C_Map and C_Map.GetBestMapForUnit then
        return C_Map.GetBestMapForUnit("player")
    end
end

local function MapInfo(mapID)
    if C_Map and C_Map.GetMapInfo and mapID then
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        if ok then return info end
    end
end

local function ResolveZone(name, currentMapID, maps)
    local key = name:lower()
    local current = MapInfo(currentMapID)
    if current and current.name and current.name:lower() == key then
        return currentMapID
    end
    local found, ids = {}, {}
    for _, info in ipairs(maps) do
        if info.name and info.mapID and info.name:lower() == key and not found[info.mapID] then
            found[info.mapID] = true
            ids[#ids + 1] = info.mapID
        end
    end
    if #ids == 1 then return ids[1] end
    if #ids > 1 then
        table.sort(ids)
        return nil, "ambiguous zone '" .. name .. "'; use #mapID (" .. table.concat(ids, ", ") .. ")."
    end
end

local function ParseWaypoint(message)
    message = Trim(message)
    local explicit, rest = message:match("^#(%d+)%s+(.+)$")
    if explicit then
        local x, y, description = ParseCoordinates(rest)
        return tonumber(explicit), x, y, description
    elseif message:sub(1, 1) == "#" then
        return
    end

    -- An unprefixed ID above 100 cannot be a valid first coordinate.
    -- For all other map IDs, # is required to avoid changing legacy input.
    local bare, bareRest = message:match("^(%d+)%s+(.+)$")
    if bare and tonumber(bare) > 100 then
        local x, y, description = ParseCoordinates(bareRest)
        return tonumber(bare), x, y, description
    end

    local x, y, description = ParseCoordinates(message)
    if x and y then return CurrentMap(), x, y, description end

    -- Query the native map hierarchy only on a named-zone command.
    local maps = {}
    if C_Map and C_Map.GetMapChildrenInfo then
        local ok, children = pcall(C_Map.GetMapChildrenInfo, 946, nil, true)
        if ok and type(children) == "table" then maps = children end
    end
    local currentMapID = CurrentMap()
    local start = 1
    local sawCoordinates = false
    while true do
        local boundary, digit = message:find("%s+%d", start)
        if not boundary then break end
        local zone = Trim(message:sub(1, boundary - 1))
        x, y, description = ParseCoordinates(message:sub(digit))
        if zone ~= "" and x and y then
            sawCoordinates = true
            local mapID, problem = ResolveZone(zone, currentMapID, maps)
            if mapID then return mapID, x, y, description end
            if problem then return nil, nil, nil, nil, problem end
        end
        start = digit + 1
    end
    if sawCoordinates then
        return nil, nil, nil, nil, "zone not found; use its exact local name or #mapID."
    end
end

local function SetWaypoint(message)
    local mapID, x, y, description, problem = ParseWaypoint(message)
    if problem then Print(problem); return end
    if not x or not y then Usage(); return end
    if x < 0 or x > 100 or y < 0 or y > 100 then
        Print("coordinates must be between 0 and 100.")
        return
    end
    if not C_Map or not C_Map.SetUserWaypoint or not UiMapPoint or not UiMapPoint.CreateFromCoordinates then
        Print("waypoints are not available here.")
        return
    end
    if not mapID then
        Print("no current map is available for a waypoint.")
        return
    end
    local info = MapInfo(mapID)
    if not info then
        Print("unknown map ID; use a valid #mapID.")
        return
    end
    if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapID) then
        Print("native waypoints are not available on that map.")
        return
    end
    local point = UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100)
    if not point then
        Print("could not create that waypoint.")
        return
    end
    local ok = pcall(C_Map.SetUserWaypoint, point)
    if not ok then
        Print("could not set that waypoint.")
        return
    end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    local label = description ~= "" and (" - " .. description:gsub("|", "||")) or ""
    Print(string.format("waypoint set to %s %.1f %.1f%s.", info.name or ("#" .. mapID), x, y, label))
end

-- Do not register a competing /way alias if TomTom is enabled, including
-- when it has not loaded yet. /ttway always remains BearMinimum-owned.
local function TomTomOwnsWay()
    if not C_AddOns then return false end
    if C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("TomTom") then return true end
    if C_AddOns.GetAddOnEnableState then
        local character = UnitName and UnitName("player")
        local ok, state = pcall(C_AddOns.GetAddOnEnableState, "TomTom", character)
        if ok and type(state) == "number" and state > 0 then return true end
    end
    return false
end

if TomTomOwnsWay() then
    -- [removed slash] SLASH_BEARMINIMUM_BEARMINIMUM_WAY1 = "/ttway"
else
    SLASH_BEARMINIMUM_BEARMINIMUM_WAY1 = "/way"
    -- [removed slash] SLASH_BEARMINIMUM_BEARMINIMUM_WAY2 = "/ttway"
end
SlashCmdList.BEARMINIMUM_BEARMINIMUM_WAY = SetWaypoint
