-- BearMinimum: exact-footprint Edit Mode mover refinement.
-- Keeps the draggable hitboxes aligned to the actual runtime widget footprints
-- while leaving mover labels outside those footprints for precise placement.

local hooksInstalled = false
local merchantFootprintPending = false
local eventFrame = CreateFrame("Frame")

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function PositiveDimension(value, fallback)
    value = tonumber(value)
    if value and value > 0 then return value end
    return fallback
end

local function PositionMoverLabels(mover)
    if mover.label then
        mover.label:ClearAllPoints()
        mover.label:SetPoint("BOTTOM", mover, "TOP", 0, 4)
    end
    if mover.hint then
        mover.hint:ClearAllPoints()
        mover.hint:SetPoint("TOP", mover, "BOTTOM", 0, -4)
    end
end

local function GetMerchantSize()
    local button = _G.BearMinimumMerchantItemActionButton
    if button and button.GetWidth and button.GetHeight then
        return PositiveDimension(button:GetWidth(), 48), PositiveDimension(button:GetHeight(), 48)
    end
    return 48, 48
end

local function GetResurrectionSize()
    local tracker = _G.BearMinimumCombatResurrectionTracker
    if tracker and tracker.GetWidth and tracker.GetHeight then
        return PositiveDimension(tracker:GetWidth(), 50), PositiveDimension(tracker:GetHeight(), 50)
    end

    local db = BM_DB and BM_DB() or nil
    local dkh = db and db.dungeonKeystoneHelper or nil
    local size = PositiveDimension(dkh and dkh.trackerSize, 50)
    return size, size
end

local function ApplyMerchantFootprint()
    local merchantMover = _G.BearMinimumMerchantActionMover
    if not merchantMover then return end
    if InCombat() then
        merchantFootprintPending = true
        return
    end

    merchantFootprintPending = false
    local width, height = GetMerchantSize()
    merchantMover:SetSize(width, height)
    PositionMoverLabels(merchantMover)
end

local function ApplyMoverFootprints()
    ApplyMerchantFootprint()

    local resurrectionMover = _G.BearMinimumResurrectionTimerMover
    if resurrectionMover then
        local width, height = GetResurrectionSize()
        resurrectionMover:SetSize(width, height)
        PositionMoverLabels(resurrectionMover)
    end
end

local function ScheduleRefresh()
    ApplyMoverFootprints()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, ApplyMoverFootprints)
        C_Timer.After(0.2, ApplyMoverFootprints)
        C_Timer.After(1, ApplyMoverFootprints)
    end
end

local function InstallEditModeHooks()
    if hooksInstalled then return end
    if not EditModeManagerFrame or type(EditModeManagerFrame.HookScript) ~= "function" then return end

    hooksInstalled = true
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("EditMode.Enter", ScheduleRefresh, eventFrame)
    end
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" and not (isInitialLogin or isReloadingUi) then return end
    if event == "PLAYER_REGEN_ENABLED" and merchantFootprintPending then
        ApplyMerchantFootprint()
        return
    end

    InstallEditModeHooks()
    ScheduleRefresh()
end)
