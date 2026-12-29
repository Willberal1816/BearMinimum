-- persistent, World Map-only personal markers.
-- Independent UIParent-owned presentation; never enter Blizzard's pin/provider lifecycle.
local root, addButton, capture, lastGeometry, placementMap
local pins, iconButtons = {}, {}
local selectedIcon = 1
local ICON_COUNT = 8
local MAX_PER_MAP = 200
local MARKER_SIZE = 20
local Sync

local function Safe()
    return not (InCombatLockdown and InCombatLockdown())
        and (not BM_IsEnabled or BM_IsEnabled())
end

local function Accessible(v)
    return not (issecretvalue and issecretvalue(v))
        and not (canaccessvalue and not canaccessvalue(v))
end

local function Finite(v)
    return Accessible(v) and type(v) == "number" and v == v and math.abs(v) ~= math.huge
end

local function ReadGeometry()
    if not Safe() or not WorldMapFrame then return nil end
    local ok, id, l, b, w, h, vs, zoom, cw, ch, sx, sy, us, ul, ub = pcall(function()
        local map = WorldMapFrame
        local visible = map:IsVisible()
        if not Accessible(visible) or visible ~= true then return end
        local viewport, canvas = map:GetCanvasContainer(), map:GetCanvas()
        local left, bottom, width, height = viewport:GetRect()
        local canvasWidth, canvasHeight = canvas:GetSize()
        return map:GetMapID(), left, bottom, width, height, viewport:GetEffectiveScale(),
            map:GetCanvasScale(), canvasWidth, canvasHeight, viewport:GetHorizontalScroll(),
            viewport:GetVerticalScroll(), UIParent:GetEffectiveScale(), UIParent:GetLeft(), UIParent:GetBottom()
    end)
    if not ok then return nil end
    local values = {id, l, b, w, h, vs, zoom, cw, ch, sx, sy, us, ul, ub}
    for i = 1, 14 do if not Finite(values[i]) then return nil end end
    if id <= 0 or id ~= math.floor(id) or w <= 0 or h <= 0 or vs <= 0
        or zoom <= 0 or cw <= 0 or ch <= 0 or us <= 0 then return nil end
    local g = { map = id, left = l * vs / us - ul, bottom = b * vs / us - ub,
        width = w * vs / us, height = h * vs / us, scale = vs * zoom / us,
        canvasWidth = cw, canvasHeight = ch, scrollX = sx, scrollY = sy,
        uiScale = us, uiLeft = ul, uiBottom = ub }
    if g.width < 120 or g.height < 40 then return nil end
    return g
end

local function SameGeometry(a, b)
    if not a or not b then return false end
    for key, value in pairs(a) do if b[key] ~= value then return false end end
    return true
end

local function Markers(mapID, create)
    local db = BM_DB and BM_DB()
    if type(db) ~= "table" then return nil end
    if db.personalMapMarkers == nil and create then db.personalMapMarkers = {} end
    local store = db.personalMapMarkers
    if type(store) ~= "table" then return nil end
    if store[mapID] == nil and create then store[mapID] = {} end
    return type(store[mapID]) == "table" and store[mapID] or nil
end

local function ValidPoint(p)
    return type(p) == "table" and Finite(p.x) and Finite(p.y)
        and p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1
end

local function MarkerIcon(icon)
    if Finite(icon) and icon == math.floor(icon) and icon >= 1 and icon <= ICON_COUNT then
        return icon
    end
    return 1
end

local function IconTexture(icon)
    return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. MarkerIcon(icon) .. ".blp"
end

local function Project(p, g)
    if not ValidPoint(p) then return nil end
    local x = (p.x * g.canvasWidth - g.scrollX) * g.scale
    local y = g.height - (p.y * g.canvasHeight - g.scrollY) * g.scale
    local edge = MARKER_SIZE / 2
    if x < edge or y < edge or x > g.width - edge or y > g.height - edge then return nil end
    return g.left + x, g.bottom + y
end

local function CursorPoint(g)
    local ok, x, y = pcall(GetCursorPosition)
    if not ok or not Finite(x) or not Finite(y) then return nil end
    x = x / g.uiScale - g.uiLeft - g.left
    y = y / g.uiScale - g.uiBottom - g.bottom
    local edge = MARKER_SIZE / 2
    if x < edge or y < edge or x > g.width - edge or y > g.height - edge then return nil end
    local point = {x = (x / g.scale + g.scrollX) / g.canvasWidth,
        y = ((g.height - y) / g.scale + g.scrollY) / g.canvasHeight}
    return ValidPoint(point) and point or nil
end

local function Record(action, mapID, count)
    local provider = BearMinimum and BearMinimum.EnhancedDiagnostics
    if provider and type(provider.Event) == "function" then
        provider:Event("PersonalMapMarkers", action, {mapID = mapID, count = count})
    end
end

local function HideAll()
    placementMap, lastGeometry = nil, nil
    if capture then capture:Hide() end
    if root then root:Hide() end
end

local function RemovePin(button, mouseButton)
    if mouseButton ~= "RightButton" or placementMap or not Safe() then return end
    local g = ReadGeometry()
    if not g or g.map ~= button.mapID then return end
    local list = Markers(g.map, false)
    if not list or list[button.index] ~= button.point then return end
    table.remove(list, button.index)
    Record("REMOVED", g.map, #list)
    Sync(true)
end

local function Build()
    if root then return end
    root = CreateFrame("Frame", nil, UIParent)
    root:SetAllPoints(UIParent)
    root:SetFrameStrata("DIALOG")
    root:SetFrameLevel(80)
    root:EnableMouse(false)
    root:Hide()

    capture = CreateFrame("Button", nil, root)
    capture:SetFrameLevel(83)
    capture:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    capture:EnableMouse(true)
    capture:Hide()
    capture:SetScript("OnClick", function(_, button)
        local g = ReadGeometry()
        if button == "RightButton" or not g or placementMap ~= g.map then
            placementMap = nil
            Sync(true)
            return
        end
        if button ~= "LeftButton" then return end
        local point = CursorPoint(g)
        if not point then return end
        local list = Markers(g.map, true)
        if list and #list < MAX_PER_MAP then
            point.icon = selectedIcon
            list[#list + 1] = point
            Record("PLACED", g.map, #list)
        end
        -- Remain in placement mode until the user cancels or the map context ends.
        Sync(true)
    end)

    addButton = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
    addButton:SetSize(110, 22)
    addButton:SetFrameLevel(84)
    addButton:SetText("Add Marker")
    addButton:RegisterForClicks("LeftButtonUp")
    addButton:SetScript("OnClick", function()
        local g = ReadGeometry()
        if not g then HideAll(); return end
        if placementMap then placementMap = nil else placementMap = g.map end
        Sync(true)
    end)

    for icon = 1, ICON_COUNT do
        local button = CreateFrame("Button", nil, root)
        button:SetSize(22, 22)
        button:SetFrameLevel(84)
        button:SetNormalTexture(IconTexture(icon))
        button.markerIcon = icon
        button:RegisterForClicks("LeftButtonUp")
        button:Hide()
        button:SetScript("OnClick", function(self)
            local g = ReadGeometry()
            if not g or placementMap ~= g.map then return end
            selectedIcon = self.markerIcon
            Sync(true)
        end)
        iconButtons[icon] = button
    end
end

local function Pin(index)
    if pins[index] then return pins[index] end
    local button = CreateFrame("Button", nil, root)
    button:SetSize(MARKER_SIZE, MARKER_SIZE)
    button:SetFrameLevel(82)
    button:SetNormalTexture(IconTexture(1))
    button:RegisterForClicks("RightButtonUp")
    button:SetScript("OnClick", RemovePin)
    pins[index] = button
    return button
end

Sync = function(force)
    local g = ReadGeometry()
    if not g then HideAll(); return end
    if not force and SameGeometry(g, lastGeometry) then return end
    Build()
    if placementMap ~= g.map then placementMap = nil end
    lastGeometry = g
    addButton:ClearAllPoints()
    addButton:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", g.left + 6, g.bottom + g.height - 6)
    addButton:SetText(placementMap and "Cancel Marker" or "Add Marker")
    capture:ClearAllPoints()
    capture:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", g.left, g.bottom)
    capture:SetSize(g.width, g.height)
    capture:SetShown(placementMap ~= nil)
    -- Place a compact palette beside the toggle when space allows, or wrap
    -- beneath it on a narrow map. Only show the palette during placement.
    local beside = g.width >= 320
    local columns = beside and ICON_COUNT or math.max(1, math.floor((g.width - 12) / 24))
    for icon, button in ipairs(iconButtons) do
        local index = icon - 1
        local left = g.left + (beside and 122 or 6) + (index % columns) * 24
        local top = g.bottom + g.height - (beside and 6 or 30) - math.floor(index / columns) * 24
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        button:SetAlpha(icon == selectedIcon and 1 or 0.55)
        button:SetShown(placementMap ~= nil and top - 22 >= g.bottom)
    end
    local list, used = Markers(g.map, false), 0
    for index = 1, math.min(list and #list or 0, MAX_PER_MAP) do
        local point = list[index]
        local x, y = Project(point, g)
        if x then
            used = used + 1
            local button = Pin(used)
            button.mapID, button.index, button.point = g.map, index, point
            button:SetNormalTexture(IconTexture(point.icon))
            button:ClearAllPoints()
            button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            button:Show()
        end
    end
    for index = used + 1, #pins do
        local button = pins[index]
        button.mapID, button.index, button.point = nil, nil, nil
        button:Hide()
    end
    root:Show()
end

local observer = CreateFrame("Frame", nil, UIParent)
local markerTicker = nil
local function MapOpen()
    return WorldMapFrame and WorldMapFrame:IsShown()
end
local function StartMarkerTicker()
    if markerTicker or not MapOpen() or not (C_Timer and type(C_Timer.NewTicker) == "function") then return end
    markerTicker = C_Timer.NewTicker(0.25, function()
        if Safe() and MapOpen() then Sync(false)
        else
            if markerTicker then markerTicker:Cancel(); markerTicker = nil end
            if not MapOpen() then HideAll() end
        end
    end)
end
local function StopMarkerTicker()
    if markerTicker then markerTicker:Cancel(); markerTicker = nil end
end
local mapHooked = false
local function HookMap()
    if mapHooked or not (WorldMapFrame and type(WorldMapFrame.HookScript) == "function") then return end
    mapHooked = true
    WorldMapFrame:HookScript("OnShow", function()
        if Safe() then
            StartMarkerTicker()
            Sync(true)
        end
    end)
    WorldMapFrame:HookScript("OnHide", function()
        StopMarkerTicker()
        HideAll()
    end)
end
observer:RegisterEvent("PLAYER_REGEN_DISABLED")
observer:RegisterEvent("PLAYER_REGEN_ENABLED")
observer:RegisterEvent("PLAYER_ENTERING_WORLD")
observer:SetScript("OnEvent", function(_, event)
    HookMap()
    if event == "PLAYER_REGEN_DISABLED" then
        StopMarkerTicker()
        HideAll()
    elseif Safe() and MapOpen() then
        StartMarkerTicker()
        Sync(true)
    end
end)
if Safe() then StartMarkerTicker() end
