local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-157 12.1.0.2.20 Fast Craft polish bridge.
-- Preserves the proven 2.19 two-click flow while removing readiness flicker:
--   * list/order readiness checks are non-cancelling and idempotent;
--   * once a claimed order is proven craft-ready, readiness is latched for that
--     exact order until the view leaves that order;
--   * the actual craft click still delegates to FastCraftQueue.lua.

local installedButton
local originalOnClick
local correctingEnabled = false
local latchedReadyOrderID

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

local function PrintFailure(text)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if diagnostics and type(diagnostics.Event) == "function" then
        pcall(diagnostics.Event, diagnostics, "patron_fast_craft", "failure", { detail = tostring(text) })
    end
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
                if IsNpcCreatedOrder(order) then
                    found = { row = row, page = row.pageFrame or page, order = order }
                end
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

local function GetProfession()
    local api = _G and _G.C_TradeSkillUI
    if not (api and type(api.GetChildProfessionInfo) == "function") then return nil end
    local ok, info = pcall(api.GetChildProfessionInfo)
    if not ok or type(info) ~= "table" then return nil end
    return info.profession
end

local function DirectClaim(ready)
    local row = ready and ready.row
    local page = ready and ready.page
    local order = ready and ready.order
    local orderID = OrderID(order)
    if not (row and page and order and orderID and IsNpcCreatedOrder(order)) then return false end
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return false end
    if type(page.ViewOrder) ~= "function" or not page.OrderView then return false end

    local view = page.OrderView
    local okView = pcall(page.ViewOrder, page, order)
    if not okView or not (FrameVisible(view) and SameOrderID(OrderID(view.order), orderID)) then
        PrintFailure("VIEW_ORDER_NOT_READY order=" .. tostring(orderID))
        return false
    end

    latchedReadyOrderID = nil

    local startButton = view.OrderInfo and view.OrderInfo.StartOrderButton
    if not ButtonReady(startButton) then
        PrintFailure("START_ORDER_NOT_READY order=" .. tostring(orderID))
        return false
    end

    local profession = GetProfession()
    local api = _G and _G.C_CraftingOrders
    if not (profession and api and type(api.ClaimOrder) == "function") then
        PrintFailure("CLAIM_API_UNAVAILABLE order=" .. tostring(orderID))
        return false
    end

    local ok, err = pcall(api.ClaimOrder, orderID, profession)
    if not ok then
        PrintFailure("CLAIM_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
        return false
    end
    return true
end

local SyncButton

local function ForceEnabled(button)
    if not button then return end
    correctingEnabled = true
    button:Show()
    button:Enable()
    if type(button.SetAlpha) == "function" then button:SetAlpha(1) end
    correctingEnabled = false
end

local function ForceDisabled(button)
    if not button then return end
    correctingEnabled = true
    button:Show()
    button:Disable()
    if type(button.SetAlpha) == "function" then button:SetAlpha(0.55) end
    correctingEnabled = false
end

local function ViewIsLatchedReady(view)
    local orderID = OrderID(view and view.order)
    return SameOrderID(latchedReadyOrderID, orderID)
end

local function RefreshOrderViewLatch(view)
    local orderID = OrderID(view and view.order)
    if not orderID then
        latchedReadyOrderID = nil
        return false
    end
    if SameOrderID(latchedReadyOrderID, orderID) then return true end
    if OrderViewReady(view) then
        latchedReadyOrderID = orderID
        return true
    end
    return false
end

local function InstallButton(button)
    if not button or installedButton == button then return installedButton == button end
    if type(button.GetScript) ~= "function" or type(button.SetScript) ~= "function" then return false end

    originalOnClick = button:GetScript("OnClick")
    button:SetScript("OnClick", function(self, ...)
        local view = FindVisibleNpcOrderView()
        if view then
            if RefreshOrderViewLatch(view) and type(originalOnClick) == "function" then
                return originalOnClick(self, ...)
            end
            return
        end

        latchedReadyOrderID = nil
        local ready = FindVisibleReadyRow()
        if ready then
            DirectClaim(ready)
            if type(SyncButton) == "function" then SyncButton() end
            return
        end

        if type(originalOnClick) == "function" then
            return originalOnClick(self, ...)
        end
    end)

    if type(hooksecurefunc) == "function" and type(button.SetEnabled) == "function" then
        pcall(hooksecurefunc, button, "SetEnabled", function(self, enabled)
            if correctingEnabled or enabled ~= false then return end

            local view = FindVisibleNpcOrderView()
            if view then
                if ViewIsLatchedReady(view) or RefreshOrderViewLatch(view) then
                    ForceEnabled(self)
                end
                return
            end

            latchedReadyOrderID = nil
            if FindVisibleReadyRow() then ForceEnabled(self) end
        end)
    end

    installedButton = button
    return true
end

SyncButton = function()
    local button = _G and _G.BearMinimumPatronFastCraftButton
    if not button then return false end
    InstallButton(button)

    local view = FindVisibleNpcOrderView()
    if view then
        if RefreshOrderViewLatch(view) then
            ForceEnabled(button)
        else
            ForceDisabled(button)
        end
        return true
    end

    latchedReadyOrderID = nil
    if FindVisibleReadyRow() then
        ForceEnabled(button)
    end
    return true
end

local function ScheduleSync(delay)
    if not (C_Timer and type(C_Timer.After) == "function") then
        SyncButton()
        return
    end
    C_Timer.After(tonumber(delay) or 0, SyncButton)
end

local function ScheduleSyncBurst()
    -- Intentionally no generation/serial cancellation. Refresh storms must not
    -- postpone the first useful readiness check.
    ScheduleSync(0)
    ScheduleSync(0.05)
    ScheduleSync(0.12)
    ScheduleSync(0.25)
    ScheduleSync(0.50)
    ScheduleSync(0.90)
    ScheduleSync(1.25)
    ScheduleSync(1.60)
    ScheduleSync(2.00)
end

if type(_G.CPP_ScheduleUpdate) == "function" then
    pcall(hooksecurefunc, "CPP_ScheduleUpdate", ScheduleSyncBurst)
end
if type(_G.CPP_ForceCostColumnRefreshAfterInventory) == "function" then
    pcall(hooksecurefunc, "CPP_ForceCostColumnRefreshAfterInventory", ScheduleSyncBurst)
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
        latchedReadyOrderID = nil
    end

    ScheduleSyncBurst()
end)

ScheduleSyncBurst()
