-- BearMinimum: synchronized Auction House transaction presentation (CS-149).
-- Keeps Buy/Sell controls visually aligned with Blizzard transaction completion,
-- removes the obsolete manual Check Prices surface, and keeps price readiness in
-- the utility-panel title bar without changing AuctionActions transaction semantics.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local PriceControl = BearMinimum.CraftCache.NativeAuctionPriceControl or {}
BearMinimum.CraftCache.NativeAuctionPriceControl = PriceControl
BearMinimum.CraftCache.NativeBagAuctionTransactionUX = PriceControl

local BUY_VISUAL_TIMEOUT_SECONDS = 13
local SELL_VISUAL_TIMEOUT_SECONDS = 9
local PREVIEW_FIXED_HEIGHT = 39
local BUY_PENDING_RECHECK_SECONDS = 7.25

local buyVisualPending = false
local sellVisualPending = false
local buyVisualGeneration = 0
local sellVisualGeneration = 0
local buyVisualSnapshot
local sellVisualSnapshot
local lastSellInvocationAccepted = false
local lastPanel
local lastState = {}

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function SetButtonEnabled(button, enabled)
    if not button then return end
    if enabled then button:Enable() else button:Disable() end
end

local function RefreshAuctionControlsSoon(delay)
    local function run()
        local controls = BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.NativeAuctionControls
        if type(controls) == "table" and type(controls.Refresh) == "function" then
            controls.Refresh()
        end
    end
    local wait = tonumber(delay or 0) or 0
    C_Timer.After(wait, run)
end

local function ClearBuyVisualPending()
    buyVisualPending = false
    buyVisualSnapshot = nil
    buyVisualGeneration = buyVisualGeneration + 1
end

local function ClearSellVisualPending()
    sellVisualPending = false
    sellVisualSnapshot = nil
    sellVisualGeneration = sellVisualGeneration + 1
end

local BuyPendingNow

local function BeginBuyVisualPending()
    buyVisualPending = true
    buyVisualGeneration = buyVisualGeneration + 1
    local generation = buyVisualGeneration
    C_Timer.After(BUY_PENDING_RECHECK_SECONDS, function()
        if buyVisualPending ~= true or generation ~= buyVisualGeneration then return end
        if not BuyPendingNow() then
            ClearBuyVisualPending()
            RefreshAuctionControlsSoon(0)
        end
    end)
    C_Timer.After(BUY_VISUAL_TIMEOUT_SECONDS, function()
        if buyVisualPending ~= true or generation ~= buyVisualGeneration then return end
        ClearBuyVisualPending()
        RefreshAuctionControlsSoon(0)
    end)
end

local function BeginSellVisualPending()
    sellVisualPending = true
    sellVisualGeneration = sellVisualGeneration + 1
    local generation = sellVisualGeneration
    C_Timer.After(SELL_VISUAL_TIMEOUT_SECONDS, function()
        if sellVisualPending ~= true or generation ~= sellVisualGeneration then return end
        ClearSellVisualPending()
        RefreshAuctionControlsSoon(0)
    end)
end

local function CopyLines(lines)
    local copy = {}
    for index, value in ipairs(type(lines) == "table" and lines or {}) do copy[index] = value end
    return copy
end

local function CaptureQueueVisual(button, preview, count)
    local snapshot = {
        count = math.max(1, tonumber(count or 0) or 0),
        buttonText = button and button.GetText and tostring(button:GetText() or "") or "",
        tooltipTitle = preview and preview.tooltipTitle or nil,
        tooltipLines = CopyLines(preview and preview.tooltipLines),
        rowTexts = {},
    }
    for index, row in ipairs(preview and preview.rows or {}) do
        snapshot.rowTexts[index] = row and row.GetText and tostring(row:GetText() or "") or ""
    end
    return snapshot
end

local function RestoreQueueVisual(preview, snapshot)
    if not preview or type(snapshot) ~= "table" then return end
    for index, row in ipairs(preview.rows or {}) do
        if row and row.SetText then row:SetText(snapshot.rowTexts[index] or "") end
    end
    preview.tooltipTitle = snapshot.tooltipTitle
    preview.tooltipLines = CopyLines(snapshot.tooltipLines)
    preview:EnableMouse(#preview.tooltipLines > 0)
    preview:Show()
end

BuyPendingNow = function()
    if type(CCACHE_GetAuctionBuyPendingPurchase) ~= "function" then return false end
    local ok, pending = pcall(CCACHE_GetAuctionBuyPendingPurchase)
    return ok and type(pending) == "table"
end

local function SellHandoffAccepted()
    if type(CCACHE_GetAuctionSellStatusText) ~= "function" then return false end
    local ok, status = pcall(CCACHE_GetAuctionSellStatusText)
    return ok and type(status) == "string" and status:find("Posted ", 1, true) == 1
end

local function InstallSellInvocationObserver()
    if PriceControl.CS149SellInvocationObserved or type(CCACHE_RunAuctionSellNextPost) ~= "function" then return end
    local originalRunSell = CCACHE_RunAuctionSellNextPost
    CCACHE_RunAuctionSellNextPost = function(...)
        lastSellInvocationAccepted = false
        local result = originalRunSell(...)
        lastSellInvocationAccepted = result == true
        return result
    end
    PriceControl.CS149SellInvocationObserved = true
end

local function PricesReady(state)
    state = type(state) == "table" and state or {}
    if state.ahOpen ~= true then return false end

    if type(CCACHE_GetAuctionScanSearchSummary) == "function" then
        local ok, summary = pcall(CCACHE_GetAuctionScanSearchSummary)
        if ok and type(summary) == "table" then
            local queued = tonumber(summary.queued or 0) or 0
            local priced = tonumber(summary.priced or 0) or 0
            local skipped = tonumber(summary.skipped or 0) or 0
            local remaining = tonumber(summary.remaining or 0) or 0
            local pending = tonumber(summary.pending or 0) or 0
            if type(summary.awaiting) == "table" or remaining > 0 or pending > 0 then return false end
            if queued > 0 then return (priced + skipped) >= queued end
        end
    end

    local text = tostring(state.statusText or "")
    return text:find("Checking", 1, true) == nil
end

local function TitleStatusText(text)
    text = tostring(text or "")
    local current, total = text:match("^Checking prices %((%d+)/(%d+)%)$")
    if current and total then return "Checking " .. current .. "/" .. total end
    if text == "Prices ready" then return "Prices Ready" end
    return text
end

local function ConfigureTitleBar(panel, controls, state)
    if not panel or type(controls) ~= "table" then return end

    local title = panel.TitleContainer and panel.TitleContainer.TitleText or panel.TitleText
    if title then
        title:ClearAllPoints()
        title:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -8)
        title:SetPoint("TOPRIGHT", panel, "TOPLEFT", 84, -8)
        if title.SetJustifyH then title:SetJustifyH("LEFT") end
        if title.SetText then title:SetText("BearMinimum") end
    end

    local status = controls.status
    if status then
        local text = status.GetText and status:GetText() or (state and state.statusText or "")
        text = TitleStatusText(text)
        status:SetText(text)
        status:ClearAllPoints()
        status:SetPoint("TOPLEFT", panel, "TOPLEFT", 84, -8)
        status:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -8)
        if status.SetJustifyH then status:SetJustifyH("RIGHT") end
        if state and state.ahOpen == true and text ~= "" then status:Show() else status:Hide() end
    end

    -- CS-149: price checks are automatic. The prior manual button is intentionally
    -- retired; price readiness is now passive title-bar state only.
    local checkButton = panel.BearMinimumCheckPricesButton
    if checkButton then
        checkButton:Hide()
        checkButton:Disable()
    end

    -- The price status no longer consumes a separate content row, so the action
    -- controls keep the same vertical origin while checking and when ready.
    local nativeBags = BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityStatusVisible) == "function" then
        nativeBags.SetUtilityStatusVisible(panel, false)
    end
end

local function StabilizeQueueGeometry(panel, controls)
    if not panel or type(controls) ~= "table" then return end
    local delta = 0
    for _, preview in ipairs({ controls.buyPreview, controls.sellPreview }) do
        if SafeShown(preview) and preview.GetHeight and preview.SetHeight then
            local current = tonumber(preview:GetHeight() or 0) or 0
            if current ~= PREVIEW_FIXED_HEIGHT then
                preview:SetHeight(PREVIEW_FIXED_HEIGHT)
                delta = delta + (PREVIEW_FIXED_HEIGHT - current)
            end
        end
    end

    if delta == 0 then return end
    local nativeBags = BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.NativeBags
    if type(nativeBags) ~= "table"
        or type(nativeBags.GetUtilityContentFrame) ~= "function"
        or type(nativeBags.SetUtilityContentHeight) ~= "function" then return end

    local content = nativeBags.GetUtilityContentFrame(panel)
    if not (content and content.GetHeight) then return end
    local currentHeight = tonumber(content:GetHeight() or 0) or 0
    nativeBags.SetUtilityContentHeight(panel, math.max(1, currentHeight + delta))
end

local function ApplyTransactionState(panel, controls, state)
    if not panel or type(controls) ~= "table" then return end
    state = type(state) == "table" and state or {}

    local ready = PricesReady(state)
    local buyAvailable = ready
        and buyVisualPending ~= true
        and state.ahOpen == true
        and (tonumber(state.buyCount or 0) or 0) > 0
    local sellAvailable = ready
        and sellVisualPending ~= true
        and state.ahOpen == true
        and (tonumber(state.sellCount or 0) or 0) > 0

    SetButtonEnabled(controls.buy, buyAvailable and type(CCACHE_RunAuctionBuyNextPurchase) == "function")
    SetButtonEnabled(controls.skipBuy, buyAvailable and type(CCACHE_SkipAuctionBuyNext) == "function")
    SetButtonEnabled(controls.sell, sellAvailable and type(CCACHE_RunAuctionSellNextPost) == "function")
    SetButtonEnabled(controls.skipSell, sellAvailable and type(CCACHE_SkipAuctionSellNext) == "function")

    if buyVisualPending and controls.buy then controls.buy:SetText("Buying...") end
    if sellVisualPending and controls.sell then controls.sell:SetText("Posting...") end
end

local function ApplyCurrentPresentation()
    local panel = lastPanel
    local controls = panel and panel.BearMinimumAuctionControls or nil
    if not panel or type(controls) ~= "table" then return end
    ConfigureTitleBar(panel, controls, lastState)
    StabilizeQueueGeometry(panel, controls)
    ApplyTransactionState(panel, controls, lastState)
end

local function HookPanelButtons(panel)
    if not panel then return end
    local controls = panel.BearMinimumAuctionControls
    if type(controls) ~= "table" then return end

    if controls.buy and not controls.buy.BearMinimumCS149Hooked then
        controls.buy:HookScript("OnClick", function()
            if BuyPendingNow() then
                buyVisualSnapshot = CaptureQueueVisual(controls.buy, controls.buyPreview, lastState.buyCount)
                BeginBuyVisualPending()
                ApplyCurrentPresentation()
            end
        end)
        controls.buy.BearMinimumCS149Hooked = true
    end

    if controls.sell and not controls.sell.BearMinimumCS149Hooked then
        controls.sell:HookScript("OnClick", function()
            local accepted = lastSellInvocationAccepted == true
            lastSellInvocationAccepted = false
            if accepted and SellHandoffAccepted() then
                sellVisualSnapshot = CaptureQueueVisual(controls.sell, controls.sellPreview, lastState.sellCount)
                BeginSellVisualPending()
                ApplyCurrentPresentation()
            end
        end)
        controls.sell.BearMinimumCS149Hooked = true
    end
end

local function InstallAttachWrapper()
    local controls = BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.NativeAuctionControls
    if type(controls) ~= "table" or type(controls.Attach) ~= "function" or controls.BearMinimumCS149AttachWrapped then return end

    local originalAttach = controls.Attach
    controls.Attach = function(panel, ...)
        local result = originalAttach(panel, ...)
        lastPanel = panel or lastPanel
        HookPanelButtons(panel)
        ApplyCurrentPresentation()
        return result
    end
    controls.BearMinimumCS149AttachWrapped = true
end

local function InstallLayoutWrapper()
    local layout = BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) ~= "table" or type(layout.Apply) ~= "function" or layout.BearMinimumCS149Wrapped then return end

    local originalApply = layout.Apply
    layout.Apply = function(panel, controls, state)
        local actualState = type(state) == "table" and state or {}
        local effectiveState = actualState
        if buyVisualPending or sellVisualPending then
            effectiveState = {}
            for key, value in pairs(actualState) do effectiveState[key] = value end
            if buyVisualPending and type(buyVisualSnapshot) == "table" then
                effectiveState.buyCount = math.max(1, tonumber(buyVisualSnapshot.count or 1) or 1)
            end
            if sellVisualPending and type(sellVisualSnapshot) == "table" then
                effectiveState.sellCount = math.max(1, tonumber(sellVisualSnapshot.count or 1) or 1)
            end
        end

        originalApply(panel, controls, effectiveState)
        lastPanel = panel or lastPanel
        lastState = actualState
        HookPanelButtons(panel)
        if buyVisualPending then RestoreQueueVisual(controls and controls.buyPreview, buyVisualSnapshot) end
        if sellVisualPending then RestoreQueueVisual(controls and controls.sellPreview, sellVisualSnapshot) end
        ConfigureTitleBar(panel, controls, actualState)
        StabilizeQueueGeometry(panel, controls)
        ApplyTransactionState(panel, controls, actualState)
    end
    layout.BearMinimumCS149Wrapped = true
end

InstallSellInvocationObserver()
InstallAttachWrapper()
InstallLayoutWrapper()

local eventFrame = CreateFrame("Frame")
local function SafeRegisterEvent(eventName)
    if eventFrame and eventFrame.RegisterEvent then pcall(eventFrame.RegisterEvent, eventFrame, eventName) end
end

SafeRegisterEvent("AUCTION_HOUSE_SHOW")
SafeRegisterEvent("AUCTION_HOUSE_CLOSED")
SafeRegisterEvent("AUCTION_HOUSE_AUCTION_CREATED")
SafeRegisterEvent("OWNED_AUCTIONS_UPDATED")
SafeRegisterEvent("BAG_UPDATE_DELAYED")
SafeRegisterEvent("COMMODITY_PRICE_UPDATED")
SafeRegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
SafeRegisterEvent("COMMODITY_PURCHASE_FAILED")
SafeRegisterEvent("COMMODITY_PRICE_UNAVAILABLE")

eventFrame:SetScript("OnEvent", function(_, eventName)
    InstallSellInvocationObserver()
    InstallAttachWrapper()
    InstallLayoutWrapper()

    if eventName == "AUCTION_HOUSE_CLOSED" then
        ClearBuyVisualPending()
        ClearSellVisualPending()
        return
    end

    if eventName == "COMMODITY_PRICE_UPDATED" then
        if buyVisualPending and not BuyPendingNow() then
            ClearBuyVisualPending()
            RefreshAuctionControlsSoon(0)
        end
        return
    end

    if eventName == "COMMODITY_PURCHASE_SUCCEEDED"
        or eventName == "COMMODITY_PURCHASE_FAILED"
        or eventName == "COMMODITY_PRICE_UNAVAILABLE" then
        if buyVisualPending then
            ClearBuyVisualPending()
            RefreshAuctionControlsSoon(0)
        end
        return
    end

    if eventName == "AUCTION_HOUSE_AUCTION_CREATED"
        or eventName == "OWNED_AUCTIONS_UPDATED"
        or eventName == "BAG_UPDATE_DELAYED" then
        if sellVisualPending then
            ClearSellVisualPending()
            RefreshAuctionControlsSoon(0)
        end
        return
    end

    if eventName == "AUCTION_HOUSE_SHOW" then
        RefreshAuctionControlsSoon(0)
    end
end)
