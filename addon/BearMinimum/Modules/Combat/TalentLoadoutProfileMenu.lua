-- nested Default Gear Set configuration inside the existing Talent Loadout menu.
-- The existing loadout radio remains the action that changes talents. This module only
-- adds a submenu to that same row; selecting a default records the mapping and does not
-- equip gear immediately.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Profiles = Runtime.TalentLoadoutProfiles
local registered = false

local SafeCall = BM_SafeCall

local function NormalizeID(value)
    if value == nil then return nil end
    return tonumber(value) or tostring(value)
end

local function SameID(a, b)
    if a == nil or b == nil then return a == b end
    return tostring(a) == tostring(b)
end

local Trim = BM_Trim

local function GetElementText(description)
    if not description then return "" end
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local text = SafeCall(MenuUtil.GetElementText, description)
        if text ~= nil then return Trim(text) end
    end
    return Trim(description.text)
end

local function GetMenuRefreshResponse()
    if type(MenuResponse) == "table" and MenuResponse.Refresh ~= nil then
        return MenuResponse.Refresh
    end
    if type(Menu) == "table" and type(Menu.Response) == "table" and Menu.Response.Refresh ~= nil then
        return Menu.Response.Refresh
    end
    return nil
end

local function GetEquipmentSets()
    local sets = {}
    if not C_EquipmentSet or type(C_EquipmentSet.GetEquipmentSetIDs) ~= "function"
        or type(C_EquipmentSet.GetEquipmentSetInfo) ~= "function" then
        return sets
    end

    local ids = SafeCall(C_EquipmentSet.GetEquipmentSetIDs)
    if type(ids) ~= "table" then return sets end
    for _, id in ipairs(ids) do
        local name, icon, returnedSetID = SafeCall(C_EquipmentSet.GetEquipmentSetInfo, id)
        name = Trim(name)
        if name ~= "" then
            sets[#sets + 1] = {
                id = NormalizeID(returnedSetID or id),
                name = name,
                icon = icon,
            }
        end
    end
    table.sort(sets, function(a, b)
        return tostring(a.name):lower() < tostring(b.name):lower()
    end)
    return sets
end

local function SetDefault(loadoutID, setID)
    if type(Profiles) ~= "table" or type(Profiles.SetDefaultEquipmentSetID) ~= "function" then return nil end
    if Profiles:SetDefaultEquipmentSetID(loadoutID, setID) then
        return GetMenuRefreshResponse()
    end
    return nil
end

local function AddDefaultGearSetSubmenu(loadoutRow, loadout)
    if not loadoutRow or not loadout or type(loadoutRow.CreateRadio) ~= "function" then return end
    if type(loadoutRow.CreateTitle) == "function" then
        loadoutRow:CreateTitle("Default Gear Set")
    end

    loadoutRow:CreateRadio("None", function()
        return type(Profiles) == "table"
            and type(Profiles.GetDefaultEquipmentSetID) == "function"
            and Profiles:GetDefaultEquipmentSetID(loadout.id) == nil
    end, function()
        return SetDefault(loadout.id, nil)
    end)

    for _, set in ipairs(GetEquipmentSets()) do
        loadoutRow:CreateRadio(set.name, function()
            if type(Profiles) ~= "table" or type(Profiles.GetDefaultEquipmentSetID) ~= "function" then return false end
            return SameID(Profiles:GetDefaultEquipmentSetID(loadout.id), set.id)
        end, function()
            return SetDefault(loadout.id, set.id)
        end)
    end
end

local function FindTalentLoadoutMenu(rootDescription)
    if not rootDescription or type(rootDescription.EnumerateElementDescriptions) ~= "function" then return nil end
    for _, description in rootDescription:EnumerateElementDescriptions() do
        if GetElementText(description) == "Talent Loadout" then return description end
    end
    return nil
end

local function AddProfileSubmenus(rootDescription)
    if type(Profiles) ~= "table" or type(Profiles.GetCurrentLoadouts) ~= "function" then return end
    local talentMenu = FindTalentLoadoutMenu(rootDescription)
    if not talentMenu or type(talentMenu.EnumerateElementDescriptions) ~= "function" then return end

    local rowsByName = {}
    for _, child in talentMenu:EnumerateElementDescriptions() do
        local text = GetElementText(child)
        if text ~= "" then
            rowsByName[text] = rowsByName[text] or {}
            rowsByName[text][#rowsByName[text] + 1] = child
        end
    end

    for _, loadout in ipairs(Profiles:GetCurrentLoadouts()) do
        local rows = rowsByName[tostring(loadout.name)]
        local row = type(rows) == "table" and table.remove(rows, 1) or nil
        if row then AddDefaultGearSetSubmenu(row, loadout) end
    end
end

local function Register()
    if registered then return end
    registered = true
    if not Menu or type(Menu.ModifyMenu) ~= "function" then return end

    for _, tag in ipairs({ "MENU_UNIT_SELF", "MENU_UNIT_RAID_PLAYER" }) do
        pcall(Menu.ModifyMenu, tag, function(_, rootDescription)
            AddProfileSubmenus(rootDescription)
        end)
    end
end

Register()
