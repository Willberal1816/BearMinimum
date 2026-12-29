BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local INTERNAL_SOURCE = "BearMinimum AH scan"
local NO_PRICE_SOURCE = "No BearMinimum AH price"
local AH_RESULT_WAIT_SECONDS = 1.25
local AH_RESULT_RECHECK_SECONDS = 0.03
local AH_NEXT_SEARCH_DELAY_SECONDS = 0.01
local AH_SEARCH_RETRY_DELAY_SECONDS = 0.08
local AH_MAX_SEARCH_RETRIES = 3
local AH_ITEM_KEY_WAIT_SECONDS = 1.50
local AH_MIN_AUTOMATION_STEP_SECONDS = 0.02
local AH_FAST_CACHE_SECONDS = 15 * 60
local AH_NO_PRICE_FAST_CACHE_SECONDS = 2
local AH_FIRST_OPEN_WARMUP_SECONDS = 0.22
local AH_EVENT_RETRY_DELAY_SECONDS = 0.01
local SetScanAction

local function EnsureAuctionDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or (CCACHE_DB and CCACHE_DB() or {})
    db.auction = db.auction or {}
    db.auction.prices = db.auction.prices or {}
    db.auction.prices.byItemID = db.auction.prices.byItemID or {}
    db.auction.prices.byName = db.auction.prices.byName or {}
    db.auction.prices.byVariant = db.auction.prices.byVariant or {}
    db.auction.prices.noResultByItemID = db.auction.prices.noResultByItemID or {}
    db.auction.prices.noResultByName = db.auction.prices.noResultByName or {}
    db.auction.scan = db.auction.scan or {}
    db.auction.scan.queue = db.auction.scan.queue or {}
    db.auction.scan.lastQueued = db.auction.scan.lastQueued or 0
    db.auction.scan.lastCapture = db.auction.scan.lastCapture or 0
    db.auction.scan.captured = db.auction.scan.captured or 0
    db.auction.scan.currentIndex = tonumber(db.auction.scan.currentIndex or 1) or 1
    db.auction.scan.lastSearch = db.auction.scan.lastSearch or 0
    db.auction.scan.lastSearchItemID = db.auction.scan.lastSearchItemID or nil
    db.auction.scan.lastSearchName = db.auction.scan.lastSearchName or nil
    db.auction.scan.awaiting = type(db.auction.scan.awaiting) == "table" and db.auction.scan.awaiting or nil
    db.auction.scan.searchesSent = tonumber(db.auction.scan.searchesSent or 0) or 0
    db.auction.scan.lastAction = db.auction.scan.lastAction or "No AH scan action yet."
    db.auction.scan.lastActionAt = tonumber(db.auction.scan.lastActionAt or 0) or 0
    db.auction.scan.lastCaptured = type(db.auction.scan.lastCaptured) == "table" and db.auction.scan.lastCaptured or nil
    return db.auction
end

local function NormalizeName(name)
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

local function VariantPriceKey(itemID, itemLevel)
    itemID = tonumber(itemID or 0) or 0
    itemLevel = tonumber(itemLevel or 0) or 0
    if itemID <= 0 or itemLevel <= 0 then return nil end
    return tostring(itemID) .. ":ilvl:" .. tostring(itemLevel)
end

local function ItemLevelFromItemKey(itemKey)
    if type(itemKey) ~= "table" then return nil end
    local value = tonumber(itemKey.itemLevel or itemKey.itemLvl or itemKey.level or 0) or 0
    return value > 0 and value or nil
end

local function RecordVariantLevel(record)
    if type(record) ~= "table" then return nil end
    local level = tonumber(record.itemLevel or 0) or 0
    if level > 0 then return level end
    return ItemLevelFromItemKey(record.itemKey)
end

local function RecordNeedsVariantPrice(record)
    if type(record) ~= "table" then return false end
    local level = RecordVariantLevel(record)
    if not level then return false end
    local equipLoc = tostring(record.equipLoc or "")
    local classID = tonumber(record.classID or -1) or -1
    return equipLoc ~= "" or classID == 2 or classID == 4
end

local function IsPositiveNumber(value)
    return type(value) == "number" and value > 0
end

local function MissingPriceInfo()
    return {
        hasPrice = false,
        price = 0,
        source = NO_PRICE_SOURCE,
        cached = false,
        fresh = false,
    }
end

local function AuctionHouseFrameVisible()
    local frame = _G and _G.AuctionHouseFrame
    return frame and frame.IsShown and frame:IsShown() == true
end

local function AuctionWarmupRemaining(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    local scan = type(auction.scan) == "table" and auction.scan or {}
    -- Prefer Blizzard's throttle-ready signal when available. The fixed warmup is only
    -- a small fallback for clients where the readiness API is absent.
    if C_AuctionHouse and type(C_AuctionHouse.IsThrottledMessageSystemReady) == "function" then
        local ok, ready = pcall(C_AuctionHouse.IsThrottledMessageSystemReady)
        if ok then return ready == true and 0 or 0.05 end
    end
    local readyAt = tonumber(scan.ahReadyAt or 0) or 0
    if readyAt <= 0 then return 0 end
    local now = GetTime and GetTime() or 0
    local remaining = readyAt - now
    if remaining > 0 then return remaining end
    return 0
end

local function AuctionThrottleReady()
    if C_AuctionHouse and type(C_AuctionHouse.IsThrottledMessageSystemReady) == "function" then
        local ok, ready = pcall(C_AuctionHouse.IsThrottledMessageSystemReady)
        if ok then return ready == true end
    end
    return true
end

local function AuctionSearchBlockDelay(auction)
    local warmup = AuctionWarmupRemaining(auction)
    if warmup > 0 then return warmup, "readiness" end
    if not AuctionThrottleReady() then return 0.10, "throttle" end
    return 0, nil
end

local function ActiveAuctionSessionStart(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    local scan = type(auction.scan) == "table" and auction.scan or {}
    if scan.requireSessionPrices ~= true then return 0 end
    return tonumber(scan.sessionStartedAt or 0) or 0
end

local function RecordFreshForAuctionDecision(record)
    if type(record) ~= "table" or not IsPositiveNumber(record.price) then return false end
    local lastSeen = tonumber(record.lastSeen or 0) or 0
    if lastSeen <= 0 then return false end

    local sessionStart = ActiveAuctionSessionStart()
    if sessionStart > 0 then
        -- Reopening the AH repeatedly should be nearly instant. Treat recent prices as
        -- decision-ready for this AH session, but force a new search once the fast
        -- cache window expires. Actual buy/post transactions remain disabled until
        -- their separate click-driven step verifies.
        local cutoff = sessionStart - AH_FAST_CACHE_SECONDS
        if cutoff < 0 then cutoff = 0 end
        if lastSeen < cutoff then return false end
    end
    return true
end


local function ItemInfoForAuctionSafety(itemID, itemName, link)
    local item = { itemID = itemID, name = itemName, link = link }
    local ref = link or itemID
    if ref and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, itemName2, itemLink, quality, _, _, _, _, _, _, _, vendorPrice, classID, subclassID, bindType, _, _, isCraftingReagent = pcall(C_Item.GetItemInfo, ref)
        if ok then
            item.name = item.name or itemName2
            item.link = item.link or itemLink
            item.quality = quality
            item.vendorPrice = vendorPrice or 0
            item.classID = classID
            item.subclassID = subclassID
            item.bindType = bindType
            item.isCraftingReagent = isCraftingReagent == true
        end
    elseif ref and GetItemInfo then
        local ok, itemName2, itemLink, quality, _, _, _, _, _, _, _, vendorPrice, classID, subclassID, bindType, _, _, isCraftingReagent = pcall(GetItemInfo, ref)
        if ok then
            item.name = item.name or itemName2
            item.link = item.link or itemLink
            item.quality = quality
            item.vendorPrice = vendorPrice or 0
            item.classID = classID
            item.subclassID = subclassID
            item.bindType = bindType
            item.isCraftingReagent = isCraftingReagent == true
        end
    end
    return item
end

local function IsAuctionableRecord(itemID, itemName, link, sourceItem)
    local item
    if type(sourceItem) == "table" then
        item = sourceItem
        if itemID and item.bindType == nil and item.isBound == nil and item.isQuestItem == nil then
            local loaded = ItemInfoForAuctionSafety(itemID, itemName, link)
            item = {
                itemID = item.itemID or loaded.itemID,
                name = item.name or loaded.name,
                link = item.link or loaded.link,
                quality = item.quality or loaded.quality,
                vendorPrice = item.vendorPrice or loaded.vendorPrice,
                classID = item.classID or loaded.classID,
                subclassID = item.subclassID or loaded.subclassID,
                bindType = item.bindType or loaded.bindType,
                isBound = item.isBound,
                isQuestItem = item.isQuestItem,
                isCraftingReagent = item.isCraftingReagent or loaded.isCraftingReagent,
            }
        end
    else
        item = ItemInfoForAuctionSafety(itemID, itemName, link)
    end
    if CCACHE_IsItemAuctionable then
        local okAuction, canAuction = pcall(CCACHE_IsItemAuctionable, item)
        if okAuction and canAuction ~= true then return false end
    end
    return true
end

local function NormalizePriceRecord(record)
    if type(record) ~= "table" or not IsPositiveNumber(record.price) then return nil end

    -- 1.3.62 safety: older queued browse-fallback captures could save a stale
    -- visible AH row under the next queued reagent name when Blizzard updated
    -- browse results late. Ignore those fallback-derived records so Patron costs
    -- and Buy Next recapture a verified price instead of reusing a mismatched one.
    local scanSource = tostring(record.scanSource or "")
    if scanSource == "Visible AH browse rows for queued item" and record.verifiedQueuedBrowse ~= true then return nil end

    if not IsAuctionableRecord(record.itemID, record.name, record.link, record) then return nil end
    record.source = INTERNAL_SOURCE
    return record
end

local function SanitizePriceTable(cache)
    if type(cache) ~= "table" then return end
    for key, record in pairs(cache) do
        if not NormalizePriceRecord(record) then cache[key] = nil end
    end
end

local function SanitizeCaches()
    local auction = EnsureAuctionDB()
    SanitizePriceTable(auction.prices.byItemID)
    SanitizePriceTable(auction.prices.byName)
    SanitizePriceTable(auction.prices.byVariant)
end

local function ReadStoredRecord(itemID, itemName, itemLevel)
    local auction = EnsureAuctionDB()
    local record
    local variantKey = VariantPriceKey(itemID, itemLevel)
    if variantKey then
        record = auction.prices.byVariant[variantKey]
        -- Gear variants must never fall back to the generic itemID/name cache;
        -- those generic rows may belong to a different item-level variant.
        return NormalizePriceRecord(record)
    end
    if itemID then record = auction.prices.byItemID[tostring(itemID)] end
    if not record then
        local normalizedName = NormalizeName(itemName)
        if normalizedName then record = auction.prices.byName[normalizedName] end
    end
    return NormalizePriceRecord(record)
end

local function NoResultRecordFresh(record)
    if type(record) ~= "table" then return false end
    local lastSeen = tonumber(record.lastSeen or 0) or 0
    if lastSeen <= 0 then return false end
    local now = time and time() or 0
    if now <= 0 then return false end
    return (now - lastSeen) <= AH_NO_PRICE_FAST_CACHE_SECONDS
end

local function ReadNoResultRecord(itemID, itemName)
    local auction = EnsureAuctionDB()
    local record
    if itemID then record = auction.prices.noResultByItemID[tostring(itemID)] end
    if not record then
        local normalizedName = NormalizeName(itemName)
        if normalizedName then record = auction.prices.noResultByName[normalizedName] end
    end
    if NoResultRecordFresh(record) then return record end
    return nil
end

local function ClearNoResultRecord(auction, itemID, itemName)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    if itemID then auction.prices.noResultByItemID[tostring(itemID)] = nil end
    local normalizedName = NormalizeName(itemName)
    if normalizedName then auction.prices.noResultByName[normalizedName] = nil end
end

local function ClearNoResultCaches(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    if type(auction.prices) ~= "table" then return end
    auction.prices.noResultByItemID = {}
    auction.prices.noResultByName = {}
end

function CCACHE_SaveAuctionNoPrice(itemID, itemName, reason)
    local auction = EnsureAuctionDB()
    local record = {
        itemID = itemID,
        name = itemName,
        source = NO_PRICE_SOURCE,
        reason = tostring(reason or "No usable AH rows"),
        lastSeen = time and time() or 0,
    }
    if itemID then auction.prices.noResultByItemID[tostring(itemID)] = record end
    local normalizedName = NormalizeName(itemName)
    if normalizedName then auction.prices.noResultByName[normalizedName] = record end
    return true
end

function CCACHE_AuctionNoPriceRecent(itemID, itemName)
    return ReadNoResultRecord(itemID, itemName) ~= nil
end

function CCACHE_SaveAuctionPrice(itemID, itemName, price, source, extra)
    price = tonumber(price or 0) or 0
    if price <= 0 then return false end
    extra = type(extra) == "table" and extra or {}
    if not IsAuctionableRecord(itemID, itemName, extra.link, extra.sourceItem) then return false end

    local auction = EnsureAuctionDB()
    local itemLevel = tonumber(extra.itemLevel or 0) or 0
        local scanSrc = tostring(source or INTERNAL_SOURCE)
    local isVariant = VariantPriceKey(itemID, itemLevel) ~= nil
    local record = {
        itemID = (itemName ~= nil or isVariant) and itemID or nil,
        name = itemName,
        itemLevel = itemLevel > 0 and itemLevel or nil,
        link = extra.link,
        price = price,
        scanSource = (scanSrc ~= "GI-BulkScan" and scanSrc ~= INTERNAL_SOURCE) and scanSrc or nil,
        verifiedQueuedBrowse = (extra.verifiedQueuedBrowse == true) and true or nil,
        lastSeen = time and time() or 0,
    }

    local variantKey = VariantPriceKey(itemID, itemLevel)
    if variantKey then
        auction.prices.byVariant[variantKey] = record
    else
        if itemID then auction.prices.byItemID[tostring(itemID)] = record end
        local normalizedName = NormalizeName(itemName)
        if normalizedName then auction.prices.byName[normalizedName] = record end
    end
    ClearNoResultRecord(auction, itemID, itemName)
    return true
end


function CCACHE_ReadAuctionPriceInfo(itemID, itemName, itemLevel)
    local record = ReadStoredRecord(itemID, itemName, itemLevel)
    if not record then return MissingPriceInfo() end
    return {
        hasPrice = true,
        itemID = record.itemID or itemID,
        name = record.name,
        link = record.link,
        price = record.price,
        source = INTERNAL_SOURCE,
        scanSource = record.scanSource or "GI-BulkScan",
        itemLevel = record.itemLevel,
        lastSeen = record.lastSeen,
        cached = true,
        fresh = RecordFreshForAuctionDecision(record),
    }
end

function CCACHE_AuctionPriceReadyForDecision(itemID, itemName, itemLevel)
    local record = ReadStoredRecord(itemID, itemName, itemLevel)
    return RecordFreshForAuctionDecision(record)
end

function CCACHE_AuctionPriceNeedsRefresh(itemID, itemName, itemLevel)
    local record = ReadStoredRecord(itemID, itemName, itemLevel)
    return record ~= nil and not RecordFreshForAuctionDecision(record)
end

function CCACHE_ClearAuctionPrice(itemID, itemName, itemLevel)
    local auction = EnsureAuctionDB()
    if itemID then auction.prices.byItemID[tostring(itemID)] = nil end
    local normalizedName = NormalizeName(itemName)
    if normalizedName then auction.prices.byName[normalizedName] = nil end
    local variantKey = VariantPriceKey(itemID, itemLevel)
    if variantKey then auction.prices.byVariant[variantKey] = nil end
    ClearNoResultRecord(auction, itemID, itemName)
    return true
end

function CCACHE_MarkAuctionPriceSessionOpen()
    local auction = EnsureAuctionDB()
    auction.scan.sessionStartedAt = time and time() or 0
    auction.scan.requireSessionPrices = true
    auction.scan.queue = {}
    auction.scan.currentIndex = 1
    auction.scan.awaiting = nil
    auction.scan.ahReadyAt = (GetTime and GetTime() or 0) + AH_FIRST_OPEN_WARMUP_SECONDS
    ClearNoResultCaches(auction)
    SetScanAction(auction, "Auction House opened; using AH-ready signal, then pricing missing items with fresh retry state.")
end

function CCACHE_MarkAuctionPriceSessionClosed()
    local auction = EnsureAuctionDB()
    auction.scan.requireSessionPrices = false
    auction.scan.awaiting = nil
    auction.scan.ahReadyAt = 0
    SetScanAction(auction, "Auction House closed; CraftCache kept successful recent prices for fast reopen display and pre-routing.")
end

local function QueueRecordHasPrice(record)
    if type(record) ~= "table" then return false end
    if CCACHE_AuctionPriceReadyForDecision then return CCACHE_AuctionPriceReadyForDecision(record.itemID, record.name, record.itemLevel) == true end
    return ReadStoredRecord(record.itemID, record.name) ~= nil
end

local function QueueRecordSkipped(record)
    return type(record) == "table" and (record.skippedAt ~= nil or record.searchStatus == "skipped" or record.searchStatus == "timeout" or record.searchStatus == "failed")
end

local function QueueProgress(queue)
    local progress = { searched = 0, priced = 0, pending = 0, remaining = 0, skipped = 0, buy = 0, sell = 0, price = 0 }
    if type(queue) ~= "table" then return progress end
    for _, record in ipairs(queue) do
        if type(record) == "table" then
            local route = tostring(record.route or ""):upper()
            if route == "BUY" then
                progress.buy = progress.buy + 1
            elseif route == "AH" or route == "SELL" then
                progress.sell = progress.sell + 1
            else
                progress.price = progress.price + 1
            end
            if record.searchedAt then progress.searched = progress.searched + 1 end
            if record.capturedAt or QueueRecordHasPrice(record) then
                progress.priced = progress.priced + 1
            elseif QueueRecordSkipped(record) then
                progress.skipped = progress.skipped + 1
            elseif record.searchedAt then
                progress.pending = progress.pending + 1
            else
                progress.remaining = progress.remaining + 1
            end
        end
    end
    return progress
end

function CCACHE_GetAuctionPriceCacheSummary()
    SanitizeCaches()
    local auction = EnsureAuctionDB()
    local itemCount, nameCount = 0, 0
    local queue = auction.scan.queue or {}
    local progress = QueueProgress(queue)
    for _ in pairs(auction.prices.byItemID or {}) do itemCount = itemCount + 1 end
    for _ in pairs(auction.prices.byVariant or {}) do itemCount = itemCount + 1 end
    for _ in pairs(auction.prices.byName or {}) do nameCount = nameCount + 1 end
    return {
        items = itemCount,
        names = nameCount,
        queued = #queue,
        searched = progress.searched,
        priced = progress.priced,
        pending = progress.pending,
        remaining = progress.remaining,
        skipped = progress.skipped,
        buy = progress.buy,
        sell = progress.sell,
        price = progress.price,
        captured = tonumber(auction.scan.captured or 0) or 0,
        searchesSent = tonumber(auction.scan.searchesSent or 0) or 0,
        lastQueued = tonumber(auction.scan.lastQueued or 0) or 0,
        lastCapture = tonumber(auction.scan.lastCapture or 0) or 0,
        source = INTERNAL_SOURCE,
    }
end

local function ItemIDFromLink(link)
    if not link or link == "" then return nil end
    local ok, itemID = pcall(C_Item.GetItemInfoInstant, link)
    if ok and tonumber(itemID or 0) and tonumber(itemID or 0) > 0 then return tonumber(itemID) end
    local itemID = tostring(link):match("item:(%d+)")
    itemID = tonumber(itemID or 0) or 0
    return itemID > 0 and itemID or nil
end

local function ItemNameFromLinkOrID(link, itemID)
    if link and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, name = pcall(C_Item.GetItemInfo, link)
        if ok and name and name ~= "" then return name end
    end
    if itemID and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, name = pcall(C_Item.GetItemInfo, itemID)
        if ok and name and name ~= "" then return name end
    end
    return nil
end

local function NormalizeScanRecord(entry, defaultRoute)
    if type(entry) ~= "table" then return nil end
    local itemID = tonumber(entry.itemID or entry.itemId or entry.reagentID or entry.reagentId or 0) or 0
    if itemID <= 0 then itemID = tonumber(ItemIDFromLink(entry.link) or 0) or 0 end
    local name = entry.name or entry.itemName or entry.item or ItemNameFromLinkOrID(entry.link, itemID > 0 and itemID or nil)
    if itemID <= 0 and (not name or name == "") then return nil end
    return {
        itemID = itemID > 0 and itemID or nil,
        name = name,
        link = entry.link,
        texture = entry.texture,
        itemLevel = tonumber(entry.itemLevel or 0) or 0,
        classID = entry.classID,
        subclassID = entry.subclassID,
        equipLoc = entry.equipLoc,
        bindType = entry.bindType,
        isBound = entry.isBound,
        isQuestItem = entry.isQuestItem,
        count = tonumber(entry.quantity or entry.count or 1) or 1,
        route = entry.route or defaultRoute or "AH",
        queuedAt = time and time() or 0,
    }
end

local function AddScanRecord(queue, seen, entry, defaultRoute)
    local record = NormalizeScanRecord(entry, defaultRoute)
    if not record then return end
    if not IsAuctionableRecord(record.itemID, record.name, record.link, entry) then return end
    local variantKey = VariantPriceKey(record.itemID, RecordVariantLevel(record))
    local key = variantKey and ("variant:" .. variantKey) or (record.itemID and ("id:" .. tostring(record.itemID)) or ("name:" .. tostring(record.name):lower()))
    if seen[key] then return end
    seen[key] = true
    local noResult = ReadNoResultRecord(record.itemID, record.name)
    if noResult then
        record.skippedAt = noResult.lastSeen
        record.searchStatus = "no-results-cached"
        record.noPriceCached = true
        record.noPriceReason = noResult.reason or "Recent no-result AH search"
    end
    queue[#queue + 1] = record
end

SetScanAction = function(auction, message)
    if type(auction) ~= "table" then return end
    auction.scan.lastAction = tostring(message or "")
    auction.scan.lastActionAt = time and time() or 0
end

local function IsCraftCachePanelVisibleForRefresh()
    return type(CCACHE_IsPanelShown) ~= "function" or CCACHE_IsPanelShown() == true
end

local function RequestCraftCachePanelRefresh()
    if not CCACHE_RefreshOpenPanel or not IsCraftCachePanelVisibleForRefresh() then return end
    if CCACHE_RequestOpenPanelRefresh then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
        return
    end
    C_Timer.After(0.05, function()
        if CCACHE_RefreshOpenPanel and IsCraftCachePanelVisibleForRefresh() then CCACHE_RefreshOpenPanel() end
    end)
end

function CCACHE_QueueAuctionPriceScan(entries, sourceText)
    local auction = EnsureAuctionDB()
    auction.scan.queue = {}
    auction.scan.currentIndex = 1
    auction.scan.awaiting = nil
    auction.scan.lastQueued = time and time() or 0
    SetScanAction(auction, "Queued AH scan candidates.")
    local seen = {}

    if type(entries) == "table" then
        for _, entry in ipairs(entries) do AddScanRecord(auction.scan.queue, seen, entry, sourceText or "AH") end
    end

    if #auction.scan.queue > 0 then
        SetScanAction(auction, "Queued " .. tostring(#auction.scan.queue) .. " items for BearMinimum AH price capture.")
    else
        SetScanAction(auction, "No AH scan candidates found.")
    end

    return #auction.scan.queue
end

function CCACHE_GetAuctionScanQueue()
    local auction = EnsureAuctionDB()
    return auction.scan.queue or {}
end

local function ScanRecordMatchesItem(record, itemID, itemName, route)
    if type(record) ~= "table" then return false end
    local wantedRoute = tostring(route or ""):upper()
    if wantedRoute ~= "" and tostring(record.route or ""):upper() ~= wantedRoute then return false end
    local wantedID = tonumber(itemID or 0) or 0
    local recordID = tonumber(record.itemID or record.itemId or record.reagentID or record.reagentId or 0) or 0
    if wantedID > 0 and recordID > 0 and wantedID == recordID then return true end
    local wantedName = tostring(itemName or "")
    local recordName = tostring(record.name or record.itemName or record.item or "")
    return wantedName ~= "" and recordName ~= "" and wantedName:lower() == recordName:lower()
end

function CCACHE_RemoveAuctionScanRecordsForItem(itemID, itemName, route)
    local auction = EnsureAuctionDB()
    local queue = auction.scan and auction.scan.queue or nil
    if type(queue) ~= "table" or #queue <= 0 then return 0 end
    local removed = 0
    for index = #queue, 1, -1 do
        if ScanRecordMatchesItem(queue[index], itemID, itemName, route) then
            table.remove(queue, index)
            removed = removed + 1
        end
    end
    local awaiting = auction.scan and auction.scan.awaiting or nil
    if ScanRecordMatchesItem(awaiting, itemID, itemName, route) then auction.scan.awaiting = nil end
    if removed > 0 then
        auction.scan.currentIndex = 1
        SetScanAction(auction, "Removed purchased buy item from the active AH pricing queue.")
    end
    return removed
end


local function QueueCoverageKey(record)
    if type(record) ~= "table" then return nil end
    local itemID = tonumber(record.itemID or record.itemId or record.reagentID or record.reagentId or 0) or 0
    local variantKey = VariantPriceKey(itemID, RecordVariantLevel(record))
    if variantKey then return "variant:" .. variantKey end
    if itemID > 0 then return "id:" .. tostring(itemID) end
    local name = tostring(record.name or record.itemName or record.item or "")
    if name ~= "" then return "name:" .. name:lower() end
    if record.link and record.link ~= "" then
        local linkedID = ItemIDFromLink(record.link)
        if linkedID then return "id:" .. tostring(linkedID) end
    end
    return nil
end

local function QueueRecordStillCoversEntry(record)
    if type(record) ~= "table" then return false end
    if QueueRecordHasPrice(record) then return true end
    -- Skipped/no-result rows cover only the current AH-open queue so panel refreshes
    -- do not re-loop one failed item. AH reopen clears no-result state for a fresh attempt.
    if QueueRecordSkipped(record) then return true end
    if type(record) == "table" and record.noPriceCached == true then
        return CCACHE_AuctionNoPriceRecent and CCACHE_AuctionNoPriceRecent(record.itemID, record.name) == true
    end
    if record.searchStatus == "awaiting capture" or record.searchStatus == "captured" then return true end
    return false
end

function CCACHE_AuctionScanQueueCoversEntries(entries)
    if type(entries) ~= "table" or #entries <= 0 then return false end
    local auction = EnsureAuctionDB()
    local queue = auction.scan and auction.scan.queue or nil
    if type(queue) ~= "table" or #queue <= 0 then return false end

    local covered = {}
    for _, record in ipairs(queue) do
        local key = QueueCoverageKey(record)
        if key and QueueRecordStillCoversEntry(record) then covered[key] = true end
    end

    for _, entry in ipairs(entries) do
        local normalized = NormalizeScanRecord(entry, entry and entry.route or "PRICE")
        local key = QueueCoverageKey(normalized or entry)
        if key and not covered[key] then return false end
    end
    return true
end


-- Keep active BUY scan records aligned with the authoritative CraftCache Buy
-- queue. Price coverage is keyed by item, so changing a tracked recipe's Qty
-- does not require another AH search, but stale scan-record counts can leave the
-- visible buy workflow showing the old quantity until the scan queue is rebuilt.
function CCACHE_SyncAuctionBuyScanQuantities(entries)
    local auction = EnsureAuctionDB()
    local wanted = {}

    if type(entries) == "table" then
        for _, entry in ipairs(entries) do
            local normalized = NormalizeScanRecord(entry, "BUY")
            local key = QueueCoverageKey(normalized or entry)
            if key then
                wanted[key] = tonumber(entry.quantity or entry.count or 0) or 0
            end
        end
    end

    local changed = 0
    local function SyncRecord(record)
        if type(record) ~= "table" or tostring(record.route or ""):upper() ~= "BUY" then return end
        local key = QueueCoverageKey(record)
        local quantity = key and wanted[key] or nil
        if quantity and quantity > 0 and (tonumber(record.count or 0) or 0) ~= quantity then
            record.count = quantity
            changed = changed + 1
        end
    end

    for _, record in ipairs(auction.scan and auction.scan.queue or {}) do SyncRecord(record) end
    SyncRecord(auction.scan and auction.scan.awaiting or nil)
    return changed
end


local function BuyEntryQuantity(entry)
    if type(entry) ~= "table" then return 0 end
    local quantity = tonumber(entry.quantity or entry.count or 0) or 0
    if quantity < 0 then quantity = 0 end
    return quantity
end

local function BuyPreviewLabel(entry)
    if type(entry) ~= "table" then return "buy item" end
    if entry.link and entry.link ~= "" then return entry.link end
    return tostring(entry.name or entry.itemID or "buy item")
end

function CCACHE_GetAuctionBuyPurchasePreview()
    local entries = CCACHE_GetAuctionBuyEntries and CCACHE_GetAuctionBuyEntries() or {}
    local preview = { total = 0, ready = 0, missingPrice = 0, blocked = 0, totalCost = 0, next = nil }

    if type(entries) ~= "table" then return preview end

    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            local quantity = BuyEntryQuantity(entry)
            if quantity > 0 then
                preview.total = preview.total + 1
                if not IsAuctionableRecord(entry.itemID, entry.name, entry.link, entry) then
                    preview.blocked = preview.blocked + 1
                else
                    local info = CCACHE_ReadAuctionPriceInfo and CCACHE_ReadAuctionPriceInfo(entry.itemID, entry.name, entry.itemLevel) or nil
                    local price = type(info) == "table" and tonumber(info.price or 0) or 0
                    local readyPrice = type(info) == "table" and info.hasPrice == true and price > 0
                    if readyPrice and CCACHE_AuctionPriceReadyForDecision then readyPrice = CCACHE_AuctionPriceReadyForDecision(entry.itemID, entry.name, entry.itemLevel) == true end
                    if readyPrice then
                        local row = {
                            itemID = entry.itemID or info.itemID,
                            name = entry.name or info.name,
                            link = entry.link or info.link,
                            texture = entry.texture,
                            quantity = quantity,
                            price = price,
                            total = price * quantity,
                            label = BuyPreviewLabel(entry),
                        }
                        preview.ready = preview.ready + 1
                        preview.totalCost = preview.totalCost + row.total
                        if not preview.next then preview.next = row end
                    else
                        preview.missingPrice = preview.missingPrice + 1
                    end
                end
            end
        end
    end

    return preview
end

function CCACHE_PreviewBuyNextAuctionItem()
    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or {}
    local target = type(preview.next) == "table" and preview.next or nil
    if not target then
        if CCACHE_Print then
            CCACHE_Print("No priced CraftCache buy target is ready yet.")
        end
        return false
    end

    if CCACHE_Print then
        local priceText = CCACHE_FormatMoney and CCACHE_FormatMoney(target.price) or tostring(target.price)
        local totalText = CCACHE_FormatMoney and CCACHE_FormatMoney(target.total) or tostring(target.total)
        CCACHE_Print("Next buy target is " .. tostring(target.label or target.name or "item") .. " x" .. tostring(target.quantity or 1) .. " at " .. priceText .. " each (" .. totalText .. " total). Buying is preview-only; no purchase was attempted.")
    end
    return true
end

local function QueueRecordKey(record)
    if type(record) ~= "table" then return nil end
    local variantKey = VariantPriceKey(record.itemID, RecordVariantLevel(record))
    if variantKey then return "variant:" .. variantKey end
    if record.itemID then return "id:" .. tostring(record.itemID) end
    if record.name and record.name ~= "" then return "name:" .. tostring(record.name):lower() end
    return nil
end

local function SameQueueRecord(a, b)
    local ka, kb = QueueRecordKey(a), QueueRecordKey(b)
    return ka and kb and ka == kb
end

local function MarkMatchingQueueRecord(auction, target, fields)
    if type(auction) ~= "table" or type(target) ~= "table" or type(fields) ~= "table" then return nil end
    local queue = auction.scan.queue or {}
    for index, record in ipairs(queue) do
        if SameQueueRecord(record, target) then
            for key, value in pairs(fields) do record[key] = value end
            return record, index
        end
    end
    return nil
end

local function NextUnpricedQueueIndex(queue, startIndex)
    if type(queue) ~= "table" or #queue <= 0 then return nil end
    local start = tonumber(startIndex or 1) or 1
    if start < 1 or start > #queue then start = 1 end
    for index = start, #queue do
        local record = queue[index]
        if type(record) == "table" and not QueueRecordSkipped(record) and not record.capturedAt and not QueueRecordHasPrice(record) then return index end
    end
    for index = 1, start - 1 do
        local record = queue[index]
        if type(record) == "table" and not QueueRecordSkipped(record) and not record.capturedAt and not QueueRecordHasPrice(record) then return index end
    end
    return nil
end

local BuildItemKey
local QueueRecordItemKeyReady

local function CopyScanRecord(record)
    if type(record) ~= "table" then return nil end
    return {
        itemID = record.itemID,
        name = record.name,
        link = record.link,
        texture = record.texture,
        itemLevel = record.itemLevel,
        classID = record.classID,
        subclassID = record.subclassID,
        equipLoc = record.equipLoc,
        bindType = record.bindType,
        isBound = record.isBound,
        isQuestItem = record.isQuestItem,
        count = record.count,
        route = record.route,
        queuedAt = record.queuedAt,
        searchedAt = record.searchedAt,
        searchStartedAt = record.searchStartedAt,
        searchMode = record.searchMode,
        searchStatus = record.searchStatus,
        searchRetries = record.searchRetries,
        itemKey = record.itemKey,
    }
end

local function IsAuctionHouseVisible()
    return AuctionHouseFrameVisible() == true
end

function CCACHE_IsAuctionHouseVisible()
    return IsAuctionHouseVisible()
end

local function PriceSorts()
    if Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price then
        return { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
    end
    return {}
end

local function TryAHCall(methodName, ...)
    if not C_AuctionHouse or type(C_AuctionHouse[methodName]) ~= "function" then return false end
    local ok = pcall(C_AuctionHouse[methodName], ...)
    return ok == true
end

local function SendBrowseSearch(name)
    if not name or name == "" then return false end
    local sorts = PriceSorts()
    if TryAHCall("SearchForItemKeys", name, sorts) then return true, "item key search" end
    local query = { searchString = name, sorts = sorts, filters = {}, itemClassFilters = {} }
    if TryAHCall("SendBrowseQuery", query) then return true, "browse search" end
    -- Older PTR/client signatures have varied; keep these as safe fallbacks.
    if TryAHCall("SendBrowseQuery", name, nil, nil, {}, sorts) then return true, "browse search" end
    if TryAHCall("SendBrowseQuery", name, 0, 0, {}, sorts) then return true, "browse search" end
    return false
end

local function SendItemSearch(record)
    if type(record) ~= "table" then return false end
    if record.forceBrowse == true then
        local sent, mode = SendBrowseSearch(record.name)
        if sent then return true, "variant browse" end
        return false
    end
    local itemKey = record.itemKey or BuildItemKey(record.itemID, record.itemLevel)
    record.itemKey = itemKey
    local sorts = PriceSorts()
    if itemKey and TryAHCall("SendSearchQuery", itemKey, sorts, false) then return true, "item search" end
    if itemKey and TryAHCall("SendSellSearchQuery", itemKey, sorts, false) then return true, "sell search" end
    return SendBrowseSearch(record.name)
end

local function RecordDisplayName(record)
    if type(record) ~= "table" then return "queued item" end
    if record.link and record.link ~= "" then return record.link end
    return tostring(record.name or record.itemID or "queued item")
end

local function PendingSearchAge(record)
    if type(record) ~= "table" then return 0 end
    local started = tonumber(record.searchStartedAt or 0) or 0
    if started <= 0 then return 0 end
    local now = GetTime and GetTime() or started
    local age = now - started
    if age < 0 then age = 0 end
    return age
end

local function PendingSearchExpired(record)
    return PendingSearchAge(record) >= AH_RESULT_WAIT_SECONDS
end

function CCACHE_GetAuctionScanSearchSummary()
    local auction = EnsureAuctionDB()
    local queue = auction.scan.queue or {}
    local index = tonumber(auction.scan.currentIndex or 1) or 1
    if #queue > 0 and index < 1 then index = 1 end
    local nextIndex = NextUnpricedQueueIndex(queue, index)
    local progress = QueueProgress(queue)
    return {
        queued = #queue,
        currentIndex = index,
        nextIndex = nextIndex,
        nextRecord = nextIndex and queue[nextIndex] or nil,
        awaiting = auction.scan.awaiting,
        searched = progress.searched,
        priced = progress.priced,
        pending = progress.pending,
        remaining = progress.remaining,
        skipped = progress.skipped,
        searchesSent = tonumber(auction.scan.searchesSent or 0) or 0,
        lastAction = auction.scan.lastAction,
        lastActionAt = tonumber(auction.scan.lastActionAt or 0) or 0,
        lastSearch = tonumber(auction.scan.lastSearch or 0) or 0,
        lastSearchItemID = auction.scan.lastSearchItemID,
        lastSearchName = auction.scan.lastSearchName,
        lastCaptured = type(auction.scan.lastCaptured) == "table" and auction.scan.lastCaptured or nil,
        lastResultEvent = auction.scan.lastResultEvent,
        lastResultEventAt = tonumber(auction.scan.lastResultEventAt or 0) or 0,
    }
end

function CCACHE_SearchNextAuctionScanItem()
    local auction = EnsureAuctionDB()
    local queue = auction.scan.queue or {}
    if #queue <= 0 then
        SetScanAction(auction, "No CraftCache AH automation queue is ready yet. No Auction House search was sent.")
        if CCACHE_Print then CCACHE_Print("No CraftCache AH automation queue is ready yet. No Auction House search was sent.") end
        return false
    end
    if not IsAuctionHouseVisible() then
        SetScanAction(auction, "Open the Blizzard Auction House before searching queued items.")
        if CCACHE_Print then CCACHE_Print("Open the Blizzard Auction House before using CraftCache Auction automation.") end
        return false
    end

    local blockDelay, blockReason = AuctionSearchBlockDelay(auction)
    if blockDelay > 0 then
        local label = blockReason == "throttle" and "Blizzard AH throttle" or "Blizzard AH readiness"
        SetScanAction(auction, "Waiting " .. string.format("%.1f", blockDelay) .. "s for " .. label .. " before first price search.")
        if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(blockDelay) end
        return true
    end

    if type(auction.scan.awaiting) == "table" and CCACHE_CaptureCurrentAuctionSearchPrices then
        CCACHE_CaptureCurrentAuctionSearchPrices(true)
    end

    local index = NextUnpricedQueueIndex(queue, auction.scan.currentIndex)
    if not index then
        SetScanAction(auction, "All queued AH scan items already have BearMinimum prices.")
        if CCACHE_Print then CCACHE_Print("All queued AH scan items already have BearMinimum prices. Queue new items to continue.") end
        return false
    end

    local record = queue[index]
    if not QueueRecordItemKeyReady(record) then
        record.searchStatus = "waiting item key"
        auction.scan.currentIndex = index
        SetScanAction(auction, "Waiting for Blizzard AH item-key cache for " .. RecordDisplayName(record) .. " before searching.")
        if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(AH_SEARCH_RETRY_DELAY_SECONDS) end
        return true
    end

    local sent, mode = SendItemSearch(record)
    if not sent then
        record.searchStatus = "failed"
        record.failedAt = time and time() or 0
        record.skippedAt = record.failedAt
        auction.scan.currentIndex = index + 1
        if CCACHE_SaveAuctionNoPrice then CCACHE_SaveAuctionNoPrice(record.itemID, record.name, "AH search could not start") end
        SetScanAction(auction, "Could not start AH search for " .. RecordDisplayName(record) .. "; skipped and continued.")
        if CCACHE_Print then CCACHE_Print("BearMinimum could not start an AH search for " .. RecordDisplayName(record) .. ", so it skipped that price check and continued. No buy, post, or vendor action was attempted.") end
        if CCACHE_ScheduleAuctionPriceFirstAutomation then
            CCACHE_ScheduleAuctionPriceFirstAutomation(AH_NEXT_SEARCH_DELAY_SECONDS)
            return true
        end
        return false
    end

    local now = time and time() or 0
    local preciseNow = GetTime and GetTime() or now
    record.searchedAt = now
    record.searchStartedAt = preciseNow
    record.searchMode = mode or "search"
    record.searchStatus = "awaiting capture"
    record.searchRetries = tonumber(record.searchRetries or 0) or 0
    auction.scan.awaiting = CopyScanRecord(record)
    auction.scan.awaiting.searchRetries = record.searchRetries
    auction.scan.awaiting.itemKey = record.itemKey
    auction.scan.lastSearch = now
    auction.scan.lastSearchItemID = record and record.itemID or nil
    auction.scan.lastSearchName = record and record.name or nil
    auction.scan.searchesSent = (tonumber(auction.scan.searchesSent or 0) or 0) + 1
    auction.scan.currentIndex = index + 1
    SetScanAction(auction, "Searched " .. tostring(index) .. "/" .. tostring(#queue) .. ": " .. RecordDisplayName(record) .. ".")

    if CCACHE_ScheduleAuctionPriceFirstAutomation then
        CCACHE_ScheduleAuctionPriceFirstAutomation(AH_RESULT_RECHECK_SECONDS)
    end
    return true
end

function CCACHE_CaptureCurrentAuctionSearchPrices(quiet, skipCounter)
    local auction = EnsureAuctionDB()
    local pending = auction.scan.awaiting
    if type(pending) ~= "table" then return 0 end
    local ok, count = CCACHE_CaptureVisibleAuctionPriceForRecord(pending)
    count = tonumber(count or 0) or 0
    if not ok or count <= 0 then
        SetScanAction(auction, "Awaiting visible AH rows for " .. RecordDisplayName(pending) .. ".")
        return 0
    end

    local now = time and time() or 0
    MarkMatchingQueueRecord(auction, pending, {
        capturedAt = now,
        capturedCount = count,
        searchStatus = "captured",
    })
    auction.scan.lastCapture = now
    local priceInfo = CCACHE_ReadAuctionPriceInfo and CCACHE_ReadAuctionPriceInfo(pending.itemID, pending.name, pending.itemLevel) or nil
    auction.scan.lastCaptured = {
        itemID = pending.itemID,
        name = pending.name,
        link = pending.link,
        price = type(priceInfo) == "table" and tonumber(priceInfo.price or 0) or 0,
        count = count,
        capturedAt = now,
    }
    if not skipCounter then auction.scan.captured = (tonumber(auction.scan.captured or 0) or 0) + count end
    auction.scan.awaiting = nil
    SetScanAction(auction, "Captured BearMinimum AH prices for " .. RecordDisplayName(pending) .. ".")
    RequestCraftCachePanelRefresh("price-captured")
    if not quiet and CCACHE_Print then
        CCACHE_Print("Captured BearMinimum AH prices for " .. RecordDisplayName(pending) .. ".")
    end
    return count
end

local function RetryPendingAuctionSearch(auction, pending, reason)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    if type(pending) ~= "table" then return false end
    local retries = tonumber(pending.searchRetries or 0) or 0
    if retries >= AH_MAX_SEARCH_RETRIES then return false end

    local queueRecord = MarkMatchingQueueRecord(auction, pending, {
        searchRetries = retries + 1,
        searchStatus = "retrying",
    }) or pending
    queueRecord.searchRetries = retries + 1
    queueRecord.itemKey = queueRecord.itemKey or pending.itemKey or BuildItemKey(queueRecord.itemID, queueRecord.itemLevel)

    -- Crafted gear variants can be manually searchable in Blizzard's Browse tab
    -- while exact item-key result APIs return no rows. After one exact attempt,
    -- fall back to a name Browse search, but CaptureResultTable will only accept
    -- rows with the same itemID and item level, so lower/cheaper variants cannot
    -- be reused for the selected item.
    local pendingMode = tostring(pending.searchMode or queueRecord.searchMode or "")
    if RecordNeedsVariantPrice(queueRecord) and pendingMode ~= "variant browse" and tostring(queueRecord.name or "") ~= "" then
        local sentBrowse = SendBrowseSearch(queueRecord.name)
        if sentBrowse then
            local now = time and time() or 0
            local preciseNow = GetTime and GetTime() or now
            MarkMatchingQueueRecord(auction, queueRecord, {
                searchedAt = now,
                searchStartedAt = preciseNow,
                searchMode = "variant browse",
                searchStatus = "awaiting capture",
                searchRetries = retries + 1,
                itemKey = queueRecord.itemKey,
            })
            auction.scan.awaiting = CopyScanRecord(queueRecord)
            auction.scan.awaiting.searchStartedAt = preciseNow
            auction.scan.awaiting.searchedAt = now
            auction.scan.awaiting.searchMode = "variant browse"
            auction.scan.awaiting.searchStatus = "awaiting capture"
            auction.scan.awaiting.searchRetries = retries + 1
            auction.scan.awaiting.itemKey = queueRecord.itemKey
            auction.scan.lastSearch = now
            auction.scan.lastSearchItemID = queueRecord.itemID
            auction.scan.lastSearchName = queueRecord.name
            auction.scan.searchesSent = (tonumber(auction.scan.searchesSent or 0) or 0) + 1
            SetScanAction(auction, "Trying exact item-level Browse pricing for " .. RecordDisplayName(queueRecord) .. " after empty exact AH results.")
            if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(AH_RESULT_RECHECK_SECONDS) end
            return true
        end
    end

    if RecordNeedsVariantPrice(queueRecord) and tostring(pending.searchMode or queueRecord.searchMode or "") == "variant browse" then
        queueRecord.forceBrowse = true
    end

    if not QueueRecordItemKeyReady(queueRecord) then
        auction.scan.awaiting = CopyScanRecord(queueRecord)
        SetScanAction(auction, "Waiting for Blizzard AH item-key cache before retrying " .. RecordDisplayName(queueRecord) .. ".")
        if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(AH_SEARCH_RETRY_DELAY_SECONDS) end
        return true
    end

    local sent, mode = SendItemSearch(queueRecord)
    if not sent then return false end
    local now = time and time() or 0
    local preciseNow = GetTime and GetTime() or now
    MarkMatchingQueueRecord(auction, queueRecord, {
        searchedAt = now,
        searchStartedAt = preciseNow,
        searchMode = mode or "retry search",
        searchStatus = "awaiting capture",
        searchRetries = retries + 1,
        itemKey = queueRecord.itemKey,
    })
    auction.scan.awaiting = CopyScanRecord(queueRecord)
    auction.scan.awaiting.searchStartedAt = preciseNow
    auction.scan.awaiting.searchedAt = now
    auction.scan.awaiting.searchMode = mode or "retry search"
    auction.scan.awaiting.searchStatus = "awaiting capture"
    auction.scan.awaiting.searchRetries = retries + 1
    auction.scan.awaiting.itemKey = queueRecord.itemKey
    auction.scan.lastSearch = now
    auction.scan.lastSearchItemID = queueRecord.itemID
    auction.scan.lastSearchName = queueRecord.name
    auction.scan.searchesSent = (tonumber(auction.scan.searchesSent or 0) or 0) + 1
    SetScanAction(auction, "Retrying AH search for " .. RecordDisplayName(queueRecord) .. " (" .. tostring(retries + 1) .. "/" .. tostring(AH_MAX_SEARCH_RETRIES) .. ") after " .. tostring(reason or "empty results") .. ".")
    if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(AH_RESULT_RECHECK_SECONDS) end
    return true
end

function CCACHE_SearchAndCaptureNextAuctionScanItem()
    local auction = EnsureAuctionDB()
    local pending = type(auction.scan.awaiting) == "table" and auction.scan.awaiting or nil

    if pending then
        local captured = CCACHE_CaptureCurrentAuctionSearchPrices(true) or 0
        if captured > 0 then
            if CCACHE_ScheduleAuctionPriceFirstAutomation then
                CCACHE_ScheduleAuctionPriceFirstAutomation(AH_NEXT_SEARCH_DELAY_SECONDS)
                return true
            end
            return CCACHE_SearchNextAuctionScanItem and CCACHE_SearchNextAuctionScanItem() or true
        end

        if PendingSearchExpired(pending) then
            local age = PendingSearchAge(pending)
            if RetryPendingAuctionSearch(auction, pending, "empty AH result timeout") then return true end
            if CCACHE_SaveAuctionNoPrice then CCACHE_SaveAuctionNoPrice(pending.itemID, pending.name, "No usable AH rows after retries") end
            MarkMatchingQueueRecord(auction, pending, {
                skippedAt = time and time() or 0,
                searchStatus = "timeout",
                timeoutAt = time and time() or 0,
            })
            auction.scan.awaiting = nil
            SetScanAction(auction, "No AH rows after " .. tostring(math.floor(age + 0.5)) .. "s for " .. RecordDisplayName(pending) .. "; skipped and continued.")
            RequestCraftCachePanelRefresh("empty-skip")
            if CCACHE_ScheduleAuctionPriceFirstAutomation then
                CCACHE_ScheduleAuctionPriceFirstAutomation(AH_NEXT_SEARCH_DELAY_SECONDS)
                return true
            end
            return CCACHE_SearchNextAuctionScanItem and CCACHE_SearchNextAuctionScanItem() or false
        end

        local age = PendingSearchAge(pending)
        SetScanAction(auction, "Waiting " .. string.format("%.1f", age) .. "s for AH rows for " .. RecordDisplayName(pending) .. ".")
        if CCACHE_ScheduleAuctionPriceFirstAutomation then
            CCACHE_ScheduleAuctionPriceFirstAutomation(AH_RESULT_RECHECK_SECONDS)
        end
        return false
    end

    return CCACHE_SearchNextAuctionScanItem and CCACHE_SearchNextAuctionScanItem() or false
end

local function ReadItemKeyValue(itemKey, key)
    if type(itemKey) ~= "table" then return nil end
    return itemKey[key]
end

local function ItemIDFromItemKey(itemKey)
    local itemID = tonumber(ReadItemKeyValue(itemKey, "itemID") or ReadItemKeyValue(itemKey, "itemId") or 0) or 0
    if itemID > 0 then return itemID end
    return nil
end

BuildItemKey = function(itemID, itemLevel)
    itemID = tonumber(itemID or 0) or 0
    itemLevel = tonumber(itemLevel or 0) or 0
    if itemID <= 0 then return nil end
    if C_AuctionHouse and type(C_AuctionHouse.MakeItemKey) == "function" then
        if itemLevel > 0 then
            local okLevel, levelKey = pcall(C_AuctionHouse.MakeItemKey, itemID, itemLevel, 0, 0)
            if okLevel and type(levelKey) == "table" then return levelKey end
        end
        local ok, itemKey = pcall(C_AuctionHouse.MakeItemKey, itemID)
        if ok and type(itemKey) == "table" then
            if itemLevel > 0 then itemKey.itemLevel = itemKey.itemLevel or itemLevel end
            return itemKey
        end
    end
    return { itemID = itemID, itemLevel = itemLevel > 0 and itemLevel or 0, itemSuffix = 0, battlePetSpeciesID = 0 }
end

local function AuctionItemKeyInfoReady(itemKey)
    if type(itemKey) ~= "table" then return true end
    if not C_AuctionHouse or type(C_AuctionHouse.GetItemKeyInfo) ~= "function" then return true end
    local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, itemKey)
    return ok == true and type(info) == "table"
end

QueueRecordItemKeyReady = function(record)
    if type(record) ~= "table" then return true end
    if not record.itemID then return true end
    local itemKey = record.itemKey or BuildItemKey(record.itemID, record.itemLevel)
    record.itemKey = itemKey
    if not itemKey then return true end
    if AuctionItemKeyInfoReady(itemKey) then
        record.itemKeyWaitStartedAt = nil
        return true
    end
    local now = GetTime and GetTime() or 0
    record.itemKeyWaitStartedAt = tonumber(record.itemKeyWaitStartedAt or now) or now
    if now - record.itemKeyWaitStartedAt >= AH_ITEM_KEY_WAIT_SECONDS then
        -- Do not block forever if Blizzard refuses to expose item-key info;
        -- the search path will fall back to browse/name search where possible.
        return true
    end
    return false
end

local function ItemNameFromID(itemID)
    if not itemID or not C_Item or type(C_Item.GetItemInfo) ~= "function" then return nil end
    local ok, name = pcall(C_Item.GetItemInfo, itemID)
    if ok and name and name ~= "" then return name end
    return nil
end

local function ResultItemIdentity(result, fallback)
    fallback = type(fallback) == "table" and fallback or {}
    result = type(result) == "table" and result or {}
    local itemKey = result.itemKey or fallback.itemKey
    local resultItemID = tonumber(result.itemID or ItemIDFromItemKey(result.itemKey) or 0) or 0
    local fallbackItemID = tonumber(fallback.itemID or ItemIDFromItemKey(fallback.itemKey) or 0) or 0
    local itemID = resultItemID > 0 and resultItemID or fallbackItemID
    local resultName = result.itemName or result.name
    local fallbackName = fallback.name or fallback.itemName
    local name = resultName or fallbackName
    if (not name or name == "") and itemID > 0 then name = ItemNameFromID(itemID) end

    local usedFallback = false
    local resultHasOwnIdentity = resultItemID > 0 or type(result.itemKey) == "table"
    if resultItemID <= 0 and fallbackItemID > 0 and not resultHasOwnIdentity then usedFallback = true end
    if (not resultName or resultName == "") and fallbackName and fallbackName ~= "" and not resultHasOwnIdentity then usedFallback = true end

    return itemID > 0 and itemID or nil, name, itemKey, usedFallback
end

local function NormalizeCompareName(name)
    local text = tostring(name or ""):lower()
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text ~= "" and text or nil
end

local function ResultMatchesFallbackRecord(itemID, itemName, fallback)
    if type(fallback) ~= "table" then return true end

    local expectedID = tonumber(fallback.itemID or ItemIDFromItemKey(fallback.itemKey) or 0) or 0
    local foundID = tonumber(itemID or 0) or 0
    if expectedID > 0 and foundID > 0 then return expectedID == foundID end

    local expectedName = NormalizeCompareName(fallback.name or fallback.itemName)
    local foundName = NormalizeCompareName(itemName)
    if expectedName and foundName then return expectedName == foundName end

    return false
end

local function LowestPositive(...)
    local lowest
    for i = 1, select("#", ...) do
        local value = tonumber(select(i, ...) or 0) or 0
        if value > 0 and (not lowest or value < lowest) then lowest = value end
    end
    return lowest
end

local function PriceFromResult(result)
    if type(result) ~= "table" then return nil end
    local unit = LowestPositive(result.unitPrice, result.minPrice, result.price)
    if unit then return unit end
    local buyout = tonumber(result.buyoutAmount or result.buyout or 0) or 0
    local quantity = tonumber(result.quantity or result.totalQuantity or 0) or 0
    if buyout > 0 and quantity > 1 then return math.floor((buyout / quantity) + 0.5) end
    if buyout > 0 then return buyout end
    return LowestPositive(result.minBid, result.bidAmount)
end

local function CaptureResultTable(results, sourceText, fallback, limit)
    if type(results) ~= "table" then return 0 end
    local bestByKey, order = {}, {}
    local checked = 0
    local maxCount = tonumber(limit or 200) or 200

    for _, result in ipairs(results) do
        checked = checked + 1
        local itemID, itemName, itemKey, usedFallback = ResultItemIdentity(result, fallback)
        local resultLevel = ItemLevelFromItemKey(itemKey)
        local fallbackLevel = RecordVariantLevel(fallback)
        local price = PriceFromResult(result)
        if fallbackLevel then
            if not resultLevel or resultLevel ~= fallbackLevel then
                price = nil
            end
        end
        if sourceText == "Visible AH browse rows for queued item" then
            -- Browse rows can lag behind the just-sent queued search. Only accept
            -- rows whose own identity matches the queued record. If Blizzard did
            -- not expose an identity and we had to rely on the fallback record,
            -- leave the reagent unpriced so it retries instead of copying a stale
            -- price from the prior search.
            if usedFallback or not ResultMatchesFallbackRecord(itemID, itemName, fallback) then
                price = nil
            end
        end
        if price and (itemID or (itemName and itemName ~= "")) then
            local key = itemID and (resultLevel and ("variant:" .. tostring(itemID) .. ":" .. tostring(resultLevel)) or ("id:" .. tostring(itemID))) or ("name:" .. tostring(itemName):lower())
            local existing = bestByKey[key]
            local verifiedQueuedBrowse = sourceText == "Visible AH browse rows for queued item" and fallbackLevel ~= nil and resultLevel == fallbackLevel
            if not existing then
                order[#order + 1] = key
                bestByKey[key] = { itemID = itemID, name = itemName, itemLevel = resultLevel, price = price, verifiedQueuedBrowse = verifiedQueuedBrowse }
            elseif price < existing.price then
                existing.price = price
                existing.itemID = itemID or existing.itemID
                existing.name = itemName or existing.name
                existing.itemLevel = resultLevel or existing.itemLevel
                existing.verifiedQueuedBrowse = verifiedQueuedBrowse or existing.verifiedQueuedBrowse
            end
        end
        if checked >= maxCount then break end
    end

    local captured = 0
    for _, key in ipairs(order) do
        local record = bestByKey[key]
        if record and CCACHE_SaveAuctionPrice(record.itemID, record.name, record.price, sourceText or "Visible AH rows", { itemLevel = record.itemLevel, verifiedQueuedBrowse = record.verifiedQueuedBrowse == true }) then
            captured = captured + 1
        end
    end
    return captured
end

local function CaptureBrowseResultsForRecord(record, limit)
    if type(record) ~= "table" then return 0 end
    if not C_AuctionHouse or type(C_AuctionHouse.GetBrowseResults) ~= "function" then return 0 end
    local ok, results = pcall(C_AuctionHouse.GetBrowseResults)
    if not ok then return 0 end
    -- When Search Next AH Item used a text/browse search, Blizzard may expose only browse rows.
    -- Use the active queued record as the fallback identity so the captured visible price lands
    -- on the matching CraftCache bag icon instead of becoming an unrelated anonymous cache row.
    return CaptureResultTable(results, "Visible AH browse rows for queued item", record, limit)
end

local function SaveSingleResultPrice(record, price, sourceText)
    price = tonumber(price or 0) or 0
    if price <= 0 or type(record) ~= "table" then return 0 end
    if CCACHE_SaveAuctionPrice(record.itemID, record.name, price, sourceText, { itemLevel = record.itemLevel, link = record.link, sourceItem = record }) then return 1 end
    return 0
end

local function CaptureCommodityResults(record, limit)
    if not record or not record.itemID or not C_AuctionHouse then return 0 end
    local best

    if type(C_AuctionHouse.GetNumCommoditySearchResults) == "function" and type(C_AuctionHouse.GetCommoditySearchResultInfo) == "function" then
        local okNum, num = pcall(C_AuctionHouse.GetNumCommoditySearchResults, record.itemID)
        num = okNum and tonumber(num or 0) or 0
        local maxCount = math.min(num, tonumber(limit or 200) or 200)
        for index = 1, maxCount do
            local okInfo, info = pcall(C_AuctionHouse.GetCommoditySearchResultInfo, record.itemID, index)
            if okInfo and type(info) == "table" then
                local price = PriceFromResult(info)
                if price and (not best or price < best) then best = price end
            end
        end
        if best then return SaveSingleResultPrice(record, best, "Visible AH commodity rows") end
    end

    if type(C_AuctionHouse.GetCommoditySearchResults) == "function" then
        local ok, results = pcall(C_AuctionHouse.GetCommoditySearchResults, record.itemID)
        if ok then return CaptureResultTable(results, "Visible AH commodity rows", record, limit) end
    end
    return 0
end

local function CaptureItemSearchResults(record, limit)
    if not record or not C_AuctionHouse then return 0 end
    local itemKey = record.itemKey or BuildItemKey(record.itemID, record.itemLevel)
    if not itemKey then return 0 end
    local fallback = { itemID = record.itemID, name = record.name, itemKey = itemKey, itemLevel = record.itemLevel, classID = record.classID, equipLoc = record.equipLoc }

    if type(C_AuctionHouse.GetNumItemSearchResults) == "function" and type(C_AuctionHouse.GetItemSearchResultInfo) == "function" then
        local okNum, num = pcall(C_AuctionHouse.GetNumItemSearchResults, itemKey)
        num = okNum and tonumber(num or 0) or 0
        local results = {}
        local maxCount = math.min(num, tonumber(limit or 200) or 200)
        for index = 1, maxCount do
            local okInfo, info = pcall(C_AuctionHouse.GetItemSearchResultInfo, itemKey, index)
            if okInfo and type(info) == "table" then results[#results + 1] = info end
        end
        local captured = CaptureResultTable(results, "Visible AH item rows", fallback, limit)
        if captured > 0 then return captured end
    end

    if type(C_AuctionHouse.GetItemSearchResults) == "function" then
        local ok, results = pcall(C_AuctionHouse.GetItemSearchResults, itemKey)
        if ok then return CaptureResultTable(results, "Visible AH item rows", fallback, limit) end
    end
    return 0
end


function CCACHE_CaptureVisibleAuctionPriceForRecord(record)
    record = NormalizeScanRecord(record, "AH")
    if not record then return false, "Missing queued item." end
    if not IsAuctionableRecord(record.itemID, record.name, record.link, record) then
        return false, "Queued item cannot be listed on AH."
    end
    local captured = 0
    if record.itemID then captured = CaptureCommodityResults(record, 200) end
    if captured <= 0 then captured = CaptureItemSearchResults(record, 200) end
    if captured <= 0 then captured = CaptureBrowseResultsForRecord(record, 200) end
    if captured <= 0 then return false, "No visible AH rows for " .. tostring(record.name or record.itemID or "queued item") .. "." end
    record.lastCapture = time and time() or 0
    return true, captured
end

local automationScheduled = false
local automationLastRun = 0

local function QueueHasPriceFirstWork()
    local summary = CCACHE_GetAuctionScanSearchSummary and CCACHE_GetAuctionScanSearchSummary() or nil
    if type(summary) ~= "table" then return false end
    if type(summary.awaiting) == "table" then return true end
    local remaining = tonumber(summary.remaining or 0) or 0
    local pending = tonumber(summary.pending or 0) or 0
    return remaining > 0 or pending > 0
end

local function RunPriceFirstAutomationStep()
    automationScheduled = false
    if not IsAuctionHouseVisible() then return false end
    if not QueueHasPriceFirstWork() then return false end
    local blockDelay = AuctionSearchBlockDelay()
    if blockDelay > 0 then
        return CCACHE_ScheduleAuctionPriceFirstAutomation(blockDelay)
    end
    automationLastRun = GetTime and GetTime() or 0
    if CCACHE_SearchAndCaptureNextAuctionScanItem then
        return CCACHE_SearchAndCaptureNextAuctionScanItem()
    end
    return false
end

function CCACHE_ScheduleAuctionPriceFirstAutomation(delay)
    if automationScheduled then return true end
    if not IsAuctionHouseVisible() then return false end
    if not QueueHasPriceFirstWork() then return false end
    local now = GetTime and GetTime() or 0
    local wait = tonumber(delay or AH_NEXT_SEARCH_DELAY_SECONDS) or AH_NEXT_SEARCH_DELAY_SECONDS
    local blockDelay = AuctionSearchBlockDelay()
    if blockDelay > 0 then wait = math.max(wait, blockDelay) end
    local since = now - (automationLastRun or 0)
    if since < AH_MIN_AUTOMATION_STEP_SECONDS then wait = math.max(wait, AH_MIN_AUTOMATION_STEP_SECONDS - since) end
    automationScheduled = true
    C_Timer.After(wait, RunPriceFirstAutomationStep)
    return true
end

local frame = CreateFrame("Frame")
local function SafeRegisterEvent(eventName)
    if frame and frame.RegisterEvent then pcall(frame.RegisterEvent, frame, eventName) end
end
SafeRegisterEvent("PLAYER_LOGIN")
SafeRegisterEvent("AUCTION_HOUSE_SHOW")
SafeRegisterEvent("AUCTION_HOUSE_CLOSED")
SafeRegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
SafeRegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
SafeRegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
SafeRegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        SanitizeCaches()
        return
    elseif event == "AUCTION_HOUSE_SHOW" then
        if CCACHE_MarkAuctionPriceSessionOpen then CCACHE_MarkAuctionPriceSessionOpen() end
        return
    elseif event == "AUCTION_HOUSE_CLOSED" then
        if CCACHE_MarkAuctionPriceSessionClosed then CCACHE_MarkAuctionPriceSessionClosed() end
        return
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        if CCACHE_ScheduleAuctionPriceFirstAutomation then CCACHE_ScheduleAuctionPriceFirstAutomation(AH_NEXT_SEARCH_DELAY_SECONDS) end
        return
    end
    local auction = EnsureAuctionDB()
    auction.scan.lastResultEvent = event
    auction.scan.lastResultEventAt = GetTime and GetTime() or 0
    local captured = 0
    if CCACHE_CaptureCurrentAuctionSearchPrices then captured = CCACHE_CaptureCurrentAuctionSearchPrices(true) or 0 end
    if CCACHE_ScheduleAuctionPriceFirstAutomation then
        if captured > 0 then
            CCACHE_ScheduleAuctionPriceFirstAutomation(AH_NEXT_SEARCH_DELAY_SECONDS)
        elseif type(auction.scan.awaiting) == "table" then
            -- Result events can fire just before Blizzard exposes full row data.
            -- Re-check almost immediately instead of waiting for the slower timeout path.
            CCACHE_ScheduleAuctionPriceFirstAutomation(AH_EVENT_RETRY_DELAY_SECONDS)
        end
    end
end)

local AH_PRICE_RETENTION_SECONDS = 7 * 86400

local function CCACHE_CompactAuctionPricesForSave()
    local db = BearMinimumDB.craft
    local prices = db and db.CraftCache and db.CraftCache.auction and db.CraftCache.auction.prices
    local cc = db and db.CraftCache
    if type(cc) == "table" then
        cc.currencyConversionV2 = nil
        cc.liquidation = nil
        cc.goldIntelligence = nil
    end
    if type(prices) ~= "table" then return end
    local cutoff = (type(time) == "function" and time() or 0) - AH_PRICE_RETENTION_SECONDS
    local tables = { prices.byItemID, prices.byName, prices.byVariant, prices.noResultByItemID, prices.noResultByName }
    if cutoff > 0 then
        for _, tbl in ipairs(tables) do
            if type(tbl) == "table" then
                for key, rec in pairs(tbl) do
                    if type(rec) == "table" then
                        local ts = tonumber(rec.updatedAt or rec.capturedAt or rec.seenAt or rec.timestamp or rec.lastSeen or rec.at)
                        if ts and ts > 0 and ts < cutoff then tbl[key] = nil end
                    end
                end
            end
        end
    end
    local byItemID = prices.byItemID
    if type(byItemID) ~= "table" then return end
    for key, rec in pairs(byItemID) do
        if type(rec) == "table" then
            rec.source = nil
            if rec.verifiedQueuedBrowse == false then rec.verifiedQueuedBrowse = nil end
            if rec.scanSource == "GI-BulkScan" or rec.scanSource == INTERNAL_SOURCE then rec.scanSource = nil end
            if rec.name == nil and tostring(rec.itemID) == key then rec.itemID = nil end
        end
    end
end
local compactFrame = CreateFrame and CreateFrame("Frame")
if compactFrame and compactFrame.RegisterEvent then
    compactFrame:RegisterEvent("PLAYER_LOGOUT")
    compactFrame:SetScript("OnEvent", CCACHE_CompactAuctionPricesForSave)
end
