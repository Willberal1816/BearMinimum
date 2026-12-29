-- hide an already-placed native Single-Button Assistant action.
-- Presentation only: no slot ownership, provisioning, secure host, clicks, or
-- binding and action-bar visibility changes. Alpha writes occur outside combat.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Presentation = Runtime.TT085SBAButtonPresentation or {}
Runtime.TT085SBAButtonPresentation = Presentation

-- Existing bar/vehicle owners notify through this retired driver hook.
-- This compatibility key now calls presentation-only code, not a button driver.
Runtime.TT078ShadowSBADriver = Presentation

local FEATURE_KEY = "assistedCombatViewer"
local PREFIXES = {
    "MultiBar7Button", "MultiBar6Button", "MultiBar5Button",
    "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBarBottomRightButton", "MultiBarBottomLeftButton",
    "ActionButton",
}

local hiddenButton, hiddenSlot, originalAlpha
local queued, pendingCombat = false, false

local SafeCall = BM_SafeCall

local function SafeNumber(value)
    local ok, number = pcall(tonumber, value)
    return ok and number or nil
end

local function InCombat()
    return type(InCombatLockdown) == "function"
        and SafeCall(InCombatLockdown) == true
end

local function FeatureEnabled()
    return type(BM_IsFeatureEnabled) ~= "function"
        or BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function EditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function"
        and SafeCall(manager.IsEditModeActive, manager) == true then
        return true
    end
    return manager.editModeActive == true
end

local function SpecialActionActive()
    local boundary = Runtime.TT082SpecialActionBoundary
    return type(boundary) == "table"
        and type(boundary.IsSuspended) == "function"
        and SafeCall(boundary.IsSuspended, boundary) == true
end

local function IsNativeAssistedAction(slot)
    if type(slot) ~= "number" or not C_ActionBar
        or type(C_ActionBar.IsAssistedCombatAction) ~= "function" then
        return false
    end
    return SafeCall(C_ActionBar.IsAssistedCombatAction, slot) == true
end

local function IsStockButtonVisible(button)
    if not button or SafeCall(button.IsVisible, button) ~= true then return false end
    local parent = SafeCall(button.GetParent, button)
    return parent ~= nil and SafeCall(parent.IsVisible, parent) == true
end

local function HasKeybinding(button)
    if type(GetBindingKey) ~= "function" then return true end
    local action = button and button.bindingAction
    if type(action) == "string" and action ~= "" then
        local key = SafeCall(GetBindingKey, action)
        if type(key) == "string" and key ~= "" then return true end
    end
    local name = SafeCall(button.GetName, button)
    if type(name) ~= "string" or name == "" then return true end
    local key = SafeCall(GetBindingKey, "CLICK " .. name .. ":LeftButton")
    return type(key) == "string" and key ~= ""
end

local function PreviouslyOwnedSlot()
    local root = type(BM_DB) == "function" and SafeCall(BM_DB) or nil
    local prior = root and root.tt078ShadowSBA
    return prior and SafeNumber(prior.ownedSlot) or nil
end

local function FindUnboundNativeButton()
    local preferred = PreviouslyOwnedSlot()
    local fallback, fallbackSlot
    for _, prefix in ipairs(PREFIXES) do
        for index = 1, 12 do
            local button = _G[prefix .. index]
            local slot = button and SafeNumber(button.action) or nil
            if IsNativeAssistedAction(slot) and IsStockButtonVisible(button)
                and not HasKeybinding(button) then
                if preferred and slot == preferred then return button, slot end
                if not fallback then fallback, fallbackSlot = button, slot end
            end
        end
    end
    return fallback, fallbackSlot
end

local function RestoreOriginalAlpha()
    local button, alpha = hiddenButton, originalAlpha
    hiddenButton, hiddenSlot, originalAlpha = nil, nil, nil
    if not button then return end
    -- Never overwrite presentation changes already made by another owner.
    local current = SafeNumber(SafeCall(button.GetAlpha, button))
    if current and current <= 0.001 then
        SafeCall(button.SetAlpha, button, alpha or 1)
    end
end

local function Reconcile()
    if InCombat() then
        pendingCombat = true
        return
    end
    pendingCombat = false

    if not FeatureEnabled() or EditModeOpen() or SpecialActionActive() then
        RestoreOriginalAlpha()
        return
    end

    local button, slot = FindUnboundNativeButton()
    if hiddenButton and (hiddenButton ~= button or hiddenSlot ~= slot) then
        RestoreOriginalAlpha()
    end
    if not button then return end

    local current = SafeNumber(SafeCall(button.GetAlpha, button))
    if hiddenButton == button then
        if current and current > 0.001 then
            SafeCall(button.SetAlpha, button, 0)
        end
        return
    end

    -- Preserve another presenter's already invisible button.
    if not current or current <= 0.001 then return end
    local ok = pcall(button.SetAlpha, button, 0)
    if ok and SafeNumber(SafeCall(button.GetAlpha, button)) == 0 then
        hiddenButton, hiddenSlot, originalAlpha = button, slot, current
    end
end

local function QueueRefresh()
    if queued then return end
    queued = true
    local function Run()
        queued = false
        Reconcile()
    end
    C_Timer.After(0, Run)
end

function Presentation:Refresh()
    QueueRefresh()
end

function Presentation:GetDiagnosticState()
    return {
        nativeStockButtonOnly = true,
        hostCreated = false,
        ownsActionSlot = false,
        changesBindings = false,
        combatMutation = false,
        alphaHidden = hiddenButton ~= nil,
        deferredUntilCombatEnds = pendingCombat,
    }
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "ACTIONBAR_PAGE_CHANGED",
    "UPDATE_BONUS_ACTIONBAR", "EDIT_MODE_LAYOUTS_UPDATED",
}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", QueueRefresh)

if EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
    EventRegistry:RegisterCallback("EditMode.Enter", function() if C_Timer and C_Timer.After then C_Timer.After(0, QueueRefresh) end end, Presentation)
    EventRegistry:RegisterCallback("EditMode.Exit", function() if C_Timer and C_Timer.After then C_Timer.After(0, QueueRefresh) end end, Presentation)
end

for _, name in ipairs({
    "BM_SetEnabled", "BM_SetFeatureEnabled",
    "BM_SetDiagnosticFeatureSuppressed",
}) do
    if type(_G[name]) == "function" then
        hooksecurefunc(name, QueueRefresh)
    end
end

QueueRefresh()
C_Timer.After(0.75, QueueRefresh)
