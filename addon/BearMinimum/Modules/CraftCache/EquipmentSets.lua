BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local CACHE_TTL = 5
local cacheBuiltAt = 0
local cacheByItemID = {}

local function Now()
    if GetTime then return GetTime() or 0 end
    return 0
end

local function AddSetName(map, itemID, setName, setOrder)
    itemID = tonumber(itemID or 0) or 0
    if itemID <= 0 then return end
    setName = tostring(setName or "")
    if setName == "" then setName = "Equipment Set" end

    local list = map[itemID]
    if not list then
        list = {}
        map[itemID] = list
    end

    for _, existing in ipairs(list) do
        if existing.name == setName then return end
    end
    list[#list + 1] = { name = setName, order = tonumber(setOrder or 9999) or 9999 }
end

local function SortSetNameLists(map)
    for _, list in pairs(map) do
        table.sort(list, function(a, b)
            local ao = tonumber(a and a.order or 9999) or 9999
            local bo = tonumber(b and b.order or 9999) or 9999
            if ao ~= bo then return ao < bo end
            return tostring(a and a.name or "") < tostring(b and b.name or "")
        end)
    end
end

local function GetSetName(setID)
    if C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetInfo) == "function" then
        local ok, name = pcall(C_EquipmentSet.GetEquipmentSetInfo, setID)
        if ok and name then return tostring(name) end
    end
    if type(GetEquipmentSetInfo) == "function" then
        local ok, name = pcall(GetEquipmentSetInfo, setID)
        if ok and name then return tostring(name) end
    end
    return ""
end

local function GetSetItemIDs(setID)
    if C_EquipmentSet and type(C_EquipmentSet.GetItemIDs) == "function" then
        local ok, itemIDs = pcall(C_EquipmentSet.GetItemIDs, setID)
        if ok and type(itemIDs) == "table" then return itemIDs end
    end
    if type(GetEquipmentSetItemIDs) == "function" then
        local ok, itemIDs = pcall(GetEquipmentSetItemIDs, setID)
        if ok and type(itemIDs) == "table" then return itemIDs end
    end
    return nil
end

local function GetSetIDs()
    if C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetIDs) == "function" then
        local ok, setIDs = pcall(C_EquipmentSet.GetEquipmentSetIDs)
        if ok and type(setIDs) == "table" then return setIDs end
    end
    if type(GetEquipmentSetIDs) == "function" then
        local ok, setIDs = pcall(GetEquipmentSetIDs)
        if ok and type(setIDs) == "table" then return setIDs end
    end
    return nil
end

local function BuildEquipmentSetCache(force)
    local now = Now()
    if force ~= true and cacheBuiltAt > 0 and (now - cacheBuiltAt) < CACHE_TTL then return cacheByItemID end

    local map = {}
    local setIDs = GetSetIDs()
    if type(setIDs) == "table" then
        local orderedSets = {}
        for _, setID in ipairs(setIDs) do
            orderedSets[#orderedSets + 1] = { id = setID, name = GetSetName(setID) }
        end
        table.sort(orderedSets, function(a, b)
            if tostring(a.name or "") ~= tostring(b.name or "") then return tostring(a.name or "") < tostring(b.name or "") end
            return tostring(a.id or "") < tostring(b.id or "")
        end)

        for setOrder, setInfo in ipairs(orderedSets) do
            local itemIDs = GetSetItemIDs(setInfo.id)
            if type(itemIDs) == "table" then
                for _, itemID in pairs(itemIDs) do
                    AddSetName(map, itemID, setInfo.name, setOrder)
                end
            end
        end
    end

    SortSetNameLists(map)
    cacheByItemID = map
    cacheBuiltAt = now
    return cacheByItemID
end

function CCACHE_ClearEquipmentSetTooltipCache()
    cacheBuiltAt = 0
    cacheByItemID = {}
end

function CCACHE_GetEquipmentSetNamesForItem(item)
    if type(item) ~= "table" then return nil end
    local itemID = tonumber(item.itemID or 0) or 0
    if itemID <= 0 then return nil end

    local equipLoc = tostring(item.equipLoc or "")
    if item.isGear ~= true and equipLoc == "" then return nil end

    local list = BuildEquipmentSetCache(false)[itemID]
    if type(list) ~= "table" or #list <= 0 then return nil end

    local names = {}
    for _, setInfo in ipairs(list) do
        local name = tostring(setInfo and setInfo.name or "")
        if name ~= "" then names[#names + 1] = name end
    end
    if #names <= 0 then return nil end
    return names
end

function CCACHE_GetEquipmentSetSortInfoForItem(item)
    if type(item) ~= "table" then return nil end
    local itemID = tonumber(item.itemID or 0) or 0
    if itemID <= 0 then return nil end

    local equipLoc = tostring(item.equipLoc or "")
    if item.isGear ~= true and equipLoc == "" then return nil end

    local list = BuildEquipmentSetCache(false)[itemID]
    if type(list) ~= "table" or #list <= 0 then return nil end
    return list[1]
end

function CCACHE_AddEquipmentSetTooltipLines(item)
    if not GameTooltip then return end
    local names = CCACHE_GetEquipmentSetNamesForItem(item)
    if type(names) ~= "table" or #names <= 0 then return end

    GameTooltip:AddLine(" ")
    if #names == 1 then
        GameTooltip:AddDoubleLine("Equipment Set", names[1], 1, 0.82, 0, 0.9, 0.9, 0.9)
    else
        GameTooltip:AddLine("Equipment Sets", 1, 0.82, 0)
        for _, name in ipairs(names) do
            GameTooltip:AddLine(tostring(name), 0.9, 0.9, 0.9, true)
        end
    end
end

local events = CreateFrame and CreateFrame("Frame") or nil
if events then
    events:RegisterEvent("EQUIPMENT_SETS_CHANGED")
    events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    events:SetScript("OnEvent", function()
        CCACHE_ClearEquipmentSetTooltipCache()
    end)
end
