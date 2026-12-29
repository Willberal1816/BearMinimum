-- BearMinimum: Dungeon Keystone Helper
-- Restored from the governed BearMinimum 1.8.468 migration source with standalone ownership.
-- The original private-source corePull/coreRing artwork is provenance-only here; the pull control uses Blizzard's native button template.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Helper = Runtime.DungeonKeystoneHelper or {}
Runtime.DungeonKeystoneHelper = Helper

local FEATURE_KEY = "dungeonKeystoneHelper"
local CHEST_TIMER_REFRESH_SECONDS = 1
local CHEST_TIMER_STARTUP_RETRIES = { 0.15, 0.50, 1.00, 2.00 }
local DEFAULTS = {
    autoInsertKeystone = true,
    closeBagsOnKeystoneStart = true,
    autoStartAfterPullTimer = true,
    showChestTimers = true,
    pullTimerBoth = true,
    combatResurrectionTracker = true,
    pullTimerLong = 10,
    pullTimerShort = 5,
    trackerPoint = "CENTER",
    trackerRelativePoint = "CENTER",
    trackerX = 0,
    trackerY = 0,
    trackerSize = 50,
}

local ALWAYS_ON_KEYS = {
    autoInsertKeystone = true,
    closeBagsOnKeystoneStart = true,
    autoStartAfterPullTimer = true,
    showChestTimers = true,
    pullTimerBoth = true,
    combatResurrectionTracker = true,
}

local KEYSTONE_ITEM_IDS = {
    [180653] = true,
    [158923] = true,
    [151086] = true,
    [138019] = true,
}

local frame
local pullButton
local readyCheckButton
local pullTicker
local brFrame
local chestTimerFrame
local chestTimerTicker
local chestTimerRetryGeneration = 0

local function IsFeatureOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function HUDOwnsBattleResPresentation()
    local ownership = Runtime.CombatResurrectionOwnership
    if type(ownership) ~= "table" or type(ownership.HUDOwnsBattleResPresentation) ~= "function" then
        return false
    end
    local ok, owns = pcall(ownership.HUDOwnsBattleResPresentation, ownership)
    return ok and owns == true
end

local function DB()
    local db = BM_DB and BM_DB()
    if not db then return nil end
    db.dungeonKeystoneHelper = db.dungeonKeystoneHelper or {}
    local dkh = db.dungeonKeystoneHelper
    for key, value in pairs(DEFAULTS) do
        if dkh[key] == nil then dkh[key] = value end
    end
    for key in pairs(ALWAYS_ON_KEYS) do
        dkh[key] = true
    end
    return dkh
end

local function InKeystoneFrame()
    return ChallengesKeystoneFrame and ChallengesKeystoneFrame:IsShown()
end

local function PlayerCanControlKey()
    if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
    if UnitIsGroupAssistant and UnitIsGroupAssistant("player") then return true end
    return not (IsInGroup and IsInGroup())
end

local function SendPullTimer(seconds)
    seconds = tonumber(seconds) or DEFAULTS.pullTimerLong
    local dkh = DB()
    if dkh and dkh.pullTimerBoth and C_PartyInfo and C_PartyInfo.DoCountdown
        and (not InCombatLockdown or not InCombatLockdown()) then
        C_PartyInfo.DoCountdown(seconds)
    end

    if dkh and dkh.pullTimerBoth and C_ChatInfo and C_ChatInfo.SendAddonMessage then
        local _, _, _, _, _, _, _, instanceID = GetInstanceInfo()
        local channel = "PARTY"
        if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
            channel = "INSTANCE_CHAT"
        elseif IsInRaid and IsInRaid() then
            channel = "RAID"
        end
        C_ChatInfo.SendAddonMessage("D4", ("PT\t%d\t%d"):format(seconds, instanceID or 0), channel)
    end
end

local function StartChallengeIfReady()
    local dkh = DB()
    if not dkh or not dkh.autoStartAfterPullTimer then return end
    if not C_ChallengeMode or not C_ChallengeMode.GetSlottedKeystoneInfo or not C_ChallengeMode.StartChallengeMode then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if not C_ChallengeMode.GetSlottedKeystoneInfo() then return end
    C_ChallengeMode.StartChallengeMode()
    if ChallengesKeystoneFrame then ChallengesKeystoneFrame:Hide() end
end

local function SetPullButtonText(text)
    if pullButton and pullButton.SetText then pullButton:SetText(text) end
end

local function StopPull()
    if pullTicker then pullTicker:Cancel() end
    pullTicker = nil
    if pullButton then
        pullButton.running = false
        SetPullButtonText("Pull")
    end
    if C_PartyInfo and C_PartyInfo.DoCountdown and (not InCombatLockdown or not InCombatLockdown()) then
        C_PartyInfo.DoCountdown(0)
    end
end

local function StartPull(seconds)
    StopPull()
    seconds = tonumber(seconds) or DEFAULTS.pullTimerLong
    if seconds < 1 then seconds = DEFAULTS.pullTimerLong end

    SendPullTimer(seconds)
    if pullButton then
        pullButton.running = true
        pullButton.remaining = seconds
        SetPullButtonText(tostring(seconds))
    end

    pullTicker = C_Timer.NewTicker(1, function(ticker)
        if not pullButton then
            ticker:Cancel()
            pullTicker = nil
            return
        end
        pullButton.remaining = (pullButton.remaining or 1) - 1
        if pullButton.remaining <= 0 then
            ticker:Cancel()
            pullTicker = nil
            pullButton.running = false
            SetPullButtonText("Pull")
            StartChallengeIfReady()
        else
            SetPullButtonText(tostring(pullButton.remaining))
        end
    end)
end

local function EnsurePullButton()
    if pullButton then return pullButton end
    if not ChallengesKeystoneFrame then return nil end

    local button = CreateFrame("Button", "BearMinimumDungeonKeystoneHelperPullButton", ChallengesKeystoneFrame, "UIPanelButtonTemplate")
    button:SetPoint("TOPLEFT", ChallengesKeystoneFrame, "TOPLEFT", 18, -20)
    button:SetSize(72, 32)
    button:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    button:SetFrameStrata("HIGH")
    button:SetText("Pull")

    button:SetScript("OnClick", function(self, mouseButton)
        if self.running then
            StopPull()
            return
        end
        local dkh = DB()
        StartPull(mouseButton == "RightButton" and (dkh and dkh.pullTimerShort or 5) or (dkh and dkh.pullTimerLong or 10))
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("BearMinimum Pull Timer")
        GameTooltip:AddLine("Left click: long pull", 1, 1, 1)
        GameTooltip:AddLine("Right click: short pull", 1, 1, 1)
        GameTooltip:AddLine("Click again to cancel", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    pullButton = button
    return button
end

local function EnsureReadyCheckButton()
    if readyCheckButton then return readyCheckButton end
    if not ChallengesKeystoneFrame then return nil end

    local button = CreateFrame("Button", "BearMinimumDungeonKeystoneHelperReadyCheckButton", ChallengesKeystoneFrame, "UIPanelButtonTemplate")
    button:SetPoint("TOPRIGHT", ChallengesKeystoneFrame, "TOPRIGHT", -18, -20)
    button:SetSize(96, 32)
    button:RegisterForClicks("LeftButtonUp")
    button:SetFrameStrata("HIGH")
    button:SetText("Ready Check")

    button:SetScript("OnClick", function()
        if not PlayerCanControlKey() then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if type(DoReadyCheck) == "function" then DoReadyCheck() end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("BearMinimum Ready Check")
        GameTooltip:AddLine("Starts Blizzard's ready check for your group.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    readyCheckButton = button
    return button
end

local function FindOwnedKeystone()
    if not C_Container then return nil end
    local wantedMapID = C_MythicPlus and C_MythicPlus.GetOwnedKeystoneMapID and C_MythicPlus.GetOwnedKeystoneMapID()
    local _, _, _, _, _, _, _, currentMapID = GetInstanceInfo()
    local firstBag = BACKPACK_CONTAINER or 0
    local lastBag = NUM_BAG_SLOTS or 4

    for bag = firstBag, lastBag do
        local slots = C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local itemID = C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)
            if itemID and KEYSTONE_ITEM_IDS[itemID] then
                if not wantedMapID or not currentMapID or wantedMapID == currentMapID then
                    return bag, slot
                end
            end
        end
    end
end

local function CheckKeystoneFrame()
    if not IsFeatureOn() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local dkh = DB()
    if not dkh then return end

    if PlayerCanControlKey() then
        local button = EnsurePullButton()
        if button then button:Show() end
        local readyButton = EnsureReadyCheckButton()
        if readyButton then readyButton:Show() end
    else
        if pullButton then pullButton:Hide() end
        if readyCheckButton then readyCheckButton:Hide() end
    end

    if not dkh.autoInsertKeystone then return end
    local bag, slot = FindOwnedKeystone()
    if bag and slot and C_Container and C_Container.UseContainerItem then
        C_Container.UseContainerItem(bag, slot)
        if dkh.closeBagsOnKeystoneStart and CloseAllBags then CloseAllBags() end
    end
end

local function FormatTime(seconds)
    seconds = math.max(0, tonumber(seconds) or 0)
    if SecondsToClock then return SecondsToClock(seconds) end
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function GetActiveChallengeTimer()
    if not (C_ChallengeMode and C_ChallengeMode.GetActiveChallengeMapID and C_ChallengeMode.GetMapUIInfo) then
        return nil, nil
    end

    local okMap, mapID = pcall(C_ChallengeMode.GetActiveChallengeMapID)
    if not okMap or not mapID then return nil, nil end

    local okInfo, _, _, timeLimit = pcall(C_ChallengeMode.GetMapUIInfo, mapID)
    if not okInfo or type(timeLimit) ~= "number" or timeLimit <= 0 then return nil, nil end
    if type(GetWorldElapsedTimers) ~= "function" or type(GetWorldElapsedTime) ~= "function" then return nil, nil end

    local timerIDs = { GetWorldElapsedTimers() }
    local challengeType = Enum and Enum.WorldElapsedTimerTypes and Enum.WorldElapsedTimerTypes.ChallengeMode
    for _, timerID in ipairs(timerIDs) do
        local okTimer, _, elapsedTime, timerType = pcall(GetWorldElapsedTime, timerID)
        if okTimer and timerType == challengeType and type(elapsedTime) == "number" then
            return elapsedTime, timeLimit
        end
    end

    return nil, nil
end

local function EnsureChestTimerFrame()
    if chestTimerFrame then return chestTimerFrame end
    if not CreateFrame or not UIParent then return nil end

    local f = CreateFrame("Frame", "BearMinimumMythicPlusChestTimers", UIParent)
    f:SetSize(120, 32)
    f:SetFrameStrata("MEDIUM")
    f:Hide()

    local chest3 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    chest3:SetPoint("LEFT", f, "LEFT", 0, 8)
    chest3:SetJustifyH("LEFT")
    f.Chest3Text = chest3

    local chest2 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    chest2:SetPoint("LEFT", f, "LEFT", 0, -8)
    chest2:SetJustifyH("LEFT")
    f.Chest2Text = chest2

    chestTimerFrame = f
    return f
end

local function PositionChestTimerFrame(display)
    local tracker = _G.ScenarioObjectiveTracker
    local block = tracker and tracker.ChallengeModeBlock
    local anchor = block and block.TimeLeft
    if not display or not anchor then return false end

    if type(anchor.IsShown) == "function" then
        local okShown, shown = pcall(anchor.IsShown, anchor)
        if not okShown or not shown then return false end
    end

    local ok = pcall(function()
        display:ClearAllPoints()
        display:SetPoint("LEFT", anchor, "RIGHT", 14, 0)
    end)
    return ok
end

local function RefreshChestTimers()
    local dkh = DB()
    local display = chestTimerFrame
    if not IsFeatureOn() or not dkh or not dkh.showChestTimers then
        if display then display:Hide() end
        return false
    end

    local elapsedTime, timeLimit = GetActiveChallengeTimer()
    if not elapsedTime or not timeLimit then
        if display then display:Hide() end
        return false
    end

    display = EnsureChestTimerFrame()
    if not display or not PositionChestTimerFrame(display) then
        if display then display:Hide() end
        return true
    end

    local timeLeft = math.max(0, timeLimit - elapsedTime)
    local chest3Time = timeLimit * 0.4
    local chest2Time = timeLimit * 0.2
    local chest3Text = timeLeft >= chest3Time and ("+3: " .. FormatTime(timeLeft - chest3Time)) or ""
    local chest2Text = timeLeft >= chest2Time and ("+2: " .. FormatTime(timeLeft - chest2Time)) or ""

    display.Chest3Text:SetText(chest3Text)
    display.Chest2Text:SetText(chest2Text)
    display:SetShown(chest3Text ~= "" or chest2Text ~= "")
    return true
end

local function StopChestTimerUpdater()
    if chestTimerTicker then
        chestTimerTicker:Cancel()
        chestTimerTicker = nil
    end
    if chestTimerFrame then chestTimerFrame:Hide() end
end

local function RefreshChestTimerUpdaterState()
    local dkh = DB()
    if not IsFeatureOn() or not dkh or not dkh.showChestTimers then
        StopChestTimerUpdater()
        return
    end

    local active = RefreshChestTimers()
    if active then
        if not chestTimerTicker and C_Timer and C_Timer.NewTicker then
            chestTimerTicker = C_Timer.NewTicker(CHEST_TIMER_REFRESH_SECONDS, function()
                if not RefreshChestTimers() then StopChestTimerUpdater() end
            end)
        end
    else
        StopChestTimerUpdater()
    end
end

local function CancelChestTimerStartupRetries()
    chestTimerRetryGeneration = chestTimerRetryGeneration + 1
end

local function QueueChestTimerStartupRetries()
    if not (C_Timer and type(C_Timer.After) == "function") then return end

    CancelChestTimerStartupRetries()
    local generation = chestTimerRetryGeneration
    for _, delay in ipairs(CHEST_TIMER_STARTUP_RETRIES) do
        C_Timer.After(delay, function()
            if generation ~= chestTimerRetryGeneration or not IsFeatureOn() then return end
            RefreshChestTimerUpdaterState()
        end)
    end
end

local function GetBRCharges()
    if C_Spell and C_Spell.GetSpellCharges then
        local info = C_Spell.GetSpellCharges(20484)
        if type(info) == "table" then
            return info.currentCharges or info.charges or 0, info.maxCharges or 0, info.cooldownStartTime or 0, info.cooldownDuration or 0
        end
    end
    return 0, 0, 0, 0
end

local function SaveBRPosition()
    if not brFrame then return end
    local dkh = DB()
    if not dkh then return end
    local point, _, relativePoint, x, y = brFrame:GetPoint(1)
    dkh.trackerPoint = point or DEFAULTS.trackerPoint
    dkh.trackerRelativePoint = relativePoint or DEFAULTS.trackerRelativePoint
    dkh.trackerX = x or 0
    dkh.trackerY = y or 0
end

local function ApplyBRPosition()
    if not brFrame then return end
    local dkh = DB()
    if not dkh then return end
    brFrame:ClearAllPoints()
    brFrame:SetPoint(dkh.trackerPoint or "CENTER", UIParent, dkh.trackerRelativePoint or "CENTER", dkh.trackerX or 0, dkh.trackerY or 0)
end

local function ShouldShowBRTracker()
    local dkh = DB()
    if not IsFeatureOn() or not dkh or not dkh.combatResurrectionTracker then return false end
    if HUDOwnsBattleResPresentation() then return false end
    if EditModeManagerFrame then
        if EditModeManagerFrame.IsEditModeActive and EditModeManagerFrame:IsEditModeActive() then return true end
        if EditModeManagerFrame.editModeActive then return true end
    end
    if not IsInInstance or not IsInInstance() then return false end
    local _, _, difficultyID = GetInstanceInfo()
    return difficultyID == 8
end

local function UpdateBRTracker()
    if not brFrame then return end
    if not ShouldShowBRTracker() then
        brFrame:Hide()
        return
    end
    local charges, maxCharges, startTime, duration = GetBRCharges()
    brFrame:Show()
    brFrame.count:SetText(tostring(charges or 0))
    brFrame.max:SetText(maxCharges and maxCharges > 0 and ("/" .. tostring(maxCharges)) or "")
    if brFrame.cooldown and startTime and duration and duration > 0 and charges < maxCharges then
        brFrame.cooldown:SetCooldown(startTime, duration)
    elseif brFrame.cooldown then
        brFrame.cooldown:Clear()
    end
end

local function EnsureBRTracker()
    if brFrame then return brFrame end
    local dkh = DB()
    local size = dkh and dkh.trackerSize or DEFAULTS.trackerSize
    local f = CreateFrame("Frame", "BearMinimumCombatResurrectionTracker", UIParent, "BackdropTemplate")
    f:SetSize(size, size)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if EditModeManagerFrame and ((EditModeManagerFrame.IsEditModeActive and EditModeManagerFrame:IsEditModeActive()) or EditModeManagerFrame.editModeActive) then
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveBRPosition()
    end)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Combat Resurrection Tracker")
        GameTooltip:AddLine("Move while Blizzard Edit Mode is open.", 1, 1, 1)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(136080)
    f.icon = icon
    local cooldown = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    f.cooldown = cooldown
    local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    count:SetPoint("CENTER")
    count:SetFont(STANDARD_TEXT_FONT, 20, "OUTLINE")
    count:SetTextColor(0, 1, 0)
    f.count = count
    local max = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    max:SetPoint("BOTTOMRIGHT", -3, 3)
    max:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    f.max = max

    brFrame = f
    ApplyBRPosition()
    UpdateBRTracker()
    return f
end

local function HookEditMode()
    if Helper.editModeHooked or not EditModeManagerFrame or not hooksecurefunc then return end
    Helper.editModeHooked = true
    if EditModeManagerFrame.EnterEditMode then
        hooksecurefunc(EditModeManagerFrame, "EnterEditMode", function()
            if brFrame then UpdateBRTracker() end
        end)
    end
    if EditModeManagerFrame.ExitEditMode then
        hooksecurefunc(EditModeManagerFrame, "ExitEditMode", function()
            if brFrame then
                SaveBRPosition()
                UpdateBRTracker()
            end
        end)
    end
end

function Helper:UpdateAll()
    RefreshChestTimerUpdaterState()
    HookEditMode()
    EnsureBRTracker()
    UpdateBRTracker()
end

function Helper:Enable()
    DB()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix("D4") end
    EnsureBRTracker()
    HookEditMode()

    if not frame then
        frame = CreateFrame("Frame")
        frame:SetScript("OnEvent", function(_, event)
            if event == "CHALLENGE_MODE_KEYSTONE_RECEPTABLE_OPEN" then
                CheckKeystoneFrame()
            elseif event == "PLAYER_REGEN_ENABLED" then
                if InKeystoneFrame() then CheckKeystoneFrame() end
            elseif event == "CHALLENGE_MODE_START" or event == "WORLD_STATE_TIMER_START" then
                Helper:UpdateAll()
                QueueChestTimerStartupRetries()
            elseif event == "CHALLENGE_MODE_COMPLETED" or event == "WORLD_STATE_TIMER_STOP" then
                CancelChestTimerStartupRetries()
                Helper:UpdateAll()
            elseif event == "PLAYER_ENTERING_WORLD" then
                Helper:UpdateAll()
                QueueChestTimerStartupRetries()
            else
                Helper:UpdateAll()
            end
        end)
    end

    frame:RegisterEvent("PLAYER_LOGIN")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("CHALLENGE_MODE_KEYSTONE_RECEPTABLE_OPEN")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("SPELL_UPDATE_CHARGES")
    frame:RegisterEvent("CHALLENGE_MODE_START")
    frame:RegisterEvent("CHALLENGE_MODE_COMPLETED")
    frame:RegisterEvent("WORLD_STATE_TIMER_START")
    frame:RegisterEvent("WORLD_STATE_TIMER_STOP")
    Helper:UpdateAll()
    QueueChestTimerStartupRetries()
end

function Helper:Disable()
    StopPull()
    CancelChestTimerStartupRetries()
    StopChestTimerUpdater()
    if frame then frame:UnregisterAllEvents() end
    if pullButton then pullButton:Hide() end
    if readyCheckButton then readyCheckButton:Hide() end
    if brFrame then brFrame:Hide() end
end

function Helper:BuildOptions()
    DB()
    return 0
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Dungeon Keystone Helper",
        category = "Instances & LFG",
        description = "Automatically inserts a keystone, closes bags on key start, provides Pull and Ready Check controls, shows Mythic+ +2/+3 chest timers, and enables the movable Combat Resurrection Tracker.",
        defaultEnabled = true,
        alwaysOn = true,
        alwaysOnGroup = "Always On",
        displayOrder = 10,
        buildOptions = function() return Helper:BuildOptions() end,
        enable = function() Helper:Enable() end,
        disable = function() Helper:Disable() end,
    })
end