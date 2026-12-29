-- BearMinimum: Auction controls for the Blizzard-native bag utility panel (CS-132).
-- Reuses the established CraftCache Auction queues/actions while Blizzard owns
-- the Auction House and every normal bag-item interaction.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeAuctionControls or {}
BearMinimum.CraftCache.NativeAuctionControls = Controls

local MAX_QUEUE_PREVIEW_ROWS = 3
local QUEUE_PREVIEW_TEXT_LIMIT = 25

local immediateRefreshPending = false
local immediateRefreshReconcile = false
local settledRefreshPending = false
local settledRefreshReconcile = false
local statusRefreshPending = false
local panelDiscoveryPending = false
local inventoryDirty = true
local combatRefreshPending = false
local panelDiscoveryHookInstalled = false
local controlPanel
local ScheduleRefresh
local ScheduleStatusRefresh

-- The Auction model is kept independently from the bag panel. Blizzard bag
-- show/hide/layout churn may render this model, but it must not rescan bags or
-- restart pricing merely because the player opened or closed a bag window.
local model = {
    ahOpen = false,
    buyEntries = {},
    sellItems = {},
    buyCount = 0,
    sellCount = 0,
    expectedPriceCount = 0,
    statusText = "",
    initialized = false,
    priceReady = false,
    buySignature = "",
}

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function AuctionHouseVisible()
    if type(CCACHE_IsAuctionHouseInteractionActive) == "function" then
        local ok, active = pcall(CCACHE_IsAuctionHouseInteractionActive)
        if ok then return active == true end
    end
    if type(CCACHE_IsAuctionHouseVisible) == "function" then
        local ok, visible = pcall(CCACHE_IsAuctionHouseVisible)
        if ok then return visible == true end
    end
    return SafeShown(_G and _G.AuctionHouseFrame)
end

local function ScanBags()
    if type(CCACHE_ScanBags) ~= "function" then return { items = {}, groups = {} } end
    local ok, scan = pcall(CCACHE_ScanBags)
    if not ok or type(scan) ~= "table" then return { items = {}, groups = {} } end
    scan.items = type(scan.items) == "table" and scan.items or {}
    scan.groups = type(scan.groups) == "table" and scan.groups or {}
    return scan
end

local function SellQueueRank(item)
    local route
    if type(CCACHE_GetRecommendedRoute) == "function" then
        local ok, value = pcall(CCACHE_GetRecommendedRoute, item)
        if ok then route = value end
    end
    if route == "AH" then return 10 end
    if route == "SELL" then return 20 end
    return 30
end

local function BuildSafeAuctionSellItems(scan)
    local result = {}
    if not AuctionHouseVisible() then return result end
    scan = type(scan) == "table" and scan or ScanBags()

    for _, item in ipairs(type(scan.items) == "table" and scan.items or {}) do
        if type(item) == "table" then
            local route
            if type(CCACHE_GetRecommendedRoute) == "function" then
                local okRoute, value = pcall(CCACHE_GetRecommendedRoute, item)
                if okRoute then route = value end
            end

            if route == "AH" or route == "SELL" then
                local deleteOnly = false
                if type(CCACHE_IsDeleteWorkflowItem) == "function" then
                    local okDelete, value = pcall(CCACHE_IsDeleteWorkflowItem, item)
                    deleteOnly = okDelete and value == true
                end

                if not deleteOnly then
                    local adjusted = item
                    if type(CCACHE_AdjustAuctionSellItemForRecentPosts) == "function" then
                        local okAdjusted, value = pcall(CCACHE_AdjustAuctionSellItemForRecentPosts, item)
                        if okAdjusted then adjusted = value end
                    end

                    local skipped = false
                    if type(adjusted) == "table" and type(CCACHE_AuctionSellItemSkipped) == "function" then
                        local okSkipped, value = pcall(CCACHE_AuctionSellItemSkipped, adjusted)
                        skipped = okSkipped and value == true
                    end

                    if type(adjusted) == "table" and not skipped then
                        result[#result + 1] = adjusted
                    end
                end
            end
        end
    end

    table.sort(result, function(a, b)
        local ar, br = SellQueueRank(a), SellQueueRank(b)
        if ar ~= br then return ar < br end
        local an = tostring(a and (a.name or a.link or a.itemID) or "")
        local bn = tostring(b and (b.name or b.link or b.itemID) or "")
        if an ~= bn then return an < bn end
        return (tonumber(a and a.itemID or 0) or 0) < (tonumber(b and b.itemID or 0) or 0)
    end)

    return result
end

local function GetBuyEntries(reconcileStorage)
    if not AuctionHouseVisible() then return {} end
    local reader
    if reconcileStorage == true then
        reader = CCACHE_GetAuctionBuyEntries
    else
        reader = CCACHE_PeekAuctionBuyEntries or CCACHE_GetAuctionBuyEntries
    end
    if type(reader) ~= "function" then return {} end
    local ok, entries = pcall(reader)
    return ok and type(entries) == "table" and entries or {}
end

local function BuyEntriesSignature(entries)
    local parts = { tostring(type(entries) == "table" and #entries or 0) }
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        if type(entry) == "table" then
            parts[#parts + 1] = table.concat({
                tostring(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0),
                tostring(entry.itemLevel or entry.itemLvl or 0),
                tostring(entry.quantity or entry.count or 0),
                tostring(entry.name or entry.itemName or entry.item or ""),
            }, ":")
        end
    end
    return table.concat(parts, "|")
end

local function PriceFirstCandidateCount(buyEntries, scan)
    if type(CCACHE_BuildAuctionPriceFirstEntries) ~= "function" then return 0 end
    local ok, entries = pcall(CCACHE_BuildAuctionPriceFirstEntries, buyEntries or {}, scan or {})
    if not ok or type(entries) ~= "table" then return 0 end
    return #entries
end

local function EnsurePriceFirstAutomation(buyEntries, scan)
    local expectedCount = PriceFirstCandidateCount(buyEntries, scan)
    if type(CCACHE_EnsureAuctionPriceFirstScan) == "function" then
        pcall(CCACHE_EnsureAuctionPriceFirstScan, buyEntries or {}, scan or {})
    end
    if type(CCACHE_StartAuctionPriceFirstAutomation) == "function" then
        pcall(CCACHE_StartAuctionPriceFirstAutomation)
    end
    return expectedCount
end

local function SetButtonEnabled(button, enabled)
    if not button then return end
    if enabled then button:Enable() else button:Disable() end
end

local function SetButtonTooltip(button, title, body)
    if not button then return end
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title or "BearMinimum")
        if body and body ~= "" then GameTooltip:AddLine(body, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function QueueItemName(entry)
    if type(entry) ~= "table" then return "Unknown item" end
    local name = tostring(entry.name or entry.itemName or entry.item or "")
    if name == "" and type(entry.link) == "string" then
        name = entry.link:match("%[(.-)%]") or ""
    end
    if name == "" then
        local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
        name = itemID > 0 and ("Item " .. tostring(itemID)) or "Unknown item"
    end
    return name
end

local function QueueItemQuantity(entry)
    if type(entry) ~= "table" then return 1 end
    local value = tonumber(entry.quantity or entry.count or entry.stackCount or 1) or 1
    if value < 1 then value = 1 end
    return value
end

local function QueueItemKey(entry)
    if type(entry) ~= "table" then return "unknown" end
    local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    local itemLevel = tonumber(entry.itemLevel or entry.itemLvl or 0) or 0
    return tostring(itemID) .. ":" .. tostring(itemLevel) .. ":" .. QueueItemName(entry)
end

local function BuildQueueRows(entries)
    local rows = {}
    local byKey = {}
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        if type(entry) == "table" then
            local key = QueueItemKey(entry)
            local row = byKey[key]
            if not row then
                row = { name = QueueItemName(entry), quantity = 0 }
                byKey[key] = row
                rows[#rows + 1] = row
            end
            row.quantity = row.quantity + QueueItemQuantity(entry)
        end
    end
    return rows
end

local function QueueRowText(row)
    if type(row) ~= "table" then return "" end
    local name = tostring(row.name or "Unknown item")
    local quantity = tonumber(row.quantity or 1) or 1
    if quantity > 1 then return "(" .. tostring(quantity) .. ") " .. name end
    return name
end

local function TruncateQueueText(text)
    text = tostring(text or "")
    if #text <= QUEUE_PREVIEW_TEXT_LIMIT then return text end
    return text:sub(1, QUEUE_PREVIEW_TEXT_LIMIT - 3) .. "..."
end

local function CreateQueuePreview(parent)
    local preview = CreateFrame("Frame", nil, parent)
    preview:SetSize(154, 40)
    preview:EnableMouse(false)
    preview.rows = {}

    for index = 1, MAX_QUEUE_PREVIEW_ROWS do
        local line = preview:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        line:SetPoint("TOPLEFT", preview, "TOPLEFT", 2, -((index - 1) * 13))
        line:SetPoint("RIGHT", preview, "RIGHT", -2, 0)
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        preview.rows[index] = line
    end

    preview:SetScript("OnEnter", function(self)
        if not GameTooltip or type(self.tooltipLines) ~= "table" or #self.tooltipLines <= 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.tooltipTitle or "BearMinimum queue")
        for _, text in ipairs(self.tooltipLines) do
            GameTooltip:AddLine(text, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    preview:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    return preview
end

local function SetQueuePreview(preview, entries, title)
    if not preview then return end
    local rows = BuildQueueRows(entries)
    local tooltipLines = {}

    for index = 1, MAX_QUEUE_PREVIEW_ROWS do
        local row = rows[index]
        local text = row and QueueRowText(row) or ""
        if preview.rows[index] then preview.rows[index]:SetText(TruncateQueueText(text)) end
    end

    for _, row in ipairs(rows) do
        tooltipLines[#tooltipLines + 1] = QueueRowText(row)
    end

    preview.tooltipTitle = title or "BearMinimum queue"
    preview.tooltipLines = tooltipLines
    preview:EnableMouse(#tooltipLines > 0)
end

local function PriceStatusText(expectedCount)
    if not AuctionHouseVisible() then return "" end

    local expected = tonumber(expectedCount or 0) or 0
    if type(CCACHE_GetAuctionScanSearchSummary) == "function" then
        local ok, summary = pcall(CCACHE_GetAuctionScanSearchSummary)
        if ok and type(summary) == "table" then
            local queued = tonumber(summary.queued or 0) or 0
            local priced = tonumber(summary.priced or 0) or 0
            local remaining = tonumber(summary.remaining or 0) or 0
            local pending = tonumber(summary.pending or 0) or 0
            local checking = remaining > 0 or pending > 0 or type(summary.awaiting) == "table"

            if queued > 0 and (checking or priced < queued) then
                if priced < 0 then priced = 0 end
                if priced > queued then priced = queued end
                return "Checking prices (" .. tostring(priced) .. "/" .. tostring(queued) .. ")"
            end
            if queued > 0 then return "Prices ready" end
            if expected > 0 and priced >= expected then return "Prices ready" end
        end
    end

    if expected > 0 then
        return "Checking prices (0/" .. tostring(expected) .. ")"
    end
    return ""
end

local function ApplyLayout(panel, controls, ahOpen, buyCount, sellCount, statusText)
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) == "table" and type(layout.Apply) == "function" then
        layout.Apply(panel, controls, {
            ahOpen = ahOpen == true,
            buyCount = tonumber(buyCount or 0) or 0,
            sellCount = tonumber(sellCount or 0) or 0,
            statusText = tostring(statusText or ""),
        })
        return
    end

    if controls.header then controls.header:Hide() end
    if controls.status then controls.status:SetText(statusText or "") end
    local showBuy = ahOpen == true and (tonumber(buyCount or 0) or 0) > 0
    local showSell = ahOpen == true and (tonumber(sellCount or 0) or 0) > 0
    if controls.buy then if showBuy then controls.buy:Show() else controls.buy:Hide() end end
    if controls.skipBuy then if showBuy then controls.skipBuy:Show() else controls.skipBuy:Hide() end end
    if controls.buyPreview then if showBuy then controls.buyPreview:Show() else controls.buyPreview:Hide() end end
    if controls.sell then if showSell then controls.sell:Show() else controls.sell:Hide() end end
    if controls.skipSell then if showSell then controls.skipSell:Show() else controls.skipSell:Hide() end end
    if controls.sellPreview then if showSell then controls.sellPreview:Show() else controls.sellPreview:Hide() end end
end

local function CreateUtilityButton(parent, width, label, onClick, tooltip)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetText(label or "")
    button:Hide()
    button:SetScript("OnClick", function()
        if type(onClick) == "function" then onClick() end
        if ScheduleRefresh then ScheduleRefresh(0.08, true) end
    end)
    SetButtonTooltip(button, label, tooltip)
    return button
end

local function EnsureControls(panel)
    if not panel then return false end
    if controlPanel == panel and panel.BearMinimumAuctionControls then return true end

    if panel.BearMinimumHint and panel.BearMinimumHint.Hide then panel.BearMinimumHint:Hide() end
    if panel.EnableMouse then panel:EnableMouse(true) end
    local nativeBags = BearMinimum.CraftCache.NativeBags
    local content = type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" and nativeBags.GetUtilityContentFrame(panel) or panel

    local header = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    header:SetText("")
    header:Hide()

    local status = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    status:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -40)
    status:SetPoint("RIGHT", panel, "RIGHT", -14, 0)
    status:SetJustifyH("LEFT")
    status:SetText("")

    local buy = CreateUtilityButton(content, 98, "Buy Next", function()
        if type(CCACHE_RunAuctionBuyNextPurchase) == "function" then
            CCACHE_RunAuctionBuyNextPurchase()
        end
    end, "Uses the existing CraftCache / PatronPal / Quest Buy purchase queue in Blizzard's Auction House.")

    local skipBuy = CreateUtilityButton(content, 52, "Skip", function()
        if type(CCACHE_SkipAuctionBuyNext) == "function" then CCACHE_SkipAuctionBuyNext() end
    end, "Skip the current Buy Next reagent and advance the existing CraftCache buy queue.")

    local buyPreview = CreateQueuePreview(content)
    buyPreview:Hide()

    local sell = CreateUtilityButton(content, 98, "Sell Next", function()
        local scan = ScanBags()
        local sellItems = BuildSafeAuctionSellItems(scan)
        if type(CCACHE_RunAuctionSellNextPost) == "function" then
            CCACHE_RunAuctionSellNextPost(sellItems)
        end
    end, "Post the next safe AH-routed CraftCache item. Delete-only items are intentionally excluded from this compact control.")

    local skipSell = CreateUtilityButton(content, 52, "Skip", function()
        local scan = ScanBags()
        local sellItems = BuildSafeAuctionSellItems(scan)
        if type(CCACHE_SkipAuctionSellNext) == "function" then
            CCACHE_SkipAuctionSellNext(sellItems)
        end
    end, "Skip the current safe Sell Next item and leave it in your bags.")

    local sellPreview = CreateQueuePreview(content)
    sellPreview:Hide()

    panel.BearMinimumAuctionControls = {
        header = header,
        status = status,
        buy = buy,
        skipBuy = skipBuy,
        buyPreview = buyPreview,
        sell = sell,
        skipSell = skipSell,
        sellPreview = sellPreview,
    }
    controlPanel = panel
    return true
end

local function ResetModel()
    model.ahOpen = false
    model.buyEntries = {}
    model.sellItems = {}
    model.buyCount = 0
    model.sellCount = 0
    model.expectedPriceCount = 0
    model.statusText = ""
end

local function ApplyModelToPanel(panel)
    if not SafeShown(panel) or not EnsureControls(panel) then return end
    if InCombatLockdown and InCombatLockdown() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false
    local controls = panel.BearMinimumAuctionControls

    controls.status:SetText(model.statusText or "")
    controls.buy:SetText(model.buyCount > 0 and ("Buy Next (" .. tostring(model.buyCount) .. ")") or "Buy Next")
    controls.sell:SetText(model.sellCount > 0 and ("Sell Next (" .. tostring(model.sellCount) .. ")") or "Sell Next")
    SetQueuePreview(controls.buyPreview, model.buyEntries, "Buy queue")
    SetQueuePreview(controls.sellPreview, model.sellItems, "Sell queue")

    local buyReady = model.ahOpen and model.buyCount > 0 and type(CCACHE_RunAuctionBuyNextPurchase) == "function"
    local sellReady = model.ahOpen and model.sellCount > 0 and type(CCACHE_RunAuctionSellNextPost) == "function"
    SetButtonEnabled(controls.buy, buyReady)
    SetButtonEnabled(controls.skipBuy, model.ahOpen and model.buyCount > 0 and type(CCACHE_SkipAuctionBuyNext) == "function")
    SetButtonEnabled(controls.sell, sellReady)
    SetButtonEnabled(controls.skipSell, model.ahOpen and model.sellCount > 0 and type(CCACHE_SkipAuctionSellNext) == "function")

    ApplyLayout(panel, controls, model.ahOpen, model.buyCount, model.sellCount, model.statusText)
end

local function RefreshControls(reconcilePrices)
    local ahOpen = AuctionHouseVisible()
    if not ahOpen then
        -- Closing the Auction House is presentation-only. Keep the last
        -- reconciled queues so a later reopen does not rescan unchanged bags.
        model.ahOpen = false
        model.statusText = ""
        ApplyModelToPanel(_G and _G.BearMinimumBagUtilityPanel)
        return
    end

    local peekEntries = GetBuyEntries(false)
    local peekSignature = BuyEntriesSignature(peekEntries)
    local canReuse = model.initialized == true
        and inventoryDirty ~= true
        and model.priceReady == true
        and peekSignature == model.buySignature

    if canReuse then
        model.ahOpen = true
        model.buyEntries = peekEntries
        model.buyCount = #peekEntries
        model.statusText = (model.expectedPriceCount or 0) > 0 and "Prices ready" or ""
        ApplyModelToPanel(_G and _G.BearMinimumBagUtilityPanel)
        return
    end

    local scan = ScanBags()
    local buyEntries = GetBuyEntries(true)
    local expectedPriceCount = model.expectedPriceCount
    if reconcilePrices == true then
        expectedPriceCount = EnsurePriceFirstAutomation(buyEntries, scan)
    end

    local sellItems = BuildSafeAuctionSellItems(scan)
    model.ahOpen = true
    model.buyEntries = buyEntries
    model.sellItems = sellItems
    model.buyCount = #buyEntries
    model.sellCount = #sellItems
    model.expectedPriceCount = expectedPriceCount
    model.statusText = PriceStatusText(expectedPriceCount)
    model.buySignature = BuyEntriesSignature(buyEntries)
    model.initialized = true
    model.priceReady = (#buyEntries == 0) or expectedPriceCount <= 0 or model.statusText == "Prices ready"
    inventoryDirty = false

    ApplyModelToPanel(_G and _G.BearMinimumBagUtilityPanel)
end

local function RefreshStatusOnly()
    statusRefreshPending = false
    if not model.ahOpen or not AuctionHouseVisible() then return end

    local priorStatus = tostring(model.statusText or "")
    model.statusText = PriceStatusText(model.expectedPriceCount)
    if model.statusText == "Prices ready" then model.priceReady = true end
    ApplyModelToPanel(_G and _G.BearMinimumBagUtilityPanel)

    if model.statusText == "Prices ready" and priorStatus ~= "Prices ready" then
        ScheduleRefresh(0.05, false)
    end
end

ScheduleRefresh = function(delay, reconcilePrices)
    local wait = tonumber(delay or 0) or 0
    local reconcile = reconcilePrices == true

    if wait > 0 then
        settledRefreshReconcile = settledRefreshReconcile or reconcile
        if settledRefreshPending then return end
        settledRefreshPending = true
        local function run()
            local requestedReconcile = settledRefreshReconcile
            settledRefreshPending = false
            settledRefreshReconcile = false
            RefreshControls(requestedReconcile)
        end
        C_Timer.After(wait, run)
        return
    end

    immediateRefreshReconcile = immediateRefreshReconcile or reconcile
    if immediateRefreshPending then return end
    immediateRefreshPending = true
    local function run()
        local requestedReconcile = immediateRefreshReconcile
        immediateRefreshPending = false
        immediateRefreshReconcile = false
        RefreshControls(requestedReconcile)
    end
    C_Timer.After(0, run)
end

ScheduleStatusRefresh = function(delay)
    if statusRefreshPending then return end
    statusRefreshPending = true
    local wait = tonumber(delay or 0) or 0
    C_Timer.After(wait, RefreshStatusOnly)
end

function Controls.Attach(panel)
    if not panel or not EnsureControls(panel) then return end
    local controls = panel.BearMinimumAuctionControls

    if not controls.lifecycleHooked and type(panel.HookScript) == "function" then
        panel:HookScript("OnShow", function(shownPanel)
            -- Rendering cached state is intentionally the only Auction work tied
            -- to bag-panel visibility. Do not scan bags or restart price checks.
            ApplyModelToPanel(shownPanel)
            ScheduleStatusRefresh(0)
        end)
        controls.lifecycleHooked = true
    end

    if SafeShown(panel) then
        ApplyModelToPanel(panel)
    end
end

_G.BearMinimumAuctionControlsRefresh = function() return Controls.Refresh() end
function Controls.Refresh()
    inventoryDirty = true
    ScheduleRefresh(0, true)
end

local function DiscoverUtilityPanel()
    panelDiscoveryPending = false
    if controlPanel then return end
    local panel = _G and _G.BearMinimumBagUtilityPanel
    if panel then Controls.Attach(panel) end
end

local function ScheduleUtilityPanelDiscovery()
    if controlPanel or panelDiscoveryPending then return end
    panelDiscoveryPending = true
    C_Timer.After(0, DiscoverUtilityPanel)
end

local function InstallUtilityPanelDiscoveryHook()
    if panelDiscoveryHookInstalled or type(hooksecurefunc) ~= "function" then return end
    local hooked = false

    if type(UpdateContainerFrameAnchors) == "function" then
        hooksecurefunc("UpdateContainerFrameAnchors", ScheduleUtilityPanelDiscovery)
        hooked = true
    end
    if type(ContainerFrame_GenerateFrame) == "function" then
        hooksecurefunc("ContainerFrame_GenerateFrame", ScheduleUtilityPanelDiscovery)
        hooked = true
    end
    if hooked then panelDiscoveryHookInstalled = true end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
eventFrame:RegisterEvent("AUCTION_HOUSE_CLOSED")
eventFrame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
eventFrame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName)
    InstallUtilityPanelDiscoveryHook()
    ScheduleUtilityPanelDiscovery()

    if eventName == "COMMODITY_SEARCH_RESULTS_UPDATED" or eventName == "ITEM_SEARCH_RESULTS_UPDATED" then
        ScheduleStatusRefresh(0.03)
        return
    end

    if eventName == "PLAYER_REGEN_ENABLED" then
        if combatRefreshPending then ScheduleRefresh(0, false) end
        return
    elseif eventName == "AUCTION_HOUSE_SHOW" then
        ScheduleRefresh(0, true)
    elseif eventName == "AUCTION_HOUSE_CLOSED" then
        model.ahOpen = false
        model.statusText = ""
        ApplyModelToPanel(_G and _G.BearMinimumBagUtilityPanel)
    elseif eventName == "BAG_UPDATE_DELAYED" then
        inventoryDirty = true
        if AuctionHouseVisible() then ScheduleRefresh(0.12, true) end
    else
        ScheduleRefresh(0, false)
    end
end)

InstallUtilityPanelDiscoveryHook()
ScheduleUtilityPanelDiscovery()
