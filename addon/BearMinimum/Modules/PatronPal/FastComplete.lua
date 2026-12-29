local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-157 verified Patron fast-claim plus bounded Fast Create and auto-Fulfill experiment.
-- Shift-left-click on an eligible NPC Patron order remains the verified ClaimOrder path.
-- Fast Create is the Ryan-verified user-clicked CraftOrder path that skips Blizzard's
-- own-reagents confirmation. Auto-Fulfill is attempted exactly once, asynchronously,
-- only after that same NPC order becomes server-reported fulfillable and Blizzard's
-- native Complete button is ready. No protected Blizzard button or popup is clicked.

local rowHookInstalled = false
local hookedViews = setmetatable({}, { __mode = "k" })
local fastCreateAttempted = {}
local fastCreatePendingOrderID = nil
local autoFulfillAttempted = {}
local autoFulfillPendingOrderID = nil
local autoFulfillView = nil
local autoFulfillCheckSerial = 0
local fulfillResponseOrderID = nil

local FULFILL_RETRY_DELAY = 0.10
local FULFILL_MAX_ATTEMPTS = 30

local function OrderID(order)
    return type(order) == "table" and order.orderID or nil
end

local function SameOrderID(left, right)
    return left ~= nil and right ~= nil and left == right
end

local function ResultOk(result)
    return Enum and Enum.CraftingOrderResult and result == Enum.CraftingOrderResult.Ok
end

local function IsNpcCreatedOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderType and Enum.CraftingOrderState
        and order.orderType == Enum.CraftingOrderType.Npc
        and order.orderState == Enum.CraftingOrderState.Created
        and order.isRecraft ~= true
end

local function IsNpcClaimedOrder(order)
    return type(order) == "table"
        and Enum and Enum.CraftingOrderType and Enum.CraftingOrderState
        and order.orderType == Enum.CraftingOrderType.Npc
        and order.orderState == Enum.CraftingOrderState.Claimed
        and order.isRecraft ~= true
end

local function IsNpcClaimedCraftableOrder(order)
    return IsNpcClaimedOrder(order) and order.isFulfillable ~= true
end

local function IsNpcFulfillableOrder(order)
    return IsNpcClaimedOrder(order) and order.isFulfillable == true
end

local function FrameShown(frame)
    if not (frame and type(frame.IsShown) == "function") then return false end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function ButtonReady(button)
    if not (button and type(button.IsShown) == "function" and type(button.IsEnabled) == "function") then
        return false
    end
    local okShown, shown = pcall(button.IsShown, button)
    local okEnabled, enabled = pcall(button.IsEnabled, button)
    return okShown and shown == true and okEnabled and enabled == true
end

local function GetProfession()
    local api = _G and _G.C_TradeSkillUI
    if not (api and type(api.GetChildProfessionInfo) == "function") then return nil end
    local ok, info = pcall(api.GetChildProfessionInfo)
    if not ok or type(info) ~= "table" then return nil end
    return info.profession
end

local function PrintExperiment(text)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if diagnostics and type(diagnostics.Event) == "function" then
        pcall(diagnostics.Event, diagnostics, "patron_fast_craft", "legacy_trace", { detail = tostring(text) })
    end
end

local function ClearAutoFulfillPending(orderID)
    if orderID == nil or SameOrderID(autoFulfillPendingOrderID, orderID) then
        autoFulfillPendingOrderID = nil
        autoFulfillView = nil
        autoFulfillCheckSerial = autoFulfillCheckSerial + 1
    end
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

local function CanFastCreate(view)
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return false end
    if not (view and FrameShown(view) and IsNpcClaimedCraftableOrder(view.order)) then return false end
    if type(view.CraftOrder) ~= "function" then return false end
    if type(view.reagentSlotProvidedByCustomer) ~= "table" then return false end
    if not ButtonReady(view.CreateButton) then return false end
    if not TransactionReady(view) then return false end
    return true
end

local function UpdateFastCreateButton(view)
    local button = view and view.BearMinimumFastCreateButton
    if not button then return end

    if not CanFastCreate(view) then
        button:Hide()
        return
    end

    local orderID = OrderID(view.order)
    button:Show()
    button:SetEnabled(orderID ~= nil and fastCreateAttempted[orderID] ~= true)
end

local TryAutoFulfill

local function ScheduleAutoFulfill(view, orderID, attempt)
    if not (C_Timer and type(C_Timer.After) == "function") then return end
    local serial = autoFulfillCheckSerial
    C_Timer.After(FULFILL_RETRY_DELAY, function()
        if serial ~= autoFulfillCheckSerial then return end
        TryAutoFulfill(view, orderID, attempt)
    end)
end

TryAutoFulfill = function(view, orderID, attempt)
    if not SameOrderID(autoFulfillPendingOrderID, orderID) then return end
    if autoFulfillAttempted[orderID] then return end
    if not (view and FrameShown(view)) then
        PrintExperiment("AUTO_FULFILL_STOP view_not_shown order=" .. tostring(orderID))
        ClearAutoFulfillPending(orderID)
        return
    end

    local api = _G and _G.C_CraftingOrders
    if not (api and type(api.GetClaimedOrder) == "function" and type(api.FulfillOrder) == "function") then
        PrintExperiment("AUTO_FULFILL_STOP api_unavailable order=" .. tostring(orderID))
        ClearAutoFulfillPending(orderID)
        return
    end

    local okClaimed, claimedOrder = pcall(api.GetClaimedOrder)
    local viewOrder = view.order
    local ready = okClaimed
        and SameOrderID(OrderID(claimedOrder), orderID)
        and SameOrderID(OrderID(viewOrder), orderID)
        and IsNpcFulfillableOrder(claimedOrder)
        and IsNpcFulfillableOrder(viewOrder)
        and ButtonReady(view.CompleteOrderButton)

    if not ready then
        if attempt < FULFILL_MAX_ATTEMPTS then
            ScheduleAutoFulfill(view, orderID, attempt + 1)
        else
            PrintExperiment("AUTO_FULFILL_NOT_READY order=" .. tostring(orderID))
            ClearAutoFulfillPending(orderID)
        end
        return
    end

    local profession = GetProfession()
    if not profession then
        PrintExperiment("AUTO_FULFILL_STOP profession_unavailable order=" .. tostring(orderID))
        ClearAutoFulfillPending(orderID)
        return
    end

    autoFulfillAttempted[orderID] = true
    fulfillResponseOrderID = orderID
    autoFulfillCheckSerial = autoFulfillCheckSerial + 1

    PrintExperiment("AUTO_FULFILL_DISPATCH order=" .. tostring(orderID))
    local ok, err = pcall(api.FulfillOrder, orderID, "", profession)
    if ok then
        PrintExperiment("AUTO_FULFILL_RETURNED order=" .. tostring(orderID))
    else
        fulfillResponseOrderID = nil
        PrintExperiment("AUTO_FULFILL_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
        ClearAutoFulfillPending(orderID)
    end
end

local function ArmAutoFulfill(view, orderID)
    if not orderID or autoFulfillAttempted[orderID] then return end
    autoFulfillPendingOrderID = orderID
    autoFulfillView = view
    autoFulfillCheckSerial = autoFulfillCheckSerial + 1
end

local function RunFastCreate(view)
    if not CanFastCreate(view) then return end

    local orderID = OrderID(view.order)
    if not orderID or fastCreateAttempted[orderID] then return end

    fastCreateAttempted[orderID] = true
    fastCreatePendingOrderID = orderID
    ArmAutoFulfill(view, orderID)
    UpdateFastCreateButton(view)

    PrintExperiment("FAST_CREATE_DISPATCH order=" .. tostring(orderID))
    local ok, err = pcall(view.CraftOrder, view)
    if ok then
        PrintExperiment("FAST_CREATE_RETURNED order=" .. tostring(orderID))
    else
        fastCreatePendingOrderID = nil
        ClearAutoFulfillPending(orderID)
        PrintExperiment("FAST_CREATE_PCALL_ERROR order=" .. tostring(orderID) .. " error=" .. tostring(err))
    end
end

local function EnsureFastCreateButton(view)
    if not view or view.BearMinimumFastCreateButton then return end
    if type(CreateFrame) ~= "function" or not view.CreateButton then return end

    local button = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    button:SetSize(110, 22)
    button:SetText("Fast Create")
    button:SetPoint("BOTTOM", view.CreateButton, "TOP", 0, 8)
    if type(button.SetFrameLevel) == "function" and type(view.CreateButton.GetFrameLevel) == "function" then
        button:SetFrameLevel(view.CreateButton:GetFrameLevel() + 5)
    end
    button:SetScript("OnClick", function()
        RunFastCreate(view)
    end)
    button:Hide()
    view.BearMinimumFastCreateButton = button
end

local function InstallViewHooks(view)
    if not view then return false end
    EnsureFastCreateButton(view)

    if hookedViews[view] then
        UpdateFastCreateButton(view)
        return true
    end

    if type(hooksecurefunc) ~= "function" then return false end
    if type(view.SetOrderState) ~= "function" or type(view.UpdateCreateButton) ~= "function" or type(view.SetOrder) ~= "function" then
        return false
    end

    local okState = pcall(hooksecurefunc, view, "SetOrderState", function(frame)
        UpdateFastCreateButton(frame)
    end)
    local okCreate = pcall(hooksecurefunc, view, "UpdateCreateButton", function(frame)
        UpdateFastCreateButton(frame)
    end)
    local okOrder = pcall(hooksecurefunc, view, "SetOrder", function(frame)
        UpdateFastCreateButton(frame)
    end)

    if okState and okCreate and okOrder then
        hookedViews[view] = true
        UpdateFastCreateButton(view)
        return true
    end

    return false
end

local function AfterOrderRowClick(row, button)
    if button ~= "LeftButton" then return end

    local page = row and row.pageFrame
    local view = page and page.OrderView
    if view then
        InstallViewHooks(view)
    end

    if type(IsShiftKeyDown) ~= "function" or IsShiftKeyDown() ~= true then return end
    if type(CPP_IsEnabled) == "function" and CPP_IsEnabled() ~= true then return end

    local order = row and row.option
    if not IsNpcCreatedOrder(order) then return end
    if not (view and FrameShown(view) and type(view.order) == "table") then return end
    if not SameOrderID(OrderID(view.order), OrderID(order)) then return end

    local startButton = view.OrderInfo and view.OrderInfo.StartOrderButton
    if not ButtonReady(startButton) then return end

    local profession = GetProfession()
    local api = _G and _G.C_CraftingOrders
    if not (profession and api and type(api.ClaimOrder) == "function") then return end

    pcall(api.ClaimOrder, OrderID(order), profession)
end

local function InstallRowHook()
    if rowHookInstalled then return true end
    local mixin = _G and _G.ProfessionsCrafterOrderListElementMixin
    if not (type(mixin) == "table" and type(mixin.OnClick) == "function" and type(hooksecurefunc) == "function") then
        return false
    end

    local ok = pcall(hooksecurefunc, mixin, "OnClick", AfterOrderRowClick)
    if ok then rowHookInstalled = true end
    return rowHookInstalled
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")
eventFrame:RegisterEvent("TRADE_SKILL_CLOSE")
eventFrame:RegisterEvent("CRAFTINGORDERS_CRAFT_ORDER_RESPONSE")
eventFrame:RegisterEvent("CRAFTINGORDERS_CLAIMED_ORDER_UPDATED")
eventFrame:RegisterEvent("CRAFTINGORDERS_CLAIMED_ORDER_REMOVED")
eventFrame:RegisterEvent("CRAFTINGORDERS_FULFILL_ORDER_RESPONSE")
eventFrame:RegisterEvent("UPDATE_TRADESKILL_CAST_STOPPED")
eventFrame:RegisterEvent("ADDON_ACTION_BLOCKED")
eventFrame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == "Blizzard_Professions" then
            InstallRowHook()
        end
        return
    end

    if event == "CRAFTINGORDERS_CRAFT_ORDER_RESPONSE" then
        local result, orderID = ...
        if SameOrderID(fastCreatePendingOrderID, orderID) then
            PrintExperiment("FAST_CREATE_RESPONSE result=" .. tostring(result) .. " order=" .. tostring(orderID))
            fastCreatePendingOrderID = nil
            if not ResultOk(result) then
                ClearAutoFulfillPending(orderID)
            else
                ScheduleAutoFulfill(autoFulfillView, orderID, 1)
            end
        end
        return
    end

    if event == "CRAFTINGORDERS_CLAIMED_ORDER_UPDATED" then
        local orderID = ...
        if SameOrderID(autoFulfillPendingOrderID, orderID) then
            ScheduleAutoFulfill(autoFulfillView, orderID, 1)
        end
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
            PrintExperiment("AUTO_FULFILL_RESPONSE result=" .. tostring(result) .. " order=" .. tostring(orderID))
            fulfillResponseOrderID = nil
            ClearAutoFulfillPending(orderID)
        end
        return
    end

    if event == "CRAFTINGORDERS_CLAIMED_ORDER_REMOVED" then
        if autoFulfillPendingOrderID then
            ClearAutoFulfillPending(autoFulfillPendingOrderID)
        end
        fulfillResponseOrderID = nil
        return
    end

    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local addonName = ...
        if addonName == "BearMinimum" then
            PrintExperiment(event)
        end
        return
    end

    if event == "TRADE_SKILL_CLOSE" then
        fastCreatePendingOrderID = nil
        fulfillResponseOrderID = nil
        ClearAutoFulfillPending(nil)
        return
    end

    InstallRowHook()
end)

InstallRowHook()
