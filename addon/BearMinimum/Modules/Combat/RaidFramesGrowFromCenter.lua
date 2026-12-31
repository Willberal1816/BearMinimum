-- BearMinimum optional Blizzard Raid Frames grow-from-center behavior.
-- Preserves the player's own Edit Mode vertical placement (top, middle, or bottom)
-- and centers only X = 0 relative to UIParent so groups expand outward from center.

local Engine = BearMinimum.RaidFramesGrowFromCenter or {}
BearMinimum.RaidFramesGrowFromCenter = Engine

local editModeOption
local editModeHookInstalled = false
local dialogScriptsInstalled = false
local managerHideInstalled = false
local saveHookInstalled = false
local layoutHookInstalled = false
local positionHookInstalled = false
local masterHookInstalled = false
local refreshScheduled = false
local combatRefreshPending = false
local nativePoints
local centered = false

local InCombat = BM_InCombat

local function IsEditModeOpen()
    if type(BM_IsEditModeOpen) == "function" then
        return BM_IsEditModeOpen()
    end
    local manager = _G.EditModeManagerFrame
    return manager ~= nil and manager.IsShown and manager:IsShown() == true or false
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.raidFrames = root.raidFrames or {}
    if root.raidFrames.growFromCenter == nil then
        root.raidFrames.growFromCenter = false
    end
    -- Clean up obsolete bottom-only fields from earlier test builds.
    root.raidFrames.bottomOffset = nil
    root.raidFrames.bottomOffsetVersion = nil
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

local function VerticalEdge(point)
    if type(point) ~= "string" then return nil end
    if point:find("TOP", 1, true) then return "TOP" end
    if point:find("BOTTOM", 1, true) then return "BOTTOM" end
    return "CENTER"
end

local function GetEditModeRaidAnchor()
    if not (C_EditMode and type(C_EditMode.GetLayouts) == "function") then
        return nil, nil
    end
    local editModeSystem = _G.Enum and _G.Enum.EditModeSystem
    local unitIndices = _G.Enum and _G.Enum.EditModeUnitFrameSystemIndices
    if not editModeSystem or not unitIndices then return nil, nil end

    local ok, info = pcall(C_EditMode.GetLayouts)
    if not ok or type(info) ~= "table" or type(info.layouts) ~= "table" or not info.activeLayout then
        return nil, nil
    end

    local layoutIdx = info.activeLayout
    local layout = info.layouts[layoutIdx] or (layoutIdx > 2 and info.layouts[layoutIdx - 2]) or nil
    if type(layout) ~= "table" or type(layout.systems) ~= "table" then
        return nil, nil
    end

    for _, sys in ipairs(layout.systems) do
        if type(sys) == "table"
            and sys.system == editModeSystem.UnitFrame
            and sys.systemIndex == unitIndices.Raid
            and type(sys.anchorInfo) == "table" then
            local a = sys.anchorInfo
            local relTo = a.relativeTo
            local vPoint = VerticalEdge(a.point)
            local relEdge = VerticalEdge(a.relativePoint or a.point)
            if vPoint and vPoint == relEdge and (relTo == "UIParent" or relTo == nil) and type(a.offsetY) == "number" then
                return vPoint, math.floor(a.offsetY + 0.5)
            end
        end
    end
    return nil, nil
end

local function ComputeFrameVerticalAnchor(frame)
    if not frame or not UIParent then return nil, nil end
    local frameTop = frame.GetTop and frame:GetTop()
    local frameBottom = frame.GetBottom and frame:GetBottom()
    local parentHeight = UIParent.GetHeight and UIParent:GetHeight()
    local parentTop = UIParent.GetTop and UIParent:GetTop()
    local parentBottom = UIParent.GetBottom and UIParent:GetBottom()
    if type(frameTop) ~= "number" or type(frameBottom) ~= "number"
        or type(parentHeight) ~= "number" or parentHeight <= 0
        or type(parentTop) ~= "number" or type(parentBottom) ~= "number" then
        return nil, nil
    end

    local frameScale = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or 1
    local parentScale = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    if parentScale <= 0 then parentScale = 1 end
    local s = frameScale / parentScale

    local scaledTop = frameTop * s
    local scaledBottom = frameBottom * s
    local scaledCenterY = (scaledTop + scaledBottom) * 0.5
    local parentCenterY = (parentTop + parentBottom) * 0.5

    local distTop = math.abs(parentTop - scaledTop)
    local distBottom = math.abs(scaledBottom - parentBottom)
    local distCenter = math.abs(scaledCenterY - parentCenterY)

    if distBottom <= distTop and distBottom <= distCenter then
        return "BOTTOM", math.floor((scaledBottom - parentBottom) + 0.5)
    elseif distTop <= distCenter then
        return "TOP", math.floor((scaledTop - parentTop) + 0.5)
    else
        return "CENTER", math.floor((scaledCenterY - parentCenterY) + 0.5)
    end
end

local function SaveVerticalAnchor(frame, preferEditMode)
    local db = GetDB()
    if not db then return false end
    local vPoint, offsetY
    if preferEditMode then
        vPoint, offsetY = GetEditModeRaidAnchor()
    end
    if not vPoint and frame then
        vPoint, offsetY = ComputeFrameVerticalAnchor(frame)
    end
    if not vPoint or type(offsetY) ~= "number" then
        return false
    end
    db.anchorPoint = vPoint
    db.anchorOffsetY = offsetY
    return true
end

local function ResolveTargetVerticalAnchor()
    -- Priority 1: Blizzard's own active Edit Mode layout anchorInfo (exact user placement).
    local emPoint, emOffsetY = GetEditModeRaidAnchor()
    if emPoint and type(emOffsetY) == "number" then
        local db = GetDB()
        if db then
            db.anchorPoint = emPoint
            db.anchorOffsetY = emOffsetY
        end
        return emPoint, emOffsetY
    end

    -- Priority 2: Last saved BearMinimum vertical anchor (before Edit Mode finishes loading).
    local db = GetDB()
    if db and type(db.anchorPoint) == "string" and type(db.anchorOffsetY) == "number" then
        return db.anchorPoint, db.anchorOffsetY
    end

    -- Never force BOTTOM, 0 or TOP, 0 if no placement exists yet.
    return nil, nil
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

local function IsCenteredAnchor(frame, expectedPoint, expectedOffsetY)
    if not centered or not frame or not frame.GetPoint then return false end
    local point, relativeTo, relativePoint, offsetX, offsetY = frame:GetPoint(1)
    return point == expectedPoint
        and relativeTo == UIParent
        and relativePoint == expectedPoint
        and offsetX == 0
        and math.abs((tonumber(offsetY) or 0) - expectedOffsetY) < 1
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
    if not frame or InCombat() or IsEditModeOpen() then return false end

    local vPoint, offsetY = ResolveTargetVerticalAnchor()
    if not vPoint or type(offsetY) ~= "number" then
        -- No Edit Mode / saved placement available yet; leave Blizzard's anchor alone.
        return false
    end

    if not IsCenteredAnchor(frame, vPoint, offsetY) then
        CaptureNativePoints(frame)
    end

    frame:ClearAllPoints()
    frame:SetPoint(vPoint, UIParent, vPoint, 0, offsetY)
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

    -- Never fight the player while dragging or adjusting layouts in Edit Mode.
    if IsEditModeOpen() then
        return
    end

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
    if db.growFromCenter then
        local frame = _G.CompactRaidFrameContainer
        SaveVerticalAnchor(frame, true)
    end
    Engine:Refresh()
end

local function HideOption()
    if editModeOption then
        editModeOption:Hide()
    end
end

local function AnchorOption(dialog)
    if not editModeOption then return end
    local btnRef = dialog and dialog.Buttons and dialog.Buttons.RevertChangesButton
    if not btnRef or not UIParent then return end
    local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
    local bh = (btnRef:GetHeight() or 22) * 0.5
    if type(rx) == "number" and type(ry) == "number" then
        editModeOption:ClearAllPoints()
        editModeOption:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 12, ry + bh)
    end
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
    AnchorOption(dialog)
    return option
end

local function RefreshOption(dialog, systemFrame)
    if not IsEditModeOpen() or not dialog or not (dialog.IsShown and dialog:IsShown()) or not IsRaidSystem(systemFrame) then
        HideOption()
        return
    end

    local option = EnsureOption(dialog)
    if not option then return end
    AnchorOption(dialog)
    local db = GetDB()
    option.Button:SetChecked(db and db.growFromCenter == true or false)
    option:Show()
end

local function InstallHooks()
    local dialog = _G.EditModeSystemSettingsDialog
    local manager = _G.EditModeManagerFrame

    if hooksecurefunc then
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
                if not IsRaidSystem(systemFrame) or InCombat() then return end
                CaptureNativePoints(systemFrame)
                if IsEditModeOpen() then
                    SaveVerticalAnchor(systemFrame, false)
                end
                centered = false
                if not IsEditModeOpen() and IsRequested() then
                    ScheduleRefresh()
                end
            end)
            positionHookInstalled = true
        end

        if not saveHookInstalled and managerMixin and type(managerMixin.SaveLayouts) == "function" then
            hooksecurefunc(managerMixin, "SaveLayouts", function()
                SaveVerticalAnchor(_G.CompactRaidFrameContainer, true)
                centered = false
            end)
            saveHookInstalled = true
        end

        if not masterHookInstalled and type(_G.BM_SetEnabled) == "function" then
            hooksecurefunc("BM_SetEnabled", function()
                ScheduleRefresh()
            end)
            masterHookInstalled = true
        end
    end

    if not dialogScriptsInstalled and dialog and type(dialog.HookScript) == "function" then
        dialog:HookScript("OnHide", HideOption)
        dialog:HookScript("OnShow", function(self)
            if IsEditModeOpen() and self.attachedToSystem and IsRaidSystem(self.attachedToSystem) then
                RefreshOption(self, self.attachedToSystem)
            else
                HideOption()
            end
        end)
        dialog:HookScript("OnDragStop", function(self)
            if editModeOption and editModeOption:IsShown() then
                AnchorOption(self)
            end
        end)
        dialogScriptsInstalled = true
    end

    if not managerHideInstalled and manager and type(manager.HookScript) == "function" then
        manager:HookScript("OnHide", function()
            HideOption()
            if IsRequested() then
                ScheduleRefresh()
            end
        end)
        managerHideInstalled = true
    end

    if editModeHookInstalled and IsEditModeOpen() and dialog and dialog.IsShown and dialog:IsShown() and dialog.attachedToSystem then
        RefreshOption(dialog, dialog.attachedToSystem)
    else
        HideOption()
    end

    ScheduleRefresh()
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
    eventFrame:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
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
        if event == "EDIT_MODE_LAYOUTS_UPDATED" then
            centered = false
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
