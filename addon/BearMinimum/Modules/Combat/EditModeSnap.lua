-- Edit Mode magnetism and visible alignment guides for the full HUD mover.
-- The mover remains BearMinimum-owned and is never registered as a Blizzard Edit Mode
-- system. Blizzard magnetism decides snap targets; BearMinimum-owned red guide textures
-- make those targets visible during drag without touching protected Blizzard frames.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Snap = Runtime.TT080EditModeSnap or {}
Runtime.TT080EditModeSnap = Snap

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local hookedMover
local engineHookInstalled = false
local guideFrame
local verticalGuides = {}
local horizontalGuides = {}
local previewActive = false
local MAX_GUIDES_PER_AXIS = 4

local SafeCall = BM_SafeCall

local function NumberCall(fn, ...)
    local value = SafeCall(fn, ...)
    return tonumber(value)
end

local function IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" and SafeCall(manager.IsEditModeActive, manager) == true then return true end
    if manager.editModeActive == true then return true end
    return type(manager.IsShown) == "function" and SafeCall(manager.IsShown, manager) == true or false
end

local function IsSnapEnabled()
    local manager = _G.EditModeManagerFrame
    return manager and type(manager.IsSnapEnabled) == "function" and SafeCall(manager.IsSnapEnabled, manager) == true or false
end

local function RelativeEffectiveScale(frame)
    local frameScale = frame and type(frame.GetEffectiveScale) == "function" and NumberCall(frame.GetEffectiveScale, frame) or 1
    local parentScale = UIParent and type(UIParent.GetEffectiveScale) == "function" and NumberCall(UIParent.GetEffectiveScale, UIParent) or 1
    if not frameScale or frameScale <= 0 then frameScale = 1 end
    if not parentScale or parentScale <= 0 then parentScale = 1 end
    return frameScale / parentScale
end

local function ScaledSides(frame)
    if not frame or type(frame.GetRect) ~= "function" then return nil end
    local left, bottom, width, height = SafeCall(frame.GetRect, frame)
    if type(left) ~= "number" or type(bottom) ~= "number" or type(width) ~= "number" or type(height) ~= "number" then return nil end
    local scale = RelativeEffectiveScale(frame)
    return left * scale, (left + width) * scale, bottom * scale, (bottom + height) * scale
end

local function PointCoordinates(frame, point)
    point = tostring(point or "CENTER")
    local left, right, bottom, top
    if frame and type(frame.GetScaledSelectionSides) == "function" then
        left, right, bottom, top = frame:GetScaledSelectionSides()
    elseif frame == UIParent or (frame and type(frame.GetRect) == "function") then
        left, right, bottom, top = ScaledSides(frame)
    end
    if type(left) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" or type(top) ~= "number" then return nil end
    local x = point:find("LEFT", 1, true) and left or point:find("RIGHT", 1, true) and right or (left + right) / 2
    local y = point:find("TOP", 1, true) and top or point:find("BOTTOM", 1, true) and bottom or (bottom + top) / 2
    return x, y
end

local function ShiftViewer(viewer, deltaX, deltaY)
    if not viewer or not UIParent then return false end
    local vx, vy = SafeCall(viewer.GetCenter, viewer)
    local ux, uy = SafeCall(UIParent.GetCenter, UIParent)
    if type(vx) ~= "number" or type(vy) ~= "number" or type(ux) ~= "number" or type(uy) ~= "number" then return false end
    local scale = NumberCall(viewer.GetScale, viewer) or 1
    if scale <= 0 then scale = 1 end
    local nextX, nextY = vx + (tonumber(deltaX) or 0), vy + (tonumber(deltaY) or 0)
    local offsetX, offsetY = (nextX - ux) / scale, (nextY - uy) / scale
    viewer:ClearAllPoints()
    viewer:SetPoint("CENTER", UIParent, "CENTER", offsetX, offsetY)
    local root = BM_DB and BM_DB()
    if root then
        root.assistedCombatViewer = root.assistedCombatViewer or {}
        local db = root.assistedCombatViewer
        db.point, db.relativePoint, db.x, db.y, db.centerAnchorV2 = "CENTER", "CENTER", offsetX, offsetY, true
        db.persistViewerSaved, db.persistViewerPoint = true, "CENTER"
        db.persistViewerX, db.persistViewerY, db.scale = offsetX * scale, offsetY * scale, scale
    end
    return true
end

local function InstallGeometrySurface(mover, viewer)
    if not mover or mover.bearMinimumMagnetismGeometryInstalled then return end
    mover.bearMinimumMagnetismGeometryInstalled = true

    mover.HasValidSelectionRect = function(self) return ScaledSides(self) ~= nil end
    mover.GetScaledSelectionSides = function(self) return ScaledSides(self) end
    mover.GetScaledSelectionCenter = function(self)
        local left, right, bottom, top = ScaledSides(self)
        if not left then return nil end
        return (left + right) / 2, (bottom + top) / 2
    end
    mover.IsToTheLeftOfFrame = function(self, other)
        local _, myRight = self:GetScaledSelectionSides()
        local otherLeft = other and type(other.GetScaledSelectionSides) == "function" and select(1, other:GetScaledSelectionSides()) or nil
        return type(myRight) == "number" and type(otherLeft) == "number" and myRight < otherLeft
    end
    mover.IsToTheRightOfFrame = function(self, other)
        local myLeft = select(1, self:GetScaledSelectionSides())
        local otherRight
        if other and type(other.GetScaledSelectionSides) == "function" then local _, right = other:GetScaledSelectionSides(); otherRight = right end
        return type(myLeft) == "number" and type(otherRight) == "number" and myLeft > otherRight
    end
    mover.IsAboveFrame = function(self, other)
        local _, _, myBottom = self:GetScaledSelectionSides()
        local otherTop
        if other and type(other.GetScaledSelectionSides) == "function" then local _, _, _, top = other:GetScaledSelectionSides(); otherTop = top end
        return type(myBottom) == "number" and type(otherTop) == "number" and myBottom > otherTop
    end
    mover.IsBelowFrame = function(self, other)
        local _, _, _, myTop = self:GetScaledSelectionSides()
        local otherBottom
        if other and type(other.GetScaledSelectionSides) == "function" then local _, _, bottom = other:GetScaledSelectionSides(); otherBottom = bottom end
        return type(myTop) == "number" and type(otherBottom) == "number" and myTop < otherBottom
    end
    mover.IsVerticallyAlignedWithFrame = function(self, other)
        local _, _, myBottom, myTop = self:GetScaledSelectionSides()
        local otherBottom, otherTop
        if other and type(other.GetScaledSelectionSides) == "function" then local _, _, bottom, top = other:GetScaledSelectionSides(); otherBottom, otherTop = bottom, top end
        return type(myBottom) == "number" and type(myTop) == "number" and type(otherBottom) == "number" and type(otherTop) == "number"
            and myTop >= otherBottom and myBottom <= otherTop
    end
    mover.IsHorizontallyAlignedWithFrame = function(self, other)
        local myLeft, myRight = self:GetScaledSelectionSides()
        local otherLeft, otherRight
        if other and type(other.GetScaledSelectionSides) == "function" then otherLeft, otherRight = other:GetScaledSelectionSides() end
        return type(myLeft) == "number" and type(myRight) == "number" and type(otherLeft) == "number" and type(otherRight) == "number"
            and myRight >= otherLeft and myLeft <= otherRight
    end
    mover.IsFrameAnchoredToMe = function(self, other, depth)
        if not other or type(other.GetNumPoints) ~= "function" or type(other.GetPoint) ~= "function" then return false end
        depth = tonumber(depth) or 0
        if depth >= 8 then return false end
        local count = NumberCall(other.GetNumPoints, other) or 0
        for index = 1, count do
            local _, relativeTo = SafeCall(other.GetPoint, other, index)
            if relativeTo == self then return true end
            if relativeTo and relativeTo ~= UIParent and self:IsFrameAnchoredToMe(relativeTo, depth + 1) then return true end
        end
        return false
    end
    mover.GetFrameMagneticEligibility = function(self, other)
        if other == self or self:IsFrameAnchoredToMe(other) then return nil end
        if not other or type(other.HasValidSelectionRect) ~= "function" or SafeCall(other.HasValidSelectionRect, other) ~= true then return nil end
        local horizontal = self:IsVerticallyAlignedWithFrame(other) and (self:IsToTheLeftOfFrame(other) or self:IsToTheRightOfFrame(other))
        local vertical = self:IsHorizontallyAlignedWithFrame(other) and (self:IsAboveFrame(other) or self:IsBelowFrame(other))
        return horizontal, vertical
    end
    mover.SnapToFrame = function(self, info)
        if type(info) ~= "table" or not info.frame then return end
        local sourceX, sourceY = PointCoordinates(self, info.point)
        local targetX, targetY = PointCoordinates(info.frame, info.relativePoint)
        if type(sourceX) ~= "number" or type(sourceY) ~= "number" or type(targetX) ~= "number" or type(targetY) ~= "number" then return end
        local offset = tonumber(info.offset) or 0
        local deltaX, deltaY = 0, 0
        if info.isCornerSnap then
            deltaX, deltaY = (targetX + offset) - sourceX, (targetY + offset) - sourceY
        elseif info.isHorizontal then
            deltaX = (targetX + offset) - sourceX
        else
            deltaY = (targetY + offset) - sourceY
        end
        ShiftViewer(viewer, deltaX, deltaY)
    end
end

local function EnsureGuideFrame()
    if guideFrame then return guideFrame end
    guideFrame = CreateFrame("Frame", nil, UIParent)
    guideFrame:SetAllPoints(UIParent)
    guideFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    guideFrame:SetFrameLevel(1000)
    guideFrame:EnableMouse(false)
    guideFrame:Hide()
    return guideFrame
end

local function AcquireGuide(list, index)
    local frame = EnsureGuideFrame()
    if not list[index] then
        local texture = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        texture:SetColorTexture(1.0, 0.08, 0.08, 0.95)
        list[index] = texture
    end
    return list[index]
end

local function ClearExplicitPreview()
    for _, texture in ipairs(verticalGuides) do texture:Hide() end
    for _, texture in ipairs(horizontalGuides) do texture:Hide() end
    if guideFrame then guideFrame:Hide() end
    previewActive = false
end

local function ShowVerticalGuide(index, x)
    if type(x) ~= "number" or index > MAX_GUIDES_PER_AXIS then return false end
    local texture = AcquireGuide(verticalGuides, index)
    texture:ClearAllPoints()
    texture:SetWidth(2)
    texture:SetPoint("TOP", UIParent, "TOPLEFT", x, 0)
    texture:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x, 0)
    texture:Show()
    return true
end

local function ShowHorizontalGuide(index, y)
    if type(y) ~= "number" or index > MAX_GUIDES_PER_AXIS then return false end
    local texture = AcquireGuide(horizontalGuides, index)
    texture:ClearAllPoints()
    texture:SetHeight(2)
    texture:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, y)
    texture:SetPoint("RIGHT", UIParent, "BOTTOMRIGHT", 0, y)
    texture:Show()
    return true
end

local function GetMagneticInfos(mover)
    local magnetism = _G.EditModeMagnetismManager
    if type(magnetism) ~= "table" or type(magnetism.GetMagneticFrameInfos) ~= "function" then return nil end
    if type(magnetism.UpdateTopLevelParentPoints) == "function" then SafeCall(magnetism.UpdateTopLevelParentPoints, magnetism) end
    return SafeCall(magnetism.GetMagneticFrameInfos, magnetism, mover)
end

local function RefreshExplicitPreview(mover)
    ClearExplicitPreview()
    if not IsEditModeOpen() or not IsSnapEnabled() then return end
    local infos = GetMagneticInfos(mover)
    if type(infos) ~= "table" or #infos == 0 then return end
    local verticalIndex, horizontalIndex = 0, 0
    local seenX, seenY = {}, {}
    for _, info in ipairs(infos) do
        if type(info) == "table" and info.frame then
            local targetX, targetY = PointCoordinates(info.frame, info.relativePoint)
            local offset = tonumber(info.offset) or 0
            if info.isCornerSnap then
                targetX, targetY = targetX and targetX + offset or nil, targetY and targetY + offset or nil
                local xKey, yKey = targetX and math.floor(targetX + 0.5), targetY and math.floor(targetY + 0.5)
                if xKey and not seenX[xKey] and verticalIndex < MAX_GUIDES_PER_AXIS then verticalIndex = verticalIndex + 1; seenX[xKey] = true; ShowVerticalGuide(verticalIndex, targetX) end
                if yKey and not seenY[yKey] and horizontalIndex < MAX_GUIDES_PER_AXIS then horizontalIndex = horizontalIndex + 1; seenY[yKey] = true; ShowHorizontalGuide(horizontalIndex, targetY) end
            elseif info.isHorizontal then
                targetX = targetX and targetX + offset or nil
                local key = targetX and math.floor(targetX + 0.5)
                if key and not seenX[key] and verticalIndex < MAX_GUIDES_PER_AXIS then verticalIndex = verticalIndex + 1; seenX[key] = true; ShowVerticalGuide(verticalIndex, targetX) end
            else
                targetY = targetY and targetY + offset or nil
                local key = targetY and math.floor(targetY + 0.5)
                if key and not seenY[key] and horizontalIndex < MAX_GUIDES_PER_AXIS then horizontalIndex = horizontalIndex + 1; seenY[key] = true; ShowHorizontalGuide(horizontalIndex, targetY) end
            end
        end
    end
    previewActive = verticalIndex > 0 or horizontalIndex > 0
    if previewActive then EnsureGuideFrame():Show() end
end

local function BeginSnapPreview(mover)
    if not IsEditModeOpen() then return end
    local viewer = _G[VIEWER_NAME]
    if not viewer then return end
    InstallGeometrySurface(mover, viewer)
    mover.bearMinimumExplicitSnapDragging = true
    local manager = _G.EditModeManagerFrame
    if manager and type(manager.SetSnapPreviewFrame) == "function" then SafeCall(manager.SetSnapPreviewFrame, manager, mover) end
    RefreshExplicitPreview(mover)
end

local function FinishSnap(mover)
    mover.bearMinimumExplicitSnapDragging = false
    ClearExplicitPreview()
    local manager = _G.EditModeManagerFrame
    if manager and type(manager.ClearSnapPreviewFrame) == "function" then SafeCall(manager.ClearSnapPreviewFrame, manager) end
    if not IsEditModeOpen() or not IsSnapEnabled() then return end
    local viewer = _G[VIEWER_NAME]
    if not viewer then return end
    InstallGeometrySurface(mover, viewer)
    local magnetism = _G.EditModeMagnetismManager
    if type(magnetism) == "table" and type(magnetism.ApplyMagnetism) == "function" then SafeCall(magnetism.ApplyMagnetism, magnetism, mover) end
end

local function EnsureMoverHook()
    local viewer = _G[VIEWER_NAME]
    local mover = viewer and viewer.bearMinimumHUDMoverV2
    if not mover or mover == hookedMover then return mover ~= nil end
    hookedMover = mover
    InstallGeometrySurface(mover, viewer)
    mover:HookScript("OnDragStart", function(self) BeginSnapPreview(self) end)
    mover:HookScript("OnUpdate", function(self) if self.bearMinimumExplicitSnapDragging == true then RefreshExplicitPreview(self) end end)
    mover:HookScript("OnDragStop", function(self) FinishSnap(self) end)
    mover:HookScript("OnHide", function(self)
        self.bearMinimumExplicitSnapDragging = false
        ClearExplicitPreview()
        local manager = _G.EditModeManagerFrame
        if manager and type(manager.ClearSnapPreviewFrame) == "function" then SafeCall(manager.ClearSnapPreviewFrame, manager) end
    end)
    return true
end

local function InstallEngineHook()
    if engineHookInstalled or type(hooksecurefunc) ~= "function" then return end
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) ~= "table" or type(native.Refresh) ~= "function" then return end
    engineHookInstalled = true
    hooksecurefunc(native, "Refresh", function() C_Timer.After(0, EnsureMoverHook) end)
end

function Snap:Refresh() InstallEngineHook(); EnsureMoverHook() end
function Snap:GetDiagnosticState()
    return {
        blizzardSnapPreview = true,
        blizzardMagnetism = true,
        explicitPreviewRendering = true,
        previewRenderedExplicitly = true,
        previewTemplate = "BearMinimumRedGuideTextures",
        honorsSnapToElements = true,
        fullHUDMover = true,
        customSystemRegistration = false,
        moverHooked = hookedMover ~= nil,
        previewActive = previewActive,
        idlePolling = false,
    }
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED", "ADDON_LOADED" }) do eventFrame:RegisterEvent(event) end
eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PLAYER_ENTERING_WORLD" and not (arg1 or arg2) then return end
    if event == "ADDON_LOADED" and arg1 ~= "BearMinimum" and arg1 ~= "Blizzard_EditMode" then return end
    InstallEngineHook(); C_Timer.After(0, EnsureMoverHook)
end)
C_Timer.After(0, function() InstallEngineHook(); EnsureMoverHook() end)
