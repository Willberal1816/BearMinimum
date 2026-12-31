-- SetupSync.lua: native BearMinimum spec setup copier + account baseline sync.
-- Stores account baseline directly in BearMinimumDB Lua tables (zero polling, zero file locks).

local BM = BearMinimum or {}
BearMinimum = BM

local MAX_ACTION_SLOT = 180
local ACCOUNT_BASELINE_CVARS = {
    "whisperMode",
    "combinedBags",
    "damageMeterEnabled",
    "damageMeterResetOnNewInstance",
    "autoLootDefault",
    "cameraDistanceMaxZoomFactor",
    "cameraSmoothStyle",
    "enableLootToasts",
    "enableCollectionToasts",
    "enableLearnedRecipeToasts",
    "showToastWindow",
    "showTutorials",
    "closedInfoFrames",
    "showTargetOfTarget",
    "cooldownViewerEnabled",
    "AutoPushSpellToActionBar",
    "chatBubbles",
    "chatBubblesParty",
    "nameplateShowAll",
    "nameplateShowOnlyNameForFriendlyPlayerUnits",
    "nameplateUseClassColorForFriendlyPlayerUnitNames",
    "SoftTargetInteract",
    "autoInteract",
    "deselectOnClick",
    "lockActionBars",
    "alwaysShowActionBars",
    "countdownForCooldowns",
    "instantQuestText",
    "autoQuestWatch",
    "autoQuestProgress",
    "lootUnderMouse",
    "doNotFlashLowHealthWarning",
    "lossOfControl",
    "statusText",
    "statusTextDisplay",
    "displaySpellActivationOverlays",
    "spellActivationOverlayOpacity",
    "enableFloatingCombatText",
    "floatingCombatTextCombatDamage",
    "floatingCombatTextCombatHealing",
    "colorChatNamesByClass",
    "blockTrades",
    "blockChannelInvites",
    "enableMultiActionBars",
    "raidFramesDisplayPowerBars",
    "pvpFramesDisplayClassColor",
    "pvpFramesHealthText",
    "pvpFramesDisplayPowerBars",
}

local function DB()
    if type(BearMinimumDB) ~= "table" then BearMinimumDB = {} end
    if type(BearMinimumDB.setupSync) ~= "table" then BearMinimumDB.setupSync = {} end
    if type(BearMinimumDB.setupSync.specs) ~= "table" then BearMinimumDB.setupSync.specs = {} end
    return BearMinimumDB.setupSync
end

local function Safe()
    return not (InCombatLockdown and InCombatLockdown())
end

local function Msg(text)
    print("|cff66ccffBearMinimum:|r " .. tostring(text))
end

local function GetCurrentSpecInfo()
    local idx = GetSpecialization and GetSpecialization()
    if not idx then return nil, nil end
    local id, name = GetSpecializationInfo(idx)
    return id, name or ("Spec " .. tostring(id))
end

local function GetCVarValue(name)
    if C_CVar and type(C_CVar.GetCVar) == "function" then
        local ok, val = pcall(C_CVar.GetCVar, name)
        if ok then return val end
    elseif type(GetCVar) == "function" then
        local ok, val = pcall(GetCVar, name)
        if ok then return val end
    end
    return nil
end

local function SetCVarValue(name, val)
    if val == nil then return false end
    if C_CVar and type(C_CVar.SetCVar) == "function" then
        local ok = pcall(C_CVar.SetCVar, name, tostring(val))
        return ok
    elseif type(SetCVar) == "function" then
        local ok = pcall(SetCVar, name, tostring(val))
        return ok
    end
    return false
end

local function IsCombatLogHidden()
    if not ChatFrame2 then return false end
    if ChatFrame2.isDocked then return false end
    return true
end

local function HideCombatLog()
    if not ChatFrame2 then return false end
    local changed = false
    if ChatFrame2.isDocked and type(FCF_UnDockFrame) == "function" then
        pcall(FCF_UnDockFrame, ChatFrame2)
        changed = true
    end
    if ChatFrame2.IsShown and ChatFrame2:IsShown() then
        pcall(ChatFrame2.Hide, ChatFrame2)
        changed = true
    end
    if ChatFrame2Tab and ChatFrame2Tab.IsShown and ChatFrame2Tab:IsShown() then
        pcall(ChatFrame2Tab.Hide, ChatFrame2Tab)
        changed = true
    end
    return changed
end

local CaptureBindings, ApplyBindings

function BM.SaveAccountBaseline()
    local db = DB()
    local cvars = {}
    local count = 0
    for _, name in ipairs(ACCOUNT_BASELINE_CVARS) do
        local val = GetCVarValue(name)
        if val ~= nil then
            cvars[name] = tostring(val)
            count = count + 1
        end
    end
    local binds, bindCount = CaptureBindings()
    local prevCount = db.baseline and tonumber(db.baseline.bindCount) or 0
    if prevCount > 0 and bindCount < (prevCount - 20) then
        Msg("WARNING: keybind count dropped from " .. prevCount .. " to " .. bindCount .. ". Verify bindings before relogging other alts.")
    end
    db.baseline = {
        savedBy = (UnitName and UnitName("player")) or "Unknown",
        savedAt = time and time() or 0,
        cvars = cvars,
        hideCombatLog = IsCombatLogHidden(),
        binds = binds,
        bindCount = bindCount,
        editModeLayout = (C_EditMode and type(C_EditMode.GetLayouts) == "function") and (function()
            local ok, info = pcall(C_EditMode.GetLayouts)
            return ok and info and info.activeLayout or nil
        end)() or nil,
    }
    Msg("Saved Account Baseline from " .. db.baseline.savedBy .. " (" .. count .. " CVars, " .. bindCount .. " binds, hideCombatLog=" .. tostring(db.baseline.hideCombatLog) .. ").")
    return true
end

function BM.ApplyAccountBaseline(silent)
    if not Safe() then
        if not silent then Msg("Cannot apply Account Baseline in combat.") end
        return false
    end
    local db = DB()
    local b = db.baseline
    if not b or type(b.cvars) ~= "table" then return false end

    local fixed = 0
    local sample = {}
    local function note(label)
        fixed = fixed + 1
        if #sample < 8 then sample[#sample + 1] = label end
    end
    for name, target in pairs(b.cvars) do
        local cur = GetCVarValue(name)
        local shouldSet = cur ~= nil and tostring(cur) ~= tostring(target)
        if shouldSet then
            if SetCVarValue(name, target) then
                if name == "closedInfoFrames" then
                    note(name)
                else
                    note(name .. "(" .. tostring(cur) .. "->" .. tostring(target) .. ")")
                end
            end
        end
    end
    if b.hideCombatLog and HideCombatLog() then
        note("hideCombatLog")
    end
    if type(b.binds) == "table" then
        local bf = ApplyBindings(b.binds)
        for _ = 1, bf do fixed = fixed + 1 end
        if bf > 0 and #sample < 8 then sample[#sample + 1] = "binds(" .. bf .. ")" end
    end
    if b.editModeLayout and C_EditMode and type(C_EditMode.GetLayouts) == "function" and type(C_EditMode.SetActiveLayout) == "function" then
        local ok, info = pcall(C_EditMode.GetLayouts)
        if ok and info and info.activeLayout ~= b.editModeLayout then
            if pcall(C_EditMode.SetActiveLayout, b.editModeLayout) then
                note("editModeLayout")
            end
        end
    end
    if not silent or fixed > 0 then
        local extra = (#sample > 0) and (": " .. table.concat(sample, ", ")) or ""
        Msg("Account Baseline synced (" .. fixed .. " drifted setting" .. (fixed == 1 and "" or "s") .. " fixed)" .. extra)
    end
    return true
end

function BM.PreviewAccountBaseline()
    local db = DB()
    local b = db.baseline
    if not b or type(b.cvars) ~= "table" then
        Msg("No Account Baseline saved yet.")
        return
    end
    local diffs = {}
    local function note(label)
        diffs[#diffs + 1] = label
    end
    for name, target in pairs(b.cvars) do
        local cur = GetCVarValue(name)
        local wouldSet = cur ~= nil and tostring(cur) ~= tostring(target)
        if wouldSet then
            if name == "closedInfoFrames" then
                note(name)
            else
                note(name .. "(" .. tostring(cur) .. "->" .. tostring(target) .. ")")
            end
        end
    end
    if b.hideCombatLog and not IsCombatLogHidden() then
        note("hideCombatLog")
    end
    if type(b.binds) == "table" and GetBindingAction then
        local bdiff = 0
        for key, cmd in pairs(b.binds) do
            if type(key) == "string" and type(cmd) == "string" and not cmd:match("^HOUSING_") then
                local cur = GetBindingAction(key)
                if cur ~= cmd then
                    bdiff = bdiff + 1
                end
            end
        end
        if bdiff > 0 then note("binds(" .. bdiff .. ")") end
    end
    if b.editModeLayout and C_EditMode and type(C_EditMode.GetLayouts) == "function" then
        local ok, info = pcall(C_EditMode.GetLayouts)
        if ok and info and info.activeLayout ~= b.editModeLayout then
            note("editModeLayout(" .. tostring(info.activeLayout) .. "->" .. tostring(b.editModeLayout) .. ")")
        end
    end
    if #diffs == 0 then
        Msg("Account Baseline diff: 0 drifted settings (clean).")
    else
        local shown = {}
        for i = 1, math.min(#diffs, 12) do shown[i] = diffs[i] end
        local tail = (#diffs > 12) and (" ... (+" .. (#diffs - 12) .. " more)") or ""
        Msg("Account Baseline diff (" .. #diffs .. " would change): " .. table.concat(shown, ", ") .. tail)
    end
end

-- === Native Spec Setup (Talents + Macros + Action Bars + Keybinds) ===

local function CaptureMacros()
    local list = {}
    if type(GetNumMacros) ~= "function" or type(GetMacroInfo) ~= "function" then return list end
    local numGlobal, numChar = GetNumMacros()
    for i = 1, (numGlobal or 0) do
        local name, icon, body = GetMacroInfo(i)
        if name and body then
            list[#list + 1] = { name = name, icon = icon or 134400, body = body, perChar = false }
        end
    end
    for i = 121, 120 + (numChar or 0) do
        local name, icon, body = GetMacroInfo(i)
        if name and body then
            list[#list + 1] = { name = name, icon = icon or 134400, body = body, perChar = true }
        end
    end
    return list
end

local function CaptureActionBars()
    local slots = {}
    local count = 0
    if type(GetActionInfo) ~= "function" then return slots, 0 end
    for slot = 1, MAX_ACTION_SLOT do
        local aType, id, subType = GetActionInfo(slot)
        if aType and id ~= nil then
            if aType == "macro" and type(GetMacroInfo) == "function" then
                local mName = GetMacroInfo(id)
                if mName then
                    slots[slot] = { t = "macro", name = mName }
                    count = count + 1
                end
            else
                slots[slot] = { t = aType, id = id, sub = subType }
                count = count + 1
            end
        end
    end
    return slots, count
end

CaptureBindings = function()
    local binds = {}
    local count = 0
    if type(GetNumBindings) ~= "function" or type(GetBinding) ~= "function" then return binds, 0 end
    for i = 1, GetNumBindings() do
        local cmd, _, k1, k2 = GetBinding(i)
        if cmd and cmd ~= "" and not cmd:match("^HOUSING_") and (k1 or k2) then
            if k1 then binds[k1] = cmd; count = count + 1 end
            if k2 then binds[k2] = cmd; count = count + 1 end
        end
    end
    return binds, count
end

local function CaptureTalents(specID)
    local out = {}
    if not (C_ClassTalents and C_Traits and specID) then return out end
    if type(C_ClassTalents.GetConfigIDsBySpecID) ~= "function" or type(C_Traits.GenerateImportString) ~= "function" then
        return out
    end
    local ids = C_ClassTalents.GetConfigIDsBySpecID(specID) or {}
    for _, configID in ipairs(ids) do
        local info = C_Traits.GetConfigInfo and C_Traits.GetConfigInfo(configID)
        local ok, str = pcall(C_Traits.GenerateImportString, configID)
        if ok and type(str) == "string" and str ~= "" then
            out[#out + 1] = {
                name = (info and info.name) or ("Loadout " .. tostring(configID)),
                str = str,
            }
        end
    end
    return out
end

local function ApplyMacros(macros)
    if type(macros) ~= "table" or type(CreateMacro) ~= "function" then return 0 end
    local touched = 0
    for _, m in ipairs(macros) do
        if m.name and m.body then
            local idx = GetMacroIndexByName and GetMacroIndexByName(m.name) or 0
            if idx and idx > 0 then
                local _, curIcon, curBody = GetMacroInfo(idx)
                if curBody ~= m.body or curIcon ~= m.icon then
                    pcall(EditMacro, idx, m.name, m.icon, m.body)
                    touched = touched + 1
                end
            else
                local numG, numC = GetNumMacros()
                local canCreate = (m.perChar and (numC or 0) < 30) or (not m.perChar and (numG or 0) < 120)
                if canCreate then
                    pcall(CreateMacro, m.name, m.icon, m.body, m.perChar and 1 or nil)
                    touched = touched + 1
                end
            end
        end
    end
    return touched
end

local function PickupEntry(entry)
    local t = entry.t
    if t == "spell" and C_Spell and type(C_Spell.PickupSpell) == "function" then
        return pcall(C_Spell.PickupSpell, entry.id)
    elseif t == "spell" and type(PickupSpell) == "function" then
        return pcall(PickupSpell, entry.id)
    elseif t == "item" and C_Item and type(C_Item.PickupItem) == "function" then
        return pcall(C_Item.PickupItem, entry.id)
    elseif t == "item" and type(PickupItem) == "function" then
        return pcall(PickupItem, entry.id)
    elseif t == "macro" and entry.name and type(PickupMacro) == "function" then
        local idx = GetMacroIndexByName and GetMacroIndexByName(entry.name)
        if idx and idx > 0 then return pcall(PickupMacro, idx) end
    elseif t == "summonmount" and C_MountJournal and type(C_MountJournal.Pickup) == "function" then
        return pcall(C_MountJournal.Pickup, entry.id)
    elseif t == "equipmentset" and C_EquipmentSet and type(C_EquipmentSet.PickupEquipmentSet) == "function" then
        return pcall(C_EquipmentSet.PickupEquipmentSet, entry.id)
    elseif t == "summonpet" and C_PetJournal and type(C_PetJournal.PickupPet) == "function" then
        return pcall(C_PetJournal.PickupPet, entry.id)
    elseif t == "flyout" and type(PickupSpellBookItem) == "function" then
        return pcall(PickupSpellBookItem, entry.id)
    end
    return false
end

local function ApplyActionBars(slots)
    if type(slots) ~= "table" or type(PlaceAction) ~= "function" then return 0 end
    local placed = 0
    for slot = 1, MAX_ACTION_SLOT do
        local entry = slots[slot]
        if entry then
            ClearCursor()
            if PickupEntry(entry) and GetCursorInfo() then
                pcall(PlaceAction, slot)
                placed = placed + 1
            end
            ClearCursor()
        end
    end
    return placed
end

ApplyBindings = function(binds)
    if type(binds) ~= "table" or type(SetBinding) ~= "function" then return 0 end
    local changed = 0
    for key, cmd in pairs(binds) do
        if type(key) == "string" and type(cmd) == "string" and not cmd:match("^HOUSING_") then
            local cur = GetBindingAction and GetBindingAction(key)
            if cur ~= cmd then
                if pcall(SetBinding, key, cmd) then
                    changed = changed + 1
                end
            end
        end
    end
    if changed > 0 and type(SaveBindings) == "function" and type(GetCurrentBindingSet) == "function" then
        pcall(SaveBindings, GetCurrentBindingSet())
    end
    return changed
end

local function ApplyTalents(specID, talents)
    if type(talents) ~= "table" or not (C_ClassTalents and C_Traits and specID) then return 0 end
    local existing = {}
    if type(C_ClassTalents.GetConfigIDsBySpecID) == "function" and C_Traits.GetConfigInfo then
        for _, cid in ipairs(C_ClassTalents.GetConfigIDsBySpecID(specID) or {}) do
            local info = C_Traits.GetConfigInfo(cid)
            if info and info.name then existing[info.name] = true end
        end
    end
    local tf = PlayerSpellsFrame and (PlayerSpellsFrame.TalentsFrame or PlayerSpellsFrame.Talents)
    if not (tf and type(tf.ImportLoadout) == "function") then
        Msg("Open the Talents window first to import loadouts.")
        return 0
    end
    local queue = {}
    for _, t in ipairs(talents) do
        if t.name and t.str and not existing[t.name] then
            queue[#queue + 1] = t
        end
    end
    if #queue == 0 then return 0 end

    local function StepImport(idx)
        if not Safe() then
            Msg("Stopped remaining loadout imports (entered combat).")
            return
        end
        local item = queue[idx]
        if not item then return end
        local ok, res = pcall(tf.ImportLoadout, tf, item.str, item.name)
        if ok and res ~= false then
            Msg("Imported loadout '" .. tostring(item.name) .. "' (" .. idx .. "/" .. #queue .. ").")
        else
            Msg("Loadout '" .. tostring(item.name) .. "' failed: " .. tostring(res))
        end
        if idx < #queue and C_Timer and C_Timer.After then
            C_Timer.After(1.5, function() StepImport(idx + 1) end)
        end
    end

    StepImport(1)
    return #queue
end

function BM.SaveSpecSetup()
    if not Safe() then Msg("Cannot save spec setup in combat."); return end
    local specID, specName = GetCurrentSpecInfo()
    if not specID then Msg("No active specialization found."); return end

    local macros = CaptureMacros()
    local bars, barCount = CaptureActionBars()
    local binds, bindCount = CaptureBindings()
    local talents = CaptureTalents(specID)

    local db = DB()
    db.specs[specID] = {
        specName = specName,
        sourceChar = (UnitName and UnitName("player")) or "Unknown",
        savedAt = time and time() or 0,
        macros = macros,
        bars = bars,
        barCount = barCount,
        binds = binds,
        bindCount = bindCount,
        talents = talents,
    }
    Msg(string.format("Saved %s (%s): %d bars, %d macros, %d binds, %d loadouts.",
        specName, db.specs[specID].sourceChar, barCount, #macros, bindCount, #talents))
end

function BM.ApplySpecSetup()
    if not Safe() then Msg("Cannot apply spec setup in combat."); return end
    local specID, specName = GetCurrentSpecInfo()
    if not specID then Msg("No active specialization found."); return end
    local setup = DB().specs[specID]
    if not setup then Msg("No saved setup for " .. specName .. " yet. Click Save Spec Setup on your main first."); return end

    local m = ApplyMacros(setup.macros)
    local b = ApplyActionBars(setup.bars)
    local k = ApplyBindings(setup.binds)
    local t = ApplyTalents(specID, setup.talents)
    Msg(string.format("Applied %s (from %s): %d bars, %d macros updated, %d binds, %d loadouts added.",
        specName, tostring(setup.sourceChar or "saved"), b, m, k, t))
end

-- === Talents Frame UI Buttons (Taint-Safe UIParent Owned) ===

local saveButton, applyButton, baselineButton
local function FormatSummary(specID)
    local s = DB().specs[specID]
    if not s then return "No saved setup for this spec yet." end
    return string.format("Saved from %s: %d bars, %d macros, %d binds, %d loadouts.",
        tostring(s.sourceChar or "main"), s.barCount or 0, #(s.macros or {}), s.bindCount or 0, #(s.talents or {}))
end

local function PositionButtons()
    if not saveButton then return end
    local host = PlayerSpellsFrame
    local talents = host and (host.TalentsFrame or host.Talents)
    local anchor = (talents and talents.ApplyButton) or talents or host
    local cx = anchor and anchor.GetCenter and anchor:GetCenter()
    local bottom = anchor and anchor.GetBottom and anchor:GetBottom()
    saveButton:ClearAllPoints()
    if cx and bottom then
        local s = (anchor:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
        saveButton:SetPoint("TOP", UIParent, "BOTTOMLEFT", (cx * s) - 122, (bottom * s) - 4)
    else
        saveButton:SetPoint("BOTTOM", UIParent, "BOTTOM", -122, 200)
    end
end

local function AttachButtons()
    if saveButton then PositionButtons(); return end
    local parent = UIParent

    local sBtn = CreateFrame("Button", "BearMinimumSaveSpecSetupButton", parent, "UIPanelButtonTemplate")
    sBtn:SetSize(114, 22)
    sBtn:SetText("Save Spec Setup")
    sBtn:SetFrameStrata("HIGH")
    sBtn:SetScript("OnClick", BM.SaveSpecSetup)
    sBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("BearMinimum: Save Spec Setup")
        GameTooltip:AddLine("Saves action bars, macros, keybinds, and talent loadouts natively into BearMinimumDB.", 1, 1, 1, true)
        local specID = GetCurrentSpecInfo()
        if specID then GameTooltip:AddLine(FormatSummary(specID), 0.4, 1, 0.4, true) end
        GameTooltip:Show()
    end)
    sBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local aBtn = CreateFrame("Button", "BearMinimumApplySpecSetupButton", parent, "UIPanelButtonTemplate")
    aBtn:SetSize(118, 22)
    aBtn:SetText("Apply Spec Setup")
    aBtn:SetPoint("LEFT", sBtn, "RIGHT", 6, 0)
    aBtn:SetFrameStrata("HIGH")
    aBtn:SetScript("OnClick", BM.ApplySpecSetup)
    aBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("BearMinimum: Apply Spec Setup")
        GameTooltip:AddLine("Applies everything saved for your current spec (macros, bars, keybinds, missing talent loadouts).", 1, 1, 1, true)
        local specID = GetCurrentSpecInfo()
        if specID then GameTooltip:AddLine(FormatSummary(specID), 0.4, 1, 0.4, true) end
        GameTooltip:Show()
    end)
    aBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local bBtn = CreateFrame("Button", "BearMinimumSaveBaselineButton", parent, "UIPanelButtonTemplate")
    bBtn:SetSize(102, 22)
    bBtn:SetText("Save Baseline")
    bBtn:SetPoint("LEFT", aBtn, "RIGHT", 6, 0)
    bBtn:SetFrameStrata("HIGH")
    bBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    bBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            BM.PreviewAccountBaseline()
        else
            BM.SaveAccountBaseline()
        end
    end)
    bBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("BearMinimum: Save Account Baseline")
        GameTooltip:AddLine("Snapshots live UI/gameplay CVars (including defaults like whisperMode), Combat Log state, and all keybinds to auto-sync across all alts at login.", 1, 1, 1, true)
        GameTooltip:AddLine("Left-click: Save baseline  |  Right-click: Preview drift.", 0.4, 1, 0.4, true)
        GameTooltip:Show()
    end)
    bBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    saveButton, applyButton, baselineButton = sBtn, aBtn, bBtn
    PositionButtons()
end

local function SyncButtons()
    if not Safe() then return end
    local host = PlayerSpellsFrame
    local talents = host and (host.TalentsFrame or host.Talents)
    local shown = host and host:IsShown() and talents and talents:IsShown()
    if shown then
        AttachButtons()
        if saveButton then saveButton:Show() end
        if applyButton then applyButton:Show() end
        if baselineButton then baselineButton:Show() end
    else
        if saveButton then saveButton:Hide() end
        if applyButton then applyButton:Hide() end
        if baselineButton then baselineButton:Hide() end
    end
end

local hookedToggle, hookedFrames = false, false
local function HookTalents()
    if not hookedToggle and PlayerSpellsUtil and type(PlayerSpellsUtil.TogglePlayerSpellsFrame) == "function" then
        hookedToggle = true
        hooksecurefunc(PlayerSpellsUtil, "TogglePlayerSpellsFrame", function()
            if C_Timer and C_Timer.After then C_Timer.After(0, SyncButtons) end
        end)
    end
    if not hookedFrames and PlayerSpellsFrame then
        hookedFrames = true
        if PlayerSpellsFrame.HookScript then
            PlayerSpellsFrame:HookScript("OnShow", function() if C_Timer and C_Timer.After then C_Timer.After(0, SyncButtons) end end)
            PlayerSpellsFrame:HookScript("OnHide", function()
                if saveButton then saveButton:Hide() end
                if applyButton then applyButton:Hide() end
                if baselineButton then baselineButton:Hide() end
            end)
        end
        local tf = PlayerSpellsFrame.TalentsFrame or PlayerSpellsFrame.Talents
        if tf and tf.HookScript then
            tf:HookScript("OnShow", function() if C_Timer and C_Timer.After then C_Timer.After(0, SyncButtons) end end)
            tf:HookScript("OnHide", function()
                if saveButton then saveButton:Hide() end
                if applyButton then applyButton:Hide() end
                if baselineButton then baselineButton:Hide() end
            end)
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PLAYER_ENTERING_WORLD" then
        HookTalents()
        if arg1 or arg2 then
            if C_Timer and C_Timer.After then
                C_Timer.After(1.5, function()
                    if Safe() then BM.ApplyAccountBaseline(true) end
                end)
            elseif Safe() then
                BM.ApplyAccountBaseline(true)
            end
        end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_PlayerSpells" then
        HookTalents()
    end
end)
