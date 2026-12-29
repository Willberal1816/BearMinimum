-- bounded event-settle refresh for Rotation Helper state.
--
-- The normal viewer/FastPath path remains authoritative. This coordinator adds no
-- continuous polling. It only re-samples the viewer after game events whose first
-- synchronous/next-frame observation can occur before Blizzard has finished updating
-- recommendation, form/action-page, or binding state. It also gives raid-buff aura
-- changes one bounded trailing recheck so a late aura materialization cannot leave a
-- stale priority recommendation behind.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Responsive = Runtime.AssistedCombatViewerResponsiveRefresh or {}
Runtime.AssistedCombatViewerResponsiveRefresh = Responsive

local ACTION_SETTLE_DELAY = 0.03
local FORM_SETTLE_DELAY = 0.065
local AURA_SETTLE_DELAY = 0.04

local viewerImmediateQueued = false
local viewerSettleGeneration = 0
local auraSettleGeneration = 0
local immediateRefreshCount = 0
local settledRefreshCount = 0
local auraSettleRefreshCount = 0
local lastEvent = "none"

local function InCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function RefreshViewer()
    local viewer = Runtime.AssistedCombatViewer
    if type(viewer) == "table" and type(viewer.Refresh) == "function" then
        viewer:Refresh(true)
        return true
    end
    return false
end

local function QueueViewerRefresh(event, settleDelay)
    lastEvent = event or "unknown"
    viewerSettleGeneration = viewerSettleGeneration + 1
    local generation = viewerSettleGeneration

    if not viewerImmediateQueued then
        viewerImmediateQueued = true
        C_Timer.After(0, function()
            viewerImmediateQueued = false
            if RefreshViewer() then immediateRefreshCount = immediateRefreshCount + 1 end
        end)
    end

    C_Timer.After(settleDelay or ACTION_SETTLE_DELAY, function()
        if generation ~= viewerSettleGeneration then return end
        if RefreshViewer() then settledRefreshCount = settledRefreshCount + 1 end
    end)
end

local function IsRelevantAuraUnit(unit)
    if unit == "player" then return true end
    if type(unit) ~= "string" then return false end
    return unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil
end

local function QueueAuraSettleRefresh(unit)
    if InCombat() or not IsRelevantAuraUnit(unit) then return end

    auraSettleGeneration = auraSettleGeneration + 1
    local generation = auraSettleGeneration
    C_Timer.After(AURA_SETTLE_DELAY, function()
        if generation ~= auraSettleGeneration or InCombat() then return end
        local priority = Runtime.AssistedCombatHUDGroupBuffPriority
        if type(priority) == "table" and type(priority.Refresh) == "function" then
            priority:Refresh()
            auraSettleRefreshCount = auraSettleRefreshCount + 1
        end
    end)
end

function Responsive:Refresh()
    QueueViewerRefresh("manual", ACTION_SETTLE_DELAY)
end

function Responsive:GetDiagnosticState()
    return {
        eventDriven = true,
        continuousPolling = false,
        lastEvent = lastEvent,
        immediateRefreshCount = immediateRefreshCount,
        settledRefreshCount = settledRefreshCount,
        auraSettleRefreshCount = auraSettleRefreshCount,
        actionSettleMs = math.floor(ACTION_SETTLE_DELAY * 1000 + 0.5),
        formSettleMs = math.floor(FORM_SETTLE_DELAY * 1000 + 0.5),
        auraSettleMs = math.floor(AURA_SETTLE_DELAY * 1000 + 0.5),
    }
end

local eventFrame = CreateFrame("Frame")
local actionEvents = {
    "ASSISTED_COMBAT_ACTION_SPELL_CAST",
    "UPDATE_BINDINGS",
    "ACTIONBAR_SLOT_CHANGED",
    "SPELLS_CHANGED",
}
local formEvents = {
    "UPDATE_SHAPESHIFT_FORM",
    "UPDATE_SHAPESHIFT_USABLE",
    "UPDATE_BONUS_ACTIONBAR",
    "ACTIONBAR_PAGE_CHANGED",
    "SPELL_UPDATE_USABLE",
    "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED",
}

for _, event in ipairs(actionEvents) do eventFrame:RegisterEvent(event) end
for _, event in ipairs(formEvents) do eventFrame:RegisterEvent(event) end
eventFrame:RegisterEvent("UNIT_AURA")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "UNIT_AURA" then
        QueueAuraSettleRefresh(arg1)
        return
    end

    if event == "UPDATE_SHAPESHIFT_FORM"
        or event == "UPDATE_SHAPESHIFT_USABLE"
        or event == "UPDATE_BONUS_ACTIONBAR"
        or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "SPELL_UPDATE_USABLE"
        or event == "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED" then
        QueueViewerRefresh(event, FORM_SETTLE_DELAY)
        return
    end

    QueueViewerRefresh(event, ACTION_SETTLE_DELAY)
end)
