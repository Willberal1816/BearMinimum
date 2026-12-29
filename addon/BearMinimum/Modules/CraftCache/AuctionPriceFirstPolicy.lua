-- BearMinimum CS-158: transaction-owned Auction House price-first policy.
--
-- The bag presentation group "Auction" is shared by both AH and Vendor routes.
-- Price-first research must therefore use the authoritative recommended route,
-- never the presentation group. The active scan is also reconciled when a later
-- restored Buy/Sell transaction queue is missing from an already-running scan.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Policy = BearMinimum.CraftCache.AuctionPriceFirstPolicy or {}
BearMinimum.CraftCache.AuctionPriceFirstPolicy = Policy

Policy.OriginalBuildAuctionPriceFirstEntries = Policy.OriginalBuildAuctionPriceFirstEntries or CCACHE_BuildAuctionPriceFirstEntries
Policy.OriginalEnsureAuctionPriceFirstScan = Policy.OriginalEnsureAuctionPriceFirstScan or CCACHE_EnsureAuctionPriceFirstScan

local function DiagnosticEvent(action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event("auction", action, fields)
    end
end

local function CandidateVariantKey(entry)
    if type(entry) ~= "table" then return nil end
    local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    local itemLevel = tonumber(entry.itemLevel or entry.itemLvl or 0) or 0
    local equipLoc = tostring(entry.equipLoc or "")
    local classID = tonumber(entry.classID or -1) or -1
    if itemID > 0 and itemLevel > 0 and (equipLoc ~= "" or classID == 2 or classID == 4) then
        return "variant:" .. tostring(itemID) .. ":" .. tostring(itemLevel)
    end
    return nil
end

local function CandidateKey(entry)
    if type(entry) ~= "table" then return nil end
    local variantKey = CandidateVariantKey(entry)
    if variantKey then return variantKey end
    local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    if itemID > 0 then return "id:" .. tostring(itemID) end
    local name = tostring(entry.name or entry.itemName or entry.item or "")
    if name ~= "" then return "name:" .. name:lower() end
    return nil
end

local function HasDecisionPrice(entry)
    if type(entry) ~= "table" or type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return false end
    local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, entry.itemID, entry.name, entry.itemLevel)
    local price = ok and type(info) == "table" and tonumber(info.price or 0) or 0
    if not (ok and type(info) == "table" and info.hasPrice == true and price > 0) then return false end
    if type(CCACHE_AuctionPriceReadyForDecision) == "function" then
        local okReady, ready = pcall(CCACHE_AuctionPriceReadyForDecision, entry.itemID, entry.name, entry.itemLevel)
        return okReady and ready == true
    end
    return true
end

local function IsAuctionable(entry)
    if type(entry) ~= "table" then return false end
    if entry.itemID and type(CCACHE_IsProtected) == "function" and CCACHE_IsProtected(entry.itemID, entry) then return false end
    if entry.isQuestItem == true or entry.isBound == true then return false end
    if type(CCACHE_IsAutoProtectedItem) == "function" then
        local okProtected, protected = pcall(CCACHE_IsAutoProtectedItem, entry)
        if okProtected and protected == true then return false end
    end
    if type(CCACHE_IsItemAuctionable) == "function" then
        local ok, canAuction = pcall(CCACHE_IsItemAuctionable, entry)
        if ok and canAuction ~= true then return false end
    end
    return true
end

local function AddCandidate(target, seen, entry, route)
    if type(target) ~= "table" or type(seen) ~= "table" or type(entry) ~= "table" then return end
    if not IsAuctionable(entry) or HasDecisionPrice(entry) then return end
    local key = CandidateKey(entry)
    if not key or seen[key] then return end
    seen[key] = true
    local count = tonumber(entry.quantity or entry.count or entry.stackCount or 1) or 1
    if count < 1 then count = 1 end
    target[#target + 1] = {
        itemID = entry.itemID or entry.itemId or entry.reagentID or entry.reagentId,
        name = entry.name or entry.itemName or entry.item,
        link = entry.link,
        texture = entry.texture,
        itemLevel = entry.itemLevel or entry.itemLvl,
        itemKey = entry.itemKey,
        classID = entry.classID,
        subclassID = entry.subclassID,
        equipLoc = entry.equipLoc,
        bindType = entry.bindType,
        isBound = entry.isBound,
        isQuestItem = entry.isQuestItem,
        quantity = count,
        count = count,
        route = route,
    }
end

local function TransactionRouteForBagItem(item)
    if type(item) ~= "table" then return nil end
    if type(CCACHE_AuctionSellItemSkipped) == "function" then
        local okSkipped, skipped = pcall(CCACHE_AuctionSellItemSkipped, item)
        if okSkipped and skipped == true then return nil end
    end
    if type(CCACHE_GetRecommendedRoute) ~= "function" then return nil end
    local ok, route = pcall(CCACHE_GetRecommendedRoute, item)
    if not ok then return nil end
    route = tostring(route or ""):upper()
    if route == "AH" then return "AH" end
    if route == "SELL" then return "SELL" end
    -- VEND, DE, BANK, KEEP, and unresolved presentation-only items do not belong
    -- in the transaction price-first queue.
    return nil
end

local function BuildBagTransactionEntries(scan, target, seen)
    scan = type(scan) == "table" and scan or (type(CCACHE_ScanBags) == "function" and CCACHE_ScanBags() or nil)
    local items = type(scan) == "table" and scan.items or nil
    if type(items) ~= "table" then return end
    for _, item in ipairs(items) do
        local route = TransactionRouteForBagItem(item)
        if route then AddCandidate(target, seen, item, route) end
    end
end

function CCACHE_BuildAuctionPriceFirstEntries(buyEntries, scan)
    local target, seen = {}, {}
    -- BUY is deliberately first: tracked crafting needs must not sit behind bag
    -- valuation work that happened to start during AH initialization.
    if type(buyEntries) == "table" then
        for _, entry in ipairs(buyEntries) do AddCandidate(target, seen, entry, "BUY") end
    end
    BuildBagTransactionEntries(scan, target, seen)
    return target
end

local function QueueRecordTerminal(record)
    if type(record) ~= "table" then return true end
    if record.capturedAt or record.skippedAt or HasDecisionPrice(record) then return true end
    local status = tostring(record.searchStatus or "")
    return status == "captured"
        or status == "no-results-cached"
        or status == "timeout"
        or status == "failed"
end

local function ActiveSummary()
    if type(CCACHE_GetAuctionScanSearchSummary) ~= "function" then return false end
    local ok, summary = pcall(CCACHE_GetAuctionScanSearchSummary)
    if not ok or type(summary) ~= "table" then return false end
    if type(summary.awaiting) == "table" then return true end
    return (tonumber(summary.remaining or 0) or 0) > 0
        or (tonumber(summary.pending or 0) or 0) > 0
end

local function CurrentQueue()
    if type(CCACHE_GetAuctionScanQueue) ~= "function" then return {} end
    local ok, queue = pcall(CCACHE_GetAuctionScanQueue)
    return ok and type(queue) == "table" and queue or {}
end

local function ReconcileReason(desired, current)
    local desiredKeys, currentKeys = {}, {}
    for _, entry in ipairs(type(desired) == "table" and desired or {}) do
        local key = CandidateKey(entry)
        if key then desiredKeys[key] = true end
    end

    for _, record in ipairs(type(current) == "table" and current or {}) do
        local key = CandidateKey(record)
        if key then currentKeys[key] = true end
        if not QueueRecordTerminal(record) and (not key or desiredKeys[key] ~= true) then
            return "stale-nontransaction-record"
        end
    end

    for key in pairs(desiredKeys) do
        if currentKeys[key] ~= true then return "missing-transaction-record" end
    end
    return nil
end

function CCACHE_EnsureAuctionPriceFirstScan(buyEntries, scan)
    if type(CCACHE_QueueAuctionPriceScan) ~= "function" then return 0 end

    local desired = CCACHE_BuildAuctionPriceFirstEntries(buyEntries, scan)
    local active = ActiveSummary()
    local current = CurrentQueue()

    if active then
        local reason = ReconcileReason(desired, current)
        if not reason then return 0 end
        local queued = CCACHE_QueueAuctionPriceScan(desired, "CraftCache transaction price-first reconcile")
        DiagnosticEvent("price_first_queue_reconciled", {
            reason = reason,
            previous = #current,
            desired = #desired,
            queued = tonumber(queued or 0) or 0,
        })
        return tonumber(queued or 0) or 0
    end

    if #desired <= 0 then return 0 end
    if type(CCACHE_AuctionScanQueueCoversEntries) == "function" then
        local ok, covered = pcall(CCACHE_AuctionScanQueueCoversEntries, desired)
        if ok and covered == true then return 0 end
    end

    return CCACHE_QueueAuctionPriceScan(desired, "CraftCache transaction price-first preflight")
end
