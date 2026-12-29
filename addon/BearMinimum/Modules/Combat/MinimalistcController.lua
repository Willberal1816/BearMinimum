-- BearMinimum Minimalistc lifecycle controller.
-- Blizzard owns unit/state/click/menu lifecycles. Party, Target, Focus, child,
-- and cast presentation readiness are independent: a temporarily unavailable
-- surface defers only itself and must never roll back another working surface.

BearMinimum = BearMinimum or {}

local FEATURE_KEY = "minimalistc"
local desired = false
local pending = false
local refreshQueued = false
local queuedFullReason
local queuedTarget = false
local queuedFocus = false
local editModeHooksInstalled = false

local function IsCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

local function Owners()
    local ns = BearMinimum
    return ns.MinimalistcPartyOwner, ns.MinimalistcUnitPresentationOwner, ns.MinimalistcCastBarOwner
end

local function Diagnostic(action, fields)
    local diagnostics = BearMinimum.EnhancedDiagnostics
    if diagnostics and type(diagnostics.Event) == "function" then
        diagnostics:Event("Minimalistc", action, fields)
    end
end

local function RestoreOwners(party, units, casts)
    local ok = true
    if casts and type(casts.Restore) == "function" then ok = casts:Restore() and ok end
    if units and type(units.Restore) == "function" then ok = units:Restore() and ok end
    if party and type(party.Restore) == "function" then ok = party:Restore() and ok end
    return ok
end

local function SetOwnerEnabled(owner, enabled)
    if not owner or type(owner.SetEnabled) ~= "function" then return false end
    return owner:SetEnabled(enabled) == true
end

local function RefreshOwner(owner, scope)
    if not owner or type(owner.Refresh) ~= "function" then return false end
    if scope ~= nil then return owner:Refresh(scope) == true end
    return owner:Refresh() == true
end

local function ApplyEnabled(reason)
    desired = true
    if IsCombat() then pending = true return false end

    local party, units, casts = Owners()

    -- Every owner is attempted independently. A false result means only that
    -- owner/surface is not ready yet; already-working siblings remain active.
    local partyOK = SetOwnerEnabled(party, true)
    local unitOK = SetOwnerEnabled(units, true)
    local castOK = SetOwnerEnabled(casts, true)
    local ok = partyOK and unitOK and castOK

    pending = not ok
    if ok then
        Diagnostic("STATE_APPLIED", { enabled = true, reason = reason or "unknown" })
    end
    return ok
end

local function ApplyDisabled(reason)
    desired = false
    if IsCombat() then pending = true return false end

    local party, units, casts = Owners()
    local ok = RestoreOwners(party, units, casts)
    pending = not ok
    if ok then Diagnostic("STATE_APPLIED", { enabled = false, reason = reason or "unknown" }) end
    return ok
end

local function RefreshActive(reason, scope)
    if not desired then return true end
    if IsCombat() then pending = true return false end

    local party, units, casts = Owners()
    local ok

    if reason == "party" or reason == "editmode" or reason == "world" then
        local partyOK = RefreshOwner(party)
        local unitOK = RefreshOwner(units)
        local castOK = RefreshOwner(casts)
        ok = partyOK and unitOK and castOK
        pending = not ok
    elseif scope == "target" or scope == "focus" then
        -- The main unit and its child are one local chain inside the unit owner.
        -- Target transitions never touch Focus, and Focus transitions never touch Target.
        local unitOK = RefreshOwner(units, scope)
        local castOK = RefreshOwner(casts, scope)
        ok = unitOK and castOK
        if not ok then pending = true end
    else
        -- Unknown/general refreshes are full independent retries, never rollbacks.
        local partyOK = RefreshOwner(party)
        local unitOK = RefreshOwner(units)
        local castOK = RefreshOwner(casts)
        ok = partyOK and unitOK and castOK
        pending = not ok
    end

    return ok
end

local function FlushQueuedRefreshes()
    refreshQueued = false

    local fullReason = queuedFullReason
    local targetRequested = queuedTarget
    local focusRequested = queuedFocus
    queuedFullReason = nil
    queuedTarget = false
    queuedFocus = false

    if not desired then return end
    if fullReason then
        RefreshActive(fullReason)
        return
    end
    if targetRequested then RefreshActive("unit", "target") end
    if focusRequested then RefreshActive("unit", "focus") end
end

local function QueueRefresh(reason, scope)
    if reason == "party" or reason == "editmode" or reason == "world" then
        queuedFullReason = reason
    elseif scope == "target" then
        queuedTarget = true
    elseif scope == "focus" then
        queuedFocus = true
    else
        queuedFullReason = reason or "general"
    end

    if refreshQueued then return end
    local timer = _G.C_Timer
    if type(timer) ~= "table" or type(timer.After) ~= "function" then
        FlushQueuedRefreshes()
        return
    end

    refreshQueued = true
    timer.After(0, FlushQueuedRefreshes)
end

local function InstallEditModeHooks()
    if editModeHooksInstalled then return true end
    local manager = _G.EditModeManagerFrame
    if not manager or type(hooksecurefunc) ~= "function" then return false end

    local installed = false
    if type(manager.EnterEditMode) == "function" then
        hooksecurefunc(manager, "EnterEditMode", function()
            if desired then QueueRefresh("editmode") end
        end)
        installed = true
    end
    if type(manager.ExitEditMode) == "function" then
        hooksecurefunc(manager, "ExitEditMode", function()
            if desired then QueueRefresh("editmode") end
        end)
        installed = true
    end

    editModeHooksInstalled = installed
    return installed
end

local function EnableFeature()
    local changed = not desired
    ApplyEnabled("feature_enable")
    if changed then Diagnostic("ENABLED") end
end

local function DisableFeature()
    local changed = desired
    ApplyDisabled("feature_disable")
    if changed then Diagnostic("DISABLED") end
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "GROUP_ROSTER_UPDATE",
    "PLAYER_ROLES_ASSIGNED",
    "ROLE_CHANGED_INFORM",
    "PLAYER_TARGET_CHANGED",
    "PLAYER_FOCUS_CHANGED",
    "UNIT_TARGET",
    "PLAYER_REGEN_ENABLED",
}) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then InstallEditModeHooks() end

    if event == "PLAYER_REGEN_ENABLED" then
        local hadPending = pending
        local party, units, casts = Owners()
        if party and type(party.OnCombatEnded) == "function" then party:OnCombatEnded() end
        if units and type(units.OnCombatEnded) == "function" then units:OnCombatEnded() end
        if casts and type(casts.OnCombatEnded) == "function" then casts:OnCombatEnded() end

        if desired then ApplyEnabled("combat_end") else ApplyDisabled("combat_end") end
        if hadPending and not pending then
            Diagnostic("POST_COMBAT_REFRESH", { enabled = desired })
        end
        return
    end

    if not desired then return end

    if event == "PLAYER_ENTERING_WORLD" then
        QueueRefresh("world")
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ROLES_ASSIGNED" or event == "ROLE_CHANGED_INFORM" then
        QueueRefresh("party")
    elseif event == "PLAYER_TARGET_CHANGED" then
        QueueRefresh("unit", "target")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        QueueRefresh("unit", "focus")
    elseif event == "UNIT_TARGET" then
        if not IsSecret(unit) and unit == "target" and not IsCombat() then
            QueueRefresh("unit", "target")
        elseif not IsSecret(unit) and unit == "focus" and not IsCombat() then
            QueueRefresh("unit", "focus")
        end
    end
end)

BM_RegisterFeature(FEATURE_KEY, {
    name = "Minimalistc",
    category = "Unit Frames",
    description = "Blizzard-owned compact Player/Party presentation, independent Target/Focus visual mirrors, and untouched Blizzard Target/Focus cast bars.",
    displayOrder = 1,
    defaultEnabled = false,
    enable = EnableFeature,
    disable = DisableFeature,
})

InstallEditModeHooks()
