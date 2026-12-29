-- sole Manage Resources visual organizer.
-- Membership stays in AssistedCombatHUDResourceVisibility. This file owns only the
-- resource-management presentation: visual icon grids, drag reorder, and drop target.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local UI = Runtime.TT080ResourceManagerUI or {}
Runtime.TT080ResourceManagerUI = UI

local WINDOW_NAME = "BearMinimumAssistedCombatResourceManager"
local ICON, GAP = 42, 6
local UNTRACKED_COLUMNS, TRACKED_COLUMNS = 14, 4
local LANE_LABELS = { offensive = "Cooldowns", defensive = "Defensives", utility = "Utility" }
local LANES = { "offensive", "defensive", "utility" }
local frame
local cells, headers = {}, {}
local dragKey, dragLane

local function Manager() return Runtime.AssistedCombatHUDResourceVisibility end

local function Tooltip(cell)
    if not GameTooltip or not cell.resource then return end
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:SetText(cell.resource.name or cell.resource.key, 1, 1, 1)
    if cell.resource.automatic then
        GameTooltip:AddLine("Equipped on-use trinket � tracked automatically", 0.65, 0.85, 1, true)
    elseif cell.mode == "untracked" then
        GameTooltip:AddLine("Left-click to track", 0.7, 0.9, 0.7, true)
    else
        GameTooltip:AddLine("Drag to reorder � Right-click to untrack", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end

local function Cell(index)
    if cells[index] then return cells[index] end
    local cell = CreateFrame("Button", nil, frame.content, "BackdropTemplate")
    cell:SetSize(ICON, ICON)
    cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cell:RegisterForDrag("LeftButton")
    cell:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    cell:SetBackdropColor(0.04, 0.04, 0.04, 0.80)
    cell:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, -2)
    cell.icon:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2)
    cell.badge = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cell.badge:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2)
    cell:SetScript("OnEnter", function(self)
        if dragKey and dragLane and self.mode == "tracked" and self.lane == dragLane and self.resource and self.resource.key ~= dragKey then
            local manager = Manager()
            if manager and manager:MoveBefore(dragKey, self.resource.key) then UI:Refresh() end
        end
        Tooltip(self)
    end)
    cell:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    cell:SetScript("OnClick", function(self, button)
        local manager, resource = Manager(), self.resource
        if not manager or not resource then return end
        if self.mode == "untracked" and button == "LeftButton" then
            if manager:Track(resource.key) then UI:Refresh() end
        elseif self.mode == "tracked" and button == "RightButton" and not resource.automatic then
            if manager:Untrack(resource.key) then UI:Refresh() end
        end
    end)
    cell:SetScript("OnDragStart", function(self)
        if self.mode ~= "tracked" or not self.resource or self.resource.automatic then return end
        dragKey, dragLane = self.resource.key, self.lane
        self:SetAlpha(0.45)
    end)
    cell:SetScript("OnDragStop", function(self)
        dragKey, dragLane = nil, nil
        self:SetAlpha(1)
        UI:Refresh()
    end)
    cells[index] = cell
    return cell
end

local function Header(index, text, x, y, width)
    local h = headers[index]
    if not h then h = frame.content:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); headers[index] = h end
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", frame.content, "TOPLEFT", x, -y)
    h:SetWidth(width)
    h:SetJustifyH("CENTER")
    h:SetText(text)
    h:Show()
end

local function ReceiveCursor()
    if type(GetCursorInfo) ~= "function" then return end
    local kind, itemID = GetCursorInfo()
    local manager = Manager()
    if manager and (kind == "item" or kind == "toy") and tonumber(itemID) and manager:AddCustomItem(tonumber(itemID)) then
        if type(ClearCursor) == "function" then ClearCursor() end
        UI:Refresh()
    end
end

local function EnsureFrame()
    if frame then return frame end
    frame = CreateFrame("Frame", WINDOW_NAME, UIParent, "BackdropTemplate")
    frame:SetSize(760, 650)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 } })
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -18)
    title:SetText("Manage Resources")
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    local drop = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    drop:SetPoint("TOPLEFT", frame, "TOPLEFT", 28, -48)
    drop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -48)
    drop:SetHeight(52)
    drop:EnableMouse(true)
    drop:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    drop:SetBackdropColor(0.10, 0.10, 0.10, 0.78)
    drop:SetBackdropBorderColor(0.75, 0.25, 0.15, 1)
    local dropTitle = drop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dropTitle:SetPoint("CENTER", drop, "CENTER", 0, 7)
    dropTitle:SetText("CUSTOM ITEM / TOY DROP AREA")
    local dropHelp = drop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    dropHelp:SetPoint("CENTER", drop, "CENTER", 0, -10)
    dropHelp:SetText("Drag an item from your bags or a toy here")
    drop:SetScript("OnReceiveDrag", ReceiveCursor)
    drop:SetScript("OnMouseUp", ReceiveCursor)

    local help = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    help:SetPoint("TOPLEFT", frame, "TOPLEFT", 30, -108)
    help:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -30, -108)
    help:SetJustifyH("CENTER")
    help:SetText("UNTRACKED: left-click to track. Tracked: drag to reorder; right-click to untrack.")

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 28, -132)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -44, 26)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(680, 1)
    scroll:SetScrollChild(content)
    frame.content = content
    frame:Hide()
    return frame
end

local function PlaceGrid(resources, mode, lane, x, y, columns, cellIndex)
    for i, resource in ipairs(resources or {}) do
        local cell = Cell(cellIndex)
        local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
        cell:ClearAllPoints()
        cell:SetPoint("TOPLEFT", frame.content, "TOPLEFT", x + col * (ICON + GAP), -(y + row * (ICON + GAP)))
        cell.resource, cell.mode, cell.lane = resource, mode, lane
        cell.icon:SetTexture(resource.icon)
        cell.badge:SetText(resource.automatic and "A" or "")
        cell:SetAlpha(1)
        cell:Show()
        cellIndex = cellIndex + 1
    end
    local rows = #(resources or {}) > 0 and math.ceil(#resources / columns) or 0
    return y + rows * (ICON + GAP), cellIndex
end

function UI:Refresh()
    EnsureFrame()
    local manager = Manager()
    if not manager or type(manager.GetManagedResources) ~= "function" then return end
    local state = manager:GetManagedResources()
    local y, cellIndex, headerIndex = 0, 1, 1
    Header(headerIndex, "UNTRACKED", 0, y, 680); headerIndex = headerIndex + 1
    y = y + 27
    y, cellIndex = PlaceGrid(state.untracked, "untracked", nil, 2, y, UNTRACKED_COLUMNS, cellIndex)
    if #(state.untracked or {}) == 0 then y = y + 22 end
    y = y + 22
    local columnX, columnWidth = { 0, 230, 460 }, 210
    for index, lane in ipairs(LANES) do Header(headerIndex, LANE_LABELS[lane], columnX[index], y, columnWidth); headerIndex = headerIndex + 1 end
    y = y + 30
    local maxBottom = y
    for index, lane in ipairs(LANES) do
        local bottom
        bottom, cellIndex = PlaceGrid(state[lane], "tracked", lane, columnX[index] + 8, y, TRACKED_COLUMNS, cellIndex)
        maxBottom = math.max(maxBottom, bottom)
    end
    y = maxBottom + 12
    for i = cellIndex, #cells do cells[i]:Hide() end
    for i = headerIndex, #headers do headers[i]:Hide() end
    frame.content:SetHeight(math.max(y, 1))
end

function UI:Open() EnsureFrame(); self:Refresh(); frame:Show() end
function UI:IsShown() return frame ~= nil and frame:IsShown() end
function UI:GetDiagnosticState()
    return { visualIconGrid = true, soleManagerUIOwner = true, untrackedIconGrid = true, trackedThreeColumnGrid = true,
        dragReorder = true, rightClickUntrack = true, customDropArea = true }
end
