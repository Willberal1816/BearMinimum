local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-159 12.1.0.2.26 corrected stationary two-click crafting-order queue.
-- Patron/NPC behavior remains cost-gated exactly as before. Personal, Guild,
-- and Public orders use concrete Blizzard order data and Blizzard's own
-- pre-claim transaction/Create readiness before claiming. Public concrete
-- orders are evaluated highest-commission first. Public bucket rows are never
-- claimed because they do not contain an order ID. No cursor movement,
-- synthetic input, protected-button clicks, popup clicks, or concentration
-- automation. Posted recraft orders use Blizzard's own recraft transaction and
-- RecraftOrder action after the same Blizzard-owned readiness gates pass.

local BUTTON_WIDTH = 126
local BUTTON_HEIGHT = 20
local BUTTON_GAP = 2
local STACK_RIGHT_X = -90
local STACK_TOP_Y = -27
local PUBLIC_REMAINING_VERTICAL_GAP = 2
local FULFILL_RETRY_DELAY = 0.10
local FULFILL_MAX_ATTEMPTS = 30

local stationaryBuyButton
local stationaryFastButton
local queueOrderID
local queueClaimPendingOrderID
local fastCreateAttempted = {}
local fastCreatePendingOrderID
local autoFulfillAttempted = {}
local autoFulfillPendingOrderID
local autoFulfillView
local autoFulfillCheckSerial = 0
local fulfillResponseOrderID
local refreshSerial = 0
local suppressedLegacyButtons = setmetatable({}, { __mode = "k" })

local Refresh
local TryAutoFulfill

local function FrameShown(frame)
    if not (frame and type(frame.IsShown) == "function") then return false end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function FrameVisible(frame)
    if not frame then return false end
    if type(frame.IsVisible) == "function" then
        local ok, visible = pcall(frame.IsVisible, frame)
        if ok then return visible == true end
    end
    return FrameShown(frame)
end

local function ButtonEnabled(button)
    if not (button and type(button.IsEnabled) == "function") then return false end
    local ok, enabled = pcall(button.IsEnabled, button)
    return ok and enabled == true
end

local function ButtonReady(button)
    if not (button and type(button.IsShown) == "function" and type(button.IsEnabled) == "function") then return false end
    local okShown, shown = pcall(button.IsShown, button)
    local okEnabled, enabled = pcall(button.IsEnabled, button)
    return okShown and shown == true and okEnabled and enabled == true
end

local function OrderID(order)
    return type(order) == "table" and (order.orderID or order.orderId) or nil
end

local function SameOrderID(left, right)
    return left ~= nil and right ~= nil and left == right
end

local function ResultOk(result)
    return Enum and Enum.CraftingOrderResult and result == Enum.CraftingOrderResult.Ok
end

local function SupportedFastOrderType(orderType)
    local types = Enum and Enum.CraftingOrderType
    if not types then return false end
    return orderType == types.Npc
        or orderType == types.Personal
        or orderType == types.Guild
        or orderType == types.Public
end

local function IsNpcOrder(order)
    local types = Enum and Enum.CraftingOrderType
    return type(order) == "table" and types and order.orderType == types.Npc
end

local function IsPublicOrder(order)
    local types = Enum and Enum.CraftingOrderType
    return type(order) == "table" and types and order.orderType == types.Public
end

local function PageOrderType(page)
    if type(page) ~= "table" then return nil end
    local browse = type(page.BrowseFrame) == "table" and page.BrowseFrame or nil
    return page.orderType
        or page.selectedOrderType
        or page.activeOrderType
        or (browse and (browse.orderType or browse.selectedOrderType or browse.activeOrderType))
end

local function PageIsPublic(page)
    local types = Enum and Enum.CraftingOrderType
    return types and PageOrderType(page) == types.Public
end

local function IsFastCreatedOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderState
        and SupportedFastOrderType(order.orderType)
        and order.orderState == Enum.CraftingOrderState.Created
        and OrderID(order) ~= nil
end

local function IsFastClaimedOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderState
        and SupportedFastOrderType(order.orderType)
        and order.orderState == Enum.CraftingOrderState.Claimed
        and OrderID(order) ~= nil
end

local function IsFastClaimedCraftableOrder(order)
    return IsFastClaimedOrder(order) and order.isFulfillable ~= true
end

local function IsFastFulfillableOrder(order)
    return IsFastClaimedOrder(order) and order.isFulfillable == true
end

local function RecipeLearned(order)
    if type(order) ~= "table" or not order.spellID then return false end
    local api = _G and _G.C_TradeSkillUI
    if not (api and type(api.GetRecipeInfo) == "function") then return false end
    local ok, info = pcall(api.GetRecipeInfo, order.spellID)
    return ok and type(info) == "table" and info.learned == true
end

local function CustomerIsPlayer(order)
    if type(order) ~= "table" or not order.customerGuid or type(UnitGUID) ~= "function" then return false end
    local ok, playerGuid = pcall(UnitGUID, "player")
    return ok and playerGuid ~= nil and order.customerGuid == playerGuid
end

local function AllReagentsProvided(order)
    local reagentTypes = Enum and Enum.CraftingOrderReagentsType
    return type(order) == "table" and reagentTypes and order.reagentState == reagentTypes.All
end

local function IsNonNpcStaticCandidate(order)
    return IsFastCreatedOrder(order)
        and not IsNpcOrder(order)
        and RecipeLearned(order)
        and not CustomerIsPlayer(order)
end

local function PrintFailure(text)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if diagnostics and type(diagnostics.Event) == "function" then
        pcall(diagnostics.Event, diagnostics, "patron_fast_craft", "failure", { detail = tostring(text) })
    end
end

local function DirectOrderPageCandidates()
    local list, seen = {}, {}
    local function Add(page)
        if type(page) == "table" and not seen[page] then
            seen[page] = true
            list[#list + 1] = page
        end
    end

    local professions = _G and _G.ProfessionsFrame
    if type(professions) == "table" then
        Add(professions.OrdersPage)
        Add(professions.CraftingOrdersPage)
        Add(professions.CraftingOrderPage)
        Add(professions.Orders)
    end

    local orders = _G and _G.CraftingOrdersFrame
    if type(orders) == "table" then
        Add(orders.OrdersPage)
        Add(orders.CraftingOrdersPage)
        Add(orders.CraftingOrderPage)
        Add(orders)
    end
    return list
end

local function PageOrderList(page)
    if type(page) ~= "table" then return nil end
    local browse = type(page.BrowseFrame) == "table" and page.BrowseFrame or page
    if type(browse.OrderList) == "table" then return browse.OrderList, browse end
    if type(page.OrderList) == "table" then return page.OrderList, browse end
    return nil, browse
end

local function ProfessionRoot()
    local professions = _G and _G.ProfessionsFrame
    if type(professions) == "table" and FrameShown(professions) then return professions end
    local orders = _G and _G.CraftingOrdersFrame
    if type(orders) == "table" and FrameShown(orders) then return orders end
    return nil
end

local function GetProfession()
    local api = _G and _G.C_TradeSkillUI
    if not (api and type(api.GetChildProfessionInfo) == "function") then return nil end
    local ok, info = pcall(api.GetChildProfessionInfo)
    if not ok or type(info) ~= "table" then return nil end
    return info.profession
end

local function RunCraftCacheBuy()
    if type(CPP.StageCurrentPatronOrdersToCraftCacheBuy) == "function" then
        CPP.StageCurrentPatronOrdersToCraftCacheBuy()
    elseif type(CCACHE_CapturePatronAuctionBuy) == "function" then
        local captured = CCACHE_CapturePatronAuctionBuy() == true
        if type(CPP.TrackCurrentPatronOrderRecipes) == "function" then CPP.TrackCurrentPatronOrderRecipes() end
        if captured and CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
    end
    if type(_G.CPP_ScheduleUpdate) == "function" then _G.CPP_ScheduleUpdate() end
end

local function SuppressLegacyButton(button)
    if not button or suppressedLegacyButtons[button] then return end
    suppressedLegacyButtons[button] = true
    if type(button.SetScale) == "function" then button:SetScale(0.001) end
    if type(button.SetAlpha) == "function" then button:SetAlpha(0) end
    if type(button.EnableMouse) == "function" then button:EnableMouse(false) end
    if type(button.HookScript) == "function" then
        pcall(button.HookScript, button, "OnShow", function(self)
            if type(self.SetScale) == "function" then self:SetScale(0.001) end
            if type(self.SetAlpha) == "function" then self:SetAlpha(0) end
            if type(self.EnableMouse) == "function" then self:EnableMouse(false) end
        end)
    end
end

local function InstallLegacyBuyPlaceholders()
    if type(CreateFrame) ~= "function" then return end
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local button = page.CPP_InertCraftCacheBuyButton
        if not button then
            button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
            button:SetSize(1, 1)
            button:SetScale(0.001)
            button:SetAlpha(0)
            button:EnableMouse(false)
            button:SetText("CraftCache Buy")
            button:SetScript("OnClick", RunCraftCacheBuy)
            button.CS157LegacyBuyPlaceholder = true
            page.CPP_InertCraftCacheBuyButton = button
        end
        SuppressLegacyButton(button)
    end
end

local function GetOrderFromElementData(data)
    if type(data) ~= "table" then return nil end
    return data.option or data.order or data.orderInfo or data
end

local function GetOrderFromRow(row)
    if type(row) ~= "table" then return nil end
    if type(row.GetElementData) == "function" then
        local ok, data = pcall(row.GetElementData, row)
        if ok and type(data) == "table" then
            local order = GetOrderFromElementData(data)
            if type(order) == "table" then return order end
        end
    end
    return row.option or row.order or row.orderInfo or GetOrderFromElementData(row.data) or GetOrderFromElementData(row.elementData)
end

local function RowShowsReady(row)
    local text = row and row.CPP_InertCostText
    if not (text and type(text.GetText) == "function") then return false end
    local ok, value = pcall(text.GetText, text)
    return ok and tostring(value or ""):lower() == "ready"
end

local function PatronRowFastCandidate(row)
    local order = GetOrderFromRow(row)
    if not (IsFastCreatedOrder(order) and IsNpcOrder(order)) then return nil end
    if not RowShowsReady(row) then return nil end
    return order
end

local function FirstVisiblePatronFastOrder(orderList)
    if not (orderList and orderList.ScrollBox) then return nil end
    local scrollBox = orderList.ScrollBox
    local found

    local function Check(row)
        if found or (row and type(row.IsVisible) == "function" and not FrameVisible(row)) then return end
        found = PatronRowFastCandidate(row)
    end

    if type(scrollBox.ForEachFrame) == "function" then
        scrollBox:ForEachFrame(Check)
    elseif type(scrollBox.GetFrames) == "function" then
        local frames = { scrollBox:GetFrames() }
        for _, row in ipairs(frames) do Check(row) end
    elseif type(scrollBox.GetChildren) == "function" then
        local children = { scrollBox:GetChildren() }
        for _, row in ipairs(children) do Check(row) end
    end
    return found
end

local function CollectNonNpcCandidates(orderList)
    if not (orderList and orderList.ScrollBox) then return {} end
    local scrollBox = orderList.ScrollBox
    local candidates, seen = {}, {}
    local index = 0

    local function AddData(data)
        local order = GetOrderFromElementData(data)
        local orderID = OrderID(order)
        if not (orderID and not seen[orderID] and IsNonNpcStaticCandidate(order)) then return end
        index = index + 1
        seen[orderID] = true
        candidates[#candidates + 1] = { order = order, index = index }
    end

    if type(scrollBox.GetDataProvider) == "function" then
        local okProvider, provider = pcall(scrollBox.GetDataProvider, scrollBox)
        if okProvider and type(provider) == "table" then
            if type(provider.GetSize) == "function" and type(provider.GetElementDataByIndex) == "function" then
                local okSize, size = pcall(provider.GetSize, provider)
                size = okSize and tonumber(size) or 0
                for providerIndex = 1, (size or 0) do
                    local okData, data = pcall(provider.GetElementDataByIndex, provider, providerIndex)
                    if okData then AddData(data) end
                end
            elseif type(provider.ForEach) == "function" then
                pcall(provider.ForEach, provider, function(data) AddData(data) end)
            end
        end
    end

    if #candidates == 0 then
        local function AddRow(row)
            local order = GetOrderFromRow(row)
            local orderID = OrderID(order)
            if not (orderID and not seen[orderID] and IsNonNpcStaticCandidate(order)) then return end
            index = index + 1
            seen[orderID] = true
            candidates[#candidates + 1] = { order = order, index = index }
        end

        if type(scrollBox.ForEachFrame) == "function" then
            scrollBox:ForEachFrame(AddRow)
        elseif type(scrollBox.GetFrames) == "function" then
            local frames = { scrollBox:GetFrames() }
            for _, row in ipairs(frames) do AddRow(row) end
        end
    end

    return candidates
end

local function SortNonNpcCandidates(page, candidates)
    if type(candidates) ~= "table" then return candidates end
    local public = PageIsPublic(page)
    table.sort(candidates, function(left, right)
        local leftOrder = left.order
        local rightOrder = right.order
        if public then
            local leftTip = tonumber(leftOrder and leftOrder.tipAmount) or 0
            local rightTip = tonumber(rightOrder and rightOrder.tipAmount) or 0
            if leftTip ~= rightTip then return leftTip > rightTip end
        else
            local leftAll = AllReagentsProvided(leftOrder) and 1 or 0
            local rightAll = AllReagentsProvided(rightOrder) and 1 or 0
            if leftAll ~= rightAll then return leftAll > rightAll end
        end
        return (left.index or 0) < (right.index or 0)
    end)
    return candidates
end

local function FindVisiblePatronListPage()
    if type(CPP.IsCurrentPatronOrderListVisible) ~= "function" then return nil end
    local ok, visible = pcall(CPP.IsCurrentPatronOrderListVisible)
    if not ok or visible ~= true then return nil end

    for _, page in ipairs(DirectOrderPageCandidates()) do
        local orderList, browse = PageOrderList(page)
        if orderList and orderList.ScrollBox
            and (FrameVisible(orderList) or FrameVisible(browse))
            and type(page.ViewOrder) == "function"
            and page.OrderView then
            return page, orderList
        end
    end
    return nil
end

local function FindVisibleFastListPage()
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local orderList, browse = PageOrderList(page)
        if orderList and orderList.ScrollBox
            and (FrameVisible(orderList) or FrameVisible(browse))
            and type(page.ViewOrder) == "function"
            and page.OrderView then
            return page, orderList, browse
        end
    end
    return nil
end

local function FindVisibleFastOrderPage()
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local view = page and page.OrderView
        local order = view and view.order
        if FrameVisible(view)
            and type(order) == "table"
            and SupportedFastOrderType(order.orderType)
            and OrderID(order) ~= nil then
            return page, view
        end
    end
    return nil
end

local function TransactionReady(view)
    local form = view and view.OrderDetails and view.OrderDetails.SchematicForm
    local transaction = form and form.transaction
    if not transaction or type(transaction.HasMetAllRequirements) ~= "function" then return false end

    local okRequirements, met = pcall(transaction.HasMetAllRequirements, transaction)
    if not okRequirements or met ~= true then return false end

    if type(transaction.IsApplyingConcentration) == "function" then
        local okConcentration, applying = pcall(transaction.IsApplyingConcentration, transaction)
        if not okConcentration or applying == true then return false end
    end
    return true
end

local function CreatedOrderReadyInView(view)
    if not (view and FrameVisible(view) and IsFastCreatedOrder(view.order)) then return false end
    local startButton = view.OrderInfo and view.OrderInfo.StartOrderButton
    if not ButtonReady(startButton) then return false end
    if not ButtonEnabled(view.CreateButton) then return false end
    if not TransactionReady(view) then return false end
    return true
end

local function ClaimedOrderMatchesView(view)
    local api = _G and _G.C_CraftingOrders
    if not (api and type(api.GetClaimedOrder) == "function") then return false end
    local ok, claimed = pcall(api.GetClaimedOrder)
    if not ok or not IsFastClaimedCraftableOrder(claimed) then return false end
    return SameOrderID(OrderID(claimed), OrderID(view and view.order))
end

local function CanFastCreate(view)
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return false end
    if not (view and FrameVisible(view) and IsFastClaimedCraftableOrder(view.order)) then return false end
    if view.order.isRecraft == true then
        if type(view.RecraftOrder) ~= "function" then return false end
    elseif type(view.CraftOrder) ~= "function" then
        return false
    end
    if type(view.reagentSlotProvidedByCustomer) ~= "table" then return false end
    if not ButtonReady(view.CreateButton) then return false end
    if not TransactionReady(view) then return false end
    return ClaimedOrderMatchesView(view)
end

local function ClearAutoFulfillPending(orderID)
    if orderID == nil or SameOrderID(autoFulfillPendingOrderID, orderID) then
        autoFulfillPendingOrderID = nil
        autoFulfillView = nil
        autoFulfillCheckSerial = autoFulfillCheckSerial + 1
    end
end

local function ScheduleAutoFulfill(view, orderID, attempt)
    if not (C_Timer and type(C_Timer.After) == "function") then return end
    local serial = autoFulfillCheckSerial
    C_Timer.After(FULFILL_RETRY_DELAY, function()
        if serial ~= autoFulfillCheckSerial then return end
        TryAutoFulfill(view, orderID, attempt)
    end)
end

TryAutoFulfill = function(view, orderID, attempt)
    if not SameOrderID(autoFulfillPendingOrderID, orderID) or autoFulfillAttempted[orderID] then return end
    if not (view and FrameVisible(view)) then
        ClearAutoFulfillPending(orderID)
        return
    end

    local api = _G and _G.C_CraftingOrders
    if not (api and type(api.GetClaimedOrder) == "function" and type(api.FulfillOrder) == "function") then
        ClearAutoFulfillPending(orderID)
        return
    end

    local okClaimed, claimedOrder = pcall(api.GetClaimedOrder)
    local ready = okClaimed
        and SameOrderID(OrderID(claimedOrder), orderID)
        and SameOrderID(OrderID(view.order), orderID)
        and IsFastFulfillableOrder(claimedOrder)
        and IsFastFulfillableOrder(view.order)
        and ButtonReady(view.CompleteOrderButton)

    if not ready then
        if attempt < FULFILL_MAX_ATTEMPTS then
            ScheduleAutoFulfill(view, orderID, attempt + 1)
        else
            PrintFailure("AUTO_FULFILL_NOT_READY order=" .. tostring(orderID))
            ClearAutoFulfillPending(orderID)
        end
        return
    end

    local profession = GetProfession()
    if not profession then
        PrintFailure("AUTO_FULFILL_PROFESSION_UNAVAILABLE order=" .. tostring(orderID))
        ClearAutoFulfillPending(orderID)
        return
    end

    autoFulfillAttempted[orderID] = true
    fulfillResponseOrderID = orderID
    autoFulfillCheckSerial = autoFulfillCheckSerial + 1
    local ok, err = pcall(api.FulfillOrder, orderID, "", profession)
    if not ok then
        fulfillResponseOrderID = nil
        ClearAutoFulfillPending(orderID)
        PrintFailure("AUTO_FULFILL_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
    end
end

local function ClaimViewedOrder(view, orderID)
    local startButton = view and view.OrderInfo and view.OrderInfo.StartOrderButton
    if not ButtonReady(startButton) then return false end

    local profession = GetProfession()
    local api = _G and _G.C_CraftingOrders
    if not (profession and api and type(api.ClaimOrder) == "function") then
        PrintFailure("CLAIM_API_UNAVAILABLE order=" .. tostring(orderID))
        return false
    end

    queueOrderID = orderID
    queueClaimPendingOrderID = orderID
    local ok, err = pcall(api.ClaimOrder, orderID, profession)
    if not ok then
        queueOrderID = nil
        queueClaimPendingOrderID = nil
        PrintFailure("CLAIM_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
        return false
    end
    return true
end

local function ViewOrder(page, order)
    local orderID = OrderID(order)
    if not (page and orderID and type(page.ViewOrder) == "function") then return nil end
    local okView = pcall(page.ViewOrder, page, order)
    local view = page.OrderView
    if not okView or not (view and FrameVisible(view) and SameOrderID(OrderID(view.order), orderID)) then
        return nil
    end
    return view
end

local function CloseViewedOrder(view)
    if view and type(view.CloseOrder) == "function" then
        pcall(view.CloseOrder, view)
    end
end

local function RunQueueClaim()
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return end
    local page, orderList = FindVisibleFastListPage()
    if not page then return end

    local patronPage = FindVisiblePatronListPage()
    if patronPage == page then
        local order = FirstVisiblePatronFastOrder(orderList)
        local orderID = OrderID(order)
        if not orderID then
            PrintFailure("NO_VISIBLE_READY_PATRON_ORDER")
            return
        end
        local view = ViewOrder(page, order)
        if not view then
            PrintFailure("VIEW_ORDER_NOT_READY order=" .. tostring(orderID))
            return
        end
        if not ClaimViewedOrder(view, orderID) then
            PrintFailure("START_ORDER_NOT_READY order=" .. tostring(orderID))
        end
        return
    end

    local candidates = SortNonNpcCandidates(page, CollectNonNpcCandidates(orderList))
    if #candidates == 0 then
        PrintFailure(PageIsPublic(page) and "NO_CONCRETE_PUBLIC_ORDER" or "NO_CLAIMABLE_ORDER")
        return
    end

    for _, candidate in ipairs(candidates) do
        local order = candidate.order
        local orderID = OrderID(order)
        local view = ViewOrder(page, order)
        if view then
            if CreatedOrderReadyInView(view) then
                if ClaimViewedOrder(view, orderID) then return end
            end
            CloseViewedOrder(view)
        end
    end

    PrintFailure(PageIsPublic(page) and "NO_CRAFTABLE_PUBLIC_ORDER" or "NO_CRAFTABLE_ORDER")
end

local function RunFastCreate(view)
    if not CanFastCreate(view) then return end
    local orderID = OrderID(view.order)
    if not orderID or fastCreateAttempted[orderID] then return end
    local craftAction = view.order.isRecraft == true and view.RecraftOrder or view.CraftOrder
    if type(craftAction) ~= "function" then return end

    fastCreateAttempted[orderID] = true
    fastCreatePendingOrderID = orderID
    autoFulfillPendingOrderID = orderID
    autoFulfillView = view
    autoFulfillCheckSerial = autoFulfillCheckSerial + 1

    local ok, err = pcall(craftAction, view)
    if not ok then
        fastCreatePendingOrderID = nil
        ClearAutoFulfillPending(orderID)
        PrintFailure("FAST_CREATE_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
    end
end

local function SetButtonGeometry(button, root, y)
    if not (button and root) then return end
    button:SetParent(root)
    button:SetScale(1)
    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", root, "TOPRIGHT", STACK_RIGHT_X, y)
    if type(button.SetFrameLevel) == "function" and type(root.GetFrameLevel) == "function" then
        button:SetFrameLevel((root:GetFrameLevel() or 1) + 100)
    end
end

local function SetFastButtonGeometry(button, root, page, browse)
    if not (button and root) then return end
    button:SetParent(root)
    button:SetScale(1)
    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
    button:ClearAllPoints()

    local pageBrowse = page and type(page.BrowseFrame) == "table" and page.BrowseFrame or nil
    local remaining = (browse and browse.OrdersRemainingDisplay)
        or (pageBrowse and pageBrowse.OrdersRemainingDisplay)
    if PageIsPublic(page) and remaining then
        button:SetPoint("TOP", remaining, "BOTTOM", 0, -PUBLIC_REMAINING_VERTICAL_GAP)
    else
        button:SetPoint("TOPRIGHT", root, "TOPRIGHT", STACK_RIGHT_X, STACK_TOP_Y - BUTTON_HEIGHT - BUTTON_GAP)
    end

    if type(button.SetFrameLevel) == "function" and type(root.GetFrameLevel) == "function" then
        button:SetFrameLevel((root:GetFrameLevel() or 1) + 100)
    end
end

local function EnsureStationaryButtons(root)
    if not root or type(CreateFrame) ~= "function" then return nil, nil end

    if not stationaryBuyButton then
        stationaryBuyButton = _G.BearMinimumPatronCraftCacheBuyButton
            or CreateFrame("Button", "BearMinimumPatronCraftCacheBuyButton", root, "UIPanelButtonTemplate")
        stationaryBuyButton:SetText("CraftCache Buy")
        stationaryBuyButton:SetScript("OnClick", RunCraftCacheBuy)
        stationaryBuyButton:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("CraftCache Buy", 1, 0.82, 0)
            GameTooltip:AddLine("Stages missing Patron reagents in CraftCache Auction > Buy.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        stationaryBuyButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        stationaryBuyButton:Hide()
    end

    if not stationaryFastButton then
        stationaryFastButton = _G.BearMinimumPatronFastCraftButton
            or CreateFrame("Button", "BearMinimumPatronFastCraftButton", root, "UIPanelButtonTemplate")
        stationaryFastButton:SetText("Fast Craft")
        stationaryFastButton:SetScript("OnClick", function()
            local _, view = FindVisibleFastOrderPage()
            if view then RunFastCreate(view) else RunQueueClaim() end
            Refresh()
        end)
        stationaryFastButton:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Fast Craft", 1, 0.82, 0)
            local page, view = FindVisibleFastOrderPage()
            if view then
                GameTooltip:AddLine("Crafts or recrafts the claimed order and automatically completes it after Blizzard confirms the craft.", 1, 1, 1, true)
            elseif FindVisiblePatronListPage() then
                GameTooltip:AddLine("Opens and claims the first visible green Ready Patron order. Click again in the same spot to craft it.", 1, 1, 1, true)
            elseif page and PageIsPublic(page) then
                GameTooltip:AddLine("Opens and claims the highest-commission concrete Public order that Blizzard confirms is ready to craft. Click again in the same spot to craft it.", 1, 1, 1, true)
            else
                GameTooltip:AddLine("Opens and claims the first ready Personal or Guild order. Fully supplied orders are prioritized. Click again in the same spot to craft it.", 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        stationaryFastButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        stationaryFastButton:Hide()
    end

    SetButtonGeometry(stationaryBuyButton, root, STACK_TOP_Y)
    SetFastButtonGeometry(stationaryFastButton, root, nil, nil)
    return stationaryBuyButton, stationaryFastButton
end

local function SuppressVerifiedFastCreateSurface(view)
    local button = view and view.BearMinimumFastCreateButton
    if not button then return end
    if type(button.SetScale) == "function" then button:SetScale(0.001) end
    if type(button.SetAlpha) == "function" then button:SetAlpha(0) end
    if type(button.EnableMouse) == "function" then button:EnableMouse(false) end
end

Refresh = function()
    InstallLegacyBuyPlaceholders()

    local root = ProfessionRoot()
    if not root then
        if stationaryBuyButton then stationaryBuyButton:Hide() end
        if stationaryFastButton then stationaryFastButton:Hide() end
        return
    end

    local patronListPage, patronOrderList = FindVisiblePatronListPage()
    local fastListPage, fastOrderList, fastBrowse = FindVisibleFastListPage()
    local orderPage, view = FindVisibleFastOrderPage()
    local inPatronFlow = patronListPage ~= nil or (view ~= nil and IsNpcOrder(view.order))
    local inFastFlow = fastListPage ~= nil or view ~= nil
    local buyButton, fastButton = EnsureStationaryButtons(root)
    if not (buyButton and fastButton) then return end

    SetFastButtonGeometry(fastButton, root, fastListPage or orderPage, fastListPage and fastBrowse or nil)

    if inPatronFlow then
        buyButton:SetText("CraftCache Buy")
        if type(CCACHE_CapturePatronAuctionBuy) == "function" then
            buyButton:Enable()
            buyButton:SetAlpha(1)
        else
            buyButton:Disable()
            buyButton:SetAlpha(0.45)
        end
        buyButton:Show()
    else
        buyButton:Hide()
    end

    if not inFastFlow then
        fastButton:Hide()
        return
    end

    SuppressVerifiedFastCreateSurface(view)
    fastButton:SetText("Fast Craft")

    if fastListPage then
        queueOrderID = nil
        local ready
        if patronListPage == fastListPage then
            ready = FirstVisiblePatronFastOrder(patronOrderList or fastOrderList) ~= nil
        else
            ready = #CollectNonNpcCandidates(fastOrderList) > 0
        end
        fastButton:Show()
        fastButton:SetEnabled(ready)
        fastButton:SetAlpha(ready and 1 or 0.55)
        return
    end

    if view then
        local orderID = OrderID(view.order)
        if CanFastCreate(view) and not fastCreateAttempted[orderID] then
            fastButton:Enable()
            fastButton:SetAlpha(1)
            fastButton:Show()
            return
        end

        if IsFastClaimedOrder(view.order)
            or SameOrderID(queueOrderID, orderID)
            or SameOrderID(queueClaimPendingOrderID, orderID)
            or SameOrderID(fastCreatePendingOrderID, orderID)
            or SameOrderID(autoFulfillPendingOrderID, orderID)
            or SameOrderID(fulfillResponseOrderID, orderID) then
            fastButton:Disable()
            fastButton:SetAlpha(0.55)
            fastButton:Show()
            return
        end
    end

    fastButton:Hide()
end

local function ScheduleRefresh(delay)
    if not (C_Timer and type(C_Timer.After) == "function") then return end
    local serial = refreshSerial
    C_Timer.After(tonumber(delay) or 0, function()
        if serial ~= refreshSerial then return end
        Refresh()
    end)
end

local function ScheduleRefreshBurst()
    refreshSerial = refreshSerial + 1
    ScheduleRefresh(0)
    ScheduleRefresh(0.08)
    ScheduleRefresh(0.35)
    ScheduleRefresh(0.85)
    ScheduleRefresh(1.45)
    ScheduleRefresh(2.10)
end

if type(_G.CPP_ScheduleUpdate) == "function" then
    pcall(hooksecurefunc, "CPP_ScheduleUpdate", ScheduleRefreshBurst)
end
if type(_G.CPP_ForceCostColumnRefreshAfterInventory) == "function" then
    pcall(hooksecurefunc, "CPP_ForceCostColumnRefreshAfterInventory", ScheduleRefreshBurst)
end
if type(_G.ProfessionsCraftingOrderPageMixin) == "table" then
    if type(_G.ProfessionsCraftingOrderPageMixin.ShowGeneric) == "function" then
        pcall(hooksecurefunc, _G.ProfessionsCraftingOrderPageMixin, "ShowGeneric", ScheduleRefreshBurst)
    end
    if type(_G.ProfessionsCraftingOrderPageMixin.SetCraftingOrderType) == "function" then
        pcall(hooksecurefunc, _G.ProfessionsCraftingOrderPageMixin, "SetCraftingOrderType", ScheduleRefreshBurst)
    end
    if type(_G.ProfessionsCraftingOrderPageMixin.ViewOrder) == "function" then
        pcall(hooksecurefunc, _G.ProfessionsCraftingOrderPageMixin, "ViewOrder", ScheduleRefreshBurst)
    end
    if type(_G.ProfessionsCraftingOrderPageMixin.CloseOrder) == "function" then
        pcall(hooksecurefunc, _G.ProfessionsCraftingOrderPageMixin, "CloseOrder", ScheduleRefreshBurst)
    end
end

local eventFrame = CreateFrame("Frame")
local function SafeRegister(eventName)
    if eventFrame and type(eventFrame.RegisterEvent) == "function" then
        pcall(eventFrame.RegisterEvent, eventFrame, eventName)
    end
end

SafeRegister("ADDON_LOADED")
SafeRegister("PLAYER_LOGIN")
SafeRegister("TRADE_SKILL_SHOW")
SafeRegister("TRADE_SKILL_CLOSE")
SafeRegister("TRADE_SKILL_LIST_UPDATE")
SafeRegister("BAG_UPDATE_DELAYED")
SafeRegister("CRAFTINGORDERS_CLAIM_ORDER_RESPONSE")
SafeRegister("CRAFTINGORDERS_CRAFT_ORDER_RESPONSE")
SafeRegister("CRAFTINGORDERS_CLAIMED_ORDER_UPDATED")
SafeRegister("CRAFTINGORDERS_CLAIMED_ORDER_REMOVED")
SafeRegister("CRAFTINGORDERS_FULFILL_ORDER_RESPONSE")
SafeRegister("UPDATE_TRADESKILL_CAST_STOPPED")
SafeRegister("ADDON_ACTION_BLOCKED")
SafeRegister("ADDON_ACTION_FORBIDDEN")

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "TRADE_SKILL_CLOSE" then
        queueOrderID = nil
        queueClaimPendingOrderID = nil
        fastCreatePendingOrderID = nil
        fulfillResponseOrderID = nil
        ClearAutoFulfillPending(nil)
        if stationaryBuyButton then stationaryBuyButton:Hide() end
        if stationaryFastButton then stationaryFastButton:Hide() end
        return
    end

    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName ~= "Blizzard_Professions"
            and addonName ~= "Blizzard_ProfessionsTemplates"
            and addonName ~= "BearMinimum" then
            return
        end
        InstallLegacyBuyPlaceholders()
        ScheduleRefreshBurst()
        return
    end

    if event == "CRAFTINGORDERS_CLAIM_ORDER_RESPONSE" then
        local result, orderID = ...
        if SameOrderID(queueClaimPendingOrderID, orderID) then
            queueClaimPendingOrderID = nil
            if not ResultOk(result) then
                queueOrderID = nil
                PrintFailure("CLAIM_RESPONSE result=" .. tostring(result) .. " order=" .. tostring(orderID))
            end
        end
        ScheduleRefreshBurst()
        return
    end

    if event == "CRAFTINGORDERS_CRAFT_ORDER_RESPONSE" then
        local result, orderID = ...
        if SameOrderID(fastCreatePendingOrderID, orderID) then
            fastCreatePendingOrderID = nil
            if not ResultOk(result) then
                ClearAutoFulfillPending(orderID)
                PrintFailure("FAST_CREATE_RESPONSE result=" .. tostring(result) .. " order=" .. tostring(orderID))
            else
                ScheduleAutoFulfill(autoFulfillView, orderID, 1)
            end
        end
        ScheduleRefreshBurst()
        return
    end

    if event == "CRAFTINGORDERS_CLAIMED_ORDER_UPDATED" then
        local orderID = ...
        if SameOrderID(autoFulfillPendingOrderID, orderID) then
            ScheduleAutoFulfill(autoFulfillView, orderID, 1)
        end
        ScheduleRefreshBurst()
        return
    end

    if event == "UPDATE_TRADESKILL_CAST_STOPPED" then
        if autoFulfillPendingOrderID then
            ScheduleAutoFulfill(autoFulfillView, autoFulfillPendingOrderID, 1)
        end
        return
    end

    if event == "CRAFTINGORDERS_FULFILL_ORDER_RESPONSE" then
        local result, orderID = ...
        if SameOrderID(fulfillResponseOrderID, orderID) then
            if not ResultOk(result) then
                PrintFailure("AUTO_FULFILL_RESPONSE result=" .. tostring(result) .. " order=" .. tostring(orderID))
            end
            fulfillResponseOrderID = nil
            ClearAutoFulfillPending(orderID)
        end
        ScheduleRefreshBurst()
        return
    end

    if event == "CRAFTINGORDERS_CLAIMED_ORDER_REMOVED" then
        local orderID = ...
        if SameOrderID(queueOrderID, orderID) then queueOrderID = nil end
        if autoFulfillPendingOrderID then ClearAutoFulfillPending(autoFulfillPendingOrderID) end
        fulfillResponseOrderID = nil
        ScheduleRefreshBurst()
        return
    end

    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local addonName = ...
        if addonName == "BearMinimum" then PrintFailure(event) end
        return
    end

    InstallLegacyBuyPlaceholders()
    ScheduleRefreshBurst()
end)

InstallLegacyBuyPlaceholders()
ScheduleRefreshBurst()