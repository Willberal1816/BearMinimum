-- compact Assisted Combat settings with one Hidden-only Action Bar selector.
-- Resource membership remains configured through Manage Resources. Action Bar hiding is delegated
-- to the dedicated alpha-only hide-selection owner; conditional reveal behavior is retired.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Presentation = Runtime.AssistedCombatHUDPresentation or {}
Runtime.AssistedCombatHUDPresentation = Presentation

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local PANEL_NAME = "BearMinimumAssistedCombatViewerEditSettings"
local PANEL_WIDTH = 420
local PANEL_HEIGHT = 410
local CONTENT_WIDTH = 380
local DEFAULT_UTILITY_WRAP = 12
local MIN_UTILITY_WRAP = 1
local MAX_UTILITY_WRAP = 40
local GCD_SPELL_ID = 61304
local MAX_DISPLAY_COUNT = 99

local hooksInstalled = false
local sliderCallbacksInstalled = false
local lastCenterSpellID

local SafeCall = BM_SafeCall

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatHUDPresentation", action, fields)
    end
end

local function ClampInteger(value, minimum, maximum, fallback)
    value = tonumber(value) or fallback
    value = math.floor(value + 0.5)
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.assistedCombatViewer = root.assistedCombatViewer or {}
    local db = root.assistedCombatViewer
    if db.showCooldowns == nil then db.showCooldowns = true end
    if db.showDefensives == nil then db.showDefensives = true end
    if db.showUtility == nil then db.showUtility = true end
    db.utilityWrapCount = ClampInteger(db.utilityWrapCount, MIN_UTILITY_WRAP, MAX_UTILITY_WRAP, DEFAULT_UTILITY_WRAP)
    return db
end

local function GetHideSelection()
    local engine = Runtime.ActionBarHideSelection
    return type(engine) == "table" and engine or nil
end

local function IsBarHidden(number)
    local engine = GetHideSelection()
    return engine and type(engine.IsBarHidden) == "function" and engine:IsBarHidden(number) == true or false
end

local function ToggleBarHidden(number)
    local engine = GetHideSelection()
    if not engine or type(engine.SetBarHidden) ~= "function" then return end
    engine:SetBarHidden(number, not IsBarHidden(number))
    local panel = _G[PANEL_NAME]
    if panel and panel.bearMinimumHideActionBarsDropdown then
        local text = type(engine.GetSelectionText) == "function" and engine:GetSelectionText() or "None"
        if type(panel.bearMinimumHideActionBarsDropdown.OverrideText) == "function" then
            panel.bearMinimumHideActionBarsDropdown:OverrideText(text)
        end
    end
end

local function CompactBinding(text)
    if type(text) ~= "string" or text == "" then return text end
    local rest, modifiers = text, ""
    local prefixes = {
        { "CONTROL", "C" }, { "CTRL", "C" }, { "SHIFT", "S" },
        { "ALT", "A" }, { "META", "M" },
    }
    for _ = 1, 4 do
        local upper, matched = rest:upper(), false
        for _, entry in ipairs(prefixes) do
            local s, e = upper:find("^" .. entry[1] .. "%s*[%-%+]%s*")
            if s then
                modifiers = modifiers .. entry[2]
                rest = rest:sub(e + 1)
                matched = true
                break
            end
        end
        if not matched then break end
    end
    rest = rest:gsub("^%s+", ""):gsub("%s+$", "")
    return modifiers == "" and rest or (modifiers .. rest)
end

local function EnsureDisplayCount(owner)
    if not owner or type(owner.CreateFontString) ~= "function" then return nil end
    if owner.bearMinimumDisplayCount then return owner.bearMinimumDisplayCount end
    local counter = owner:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    counter:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -3, 3)
    counter:SetJustifyH("RIGHT")
    counter:SetJustifyV("BOTTOM")
    counter:SetTextColor(1, 1, 1)
    if counter.SetFont and STANDARD_TEXT_FONT then counter:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE") end
    owner.bearMinimumDisplayCount = counter
    return counter
end

local function UpdateCenter(force)
    local viewer = _G[VIEWER_NAME]
    if not viewer then return end
    if viewer.keybind and type(viewer.keybind.GetText) == "function" then
        local current = viewer.keybind:GetText()
        local compact = CompactBinding(current)
        if compact and compact ~= current then viewer.keybind:SetText(compact) end
    end
    local engine = Runtime.AssistedCombatViewer
    local state = type(engine) == "table"
        and type(engine.GetDiagnosticState) == "function"
        and SafeCall(engine.GetDiagnosticState, engine)
        or nil
    local spellID = type(state) == "table" and tonumber(state.spellID) or nil
    if force ~= true and spellID == lastCenterSpellID then return end
    lastCenterSpellID = spellID
    if spellID and viewer.keybind and type(viewer.keybind.GetText) == "function" and type(Runtime.TTFindSpellBinding) == "function" then
        local curKey = viewer.keybind:GetText()
        if not curKey or curKey == "" then
            local fallbackKey = SafeCall(Runtime.TTFindSpellBinding, spellID, spellID)
            if type(fallbackKey) == "string" and fallbackKey ~= "" then
                viewer.keybind:SetText(fallbackKey)
            end
        end
    end
    local counter = EnsureDisplayCount(viewer)
    if not counter then return end
    if not spellID or not C_Spell or type(C_Spell.GetSpellDisplayCount) ~= "function" then
        counter:SetText("")
        return
    end
    local display = SafeCall(C_Spell.GetSpellDisplayCount, spellID, MAX_DISPLAY_COUNT, "*")
    counter:SetText(type(display) == "string" and display or "")
end

local function GetNumericGCD()
    if not C_Spell or type(C_Spell.GetSpellCooldown) ~= "function" then return nil end
    local info = SafeCall(C_Spell.GetSpellCooldown, GCD_SPELL_ID)
    if type(info) ~= "table" then return nil end
    local startTime, duration = tonumber(info.startTime), tonumber(info.duration)
    if info.isEnabled ~= false and startTime and duration and startTime > 0 and duration > 0 then
        return startTime, duration, tonumber(info.modRate) or 1
    end
    return nil
end

local function UpdateGCD()
    local viewer = _G[VIEWER_NAME]
    if not viewer then return end
    local cooldown = viewer.bearMinimumGCDSwipeV2
    if not cooldown then
        cooldown = CreateFrame("Cooldown", nil, viewer, "CooldownFrameTemplate")
        viewer.bearMinimumGCDSwipeV2 = cooldown
        cooldown:SetDrawEdge(false)
        cooldown:SetDrawBling(false)
        cooldown:SetHideCountdownNumbers(true)
    end
    cooldown:ClearAllPoints()
    cooldown:SetAllPoints(viewer.icon or viewer)
    local startTime, duration, rate = GetNumericGCD()
    if startTime and duration then
        if cooldown.bearMinimumStart ~= startTime
            or cooldown.bearMinimumDuration ~= duration
            or cooldown.bearMinimumRate ~= rate then
            cooldown:SetCooldown(startTime, duration, rate)
            cooldown.bearMinimumStart = startTime
            cooldown.bearMinimumDuration = duration
            cooldown.bearMinimumRate = rate
        end
        cooldown:Show()
    else
        cooldown:Clear()
        cooldown:Hide()
        cooldown.bearMinimumStart = nil
        cooldown.bearMinimumDuration = nil
        cooldown.bearMinimumRate = nil
    end
end

local function RefreshHUD()
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) == "table" and type(native.Refresh) == "function" then native:Refresh(false) end
end

local function SetLaneEnabled(key, enabled)
    local db = GetDB()
    if not db then return end
    local value = enabled == true
    if db[key] == value then return end
    db[key] = value
    DiagnosticEvent("SETTING_CHANGED", { setting = key, enabled = value })
    RefreshHUD()
end

local function SetUtilityWrap(value)
    local db = GetDB()
    if not db then return end
    local nextValue = ClampInteger(value, MIN_UTILITY_WRAP, MAX_UTILITY_WRAP, DEFAULT_UTILITY_WRAP)
    if db.utilityWrapCount == nextValue then return end
    db.utilityWrapCount = nextValue
    DiagnosticEvent("SETTING_CHANGED", { setting = "utilityWrapCount", value = nextValue })
    RefreshHUD()
end

local function CreateLabeledCheck(panel, label, x, y, onClick)
    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetSize(30, 30)
    check:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    if check.Text then
        check.Text:SetFontObject("GameFontHighlightMedium")
        check.Text:SetText(label)
    end
    check:SetScript("OnClick", onClick)
    return check
end

local function EnsureUtilitySlider(panel)
    if panel.bearMinimumUtilityWrapSlider then return panel.bearMinimumUtilityWrapSlider end
    local slider = CreateFrame("Frame", "BearMinimumAssistedCombatUtilityWrapSlider", panel, "MinimalSliderWithSteppersTemplate")
    slider:SetSize(215, 32)
    slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 165, -207)
    local formatters
    if MinimalSliderWithSteppersMixin
        and MinimalSliderWithSteppersMixin.Label
        and type(CreateMinimalSliderFormatter) == "function" then
        formatters = {
            [MinimalSliderWithSteppersMixin.Label.Right] =
                CreateMinimalSliderFormatter(
                    MinimalSliderWithSteppersMixin.Label.Right,
                    function(value) return tostring(math.floor((tonumber(value) or DEFAULT_UTILITY_WRAP) + 0.5)) end
                ),
        }
    end
    local db = GetDB()
    slider:Init(
        db and db.utilityWrapCount or DEFAULT_UTILITY_WRAP,
        MIN_UTILITY_WRAP,
        MAX_UTILITY_WRAP,
        MAX_UTILITY_WRAP - MIN_UTILITY_WRAP,
        formatters
    )
    panel.bearMinimumUtilityWrapSlider = slider
    if not sliderCallbacksInstalled
        and EventUtil
        and type(EventUtil.CreateCallbackHandleContainer) == "function"
        and MinimalSliderWithSteppersMixin
        and MinimalSliderWithSteppersMixin.Event then
        sliderCallbacksInstalled = true
        local handles = EventUtil.CreateCallbackHandleContainer()
        handles:RegisterCallback(
            slider,
            MinimalSliderWithSteppersMixin.Event.OnValueChanged,
            function(_, value)
                if panel.bearMinimumUnifiedSyncing then return end
                SetUtilityWrap(value)
            end,
            panel
        )
        panel.bearMinimumUnifiedSliderCallbacks = handles
    end
    return slider
end

local function EnsureHideActionBarsDropdown(panel)
    if panel.bearMinimumHideActionBarsDropdown then return panel.bearMinimumHideActionBarsDropdown end

    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    label:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -260)
    label:SetText("Hide Action Bars")
    panel.bearMinimumHideActionBarsLabel = label

    local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    dropdown:SetSize(220, 26)
    dropdown:SetPoint("TOPLEFT", panel, "TOPLEFT", 160, -253)
    dropdown:SetDefaultText("None")
    dropdown:SetupMenu(function(_, rootDescription)
        for number = 1, 8 do
            rootDescription:CreateCheckbox(
                "Action Bar " .. number,
                IsBarHidden,
                ToggleBarHidden,
                number
            )
        end
    end)
    panel.bearMinimumHideActionBarsDropdown = dropdown
    return dropdown
end

local function EnsurePanelControls(panel)
    if not panel or panel.bearMinimumUnifiedPanelOwner then return panel end
    panel.bearMinimumUnifiedPanelOwner = true
    panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)

    local section = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    section:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -148)
    section:SetText("HUD Elements")
    panel.bearMinimumLaneSection = section

    panel.bearMinimumCooldownsCheck = CreateLabeledCheck(panel, "Cooldowns", 15, -163, function(self)
        if not panel.bearMinimumUnifiedSyncing then SetLaneEnabled("showCooldowns", self:GetChecked() == true) end
    end)
    panel.bearMinimumDefensivesCheck = CreateLabeledCheck(panel, "Defensives", 145, -163, function(self)
        if not panel.bearMinimumUnifiedSyncing then SetLaneEnabled("showDefensives", self:GetChecked() == true) end
    end)
    panel.bearMinimumUtilityCheck = CreateLabeledCheck(panel, "Utility", 280, -163, function(self)
        if not panel.bearMinimumUnifiedSyncing then SetLaneEnabled("showUtility", self:GetChecked() == true) end
    end)

    local utilityLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    utilityLabel:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -212)
    utilityLabel:SetText("Utility Icons / Row")
    panel.bearMinimumUtilityWrapLabel = utilityLabel
    EnsureUtilitySlider(panel)
    EnsureHideActionBarsDropdown(panel)

    local manage = CreateFrame("Button", nil, panel, "EditModeSystemSettingsDialogButtonTemplate")
    manage:SetSize(CONTENT_WIDTH, 30)
    manage:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -305)
    manage:SetText("Manage Resources")
    manage:SetScript("OnClick", function()
        local manager = Runtime.AssistedCombatHUDResourceVisibility
        if type(manager) == "table" and type(manager.OpenManager) == "function" then manager:OpenManager() end
    end)
    panel.bearMinimumResourceVisibilityButton = manage

    if panel.ResetButton then
        panel.ResetButton:ClearAllPoints()
        panel.ResetButton:SetSize(CONTENT_WIDTH, 30)
        panel.ResetButton:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -345)
    end

    panel:HookScript("OnShow", function()
        C_Timer.After(0, function() Presentation:ApplyPanelLayout() end)
    end)
    return panel
end

function Presentation:SyncPanel()
    local panel = _G[PANEL_NAME]
    if not panel or not panel.bearMinimumUnifiedPanelOwner then return false end
    local db = GetDB()
    if not db then return false end
    panel.bearMinimumUnifiedSyncing = true
    panel.bearMinimumCooldownsCheck:SetChecked(db.showCooldowns == true)
    panel.bearMinimumDefensivesCheck:SetChecked(db.showDefensives == true)
    panel.bearMinimumUtilityCheck:SetChecked(db.showUtility == true)
    if panel.bearMinimumUtilityWrapSlider and type(panel.bearMinimumUtilityWrapSlider.SetValue) == "function" then
        panel.bearMinimumUtilityWrapSlider:SetValue(db.utilityWrapCount)
    end
    local hideEngine = GetHideSelection()
    if panel.bearMinimumHideActionBarsDropdown and type(panel.bearMinimumHideActionBarsDropdown.OverrideText) == "function" then
        local text = hideEngine and type(hideEngine.GetSelectionText) == "function" and hideEngine:GetSelectionText() or "None"
        panel.bearMinimumHideActionBarsDropdown:OverrideText(text)
    end
    panel.bearMinimumUnifiedSyncing = false
    return true
end

function Presentation:ApplyPanelLayout()
    local panel = _G[PANEL_NAME]
    if not panel then return false end
    EnsurePanelControls(panel)
    panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
    if panel.ResetButton then
        panel.ResetButton:ClearAllPoints()
        panel.ResetButton:SetSize(CONTENT_WIDTH, 30)
        panel.ResetButton:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -345)
        panel.ResetButton:Show()
    end
    return self:SyncPanel()
end

local function InstallHooks()
    if hooksInstalled or type(hooksecurefunc) ~= "function" then return end
    local engine = Runtime.AssistedCombatViewer
    if type(engine) ~= "table" then return end
    hooksInstalled = true
    if type(engine.OpenEditSettings) == "function" then
        hooksecurefunc(engine, "OpenEditSettings", function()
            C_Timer.After(0, function() Presentation:ApplyPanelLayout() end)
        end)
    end
    if type(engine.Refresh) == "function" then
        hooksecurefunc(engine, "Refresh", function()
            UpdateCenter(false)
            UpdateGCD()
        end)
    end
end

function Presentation:Refresh()
    InstallHooks()
    self:ApplyPanelLayout()
    UpdateCenter(true)
    UpdateGCD()
end

function Presentation:GetDiagnosticState()
    local db = GetDB()
    local hideEngine = GetHideSelection()
    return {
        singleSettingsGeometryOwner = true,
        panelWidth = PANEL_WIDTH,
        panelHeight = PANEL_HEIGHT,
        nonScrollable = true,
        actionBarHideMultiSelect = true,
        actionBarHideSelectionCount = hideEngine and type(hideEngine.GetHiddenCount) == "function" and hideEngine:GetHiddenCount() or 0,
        actionBarMembershipControls = false,
        manageResources = true,
        showCooldowns = db and db.showCooldowns == true or false,
        showDefensives = db and db.showDefensives == true or false,
        showUtility = db and db.showUtility == true or false,
        utilityWrap = db and db.utilityWrapCount or DEFAULT_UTILITY_WRAP,
        idlePolling = false,
    }
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ADDON_LOADED" }) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "BearMinimum" and arg1 ~= "Blizzard_EditMode" then return end
    InstallHooks()
    C_Timer.After(0, function()
        Presentation:ApplyPanelLayout()
        UpdateCenter(true)
        UpdateGCD()
    end)
end)

C_Timer.After(0.25, function()
    InstallHooks()
    Presentation:ApplyPanelLayout()
    UpdateCenter(true)
    UpdateGCD()
end)
