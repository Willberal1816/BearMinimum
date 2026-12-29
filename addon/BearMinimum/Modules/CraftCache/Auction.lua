BearMinimum = BearMinimum or {}

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local function EnsureAuctionDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or CCACHE_DB()
    db.auction = db.auction or {}
    db.auction.buy = db.auction.buy or {}
    db.auction.buy.entries = db.auction.buy.entries or {}
    db.auction.buy.lastCapture = db.auction.buy.lastCapture or 0
    db.auction.buy.orderCount = db.auction.buy.orderCount or 0
    db.auction.sell = db.auction.sell or {}
    return db.auction
end

local function CopyPatronEntry(entry, sourceText)
    entry = type(entry) == "table" and entry or {}
    return {
        itemID = entry.itemID,
        name = entry.name,
        link = entry.link,
        texture = entry.texture,
        quantity = tonumber(entry.quantity or entry.count or 0) or 0,
        orders = tonumber(entry.orders or 0) or 0,
        tier = entry.tier,
        source = sourceText or entry.source or "BearMinimum",
        capturedQuantity = tonumber(entry.capturedQuantity or entry.quantity or entry.count or 0) or 0,
        bagResolvedQuantity = tonumber(entry.bagResolvedQuantity or 0) or 0,
        storageBaselineQuantity = tonumber(entry.storageBaselineQuantity or entry.ownedAtCapture or 0) or 0,
        storageResolvedQuantity = tonumber(entry.storageResolvedQuantity or 0) or 0,
        storageAdjusted = entry.storageAdjusted == true,
        storageSource = entry.storageSource,
        rawNeed = tonumber(entry.rawNeed or 0) or 0,
    }
end

local function NormalizeBuyName(name)
    local text = tostring(name or "")
    if text == "" then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", " ")
    text = text:gsub("|A.-|a", " ")
    text = text:gsub("|H.-|h%[([^%]]+)%]|h", "%1")
    text = text:gsub("[%z\1-\31]", " ")
    text = text:gsub("%s+", " ")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    text = text:gsub("%s*[◇◆♦◊⟡✦✧❖]+%s*$", "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    return text:lower()
end

local function LinkDisplayName(link)
    if type(link) ~= "string" then return nil end
    local name = link:match("%[(.-)%]")
    if name and name ~= "" then return name end
    return nil
end

local function AddUniqueBagID(bags, seen, bagID)
    if type(bagID) ~= "number" or seen[bagID] then return end
    seen[bagID] = true
    bags[#bags + 1] = bagID
end

local function CurrentBagIDs()
    local bags, seen = {}, {}
    AddUniqueBagID(bags, seen, 0)
    for bag = 1, (tonumber(NUM_BAG_SLOTS or 4) or 4) do
        AddUniqueBagID(bags, seen, bag)
    end
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then
        AddUniqueBagID(bags, seen, Enum.BagIndex.ReagentBag)
    end
    return bags
end

local function ReadBagSlotInfo(bag, slot)
    if not (C_Container and C_Container.GetContainerItemInfo) then return nil end
    local result = { pcall(C_Container.GetContainerItemInfo, bag, slot) }
    if not result[1] then return nil end
    if type(result[2]) == "table" then return result[2] end
    return {
        iconFileID = result[2],
        stackCount = result[3],
        hyperlink = result[8],
        itemID = result[11],
    }
end

local function ReadBagSlotLink(bag, slot, info)
    if type(info) == "table" and info.hyperlink then return info.hyperlink end
    if C_Container and C_Container.GetContainerItemLink then
        local ok, link = pcall(C_Container.GetContainerItemLink, bag, slot)
        if ok then return link end
    end
    return nil
end

local function ResolveBagSlotID(link, info)
    local itemID = type(info) == "table" and tonumber(info.itemID or 0) or 0
    if itemID and itemID > 0 then return itemID end
    if link and C_Item and C_Item.GetItemInfoInstant then
        local ok, id = pcall(C_Item.GetItemInfoInstant, link)
        if ok and id then return tonumber(id or 0) or 0 end
    end
    if link and GetItemInfoInstant then
        local ok, id = pcall(GetItemInfoInstant, link)
        if ok and id then return tonumber(id or 0) or 0 end
    end
    return 0
end

local function BagSlotMatchesBuyEntry(entry, info, link)
    if type(entry) ~= "table" or type(info) ~= "table" then return false end
    local wantedID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    local bagID = ResolveBagSlotID(link, info)
    if wantedID > 0 and bagID > 0 and wantedID == bagID then return true end
    local wantedName = NormalizeBuyName(entry.name or entry.itemName or entry.item)
    if not wantedName then return false end
    local bagName = NormalizeBuyName(LinkDisplayName(link))
    if not bagName and bagID > 0 and C_Item and C_Item.GetItemInfo then
        local ok, name = pcall(C_Item.GetItemInfo, bagID)
        if ok then bagName = NormalizeBuyName(name) end
    end
    if not bagName and bagID > 0 and GetItemInfo then
        local ok, name = pcall(GetItemInfo, bagID)
        if ok then bagName = NormalizeBuyName(name) end
    end
    return bagName ~= nil and bagName == wantedName
end

local function CountOwnedBuyEntryInBags(entry)
    if type(entry) ~= "table" or not (C_Container and C_Container.GetContainerNumSlots) then return nil end
    local owned = 0
    for _, bag in ipairs(CurrentBagIDs()) do
        local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
        slots = ok and tonumber(slots or 0) or 0
        for slot = 1, slots do
            local info = ReadBagSlotInfo(bag, slot)
            if info then
                local link = ReadBagSlotLink(bag, slot, info)
                if BagSlotMatchesBuyEntry(entry, info, link) then
                    owned = owned + (tonumber(info.stackCount or info.count or 1) or 1)
                end
            end
        end
    end
    return owned
end

local function ClampCount(value)
    value = tonumber(value) or 0
    if value < 0 then return 0 end
    return value
end

local function CountOwnedBuyEntryInCraftingSources(entry)
    if type(entry) ~= "table" then return nil end
    if BearMinimum and BearMinimum.PatronPal and type(BearMinimum.PatronPal.GetInventoryCounts) == "function" then
        local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or nil
        if itemID and itemID <= 0 then itemID = nil end
        local name = entry.name or entry.itemName or entry.item
        local ok, counts = pcall(BearMinimum.PatronPal.GetInventoryCounts, itemID, name)
        if ok and type(counts) == "table" then
            local splitTotal = ClampCount(counts.bags) + ClampCount(counts.bank) + ClampCount(counts.reagentBank) + ClampCount(counts.warbandBank)
            local aggregateTotal = ClampCount(counts.total)
            return math.max(splitTotal, aggregateTotal), counts.source or "GetItemCount include flags"
        end
    end

    local bagOwned = CountOwnedBuyEntryInBags(entry)
    if bagOwned ~= nil then return bagOwned, "bags/reagent bag fallback" end
    return nil
end

local function ReconcileAuctionBuyEntriesWithBags(reason)
    local auctionDB = EnsureAuctionDB()
    local entries = auctionDB.buy and auctionDB.buy.entries or nil
    if type(entries) ~= "table" or #entries <= 0 then return 0 end

    local removed = 0
    for index = #entries, 1, -1 do
        local entry = entries[index]
        local needed = tonumber(entry and (entry.quantity or entry.count) or 0) or 0
        if needed > 0 then
            local owned = CountOwnedBuyEntryInCraftingSources(entry)
            local baseline = tonumber(entry.storageBaselineQuantity or entry.ownedAtCapture or 0) or 0
            local alreadyResolved = tonumber(entry.storageResolvedQuantity or entry.bagResolvedQuantity or 0) or 0
            local newlyOwned = owned and (owned - baseline - alreadyResolved) or 0
            if newlyOwned > 0 then
                if newlyOwned >= needed then
                    removed = removed + needed
                    table.remove(entries, index)
                else
                    entry.quantity = needed - newlyOwned
                    entry.count = entry.quantity
                    entry.storageResolvedQuantity = alreadyResolved + newlyOwned
                    entry.bagResolvedQuantity = entry.storageResolvedQuantity
                    removed = removed + newlyOwned
                end
            end
        end
    end

    if removed > 0 then
        auctionDB.buy.lastResolved = time and time() or 0
        auctionDB.buy.lastResolvedReason = reason or "crafting-source ownership"
    end
    return removed
end

function CCACHE_ReconcileAuctionBuyEntriesWithBags(reason)
    return ReconcileAuctionBuyEntriesWithBags(reason)
end

local function ResolveIconForBuyEntry(entry)
    if type(entry) ~= "table" or entry.texture then return end
    local itemID = tonumber(entry.itemID or 0) or 0
    if itemID <= 0 then return end
    if C_Item and type(C_Item.GetItemIconByID) == "function" then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and icon then entry.texture = icon return end
    end
    if type(GetItemIcon) == "function" then
        local ok, icon = pcall(GetItemIcon, itemID)
        if ok and icon then entry.texture = icon end
    end
end

local function ResolveBuyEntriesFromPrices(entries)
    if type(entries) ~= "table" or type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return 0 end
    local changed = 0
    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            local info = CCACHE_ReadAuctionPriceInfo(entry.itemID, entry.name, entry.itemLevel)
            if type(info) == "table" and info.hasPrice == true then
                local foundID = tonumber(info.itemID or 0) or 0
                if foundID > 0 and not entry.itemID then
                    entry.itemID = foundID
                    changed = changed + 1
                end
                if (not entry.link or entry.link == "") and info.link then entry.link = info.link end
                if (not entry.name or entry.name == "") and info.name then entry.name = info.name end
                ResolveIconForBuyEntry(entry)
            end
        end
    end
    return changed
end

function CCACHE_StageAuctionBuyEntries(entries, orderCount, sourceText, silent)
    local auctionDB = EnsureAuctionDB()
    auctionDB.buy.entries = {}
    auctionDB.buy.lastCapture = time and time() or 0
    auctionDB.buy.orderCount = tonumber(orderCount or 0) or 0

    if type(entries) == "table" then
        for _, entry in ipairs(entries) do
            local copied = CopyPatronEntry(entry, sourceText)
            if copied.quantity and copied.quantity > 0 then
                auctionDB.buy.entries[#auctionDB.buy.entries + 1] = copied
            end
        end
    end

    ResolveBuyEntriesFromPrices(auctionDB.buy.entries)
    ReconcileAuctionBuyEntriesWithBags("already covered by known crafting storage")
    if type(CCACHE_SyncAuctionBuyScanQuantities) == "function" then
        CCACHE_SyncAuctionBuyScanQuantities(auctionDB.buy.entries)
    end

    -- Staging is the authoritative queue replacement point. One coalesced
    -- refresh is sufficient for repeated Qty updates; the former unconditional
    -- delayed duplicate repainted the same staged rows a second time.
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end

    DiagnosticEvent("auction", "buy_queue_replaced", {
        entries = #auctionDB.buy.entries,
        orders = tonumber(orderCount or 0) or 0,
        scanQueue = type(auctionDB.scan) == "table" and #(auctionDB.scan.queue or {}) or 0,
        silent = silent == true,
    })
    if not silent and CCACHE_Print then
        CCACHE_Print("Captured " .. tostring(#auctionDB.buy.entries) .. " buy reagents for the CraftCache Auction tab.")
    end
    return #auctionDB.buy.entries
end

function CCACHE_NormalizeAuctionTabKey(tabKey)
    local key = tostring(tabKey or "")
    if key == "" then return "Bags" end
    return key
end

function CCACHE_PeekAuctionBuyEntries()
    local auctionDB = EnsureAuctionDB()
    if type(auctionDB.buy) == "table" and type(auctionDB.buy.entries) == "table" then
        return auctionDB.buy.entries
    end
    return {}
end

function CCACHE_GetAuctionBuyEntries()
    local auctionDB = EnsureAuctionDB()
    ResolveBuyEntriesFromPrices(auctionDB.buy.entries)
    ReconcileAuctionBuyEntriesWithBags("already covered by known crafting storage")
    if type(auctionDB.buy.entries) == "table" and #auctionDB.buy.entries > 0 then
        return auctionDB.buy.entries
    end

    return {}
end

function CCACHE_GetAuctionBuyOrderCount()
    local auctionDB = EnsureAuctionDB()
    return tonumber(auctionDB.buy.orderCount or 0) or 0
end

local function AuctionBuyEntryMatches(entry, itemID, itemName)
    if type(entry) ~= "table" then return false end
    local wantedID = tonumber(itemID or 0) or 0
    local entryID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    if wantedID > 0 and entryID > 0 and wantedID == entryID then return true end
    local wantedName = NormalizeBuyName(itemName)
    local entryName = NormalizeBuyName(entry.name or entry.itemName or entry.item)
    return wantedName ~= nil and entryName ~= nil and wantedName == entryName
end

function CCACHE_ResolveAuctionBuyEntry(itemID, itemName, quantity, reason)
    local auctionDB = EnsureAuctionDB()
    local entries = auctionDB.buy and auctionDB.buy.entries or nil
    if type(entries) ~= "table" or #entries <= 0 then return 0 end

    local remaining = tonumber(quantity or 0) or 0
    if remaining < 0 then remaining = 0 end
    local removed = 0

    for index = #entries, 1, -1 do
        local entry = entries[index]
        if AuctionBuyEntryMatches(entry, itemID, itemName) then
            local entryQuantity = tonumber(entry.quantity or entry.count or 0) or 0
            if entryQuantity <= 0 then entryQuantity = remaining > 0 and remaining or 1 end

            if remaining <= 0 or remaining >= entryQuantity then
                removed = removed + entryQuantity
                table.remove(entries, index)
                if remaining > 0 then remaining = remaining - entryQuantity end
            else
                entry.quantity = entryQuantity - remaining
                entry.count = entry.quantity
                entry.storageResolvedQuantity = (tonumber(entry.storageResolvedQuantity or entry.bagResolvedQuantity or 0) or 0) + remaining
                entry.bagResolvedQuantity = entry.storageResolvedQuantity
                removed = removed + remaining
                remaining = 0
            end

            if remaining <= 0 then break end
        end
    end

    if removed > 0 then
        auctionDB.buy.lastResolved = time and time() or 0
        auctionDB.buy.lastResolvedReason = reason or "purchase"
    end
    DiagnosticEvent("auction", removed > 0 and "buy_entry_resolved" or "buy_entry_not_found", {
        itemID = tonumber(itemID or 0) or 0,
        requested = tonumber(quantity or 0) or 0,
        removed = removed,
        remaining = type(entries) == "table" and #entries or 0,
        reason = reason or "purchase",
    })
    return removed
end


local function AuctionBuyEntryLabel(entry)
    if type(entry) ~= "table" then return "buy reagent" end
    if entry.link and entry.link ~= "" then return entry.link end
    return tostring(entry.name or entry.itemID or "buy reagent")
end

local function FindAuctionBuyEntryForSkip(entries)
    if type(entries) ~= "table" or #entries <= 0 then return nil, nil end

    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or nil
    local target = type(preview) == "table" and type(preview.next) == "table" and preview.next or nil
    if target then
        for index, entry in ipairs(entries) do
            if AuctionBuyEntryMatches(entry, target.itemID, target.name) then return entry, index end
        end
    end

    return entries[1], 1
end

local function CancelPendingAuctionBuyIfNeeded(auctionDB)
    local pending = auctionDB and auctionDB.buy and auctionDB.buy.pendingPurchase or nil
    if type(pending) ~= "table" then return end
    if C_AuctionHouse and type(C_AuctionHouse.CancelCommoditiesPurchase) == "function" then
        pcall(C_AuctionHouse.CancelCommoditiesPurchase)
    end
    auctionDB.buy.pendingPurchase = nil
end

function CCACHE_SkipAuctionBuyNext()
    local auctionDB = EnsureAuctionDB()
    local entries = auctionDB.buy and auctionDB.buy.entries or nil
    if type(entries) ~= "table" or #entries <= 0 then
        if CCACHE_Print then CCACHE_Print("No Auction Buy item is queued to skip.") end
        return false
    end

    CancelPendingAuctionBuyIfNeeded(auctionDB)

    local entry, index = FindAuctionBuyEntryForSkip(entries)
    if type(entry) ~= "table" or not index then
        if CCACHE_Print then CCACHE_Print("No Auction Buy item is queued to skip.") end
        return false
    end

    local quantity = tonumber(entry.quantity or entry.count or 0) or 0
    local itemID, name, label = entry.itemID, entry.name, AuctionBuyEntryLabel(entry)
    table.remove(entries, index)
    auctionDB.buy.lastResolved = time and time() or 0
    auctionDB.buy.lastResolvedReason = "skipped by user"

    if CCACHE_RemoveAuctionScanRecordsForItem then CCACHE_RemoveAuctionScanRecordsForItem(itemID, name, "BUY") end
    if CCACHE_Print then
        local countText = quantity > 0 and (" x" .. tostring(quantity)) or ""
        CCACHE_Print("Skipped Auction Buy item " .. label .. countText .. ". It is ignored for this Auction House session and will return next session while its source recipe remains tracked.")
    end
    return true
end

function CCACHE_CapturePatronAuctionBuy()
    if BearMinimum and BearMinimum.PatronPal and type(BearMinimum.PatronPal.BuildCraftCacheBuyEntries) == "function" then
        local ok, entries, orderCount = pcall(BearMinimum.PatronPal.BuildCraftCacheBuyEntries)
        if ok and type(entries) == "table" then
            local staged = CCACHE_StageAuctionBuyEntries(entries, orderCount, "PatronPal")
            return (tonumber(staged or 0) or 0) > 0
        end
    end

    CCACHE_StageAuctionBuyEntries({}, 0, "PatronPal")
    if CCACHE_Print then
        CCACHE_Print("No PatronPal reagent data is available yet. Open Patron Orders and refresh PatronPal first.")
    end
    return false
end

local function CandidateVariantKey(entry)
    if type(entry) ~= "table" then return nil end
    local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    local itemLevel = tonumber(entry.itemLevel or 0) or 0
    local equipLoc = tostring(entry.equipLoc or "")
    local classID = tonumber(entry.classID or -1) or -1
    if itemID > 0 and itemLevel > 0 and (equipLoc ~= "" or classID == 2 or classID == 4) then
        return "variant:" .. tostring(itemID) .. ":" .. tostring(itemLevel)
    end
    return nil
end

local function HasAuctionPrice(entry)
    if type(entry) ~= "table" or type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return false end
    local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, entry.itemID, entry.name, entry.itemLevel)
    local price = ok and type(info) == "table" and tonumber(info.price or 0) or 0
    if not (ok and type(info) == "table" and info.hasPrice == true and price > 0) then return false end
    if CCACHE_AuctionPriceReadyForDecision then return CCACHE_AuctionPriceReadyForDecision(entry.itemID, entry.name, entry.itemLevel) == true end
    return true
end

local function IsProtectedAuctionCandidate(entry)
    if type(entry) ~= "table" then return true end
    if entry.itemID and CCACHE_IsProtected and CCACHE_IsProtected(entry.itemID, entry) then return true end
    if entry.isQuestItem == true or entry.isBound == true then return true end
    return false
end

local function IsAuctionableAuctionCandidate(entry)
    if type(entry) ~= "table" then return false end
    if IsProtectedAuctionCandidate(entry) then return false end
    if CCACHE_IsItemAuctionable then
        local ok, canAuction = pcall(CCACHE_IsItemAuctionable, entry)
        if ok and canAuction ~= true then return false end
    end
    return true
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

local function AddPriceFirstCandidate(target, seen, entry, route)
    if type(target) ~= "table" or type(seen) ~= "table" or type(entry) ~= "table" then return end
    if not IsAuctionableAuctionCandidate(entry) then return end
    if HasAuctionPrice(entry) then return end
    local key = CandidateKey(entry)
    if not key or seen[key] then return end
    seen[key] = true
    local count = tonumber(entry.quantity or entry.count or 1) or 1
    target[#target + 1] = {
        itemID = entry.itemID,
        name = entry.name,
        link = entry.link,
        texture = entry.texture,
        itemLevel = entry.itemLevel,
        itemKey = entry.itemKey,
        classID = entry.classID,
        subclassID = entry.subclassID,
        equipLoc = entry.equipLoc,
        bindType = entry.bindType,
        isBound = entry.isBound,
        isQuestItem = entry.isQuestItem,
        quantity = count,
        count = count,
        route = route or entry.route or "PRICE",
    }
end

local function IsBagPriceFirstCandidate(item)
    if type(item) ~= "table" then return false end
    if type(CCACHE_AuctionSellItemSkipped) == "function" and CCACHE_AuctionSellItemSkipped(item) then return false end
    if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then return false end
    local explicitAction = CCACHE_GetItemAction and CCACHE_GetItemAction(item.itemID, item) or nil
    if explicitAction == "keep" or explicitAction == "warband" or explicitAction == "disenchant" then return false end
    if tonumber(item.quality or -1) == 0 then return false end
    if item.groupKey == "Keep" or item.groupKey == "Warband" or item.groupKey == "Disenchant" then return false end
    if explicitAction == "sell" then return true end
    if item.groupKey == "Auction" or item.groupKey == "Sell" then return true end
    if item.isCraftingReagent == true or tonumber(item.classID or -1) == 7 then return true end
    return false
end

local function BuildBagPriceFirstEntries(scan)
    local entries, seen = {}, {}
    scan = type(scan) == "table" and scan or (CCACHE_ScanBags and CCACHE_ScanBags() or nil)
    local items = type(scan) == "table" and scan.items or nil
    if type(items) ~= "table" then return entries end
    for _, item in ipairs(items) do
        if IsBagPriceFirstCandidate(item) then
            local route = item.groupKey == "Sell" and "SELL" or (item.groupKey == "Auction" and "AH" or "PRICE")
            AddPriceFirstCandidate(entries, seen, item, route)
        end
    end
    return entries
end

function CCACHE_BuildAuctionPriceFirstEntries(buyEntries, scan)
    local target, seen = {}, {}
    if type(buyEntries) == "table" then
        for _, entry in ipairs(buyEntries) do
            AddPriceFirstCandidate(target, seen, entry, "BUY")
        end
    end
    local bagEntries = BuildBagPriceFirstEntries(scan)
    for _, entry in ipairs(bagEntries) do
        AddPriceFirstCandidate(target, seen, entry, entry.route or "PRICE")
    end
    return target
end

local function ExistingPriceFirstQueueActive()
    if type(CCACHE_GetAuctionScanSearchSummary) ~= "function" then return false end
    local ok, summary = pcall(CCACHE_GetAuctionScanSearchSummary)
    if not ok or type(summary) ~= "table" then return false end
    local remaining = tonumber(summary.remaining or 0) or 0
    local pending = tonumber(summary.pending or 0) or 0
    if type(summary.awaiting) == "table" then return true end
    return remaining > 0 or pending > 0
end

function CCACHE_EnsureAuctionPriceFirstScan(buyEntries, scan)
    if type(CCACHE_QueueAuctionPriceScan) ~= "function" then return 0 end
    if ExistingPriceFirstQueueActive() then return 0 end
    local entries = CCACHE_BuildAuctionPriceFirstEntries(buyEntries, scan)
    if #entries <= 0 then return 0 end
    if type(CCACHE_AuctionScanQueueCoversEntries) == "function" and CCACHE_AuctionScanQueueCoversEntries(entries) then return 0 end
    return CCACHE_QueueAuctionPriceScan(entries, "CraftCache price-first preflight")
end

function CCACHE_StartAuctionPriceFirstAutomation()
    if type(CCACHE_ScheduleAuctionPriceFirstAutomation) == "function" then
        return CCACHE_ScheduleAuctionPriceFirstAutomation()
    end
    if type(CCACHE_SearchAndCaptureNextAuctionScanItem) == "function" then
        return CCACHE_SearchAndCaptureNextAuctionScanItem()
    end
    return false
end
