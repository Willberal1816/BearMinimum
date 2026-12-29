-- TT-081: Prey quest handoff boundary correction.
-- Blizzard can continue reporting the just-finished Prey quest briefly while the
-- next quest is being accepted. Wait for the accepted quest to become the live
-- Prey quest, then force one bounded Objective Tracker rebuild so the verified
-- Prey presentation cannot inherit the prior hunt's Final/Go Kill Boss state.
-- TT-099: lifecycle polling is limited to actual Prey quests and is suspended
-- inside any instance and during vehicle/override/possess transitions.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local pendingToken = 0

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

local function GetEligibleActivePreyQuestID()
    if IsPreySuspended() then return nil end
    return GetActivePreyQuestID()
end

local function IsPreyQuestID(questID)
    questID = CoerceQuestID(questID)
    if not questID or not (C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function") then return false end
    local ok, value = pcall(C_QuestLog.GetTitleForQuestID, questID)
    if not ok or IsSecret(value) then return false end
    if type(value) == "table" then
        local okTitle, title = pcall(function() return value.title end)
        value = okTitle and title or nil
    end
    if type(value) ~= "string" or IsSecret(value) then return false end
    return string.lower(value):match("^%s*prey%s*:") ~= nil
end

local function MarkTrackerDirty()
    if IsPreySuspended() then return end
    local tracker = _G.QuestObjectiveTracker
    if tracker and type(tracker.MarkDirty) == "function" then
        pcall(tracker.MarkDirty, tracker)
    end
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("PreyLifecycleBoundary", action, fields)
    end
end

local function QueueUntilAcceptedPreyIsLive(acceptedQuestID)
    acceptedQuestID = CoerceQuestID(acceptedQuestID)
    if IsPreySuspended() or not acceptedQuestID
        or not (C_Timer and type(C_Timer.After) == "function") then return end

    local activeQuestID = GetEligibleActivePreyQuestID()
    if activeQuestID ~= acceptedQuestID and not IsPreyQuestID(acceptedQuestID) then
        return
    end

    pendingToken = pendingToken + 1
    local token = pendingToken
    local remaining = 16

    local function Check()
        if token ~= pendingToken or IsPreySuspended() then return end

        if GetEligibleActivePreyQuestID() == acceptedQuestID then
            -- The authoritative Prey quest identity has now crossed the lifecycle
            -- boundary. One tracker rebuild makes the existing Prey owner observe
            -- that new ID before it can reuse the prior pooled progress bar state.
            MarkTrackerDirty()
            C_Timer.After(0.05, function()
                if token == pendingToken and not IsPreySuspended() then MarkTrackerDirty() end
            end)
            DiagnosticEvent("ACCEPTED_QUEST_BOUNDARY_SETTLED", { questID = acceptedQuestID })
            return
        end

        remaining = remaining - 1
        if remaining > 0 then
            C_Timer.After(0.15, Check)
        end
    end

    C_Timer.After(0, Check)
end

local function QueueUntilRetiredPreyClears(retiredQuestID)
    retiredQuestID = CoerceQuestID(retiredQuestID)
    if IsPreySuspended() or not retiredQuestID
        or not (C_Timer and type(C_Timer.After) == "function") then return end

    pendingToken = pendingToken + 1
    local token = pendingToken
    local remaining = 16

    local function Check()
        if token ~= pendingToken or IsPreySuspended() then return end

        local activeQuestID = GetEligibleActivePreyQuestID()
        if activeQuestID ~= retiredQuestID then
            MarkTrackerDirty()
            DiagnosticEvent("RETIRED_QUEST_BOUNDARY_CLEARED", {
                retiredQuestID = retiredQuestID,
                activeQuestID = activeQuestID,
            })
            return
        end

        remaining = remaining - 1
        if remaining > 0 then
            C_Timer.After(0.15, Check)
        end
    end

    C_Timer.After(0, Check)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("QUEST_ACCEPTED")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
local SPECIAL_ACTION_EVENTS = {
    UNIT_ENTERING_VEHICLE = true,
    UNIT_ENTERED_VEHICLE = true,
    UNIT_EXITED_VEHICLE = true,
    UPDATE_VEHICLE_ACTIONBAR = true,
    UPDATE_OVERRIDE_ACTIONBAR = true,
    UPDATE_POSSESS_BAR = true,
}
for event in pairs(SPECIAL_ACTION_EVENTS) do eventFrame:RegisterEvent(event) end
eventFrame:SetScript("OnEvent", function(_, event, questID)
    if SPECIAL_ACTION_EVENTS[event] then
        pendingToken = pendingToken + 1
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        if IsPreySuspended() then pendingToken = pendingToken + 1 end
        return
    end

    if IsPreySuspended() then return end
    questID = CoerceQuestID(questID)
    if not questID then return end

    if event == "QUEST_ACCEPTED" then
        QueueUntilAcceptedPreyIsLive(questID)
        return
    end

    if event == "QUEST_TURNED_IN"
        and (GetEligibleActivePreyQuestID() == questID or IsPreyQuestID(questID)) then
        QueueUntilRetiredPreyClears(questID)
    end
end)
