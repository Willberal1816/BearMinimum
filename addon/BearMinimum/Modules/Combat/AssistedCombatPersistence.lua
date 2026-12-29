-- persist Assisted Combat viewer/Edit Mode geometry across reload and world transitions.
-- This layer is rebuilt from verified 1.6.3 and does not change recommendation,
-- visibility, keybind, styling, or non-casting behavior.

BearMinimum = BearMinimum or {}

local Engine = BearMinimum.AssistedCombatViewer
if type(Engine) ~= "table" then return end

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local PANEL_NAME = "BearMinimumAssistedCombatViewerEditSettings"
local MIN_SCALE = 0.50
local MAX_SCALE = 2.00

local openSettingsWrapped = false

local function Clamp(value, minimum, maximum)
    value = tonumber(value) or minimum
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.assistedCombatViewer = root.assistedCombatViewer or {}
    return root.assistedCombatViewer
end

-- Save in the parent frame's scale and choose a stable screen-relative anchor.
-- This avoids replaying transient Edit Mode drag anchors and avoids scale-dependent
-- drift when the viewer itself is resized.
local function SaveSmartPosition(target, prefix, saveScale)
    local db = GetDB()
    if not target or not db or not UIParent then return false end

    local parent = target:GetParent() or UIParent
    if parent ~= UIParent then parent = UIParent end

    local scale = tonumber(target:GetScale()) or 1
    if scale <= 0 then scale = 1 end

    local left = target:GetLeft()
    local right = target:GetRight()
    local top = target:GetTop()
    local bottom = target:GetBottom()
    local parentWidth = parent:GetWidth()
    local parentHeight = parent:GetHeight()

    if type(left) ~= "number" or type(right) ~= "number"
        or type(top) ~= "number" or type(bottom) ~= "number"
        or type(parentWidth) ~= "number" or type(parentHeight) ~= "number"
        or parentWidth <= 0 or parentHeight <= 0 then
        return false
    end

    left = left * scale
    right = right * scale
    top = top * scale
    bottom = bottom * scale

    local x, y, point
    local horizontalCenterDistance = math.abs(((left + right) / 2) - (parentWidth / 2))

    if left < (parentWidth - right) and left < horizontalCenterDistance then
        x = left
        point = "LEFT"
    elseif (parentWidth - right) < horizontalCenterDistance then
        x = right - parentWidth
        point = "RIGHT"
    else
        x = ((left + right) / 2) - (parentWidth / 2)
        point = ""
    end

    local verticalCenterDistance = math.abs(((bottom + top) / 2) - (parentHeight / 2))
    if bottom < (parentHeight - top) and bottom < verticalCenterDistance then
        y = bottom
        point = "BOTTOM" .. point
    elseif (parentHeight - top) < verticalCenterDistance then
        y = top - parentHeight
        point = "TOP" .. point
    else
        y = ((bottom + top) / 2) - (parentHeight / 2)
    end

    if point == "" then point = "CENTER" end

    db[prefix .. "Saved"] = true
    db[prefix .. "Point"] = point
    db[prefix .. "X"] = x
    db[prefix .. "Y"] = y

    if saveScale then
        db.scale = Clamp(scale, MIN_SCALE, MAX_SCALE)
    end

    -- Re-anchor immediately to the stable representation without visually moving it.
    target:ClearAllPoints()
    target:SetPoint(point, parent, point, x / scale, y / scale)
    return true
end

local function RestoreSmartPosition(target, prefix, restoreScale)
    local db = GetDB()
    if not target or not db or db[prefix .. "Saved"] ~= true or not UIParent then return false end

    local point = db[prefix .. "Point"]
    local x = tonumber(db[prefix .. "X"])
    local y = tonumber(db[prefix .. "Y"])
    if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then
        return false
    end

    if restoreScale then
        target:SetScale(Clamp(db.scale or 1, MIN_SCALE, MAX_SCALE))
    end

    local scale = tonumber(target:GetScale()) or 1
    if scale <= 0 then scale = 1 end

    target:ClearAllPoints()
    target:SetPoint(point, UIParent, point, x / scale, y / scale)
    return true
end

local function SaveViewer()
    local viewer = _G[VIEWER_NAME]
    if viewer then SaveSmartPosition(viewer, "persistViewer", true) end
end

local function RestoreViewer()
    local viewer = _G[VIEWER_NAME]
    if viewer then RestoreSmartPosition(viewer, "persistViewer", true) end
end

local function SavePanel()
    local panel = _G[PANEL_NAME]
    if panel then SaveSmartPosition(panel, "persistPanel", false) end
end

local function RestorePanel()
    local panel = _G[PANEL_NAME]
    if panel then RestoreSmartPosition(panel, "persistPanel", false) end
end

local function WrapDragStop(target, marker, saver)
    if not target or target[marker] == true or type(target.GetScript) ~= "function" or type(target.SetScript) ~= "function" then
        return
    end

    local original = target:GetScript("OnDragStop")
    target:SetScript("OnDragStop", function(self, ...)
        if original then original(self, ...) end
        saver()
    end)
    target[marker] = true
end

local function EnsureViewerIntegration(restore)
    local viewer = _G[VIEWER_NAME]
    if not viewer then return false end

    WrapDragStop(viewer, "_tt062PersistenceWrapped", SaveViewer)
    if restore then RestoreViewer() end
    return true
end

local function EnsurePanelIntegration(restore)
    local panel = _G[PANEL_NAME]
    if not panel then return false end

    WrapDragStop(panel, "_tt062PersistenceWrapped", SavePanel)
    if restore then RestorePanel() end
    return true
end

local function WrapOpenSettings()
    if openSettingsWrapped or type(Engine.OpenEditSettings) ~= "function" then return end

    local original = Engine.OpenEditSettings
    Engine.OpenEditSettings = function(self, ...)
        original(self, ...)
        EnsureViewerIntegration(false)
        -- The verified routine intentionally positions a newly-created
        -- panel beside the viewer. Only override that default after the user has
        -- actually moved and saved the panel once.
        EnsurePanelIntegration(true)
    end
    openSettingsWrapped = true
end

local function InstallAndRestore()
    WrapOpenSettings()
    EnsureViewerIntegration(true)
    EnsurePanelIntegration(true)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT")

eventFrame:SetScript("OnEvent", function(_, event)
    WrapOpenSettings()

    if event == "PLAYER_LOGOUT" then
        SaveViewer()
        SavePanel()
        return
    end

    -- Core creates the always-on viewer during PLAYER_LOGIN. Defer one frame so
    -- this correction never depends on event-handler registration order.
    C_Timer.After(0, InstallAndRestore)
    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(0.50, InstallAndRestore)
    end
end)

WrapOpenSettings()
