-- Assisted Combat Viewer Edit Mode refinements.
-- Honors Blizzard's global Edit Mode snap/grid settings without registering the
-- BearMinimum-owned viewer as a Blizzard Edit Mode system, and enlarges the
-- display-only hotkey text. No casting or protected-action behavior is added.

BearMinimum = BearMinimum or {}

local Engine = BearMinimum.AssistedCombatViewer
if type(Engine) ~= "table" then return end

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local PANEL_NAME = "BearMinimumAssistedCombatViewerEditSettings"
local KEYBIND_FONT_SIZE = 24

local openSettingsWrapped = false

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatViewer", action, fields)
    end
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.assistedCombatViewer = root.assistedCombatViewer or {}
    return root.assistedCombatViewer
end

local function IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" then
        local ok, active = pcall(manager.IsEditModeActive, manager)
        if ok then return active == true end
    end
    if manager.editModeActive ~= nil then return manager.editModeActive == true end
    return type(manager.IsShown) == "function" and manager:IsShown() or false
end

local function IsBlizzardSnapEnabled()
    if not IsEditModeOpen() then return false end

    local manager = _G.EditModeManagerFrame
    if not manager then return false end

    if type(manager.snapEnabled) == "boolean" then
        return manager.snapEnabled
    end

    local settings = Enum and Enum.EditModeAccountSetting
    if settings and settings.EnableSnap and type(manager.GetAccountSettingValueBool) == "function" then
        local ok, enabled = pcall(manager.GetAccountSettingValueBool, manager, settings.EnableSnap)
        if ok then return enabled == true end
    end

    return false
end

local function GetBlizzardGridSpacing()
    local manager = _G.EditModeManagerFrame
    local settings = Enum and Enum.EditModeAccountSetting
    if manager and settings and settings.GridSpacing and type(manager.GetAccountSettingValue) == "function" then
        local ok, spacing = pcall(manager.GetAccountSettingValue, manager, settings.GridSpacing)
        spacing = ok and tonumber(spacing) or nil
        if spacing and spacing > 0 then return spacing end
    end

    -- Fail closed rather than inventing a BearMinimum grid size. Snapping simply
    -- stays inactive if Blizzard's current grid spacing cannot be read safely.
    return nil
end

local function RoundToGrid(value, spacing)
    if value >= 0 then
        return math.floor((value / spacing) + 0.5) * spacing
    end
    return math.ceil((value / spacing) - 0.5) * spacing
end

local function SaveCenteredPersistentAnchor(target, prefix, scaledX, scaledY, saveScale)
    local db = GetDB()
    if not db then return end

    db[prefix .. "Saved"] = true
    db[prefix .. "Point"] = "CENTER"
    db[prefix .. "X"] = scaledX
    db[prefix .. "Y"] = scaledY

    if saveScale then
        local scale = tonumber(target:GetScale()) or 1
        if scale < 0.50 then scale = 0.50 end
        if scale > 2.00 then scale = 2.00 end
        db.scale = scale
    end
end

local function SnapTargetToBlizzardGrid(target, prefix, saveScale)
    if not target or not UIParent or not IsBlizzardSnapEnabled() then return false end

    local spacing = GetBlizzardGridSpacing()
    if not spacing then return false end

    local centerX, centerY = target:GetCenter()
    local parentWidth = UIParent:GetWidth()
    local parentHeight = UIParent:GetHeight()
    if type(centerX) ~= "number" or type(centerY) ~= "number"
        or type(parentWidth) ~= "number" or type(parentHeight) ~= "number"
        or parentWidth <= 0 or parentHeight <= 0 then
        return false
    end

    local scale = tonumber(target:GetScale()) or 1
    if scale <= 0 then scale = 1 end

    -- stores coordinates in the target's effective scale. Use the same
    -- representation, with the grid centered on UIParent like Blizzard Edit Mode.
    local offsetX = (centerX * scale) - (parentWidth / 2)
    local offsetY = (centerY * scale) - (parentHeight / 2)
    local snappedX = RoundToGrid(offsetX, spacing)
    local snappedY = RoundToGrid(offsetY, spacing)

    target:ClearAllPoints()
    target:SetPoint("CENTER", UIParent, "CENTER", snappedX / scale, snappedY / scale)
    SaveCenteredPersistentAnchor(target, prefix, snappedX, snappedY, saveScale)

    DiagnosticEvent("POSITION_SNAPPED", {
        target = prefix == "persistViewer" and "viewer" or "settingsPanel",
        gridSpacing = spacing,
        x = snappedX,
        y = snappedY,
    })
    return true
end

local function ApplyLargerKeybind()
    local viewer = _G[VIEWER_NAME]
    if not viewer or not viewer.keybind then return false end

    if viewer.keybind.SetFont and STANDARD_TEXT_FONT then
        viewer.keybind:SetFont(STANDARD_TEXT_FONT, KEYBIND_FONT_SIZE, "OUTLINE")
    end
    return true
end

local function WrapDragStop(target, marker, prefix, saveScale)
    if not target or target[marker] == true
        or type(target.GetScript) ~= "function" or type(target.SetScript) ~= "function" then
        return
    end

    local original = target:GetScript("OnDragStop")
    target:SetScript("OnDragStop", function(self, ...)
        if original then original(self, ...) end
        SnapTargetToBlizzardGrid(self, prefix, saveScale)
    end)
    target[marker] = true
end

local function EnsureViewerIntegration()
    local viewer = _G[VIEWER_NAME]
    if not viewer then return false end

    ApplyLargerKeybind()
    WrapDragStop(viewer, "_tt063SnapWrapped", "persistViewer", true)
    return true
end

local function EnsurePanelIntegration()
    local panel = _G[PANEL_NAME]
    if not panel then return false end

    WrapDragStop(panel, "_tt063SnapWrapped", "persistPanel", false)
    return true
end

local function EnsureAll()
    EnsureViewerIntegration()
    EnsurePanelIntegration()
end

local function WrapOpenSettings()
    if openSettingsWrapped or type(Engine.OpenEditSettings) ~= "function" then return end

    local original = Engine.OpenEditSettings
    Engine.OpenEditSettings = function(self, ...)
        original(self, ...)
        EnsureViewerIntegration()
        EnsurePanelIntegration()
    end
    openSettingsWrapped = true
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("UI_SCALE_CHANGED")
eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
eventFrame:SetScript("OnEvent", function()
    WrapOpenSettings()
    C_Timer.After(0, EnsureAll)
    C_Timer.After(0.50, EnsureAll)
end)

WrapOpenSettings()
C_Timer.After(0, EnsureAll)
