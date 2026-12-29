-- display-only Assisted Combat recommendation viewer.
-- Reads Blizzard's recommendation directly and never casts, clicks, or drives protected actions.
-- The viewer is an always-on Core Feature. Edit Mode provides Blizzard-native presentation and controls.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Engine = Runtime.AssistedCombatViewer or {}
Runtime.AssistedCombatViewer = Engine

local FEATURE_KEY = "assistedCombatViewer"
local UPDATE_INTERVAL = 0.10
local DEFAULT_SIZE = 74
local DEFAULT_SCALE = 1.0
local MIN_SCALE = 0.50
local MAX_SCALE = 2.00

local VISIBILITY_ALWAYS = "always"
local VISIBILITY_COMBAT = "combat"
local VISIBILITY_HIDDEN = "hidden"
local VISIBILITY_OPTIONS = {
    { value = VISIBILITY_ALWAYS, label = "Always Visible" },
    { value = VISIBILITY_COMBAT, label = "In Combat" },
    { value = VISIBILITY_HIDDEN, label = "Hidden" },
}

local ACTION_BUTTON_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarLeftButton",
    "MultiBarRightButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}

local frame
local editPanel
local elapsedSinceUpdate = 0
local lastSpellID
local lastBindingText
local lastAvailability
local lastEditModeOpen
local bindingDirty = true
local editModeHooksInstalled = false
local nativeDialogHookInstalled = false
local idleNativeNilHoldActive = false
local lastRecommendationSource

local function Clamp(value, minimum, maximum)
    value = tonumber(value) or minimum
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatViewer", action, fields)
    end
end

local function IsOn()
    return not BM_IsFeatureEnabled or BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if manager.IsEditModeActive and manager:IsEditModeActive() then return true end
    if manager.editModeActive then return true end
    return manager.IsShown and manager:IsShown() or false
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end

    root.assistedCombatViewer = root.assistedCombatViewer or {}
    local db = root.assistedCombatViewer

    if db.showSpellName == nil then db.showSpellName = false end
    if db.visibility ~= VISIBILITY_ALWAYS
        and db.visibility ~= VISIBILITY_COMBAT
        and db.visibility ~= VISIBILITY_HIDDEN then
        db.visibility = VISIBILITY_COMBAT
    end

    if type(db.scale) ~= "number" then db.scale = DEFAULT_SCALE end
    db.scale = Clamp(db.scale, MIN_SCALE, MAX_SCALE)

    -- Migrate the original prototype's freeform size into the Edit Mode icon-size setting.
    if db.editModeV2Migrated ~= true then
        local legacyWidth = tonumber(db.width)
        local legacyHeight = tonumber(db.height)
        local legacySize = math.max(legacyWidth or DEFAULT_SIZE, legacyHeight or DEFAULT_SIZE)
        if math.abs(legacySize - DEFAULT_SIZE) >= 2 and math.abs(db.scale - DEFAULT_SCALE) < 0.001 then
            db.scale = Clamp(legacySize / DEFAULT_SIZE, MIN_SCALE, MAX_SCALE)
        end
        db.editModeV2Migrated = true
    end

    return db
end

local function RuntimeShouldShow(db)
    if IsEditModeOpen() then return true end
    if not db then return false end
    if db.visibility == VISIBILITY_HIDDEN then return false end
    if db.visibility == VISIBILITY_ALWAYS then return true end
    return InCombat()
end

local function BaseSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    if C_SpellBook and type(C_SpellBook.FindBaseSpellByID) == "function" then
        local ok, base = pcall(C_SpellBook.FindBaseSpellByID, spellID)
        if ok and type(base) == "number" then return base end
    end
    return spellID
end

local function OverrideSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    if C_SpellBook and type(C_SpellBook.FindSpellOverrideByID) == "function" then
        local ok, override = pcall(C_SpellBook.FindSpellOverrideByID, spellID)
        if ok and type(override) == "number" then return override end
    end
    return spellID
end

local function SpellMatches(actionSpellID, recommendedSpellID)
    actionSpellID = tonumber(actionSpellID)
    recommendedSpellID = tonumber(recommendedSpellID)
    if not actionSpellID or not recommendedSpellID then return false end
    if actionSpellID == recommendedSpellID then return true end

    local recommendedBase = BaseSpellID(recommendedSpellID)
    local actionBase = BaseSpellID(actionSpellID)
    if recommendedBase and actionBase and recommendedBase == actionBase then return true end

    local recommendedOverride = recommendedBase and OverrideSpellID(recommendedBase)
    if recommendedOverride and actionSpellID == recommendedOverride then return true end

    local actionOverride = actionBase and OverrideSpellID(actionBase)
    return actionOverride ~= nil and actionOverride == recommendedSpellID
end

local function GetRecommendedSpell()
    -- Group-buff priority supplies only the effective recommendation. The viewer is
    -- the single Rotation Helper render/binding owner for both priority and Blizzard
    -- recommendations, preventing competing center-frame writers.
    local priority = Runtime.AssistedCombatHUDGroupBuffPriority
    if type(priority) == "table" and type(priority.GetCurrentPrioritySpell) == "function" then
        local ok, prioritySpellID = pcall(priority.GetCurrentPrioritySpell, priority)
        if ok and type(prioritySpellID) == "number" and prioritySpellID > 0 then
            return prioritySpellID, true, "priority"
        end
    end

    if not C_AssistedCombat or type(C_AssistedCombat.GetNextCastSpell) ~= "function" then
        return nil, false, "unavailable"
    end

    if type(C_AssistedCombat.IsAvailable) == "function" then
        local ok, available = pcall(C_AssistedCombat.IsAvailable)
        if not ok or available ~= true then
            return nil, false, "unavailable"
        end
    end

    -- The omitted checkForVisibleButton parameter defaults to false, keeping
    -- recommendation retrieval independent of Single-Button Assistant placement
    -- and Assisted Highlight.
    local ok, spellID = pcall(C_AssistedCombat.GetNextCastSpell)
    if not ok or type(spellID) ~= "number" then
        return nil, true, "native"
    end
    return spellID, true, "native"
end

local function GetBindingForButton(button)
    if not button or not button.GetName then return nil end

    local bindingAction = button.bindingAction
    local key
    if type(bindingAction) == "string" and bindingAction ~= "" and type(GetBindingKey) == "function" then
        key = GetBindingKey(bindingAction)
    end

    if not key and type(GetBindingKey) == "function" then
        local name = button:GetName()
        if name and name ~= "" then
            key = GetBindingKey("CLICK " .. name .. ":LeftButton")
        end
    end

    if type(key) ~= "string" or key == "" then return nil end

    local display = type(GetBindingText) == "function" and GetBindingText(key, 1) or key
    if type(display) ~= "string" or display == "" then display = key end
    return display
end

local function IsButtonVisible(button)
    if not button then return false end
    if type(button.IsVisible) == "function" then
        local ok, shown = pcall(button.IsVisible, button)
        if ok then return shown == true end
    end
    if type(button.IsShown) == "function" then
        local ok, shown = pcall(button.IsShown, button)
        if ok then return shown == true end
    end
    return false
end

local function IsButtonEffectivelyVisible(button)
    if not IsButtonVisible(button) then return false end

    if type(button.GetEffectiveAlpha) == "function" then
        local ok, alpha = pcall(button.GetEffectiveAlpha, button)
        if ok and type(alpha) == "number" then return alpha > 0.01 end
    end

    if type(button.GetAlpha) == "function" then
        local ok, alpha = pcall(button.GetAlpha, button)
        if ok and type(alpha) == "number" then return alpha > 0.01 end
    end

    return true
end

local function GetActionSpellID(button)
    if not button or type(button.action) ~= "number" or type(GetActionInfo) ~= "function" then
        return nil, nil
    end

    local ok, actionType, id, subType = pcall(GetActionInfo, button.action)
    if not ok then return nil, nil end

    if actionType == "spell" then
        return tonumber(id), "spell"
    end

    if actionType == "macro" then
        if subType == "spell" and type(id) == "number" and SpellMatches(id, lastSpellID) then
            return id, "macro"
        end

        if type(GetMacroSpell) == "function" then
            local macroIndex = tonumber(id)
            if macroIndex then
                local macroSpellID = GetMacroSpell(macroIndex)
                if type(macroSpellID) == "number" then
                    return macroSpellID, "macro"
                end
            end
        end
    end

    return nil, actionType
end

local function FindBinding(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end

    local directSlots = {}
    local baseSpellID = BaseSpellID(spellID) or spellID
    if C_ActionBar and type(C_ActionBar.FindSpellActionButtons) == "function" then
        local ok, slots = pcall(C_ActionBar.FindSpellActionButtons, baseSpellID)
        if ok and type(slots) == "table" then
            for _, slot in ipairs(slots) do
                if type(slot) == "number" then directSlots[slot] = true end
            end
        end
    end

    local bestKey
    local bestScore = -1

    for prefixIndex, prefix in ipairs(ACTION_BUTTON_PREFIXES) do
        for buttonIndex = 1, 12 do
            local button = _G[prefix .. buttonIndex]
            if button and type(button.action) == "number" then
                local direct = directSlots[button.action] == true
                local actionSpellID, actionType = GetActionSpellID(button)
                local matches = direct or SpellMatches(actionSpellID, spellID)

                if matches then
                    local key = GetBindingForButton(button)
                    if key then
                        local score = 1000
                        score = score + 500
                        if direct then score = score + 100 end
                        if actionType == "spell" then score = score + 20 end

                        -- Hidden buttons remain eligible. Prefer an actually visible
                        -- duplicate first; when all matching copies are hidden, prefer
                        -- a stable MultiBar binding over the Druid-paged main bar.
                        if IsButtonEffectivelyVisible(button) then score = score + 2000 end
                        if prefixIndex > 1 then score = score + 1000 end
                        score = score - ((prefixIndex - 1) * 12 + buttonIndex)

                        if score > bestScore then
                            bestScore = score
                            bestKey = key
                        end
                    end
                end
            end
        end
    end

    -- Unbound or unresolved recommendations intentionally render no hotkey text.
    return bestKey
end

local function GetSpellPresentation(spellID)
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" then
            return info.name, info.iconID
        end
    end
    return nil, nil
end

local function SavePosition()
    if not frame then return end
    local db = GetDB()
    if not db then return end

    local point, _, relativePoint, x, y = frame:GetPoint(1)
    db.point = point or "CENTER"
    db.relativePoint = relativePoint or db.point
    db.x = tonumber(x) or 0
    db.y = tonumber(y) or -120
end

local function RestorePosition()
    if not frame then return end
    local db = GetDB()
    if not db then return end

    frame:ClearAllPoints()
    frame:SetPoint(
        db.point or "CENTER",
        UIParent,
        db.relativePoint or db.point or "CENTER",
        tonumber(db.x) or 0,
        tonumber(db.y) or -120
    )
    frame:SetScale(Clamp(db.scale, MIN_SCALE, MAX_SCALE))
end

local function SetVisibility(value)
    local db = GetDB()
    if not db then return end
    if value ~= VISIBILITY_ALWAYS and value ~= VISIBILITY_COMBAT and value ~= VISIBILITY_HIDDEN then
        return
    end
    if db.visibility == value then return end

    db.visibility = value
    DiagnosticEvent("SETTING_CHANGED", { setting = "visibility", value = value })
    if Engine.Refresh then Engine:Refresh(true) end
end

local function SetScale(value, emitDiagnostic)
    local db = GetDB()
    if not db then return end

    local nextScale = Clamp(value, MIN_SCALE, MAX_SCALE)
    if math.abs((db.scale or DEFAULT_SCALE) - nextScale) < 0.001 then return end

    db.scale = nextScale
    if frame then frame:SetScale(nextScale) end
    if emitDiagnostic then
        DiagnosticEvent("SETTING_CHANGED", { setting = "scale", value = nextScale })
    end
end

local function SetShowSpellName(value)
    local db = GetDB()
    if not db then return end

    local nextValue = value == true
    if db.showSpellName == nextValue then return end

    db.showSpellName = nextValue
    DiagnosticEvent("SETTING_CHANGED", { setting = "showSpellName", enabled = nextValue })
    if Engine.Refresh then Engine:Refresh(true) end
end

local function NativeText(globalName, fallback)
    local value = _G[globalName]
    if type(value) == "string" and value ~= "" then return value end
    return fallback
end

local function SyncEditPanel()
    if not editPanel then return end
    local db = GetDB()
    if not db then return end

    editPanel.syncing = true

    if editPanel.visibilityDropdown and editPanel.visibilityDropdown.GenerateMenu then
        editPanel.visibilityDropdown:GenerateMenu()
    end

    if editPanel.scaleSlider and editPanel.scaleSlider.SetValue then
        editPanel.scaleSlider:SetValue(math.floor((db.scale or DEFAULT_SCALE) * 100 + 0.5))
    end

    if editPanel.showNameCheck then
        editPanel.showNameCheck:SetChecked(db.showSpellName == true)
    end

    editPanel.syncing = false
end

local function EnsureNativeDialogExclusionHook()
    if nativeDialogHookInstalled then return end
    local nativeDialog = _G.EditModeSystemSettingsDialog
    if not nativeDialog or type(nativeDialog.HookScript) ~= "function" then return end

    nativeDialogHookInstalled = true
    nativeDialog:HookScript("OnShow", function()
        if editPanel and editPanel:IsShown() then
            editPanel:Hide()
        end
    end)
end

local function EnsureEditPanel()
    if editPanel then return editPanel end

    -- These are Blizzard's own Edit Mode visual primitives. The panel remains
    -- BearMinimum-owned and is deliberately not registered as a Blizzard system,
    -- avoiding the unsupported/taint-prone RegisterSystemFrame path.
    local panel = CreateFrame("Frame", "BearMinimumAssistedCombatViewerEditSettings", UIParent)
    panel:SetSize(383, 220)
    panel:SetPoint("CENTER", UIParent, "CENTER", 255, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(200)
    panel:SetToplevel(true)
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")

    local border = CreateFrame("Frame", nil, panel, "DialogBorderTranslucentTemplate")
    border:SetAllPoints(panel)
    panel.Border = border

    panel.Title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    panel.Title:SetPoint("TOP", panel, "TOP", 0, -15)
    panel.Title:SetText("Assisted Combat Viewer")

    panel.CloseButton = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    panel.CloseButton:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
    panel.CloseButton:SetScript("OnClick", function() panel:Hide() end)

    panel:SetScript("OnDragStart", function(self)
        self:Raise()
        self:StartMoving()
    end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)

    local visibilityLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    visibilityLabel:SetSize(100, 32)
    visibilityLabel:SetJustifyH("LEFT")
    visibilityLabel:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -48)
    visibilityLabel:SetText(NativeText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING", "Visibility"))

    local dropdown = CreateFrame("DropdownButton", "BearMinimumAssistedCombatVisibilityDropdown", panel, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(225)
    dropdown:SetPoint("LEFT", visibilityLabel, "RIGHT", 5, 0)
    dropdown:SetDefaultText("In Combat")
    dropdown:SetupMenu(function(_, rootDescription)
        local function IsSelected(value)
            local db = GetDB()
            return db and db.visibility == value
        end

        local function SetSelected(value)
            SetVisibility(value)
            SyncEditPanel()
        end

        for _, option in ipairs(VISIBILITY_OPTIONS) do
            rootDescription:CreateRadio(option.label, IsSelected, SetSelected, option.value)
        end
    end)
    panel.visibilityDropdown = dropdown

    local scaleLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    scaleLabel:SetSize(100, 32)
    scaleLabel:SetJustifyH("LEFT")
    scaleLabel:SetPoint("TOPLEFT", visibilityLabel, "BOTTOMLEFT", 0, -2)
    scaleLabel:SetText(NativeText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ICON_SIZE", "Icon Size"))

    local slider = CreateFrame("Frame", "BearMinimumAssistedCombatScaleSlider", panel, "MinimalSliderWithSteppersTemplate")
    slider:SetSize(200, 32)
    slider:SetPoint("LEFT", scaleLabel, "RIGHT", 5, 0)

    local formatters
    if MinimalSliderWithSteppersMixin
        and MinimalSliderWithSteppersMixin.Label
        and type(CreateMinimalSliderFormatter) == "function" then
        formatters = {
            [MinimalSliderWithSteppersMixin.Label.Right] =
                CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
                    return string.format("%d%%", math.floor((tonumber(value) or 100) + 0.5))
                end),
        }
    end

    local db = GetDB()
    local initialPercent = math.floor(((db and db.scale) or DEFAULT_SCALE) * 100 + 0.5)
    slider:Init(initialPercent, 50, 200, 30, formatters)
    panel.scaleSlider = slider

    if EventUtil and type(EventUtil.CreateCallbackHandleContainer) == "function"
        and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Event then
        local handles = EventUtil.CreateCallbackHandleContainer()
        handles:RegisterCallback(
            slider,
            MinimalSliderWithSteppersMixin.Event.OnValueChanged,
            function(_, value)
                if panel.syncing then return end
                SetScale((tonumber(value) or 100) / 100, false)
            end,
            panel
        )
        handles:RegisterCallback(
            slider,
            MinimalSliderWithSteppersMixin.Event.OnInteractEnd,
            function()
                local current = GetDB()
                DiagnosticEvent("SETTING_CHANGED", {
                    setting = "scale",
                    value = current and current.scale or DEFAULT_SCALE,
                })
            end,
            panel
        )
        panel.scaleCallbacks = handles
    end

    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetSize(32, 32)
    check:SetPoint("TOPLEFT", scaleLabel, "BOTTOMLEFT", -5, -2)
    if check.Text then
        check.Text:SetFontObject("GameFontHighlightMedium")
        check.Text:SetText("Show Spell Name")
    else
        local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
        label:SetPoint("LEFT", check, "RIGHT", 2, 0)
        label:SetText("Show Spell Name")
        check.Label = label
    end
    check:SetScript("OnClick", function(self)
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        SetShowSpellName(self:GetChecked() == true)
    end)
    panel.showNameCheck = check

    local reset = CreateFrame("Button", nil, panel, "EditModeSystemSettingsDialogButtonTemplate")
    reset:SetSize(330, 28)
    reset:SetPoint("BOTTOM", panel, "BOTTOM", 0, 18)
    reset:SetText(NativeText("HUD_EDIT_MODE_RESET_POSITION", "Reset To Default Position"))
    reset:SetScript("OnClick", function()
        Engine:ResetPosition()
        SyncEditPanel()
    end)
    panel.ResetButton = reset

    panel:SetScript("OnShow", function(self)
        self:Raise()
        SyncEditPanel()
    end)

    panel:Hide()
    editPanel = panel
    EnsureNativeDialogExclusionHook()
    SyncEditPanel()
    return panel
end

local function ApplyEditModePresentation()
    if not frame then return end

    local editing = IsEditModeOpen()
    if editing == lastEditModeOpen then return end
    lastEditModeOpen = editing

    frame:EnableMouse(editing)
    if editing then
        frame:RegisterForDrag("LeftButton")
        frame:SetFrameLevel(1000)
        if frame.editBorder then frame.editBorder:Show() end
        if frame.editTitle then frame.editTitle:Show() end
    else
        frame:RegisterForDrag()
        frame:SetFrameLevel(0)
        if frame.editBorder then frame.editBorder:Hide() end
        if frame.editTitle then frame.editTitle:Hide() end
        if editPanel then editPanel:Hide() end
    end

    DiagnosticEvent("EDIT_MODE_CHANGED", { active = editing })
end

local function EnsureFrame()
    if frame then return frame end

    local f = CreateFrame("Frame", "BearMinimumAssistedCombatViewer", UIParent, "BackdropTemplate")
    f:SetSize(DEFAULT_SIZE, DEFAULT_SIZE)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(false)

    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.02, 0.02, 0.02, 0.72)
    f:SetBackdropBorderColor(0.20, 0.20, 0.20, 0.82)

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
    f.icon:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    f.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    f.placeholder = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    f.placeholder:SetPoint("CENTER", f, "CENTER", 0, 2)
    f.placeholder:SetText("?")
    f.placeholder:SetTextColor(0.85, 0.85, 0.85)

    -- Match Blizzard action-button convention: hotkeys sit at the upper-right.
    f.keybind = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.keybind:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    f.keybind:SetJustifyH("RIGHT")
    f.keybind:SetTextColor(1, 1, 1)
    if f.keybind.SetFont and STANDARD_TEXT_FONT then
        f.keybind:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    end

    f.spellName = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.spellName:SetPoint("BOTTOM", f, "BOTTOM", 0, 5)
    f.spellName:SetPoint("LEFT", f, "LEFT", 4, 0)
    f.spellName:SetPoint("RIGHT", f, "RIGHT", -4, 0)
    f.spellName:SetJustifyH("CENTER")
    if f.spellName.SetFont and STANDARD_TEXT_FONT then
        f.spellName:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    end

    -- Native Edit Mode uses a high frame level for selection surfaces. Keep our
    -- custom selection non-invasive, but use Blizzard font/color conventions.
    f.editBorder = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.editBorder:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 4)
    f.editBorder:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -4)
    f.editBorder:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 2,
    })
    f.editBorder:SetBackdropBorderColor(1.0, 0.82, 0.0, 1.0)
    f.editBorder:EnableMouse(false)
    f.editBorder:Hide()

    f.editTitle = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    f.editTitle:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.editTitle:SetText("Assisted Combat Viewer")
    f.editTitle:SetTextColor(1, 1, 1)
    f.editTitle:SetDrawLayer("OVERLAY", 7)
    if f.editTitle.SetIgnoreParentScale then
        f.editTitle:SetIgnoreParentScale(true)
    end
    f.editTitle:Hide()

    f:SetScript("OnDragStart", function(self)
        if IsEditModeOpen() then
            self:StartMoving()
        end
    end)

    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
        local db = GetDB()
        DiagnosticEvent("POSITION_CHANGED", {
            point = db and db.point or "CENTER",
            x = db and tonumber(db.x) or 0,
            y = db and tonumber(db.y) or 0,
        })
    end)

    f:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and IsEditModeOpen() then
            Engine:OpenEditSettings()
        end
    end)

    f:Hide()
    frame = f
    RestorePosition()
    ApplyEditModePresentation()
    return f
end

local function UpdateBinding(force)
    if not lastSpellID then
        lastBindingText = nil
        return
    end
    if not force and not bindingDirty then return end

    bindingDirty = false
    local binding = FindBinding(lastSpellID)
    if binding ~= lastBindingText then
        lastBindingText = binding
        DiagnosticEvent("BINDING_CHANGED", {
            spellID = lastSpellID,
            binding = binding or "",
        })
    end
end

local function Render()
    local f = EnsureFrame()
    local db = GetDB()
    if not f or not db then return end

    ApplyEditModePresentation()

    if not IsOn() or not RuntimeShouldShow(db) then
        f:Hide()
        return
    end

    if not lastSpellID then
        f.icon:SetTexture(nil)
        f.placeholder:Show()
        f.keybind:SetText("")
        f.spellName:SetText("")
        f:Show()
        return
    end

    local spellName, icon = GetSpellPresentation(lastSpellID)
    f.icon:SetTexture(icon)
    f.placeholder:SetShown(icon == nil)
    f.keybind:SetText(lastBindingText or "")
    f.spellName:SetText(db.showSpellName == true and (spellName or ("Spell " .. tostring(lastSpellID))) or "")
    f:Show()
end

function Engine:Refresh(force)
    if not IsOn() then
        if frame then frame:Hide() end
        return
    end

    local spellID, available, source = GetRecommendedSpell()
    if available ~= lastAvailability then
        lastAvailability = available
        DiagnosticEvent("AVAILABILITY_CHANGED", { available = available == true })
    end

    -- 1.7.161 proved the residual out-of-combat flashes are genuine
    -- GetNextCastSpell nil windows while the alpha-zero native SBA driver remains
    -- healthy. Preserve only an already-valid native recommendation across those
    -- idle nil pulses. Never hold a group-buff priority recommendation and never
    -- carry the hold into combat; PLAYER_REGEN_DISABLED forces an immediate refresh.
    local holdIdleNativeNil = available == true
        and source == "native"
        and spellID == nil
        and not InCombat()
        and lastSpellID ~= nil
        and lastRecommendationSource == "native"

    if holdIdleNativeNil then
        spellID = lastSpellID
        if not idleNativeNilHoldActive then
            idleNativeNilHoldActive = true
            DiagnosticEvent("IDLE_NATIVE_NIL_HELD", {
                spellID = lastSpellID,
                source = "native",
            })
        end
    else
        if idleNativeNilHoldActive then
            idleNativeNilHoldActive = false
            DiagnosticEvent("IDLE_NATIVE_NIL_HOLD_RELEASED", {
                spellID = spellID or 0,
                combat = InCombat(),
            })
        end
    end

    if spellID ~= lastSpellID then
        lastSpellID = spellID
        lastRecommendationSource = spellID and source or nil
        bindingDirty = true
        DiagnosticEvent("RECOMMENDATION_CHANGED", {
            spellID = spellID or 0,
            available = available == true,
        })
    elseif spellID and not holdIdleNativeNil then
        lastRecommendationSource = source
    end

    if force then bindingDirty = true end
    UpdateBinding(force)
    Render()
end

function Engine:OpenEditSettings()
    if not IsEditModeOpen() then return end

    EnsureNativeDialogExclusionHook()
    local nativeDialog = _G.EditModeSystemSettingsDialog
    if nativeDialog and nativeDialog:IsShown() then
        nativeDialog:Hide()
    end

    local panel = EnsureEditPanel()
    panel:ClearAllPoints()

    if frame then
        panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 18, 22)
    else
        panel:SetPoint("CENTER", UIParent, "CENTER", 255, 0)
    end

    SyncEditPanel()
    panel:Show()
    panel:Raise()
end

function Engine:ResetPosition()
    local db = GetDB()
    if not db then return end

    db.point = "CENTER"
    db.relativePoint = "CENTER"
    db.x = 0
    db.y = -120
    RestorePosition()
    DiagnosticEvent("GEOMETRY_RESET", { scale = db.scale or DEFAULT_SCALE })
end

function Engine:GetDiagnosticState()
    local db = GetDB()
    return {
        enabled = IsOn(),
        available = lastAvailability == true,
        spellID = lastSpellID or 0,
        binding = lastBindingText or "none",
        visibility = db and db.visibility or VISIBILITY_COMBAT,
        scale = db and db.scale or DEFAULT_SCALE,
        editMode = IsEditModeOpen(),
        shown = frame and frame:IsShown() or false,
        combatPollingOnly = true,
        recommendationSource = lastRecommendationSource or "none",
        idleNativeNilHold = idleNativeNilHoldActive == true,
    }
end

local function InstallEditModeHooks()
    if editModeHooksInstalled then
        EnsureNativeDialogExclusionHook()
        return
    end

    local manager = _G.EditModeManagerFrame
    if not manager or type(manager.HookScript) ~= "function" then return end

    editModeHooksInstalled = true
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("EditMode.Enter", function()
            C_Timer.After(0, function()
                lastEditModeOpen = nil
                EnsureNativeDialogExclusionHook()
                Engine:Refresh(true)
            end)
        end, Engine)
        EventRegistry:RegisterCallback("EditMode.Exit", function()
            C_Timer.After(0, function()
                lastEditModeOpen = nil
                if editPanel then editPanel:Hide() end
                Engine:Refresh(true)
            end)
        end, Engine)
    end

    EnsureNativeDialogExclusionHook()
end

local eventFrame = CreateFrame("Frame")
local events = {
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "SPELLS_CHANGED",
    "UPDATE_BINDINGS",
    "ACTIONBAR_SLOT_CHANGED",
    "ACTIONBAR_PAGE_CHANGED",
    "UPDATE_BONUS_ACTIONBAR",
    "UPDATE_SHAPESHIFT_FORM",
    "PLAYER_SPECIALIZATION_CHANGED",
    "TRAIT_CONFIG_UPDATED",
    "ASSISTED_COMBAT_ACTION_SPELL_CAST",
    "EDIT_MODE_LAYOUTS_UPDATED",
    "ADDON_LOADED",
}
for _, event in ipairs(events) do
    eventFrame:RegisterEvent(event)
end

local combatTicker = nil
local function SetCombatPolling(enabled)
    elapsedSinceUpdate = 0
    if not enabled then
        if combatTicker then combatTicker:Cancel(); combatTicker = nil end
        return
    end
    if combatTicker then return end
    combatTicker = C_Timer.NewTicker(UPDATE_INTERVAL or 0.15, function()
        if not IsOn() or not InCombat() then return end
        Engine:Refresh(false)
    end)
end

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= "BearMinimum" and arg1 ~= "Blizzard_EditMode" then return end
        InstallEditModeHooks()
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        InstallEditModeHooks()
        SetCombatPolling(InCombat())
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetCombatPolling(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        SetCombatPolling(false)
    end

    if event == "UPDATE_BINDINGS"
        or event == "ACTIONBAR_SLOT_CHANGED"
        or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "UPDATE_BONUS_ACTIONBAR"
        or event == "UPDATE_SHAPESHIFT_FORM"
        or event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "TRAIT_CONFIG_UPDATED"
        or event == "SPELLS_CHANGED" then
        bindingDirty = true
    end

    if event == "EDIT_MODE_LAYOUTS_UPDATED" then
        lastEditModeOpen = nil
    end

    Engine:Refresh(true)
end)

BM_RegisterFeature(FEATURE_KEY, {
    name = "Assisted Combat Viewer",
    category = "General",
    defaultEnabled = true,
    alwaysOn = true,
    alwaysOnGroup = "Combat",
    displayOrder = 150,
    enable = function()
        EnsureFrame()
        SetCombatPolling(InCombat())
        Engine:Refresh(true)
        DiagnosticEvent("FEATURE_ENABLED", { displayOnly = true, alwaysOn = true })
    end,
    disable = function()
        SetCombatPolling(false)
        if frame then frame:Hide() end
        if editPanel then editPanel:Hide() end
    end,
})
