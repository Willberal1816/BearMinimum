-- BearMinimum Prey Hunt objective-tracker presentation.
-- Blizzard keeps quest/objective ownership. BearMinimum observes the dedicated
-- Prey widget, hides only that widget from deferred normal addon execution, and
-- adds stage progress through Blizzard's own Objective Tracker progress-bar API.
-- TT-099: the presentation owner is inert without a live Prey hunt, inside
-- any instance, or during vehicle/override/possess ownership transitions.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local FEATURE_KEY = "preyObjectiveTracker"
local TRACKER_PROGRESS_KEY = "BearMinimumPreyHuntStage"
local FALLBACK_PROGRESS_BY_STATE = { [0] = 0, [1] = 33, [2] = 66, [3] = 100 }

local state = {
    active = false,
    widgetHooked = false,
    trackerHooked = false,
    gainProgressHooked = false,
    transitionHooked = false,
    activeQuestID = nil,
    freshWidgetQuestID = nil,
    snapshot = nil,
    refreshQueued = false,
    lifecycleRecheckToken = 0,
    retiredQuestID = nil,
    awaitingFreshAcceptedQuestID = nil,
    pendingSuppressionAfterCombat = false,
    progressBar = nil,
    progressBarQuestID = nil,
    preyFrames = setmetatable({}, { __mode = "k" }),
    frameHooks = setmetatable({}, { __mode = "k" }),
    restoreState = setmetatable({}, { __mode = "k" }),
}

local function GetPerformanceProvider()
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) ~= "table"
        or type(provider.PerformanceStart) ~= "function"
        or type(provider.PerformanceFinish) ~= "function"
        or type(provider.PerformanceCount) ~= "function" then
        return nil
    end
    return provider
end

local function PerformanceStart(operation, trigger)
    local provider = GetPerformanceProvider()
    if not provider then return nil end
    return provider:PerformanceStart("prey_objective_tracker", operation, trigger)
end

local function PerformanceFinish(token, actualWorkCount, noOpCount, suppressedCount, workUnitCount)
    if not token then return end
    local provider = GetPerformanceProvider()
    if not provider then return end
    provider:PerformanceFinish(
        token,
        actualWorkCount,
        noOpCount,
        suppressedCount,
        workUnitCount,
        true
    )
end

local function PerformanceCount(operation, trigger, invocationCount, actualWorkCount, noOpCount, suppressedCount, workUnitCount)
    local provider = GetPerformanceProvider()
    if not provider then return end
    provider:PerformanceCount(
        "prey_objective_tracker",
        operation,
        trigger,
        invocationCount,
        actualWorkCount,
        noOpCount,
        suppressedCount,
        workUnitCount,
        true
    )
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function CoerceNumber(value)
    if value == nil or IsSecret(value) then return nil end

    local okString, asString = pcall(tostring, value)
    if not okString or type(asString) ~= "string" then return nil end

    local token = string.match(asString, "^%s*([%+%-]?%d+%.?%d*)%s*$")
        or string.match(asString, "^%s*([%+%-]?%d*%.%d+)%s*$")
    if not token then return nil end

    local okNumber, number = pcall(tonumber, token)
    if not okNumber or type(number) ~= "number" then return nil end
    if number ~= number or number == math.huge or number == -math.huge then return nil end
    return number
end

local function SafeString(value)
    if type(value) ~= "string" or IsSecret(value) then return nil end
    return value
end

local function ReadField(tbl, field)
    if type(tbl) ~= "table" or IsSecret(tbl) then return nil end
    local ok, value = pcall(function() return tbl[field] end)
    if not ok or IsSecret(value) then return nil end
    return value
end

local function GetActivePreyQuestID()
    if not (C_QuestLog and type(C_QuestLog.GetActivePreyQuest) == "function") then return nil end
    local ok, rawQuestID = pcall(C_QuestLog.GetActivePreyQuest)
    if not ok then return nil end
    local questID = CoerceNumber(rawQuestID)
    return questID and questID > 0 and math.floor(questID + 0.5) or nil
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

local function GetEligibleActivePreyQuestID()
    if IsPreySuspended() then return nil end
    return GetActivePreyQuestID()
end

local function SyncActivePreyQuest()
    local questID = GetEligibleActivePreyQuestID()
    local changed = questID ~= state.activeQuestID
    if changed then
        -- Blizzard may reuse the Prey widget frame across hunts. A quest change
        -- or an instance-boundary suspension is therefore a hard lifecycle boundary.
        state.activeQuestID = questID
        state.freshWidgetQuestID = nil
        state.snapshot = nil
        state.progressBar = nil
        state.progressBarQuestID = nil
    end
    return questID, changed
end

local function MarkTrackerDirty()
    local tracker = _G.QuestObjectiveTracker
    if tracker and type(tracker.MarkDirty) == "function" then
        pcall(tracker.MarkDirty, tracker)
    end
end

local function GetQuestTitle(questID)
    if not (questID and C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function") then return nil end
    local ok, value = pcall(C_QuestLog.GetTitleForQuestID, questID)
    if not ok then return nil end
    if type(value) == "table" and not IsSecret(value) then
        return SafeString(ReadField(value, "title"))
    end
    return SafeString(value)
end

local function IsPreyQuestTitle(title)
    title = SafeString(title)
    return title ~= nil and string.lower(title):match("^%s*prey%s*:") ~= nil
end

local function ReadBlockTitle(block)
    if not block then return nil end
    local header = ReadField(block, "HeaderText")
    if header and type(header.GetText) == "function" then
        local ok, text = pcall(header.GetText, header)
        if ok then return SafeString(text) end
    end
    return nil
end

local function GetProgressPercentForState(progressState)
    progressState = CoerceNumber(progressState)
    if progressState == nil then return nil end

    local states = Enum and Enum.PreyHuntProgressState
    if type(states) == "table" then
        local cold = CoerceNumber(states.Cold)
        local warm = CoerceNumber(states.Warm)
        local hot = CoerceNumber(states.Hot)
        local final = CoerceNumber(states.Final)
        if cold ~= nil and progressState == cold then return 0 end
        if warm ~= nil and progressState == warm then return 33 end
        if hot ~= nil and progressState == hot then return 66 end
        if final ~= nil and progressState == final then return 100 end
    end

    return FALLBACK_PROGRESS_BY_STATE[progressState]
end

local function ParsePercent(text)
    text = SafeString(text)
    if not text then return nil end
    local number = tonumber(text:match("(%d+)%s*%%"))
    if not number then return nil end
    return math.max(0, math.min(100, number))
end

local function CaptureSnapshot(widgetInfo)
    if not state.active or type(widgetInfo) ~= "table" or IsSecret(widgetInfo) then return false end

    local questID = SyncActivePreyQuest()
    if not questID then return false end

    local progressState = CoerceNumber(ReadField(widgetInfo, "progressState"))
    local tooltip = SafeString(ReadField(widgetInfo, "tooltip"))
    local barText = SafeString(ReadField(widgetInfo, "barText"))
    local percent = ParsePercent(barText) or ParsePercent(tooltip) or GetProgressPercentForState(progressState)

    if progressState == nil and percent == nil then return false end

    -- A completed hunt can remain Blizzard's reported active Prey quest after
    -- turn-in. Do not let that retired Final widget repopulate our tracker. When
    -- a new accepted hunt reuses the same quest identity, require fresh non-Final
    -- widget data before reopening the BearMinimum progress owner.
    if state.awaitingFreshAcceptedQuestID == questID then
        if percent == nil or percent >= 100 then return false end
        state.retiredQuestID = nil
        state.awaitingFreshAcceptedQuestID = nil
        state.freshWidgetQuestID = nil
        state.snapshot = nil
    elseif state.retiredQuestID == questID then
        return false
    end

    local previous = state.snapshot
    local changed = state.freshWidgetQuestID ~= questID
        or not previous
        or previous.questID ~= questID
        or previous.progressState ~= progressState
        or previous.progressPercent ~= percent

    state.snapshot = {
        questID = questID,
        questTitle = GetQuestTitle(questID),
        progressState = progressState,
        progressPercent = percent,
    }
    state.freshWidgetQuestID = questID
    return changed
end

local function CaptureSnapshotFromFrame(frame)
    if not state.active or not frame then return false end

    local questID = SyncActivePreyQuest()
    if not questID then return false end
    if state.retiredQuestID == questID or state.awaitingFreshAcceptedQuestID == questID then
        return false
    end

    local progressState = CoerceNumber(ReadField(frame, "progressState"))
    if progressState == nil then return false end

    local progressPercent = GetProgressPercentForState(progressState)
    local snapshot = state.snapshot

    -- Reload/startup can reconstruct the live Blizzard Prey frame before our
    -- local snapshot has ever been populated. The frame's settled progressState
    -- is authoritative enough to bootstrap the current hunt; requiring an
    -- existing snapshot here creates a circular reset-to-0 failure after reload.
    if state.freshWidgetQuestID ~= questID
        or not snapshot
        or snapshot.questID ~= questID then
        state.snapshot = {
            questID = questID,
            questTitle = GetQuestTitle(questID),
            progressState = progressState,
            progressPercent = progressPercent,
        }
        state.freshWidgetQuestID = questID
        return true
    end

    progressPercent = progressPercent or snapshot.progressPercent
    local changed = snapshot.progressState ~= progressState
        or snapshot.progressPercent ~= progressPercent

    snapshot.questTitle = GetQuestTitle(questID) or snapshot.questTitle
    snapshot.progressState = progressState
    snapshot.progressPercent = progressPercent
    return changed
end

local function IsPreyProgressFrame(frame)
    if not frame then return false end
    if type(frame.IsForbidden) == "function" then
        local ok, forbidden = pcall(frame.IsForbidden, frame)
        if ok and forbidden then return false end
    end

    -- This method pair is unique to UIWidgetTemplatePreyHuntProgressMixin in
    -- Blizzard's current UIWidget implementation and avoids reading widget IDs.
    return type(frame.PlayGainProgressAnim) == "function"
        and type(frame.PlayTransitionAnim) == "function"
        and ReadField(frame, "StateTexture") ~= nil
end

local QueueRefresh

local function RememberPreyFrame(frame)
    if not GetEligibleActivePreyQuestID() then return false, false end
    if not IsPreyProgressFrame(frame) then return false, false end

    state.preyFrames[frame] = true
    local changed = CaptureSnapshotFromFrame(frame)

    if not state.frameHooks[frame] and type(frame.HookScript) == "function" then
        local ok = pcall(frame.HookScript, frame, "OnShow", function(self)
            if not state.active or not GetEligibleActivePreyQuestID() then return end
            CaptureSnapshotFromFrame(self)
            if QueueRefresh then QueueRefresh(0, "frame_show") end
        end)
        if ok then state.frameHooks[frame] = true end
    end

    return true, changed
end

local function CaptureEncounterBarPreyFrame()
    if not GetEligibleActivePreyQuestID() then return end
    local container = _G.UIWidgetPowerBarContainerFrame
    if not container then return end

    -- UIWidgetPowerBarContainerFrame is the Blizzard widget container parented
    -- to EncounterBar. widgetFrames is the container's authoritative live frame
    -- collection; values are inspected by Prey mixin shape, never by widget ID.
    local widgetFrames = ReadField(container, "widgetFrames")
    if type(widgetFrames) ~= "table" or IsSecret(widgetFrames) then return end

    for _, frame in pairs(widgetFrames) do
        RememberPreyFrame(frame)
    end
end

local function StopKnownAnimations(frame)
    if not frame then return end

    for _, key in ipairs({ "GainProgressAnim", "TransitionAnim" }) do
        local animation = ReadField(frame, key)
        if animation and type(animation.Stop) == "function" then pcall(animation.Stop, animation) end
    end

    local shineFrame = ReadField(frame, "ShineFrame")
    local shineAnim = shineFrame and ReadField(shineFrame, "Anim") or nil
    if shineAnim and type(shineAnim.Stop) == "function" then pcall(shineAnim.Stop, shineAnim) end
end

local function SuppressPreyFrame(frame)
    if not state.active or not state.activeQuestID or not frame then return end
    if type(frame.IsForbidden) == "function" then
        local ok, forbidden = pcall(frame.IsForbidden, frame)
        if ok and forbidden then return end
    end

    local protected = false
    if type(frame.IsProtected) == "function" then
        local ok, value = pcall(frame.IsProtected, frame)
        protected = ok and value == true
    end
    if protected and type(InCombatLockdown) == "function" and InCombatLockdown() then
        state.pendingSuppressionAfterCombat = true
        return
    end

    if not state.restoreState[frame] then
        local alpha = 1
        if type(frame.GetAlpha) == "function" then
            local ok, value = pcall(frame.GetAlpha, frame)
            local parsed = ok and CoerceNumber(value) or nil
            if parsed ~= nil then alpha = parsed end
        end
        state.restoreState[frame] = { alpha = alpha }
    end

    StopKnownAnimations(frame)
    if type(frame.SetAlpha) == "function" then pcall(frame.SetAlpha, frame, 0) end
    if type(frame.Hide) == "function" then pcall(frame.Hide, frame) end
end

local function SuppressCapturedPreyFrames()
    CaptureEncounterBarPreyFrame()
    for frame in pairs(state.preyFrames) do
        SuppressPreyFrame(frame)
    end
end

local function RestoreCapturedPreyFrames()
    for frame, original in pairs(state.restoreState) do
        if frame then
            local protected = false
            if type(frame.IsProtected) == "function" then
                local ok, value = pcall(frame.IsProtected, frame)
                protected = ok and value == true
            end
            if not (protected and type(InCombatLockdown) == "function" and InCombatLockdown()) then
                if type(frame.SetAlpha) == "function" then pcall(frame.SetAlpha, frame, original.alpha or 1) end
                if type(frame.Show) == "function" then pcall(frame.Show, frame) end
            end
        end
        state.restoreState[frame] = nil
    end
end

local function IsPreyQuestBlock(block, activeQuestID)
    if not block or not activeQuestID then return false end

    local blockQuestID = CoerceNumber(ReadField(block, "id"))
    if blockQuestID then blockQuestID = math.floor(blockQuestID + 0.5) end
    if blockQuestID == activeQuestID then return true end

    local title = blockQuestID and GetQuestTitle(blockQuestID) or nil
    title = title or ReadBlockTitle(block)
    return IsPreyQuestTitle(title)
end

local function GetCurrentPercent(activeQuestID)
    local snapshot = state.snapshot
    if not activeQuestID
        or state.freshWidgetQuestID ~= activeQuestID
        or not snapshot
        or snapshot.questID ~= activeQuestID then
        return 0
    end

    local percent = CoerceNumber(snapshot.progressPercent)
    if percent == nil then
        percent = GetProgressPercentForState(snapshot.progressState)
    end
    return math.max(0, math.min(100, percent or 0))
end

local function ApplyProgressPresentation(progressBar, percent)
    if not progressBar or type(progressBar.SetPercent) ~= "function" then return end

    pcall(progressBar.SetPercent, progressBar, percent)

    local bar = ReadField(progressBar, "Bar")
    local label = bar and ReadField(bar, "Label") or nil
    if label then
        if percent >= 100 then
            if type(label.SetText) == "function" then
                pcall(label.SetText, label, "Go Kill Boss")
            end
            if type(label.SetTextColor) == "function" then
                pcall(label.SetTextColor, label, 1, 0.1, 0.1)
            end
        elseif type(label.SetTextColor) == "function" then
            -- Progress bars are pooled. SetPercent restores the ordinary
            -- percentage text; restore its normal label color too.
            pcall(label.SetTextColor, label, 1, 1, 1)
        end
    end
end

local function UpdateLiveTrackerProgress()
    local activeQuestID = state.activeQuestID
    if not activeQuestID
        or state.progressBarQuestID ~= activeQuestID
        or not state.progressBar then
        return
    end

    ApplyProgressPresentation(state.progressBar, GetCurrentPercent(activeQuestID))
end

local function AddTrackerProgress(block)
    if not state.active then return end

    local activeQuestID = SyncActivePreyQuest()
    if state.retiredQuestID and activeQuestID == state.retiredQuestID then return end
    if not IsPreyQuestBlock(block, activeQuestID) then return end
    if type(block.AddProgressBar) ~= "function" then return end

    -- DoQuestObjectives has already added Blizzard's ordinary "Hunt your Prey"
    -- line. AddProgressBar therefore participates in the same block's native
    -- height/layout accounting and cannot overlap the following tracked quest.
    local lastRegion = ReadField(block, "lastRegion")
    if not lastRegion or ReadField(lastRegion, "objectiveKey") == nil then return end

    local ok, progressBar = pcall(block.AddProgressBar, block, TRACKER_PROGRESS_KEY, 1)
    if not ok or not progressBar or type(progressBar.SetPercent) ~= "function" then return end

    state.progressBar = progressBar
    state.progressBarQuestID = activeQuestID
    ApplyProgressPresentation(progressBar, GetCurrentPercent(activeQuestID))
end

local function EnsureTrackerHook()
    if state.trackerHooked then return true end
    local tracker = _G.QuestObjectiveTracker
    if not tracker or type(tracker.DoQuestObjectives) ~= "function" or type(hooksecurefunc) ~= "function" then
        return false
    end

    local ok = pcall(hooksecurefunc, tracker, "DoQuestObjectives", function(_, block)
        if not state.active or not GetEligibleActivePreyQuestID() then return end
        AddTrackerProgress(block)
    end)
    if ok then state.trackerHooked = true end
    return state.trackerHooked
end

local function EnsureWidgetHook()
    if state.widgetHooked then return true end
    local mixin = _G.UIWidgetTemplatePreyHuntProgressMixin
    if type(mixin) ~= "table" or type(mixin.Setup) ~= "function" or type(hooksecurefunc) ~= "function" then return false end

    local ok = pcall(hooksecurefunc, mixin, "Setup", function(self, widgetInfo)
        if not state.active or not GetEligibleActivePreyQuestID() then return end
        -- Capture only. Blizzard frame mutation is deferred until this secure
        -- post-hook has returned. The Prey-specific hook, not generic widget
        -- traffic, now drives the bounded presentation refresh.
        RememberPreyFrame(self)
        CaptureSnapshot(widgetInfo)
        if QueueRefresh then QueueRefresh(0, "widget_setup") end
    end)
    if ok then state.widgetHooked = true end
    return state.widgetHooked
end

local function EnsureTransitionHooks()
    local mixin = _G.UIWidgetTemplatePreyHuntProgressMixin
    if type(mixin) ~= "table" or type(hooksecurefunc) ~= "function" then return false end

    local function HookTransitionMethod(stateKey, methodName)
        if state[stateKey] then return true end
        if type(mixin[methodName]) ~= "function" then return false end

        local ok = pcall(hooksecurefunc, mixin, methodName, function(self)
            if not state.active or not GetEligibleActivePreyQuestID() then return end
            -- A Prey stage transition can update the reused frame without
            -- calling Setup again. Defer one Prey-owned refresh so the frame's
            -- settled progressState drives both our bar and suppression.
            RememberPreyFrame(self)
            if QueueRefresh then QueueRefresh(0, methodName) end
        end)
        if ok then state[stateKey] = true end
        return state[stateKey]
    end

    local gainHooked = HookTransitionMethod("gainProgressHooked", "PlayGainProgressAnim")
    local transitionHooked = HookTransitionMethod("transitionHooked", "PlayTransitionAnim")
    return gainHooked and transitionHooked
end

local function RefreshPresentation(trigger)
    local token = PerformanceStart("presentation.refresh", trigger or "queued")
    if not state.active then
        PerformanceFinish(token, 0, 1, 0, 0)
        return
    end

    local activeQuestID = SyncActivePreyQuest()
    if not activeQuestID then
        state.pendingSuppressionAfterCombat = false
        RestoreCapturedPreyFrames()
        PerformanceFinish(token, 0, 1, 0, 0)
        return
    end

    EnsureWidgetHook()
    EnsureTransitionHooks()
    EnsureTrackerHook()
    SuppressCapturedPreyFrames()
    UpdateLiveTrackerProgress()
    PerformanceFinish(token, 1, 0, 0, 1)
end

QueueRefresh = function(delay, trigger)
    trigger = type(trigger) == "string" and trigger ~= "" and trigger or "unspecified"
    if state.refreshQueued then
        PerformanceCount("refresh.queue", trigger, 1, 0, 0, 1, 0)
        return
    end
    if not (C_Timer and type(C_Timer.After) == "function") then
        PerformanceCount("refresh.queue", trigger, 1, 0, 1, 0, 0)
        return
    end
    state.refreshQueued = true
    PerformanceCount("refresh.queue", trigger, 1, 1, 0, 0, 1)
    C_Timer.After(delay or 0, function()
        state.refreshQueued = false
        if state.active then RefreshPresentation(trigger) end
    end)
end

local function IsFinalSnapshot()
    local snapshot = state.snapshot
    if not snapshot then return false end
    local percent = CoerceNumber(snapshot.progressPercent)
    if percent == nil then percent = GetProgressPercentForState(snapshot.progressState) end
    return percent ~= nil and percent >= 100
end

local function RetireCompletedHunt(turnedInQuestID)
    if not IsFinalSnapshot() then return false end

    turnedInQuestID = CoerceNumber(turnedInQuestID)
    if turnedInQuestID and turnedInQuestID > 0 then
        turnedInQuestID = math.floor(turnedInQuestID + 0.5)
    else
        turnedInQuestID = nil
    end

    local retiredQuestID = state.activeQuestID or GetEligibleActivePreyQuestID()
    if not retiredQuestID then return false end

    -- Use the BearMinimum-owned pre-event quest identity, not a post-turn-in
    -- GetActivePreyQuest() read that may already have cleared. This keeps ordinary
    -- non-Prey quest turn-ins from retiring an active hunt.
    if turnedInQuestID ~= retiredQuestID
        and not IsPreyQuestTitle(GetQuestTitle(turnedInQuestID)) then
        return false
    end

    -- QUEST_TURNED_IN is the completion boundary we own. Blizzard may continue
    -- exposing the old Prey quest/frame afterward, so explicitly retire our bar
    -- now instead of waiting for GetActivePreyQuest() to change.
    state.retiredQuestID = retiredQuestID
    state.awaitingFreshAcceptedQuestID = nil
    state.freshWidgetQuestID = nil
    state.snapshot = nil
    state.progressBar = nil
    state.progressBarQuestID = nil
    state.lifecycleRecheckToken = state.lifecycleRecheckToken + 1
    MarkTrackerDirty()
    return true
end

local function QueueLifecycleRecheck(delay, attempts)
    if IsPreySuspended() then return end
    if not (C_Timer and type(C_Timer.After) == "function") then return end

    state.lifecycleRecheckToken = state.lifecycleRecheckToken + 1
    local token = state.lifecycleRecheckToken
    local remaining = math.max(1, tonumber(attempts) or 8)

    local function Recheck()
        if not state.active or token ~= state.lifecycleRecheckToken then return end
        if IsPreySuspended() then return end

        local activeQuestID = SyncActivePreyQuest()
        if activeQuestID then
            CaptureEncounterBarPreyFrame()
            QueueRefresh(0, "lifecycle_recheck")
            return
        end

        remaining = remaining - 1
        if remaining > 0 then
            C_Timer.After(0.15, Recheck)
        end
    end

    C_Timer.After(delay or 0.10, Recheck)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("QUEST_ACCEPTED")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("QUEST_LOG_UPDATE")
eventFrame:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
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
eventFrame:SetScript("OnEvent", function(_, event, questID)
    if not state.active then return end

    if SPECIAL_ACTION_EVENTS[event] then
        QueueRefresh(0, event)
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(1.60, function()
                if state.active then QueueRefresh(0, event .. "_settled") end
            end)
        end
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        if state.pendingSuppressionAfterCombat then
            state.pendingSuppressionAfterCombat = false
            QueueRefresh(0, "PLAYER_REGEN_ENABLED")
        end
        return
    end

    if event == "QUEST_TURNED_IN" and RetireCompletedHunt(questID) then
        return
    end

    if event == "QUEST_ACCEPTED" and state.retiredQuestID and not IsPreySuspended() then
        local acceptedQuestID = CoerceNumber(questID)
        if acceptedQuestID and acceptedQuestID > 0 then
            acceptedQuestID = math.floor(acceptedQuestID + 0.5)
            if acceptedQuestID == state.retiredQuestID
                or acceptedQuestID == GetEligibleActivePreyQuestID()
                or IsPreyQuestTitle(GetQuestTitle(acceptedQuestID)) then
                state.awaitingFreshAcceptedQuestID = acceptedQuestID
                MarkTrackerDirty()
            end
        end
    end

    local activeQuestID, questChanged = SyncActivePreyQuest()
    if event == "PLAYER_ENTERING_WORLD" then
        -- PLAYER_ENTERING_WORLD is also our explicit party/raid suspension edge.
        QueueRefresh(0, "PLAYER_ENTERING_WORLD")
        if not IsPreySuspended() then QueueLifecycleRecheck(0.10, 10) end
        return
    end

    if questChanged then
        -- Queue on both acquisition and loss so previously-owned presentation is
        -- restored immediately when the live Prey context disappears.
        QueueRefresh(0, event)
    elseif activeQuestID and (event == "QUEST_LOG_UPDATE" or event == "QUEST_WATCH_LIST_CHANGED") then
        QueueRefresh(0, event)
    end

    -- Quest acceptance/turn-in can update the active Prey identity just after
    -- the event fires. Recheck a few bounded times while Blizzard settles, but
    -- never perform frame work until a live eligible Prey identity exists.
    if (event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN") and not IsPreySuspended() then
        QueueLifecycleRecheck(0.10, 6)
    end
end)

local function Enable()
    if state.active then return end
    state.active = true
    local activeQuestID = SyncActivePreyQuest()
    if not activeQuestID then
        RestoreCapturedPreyFrames()
        return
    end
    EnsureWidgetHook()
    EnsureTransitionHooks()
    EnsureTrackerHook()
    CaptureEncounterBarPreyFrame()
    QueueRefresh(0, "feature_enable")
    QueueLifecycleRecheck(0.10, 8)
end

local function Disable()
    state.active = false
    state.lifecycleRecheckToken = state.lifecycleRecheckToken + 1
    state.activeQuestID = nil
    state.freshWidgetQuestID = nil
    state.retiredQuestID = nil
    state.awaitingFreshAcceptedQuestID = nil
    state.snapshot = nil
    state.progressBar = nil
    state.progressBarQuestID = nil
    state.pendingSuppressionAfterCombat = false
    RestoreCapturedPreyFrames()
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Prey Hunt Progress",
        category = "General",
        description = "",
        defaultEnabled = true,
        alwaysOn = true,
        alwaysOnGroup = "Always On",
        displayOrder = 35,
        enable = Enable,
        disable = Disable,
    })
end

-- SavedVariables are authoritative only after addon loading completes. Reassert
-- the always-on selection at PLAYER_LOGIN so a newly introduced built-in feature
-- cannot remain disabled merely because no persisted feature row existed yet.
local startupFrame = CreateFrame("Frame")
startupFrame:RegisterEvent("PLAYER_LOGIN")
startupFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if BM_SetFeatureEnabled then
        BM_SetFeatureEnabled(FEATURE_KEY, true)
    elseif not state.active then
        Enable()
    end
end)
