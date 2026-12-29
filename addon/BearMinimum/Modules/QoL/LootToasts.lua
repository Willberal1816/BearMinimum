local hookedSystems = {}
local anchorFrame
local editModeWatcher
local editModeWatcherHooksInstalled = false
local trackedLootFrames = {}
local lootToastEligibilityByItemID = {}

local DEFAULT_ANCHOR_X = 0
local DEFAULT_ANCHOR_Y = 160
local ANCHOR_WIDTH = 220
local ANCHOR_HEIGHT = 48

local function GetItemID(itemLink)
    if not itemLink then
        return nil
    end

    if C_Item and C_Item.GetItemInfoInstant then
        local itemID = C_Item.GetItemInfoInstant(itemLink)
        if itemID then
            return itemID
        end
    end

    return tonumber(tostring(itemLink):match("item:(%d+)"))
end

local function GetLegendaryQualityValue()
    if Enum and Enum.ItemQuality and Enum.ItemQuality.Legendary then
        return Enum.ItemQuality.Legendary
    end

    return 5
end

local function GetLegendaryItemState(itemLink)
    if not itemLink then
        return false, false
    end

    local quality
    if C_Item and C_Item.GetItemInfo then
        local itemInfo = { C_Item.GetItemInfo(itemLink) }
        quality = itemInfo[3]
    elseif GetItemInfo then
        local itemInfo = { GetItemInfo(itemLink) }
        quality = itemInfo[3]
    end

    if quality == nil then
        return false, false
    end

    return tonumber(quality) == GetLegendaryQualityValue(), true
end

local function IsMountItem(itemID)
    if not itemID or not C_MountJournal or not C_MountJournal.GetMountFromItem then
        return false
    end

    local mountID = C_MountJournal.GetMountFromItem(itemID)
    return mountID ~= nil
end

local function IsToyItem(itemID)
    if not itemID or not C_ToyBox or not C_ToyBox.GetToyInfo then
        return false
    end

    local toyInfo = { C_ToyBox.GetToyInfo(itemID) }
    return toyInfo[1] ~= nil
end

local function ShouldShowLootToast(itemLink)
    local itemID = GetItemID(itemLink)
    if itemID then
        local cached = lootToastEligibilityByItemID[itemID]
        if cached ~= nil then
            return cached
        end
    end

    if IsMountItem(itemID) or IsToyItem(itemID) then
        if itemID then
            lootToastEligibilityByItemID[itemID] = true
        end
        return true
    end

    local isLegendary, qualityKnown = GetLegendaryItemState(itemLink)
    if isLegendary then
        if itemID then
            lootToastEligibilityByItemID[itemID] = true
        end
        return true
    end

    -- Item information can be unavailable briefly while Blizzard populates its
    -- cache. Only remember a negative result once quality is known so a later
    -- alert can still be classified correctly.
    if itemID and qualityKnown then
        lootToastEligibilityByItemID[itemID] = false
    end
    return false
end

local function GetLootToastDB()
    local db = BM_DB and BM_DB() or nil
    if not db then
        BearMinimumDB.tools = BearMinimumDB.tools or {}
        BearMinimumDB.tools.BearMinimum = BearMinimumDB.tools.BearMinimum or {}
        db = BearMinimumDB.tools.BearMinimum
    end

    db.lootToasts = db.lootToasts or {}
    db.lootToasts.anchor = db.lootToasts.anchor or {
        point = "CENTER",
        relativePoint = "CENTER",
        x = DEFAULT_ANCHOR_X,
        y = DEFAULT_ANCHOR_Y,
    }

    return db.lootToasts
end

local function IsBlizzardEditModeOpen()
    return EditModeManagerFrame and EditModeManagerFrame.IsShown and EditModeManagerFrame:IsShown()
end

local function ApplyAnchorPosition()
    if not anchorFrame then
        return
    end

    local anchor = GetLootToastDB().anchor or {}
    anchorFrame:ClearAllPoints()
    anchorFrame:SetPoint(
        anchor.point or "CENTER",
        UIParent,
        anchor.relativePoint or anchor.point or "CENTER",
        tonumber(anchor.x) or DEFAULT_ANCHOR_X,
        tonumber(anchor.y) or DEFAULT_ANCHOR_Y
    )
end

local function SaveAnchorPosition()
    if not anchorFrame then
        return
    end

    local point, _, relativePoint, x, y = anchorFrame:GetPoint(1)
    local db = GetLootToastDB()
    db.anchor = {
        point = point or "CENTER",
        relativePoint = relativePoint or point or "CENTER",
        x = tonumber(x) or DEFAULT_ANCHOR_X,
        y = tonumber(y) or DEFAULT_ANCHOR_Y,
    }
end

local function IsLootAlertFrame(frame)
    if not frame or not frame.GetName then
        return false
    end

    local name = frame:GetName()
    return name and tostring(name):match("^LootAlertFrame") ~= nil
end

local function TrackLootFrame(frame)
    -- Blizzard's AddAlert may return a boolean rather than a frame. Only
    -- actual frame-like objects may be inspected or retained for reanchoring.
    local frameType = type(frame)
    if frameType ~= "table" and frameType ~= "userdata" then return end
    if type(frame.SetPoint) ~= "function" then return end
    trackedLootFrames[frame] = true
end

local function EnsureAnchorFrame()
    if anchorFrame then
        return anchorFrame
    end

    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    anchorFrame = CreateFrame("Frame", "BearMinimumLootToastAnchor", UIParent, template)
    anchorFrame:SetSize(ANCHOR_WIDTH, ANCHOR_HEIGHT)
    anchorFrame:SetFrameStrata("DIALOG")
    anchorFrame:SetClampedToScreen(true)
    anchorFrame:SetMovable(true)
    anchorFrame:EnableMouse(true)
    anchorFrame:RegisterForDrag("LeftButton")
    anchorFrame:Hide()

    if anchorFrame.SetBackdrop then
        anchorFrame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        anchorFrame:SetBackdropColor(0.04, 0.05, 0.07, 0.78)
        anchorFrame:SetBackdropBorderColor(1, 0.82, 0, 1)
    end

    anchorFrame.label = anchorFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    anchorFrame.label:SetPoint("CENTER", anchorFrame, "CENTER", 0, 6)
    anchorFrame.label:SetText("BearMinimum Loot Toast")

    anchorFrame.hint = anchorFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    anchorFrame.hint:SetPoint("TOP", anchorFrame.label, "BOTTOM", 0, -3)
    anchorFrame.hint:SetText("Drag in Edit Mode")

    anchorFrame:SetScript("OnDragStart", function(self)
        if IsBlizzardEditModeOpen() then
            self:StartMoving()
        end
    end)

    anchorFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveAnchorPosition()
        if BM_ReanchorLootToasts then
            BM_ReanchorLootToasts()
        end
    end)

    ApplyAnchorPosition()
    return anchorFrame
end

local function UpdateAnchorVisibility()
    local frame = EnsureAnchorFrame()
    if IsBlizzardEditModeOpen() then
        frame:Show()
    else
        frame:Hide()
    end
end

local function GetVisibleTrackedLootFrames()
    local list = {}

    for i = 1, 10 do
        local frame = _G["LootAlertFrame" .. i]
        if frame then
            TrackLootFrame(frame)
        end
    end

    for frame in pairs(trackedLootFrames) do
        if frame and frame.IsShown and frame:IsShown() and IsLootAlertFrame(frame) then
            table.insert(list, frame)
        end
    end

    table.sort(list, function(a, b)
        return (a:GetName() or "") < (b:GetName() or "")
    end)

    return list
end

function BM_ReanchorLootToasts()
    local anchor = EnsureAnchorFrame()
    local previous

    for index, frame in ipairs(GetVisibleTrackedLootFrames()) do
        if frame.ClearAllPoints and frame.SetPoint then
            frame:ClearAllPoints()
            if index == 1 then
                frame:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
            else
                frame:SetPoint("TOP", previous, "BOTTOM", 0, -6)
            end
            previous = frame
        end
    end
end

local function ScheduleReanchor()
    if BM_ReanchorLootToasts then
        BM_ReanchorLootToasts()
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, BM_ReanchorLootToasts)
        C_Timer.After(0.05, BM_ReanchorLootToasts)
        C_Timer.After(0.2, BM_ReanchorLootToasts)
    end
end

local function HookAlertSystem(system, methodName)
    if not system or hookedSystems[system] then
        return
    end

    local method = system[methodName]
    if type(method) ~= "function" then
        return
    end

    hookedSystems[system] = true
    system[methodName] = function(self, itemLink, ...)
        if ShouldShowLootToast(itemLink) then
            local result = method(self, itemLink, ...)
            TrackLootFrame(result)
            ScheduleReanchor()
            return result
        end
    end
end

local function HookLootToasts()
    -- LootAlertSystem is Blizzard's native item-loot toast system. Filtering here
    -- preserves Blizzard's own toast styling while BearMinimum controls only the
    -- loot-toast anchor shown during Blizzard HUD Edit Mode.
    HookAlertSystem(_G.LootAlertSystem, "AddAlert")
    ScheduleReanchor()
end

local function RefreshEditModeAnchor()
    UpdateAnchorVisibility()
    if not IsBlizzardEditModeOpen() then
        ApplyAnchorPosition()
    end
end

local function InstallEditModeHooks()
    if editModeWatcherHooksInstalled then
        return
    end

    if not EditModeManagerFrame or type(EditModeManagerFrame.HookScript) ~= "function" then
        return
    end

    editModeWatcherHooksInstalled = true
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("EditMode.Enter", RefreshEditModeAnchor, editModeWatcher or {})
        EventRegistry:RegisterCallback("EditMode.Exit",  RefreshEditModeAnchor, editModeWatcher or {})
    end
end

local function StartEditModeWatcher()
    if editModeWatcher then
        return
    end

    editModeWatcher = CreateFrame("Frame")
    local function InitOnce()
        InstallEditModeHooks()
        RefreshEditModeAnchor()
    end
    C_Timer.After(0.5, InitOnce)
    C_Timer.After(2.0, InitOnce)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    EnsureAnchorFrame()
    InstallEditModeHooks()
    StartEditModeWatcher()
    HookLootToasts()
    if C_Timer and C_Timer.After then
        C_Timer.After(1, function()
            InstallEditModeHooks()
            HookLootToasts()
        end)
        C_Timer.After(5, function()
            InstallEditModeHooks()
            HookLootToasts()
        end)
    end
end)
