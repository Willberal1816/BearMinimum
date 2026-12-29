-- BearMinimum Prey Hunt visual/final-effect suppression.
-- Blizzard owns Prey quest state, map pins, and widget lifecycle. BearMinimum
-- suppresses only the intrusive Prey power-bar visual and its Final scripted
-- model-scene effect. World-map data providers and pins are intentionally untouched.
-- TT-099: no visual mutation occurs without a live Prey hunt, inside any
-- instance, or during vehicle/override/possess ownership transitions.

local preySetupHooked = false
local applyEffectHooked = false
local pending = setmetatable({}, { __mode = "k" })
local restoreRegions = setmetatable({}, { __mode = "k" })

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function CoerceQuestID(value)
    if value == nil or IsSecret(value) then return nil end
    local ok, number = pcall(tonumber, value)
    if not ok or type(number) ~= "number" or number <= 0 then return nil end
    return math.floor(number + 0.5)
end

local function IsAnyInstance()
    if type(IsInInstance) ~= "function" then return false end
    local ok, inInstance = pcall(IsInInstance)
    return ok and inInstance == true
end

local function CallTrue(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, value = pcall(fn, ...)
    return ok and value == true
end

local function IsSpecialActionSuspended()
    local runtimeOwner = BearMinimum and BearMinimum
    local boundary = runtimeOwner and runtimeOwner.TT082SpecialActionBoundary
    if type(boundary) == "table" and CallTrue(boundary.IsSuspended, boundary) then return true end
    if C_ActionBar and CallTrue(C_ActionBar.HasVehicleActionBar) then return true end
    if C_ActionBar and CallTrue(C_ActionBar.HasOverrideActionBar) then return true end
    if C_ActionBar and CallTrue(C_ActionBar.IsPossessBarVisible) then return true end
    return CallTrue(UnitHasVehicleUI, "player")
end

local function IsPreySuspended()
    return IsAnyInstance() or IsSpecialActionSuspended()
end

local function GetActivePreyQuestID()
    if not (C_QuestLog and type(C_QuestLog.GetActivePreyQuest) == "function") then return nil end
    local ok, value = pcall(C_QuestLog.GetActivePreyQuest)
    if not ok then return nil end
    return CoerceQuestID(value)
end

local function PreyContextAllowed()
    return not IsPreySuspended() and GetActivePreyQuestID() ~= nil
end

local function ReadField(object, field)
    if object == nil then return nil end
    local ok, value = pcall(function() return object[field] end)
    if not ok then return nil end
    if IsSecret(value) then return nil end
    return value
end

local function IsPreyProgressFrame(frame)
    if not frame then return false end
    return type(ReadField(frame, "PlayGainProgressAnim")) == "function"
        and type(ReadField(frame, "PlayTransitionAnim")) == "function"
        and ReadField(frame, "StateTexture") ~= nil
end

local function CaptureRegionState(region)
    if not region or restoreRegions[region] then return end
    local alpha = 1
    local shown = true
    if type(region.GetAlpha) == "function" then
        local ok, value = pcall(region.GetAlpha, region)
        if ok and type(value) == "number" then alpha = value end
    end
    if type(region.IsShown) == "function" then
        local ok, value = pcall(region.IsShown, region)
        if ok then shown = value == true end
    end
    restoreRegions[region] = { alpha = alpha, shown = shown }
end

local function HideVisualRegion(region)
    if not region or not PreyContextAllowed() then return end
    CaptureRegionState(region)
    if type(region.SetAlpha) == "function" then pcall(region.SetAlpha, region, 0) end
    if type(region.Hide) == "function" then pcall(region.Hide, region) end
end

local function RestoreVisualRegions()
    for region, original in pairs(restoreRegions) do
        if region then
            if type(region.SetAlpha) == "function" then pcall(region.SetAlpha, region, original.alpha or 1) end
            if original.shown == true then
                if type(region.Show) == "function" then pcall(region.Show, region) end
            elseif type(region.Hide) == "function" then
                pcall(region.Hide, region)
            end
        end
        restoreRegions[region] = nil
    end
end

local function SuppressPreyVisual(frame)
    if not PreyContextAllowed() or not IsPreyProgressFrame(frame) then return end
    if type(frame.IsForbidden) == "function" then
        local ok, forbidden = pcall(frame.IsForbidden, frame)
        if ok and forbidden then return end
    end

    -- The red target icon is the Prey widget's own texture. Suppress its visual
    -- regions directly as a narrow fallback even if Blizzard re-shows the pooled
    -- widget frame after our main presentation owner has hidden it.
    HideVisualRegion(ReadField(frame, "StateTexture"))
    HideVisualRegion(ReadField(frame, "PriorStateTexture"))
    HideVisualRegion(ReadField(frame, "HighlightTexture"))
    HideVisualRegion(ReadField(frame, "ShineFrame"))

    -- Final/full also creates a separate scripted model-scene effect. Cancel only
    -- the controller attached to this exact Prey frame.
    local effectController = ReadField(frame, "effectController")
    local cancelEffect = effectController and ReadField(effectController, "CancelEffect") or nil
    if type(cancelEffect) == "function" then
        -- Call the controller's own cancellation method only. Never overwrite the
        -- Blizzard-owned frame.effectController lifecycle field.
        pcall(cancelEffect, effectController)
    end
end

local function QueueSuppress(frame)
    if not PreyContextAllowed() or not frame or pending[frame] then return end
    if not (C_Timer and type(C_Timer.After) == "function") then return end

    pending[frame] = true
    C_Timer.After(0, function()
        if not PreyContextAllowed() then pending[frame] = nil return end
        SuppressPreyVisual(frame)
        -- Blizzard's scripted model scene and pooled widget can settle one frame
        -- after Setup/ApplyEffect. One bounded follow-up closes that race without
        -- restoring broad UPDATE_UI_WIDGET polling.
        C_Timer.After(0.10, function()
            pending[frame] = nil
            if PreyContextAllowed() then SuppressPreyVisual(frame) end
        end)
    end)
end

local function SuppressCurrentPreyVisuals()
    if not PreyContextAllowed() then
        RestoreVisualRegions()
        return
    end

    local container = _G.UIWidgetPowerBarContainerFrame
    local widgetFrames = container and ReadField(container, "widgetFrames") or nil
    if type(widgetFrames) ~= "table" then return end

    for _, frame in pairs(widgetFrames) do
        if IsPreyProgressFrame(frame) then
            QueueSuppress(frame)
        end
    end
end

local function EnsureHooks()
    if not PreyContextAllowed() or type(hooksecurefunc) ~= "function" then return false end

    local baseMixin = _G.UIWidgetBaseTemplateMixin
    if not applyEffectHooked
        and type(baseMixin) == "table"
        and type(baseMixin.ApplyEffectToFrame) == "function" then
        local ok = pcall(hooksecurefunc, baseMixin, "ApplyEffectToFrame", function(_, _, _, frame)
            if not PreyContextAllowed() then return end
            if IsPreyProgressFrame(frame) then QueueSuppress(frame) end
        end)
        if ok then applyEffectHooked = true end
    end

    local preyMixin = _G.UIWidgetTemplatePreyHuntProgressMixin
    if not preySetupHooked
        and type(preyMixin) == "table"
        and type(preyMixin.Setup) == "function" then
        local ok = pcall(hooksecurefunc, preyMixin, "Setup", function(self)
            if not PreyContextAllowed() then return end
            -- Setup owns the target-icon atlas/visibility; defer until Blizzard's
            -- setup stack returns, then suppress only this Prey widget.
            QueueSuppress(self)
        end)
        if ok then preySetupHooked = true end
    end

    return preySetupHooked or applyEffectHooked
end

local function Reconcile()
    if PreyContextAllowed() then
        EnsureHooks()
        SuppressCurrentPreyVisuals()
    else
        RestoreVisualRegions()
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("QUEST_ACCEPTED")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("QUEST_LOG_UPDATE")
local SPECIAL_ACTION_EVENTS = {
    UNIT_ENTERING_VEHICLE = true,
    UNIT_ENTERED_VEHICLE = true,
    UNIT_EXITED_VEHICLE = true,
    UPDATE_VEHICLE_ACTIONBAR = true,
    UPDATE_OVERRIDE_ACTIONBAR = true,
    UPDATE_POSSESS_BAR = true,
    UPDATE_BONUS_ACTIONBAR = true,
    ACTIONBAR_PAGE_CHANGED = true,
}
for event in pairs(SPECIAL_ACTION_EVENTS) do eventFrame:RegisterEvent(event) end
eventFrame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" and addonName ~= "Blizzard_UIWidgets" then return end
    if SPECIAL_ACTION_EVENTS[event] then
        if C_Timer and type(C_Timer.After) == "function" then
            -- Defer until every owner has observed the Blizzard transition event;
            -- never mutate Prey presentation from inside the transition callback.
            C_Timer.After(0, Reconcile)
            C_Timer.After(1.60, Reconcile)
        end
        return
    end
    Reconcile()
    if event == "PLAYER_ENTERING_WORLD" and not IsPreySuspended()
        and C_Timer and type(C_Timer.After) == "function" then
        -- One bounded readiness recheck covers reload/login ordering without
        -- restoring broad polling while no live Prey hunt exists.
        C_Timer.After(0.25, Reconcile)
    end
end)

Reconcile()
