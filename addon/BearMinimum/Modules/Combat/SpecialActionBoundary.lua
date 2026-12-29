-- / shared Blizzard special-action ownership boundary.
-- keep the transition boundary held until Blizzard's special-action
-- lifecycle has had a bounded settle window; stale timers cannot release newer transitions.
-- generic special-action UPDATE events only begin the bounded
-- transition hold when Blizzard reports a real special-action state or a real transition
-- is already in progress. Ordinary /reload reconstruction must not suspend normal HUD/bar presentation.
-- Vehicle, override, and possess action-bar states remain Blizzard-owned and untouched.
-- While that ownership is active (or transitioning), BearMinimum suspends normal
-- hidden-bar reapplication, parks the shadow SBA driver without protected mutation,
-- and hides the BearMinimum Assisted Combat HUD. Normal behavior resumes afterward.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Boundary = Runtime.TT082SpecialActionBoundary or {}
Runtime.TT082SpecialActionBoundary = Boundary

local TRANSITION_HOLD_SECONDS = 1.50
local transitionHold = false
local transitionReason
local transitionGeneration = 0
local lastSuspended
local lastReason = "normal"
local hudHooked = false

local SafeCall = BM_SafeCall

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("TT082SpecialActionBoundary", action, fields)
    end
end

local function DirectState()
    if C_ActionBar and type(C_ActionBar.HasVehicleActionBar) == "function"
        and SafeCall(C_ActionBar.HasVehicleActionBar) == true then
        return true, "vehicle_action_bar"
    end
    if C_ActionBar and type(C_ActionBar.HasOverrideActionBar) == "function"
        and SafeCall(C_ActionBar.HasOverrideActionBar) == true then
        return true, "override_action_bar"
    end
    if type(UnitHasVehicleUI) == "function" and SafeCall(UnitHasVehicleUI, "player") == true then
        return true, "vehicle_ui"
    end
    if C_ActionBar and type(C_ActionBar.IsPossessBarVisible) == "function"
        and SafeCall(C_ActionBar.IsPossessBarVisible) == true then
        return true, "possess_bar"
    end
    return false, "normal"
end

function Boundary:IsSuspended()
    if transitionHold then return true end
    local active = DirectState()
    return active == true
end

function Boundary:GetReason()
    if transitionHold then return transitionReason or "transition" end
    local active, reason = DirectState()
    return active and reason or "normal"
end

local function EnforceHUDVisibility()
    local viewer = _G.BearMinimumAssistedCombatViewer
    if not viewer then return end

    if not hudHooked and type(viewer.HookScript) == "function" then
        hudHooked = true
        viewer:HookScript("OnShow", function(self)
            if Boundary:IsSuspended() and type(self.Hide) == "function" then
                self:Hide()
            end
        end)
    end

    if Boundary:IsSuspended() and type(viewer.IsShown) == "function"
        and SafeCall(viewer.IsShown, viewer) == true and type(viewer.Hide) == "function" then
        viewer:Hide()
    end
end

local function NotifyConsumers()
    local actionBars = Runtime.ActionBarHideSelection
    if type(actionBars) == "table" and type(actionBars.Refresh) == "function" then
        actionBars:Refresh("special_action_boundary")
    end

    local driver = Runtime.TT078ShadowSBADriver
    if type(driver) == "table" and type(driver.Refresh) == "function" then
        driver:Refresh()
    end

    local viewer = Runtime.AssistedCombatViewer
    if type(viewer) == "table" and type(viewer.Refresh) == "function" then
        viewer:Refresh(true)
    end

    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) == "table" and type(native.Refresh) == "function" then
        native:Refresh(false)
    end

    EnforceHUDVisibility()
    C_Timer.After(0, EnforceHUDVisibility)
    C_Timer.After(0.10, EnforceHUDVisibility)
    C_Timer.After(0.50, EnforceHUDVisibility)
    C_Timer.After(1.50, EnforceHUDVisibility)
end

local function PublishState(reason)
    local suspended = Boundary:IsSuspended()
    local resolvedReason = Boundary:GetReason()
    local stateChanged = suspended ~= lastSuspended
    local reasonChanged = resolvedReason ~= lastReason

    if stateChanged or reasonChanged then
        lastSuspended = suspended
        lastReason = resolvedReason
        DiagnosticEvent("SUSPENSION_CHANGED", {
            suspended = suspended,
            reason = resolvedReason,
            trigger = reason or "unknown",
            blizzardControlsUntouched = true,
        })
        if stateChanged then
            NotifyConsumers()
        elseif suspended then
            EnforceHUDVisibility()
        end
    elseif suspended then
        EnforceHUDVisibility()
    end
end

local function Reconcile(reason, generation)
    if generation ~= transitionGeneration then return end
    transitionHold = false
    transitionReason = nil
    PublishState(reason)
end

local function QueueReconcile(reason, generation)
    C_Timer.After(TRANSITION_HOLD_SECONDS, function()
        Reconcile(reason .. "_settled", generation)
    end)
end

local function BeginTransition(reason)
    transitionGeneration = transitionGeneration + 1
    local generation = transitionGeneration
    transitionHold = true
    transitionReason = reason or "transition"
    PublishState(reason)
    QueueReconcile(reason or "transition", generation)
end

local function ShouldBeginGenericTransition()
    if transitionHold then return true end
    local active = DirectState()
    return active == true
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "UNIT_ENTERING_VEHICLE",
    "UNIT_ENTERED_VEHICLE",
    "UNIT_EXITED_VEHICLE",
    "UPDATE_VEHICLE_ACTIONBAR",
    "UPDATE_OVERRIDE_ACTIONBAR",
    "UPDATE_POSSESS_BAR",
    "UPDATE_BONUS_ACTIONBAR",
    "ACTIONBAR_PAGE_CHANGED",
}) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, arg1)
    if (event == "UNIT_ENTERING_VEHICLE" or event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE")
        and arg1 ~= "player" then
        return
    end

    if event == "UNIT_ENTERING_VEHICLE"
        or event == "UNIT_ENTERED_VEHICLE"
        or event == "UNIT_EXITED_VEHICLE" then
        BeginTransition(event)
        return
    end

    if event == "UPDATE_VEHICLE_ACTIONBAR"
        or event == "UPDATE_OVERRIDE_ACTIONBAR"
        or event == "UPDATE_POSSESS_BAR" then
        if ShouldBeginGenericTransition() then
            BeginTransition(event)
        else
            PublishState(event)
        end
        return
    end

    PublishState(event)
end)

PublishState("load")
