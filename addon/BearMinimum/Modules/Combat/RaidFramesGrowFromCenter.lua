-- BearMinimum optional Blizzard Raid Frames grow-from-center behavior.
-- Owns only the BearMinimum setting/overlay behavior; Blizzard retains native raid-frame sizing,
-- group layout, vertical placement, and saved Edit Mode anchor data.

BearMinimum = BearMinimum or {}

local Engine = BearMinimum.RaidFramesGrowFromCenter or {}
BearMinimum.RaidFramesGrowFromCenter = Engine

local editModeOption
local editModeHookInstalled = false
local layoutHookInstalled = false
local positionHookInstalled = false
local masterHookInstalled = false
local refreshScheduled = false
local combatRefreshPending = false
local nativePoints
local centered = false

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.raidFrames = root.raidFrames or {}
    if root.raidFrames.growFromCenter == nil then
        root.raidFrames.growFromCenter = false
    end
    return root.raidFrames
end

local function IsRequested()
    local db = GetDB()
    if not db or db.growFromCenter ~= true then return false end
    if BM_IsEnabled and not BM_IsEnabled() then return false end
    return true
end

local function IsRaidSystem(systemFrame)
    if not systemFrame then return false end
    if systemFrame == _G.CompactRaidFrameContainer then return true end

    local editModeSystem = _G.Enum and _G.Enum.EditModeSystem
    local unitIndices = _G.Enum and _G.Enum.EditModeUnitFrameSystemIndices
    if not editModeSystem or not unitIndices then return false end
    return systemFrame.system == editModeSystem.UnitFrame and systemFrame.systemIndex == unitIndices.Raid
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() or false
end

local function CaptureNativePoints(frame)
    if not frame or InCombat() then return false end
    local count = frame.GetNumPoints and frame:GetNumPoints() or 0
    if count < 1 then return false end

    local points = {}
    for i = 1, count do
        local point, relativeTo, relativePoint, offsetX, offsetY = frame:GetPoint(i)
        if point then
            points[#points + 1] = {
                point = point,
                relativeTo = relativeTo or UIParent,
                relativePoint = relativePoint or point,
                offsetX = offsetX or 0,
                offsetY = offsetY or 0,
            }
        end
    end
    if #points < 1 then return false end
    nativePoints = points
    return true
end

local function IsCenteredAnchor(frame)
    if not centered or not frame or not frame.GetPoint then return false end
    local point, relativeTo, relativePoint, offsetX = frame:GetPoint(1)
    return point == "TOP" and relativeTo == UIParent and relativePoint == "TOP" and offsetX == 0
end

local function RestoreNative(frame)
    if not frame or not nativePoints or InCombat() then return false end
    frame:ClearAllPoints()
    for _, info in ipairs(nativePoints) do
        frame:SetPoint(info.point, info.relativeTo, info.relativePoint, info.offsetX, info.offsetY)
    end
    centered = false
    return true
end

local function ApplyCenter(frame)
    if not frame or InCombat() then return false end

    if not IsCenteredAnchor(frame) then
        CaptureNativePoints(frame)
    end

    local frameTop = frame.GetTop and frame:GetTop()
    local parentTop = UIParent and UIParent.GetTop and UIParent:GetTop()
    if not frameTop or not parentTop then return false end

    frame:ClearAllPoints()
    frame:SetPoint("TOP", UIParent, "TOP", 0, frameTop - parentTop)
    centered = true
    return true
end

function Engine:Refresh()
    local frame = _G.CompactRaidFrameContainer
    if not frame then return end

    if InCombat() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false

    if IsRequested() then
        ApplyCenter(frame)
    elseif centered then
        RestoreNative(frame)
    end
end

local function ScheduleRefresh()
    if refreshScheduled then return end
    refreshScheduled = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            refreshScheduled = false
            Engine:Refresh()
        end)
    else
        refreshScheduled = false
        Engine:Refresh()
    end
end

local function SetGrowFromCenter(enabled)
    local db = GetDB()
    if not db then return end
    db.growFromCenter = enabled == true
    Engine:Refresh()
end

local function EnsureOption(dialog)
    if editModeOption then return editModeOption end
    if not dialog or not dialog.Buttons or not dialog.Buttons.RevertChangesButton or not CreateFrame then return nil end

    local option = CreateFrame("Frame", "BearMinimumRaidFramesGrowFromCenterEditModeOption", UIParent)
    option:SetSize(220, 28)
    option:SetFrameStrata("DIALOG")
    if dialog.GetFrameLevel and option.SetFrameLevel then
        option:SetFrameLevel((dialog:GetFrameLevel() or 0) + 20)
    end
    local btnRef = dialog.Buttons.RevertChangesButton
    local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
    local bh = (btnRef:GetHeight() or 22) * 0.5
    if rx and ry then
        option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 12, ry + bh)
    end

    local button = CreateFrame("CheckButton", nil, option, "UICheckButtonTemplate")
    button:SetSize(24, 24)
    button:SetPoint("LEFT", option, "LEFT", 0, 0)
    button:SetScript("OnClick", function(self)
        SetGrowFromCenter(self:GetChecked() == true)
    end)

    local label = option:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    label:SetPoint("LEFT", button, "RIGHT", 2, 0)
    label:SetText("Grow From Center")

    option.Button = button
    option.Label = label
    option:Hide()
    editModeOption = option
    return option
end

local function RefreshOption(dialog, systemFrame)
    if not IsRaidSystem(systemFrame) then
        if editModeOption then editModeOption:Hide() end
        return
    end

    local option = EnsureOption(dialog)
    if not option then return end
    local btnRef = dialog and dialog.Buttons and dialog.Buttons.RevertChangesButton
    if btnRef then
        local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
        local bh = (btnRef:GetHeight() or 22) * 0.5
        if rx and ry then
            option:ClearAllPoints()
            option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 12, ry + bh)
        end
    end
    local db = GetDB()
    option.Button:SetChecked(db and db.growFromCenter == true or false)
    option:Show()
end

local function InstallHooks()
    if hooksecurefunc then
        local dialog = _G.EditModeSystemSettingsDialog
        if not editModeHookInstalled and dialog and type(dialog.AttachToSystemFrame) == "function" then
            hooksecurefunc(dialog, "AttachToSystemFrame", function(self, systemFrame)
                RefreshOption(self, systemFrame)
            end)
            editModeHookInstalled = true
        end

        local containerMixin = _G.CompactRaidFrameContainerMixin
        if not layoutHookInstalled and containerMixin and type(containerMixin.LayoutFrames) == "function" then
            hooksecurefunc(containerMixin, "LayoutFrames", function(self)
                if self == _G.CompactRaidFrameContainer then ScheduleRefresh() end
            end)
            layoutHookInstalled = true
        end

        local managerMixin = _G.EditModeManagerFrameMixin
        if not positionHookInstalled and managerMixin and type(managerMixin.OnSystemPositionChange) == "function" then
            hooksecurefunc(managerMixin, "OnSystemPositionChange", function(_, systemFrame)
                if not IsRaidSystem(systemFrame) or not IsRequested() or InCombat() then return end
                CaptureNativePoints(systemFrame)
                centered = false
                ScheduleRefresh()
            end)
            positionHookInstalled = true
        end

        if not masterHookInstalled and type(_G.BM_SetEnabled) == "function" then
            hooksecurefunc("BM_SetEnabled", function()
                ScheduleRefresh()
            end)
            masterHookInstalled = true
        end
    end

    local dialog = _G.EditModeSystemSettingsDialog
    if editModeHookInstalled and dialog and dialog.IsShown and dialog:IsShown() and dialog.attachedToSystem then
        RefreshOption(dialog, dialog.attachedToSystem)
    end

    ScheduleRefresh()
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    eventFrame:RegisterEvent("UI_SCALE_CHANGED")
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:SetScript("OnEvent", function(_, event, addonName)
        if event == "ADDON_LOADED" then
            if addonName ~= "Blizzard_EditMode" and addonName ~= "Blizzard_CompactRaidFrames" and addonName ~= "BearMinimum" then return end
            InstallHooks()
            return
        end
        if event == "PLAYER_REGEN_ENABLED" then
            if combatRefreshPending then combatRefreshPending = false end
            ScheduleRefresh()
            return
        end
        InstallHooks()
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0.10, InstallHooks)
    C_Timer.After(1.35, InstallHooks)
end
