-- BearMinimum secure Stance Bar mouseover visibility.
-- The setting remains BearMinimum-owned and is presented in Blizzard Edit Mode,
-- while hover alpha changes on Blizzard's protected stance controls execute only
-- through Blizzard's SecureHandlerWrapScript contract configured out of combat.

BearMinimum = BearMinimum or {}

local Engine = BearMinimum.StanceBarMouseoverPerformance or {}
BearMinimum.StanceBarMouseoverPerformance = Engine

local FEATURE_KEY = "stanceBarMouseoverPerformance"
local REQUESTED_KEY = "mouseoverStanceBarOptimized"
local LEGACY_KEY = "mouseoverStanceBar"
local BUTTON_COUNT = _G.NUM_STANCE_SLOTS or _G.NUM_SHAPESHIFT_SLOTS or 10

local visibilityDB
local stanceFrame
local secureHandler
local wrappedFrames = setmetatable({}, { __mode = "k" })
local pendingRefresh = false
local nativeProbeRegistered = false
local editModeHookInstalled = false
local editModeOption

local ENTER_SNIPPET = [[
local bar = control:GetFrameRef("stanceBar")
if bar then bar:SetAlpha(1) end
]]

local LEAVE_SNIPPET = [[
local bar = control:GetFrameRef("stanceBar")
if bar then bar:SetAlpha(0) end
]]

local SafeCall = BM_SafeCall

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function GetVisibilityDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.visibility = root.visibility or {}
    local db = root.visibility
    if db[REQUESTED_KEY] == nil then db[REQUESTED_KEY] = db[LEGACY_KEY] == true end
    db[LEGACY_KEY] = nil
    visibilityDB = db
    return db
end

local function MasterEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function IsEnabled(db)
    return MasterEnabled() and db and db[REQUESTED_KEY] == true
end

local function ResolveStanceFrame()
    local resolved = _G.StanceBar or _G.StanceBarFrame
    if stanceFrame ~= resolved then stanceFrame = resolved end
    return stanceFrame
end

local function EnsureSecureHandler()
    if secureHandler then return secureHandler end
    if InCombat() or type(CreateFrame) ~= "function" then return nil end

    secureHandler = CreateFrame(
        "Frame",
        "BearMinimumStanceBarMouseoverSecureHandler",
        UIParent,
        "SecureHandlerBaseTemplate"
    )
    return secureHandler
end

local function AddHoverTarget(target)
    if not target or wrappedFrames[target] then return true end
    if InCombat() then return false end

    local handler = EnsureSecureHandler()
    if not handler or type(handler.WrapScript) ~= "function" then return false end

    local okEnter = pcall(handler.WrapScript, handler, target, "OnEnter", ENTER_SNIPPET)
    if not okEnter then return false end

    local okLeave = pcall(handler.WrapScript, handler, target, "OnLeave", LEAVE_SNIPPET)
    if not okLeave then
        if type(handler.UnwrapScript) == "function" then
            pcall(handler.UnwrapScript, handler, target, "OnEnter")
        end
        return false
    end

    wrappedFrames[target] = true
    return true
end

local function RemoveHoverTargets()
    if InCombat() then
        pendingRefresh = true
        return false
    end

    local handler = secureHandler
    if handler and type(handler.UnwrapScript) == "function" then
        for target in pairs(wrappedFrames) do
            pcall(handler.UnwrapScript, handler, target, "OnEnter")
            pcall(handler.UnwrapScript, handler, target, "OnLeave")
            wrappedFrames[target] = nil
        end
    else
        for target in pairs(wrappedFrames) do wrappedFrames[target] = nil end
    end
    return true
end

local function ApplyInitialAlpha(frame)
    if InCombat() or not frame or type(frame.SetAlpha) ~= "function" then return end

    local hovered = false
    for target in pairs(wrappedFrames) do
        if type(target.IsMouseOver) == "function" and SafeCall(target.IsMouseOver, target) == true then
            hovered = true
            break
        end
    end
    SafeCall(frame.SetAlpha, frame, hovered and 1 or 0)
end

local function RestoreBlizzardAlpha()
    local frame = ResolveStanceFrame()
    if InCombat() or not frame or type(frame.SetAlpha) ~= "function" then
        pendingRefresh = true
        return
    end
    SafeCall(frame.SetAlpha, frame, 1)
end

local hoverTicker = nil
local lastHoverAlpha = nil

local function StopHoverTicker()
    if hoverTicker and type(hoverTicker.Cancel) == "function" then
        hoverTicker:Cancel()
    end
    hoverTicker = nil
    lastHoverAlpha = nil
end

local function IsStanceAreaHovered(frame)
    if not frame then return false end
    if type(frame.IsMouseOver) == "function" and frame:IsMouseOver() then
        return true
    end
    local count = BUTTON_COUNT or 10
    for i = 1, count do
        local btn = _G["StanceButton" .. i]
        if btn and type(btn.IsShown) == "function" and btn:IsShown()
            and type(btn.IsMouseOver) == "function" and btn:IsMouseOver() then
            return true
        end
    end
    return false
end

local function UpdateHoverAlpha()
    if InCombat() then pendingRefresh = true; return end
    local db = visibilityDB or GetVisibilityDB()
    local frame = ResolveStanceFrame()
    if not frame or not IsEnabled(db) then
        StopHoverTicker()
        return
    end
    local target = IsStanceAreaHovered(frame) and 1 or 0
    if lastHoverAlpha ~= target then
        lastHoverAlpha = target
        SafeCall(frame.SetAlpha, frame, target)
    end
end

local function StartHoverTicker()
    if hoverTicker then return end
    hoverTicker = C_Timer.NewTicker(0.25, UpdateHoverAlpha)
end

local function ConfigureSecureMouseover()
    local db = visibilityDB or GetVisibilityDB()
    local frame = ResolveStanceFrame()
    if not frame then return false end

    if not IsEnabled(db) then
        StopHoverTicker()
        if not InCombat() then
            RemoveHoverTargets()
            RestoreBlizzardAlpha()
        else
            pendingRefresh = true
        end
        return true
    end

    -- Zero-taint hover: avoid wrapping protected StanceBar/StanceButton frames.
    if not InCombat() then
        RemoveHoverTargets()
        pendingRefresh = false
    end

    StartHoverTicker()
    UpdateHoverAlpha()
    return true
end

local function SetMouseoverEnabled(enabled)
    local db = visibilityDB or GetVisibilityDB()
    if not db then return end
    db[REQUESTED_KEY] = enabled == true
    db[LEGACY_KEY] = nil
    ConfigureSecureMouseover()
end

local function IsStanceSystem(systemFrame)
    if not systemFrame then return false end

    local editModeSystem = _G.Enum and _G.Enum.EditModeSystem
    local actionBarIndices = _G.Enum and _G.Enum.EditModeActionBarSystemIndices
    if editModeSystem and actionBarIndices
        and systemFrame.system == editModeSystem.ActionBar
        and systemFrame.systemIndex == actionBarIndices.StanceBar then
        return true
    end

    return systemFrame == _G.StanceBar or systemFrame == _G.StanceBarFrame
end

local function EnsureEditModeOption(dialog)
    if editModeOption or not dialog or not dialog.Buttons or not dialog.Buttons.RevertChangesButton or not CreateFrame then
        return editModeOption
    end

    local option = CreateFrame("Frame", "BearMinimumStanceBarMouseoverEditModeOption", UIParent)
    option:SetSize(132, 28)
    option:SetFrameStrata("DIALOG")
    local btnRef = dialog.Buttons.RevertChangesButton
    local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
    local bh = (btnRef:GetHeight() or 22) * 0.5
    if rx and ry then
        option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 10, ry + bh)
    end

    local button = CreateFrame("CheckButton", nil, option, "UICheckButtonTemplate")
    button:SetSize(24, 24)
    button:SetPoint("LEFT", option, "LEFT", 0, 0)
    button:SetScript("OnClick", function(self)
        SetMouseoverEnabled(self:GetChecked() == true)
    end)

    local label = option:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    label:SetPoint("LEFT", button, "RIGHT", 2, 0)
    label:SetText("Mouseover")

    option.Button = button
    option.Label = label
    option:Hide()
    editModeOption = option
    return option
end

local function RefreshEditModeOption(dialog, systemFrame)
    local isStance = IsStanceSystem(systemFrame)

    if not isStance then
        if editModeOption and editModeOption.IsShown and editModeOption:IsShown() then
            editModeOption:Hide()
        end
        return
    end

    local option = EnsureEditModeOption(dialog)
    if not option then return end

    local btnRef = dialog and dialog.Buttons and dialog.Buttons.RevertChangesButton
    if btnRef then
        local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
        local bh = (btnRef:GetHeight() or 22) * 0.5
        if rx and ry then
            option:ClearAllPoints()
            option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 10, ry + bh)
        end
    end
    local db = visibilityDB or GetVisibilityDB()
    option.Button:SetChecked(db and db[REQUESTED_KEY] == true or false)
    option:Show()
end

local function InstallEditModeHook()
    if editModeHookInstalled or not hooksecurefunc then return end
    local mixin = _G.EditModeSystemSettingsDialogMixin
    if type(mixin) ~= "table" or type(mixin.AttachToSystemFrame) ~= "function" then return end

    hooksecurefunc(mixin, "AttachToSystemFrame", function(dialog, systemFrame)
        if C_Timer and C_Timer.After then C_Timer.After(0, function() RefreshEditModeOption(dialog, systemFrame) end) end
    end)
    editModeHookInstalled = true

    local dialog = _G.EditModeSystemSettingsDialog
    if dialog and dialog.IsShown and dialog:IsShown() and dialog.attachedToSystem then
        RefreshEditModeOption(dialog, dialog.attachedToSystem)
    end
end

local function RegisterNativeProbe()
    if nativeProbeRegistered or type(BM_RegisterNativeCPUProbe) ~= "function" then return end
    BM_RegisterNativeCPUProbe(
        "secureStanceBarMouseoverRefresh",
        "Secure stance-bar mouseover configuration",
        ConfigureSecureMouseover,
        true
    )
    nativeProbeRegistered = true
end

function Engine:Refresh()
    GetVisibilityDB()
    ConfigureSecureMouseover()
end

function Engine:Enable()
    GetVisibilityDB()
    InstallEditModeHook()
    RegisterNativeProbe()
    ConfigureSecureMouseover()
end

function Engine:Disable()
    StopHoverTicker()
    if InCombat() then
        pendingRefresh = true
        return
    end
    RemoveHoverTargets()
    RestoreBlizzardAlpha()
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Stance Bar Mouseover Performance",
        description = "Secure stance-bar mouseover visibility controlled from Blizzard Edit Mode.",
        defaultEnabled = true,
        alwaysOn = true,
        hideFromOptions = true,
        enable = function() Engine:Enable() end,
        disable = function() Engine:Disable() end,
    })
end

local installFrame = CreateFrame and CreateFrame("Frame") or nil
if installFrame then
    installFrame:RegisterEvent("PLAYER_LOGIN")
    installFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    installFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    installFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    installFrame:RegisterEvent("UPDATE_SHAPESHIFT_USABLE")
    installFrame:RegisterEvent("ADDON_LOADED")
    installFrame:SetScript("OnEvent", function(_, event, addonName)
        if event == "ADDON_LOADED" and addonName ~= "Blizzard_EditMode" and addonName ~= "Blizzard_ActionBar" then return end
        GetVisibilityDB()
        InstallEditModeHook()
        RegisterNativeProbe()

        if InCombat() then
            pendingRefresh = true
            return
        end

        if event == "PLAYER_REGEN_ENABLED" or pendingRefresh
            or event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD"
            or event == "UPDATE_SHAPESHIFT_FORMS" or event == "UPDATE_SHAPESHIFT_USABLE"
            or event == "ADDON_LOADED" then
            ConfigureSecureMouseover()
        end
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0.10, function()
        GetVisibilityDB()
        InstallEditModeHook()
        if not InCombat() then ConfigureSecureMouseover() else pendingRefresh = true end
    end)
    C_Timer.After(1.35, function()
        InstallEditModeHook()
        RegisterNativeProbe()
        if not InCombat() then ConfigureSecureMouseover() else pendingRefresh = true end
    end)
end
