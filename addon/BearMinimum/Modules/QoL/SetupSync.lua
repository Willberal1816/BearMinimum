-- SetupSync.lua: native BearMinimum spec setup copier + account baseline sync.
-- Stores account baseline and spec setups in BearMinimumSettingsDB (tiny, always readable).

local BM = BearMinimum or {}
BearMinimum = BM

local MAX_ACTION_SLOT = 180
local ACCOUNT_BINDING_SET = 1

local EXCLUDED_CVARS = {
    closedInfoFrames = true,
    cameraSavedPitch = true,
}

local ACCOUNT_BASELINE_CVARS = {
    "whisperMode",
    "combinedBags",
    "damageMeterEnabled",
    "damageMeterResetOnNewInstance",
    "autoLootDefault",
    "cameraDistanceMaxZoomFactor",
    "cameraSavedDistance",
    "cameraSmoothStyle",
    "enableLootToasts",
    "enableCollectionToasts",
    "enableLearnedRecipeToasts",
    "showToastWindow",
    "showTutorials",
    "showTargetOfTarget",
    "cooldownViewerEnabled",
    "AutoPushSpellToActionBar",
    "chatBubbles",
    "chatBubblesParty",
    "nameplateShowAll",
    "nameplateShowOnlyNameForFriendlyPlayerUnits",
    "nameplateUseClassColorForFriendlyPlayerUnitNames",
    "nameplateShowEnemyGuardians",
    "nameplateShowEnemyMinions",
    "nameplateShowEnemyPets",
    "nameplateShowEnemyTotems",
    "nameplateStackingTypes",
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
    "raidFramesDisplayClassColor",
    "raidFramesHealthText",
    "raidFramesDisplayPowerBars",
    "pvpFramesDisplayClassColor",
    "pvpFramesHealthText",
    "pvpFramesDisplayPowerBars",
    "useUiScale",
    "uiScale",
    "autoClearAFK",
    "autoDismountFlying",
    "timeMgrUseLocalTime",
    "spellBookMinimize",
    "AllowDangerousScripts",
    "VoiceCommunicationMode",
}

local function DeepCopy(src)
    if type(src) ~= "table" then return src end
    local copy = {}
    for k, v in pairs(src) do
        if type(v) == "table" then
            copy[k] = DeepCopy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

local function FillMissing(src, dst)
    if type(src) ~= "table" or type(dst) ~= "table" then return end
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = DeepCopy(v)
            else
                FillMissing(v, dst[k])
            end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function TablesEqual(a, b)
    if a == b then return true end
    if type(a) == "number" and type(b) == "number" then
        return math.abs(a - b) < 0.01
    end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not TablesEqual(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local function MigrateLegacySettingsOnce()
    if type(BearMinimumSettingsDB) ~= "table" then BearMinimumSettingsDB = {} end
    if type(BearMinimumSettingsDB.setupSync) ~= "table" then BearMinimumSettingsDB.setupSync = {} end
    if BearMinimumSettingsDB.setupSync.migratedFromLegacyDB == true then return end

    if type(BearMinimumDB) == "table" then
        if type(BearMinimumDB.setupSync) == "table" then
            FillMissing(BearMinimumDB.setupSync, BearMinimumSettingsDB.setupSync)
        end
        local legacyTools = type(BearMinimumDB.tools) == "table" and BearMinimumDB.tools.BearMinimum
        if type(legacyTools) == "table" then
            if type(legacyTools.assistedCombatViewer) == "table" and type(BearMinimumSettingsDB.assistedCombatViewer) ~= "table" then
                BearMinimumSettingsDB.assistedCombatViewer = DeepCopy(legacyTools.assistedCombatViewer)
            end
            if type(legacyTools.actionBars) == "table" and type(legacyTools.actionBars.hiddenBars) == "table" then
                if type(BearMinimumSettingsDB.actionBars) ~= "table" then BearMinimumSettingsDB.actionBars = {} end
                if type(BearMinimumSettingsDB.actionBars.hiddenBars) ~= "table" then
                    BearMinimumSettingsDB.actionBars.hiddenBars = DeepCopy(legacyTools.actionBars.hiddenBars)
                end
            end
        end
    end

    BearMinimumSettingsDB.setupSync.migratedFromLegacyDB = true
end

local function DB()
    if type(BearMinimumSettingsDB) ~= "table" then BearMinimumSettingsDB = {} end
    if type(BearMinimumSettingsDB.setupSync) ~= "table" then BearMinimumSettingsDB.setupSync = {} end
    MigrateLegacySettingsOnce()
    if type(BearMinimumSettingsDB.setupSync.specs) ~= "table" then BearMinimumSettingsDB.setupSync.specs = {} end
    return BearMinimumSettingsDB.setupSync
end

local function Safe()
    if type(BM_InCombat) == "function" then return not BM_InCombat() end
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
    if val == nil then return false, "nil value" end
    local strVal = tostring(val)
    if C_CVar and type(C_CVar.SetCVar) == "function" then
        local ok, err = pcall(C_CVar.SetCVar, name, strVal)
        if not ok then return false, tostring(err) end
        return true
    elseif type(SetCVar) == "function" then
        local ok, err = pcall(SetCVar, name, strVal)
        if not ok then return false, tostring(err) end
        return true
    end
    return false, "SetCVar unavailable"
end

local function IsCombatLogHidden()
    if not ChatFrame2 then return false end
    local isDocked = ChatFrame2.isDocked == true
    local isShown = (ChatFrame2.IsShown and ChatFrame2:IsShown()) == true
    return (not isDocked) and (not isShown)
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

local function GetEditModeLayoutInfo()
    if not (C_EditMode and type(C_EditMode.GetLayouts) == "function") then
        return nil, nil, nil
    end
    local ok, info = pcall(C_EditMode.GetLayouts)
    if not ok or type(info) ~= "table" then
        return nil, nil, nil
    end
    local activeIdx = info.activeLayout
    local activeName = nil
    local layouts = info.layouts
    if type(layouts) == "table" and activeIdx then
        if activeIdx == 1 then
            activeName = "Modern"
        elseif activeIdx == 2 then
            activeName = "Classic"
        else
            local custom = layouts[activeIdx - 2] or layouts[activeIdx]
            if type(custom) == "table" and type(custom.layoutName) == "string" then
                activeName = custom.layoutName
            end
        end
    end
    return activeIdx, activeName, layouts
end

local function ResolveEditModeLayoutIndex(targetName, targetIdx, layouts)
    if type(targetName) == "string" and targetName ~= "" then
        if targetName == "Modern" then return 1 end
        if targetName == "Classic" then return 2 end
        if type(layouts) == "table" then
            for i, entry in ipairs(layouts) do
                if type(entry) == "table" and entry.layoutName == targetName then
                    -- Retail custom layouts start after presets 1 (Modern) and 2 (Classic).
                    return i + 2
                end
            end
        end
    end
    return tonumber(targetIdx)
end

local function CaptureBearMinimumUI()
    local root = BM_DB and BM_DB()
    if type(root) ~= "table" then return nil end
    local ui = {}
    if type(root.assistedCombatViewer) == "table" then
        ui.assistedCombatViewer = DeepCopy(root.assistedCombatViewer)
    end
    if type(root.actionBars) == "table" and type(root.actionBars.hiddenBars) == "table" then
        local hidden = {}
        for number = 1, 8 do
            hidden[number] = root.actionBars.hiddenBars[number] == true
        end
        ui.hiddenBars = hidden
    end
    if next(ui) == nil then return nil end
    return ui
end

local function RestoreViewerGeometryIfShown(viewerDB)
    local viewer = _G.BearMinimumAssistedCombatViewer
    if not viewer or type(viewerDB) ~= "table" or not UIParent then return end
    if viewerDB.persistViewerSaved ~= true then return end
    local point = viewerDB.persistViewerPoint
    local x = tonumber(viewerDB.persistViewerX)
    local y = tonumber(viewerDB.persistViewerY)
    if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then return end
    local scale = tonumber(viewerDB.scale) or 1
    if scale < 0.50 then scale = 0.50 elseif scale > 2.00 then scale = 2.00 end
    viewer:SetScale(scale)
    viewer:ClearAllPoints()
    viewer:SetPoint(point, UIParent, point, x / scale, y / scale)
end

local function ApplyBearMinimumUI(ui)
    if type(ui) ~= "table" then return 0 end
    local root = BM_DB and BM_DB()
    if type(root) ~= "table" then return 0 end
    local changed = 0

    if type(ui.assistedCombatViewer) == "table" then
        if not TablesEqual(root.assistedCombatViewer, ui.assistedCombatViewer) then
            root.assistedCombatViewer = DeepCopy(ui.assistedCombatViewer)
            BearMinimumSettingsDB.assistedCombatViewer = DeepCopy(ui.assistedCombatViewer)
            if Safe() then
                RestoreViewerGeometryIfShown(root.assistedCombatViewer)
            end
            changed = changed + 1
        end
    end

    if type(ui.hiddenBars) == "table" then
        root.actionBars = type(root.actionBars) == "table" and root.actionBars or {}
        root.actionBars.hiddenBars = type(root.actionBars.hiddenBars) == "table" and root.actionBars.hiddenBars or {}
        local barChanged = false
        for number = 1, 8 do
            local desired = ui.hiddenBars[number] == true
            if (root.actionBars.hiddenBars[number] == true) ~= desired then
                root.actionBars.hiddenBars[number] = desired
                barChanged = true
            end
        end
        if barChanged then
            BearMinimumSettingsDB.actionBars = type(BearMinimumSettingsDB.actionBars) == "table" and BearMinimumSettingsDB.actionBars or {}
            BearMinimumSettingsDB.actionBars.hiddenBars = DeepCopy(root.actionBars.hiddenBars)
            changed = changed + 1
        end
    end

    return changed
end

local function DiffBearMinimumUI(ui)
    if type(ui) ~= "table" then return {} end
    local root = BM_DB and BM_DB()
    if type(root) ~= "table" then return {} end
    local diffs = {}
    if type(ui.assistedCombatViewer) == "table" and not TablesEqual(root.assistedCombatViewer, ui.assistedCombatViewer) then
        diffs[#diffs + 1] = "assistedCombatViewer"
    end
    if type(ui.hiddenBars) == "table" then
        local curBars = type(root.actionBars) == "table" and root.actionBars.hiddenBars or {}
        for number = 1, 8 do
            if ((curBars and curBars[number]) == true) ~= (ui.hiddenBars[number] == true) then
                diffs[#diffs + 1] = "actionBars.hiddenBars"
                break
            end
        end
    end
    return diffs
end

local CaptureBindings, ApplyBindings, CountBindingDiffs

local ev = CreateFrame("Frame")
local pendingBaselineApply = false
local pendingEditModeApply = false

function BM.SaveAccountBaseline()
    local db = DB()
    local cvars = {}
    local count = 0
    for _, name in ipairs(ACCOUNT_BASELINE_CVARS) do
        if not EXCLUDED_CVARS[name] then
            local val = GetCVarValue(name)
            if val ~= nil then
                cvars[name] = tostring(val)
                count = count + 1
            end
        end
    end
    local binds, bindCount = CaptureBindings()
    local prevCount = db.baseline and tonumber(db.baseline.bindCount) or 0
    if prevCount > 0 and bindCount < (prevCount - 20) then
        Msg("WARNING: keybind count dropped from " .. prevCount .. " to " .. bindCount .. ". Verify bindings before relogging other alts.")
    end
    local editIdx, editName = GetEditModeLayoutInfo()
    local bmUI = CaptureBearMinimumUI()
    if bmUI then
        if bmUI.assistedCombatViewer then
            BearMinimumSettingsDB.assistedCombatViewer = DeepCopy(bmUI.assistedCombatViewer)
        end
        if bmUI.hiddenBars then
            BearMinimumSettingsDB.actionBars = type(BearMinimumSettingsDB.actionBars) == "table" and BearMinimumSettingsDB.actionBars or {}
            BearMinimumSettingsDB.actionBars.hiddenBars = DeepCopy(bmUI.hiddenBars)
        end
    end

    db.baseline = {
        savedBy = (UnitName and UnitName("player")) or "Unknown",
        savedAt = time and time() or 0,
        cvars = cvars,
        hideCombatLog = IsCombatLogHidden(),
        binds = binds,
        bindCount = bindCount,
        editModeLayout = editIdx,
        editModeLayoutName = editName,
        bmUI = bmUI,
    }
    local layoutLabel = editName or tostring(editIdx or "none")
    Msg("Saved Account Baseline from " .. db.baseline.savedBy .. " (" .. count .. " CVars, " .. bindCount .. " binds, layout=" .. layoutLabel .. ", hideCombatLog=" .. tostring(db.baseline.hideCombatLog) .. ").")
    return true
end

function BM.ApplyAccountBaseline(silent)
    if not Safe() then
        pendingBaselineApply = true
        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
        if not silent then Msg("In combat; Account Baseline queued to apply when combat ends.") end
        return false
    end
    local db = DB()
    local b = db.baseline
    if not b or type(b.cvars) ~= "table" then return false end

    local fixed = 0
    local sample = {}
    local errors = {}
    local skippedNil = 0
    local function note(label)
        fixed = fixed + 1
        if #sample < 8 then sample[#sample + 1] = label end
    end

    for name, target in pairs(b.cvars) do
        if not EXCLUDED_CVARS[name] then
            local cur = GetCVarValue(name)
            if cur == nil then
                skippedNil = skippedNil + 1
            elseif tostring(cur) ~= tostring(target) then
                local ok, err = SetCVarValue(name, target)
                if ok then
                    note(name .. "(" .. tostring(cur) .. "->" .. tostring(target) .. ")")
                else
                    errors[#errors + 1] = name .. "(" .. tostring(err or "failed") .. ")"
                end
            end
        end
    end

    if b.hideCombatLog and HideCombatLog() then
        note("hideCombatLog")
    end

    if type(b.binds) == "table" then
        local bf, bindErrs = ApplyBindings(b.binds, true)
        fixed = fixed + bf
        if bf > 0 and #sample < 8 then sample[#sample + 1] = "binds(" .. bf .. ")" end
        for _, e in ipairs(bindErrs) do errors[#errors + 1] = e end
    end

    if (b.editModeLayoutName or b.editModeLayout) and C_EditMode and type(C_EditMode.GetLayouts) == "function" and type(C_EditMode.SetActiveLayout) == "function" then
        local activeIdx, activeName, layouts = GetEditModeLayoutInfo()
        if not activeIdx or not layouts then
            pendingEditModeApply = true
            ev:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
        else
            local targetIdx = ResolveEditModeLayoutIndex(b.editModeLayoutName, b.editModeLayout, layouts)
            local alreadyMatches = (b.editModeLayoutName and activeName == b.editModeLayoutName) or (targetIdx and activeIdx == targetIdx)
            if targetIdx and not alreadyMatches then
                local ok, err = pcall(C_EditMode.SetActiveLayout, targetIdx)
                if ok then
                    note("editModeLayout(" .. tostring(b.editModeLayoutName or targetIdx) .. ")")
                else
                    errors[#errors + 1] = "editModeLayout(" .. tostring(err or "failed") .. ")"
                end
            end
        end
    end

    if type(b.bmUI) == "table" then
        local uiChanged = ApplyBearMinimumUI(b.bmUI)
        if uiChanged > 0 then
            note("bmUI(" .. uiChanged .. ")")
        end
    end

    if not silent then
        local extra = (#sample > 0) and (": " .. table.concat(sample, ", ")) or ""
        Msg("Account Baseline synced (" .. fixed .. " drifted setting" .. (fixed == 1 and "" or "s") .. " fixed)" .. extra)
        if skippedNil > 0 then
            Msg("Skipped " .. skippedNil .. " unavailable CVar" .. (skippedNil == 1 and "" or "s") .. " (returned nil).")
        end
    end
    if #errors > 0 then
        Msg("Baseline errors: " .. table.concat(errors, ", "))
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
    local skippedNil = 0
    local function note(label)
        diffs[#diffs + 1] = label
    end
    for name, target in pairs(b.cvars) do
        if not EXCLUDED_CVARS[name] then
            local cur = GetCVarValue(name)
            if cur == nil then
                skippedNil = skippedNil + 1
            elseif tostring(cur) ~= tostring(target) then
                note(name .. "(" .. tostring(cur) .. "->" .. tostring(target) .. ")")
            end
        end
    end
    if b.hideCombatLog and not IsCombatLogHidden() then
        note("hideCombatLog")
    end
    if type(b.binds) == "table" then
        local bdiff, staleCount = CountBindingDiffs(b.binds)
        if bdiff > 0 or staleCount > 0 then
            note("binds(" .. bdiff .. " set, " .. staleCount .. " clear)")
        end
    end
    if b.editModeLayoutName or b.editModeLayout then
        local activeIdx, activeName, layouts = GetEditModeLayoutInfo()
        if activeIdx and layouts then
            local targetIdx = ResolveEditModeLayoutIndex(b.editModeLayoutName, b.editModeLayout, layouts)
            local alreadyMatches = (b.editModeLayoutName and activeName == b.editModeLayoutName) or (targetIdx and activeIdx == targetIdx)
            if targetIdx and not alreadyMatches then
                note("editModeLayout(" .. tostring(activeName or activeIdx) .. "->" .. tostring(b.editModeLayoutName or targetIdx) .. ")")
            end
        end
    end
    if type(b.bmUI) == "table" then
        for _, label in ipairs(DiffBearMinimumUI(b.bmUI)) do
            note(label)
        end
    end
    if #diffs == 0 then
        Msg("Account Baseline diff: 0 drifted settings (clean)." .. (skippedNil > 0 and (" (" .. skippedNil .. " nil CVars skipped)") or ""))
    else
        local shown = {}
        for i = 1, math.min(#diffs, 12) do shown[i] = diffs[i] end
        local tail = (#diffs > 12) and (" ... (+" .. (#diffs - 12) .. " more)") or ""
        Msg("Account Baseline diff (" .. #diffs .. " would change): " .. table.concat(shown, ", ") .. tail)
    end
end

-- === Native Spec Setup (Manual Only: Talents + Macros + Action Bars + Keybinds) ===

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

CountBindingDiffs = function(binds)
    local toSet, toClear = 0, 0
    if type(binds) ~= "table" then return 0, 0 end
    if type(GetBindingAction) == "function" then
        for key, cmd in pairs(binds) do
            if type(key) == "string" and type(cmd) == "string" and not cmd:match("^HOUSING_") then
                if GetBindingAction(key) ~= cmd then
                    toSet = toSet + 1
                end
            end
        end
    end
    if type(GetNumBindings) == "function" and type(GetBinding) == "function" then
        for i = 1, GetNumBindings() do
            local cmd, _, k1, k2 = GetBinding(i)
            if cmd and cmd ~= "" and not cmd:match("^HOUSING_") then
                if k1 and binds[k1] == nil then toClear = toClear + 1 end
                if k2 and binds[k2] == nil then toClear = toClear + 1 end
            end
        end
    end
    return toSet, toClear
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

ApplyBindings = function(binds, enforceAccountSet)
    if type(binds) ~= "table" or type(SetBinding) ~= "function" then return 0, {} end
    local changed = 0
    local errors = {}

    if enforceAccountSet and type(GetCurrentBindingSet) == "function" and type(LoadBindings) == "function" then
        local okSet, curSet = pcall(GetCurrentBindingSet)
        if okSet and curSet ~= ACCOUNT_BINDING_SET then
            local okLoad, errLoad = pcall(LoadBindings, ACCOUNT_BINDING_SET)
            if not okLoad then
                errors[#errors + 1] = "LoadBindings(1): " .. tostring(errLoad)
            end
        end
    end

    -- Clear stale extra bindings not present in the baseline (skip HOUSING_*).
    if type(GetNumBindings) == "function" and type(GetBinding) == "function" then
        local staleKeys = {}
        for i = 1, GetNumBindings() do
            local cmd, _, k1, k2 = GetBinding(i)
            if cmd and cmd ~= "" and not cmd:match("^HOUSING_") then
                if k1 and binds[k1] == nil then staleKeys[#staleKeys + 1] = k1 end
                if k2 and binds[k2] == nil then staleKeys[#staleKeys + 1] = k2 end
            end
        end
        for _, key in ipairs(staleKeys) do
            local ok, res = pcall(SetBinding, key)
            if ok and res ~= false then
                changed = changed + 1
            else
                errors[#errors + 1] = "unbind(" .. tostring(key) .. ")"
            end
        end
    end

    -- Apply desired bindings from baseline (skip HOUSING_*).
    for key, cmd in pairs(binds) do
        if type(key) == "string" and type(cmd) == "string" and not cmd:match("^HOUSING_") then
            local cur = GetBindingAction and GetBindingAction(key)
            if cur ~= cmd then
                local ok, res = pcall(SetBinding, key, cmd)
                if ok and res ~= false then
                    changed = changed + 1
                else
                    errors[#errors + 1] = "bind(" .. tostring(key) .. ")"
                end
            end
        end
    end

    if changed > 0 and type(SaveBindings) == "function" then
        local targetSet = enforceAccountSet and ACCOUNT_BINDING_SET or (type(GetCurrentBindingSet) == "function" and GetCurrentBindingSet() or ACCOUNT_BINDING_SET)
        local okSave, errSave = pcall(SaveBindings, targetSet)
        if not okSave then
            errors[#errors + 1] = "SaveBindings(" .. tostring(targetSet) .. "): " .. tostring(errSave)
        end
    end

    return changed, errors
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
    local k, kErrs = ApplyBindings(setup.binds, false)
    local t = ApplyTalents(specID, setup.talents)
    Msg(string.format("Applied %s (from %s): %d bars, %d macros updated, %d binds, %d loadouts added.",
        specName, tostring(setup.sourceChar or "saved"), b, m, k, t))
    if #kErrs > 0 then
        Msg("Spec binding errors: " .. table.concat(kErrs, ", "))
    end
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
        GameTooltip:AddLine("Saves action bars, macros, keybinds, and talent loadouts natively into BearMinimumSettingsDB.", 1, 1, 1, true)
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
        GameTooltip:AddLine("Snapshots account CVars, Combat Log state, Edit Mode layout, account keybinds, and BearMinimum HUD/bar settings into BearMinimumSettingsDB.", 1, 1, 1, true)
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

ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PLAYER_ENTERING_WORLD" then
        HookTalents()
        if arg1 or arg2 then
            if C_Timer and C_Timer.After then
                C_Timer.After(1.5, function()
                    if Safe() then
                        BM.ApplyAccountBaseline(true)
                    else
                        pendingBaselineApply = true
                        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
                    end
                end)
            elseif Safe() then
                BM.ApplyAccountBaseline(true)
            else
                pendingBaselineApply = true
                ev:RegisterEvent("PLAYER_REGEN_ENABLED")
            end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingBaselineApply then
            pendingBaselineApply = false
            ev:UnregisterEvent("PLAYER_REGEN_ENABLED")
            BM.ApplyAccountBaseline(true)
        end
    elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
        if pendingEditModeApply and Safe() then
            pendingEditModeApply = false
            ev:UnregisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
            local b = DB().baseline
            if b and (b.editModeLayoutName or b.editModeLayout) and C_EditMode and type(C_EditMode.SetActiveLayout) == "function" then
                local activeIdx, activeName, layouts = GetEditModeLayoutInfo()
                local targetIdx = ResolveEditModeLayoutIndex(b.editModeLayoutName, b.editModeLayout, layouts)
                local alreadyMatches = (b.editModeLayoutName and activeName == b.editModeLayoutName) or (targetIdx and activeIdx == targetIdx)
                if targetIdx and not alreadyMatches then
                    local ok, err = pcall(C_EditMode.SetActiveLayout, targetIdx)
                    if not ok then
                        Msg("Baseline error: editModeLayout(" .. tostring(err or "failed") .. ")")
                    end
                end
            end
        end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_PlayerSpells" then
        HookTalents()
    end
end)
