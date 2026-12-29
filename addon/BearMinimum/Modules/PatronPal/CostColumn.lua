local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- PatronPal Cost Column 1.6.78 safe visible-cost rebuild.
-- This file avoids row refresh hooks, full frame-tree scans, all-order summary
-- recalculation, and Auction House refresh work. It attaches Patron Orders
-- controls and calculates costs only for currently visible rows through a small
-- deferred queue.

local COST_HEADER_WIDTH = 118
local BUY_BUTTON_WIDTH = 126
local BUY_BUTTON_HEIGHT = 20

local eventFrame
local ScheduleUpdate
local RequestVisibleRowCost
local BeginCostSettlement
local CostDataIsSettling
local registered = false
local updatePending = false
local followUpPending = false
local orderApiHooksInstalled = false
local directFrameHooks = setmetatable({}, { __mode = "k" })
local knownHeaders = setmetatable({}, { __mode = "k" })
local knownButtons = setmetatable({}, { __mode = "k" })
local modifiedBlizzardText = setmetatable({}, { __mode = "k" })
local hiddenBlizzardStatusText = setmetatable({}, { __mode = "k" })
local hiddenBlizzardStatusFrames = setmetatable({}, { __mode = "k" })
local disabledBlizzardStatusMouse = setmetatable({}, { __mode = "k" })
local knownRowCostTexts = setmetatable({}, { __mode = "k" })
local costCacheByOrder = setmetatable({}, { __mode = "k" })
local costCacheByKey = {}
local costQueue = {}
local queuedCostKeys = {}
local costQueueRunning = false

local HEADER_SCAN_DEPTH = 2
local ROW_SCAN_DEPTH = 2
local COST_CACHE_SECONDS = 45
local COST_QUEUE_DELAY = 0.045
local MAX_COST_QUEUE_SIZE = 14
local COST_SETTLE_SECONDS = 1.05
local costSettleUntil = 0
local costSettleGeneration = 0
local patronListWasVisible = false
local patronListIdentity = nil

local function IsShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function SafeRegister(frame, eventName)
    if frame and eventName and frame.RegisterEvent then
        pcall(frame.RegisterEvent, frame, eventName)
    end
end

local function EnumValueLooksLikeNpcOrderType(value)
    if value == nil then return false end
    local enum = Enum and Enum.CraftingOrderType
    if enum and enum.Npc ~= nil then
        if value == enum.Npc then return true end
        local enumNumber = tonumber(enum.Npc)
        local valueNumber = tonumber(value)
        if enumNumber and valueNumber and valueNumber == enumNumber then return true end
    end

    local text = tostring(value):lower()
    return text == "npc" or text == "patron" or text == "patronorders" or text == "patron_orders"
end

local function AddCandidate(list, page)
    if type(page) == "table" then
        list[#list + 1] = page
    end
end

local function DirectOrderPageCandidates()
    local list = {}
    local professions = _G and _G.ProfessionsFrame
    AddCandidate(list, professions and professions.OrdersPage)
    AddCandidate(list, professions and professions.CraftingOrdersPage)
    AddCandidate(list, professions and professions.CraftingOrderPage)
    AddCandidate(list, professions and professions.Orders)

    local orders = _G and _G.CraftingOrdersFrame
    AddCandidate(list, orders and orders.OrdersPage)
    AddCandidate(list, orders and orders.CraftingOrdersPage)
    AddCandidate(list, orders and orders.CraftingOrderPage)
    AddCandidate(list, orders)
    return list
end

local function PageBrowseFrame(page)
    if type(page) ~= "table" then return nil end
    return type(page.BrowseFrame) == "table" and page.BrowseFrame or page
end

local function PageOrderList(page)
    local browse = PageBrowseFrame(page)
    if type(browse) ~= "table" then return nil end
    if type(browse.OrderList) == "table" then return browse.OrderList, browse end
    if type(page.OrderList) == "table" then return page.OrderList, browse end
    return nil, browse
end

local function PageOrderType(page)
    if type(page) ~= "table" then return nil end
    local browse = PageBrowseFrame(page)
    local orderList = PageOrderList(page)
    return page.orderType
        or page.selectedOrderType
        or page.activeOrderType
        or page.currentOrderType
        or page.craftingOrderType
        or (type(browse) == "table" and (browse.orderType or browse.selectedOrderType or browse.activeOrderType or browse.currentOrderType or browse.craftingOrderType))
        or (type(orderList) == "table" and (orderList.orderType or orderList.selectedOrderType or orderList.activeOrderType or orderList.currentOrderType or orderList.craftingOrderType))
end

local function ExtractOrderFromElement(elementData)
    if type(elementData) ~= "table" then return nil end
    return elementData.order or elementData.orderInfo or elementData
end

local function OrderTypeFromOrder(order)
    if type(order) ~= "table" then return nil end
    return order.orderType
        or order.craftingOrderType
        or order.type
        or order.orderKind
        or order.orderCategory
end

local function ElementLooksLikePatronOrder(elementData)
    local order = ExtractOrderFromElement(elementData)
    return EnumValueLooksLikeNpcOrderType(OrderTypeFromOrder(order))
end

local function DataProviderLooksLikePatron(scrollBox)
    if not (scrollBox and scrollBox.GetDataProvider) then return false end
    local ok, provider = pcall(scrollBox.GetDataProvider, scrollBox)
    if not ok or type(provider) ~= "table" then return false end

    local checked = 0
    local function CheckElement(elementData)
        checked = checked + 1
        return ElementLooksLikePatronOrder(elementData)
    end

    if type(provider.GetSize) == "function" and type(provider.GetElementDataByIndex) == "function" then
        local size = tonumber(provider:GetSize() or 0) or 0
        local limit = math.min(size, 5)
        for index = 1, limit do
            local okElement, elementData = pcall(provider.GetElementDataByIndex, provider, index)
            if okElement and CheckElement(elementData) then return true end
        end
        return false
    end

    local enumerator = provider.Enumerate or provider.EnumerateEntireRange
    if type(enumerator) == "function" then
        local results = { pcall(enumerator, provider) }
        if results[1] and type(results[2]) == "function" then
            for _, elementData in results[2], results[3], results[4] do
                if CheckElement(elementData) then return true end
                if checked >= 5 then break end
            end
        end
    end

    return false
end

local function DirectHeader(orderList, browse)
    if type(orderList) ~= "table" then return nil end
    return orderList.HeaderContainer
        or orderList.Header
        or (type(browse) == "table" and (browse.HeaderContainer or browse.Header))
        or orderList
end

local function PatronOrdersListIsVisible(page, browse, orderList)
    if not (type(page) == "table" and type(browse) == "table" and type(orderList) == "table") then return false end
    if not (IsShown(orderList) or IsShown(browse) or IsShown(page)) then return false end
    if EnumValueLooksLikeNpcOrderType(PageOrderType(page)) then return true end
    return DataProviderLooksLikePatron(orderList.ScrollBox)
end

local function FindVisiblePatronOrdersList()
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local orderList, browse = PageOrderList(page)
        local scrollBox = orderList and orderList.ScrollBox
        if scrollBox and PatronOrdersListIsVisible(page, browse, orderList) then
            return scrollBox, DirectHeader(orderList, browse), page, browse, orderList
        end
    end
    return nil
end

local function ProfessionWindowVisible()
    return IsShown(_G and _G.ProfessionsFrame) or IsShown(_G and _G.CraftingOrdersFrame)
end

local function LowerText(value)
    return value and tostring(value):lower() or ""
end

local function TextLooksLikeReagent(text)
    local lower = LowerText(text)
    return lower:find("reagent", 1, true) ~= nil or lower:find("material", 1, true) ~= nil
end

local function TextLooksLikeReagentStatus(text)
    local lower = LowerText(text)
    return lower == "all" or lower == "some" or lower == "none"
end

local function ObjectTextObject(object)
    if not object then return nil end
    if object.GetText and object.SetText then return object end
    if object.Text and object.Text.GetText and object.Text.SetText then return object.Text end
    return nil
end

local function DirectHeaderAnchor(headerContainer)
    if type(headerContainer) ~= "table" then return nil end
    local keys = {
        "Reagents", "Reagent", "ReagentsHeader", "ReagentHeader",
        "RequiredReagents", "RequiredReagentsHeader", "Materials", "MaterialsHeader",
    }
    for _, key in ipairs(keys) do
        local frame = headerContainer[key]
        if frame then return frame end
    end
    return headerContainer.CPP_LastInertReagentHeaderAnchor
end

local function ObjectMatchesReagentHeader(object)
    if not object or object.CPP_InertCostHeader then return false end
    local textObject = ObjectTextObject(object)
    if textObject and TextLooksLikeReagent(textObject:GetText()) then return true end
    if object.GetRegions then
        local regions = { object:GetRegions() }
        for _, region in ipairs(regions) do
            if region and not region.CPP_InertCostHeader then
                local regionText = ObjectTextObject(region)
                if regionText and TextLooksLikeReagent(regionText:GetText()) then return true end
            end
        end
    end
    return false
end

local function FindReagentHeaderAnchor(headerContainer)
    if type(headerContainer) ~= "table" then return nil end
    local direct = DirectHeaderAnchor(headerContainer)
    if direct and ObjectMatchesReagentHeader(direct) then return direct end
    if headerContainer.CPP_LastInertReagentHeaderAnchor then return headerContainer.CPP_LastInertReagentHeaderAnchor end

    local function Walk(frame, depth)
        if not frame or depth > HEADER_SCAN_DEPTH then return nil end
        if ObjectMatchesReagentHeader(frame) then return frame end
        if frame.GetChildren then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                local found = Walk(child, depth + 1)
                if found then return found end
            end
        end
        return nil
    end

    return Walk(headerContainer, 0)
end

local function RetitleBlizzardReagentHeader(headerContainer)
    local anchor = FindReagentHeaderAnchor(headerContainer)
    if not anchor then return nil, false end
    headerContainer.CPP_LastInertReagentHeaderAnchor = anchor

    local textObject = ObjectTextObject(anchor)
    if not textObject and anchor.GetRegions then
        local regions = { anchor:GetRegions() }
        for _, region in ipairs(regions) do
            local regionText = ObjectTextObject(region)
            if regionText and TextLooksLikeReagent(regionText:GetText()) then
                textObject = regionText
                break
            end
        end
    end

    if textObject then
        if modifiedBlizzardText[textObject] == nil then
            modifiedBlizzardText[textObject] = textObject:GetText() or "Reagents"
        end
        textObject:SetText("Cost")
        return anchor, true
    end

    return anchor, false
end

local function DisableStatusMouseTree(object, depth, row)
    if not object or object == UIParent or object == row or depth > ROW_SCAN_DEPTH then return end
    if object.CPP_InertCostHeader then return end

    if object.EnableMouse then
        if disabledBlizzardStatusMouse[object] == nil then
            local wasEnabled = false
            if object.IsMouseEnabled then
                local ok, enabled = pcall(object.IsMouseEnabled, object)
                wasEnabled = ok and enabled == true or false
            end
            disabledBlizzardStatusMouse[object] = wasEnabled
        end
        object:EnableMouse(false)
    end

    if object.GetChildren then
        local children = { object:GetChildren() }
        for _, child in ipairs(children) do
            DisableStatusMouseTree(child, depth + 1, row)
        end
    end
end

local function HideStatusOwnerFrame(owner, row)
    if not owner or owner == UIParent or owner == row or owner.CPP_InertCostHeader then return end
    hiddenBlizzardStatusFrames[owner] = true
    if owner.Hide then owner:Hide() end
    DisableStatusMouseTree(owner, 0, row)
end

local function RestoreBlizzardReagentColumn()
    for object, wasEnabled in pairs(disabledBlizzardStatusMouse) do
        if object and object.EnableMouse then
            object:EnableMouse(wasEnabled and true or false)
        end
        disabledBlizzardStatusMouse[object] = nil
    end
    for object, originalText in pairs(modifiedBlizzardText) do
        if object and object.SetText then
            object:SetText(originalText or "Reagents")
        end
        modifiedBlizzardText[object] = nil
    end
    for object in pairs(hiddenBlizzardStatusText) do
        if object and object.Show then
            object:Show()
        end
        hiddenBlizzardStatusText[object] = nil
    end
    for object in pairs(hiddenBlizzardStatusFrames) do
        if object and object.Show then
            object:Show()
        end
        hiddenBlizzardStatusFrames[object] = nil
    end
end

local function EnsureInertRowCostText(row, anchor)
    if type(row) ~= "table" then return nil end
    if not row.CPP_InertCostText then
        local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text.CPP_InertCostHeader = true
        text:SetJustifyH("CENTER")
        if text.SetWordWrap then text:SetWordWrap(false) end
        row.CPP_InertCostText = text
        knownRowCostTexts[text] = true
    end

    local text = row.CPP_InertCostText
    text:ClearAllPoints()
    text:SetWidth(COST_HEADER_WIDTH)
    if not row.CPP_LastCostKey then
        text:SetText("—")
        if text.SetTextColor then text:SetTextColor(0.75, 0.75, 0.75) end
    end

    local relative = nil
    if type(anchor) == "table" and anchor ~= UIParent then
        if anchor.GetObjectType then
            relative = anchor
        elseif anchor.GetParent then
            relative = anchor:GetParent()
        end
    end

    if type(relative) == "table" and relative ~= row and relative ~= UIParent then
        text:SetPoint("CENTER", relative, "CENTER", 0, 0)
    else
        text:SetPoint("RIGHT", row, "RIGHT", -88, 0)
    end

    if row.GetFrameLevel and text.SetDrawLayer then text:SetDrawLayer("OVERLAY", 7) end
    text:Show()
    return text
end

local function HideStatusTextObject(object, row)
    if not object or object.CPP_InertCostHeader then return false end
    local textObject = ObjectTextObject(object)
    if textObject and TextLooksLikeReagentStatus(textObject:GetText()) then
        local statusText = textObject:GetText()
        row.CPP_LastBlizzardReagentStatus = LowerText(statusText)
        local owner = object ~= textObject and object or (textObject.GetParent and textObject:GetParent() or nil)
        EnsureInertRowCostText(row, owner or textObject)

        hiddenBlizzardStatusText[textObject] = true
        if textObject.Hide then textObject:Hide() end

        if object ~= textObject then
            HideStatusOwnerFrame(object, row)
        elseif textObject.GetParent then
            HideStatusOwnerFrame(textObject:GetParent(), row)
        end
        return true
    end
    return false
end

local function HideReagentStatusOnRow(row)
    if type(row) ~= "table" then return end

    local function Visit(frame, depth)
        if not frame or depth > ROW_SCAN_DEPTH then return end
        HideStatusTextObject(frame, row)
        if frame.GetRegions then
            local regions = { frame:GetRegions() }
            for _, region in ipairs(regions) do
                HideStatusTextObject(region, row)
            end
        end
        if frame.GetChildren then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                Visit(child, depth + 1)
            end
        end
    end

    Visit(row, 0)
    if not row.CPP_InertCostText then
        EnsureInertRowCostText(row, nil)
    end
    RequestVisibleRowCost(row)
end

local function ForEachVisibleOrderRow(scrollBox, callback)
    if type(scrollBox) ~= "table" or type(callback) ~= "function" then return end
    if type(scrollBox.ForEachFrame) == "function" then
        scrollBox:ForEachFrame(callback)
        return
    end
    if type(scrollBox.GetFrames) == "function" then
        local frames = { scrollBox:GetFrames() }
        for _, row in ipairs(frames) do
            if row and (not row.IsShown or row:IsShown()) then callback(row) end
        end
        return
    end
    if scrollBox.GetChildren then
        local children = { scrollBox:GetChildren() }
        for _, child in ipairs(children) do
            if child and (not child.IsShown or child:IsShown()) then callback(child) end
        end
    end
end

local function HideVisibleBlizzardReagentStatus(scrollBox)
    ForEachVisibleOrderRow(scrollBox, HideReagentStatusOnRow)
end

local function HideKnownControls()
    RestoreBlizzardReagentColumn()
    for text in pairs(knownRowCostTexts) do
        if text and text.Hide then pcall(text.Hide, text) end
    end
    for header in pairs(knownHeaders) do
        if header and header.Hide then pcall(header.Hide, header) end
    end
    for button in pairs(knownButtons) do
        if button and button.Hide then pcall(button.Hide, button) end
    end
end

local function SetFrameLevelAbove(child, parent, bonus)
    if child and parent and child.SetFrameLevel and parent.GetFrameLevel then
        child:SetFrameLevel((parent:GetFrameLevel() or 1) + (bonus or 10))
    end
end

local function EnsureCostHeader(headerContainer)
    if type(headerContainer) ~= "table" or not headerContainer.CreateFontString then return nil end
    local nativeAnchor, retitled = RetitleBlizzardReagentHeader(headerContainer)

    if not headerContainer.CPP_InertCostHeader then
        local label = headerContainer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label.CPP_InertCostHeader = true
        label:SetJustifyH("CENTER")
        label:SetText("Cost")
        label:SetWidth(COST_HEADER_WIDTH)
        if label.SetWordWrap then label:SetWordWrap(false) end
        headerContainer.CPP_InertCostHeader = label
        knownHeaders[label] = true
    end

    local label = headerContainer.CPP_InertCostHeader
    if retitled then
        label:Hide()
        return nativeAnchor
    end

    label:ClearAllPoints()
    local anchor = nativeAnchor or DirectHeaderAnchor(headerContainer)
    if anchor and anchor ~= headerContainer and anchor.GetObjectType then
        label:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    else
        label:SetPoint("RIGHT", headerContainer, "RIGHT", -92, 0)
    end
    if label.SetDrawLayer then label:SetDrawLayer("OVERLAY", 7) end
    label:SetText("Cost")
    label:Show()
    return label
end

local function CraftCacheBuyAvailable()
    return type(CCACHE_CapturePatronAuctionBuy) == "function"
end

local function ButtonParent(page, browse, orderList)
    -- Keep the PatronPal buy button owned by the visible Patron Orders page,
    -- not the whole Professions frame. Otherwise Blizzard tab changes can leave
    -- the button floating on Recipes/Specializations after the Orders page hides.
    if type(page) == "table" and page.SetParent and IsShown(page) then return page end
    if type(browse) == "table" and browse.SetParent and IsShown(browse) then return browse end
    if type(orderList) == "table" and orderList.SetParent and IsShown(orderList) then return orderList end
    return nil
end

local function EnsureBuyButton(page, headerContainer, browse, orderList)
    if type(page) ~= "table" or not headerContainer then return nil end
    local parent = ButtonParent(page, browse, orderList)
    if not parent then return nil end

    if not page.CPP_InertCraftCacheBuyButton then
        local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        button:SetSize(BUY_BUTTON_WIDTH, BUY_BUTTON_HEIGHT)
        button:SetText("CraftCache Buy")
        button:SetScript("OnClick", function()
            -- Capture the visible per-order reagent snapshots before Blizzard
            -- tracking refreshes the Patron rows, then rebuild the Auction Buy
            -- queue from every BearMinimum recipe that remains tracked.
            if type(CPP.StageCurrentPatronOrdersToCraftCacheBuy) == "function" then
                CPP.StageCurrentPatronOrdersToCraftCacheBuy()
            elseif type(CCACHE_CapturePatronAuctionBuy) == "function" then
                local captured = CCACHE_CapturePatronAuctionBuy() == true
                if type(CPP.TrackCurrentPatronOrderRecipes) == "function" then CPP.TrackCurrentPatronOrderRecipes() end
                if captured and CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
            end

            -- SetRecipeTracked refreshes Blizzard's Patron rows. Re-run the
            -- existing bounded attachment burst so the Cost column restores
            -- automatically instead of waiting for a manual tab change.
            if type(CPP_ScheduleUpdate) == "function" then CPP_ScheduleUpdate() end
        end)
        button:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("CraftCache Buy", 1, 0.82, 0)
            GameTooltip:AddLine("Tracks learned Patron recipes with Blizzard and stages their missing reagents in CraftCache Auction > Buy.", 1, 1, 1, true)
            GameTooltip:AddLine("Rows calculate visible cached costs only; no Auction House refresh is triggered.", 0.7, 0.9, 1, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        page.CPP_InertCraftCacheBuyButton = button
        knownButtons[button] = true
    end

    local button = page.CPP_InertCraftCacheBuyButton
    button:SetParent(parent)
    SetFrameLevelAbove(button, parent, 70)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMRIGHT", headerContainer, "TOPRIGHT", -48, 30)
    button:SetText("CraftCache Buy")
    if CraftCacheBuyAvailable() then
        button:Enable()
        button:SetAlpha(1)
    else
        button:Disable()
        button:SetAlpha(0.45)
    end
    button:Show()
    return button
end

local function OrderID(order)
    if type(order) ~= "table" then return nil end
    return order.orderID
        or order.orderId
        or order.orderGuid
        or order.orderGUID
        or order.craftingOrderID
        or order.craftingOrderId
end

local function GetOrderFromRow(row)
    if type(row) ~= "table" then return nil end
    if type(row.GetElementData) == "function" then
        local ok, data = pcall(row.GetElementData, row)
        if ok and data then
            return ExtractOrderFromElement(data)
        end
    end
    return row.order or row.orderInfo or row.option or row.data or row.elementData
end

local function OrderCostKey(order)
    if type(order) ~= "table" then return nil end
    local id = OrderID(order)
    if id then return "id:" .. tostring(id) end
    return tostring(order)
end

local function Now()
    return (GetTime and GetTime()) or 0
end

local function ResetCostWork()
    costCacheByOrder = setmetatable({}, { __mode = "k" })
    costCacheByKey = {}
    costQueue = {}
    queuedCostKeys = {}
    costQueueRunning = false
end

CostDataIsSettling = function()
    return Now() < (tonumber(costSettleUntil) or 0)
end

BeginCostSettlement = function()
    costSettleGeneration = costSettleGeneration + 1
    local generation = costSettleGeneration
    costSettleUntil = Now() + COST_SETTLE_SECONDS
    ResetCostWork()

    C_Timer.After(COST_SETTLE_SECONDS + 0.08, function()
        if generation ~= costSettleGeneration then return end
        if type(ScheduleUpdate) == "function" then ScheduleUpdate(0) end
    end)
end

function CPP.IsPatronOrderDataSettling()
    return CostDataIsSettling and CostDataIsSettling() or false
end

function CPP.GetPatronOrderDataSettleDelay()
    return math.max(0, (tonumber(costSettleUntil) or 0) - Now())
end

local function ApplyRowCostDisplay(row, display)
    if type(row) ~= "table" or type(display) ~= "table" then return end
    local text = row.CPP_InertCostText
    if not text then return end
    text:SetText(display.text or "—")
    if text.SetTextColor then
        text:SetTextColor(display.r or 0.75, display.g or 0.75, display.b or 0.75)
    end
end

local function FormatCostMoney(copper)
    copper = tonumber(copper or 0) or 0
    if copper <= 0 then return "--" end
    if type(CCACHE_FormatMoney) == "function" then
        local ok, text = pcall(CCACHE_FormatMoney, copper)
        if ok and text then return text end
    end
    return tostring(math.floor(copper))
end

local function CostDisplayFromModel(model)
    if type(model) ~= "table" then
        return { text = "?", r = 1, g = 1, b = 1 }
    end
    if model.recipeKnown == false then
        return { text = "Unlearned", r = 1, g = 0.15, b = 0.15 }
    end
    local stillNeeded = tonumber(model.totalStillNeeded or 0) or 0
    if stillNeeded <= 0 then
        return { text = "Ready", r = 0.25, g = 1, b = 0.25 }
    end
    local unknownNeed = tonumber(model.totalCostUnknownNeed or model.totalAuctionUnknownNeed or 0) or 0
    local knownCost = tonumber(model.totalKnownCost or model.totalAuctionCost or 0) or 0
    if unknownNeed > 0 then
        if knownCost > 0 then
            return { text = FormatCostMoney(knownCost) .. " + ?", r = 1, g = 0.82, b = 0 }
        end
        return { text = "?", r = 1, g = 0.82, b = 0 }
    end
    return { text = FormatCostMoney(knownCost), r = 1, g = 0.82, b = 0 }
end

local function CachedCostDisplay(order, key)
    if CostDataIsSettling and CostDataIsSettling() then return nil end
    if type(order) == "table" then
        local cached = costCacheByOrder[order]
        if cached and (Now() - (cached.time or 0)) <= COST_CACHE_SECONDS then return cached.display end
    end
    local byKey = key and costCacheByKey[key] or nil
    if byKey and (Now() - (byKey.time or 0)) <= COST_CACHE_SECONDS then return byKey.display end
    return nil
end

local function StoreCostDisplay(order, key, display)
    if CostDataIsSettling and CostDataIsSettling() then return end
    local entry = { display = display, time = Now() }
    if type(order) == "table" then costCacheByOrder[order] = entry end
    if key then costCacheByKey[key] = entry end
end

local function RowStillMatchesOrder(row, key)
    if type(row) ~= "table" or not key then return false end
    local order = GetOrderFromRow(row)
    return OrderCostKey(order) == key
end

local function BuildCostDisplay(order, status)
    if type(order) ~= "table" or type(CPP.BuildUnifiedReagentModel) ~= "function" then
        return { text = "—", r = 0.75, g = 0.75, b = 0.75 }
    end
    local ok, model = pcall(CPP.BuildUnifiedReagentModel, order, nil, status)
    if ok then return CostDisplayFromModel(model) end
    return { text = "?", r = 1, g = 0.15, b = 0.15 }
end

local ProcessCostQueue

local function StartCostQueue()
    if costQueueRunning then return end
    costQueueRunning = true
    C_Timer.After(COST_QUEUE_DELAY, ProcessCostQueue)
end

local function EnqueueCostRow(row, order, key, status)
    if not key or queuedCostKeys[key] then return end
    if #costQueue >= MAX_COST_QUEUE_SIZE then return end
    queuedCostKeys[key] = true
    costQueue[#costQueue + 1] = { row = row, order = order, key = key, status = status }
    StartCostQueue()
end

ProcessCostQueue = function()
    local job = table.remove(costQueue, 1)
    if not job then
        costQueueRunning = false
        return
    end

    queuedCostKeys[job.key] = nil
    if CostDataIsSettling and CostDataIsSettling() then
        if RowStillMatchesOrder(job.row, job.key) then
            ApplyRowCostDisplay(job.row, { text = "…", r = 0.75, g = 0.75, b = 0.75 })
        end
    else
        local display = BuildCostDisplay(job.order, job.status)
        StoreCostDisplay(job.order, job.key, display)
        if RowStillMatchesOrder(job.row, job.key) then ApplyRowCostDisplay(job.row, display) end
    end

    if #costQueue > 0 then
        C_Timer.After(COST_QUEUE_DELAY, ProcessCostQueue)
    else
        costQueueRunning = false
    end
end

RequestVisibleRowCost = function(row)
    if type(row) ~= "table" or not row.CPP_InertCostText then return end
    local order = GetOrderFromRow(row)
    local key = OrderCostKey(order)
    if not key then
        ApplyRowCostDisplay(row, { text = "—", r = 0.75, g = 0.75, b = 0.75 })
        return
    end

    row.CPP_LastCostKey = key
    if CostDataIsSettling and CostDataIsSettling() then
        ApplyRowCostDisplay(row, { text = "…", r = 0.75, g = 0.75, b = 0.75 })
        return
    end

    local cached = CachedCostDisplay(order, key)
    if cached then
        ApplyRowCostDisplay(row, cached)
        return
    end

    ApplyRowCostDisplay(row, { text = "…", r = 0.75, g = 0.75, b = 0.75 })
    EnqueueCostRow(row, order, key, row.CPP_LastBlizzardReagentStatus)
end

local function AddOrderInfo(orderInfos, seen, order)
    if type(order) ~= "table" then return end
    local id = OrderID(order)
    local key = id and ("id:" .. tostring(id)) or order
    if seen[key] then return end
    seen[key] = true
    orderInfos[#orderInfos + 1] = { order = order }
end

local function EnumerateDataProvider(scrollBox, orderInfos, seen)
    if not (scrollBox and scrollBox.GetDataProvider) then return end
    local ok, provider = pcall(scrollBox.GetDataProvider, scrollBox)
    if not ok or type(provider) ~= "table" then return end

    if type(provider.EnumerateEntireRange) == "function" then
        for _, elementData in provider:EnumerateEntireRange() do
            AddOrderInfo(orderInfos, seen, ExtractOrderFromElement(elementData))
        end
        return
    end

    if type(provider.Enumerate) == "function" then
        for _, elementData in provider:Enumerate() do
            AddOrderInfo(orderInfos, seen, ExtractOrderFromElement(elementData))
        end
        return
    end

    if type(provider.GetSize) == "function" and type(provider.GetElementDataByIndex) == "function" then
        local size = tonumber(provider:GetSize() or 0) or 0
        for index = 1, size do
            AddOrderInfo(orderInfos, seen, ExtractOrderFromElement(provider:GetElementDataByIndex(index)))
        end
    end
end

function CPP.GetCurrentPatronOrderInfos()
    local orderInfos, seen = {}, {}
    local scrollBox = FindVisiblePatronOrdersList()
    if not scrollBox then return orderInfos end
    EnumerateDataProvider(scrollBox, orderInfos, seen)
    return orderInfos
end

function CPP.IsCurrentPatronOrderListVisible()
    return FindVisiblePatronOrdersList() ~= nil
end

local function SafeHookScript(frame, scriptType, callback)
    if type(frame) ~= "table" or type(callback) ~= "function" or not frame.HookScript then return end
    if frame.HasScript then
        local ok, hasScript = pcall(frame.HasScript, frame, scriptType)
        if ok and hasScript ~= true then return end
    end
    pcall(frame.HookScript, frame, scriptType, callback)
end

local function HookDirectFrame(frame)
    if type(frame) ~= "table" or directFrameHooks[frame] then return end
    directFrameHooks[frame] = true
    SafeHookScript(frame, "OnShow", function() CPP_ScheduleUpdate() end)
    SafeHookScript(frame, "OnHide", function() ScheduleUpdate(0.02) end)
end

local function HookKnownDirectFrames()
    HookDirectFrame(_G and _G.ProfessionsFrame)
    HookDirectFrame(_G and _G.CraftingOrdersFrame)
    for _, page in ipairs(DirectOrderPageCandidates()) do
        HookDirectFrame(page)
        local orderList, browse = PageOrderList(page)
        HookDirectFrame(browse)
        HookDirectFrame(orderList)
    end
end

local function HookOrderApiMethod(api, methodName)
    if type(api) ~= "table" or type(methodName) ~= "string" then return end
    if type(api[methodName]) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    pcall(hooksecurefunc, api, methodName, function()
        if ProfessionWindowVisible() then
            if type(BeginCostSettlement) == "function" then BeginCostSettlement() end
            CPP_ScheduleUpdate()
        end
    end)
end

local function InstallOrderApiHooks()
    if orderApiHooksInstalled then return end
    local api = _G and _G.C_CraftingOrders
    if type(api) ~= "table" then return end
    orderApiHooksInstalled = true
    HookOrderApiMethod(api, "OpenCrafterOrders")
    HookOrderApiMethod(api, "RequestCrafterOrders")
end

local function RefreshInertCostColumn()
    updatePending = false
    HookKnownDirectFrames()

    if CPP_IsEnabled and not CPP_IsEnabled() then
        HideKnownControls()
        return
    end

    local scrollBox, header, page, browse, orderList = FindVisiblePatronOrdersList()
    if not (header and page) then
        patronListWasVisible = false
        patronListIdentity = nil
        HideKnownControls()
        return
    end

    if not patronListWasVisible or patronListIdentity ~= scrollBox then
        patronListWasVisible = true
        patronListIdentity = scrollBox
        if type(BeginCostSettlement) == "function" then BeginCostSettlement() end
    end

    EnsureCostHeader(header)
    HideVisibleBlizzardReagentStatus(scrollBox)
    EnsureBuyButton(page, header, browse, orderList)
end

ScheduleUpdate = function(delay)
    if updatePending then return end
    updatePending = true
    local wait = tonumber(delay or 0.08) or 0.08
    C_Timer.After(wait, RefreshInertCostColumn)
end

local function ScheduleAttachBurst()
    if followUpPending then return end
    followUpPending = true
    ScheduleUpdate(0.03)
    C_Timer.After(0.25, ScheduleUpdate)
    C_Timer.After(0.70, ScheduleUpdate)
    C_Timer.After(1.25, function()
        followUpPending = false
        ScheduleUpdate(0)
    end)
end

function CPP_ScheduleUpdate()
    if ProfessionWindowVisible() then
        ScheduleAttachBurst()
    else
        ScheduleUpdate(0.08)
    end
end

function CPP_ForceCostColumnRefreshAfterInventory()
    -- CraftCache calls this during Auction House refresh/search paths. Do not
    -- wake PatronPal from AH activity; only refresh if the Patron Orders list
    -- itself is already visible. Inventory changes invalidate the displayed
    -- cost immediately, but do not restart the profession-switch settle delay.
    if not FindVisiblePatronOrdersList() then return end
    ResetCostWork()
    ScheduleAttachBurst()
end

function CPP_StartCostColumn()
    if CPP_DB then CPP_DB() end
    if registered then
        CPP_ScheduleUpdate()
        return
    end
    registered = true

    eventFrame = CreateFrame("Frame")
    SafeRegister(eventFrame, "PLAYER_LOGIN")
    SafeRegister(eventFrame, "ADDON_LOADED")
    SafeRegister(eventFrame, "TRADE_SKILL_SHOW")
    SafeRegister(eventFrame, "TRADE_SKILL_CLOSE")
    SafeRegister(eventFrame, "PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
    SafeRegister(eventFrame, "PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
    SafeRegister(eventFrame, "CRAFTINGORDERS_SHOW_CUSTOMER")
    SafeRegister(eventFrame, "CRAFTINGORDERS_HIDE_CUSTOMER")
    SafeRegister(eventFrame, "CRAFTINGORDERS_SHOW_CRAFTER")
    SafeRegister(eventFrame, "CRAFTINGORDERS_HIDE_CRAFTER")
    SafeRegister(eventFrame, "CRAFTINGORDERS_CRAFTER_ORDERS_RELEASED")
    SafeRegister(eventFrame, "CRAFTINGORDERS_CRAFTER_ORDER_UPDATED")
    SafeRegister(eventFrame, "CRAFTINGORDERS_CRAFTER_FULFILLED_ORDER_RESPONSE")

    InstallOrderApiHooks()
    HookKnownDirectFrames()

    eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
        if eventName == "ADDON_LOADED"
            and addonName ~= "Blizzard_Professions"
            and addonName ~= "Blizzard_ProfessionsTemplates" then
            return
        end

        if eventName == "TRADE_SKILL_CLOSE"
            or eventName == "CRAFTINGORDERS_HIDE_CUSTOMER"
            or eventName == "CRAFTINGORDERS_HIDE_CRAFTER"
            or eventName == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
            ScheduleUpdate(0.02)
            return
        end

        InstallOrderApiHooks()
        HookKnownDirectFrames()

        if eventName == "PLAYER_LOGIN" or ProfessionWindowVisible() then
            ScheduleAttachBurst()
        end
    end)

    ScheduleUpdate(0.08)
end
