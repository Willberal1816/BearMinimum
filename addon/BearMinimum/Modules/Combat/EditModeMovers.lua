-- BearMinimum: Edit Mode movers for owned movable UI surfaces.
-- Keeps runtime widgets unobtrusive while making their placement obvious in Blizzard HUD Edit Mode.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local MerchantAutomation = Runtime.MerchantAutomation
local DungeonKeystoneHelper = Runtime.DungeonKeystoneHelper

local MOVER_WIDTH = 220
local MOVER_HEIGHT = 48
local MERCHANT_DEFAULT_X = 60
local MERCHANT_DEFAULT_Y = -200

local merchantMover
local resurrectionMover
local editModeWatcher
local editModeHooksInstalled = false

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function MasterEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function FeatureEnabled(key)
    return not BM_IsFeatureEnabled or BM_IsFeatureEnabled(key) == true
end

local function HUDOwnsBattleResPresentation()
    local ownership = Runtime.CombatResurrectionOwnership
    if type(ownership) ~= "table" or type(ownership.HUDOwnsBattleResPresentation) ~= "function" then
        return false
    end
    local ok, owns = pcall(ownership.HUDOwnsBattleResPresentation, ownership)
    return ok and owns == true
end

local function IsEditModeOpen()
    if not EditModeManagerFrame then return false end
    if EditModeManagerFrame.IsEditModeActive and EditModeManagerFrame:IsEditModeActive() then return true end
    if EditModeManagerFrame.editModeActive then return true end
    return EditModeManagerFrame.IsShown and EditModeManagerFrame:IsShown() or false
end

local function GetDB()
    return BM_DB and BM_DB() or nil
end

local function StyleMover(frame, title)
    frame:SetSize(MOVER_WIDTH, MOVER_HEIGHT)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:Hide()

    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        frame:SetBackdropColor(0.04, 0.05, 0.07, 0.78)
        frame:SetBackdropBorderColor(1, 0.82, 0, 1)
    end

    frame.label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.label:SetPoint("CENTER", frame, "CENTER", 0, 6)
    frame.label:SetText(title)

    frame.hint = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.hint:SetPoint("TOP", frame.label, "BOTTOM", 0, -3)
    frame.hint:SetText("Drag in Edit Mode")
end

local function GetMerchantAnchorDB()
    local db = GetDB()
    if not db then return nil end

    db.merchantAutomation = db.merchantAutomation or {}
    db.merchantAutomation.actionAnchor = db.merchantAutomation.actionAnchor or {
        point = "CENTER",
        relativePoint = "CENTER",
        x = MERCHANT_DEFAULT_X,
        y = MERCHANT_DEFAULT_Y,
    }

    return db.merchantAutomation.actionAnchor
end

local function ApplyMerchantMoverPosition()
    if not merchantMover then return end
    local anchor = GetMerchantAnchorDB()
    if not anchor then return end

    merchantMover:ClearAllPoints()
    merchantMover:SetPoint(
        anchor.point or "CENTER",
        UIParent,
        anchor.relativePoint or anchor.point or "CENTER",
        tonumber(anchor.x) or MERCHANT_DEFAULT_X,
        tonumber(anchor.y) or MERCHANT_DEFAULT_Y
    )
end

local function SaveMerchantMoverPosition()
    if not merchantMover then return end
    local anchor = GetMerchantAnchorDB()
    if not anchor then return end

    local point, _, relativePoint, x, y = merchantMover:GetPoint(1)
    anchor.point = point or "CENTER"
    anchor.relativePoint = relativePoint or point or "CENTER"
    anchor.x = tonumber(x) or MERCHANT_DEFAULT_X
    anchor.y = tonumber(y) or MERCHANT_DEFAULT_Y
end

local function EnsureMerchantMover()
    if merchantMover then return merchantMover end

    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", "BearMinimumMerchantActionMover", UIParent, template)
    StyleMover(frame, "BearMinimum Merchant Action")

    frame:SetScript("OnDragStart", function(self)
        if IsEditModeOpen() then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveMerchantMoverPosition()
        if MerchantAutomation and MerchantAutomation.actionButton and not InCombat() then
            MerchantAutomation.actionButton:ClearAllPoints()
            MerchantAutomation.actionButton:SetPoint("CENTER", self, "CENTER", 0, 0)
        end
    end)

    merchantMover = frame
    ApplyMerchantMoverPosition()
    return frame
end

local function DisableMerchantStateDriver(button)
    if not button or InCombat() then return end
    if UnregisterStateDriver then
        pcall(UnregisterStateDriver, button, "visibility")
    end
end

local function EnableMerchantStateDriver(button)
    if not button or InCombat() then return end
    DisableMerchantStateDriver(button)
    if RegisterStateDriver then
        pcall(RegisterStateDriver, button, "visibility", "[combat][petbattle] hide; show")
    end
end

local function AnchorMerchantButton(button)
    if not button or InCombat() then return end
    local mover = EnsureMerchantMover()
    button:ClearAllPoints()
    button:SetPoint("CENTER", mover, "CENTER", 0, 0)
end

local function RefreshMerchantPresentation()
    local mover = EnsureMerchantMover()
    local button = MerchantAutomation and MerchantAutomation.actionButton
    local inCombat = InCombat()

    if IsEditModeOpen() and MasterEnabled() then
        if not inCombat then
            mover:Show()
            if button then
                DisableMerchantStateDriver(button)
                button:Hide()
            end
        end
        return
    end

    if inCombat then return end
    mover:Hide()
    if not button then return end

    AnchorMerchantButton(button)
    if button.entry then
        EnableMerchantStateDriver(button)
        button:Show()
    else
        DisableMerchantStateDriver(button)
        button:Hide()
    end
end

local function PatchMerchantAutomation()
    if not MerchantAutomation or MerchantAutomation.__bearMinimumEditMoverPatched then return end
    if type(MerchantAutomation.EnsureActionButton) ~= "function"
        or type(MerchantAutomation.SetActionEntry) ~= "function" then
        return
    end

    local originalEnsureActionButton = MerchantAutomation.EnsureActionButton
    local originalSetActionEntry = MerchantAutomation.SetActionEntry

    MerchantAutomation.EnsureActionButton = function(self, ...)
        local button = originalEnsureActionButton(self, ...)
        if button and not InCombat() then
            DisableMerchantStateDriver(button)
            AnchorMerchantButton(button)
            if not button.entry then button:Hide() end
        end
        return button
    end

    MerchantAutomation.SetActionEntry = function(self, entry, ...)
        local result = originalSetActionEntry(self, entry, ...)
        if not InCombat() then
            RefreshMerchantPresentation()
        end
        return result
    end

    MerchantAutomation.__bearMinimumEditMoverPatched = true

    if MerchantAutomation.actionButton and not InCombat() then
        DisableMerchantStateDriver(MerchantAutomation.actionButton)
        AnchorMerchantButton(MerchantAutomation.actionButton)
        RefreshMerchantPresentation()
    end
end

local function GetResurrectionDB()
    local db = GetDB()
    if not db then return nil end

    db.dungeonKeystoneHelper = db.dungeonKeystoneHelper or {}
    local dkh = db.dungeonKeystoneHelper
    if dkh.trackerPoint == nil then dkh.trackerPoint = "CENTER" end
    if dkh.trackerRelativePoint == nil then dkh.trackerRelativePoint = "CENTER" end
    if dkh.trackerX == nil then dkh.trackerX = 0 end
    if dkh.trackerY == nil then dkh.trackerY = 0 end
    return dkh
end

local function ApplyResurrectionMoverPosition()
    if not resurrectionMover then return end
    local dkh = GetResurrectionDB()
    if not dkh then return end

    resurrectionMover:ClearAllPoints()
    resurrectionMover:SetPoint(
        dkh.trackerPoint or "CENTER",
        UIParent,
        dkh.trackerRelativePoint or dkh.trackerPoint or "CENTER",
        tonumber(dkh.trackerX) or 0,
        tonumber(dkh.trackerY) or 0
    )
end

local function ApplyResurrectionTrackerPosition()
    local tracker = _G.BearMinimumCombatResurrectionTracker
    local dkh = GetResurrectionDB()
    if not tracker or not dkh then return end

    tracker:ClearAllPoints()
    tracker:SetPoint(
        dkh.trackerPoint or "CENTER",
        UIParent,
        dkh.trackerRelativePoint or dkh.trackerPoint or "CENTER",
        tonumber(dkh.trackerX) or 0,
        tonumber(dkh.trackerY) or 0
    )
end

local function SaveResurrectionMoverPosition()
    if not resurrectionMover then return end
    local dkh = GetResurrectionDB()
    if not dkh then return end

    local point, _, relativePoint, x, y = resurrectionMover:GetPoint(1)
    dkh.trackerPoint = point or "CENTER"
    dkh.trackerRelativePoint = relativePoint or point or "CENTER"
    dkh.trackerX = tonumber(x) or 0
    dkh.trackerY = tonumber(y) or 0
end

local function EnsureResurrectionMover()
    if resurrectionMover then return resurrectionMover end

    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", "BearMinimumResurrectionTimerMover", UIParent, template)
    StyleMover(frame, "BearMinimum Resurrection Timer")

    frame:SetScript("OnDragStart", function(self)
        if IsEditModeOpen() then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveResurrectionMoverPosition()
        ApplyResurrectionTrackerPosition()
    end)

    resurrectionMover = frame
    ApplyResurrectionMoverPosition()
    return frame
end

local function PatchResurrectionTracker()
    local tracker = _G.BearMinimumCombatResurrectionTracker
    if not tracker or tracker.__bearMinimumEditMoverPatched then return end

    tracker.__bearMinimumEditMoverPatched = true
    tracker:HookScript("OnShow", function(self)
        if IsEditModeOpen() or HUDOwnsBattleResPresentation() then self:Hide() end
    end)
    ApplyResurrectionTrackerPosition()
end

local function RefreshResurrectionPresentation()
    local mover = EnsureResurrectionMover()
    PatchResurrectionTracker()

    if HUDOwnsBattleResPresentation() then
        mover:Hide()
        local tracker = _G.BearMinimumCombatResurrectionTracker
        if tracker then tracker:Hide() end
        return
    end

    if IsEditModeOpen() and MasterEnabled() and FeatureEnabled("dungeonKeystoneHelper") then
        ApplyResurrectionMoverPosition()
        mover:Show()
        local tracker = _G.BearMinimumCombatResurrectionTracker
        if tracker then tracker:Hide() end
        return
    end

    mover:Hide()
    ApplyResurrectionTrackerPosition()

    if DungeonKeystoneHelper and type(DungeonKeystoneHelper.UpdateAll) == "function" then
        C_Timer.After(0, function()
            if not IsEditModeOpen() then
                DungeonKeystoneHelper:UpdateAll()
                PatchResurrectionTracker()
            end
        end)
    end
end

local function RefreshAll()
    PatchMerchantAutomation()
    PatchResurrectionTracker()
    RefreshMerchantPresentation()
    RefreshResurrectionPresentation()
end

local function InstallEditModeHooks()
    if editModeHooksInstalled then return end
    if not EditModeManagerFrame or type(EditModeManagerFrame.HookScript) ~= "function" then return end

    editModeHooksInstalled = true
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("EditMode.Enter", function() C_Timer.After(0, RefreshAll) end, editModeWatcher or {})
        EventRegistry:RegisterCallback("EditMode.Exit",  function() C_Timer.After(0, RefreshAll) end, editModeWatcher or {})
    end
end

local function StartEditModeWatcher()
    if editModeWatcher then return end

    editModeWatcher = CreateFrame("Frame")
    local function InitOnce()
        InstallEditModeHooks()
        PatchMerchantAutomation()
        PatchResurrectionTracker()
        if editModeHooksInstalled then RefreshAll() end
    end
    C_Timer.After(0.5, InitOnce)
    C_Timer.After(2.0, InitOnce)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" and not (isInitialLogin or isReloadingUi) then return end
    if event == "PLAYER_LOGIN" then
        PatchMerchantAutomation()
        EnsureMerchantMover()
        EnsureResurrectionMover()
        InstallEditModeHooks()
        StartEditModeWatcher()
    end

    C_Timer.After(event == "PLAYER_ENTERING_WORLD" and 0.25 or 0, function()
        InstallEditModeHooks()
        RefreshAll()
    end)
end)
