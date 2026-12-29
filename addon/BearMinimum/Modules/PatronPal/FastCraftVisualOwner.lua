local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-157 12.1.0.2.21 final Fast Craft visual-state owner.
-- Functional claim/craft/fulfill behavior remains owned by the verified queue
-- and readiness bridge. This module owns only the rendered Fast Craft state:
-- full alpha at all times, and native enabled/disabled state is authoritative.
-- Older queue/bridge writes are reconciled synchronously through post-hooks so
-- the button cannot remain clickable while visually grey or flicker between
-- conflicting state writers.

local installedButton
local applyingVisual = false
local listReadyLatched = false
local orderReadyLatchedID
local currentMode = "none"
local currentOrderID

local function FrameVisible(frame)
    if not frame then return false end
    if type(frame.IsVisible) == "function" then
        local ok, visible = pcall(frame.IsVisible, frame)
        if ok then return visible == true end
    end
    if type(frame.IsShown) == "function" then
        local ok, shown = pcall(frame.IsShown, frame)
        return ok and shown == true
    end
    return false
end

local function OrderID(order)
    return type(order) == "table" and (order.orderID or order.orderId) or nil
end

local function SameOrderID(left, right)
    return left ~= nil and right ~= nil and left == right
end

local function IsNpcCreatedOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderType and Enum.CraftingOrderState
        and order.orderType == Enum.CraftingOrderType.Npc
        and order.orderState == Enum.CraftingOrderState.Created
        and order.isRecraft ~= true
end

local function IsNpcClaimedCraftableOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderType and Enum.CraftingOrderState
        and order.orderType == Enum.CraftingOrderType.Npc
        and order.orderState == Enum.CraftingOrderState.Claimed
        and order.isRecraft ~= true
        and order.isFulfillable ~= true
end

local function ButtonReady(button)
    if not (button and type(button.IsShown) == "function" and type(button.IsEnabled) == "function") then return false end
    local okShown, shown = pcall(button.IsShown, button)
    local okEnabled, enabled = pcall(button.IsEnabled, button)
    return okShown and shown == true and okEnabled and enabled == true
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

local function AddCandidate(list, seen, page)
    if type(page) == "table" and not seen[page] then
        seen[page] = true
        list[#list + 1] = page
    end
end

local function DirectOrderPageCandidates()
    local list, seen = {}, {}
    local professions = _G and _G.ProfessionsFrame
    if type(professions) == "table" then
        AddCandidate(list, seen, professions.OrdersPage)
        AddCandidate(list, seen, professions.CraftingOrdersPage)
        AddCandidate(list, seen, professions.CraftingOrderPage)
        AddCandidate(list, seen, professions.Orders)
    end

    local orders = _G and _G.CraftingOrdersFrame
    if type(orders) == "table" then
        AddCandidate(list, seen, orders.OrdersPage)
        AddCandidate(list, seen, orders.CraftingOrdersPage)
        AddCandidate(list, seen, orders.CraftingOrderPage)
        AddCandidate(list, seen, orders)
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

local function RowShowsReady(row)
    if not (row and FrameVisible(row)) then return false end
    local text = row.CPP_InertCostText
    if not (text and type(text.GetText) == "function") then return false end
    local ok, value = pcall(text.GetText, text)
    return ok and tostring(value or ""):lower() == "ready"
end

local function FindVisibleReadyRow()
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local orderList, browse = PageOrderList(page)
        local scrollBox = orderList and orderList.ScrollBox
        if scrollBox and (FrameVisible(orderList) or FrameVisible(browse) or FrameVisible(page)) then
            local found
            local function Check(row)
                if found or not RowShowsReady(row) then return end
                local order = row and row.option
                if IsNpcCreatedOrder(order) then found = row end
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
            if found then return found end
        end
    end
    return nil
end

local function PatronListVisible()
    if type(CPP.IsCurrentPatronOrderListVisible) == "function" then
        local ok, visible = pcall(CPP.IsCurrentPatronOrderListVisible)
        if ok and visible == true then return true end
    end
    return FindVisibleReadyRow() ~= nil
end

local function FindVisibleNpcOrderView()
    for _, page in ipairs(DirectOrderPageCandidates()) do
        local view = page and page.OrderView
        local order = view and view.order
        if FrameVisible(view)
            and type(order) == "table"
            and Enum and Enum.CraftingOrderType
            and order.orderType == Enum.CraftingOrderType.Npc then
            return view
        end
    end
    return nil
end

local function OrderViewReady(view)
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return false end
    if not (view and FrameVisible(view) and IsNpcClaimedCraftableOrder(view.order)) then return false end
    if type(view.CraftOrder) ~= "function" then return false end
    if type(view.reagentSlotProvidedByCustomer) ~= "table" then return false end
    if not ButtonReady(view.CreateButton) then return false end
    if not TransactionReady(view) then return false end

    local api = _G and _G.C_CraftingOrders
    if not (api and type(api.GetClaimedOrder) == "function") then return false end
    local ok, claimed = pcall(api.GetClaimedOrder)
    if not ok or not IsNpcClaimedCraftableOrder(claimed) then return false end
    return SameOrderID(OrderID(claimed), OrderID(view.order))
end

local function DetermineActionable()
    local view = FindVisibleNpcOrderView()
    if view then
        local orderID = OrderID(view.order)
        if currentMode ~= "order" or not SameOrderID(currentOrderID, orderID) then
            currentMode = "order"
            currentOrderID = orderID
            orderReadyLatchedID = nil
            listReadyLatched = false
        end

        if SameOrderID(orderReadyLatchedID, orderID) then return true, true end
        if OrderViewReady(view) then
            orderReadyLatchedID = orderID
            return true, true
        end
        return false, true
    end

    if PatronListVisible() then
        if currentMode ~= "list" then
            currentMode = "list"
            currentOrderID = nil
            orderReadyLatchedID = nil
            listReadyLatched = false
        end
        if FindVisibleReadyRow() then listReadyLatched = true end
        return listReadyLatched, true
    end

    currentMode = "none"
    currentOrderID = nil
    orderReadyLatchedID = nil
    listReadyLatched = false
    return false, false
end

local function ApplyVisual(button)
    if not button or applyingVisual then return end
    local actionable, inFlow = DetermineActionable()
    if not inFlow then return end

    applyingVisual = true
    if type(button.Show) == "function" then button:Show() end
    if type(button.SetAlpha) == "function" then button:SetAlpha(1) end
    if type(button.SetEnabled) == "function" then
        button:SetEnabled(actionable == true)
    elseif actionable and type(button.Enable) == "function" then
        button:Enable()
    elseif not actionable and type(button.Disable) == "function" then
        button:Disable()
    end
    applyingVisual = false
end

local function HookButtonMethod(button, methodName)
    if not (button and type(hooksecurefunc) == "function" and type(button[methodName]) == "function") then return end
    pcall(hooksecurefunc, button, methodName, function(self)
        if applyingVisual then return end
        ApplyVisual(self)
    end)
end

local function InstallButtonOwner()
    local button = _G and _G.BearMinimumPatronFastCraftButton
    if not button then return false end
    if installedButton ~= button then
        installedButton = button
        HookButtonMethod(button, "SetEnabled")
        HookButtonMethod(button, "Enable")
        HookButtonMethod(button, "Disable")
        HookButtonMethod(button, "SetAlpha")
        HookButtonMethod(button, "Show")
    end
    ApplyVisual(button)
    return true
end

local function Schedule(delay)
    if not (C_Timer and type(C_Timer.After) == "function") then
        InstallButtonOwner()
        return
    end
    C_Timer.After(tonumber(delay) or 0, InstallButtonOwner)
end

local function ScheduleBurst()
    Schedule(0)
    Schedule(0.03)
    Schedule(0.08)
    Schedule(0.15)
    Schedule(0.30)
    Schedule(0.55)
    Schedule(0.90)
    Schedule(1.30)
    Schedule(1.80)
end

if type(_G.CPP_ScheduleUpdate) == "function" then
    pcall(hooksecurefunc, "CPP_ScheduleUpdate", ScheduleBurst)
end
if type(_G.CPP_ForceCostColumnRefreshAfterInventory) == "function" then
    pcall(hooksecurefunc, "CPP_ForceCostColumnRefreshAfterInventory", ScheduleBurst)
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
SafeRegister("CRAFTINGORDERS_CLAIMED_ORDER_UPDATED")
SafeRegister("CRAFTINGORDERS_CLAIMED_ORDER_REMOVED")
SafeRegister("CRAFTINGORDERS_CRAFT_ORDER_RESPONSE")
SafeRegister("CRAFTINGORDERS_FULFILL_ORDER_RESPONSE")
SafeRegister("UPDATE_TRADESKILL_CAST_STOPPED")

eventFrame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED"
        and addonName ~= "Blizzard_Professions"
        and addonName ~= "Blizzard_ProfessionsTemplates"
        and addonName ~= "BearMinimum" then
        return
    end

    if event == "TRADE_SKILL_CLOSE" then
        currentMode = "none"
        currentOrderID = nil
        orderReadyLatchedID = nil
        listReadyLatched = false
    end
    ScheduleBurst()
end)

ScheduleBurst()
