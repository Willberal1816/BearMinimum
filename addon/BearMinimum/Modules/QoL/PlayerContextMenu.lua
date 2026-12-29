-- BearMinimum: BearMinimum Player Context Menu
-- Adds safe, always-on character convenience entries to Blizzard's modern player context menu.

BearMinimum = BearMinimum or {}

local PlayerContextMenu = BearMinimum.PlayerContextMenu or {}
BearMinimum.PlayerContextMenu = PlayerContextMenu

local registered
local GetMenuRefreshResponse

local MENU_TAGS = {
    { tag = "MENU_UNIT_SELF", requiresSelfContext = true },
    { tag = "MENU_UNIT_RAID_PLAYER", requiresSelfContext = false },
}

local function Trim(value)
    if BearMinimum and BearMinimum.Trim then return BearMinimum.Trim(value) end
    return tostring(value or ""):match("^%s*(.-)%s*$") or ""
end

local function Print(message)
    if BearMinimum and BearMinimum.Print then
        BearMinimum.Print(message)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("BearMinimum: " .. tostring(message))
    end
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    return pcall(fn, ...)
end

local function IsSelfContext(contextData)
    if type(contextData) ~= "table" then return true end
    local unit = Trim(contextData.unit or contextData.unitToken or "")
    if unit == "" then return true end
    return unit == "player"
end

local function GetEquipmentSets()
    local sets = {}
    if not (C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetIDs) == "function") then
        return sets
    end

    local ok, ids = SafeCall(C_EquipmentSet.GetEquipmentSetIDs)
    if not ok or type(ids) ~= "table" then return sets end

    for _, id in ipairs(ids) do
        local name, icon, setID
        if type(C_EquipmentSet.GetEquipmentSetInfo) == "function" then
            local infoOK, a, b, c = SafeCall(C_EquipmentSet.GetEquipmentSetInfo, id)
            if infoOK then
                name = a
                icon = b
                setID = id or c
            end
        end
        name = Trim(name)
        if name ~= "" then
            sets[#sets + 1] = { id = setID or id, name = name, icon = icon }
        end
    end

    table.sort(sets, function(a, b) return tostring(a.name) < tostring(b.name) end)
    return sets
end

local pendingGearSetID
local gearSetEventFrame

local function GetEquipmentSetID(set)
    if not set then return nil end
    return tonumber(set.id) or set.id
end

local function IsEquipmentSetEquipped(set)
    if not set then return false end
    local setID = GetEquipmentSetID(set)
    if pendingGearSetID ~= nil then
        return setID == pendingGearSetID
    end
    if C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetInfo) == "function" and set.id then
        local ok, name, icon, returnedSetID, isEquipped = SafeCall(C_EquipmentSet.GetEquipmentSetInfo, set.id)
        if ok then return not not isEquipped end
    end
    return false
end

local function StopGearSetEventWatch()
    if gearSetEventFrame and type(gearSetEventFrame.UnregisterEvent) == "function" then
        pcall(gearSetEventFrame.UnregisterEvent, gearSetEventFrame, "EQUIPMENT_SWAP_FINISHED")
        pcall(gearSetEventFrame.UnregisterEvent, gearSetEventFrame, "EQUIPMENT_SETS_CHANGED")
    end
end

local function ConfirmPendingGearSet()
    if pendingGearSetID == nil then return true end
    if not (C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetInfo) == "function") then return false end
    local ok, name, icon, returnedSetID, isEquipped = SafeCall(C_EquipmentSet.GetEquipmentSetInfo, pendingGearSetID)
    if ok and isEquipped then
        pendingGearSetID = nil
        StopGearSetEventWatch()
        return true
    end
    return false
end

local function EnsureGearSetEventWatch()
    if not gearSetEventFrame and type(CreateFrame) == "function" then
        gearSetEventFrame = CreateFrame("Frame")
        if gearSetEventFrame then
            gearSetEventFrame:SetScript("OnEvent", function(_, event, success)
                if event == "EQUIPMENT_SWAP_FINISHED" and success == false then
                    pendingGearSetID = nil
                    StopGearSetEventWatch()
                    return
                end
                ConfirmPendingGearSet()
            end)
        end
    end
    if gearSetEventFrame and type(gearSetEventFrame.RegisterEvent) == "function" then
        pcall(gearSetEventFrame.RegisterEvent, gearSetEventFrame, "EQUIPMENT_SWAP_FINISHED")
        pcall(gearSetEventFrame.RegisterEvent, gearSetEventFrame, "EQUIPMENT_SETS_CHANGED")
    end
end

local function UseEquipmentSet(set)
    if not set then return false end
    if InCombatLockdown and InCombatLockdown() then
        Print("Cannot change gear sets while in combat.")
        return false
    end
    if not (C_EquipmentSet and type(C_EquipmentSet.UseEquipmentSet) == "function") then
        Print("Equipment set API is unavailable.")
        return false
    end

    pendingGearSetID = GetEquipmentSetID(set)
    EnsureGearSetEventWatch()

    local ok = pcall(C_EquipmentSet.UseEquipmentSet, set.id)
    if not ok then
        -- Some clients accept the set name rather than the set ID; retry defensively.
        ok = pcall(C_EquipmentSet.UseEquipmentSet, set.name)
    end
    if not ok then
        pendingGearSetID = nil
        StopGearSetEventWatch()
        Print("Unable to equip gear set: " .. tostring(set.name))
        return false
    end
    return true
end

local function AddGearSetMenu(rootDescription)
    if not rootDescription or type(rootDescription.CreateButton) ~= "function" then return end

    local sets = GetEquipmentSets()
    local gearMenu = rootDescription:CreateButton("Gear Set")
    if not gearMenu then return end

    if #sets == 0 then
        if type(gearMenu.CreateTitle) == "function" then
            gearMenu:CreateTitle("No gear sets found")
        elseif type(gearMenu.CreateButton) == "function" then
            gearMenu:CreateButton("No gear sets found", function() end)
        end
        return
    end

    for _, set in ipairs(sets) do
        if type(gearMenu.CreateRadio) == "function" then
            gearMenu:CreateRadio(set.name, function()
                return IsEquipmentSetEquipped(set)
            end, function()
                if UseEquipmentSet(set) then
                    return GetMenuRefreshResponse()
                end
                return nil
            end)
        else
            local label = set.name
            if IsEquipmentSetEquipped(set) then label = label .. " |cff00ff00(current)|r" end
            gearMenu:CreateButton(label, function()
                UseEquipmentSet(set)
            end)
        end
    end
end


local function GetNumSpecializationsSafe()
    if type(GetNumSpecializations) == "function" then
        local ok, count = SafeCall(GetNumSpecializations)
        count = ok and tonumber(count) or 0
        if count and count > 0 then return count end
    end
    if C_SpecializationInfo and type(C_SpecializationInfo.GetNumSpecializations) == "function" then
        local ok, count = SafeCall(C_SpecializationInfo.GetNumSpecializations)
        count = ok and tonumber(count) or 0
        if count and count > 0 then return count end
    end
    return 0
end

local function GetSpecializationInfoSafe(index)
    if type(GetSpecializationInfo) == "function" then
        local ok, id, name, description, icon = SafeCall(GetSpecializationInfo, index)
        if ok and Trim(name) ~= "" then
            return id, name, description, icon
        end
    end
    if C_SpecializationInfo and type(C_SpecializationInfo.GetSpecializationInfo) == "function" then
        local ok, id, name, description, icon = SafeCall(C_SpecializationInfo.GetSpecializationInfo, index)
        if ok and Trim(name) ~= "" then
            return id, name, description, icon
        end
    end
    return nil, nil, nil, nil
end

local function GetSpecializations()
    local specs = {}
    local numSpecs = GetNumSpecializationsSafe()
    if numSpecs <= 0 then return specs end

    local current
    if type(GetSpecialization) == "function" then
        local okCurrent, currentSpec = SafeCall(GetSpecialization)
        if okCurrent then current = tonumber(currentSpec) end
    elseif C_SpecializationInfo and type(C_SpecializationInfo.GetSpecialization) == "function" then
        local okCurrent, currentSpec = SafeCall(C_SpecializationInfo.GetSpecialization)
        if okCurrent then current = tonumber(currentSpec) end
    end

    for index = 1, numSpecs do
        local id, name, description, icon = GetSpecializationInfoSafe(index)
        name = Trim(name)
        if name ~= "" then
            specs[#specs + 1] = { index = index, id = id, name = name, icon = icon, current = current == index }
        end
    end

    return specs
end

local function PrepareForSpecializationChange()
    if InCombatLockdown and InCombatLockdown() then
        Print("Cannot change specialization while in combat.")
        return false
    end
    if UnitOnTaxi and UnitOnTaxi("player") then
        Print("Cannot change specialization while on a taxi.")
        return false
    end
    if UnitInVehicle and UnitInVehicle("player") then
        Print("Cannot change specialization while in a vehicle.")
        return false
    end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then
        Print("Cannot change specialization while dead or a ghost.")
        return false
    end

    if type(CancelShapeshiftForm) == "function" and type(GetShapeshiftForm) == "function" then
        local formOK, form = SafeCall(GetShapeshiftForm)
        if formOK and tonumber(form or 0) and tonumber(form or 0) > 0 then
            pcall(CancelShapeshiftForm)
        end
    end

    if type(IsMounted) == "function" and type(Dismount) == "function" then
        local mountedOK, mounted = SafeCall(IsMounted)
        if mountedOK and mounted then
            pcall(Dismount)
        end
    end

    return true
end

local function ActivateSpecialization(spec)
    if not spec then return end
    if not PrepareForSpecializationChange() then
        return
    end

    local ok = false
    if C_SpecializationInfo and type(C_SpecializationInfo.SetSpecialization) == "function" then
        ok = pcall(C_SpecializationInfo.SetSpecialization, spec.index)
    end
    if not ok and type(SetSpecialization) == "function" then
        ok = pcall(SetSpecialization, spec.index)
    end
    if not ok and C_SpecializationInfo and type(C_SpecializationInfo.SetSpecializationByID) == "function" and spec.id then
        ok = pcall(C_SpecializationInfo.SetSpecializationByID, spec.id)
    end

    if not ok then
        Print("Unable to change specialization: " .. tostring(spec.name))
    end
end

local function GetCurrentSpecializationIndex()
    if type(GetSpecialization) == "function" then
        local ok, current = SafeCall(GetSpecialization)
        if ok then return tonumber(current) end
    end
    if C_SpecializationInfo and type(C_SpecializationInfo.GetSpecialization) == "function" then
        local ok, current = SafeCall(C_SpecializationInfo.GetSpecialization)
        if ok then return tonumber(current) end
    end
    return nil
end

local function GetLootSpecializationID()
    if type(GetLootSpecialization) == "function" then
        local ok, id = SafeCall(GetLootSpecialization)
        if ok then return tonumber(id) or 0 end
    end
    return 0
end

local activeSpecializationRows = {}
local lootSpecEventFrame

local function GetSpecializationMenuLabelForLootID(spec, lootSpecID)
    local label = tostring(spec and spec.name or "")
    if spec and spec.id and tonumber(spec.id) == tonumber(lootSpecID or 0) then
        label = label .. "   |cff00ff00Loot|r"
    end
    return label
end

local function SetVisibleSpecializationRowText(row, text)
    if type(row) ~= "table" then return end
    local button = row.button
    if button and type(button.IsShown) == "function" then
        local ok, shown = pcall(button.IsShown, button)
        if ok and not shown then return end
    end

    local fontString = row.fontString
    if fontString and type(fontString.SetText) == "function" then
        local ok = pcall(fontString.SetText, fontString, text)
        if ok then return end
    end

    if button and type(button.SetText) == "function" then
        pcall(button.SetText, button, text)
    end
end

local function RefreshVisibleSpecializationLootLabels()
    local lootSpecID = GetLootSpecializationID()
    for _, row in pairs(activeSpecializationRows) do
        if type(row) == "table" and row.spec then
            SetVisibleSpecializationRowText(row, GetSpecializationMenuLabelForLootID(row.spec, lootSpecID))
        end
    end
end

local function EnsureLootSpecEventFrame()
    if lootSpecEventFrame or type(CreateFrame) ~= "function" then return end
    lootSpecEventFrame = CreateFrame("Frame")
    if not lootSpecEventFrame then return end
    lootSpecEventFrame:RegisterEvent("PLAYER_LOOT_SPEC_UPDATED")
    lootSpecEventFrame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOOT_SPEC_UPDATED" then
            RefreshVisibleSpecializationLootLabels()
        end
    end)
end

local function IsLootSpecialization(spec)
    if not spec or not spec.id then return false end
    return GetLootSpecializationID() == tonumber(spec.id)
end

local function ActivateLootSpecializationForSpec(spec)
    if not spec then return end
    if InCombatLockdown and InCombatLockdown() then
        Print("Cannot change loot specialization while in combat.")
        return
    end
    if type(SetLootSpecialization) ~= "function" then
        Print("Loot specialization API is unavailable.")
        return
    end
    if not spec.id then
        Print("Unable to determine loot specialization: " .. tostring(spec.name or "unknown"))
        return
    end

    local ok = pcall(SetLootSpecialization, tonumber(spec.id))
    if not ok then
        Print("Unable to change loot specialization: " .. tostring(spec.name))
    end
end

local pendingLootSpecRightClick
local pendingLootSpecTime = 0

local function GetTimeSafe()
    if type(GetTime) == "function" then
        local ok, now = SafeCall(GetTime)
        if ok and tonumber(now) then return tonumber(now) end
    end
    return 0
end


GetMenuRefreshResponse = function()
    if type(MenuResponse) == "table" and MenuResponse.Refresh ~= nil then
        return MenuResponse.Refresh
    end
    if type(Menu) == "table" and type(Menu.Response) == "table" and Menu.Response.Refresh ~= nil then
        return Menu.Response.Refresh
    end
    return nil
end

local function MarkLootSpecRightClick(spec)
    pendingLootSpecRightClick = spec
    pendingLootSpecTime = GetTimeSafe()
end

local function ConsumePendingLootSpecRightClick(spec)
    if not spec or pendingLootSpecRightClick ~= spec then return false end
    local now = GetTimeSafe()
    if now == 0 or pendingLootSpecTime == 0 or (now - pendingLootSpecTime) <= 0.75 then
        pendingLootSpecRightClick = nil
        pendingLootSpecTime = 0
        return true
    end
    pendingLootSpecRightClick = nil
    pendingLootSpecTime = 0
    return false
end

local function IsPendingLootSpecRightClick(spec)
    if not spec or pendingLootSpecRightClick ~= spec then return false end
    local now = GetTimeSafe()
    return now == 0 or pendingLootSpecTime == 0 or (now - pendingLootSpecTime) <= 0.75
end

local function PrepareSpecMenuButton(button, spec)
    if not button then return end
    button.BearMinimumLootSpec = spec
    if spec and spec.id then
        local fontString = button.fontString or button.Text or button.text
        activeSpecializationRows[tonumber(spec.id) or tostring(spec.id)] = {
            button = button,
            fontString = fontString,
            spec = spec,
        }
        SetVisibleSpecializationRowText(
            activeSpecializationRows[tonumber(spec.id) or tostring(spec.id)],
            GetSpecializationMenuLabelForLootID(spec, GetLootSpecializationID())
        )
    end
    if type(button.RegisterForClicks) == "function" then
        pcall(button.RegisterForClicks, button, "LeftButtonUp", "RightButtonUp")
    end
    if not button.BearMinimumLootSpecRightClick and type(button.HookScript) == "function" then
        button.BearMinimumLootSpecRightClick = true
        button:HookScript("OnMouseDown", function(self, buttonName)
            if buttonName ~= "RightButton" then return end
            local chosenSpec = self and self.BearMinimumLootSpec
            if chosenSpec then
                MarkLootSpecRightClick(chosenSpec)
            end
        end)
        button:HookScript("OnClick", function(self, buttonName)
            if buttonName ~= "RightButton" then return end
            local chosenSpec = self and self.BearMinimumLootSpec
            if chosenSpec then
                MarkLootSpecRightClick(chosenSpec)
                ActivateLootSpecializationForSpec(chosenSpec)
            end
        end)
        button:HookScript("OnMouseUp", function(self, buttonName)
            if buttonName ~= "RightButton" then return end
            local chosenSpec = self and self.BearMinimumLootSpec
            if chosenSpec then
                MarkLootSpecRightClick(chosenSpec)
                ActivateLootSpecializationForSpec(chosenSpec)
            end
        end)
    end
end

local function AddSpecRowInitializer(description, spec)
    if description and type(description.AddInitializer) == "function" then
        description:AddInitializer(function(button)
            PrepareSpecMenuButton(button, spec)
        end)
    end
end


local function HandleSpecializationRowSelection(spec)
    if IsPendingLootSpecRightClick(spec) or ConsumePendingLootSpecRightClick(spec) then
        ActivateLootSpecializationForSpec(spec)
        return GetMenuRefreshResponse()
    end
    ActivateSpecialization(spec)
    return nil
end

local function GetSpecializationMenuLabel(spec)
    local label = tostring(spec and spec.name or "")
    if spec and IsLootSpecialization(spec) then
        label = label .. "   |cff00ff00Loot|r"
    end
    return label
end

local function AddSpecializationMenu(rootDescription)
    if not rootDescription or type(rootDescription.CreateButton) ~= "function" then return end

    activeSpecializationRows = {}
    EnsureLootSpecEventFrame()

    local specs = GetSpecializations()
    local specMenu = rootDescription:CreateButton("Specialization")
    if not specMenu then return end

    if #specs == 0 then
        if type(specMenu.CreateTitle) == "function" then
            specMenu:CreateTitle("No specializations found")
        elseif type(specMenu.CreateButton) == "function" then
            specMenu:CreateButton("No specializations found", function() end)
        end
        return
    end

    for _, spec in ipairs(specs) do
        local label = GetSpecializationMenuLabel(spec)
        if type(specMenu.CreateRadio) == "function" then
            local row = specMenu:CreateRadio(label, function()
                return GetCurrentSpecializationIndex() == spec.index
            end, function()
                return HandleSpecializationRowSelection(spec)
            end)
            AddSpecRowInitializer(row, spec)
        else
            if GetCurrentSpecializationIndex() == spec.index then label = label .. " |cff00ff00(current)|r" end
            local row = specMenu:CreateButton(label, function()
                return HandleSpecializationRowSelection(spec)
            end)
            AddSpecRowInitializer(row, spec)
        end
    end
end


local function GetSpecIDByIndex(index)
    local id = nil
    if type(GetSpecializationInfo) == "function" then
        local ok, specID = SafeCall(GetSpecializationInfo, index)
        if ok and specID then id = specID end
    end
    if not id and C_SpecializationInfo and type(C_SpecializationInfo.GetSpecializationInfo) == "function" then
        local ok, specID = SafeCall(C_SpecializationInfo.GetSpecializationInfo, index)
        if ok and specID then id = specID end
    end
    return id
end

local pendingTalentLoadoutID
local previousTalentLoadoutID
local cancelledTalentLoadoutID
local talentLoadoutEventFrame
local visibleTalentLoadoutMenu

local function NormalizeTalentConfigID(value)
    return tonumber(value) or value
end

local function GetLastSelectedTalentConfigID(specID)
    if C_ClassTalents and specID and type(C_ClassTalents.GetLastSelectedSavedConfigID) == "function" then
        local ok, configID = SafeCall(C_ClassTalents.GetLastSelectedSavedConfigID, specID)
        if ok then return NormalizeTalentConfigID(configID) end
    end
    return nil
end

local function GetSelectedTalentLoadoutIDForSpec(spec)
    if pendingTalentLoadoutID ~= nil then
        return pendingTalentLoadoutID
    end
    return spec and GetLastSelectedTalentConfigID(spec.id) or nil
end

local function StopTalentLoadoutEventWatch()
    if not talentLoadoutEventFrame or type(talentLoadoutEventFrame.UnregisterEvent) ~= "function" then return end
    pcall(talentLoadoutEventFrame.UnregisterEvent, talentLoadoutEventFrame, "SELECTED_LOADOUT_CHANGED")
    pcall(talentLoadoutEventFrame.UnregisterEvent, talentLoadoutEventFrame, "SPECIALIZATION_CHANGE_CAST_FAILED")
    pcall(talentLoadoutEventFrame.UnregisterEvent, talentLoadoutEventFrame, "CONFIG_COMMIT_FAILED")
    pcall(talentLoadoutEventFrame.UnregisterEvent, talentLoadoutEventFrame, "ADDON_LOADED")
end

local function GetBlizzardTalentsFrame()
    local playerSpellsFrame = _G and _G.PlayerSpellsFrame or nil
    if not playerSpellsFrame then return nil end
    return playerSpellsFrame.TalentsFrame or playerSpellsFrame.Talents
end

local function RefreshVisibleTalentLoadoutMenu()
    local menu = visibleTalentLoadoutMenu
    if not menu or type(menu.ReinitializeAll) ~= "function" then return end

    local shown = true
    if type(menu.IsShown) == "function" then
        local ok, isShown = pcall(menu.IsShown, menu)
        if ok then shown = not not isShown end
    end
    if not shown then
        visibleTalentLoadoutMenu = nil
        return
    end

    local ok = pcall(menu.ReinitializeAll, menu)
    if not ok then
        visibleTalentLoadoutMenu = nil
    end
end

local function AddTalentLoadoutRowInitializer(description)
    if not description or type(description.AddInitializer) ~= "function" then return end
    description:AddInitializer(function(_, _, menu)
        visibleTalentLoadoutMenu = menu
    end)
end

local function FinishCancelledTalentLoadoutRollback()
    local talentsFrame = GetBlizzardTalentsFrame()
    if not talentsFrame then return false end

    if type(talentsFrame.RollbackConfig) == "function" then
        pcall(talentsFrame.RollbackConfig, talentsFrame)
    end

    local loadSystem = talentsFrame.LoadSystem or talentsFrame.loadSystem
    if loadSystem then
        if cancelledTalentLoadoutID ~= nil and type(loadSystem.SetSelectionID) == "function" then
            pcall(loadSystem.SetSelectionID, loadSystem, cancelledTalentLoadoutID)
        elseif cancelledTalentLoadoutID == nil and type(loadSystem.ClearSelection) == "function" then
            pcall(loadSystem.ClearSelection, loadSystem)
        end
    end

    if type(talentsFrame.UpdateConfigButtonsState) == "function" then
        pcall(talentsFrame.UpdateConfigButtonsState, talentsFrame)
    end

    cancelledTalentLoadoutID = nil
    previousTalentLoadoutID = nil
    StopTalentLoadoutEventWatch()
    return true
end

local function ScheduleCancelledTalentLoadoutRollback()
    local function rollback()
        local finished = FinishCancelledTalentLoadoutRollback()
        RefreshVisibleTalentLoadoutMenu()
        if finished then return end
        if talentLoadoutEventFrame and type(talentLoadoutEventFrame.RegisterEvent) == "function" then
            pcall(talentLoadoutEventFrame.RegisterEvent, talentLoadoutEventFrame, "ADDON_LOADED")
        end
    end

    C_Timer.After(0, rollback)
end

local function ClearTalentLoadoutPendingState()
    pendingTalentLoadoutID = nil
    previousTalentLoadoutID = nil
    cancelledTalentLoadoutID = nil
end

local function EnsureTalentLoadoutEventWatch()
    if not talentLoadoutEventFrame and type(CreateFrame) == "function" then
        talentLoadoutEventFrame = CreateFrame("Frame")
        if talentLoadoutEventFrame then
            talentLoadoutEventFrame:SetScript("OnEvent", function(_, event, arg1)
                if event == "SELECTED_LOADOUT_CHANGED" then
                    local completedID = pendingTalentLoadoutID
                    local profiles = BearMinimum and BearMinimum.TalentLoadoutProfiles
                    if completedID ~= nil and type(profiles) == "table" and type(profiles.ConfirmRequestedSwitch) == "function" then
                        profiles:ConfirmRequestedSwitch(completedID, "SELECTED_LOADOUT_CHANGED")
                    end
                    ClearTalentLoadoutPendingState()
                    StopTalentLoadoutEventWatch()
                elseif event == "SPECIALIZATION_CHANGE_CAST_FAILED" or event == "CONFIG_COMMIT_FAILED" then
                    local profiles = BearMinimum and BearMinimum.TalentLoadoutProfiles
                    if type(profiles) == "table" and type(profiles.CancelRequestedSwitch) == "function" then profiles:CancelRequestedSwitch(event) end
                    cancelledTalentLoadoutID = previousTalentLoadoutID
                    pendingTalentLoadoutID = nil
                    ScheduleCancelledTalentLoadoutRollback()
                elseif event == "ADDON_LOADED" and arg1 == "Blizzard_PlayerSpells" then
                    ScheduleCancelledTalentLoadoutRollback()
                end
            end)
        end
    end
    if talentLoadoutEventFrame and type(talentLoadoutEventFrame.RegisterEvent) == "function" then
        pcall(talentLoadoutEventFrame.RegisterEvent, talentLoadoutEventFrame, "SELECTED_LOADOUT_CHANGED")
        pcall(talentLoadoutEventFrame.RegisterEvent, talentLoadoutEventFrame, "SPECIALIZATION_CHANGE_CAST_FAILED")
        pcall(talentLoadoutEventFrame.RegisterEvent, talentLoadoutEventFrame, "CONFIG_COMMIT_FAILED")
    end
end

local function GetTalentLoadoutsForSpec(spec)
    local loadouts = {}
    if not spec or not spec.id then return loadouts end
    if not (C_ClassTalents and type(C_ClassTalents.GetConfigIDsBySpecID) == "function") then
        return loadouts
    end

    local ok, configIDs = SafeCall(C_ClassTalents.GetConfigIDsBySpecID, spec.id)
    if not ok or type(configIDs) ~= "table" then return loadouts end

    for index, configID in ipairs(configIDs) do
        local name = nil
        local configType = nil
        if C_Traits and type(C_Traits.GetConfigInfo) == "function" then
            local infoOK, info = SafeCall(C_Traits.GetConfigInfo, configID)
            if infoOK and type(info) == "table" then
                name = info.name
                configType = info.type
            end
        end
        name = Trim(name)
        if name ~= "" then
            loadouts[#loadouts + 1] = {
                id = NormalizeTalentConfigID(configID),
                name = name,
                type = configType,
            }
        end
    end

    table.sort(loadouts, function(a, b) return tostring(a.name) < tostring(b.name) end)
    return loadouts
end

local function IsTalentLoadoutSelected(spec, loadout)
    if not spec or not loadout then return false end
    return NormalizeTalentConfigID(loadout.id) == NormalizeTalentConfigID(GetSelectedTalentLoadoutIDForSpec(spec))
end

local function ActivateTalentLoadout(spec, loadout)
    if not loadout then return false end
    if InCombatLockdown and InCombatLockdown() then
        Print("Cannot change talent loadouts while in combat.")
        return false
    end

    local currentSpecIndex = GetCurrentSpecializationIndex()
    if spec and spec.index and currentSpecIndex and spec.index ~= currentSpecIndex then
        Print("Switch to " .. tostring(spec.name) .. " before loading this talent loadout.")
        return false
    end

    if not (C_ClassTalents and type(C_ClassTalents.SwitchToLoadoutByName) == "function") then
        Print("Talent loadout switching API is unavailable.")
        return false
    end

    previousTalentLoadoutID = spec and GetLastSelectedTalentConfigID(spec.id) or nil
    cancelledTalentLoadoutID = nil
    pendingTalentLoadoutID = NormalizeTalentConfigID(loadout.id)
    EnsureTalentLoadoutEventWatch()

    local profiles = BearMinimum and BearMinimum.TalentLoadoutProfiles
    if type(profiles) == "table" and type(profiles.BeginRequestedSwitch) == "function" then
        profiles:BeginRequestedSwitch(pendingTalentLoadoutID, loadout.name)
    end

    -- Use Blizzard's native loadout-switch command rather than LoadConfig.
    -- LoadConfig stages talent changes in the editor; the native command also updates
    -- the selected loadout and owns the cast/cancel transaction used by the Talent pane.
    local ok = pcall(C_ClassTalents.SwitchToLoadoutByName, loadout.name)
    if not ok then
        local profiles = BearMinimum and BearMinimum.TalentLoadoutProfiles
        if type(profiles) == "table" and type(profiles.CancelRequestedSwitch) == "function" then profiles:CancelRequestedSwitch("request-failed") end
        ClearTalentLoadoutPendingState()
        StopTalentLoadoutEventWatch()
        Print("Unable to load talent loadout: " .. tostring(loadout.name))
        return false
    end
    return true
end

local function AddTalentLoadoutMenu(rootDescription)
    if not rootDescription or type(rootDescription.CreateButton) ~= "function" then return end

    visibleTalentLoadoutMenu = nil
    local loadoutMenu = rootDescription:CreateButton("Talent Loadout")
    if not loadoutMenu then return end

    local specs = GetSpecializations()
    local activeSpec
    for _, spec in ipairs(specs) do
        if spec.current then
            activeSpec = spec
            break
        end
    end

    if not activeSpec then
        if type(loadoutMenu.CreateTitle) == "function" then
            loadoutMenu:CreateTitle("No active specialization found")
        elseif type(loadoutMenu.CreateButton) == "function" then
            loadoutMenu:CreateButton("No active specialization found", function() end)
        end
        return
    end

    if not activeSpec.id then activeSpec.id = GetSpecIDByIndex(activeSpec.index) end

    local lastSelectedID = GetLastSelectedTalentConfigID(activeSpec.id)
    if pendingTalentLoadoutID ~= nil and lastSelectedID == pendingTalentLoadoutID then
        ClearTalentLoadoutPendingState()
        StopTalentLoadoutEventWatch()
    end

    if type(loadoutMenu.CreateTitle) == "function" then
        loadoutMenu:CreateTitle(activeSpec.name)
    end

    local loadouts = GetTalentLoadoutsForSpec(activeSpec)
    if #loadouts == 0 then
        if type(loadoutMenu.CreateTitle) == "function" then
            loadoutMenu:CreateTitle("No talent loadouts found")
        elseif type(loadoutMenu.CreateButton) == "function" then
            loadoutMenu:CreateButton("No talent loadouts found", function() end)
        end
        return
    end

    for _, loadout in ipairs(loadouts) do
        if type(loadoutMenu.CreateRadio) == "function" then
            local row = loadoutMenu:CreateRadio(loadout.name, function()
                return IsTalentLoadoutSelected(activeSpec, loadout)
            end, function()
                if ActivateTalentLoadout(activeSpec, loadout) then
                    return GetMenuRefreshResponse()
                end
                return nil
            end)
            AddTalentLoadoutRowInitializer(row)
        else
            local label = loadout.name
            if IsTalentLoadoutSelected(activeSpec, loadout) then label = label .. " |cff00ff00(current)|r" end
            loadoutMenu:CreateButton(label, function()
                ActivateTalentLoadout(activeSpec, loadout)
            end)
        end
    end
end


local function GetMenuElementText(description)
    if not description then return "" end
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, text = SafeCall(MenuUtil.GetElementText, description)
        if ok and text ~= nil then return Trim(text) end
    end
    return Trim(description.text)
end

local function CollapseMenuDescription(description)
    if not description then return end

    if type(description.SetEnabled) == "function" then
        pcall(description.SetEnabled, description, false)
    end
    if type(description.SetCanSelect) == "function" then
        pcall(description.SetCanSelect, description, false)
    end
    if type(description.DeactivateSubmenu) == "function" then
        pcall(description.DeactivateSubmenu, description)
    end
    if type(description.AddInitializer) == "function" then
        description:AddInitializer(function(frame)
            if frame then
                if type(frame.SetAlpha) == "function" then pcall(frame.SetAlpha, frame, 0) end
                if type(frame.EnableMouse) == "function" then pcall(frame.EnableMouse, frame, false) end
                if type(frame.SetMouseClickEnabled) == "function" then pcall(frame.SetMouseClickEnabled, frame, false) end
                if type(frame.SetMouseMotionEnabled) == "function" then pcall(frame.SetMouseMotionEnabled, frame, false) end
                if frame.fontString and type(frame.fontString.SetText) == "function" then
                    pcall(frame.fontString.SetText, frame.fontString, "")
                end
                if type(frame.SetSize) == "function" then pcall(frame.SetSize, frame, 1, 1) end
            end
            return 1, 1
        end)
    end
end

local function CollapseMenuDescriptionTree(description)
    CollapseMenuDescription(description)
    if description and type(description.EnumerateElementDescriptions) == "function" then
        for _, child in description:EnumerateElementDescriptions() do
            CollapseMenuDescriptionTree(child)
        end
    end
end

local function CollapsePreviousDivider(descriptions, startIndex)
    for index = startIndex, 1, -1 do
        local description = descriptions[index]
        local text = GetMenuElementText(description)
        if text == "" then
            CollapseMenuDescription(description)
            return
        end
        if text ~= "Loot Options" then
            return
        end
    end
end

local function HideBlizzardLootSpecializationMenu(rootDescription)
    if not rootDescription or type(rootDescription.EnumerateElementDescriptions) ~= "function" then return end

    local descriptions = {}
    for _, description in rootDescription:EnumerateElementDescriptions() do
        descriptions[#descriptions + 1] = description
    end

    for index, description in ipairs(descriptions) do
        if GetMenuElementText(description) == "Loot Specialization" then
            CollapseMenuDescriptionTree(description)

            local previous = descriptions[index - 1]
            if previous and GetMenuElementText(previous) == "Loot Options" then
                CollapseMenuDescription(previous)
                CollapsePreviousDivider(descriptions, index - 2)
            end
        end
    end
end

local function AddCharacterOptions(rootDescription)
    if not rootDescription or type(rootDescription.CreateButton) ~= "function" then return end

    if type(rootDescription.CreateDivider) == "function" then
        rootDescription:CreateDivider()
    end
    if type(rootDescription.CreateTitle) == "function" then
        rootDescription:CreateTitle("Character Options")
    end
    AddSpecializationMenu(rootDescription)
    AddTalentLoadoutMenu(rootDescription)
    AddGearSetMenu(rootDescription)
end

function PlayerContextMenu:Register()
    if registered then return end
    registered = true

    if not (Menu and type(Menu.ModifyMenu) == "function") then
        return
    end

    for _, menuConfig in ipairs(MENU_TAGS) do
        local tag = menuConfig.tag
        pcall(Menu.ModifyMenu, tag, function(_, rootDescription)
 -- Disabled for Retail 12.1.7: collapsing Blizzard Menu nodes inside Menu.ModifyMenu taints Blizzard_Menu (ADI-000074/75/76)
            AddCharacterOptions(rootDescription)
        end)
    end
end

PlayerContextMenu:Register()
