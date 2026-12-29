-- BearMinimum CS-148: Quest Buy presentation-only layer ownership.
-- QuestBuyButton.lua is the sole owner of quest-data scanning and button visibility.
-- This module only keeps the existing button on the Objective Tracker's visual layer.

local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local syncQueued = false
local buttonShowHookInstalled = false

local SafeCall = BM_SafeCall

local function GetTrackerAnchor()
    local tracker = _G.ObjectiveTrackerFrame or _G.ObjectiveTrackerFrameContainer or _G.QuestObjectiveTracker
    if tracker and tracker.GetObjectType then return tracker end
    return nil
end

local function SyncButtonLayer()
    syncQueued = false
    local button = _G.BearMinimumQuestBuyButton
    local tracker = GetTrackerAnchor()
    if not button or not tracker then return false end

    if button.SetFrameStrata and tracker.GetFrameStrata then
        local strata = SafeCall(tracker.GetFrameStrata, tracker)
        if strata then button:SetFrameStrata(strata) end
    end
    if button.SetFrameLevel and tracker.GetFrameLevel then
        local level = tonumber(SafeCall(tracker.GetFrameLevel, tracker) or 0) or 0
        button:SetFrameLevel(level + 1)
    end
    return true
end

local function ScheduleLayerSync(delay)
    if syncQueued then return end
    syncQueued = true
    local wait = tonumber(delay or 0) or 0
    C_Timer.After(wait, SyncButtonLayer)
end

local function InstallButtonShowHook()
    if buttonShowHookInstalled then return end
    local button = _G.BearMinimumQuestBuyButton
    if not button or type(button.HookScript) ~= "function" then return end
    buttonShowHookInstalled = true
    button:HookScript("OnShow", function()
        ScheduleLayerSync(0)
    end)
end

local function RefreshPresentation(delay)
    InstallButtonShowHook()
    ScheduleLayerSync(delay or 0)
end

if type(CPP_ScheduleQuestBuyButtonUpdate) == "function" then
    local BaseScheduleQuestBuyButtonUpdate = CPP_ScheduleQuestBuyButtonUpdate
    CPP_ScheduleQuestBuyButtonUpdate = function(...)
        local result = BaseScheduleQuestBuyButtonUpdate(...)
        -- The authoritative owner settles visibility after 0.20s. Layer sync
        -- follows it without recalculating quest data or making a visibility decision.
        RefreshPresentation(0.25)
        return result
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function()
    RefreshPresentation(0.25)
end)

RefreshPresentation(0.25)
