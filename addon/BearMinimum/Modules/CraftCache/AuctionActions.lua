BearMinimum = BearMinimum or {}

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local BUY_PENDING_TIMEOUT_SECONDS = 12
local BUY_WAIT_NOTICE_SECONDS = 0.35
local BUY_CONFIRM_TIMEOUT_SECONDS = 7
local SELL_PENDING_TIMEOUT_SECONDS = 8
local SELL_RECENT_POST_TTL_SECONDS = 20
local SELL_STATUS_TTL_SECONDS = 12
local DEFAULT_AH_DURATION = 3

local function EnsureAuctionDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or (CCACHE_DB and CCACHE_DB() or {})
    db.auction = db.auction or {}
    db.auction.buy = db.auction.buy or {}
    db.auction.sell = db.auction.sell or {}
    db.auction.sell.lastPrices = db.auction.sell.lastPrices or {}
    db.auction.sell.skipped = db.auction.sell.skipped or {}
    return db.auction
end

local function Now()
    return time and time() or 0
end

local function AuctionHouseVisible()
    if CCACHE_IsAuctionHouseVisible then return CCACHE_IsAuctionHouseVisible() == true end
    local frame = _G and _G.AuctionHouseFrame
    return frame and frame.IsShown and frame:IsShown() == true
end

local function MoneyText(value)
    if CCACHE_FormatMoney then return CCACHE_FormatMoney(value) end
    return tostring(value or 0) .. "c"
end

local function ItemLabel(entry)
    if type(entry) ~= "table" then return "item" end
    if entry.link and entry.link ~= "" then return entry.link end
    return tostring(entry.name or entry.itemID or "item")
end

local function SellPriceKey(itemID, name, itemLevel)
    local id = tonumber(itemID or 0) or 0
    local level = tonumber(itemLevel or 0) or 0
    if id > 0 and level > 0 then return "variant:" .. tostring(id) .. ":" .. tostring(level) end
    if id > 0 then return "id:" .. tostring(id) end
    local text = tostring(name or "")
    if text ~= "" then return "name:" .. text:lower() end
    return nil
end

local function RecordLastSellPrice(auction, item, price)
    if type(item) ~= "table" then return false end
    price = tonumber(price or 0) or 0
    if price <= 0 then return false end
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.lastPrices = auction.sell.lastPrices or {}
    local key = SellPriceKey(item.itemID, item.name, item.itemLevel)
    if not key then return false end
    auction.sell.lastPrices[key] = {
        itemID = item.itemID,
        name = item.name,
        link = item.link,
        itemLevel = item.itemLevel,
        price = price,
        lastSeen = Now(),
    }
    return true
end

function CCACHE_ReadAuctionLastSellPrice(itemID, name, itemLevel)
    local auction = EnsureAuctionDB()
    local prices = auction.sell and auction.sell.lastPrices or nil
    if type(prices) ~= "table" then return nil end
    local key = SellPriceKey(itemID, name, itemLevel)
    local record = key and prices[key] or nil
    if type(record) ~= "table" then return nil end
    local price = tonumber(record.price or 0) or 0
    if price <= 0 then return nil end
    return price, record
end

local function ReadReadyPrice(itemID, name, itemLevel, link, rawItem)
    local checkLink = (type(link) == "string" and link) or (type(rawItem) == "table" and (rawItem.itemLink or rawItem.link)) or nil
    if (not checkLink or not checkLink:find("battlepet:", 1, true)) and type(rawItem) == "table" and rawItem.bag ~= nil and rawItem.slot ~= nil then
        if _G.C_Container and _G.C_Container.GetContainerItemLink then
            local okL, bagLink = pcall(_G.C_Container.GetContainerItemLink, rawItem.bag, rawItem.slot)
            if okL and type(bagLink) == "string" and bagLink ~= "" then checkLink = bagLink end
        end
    end
    local isPetCage = (tonumber(itemID) == 82800) or (type(checkLink) == "string" and checkLink:find("battlepet:", 1, true) ~= nil)
    if isPetCage then
        local speciesID = type(checkLink) == "string" and tonumber(checkLink:match("battlepet:(%d+):")) or nil
        local db = _G and _G.BearMinimumDB.craft
        local gi = db and db.CraftCache and db.CraftCache.goldIntelligence
        local rec = nil
        if speciesID and gi and type(gi.petPrices) == "table" then
            rec = gi.petPrices[speciesID] or gi.petPrices[tostring(speciesID)]
        end
        local petPrice = type(rec) == "table" and tonumber(rec.price or 0) or 0
        if petPrice > 0 then
            return petPrice
        end
        if CCACHE_Print then
            local bagVal = type(rawItem) == "table" and tostring(rawItem.bag) or "nil"
            local slotVal = type(rawItem) == "table" and tostring(rawItem.slot) or "nil"
            CCACHE_Print(string.format("[PetPrice] miss itemID=%s species=%s name=%s bag=%s slot=%s hasGI=%s", tostring(itemID), tostring(speciesID), tostring(name), bagVal, slotVal, tostring(gi ~= nil)))
        end
    end
    local info = CCACHE_ReadAuctionPriceInfo and CCACHE_ReadAuctionPriceInfo(itemID, name, itemLevel) or nil
    local price = type(info) == "table" and tonumber(info.price or 0) or 0
    if not (type(info) == "table" and info.hasPrice == true and price > 0) then return nil end
    if CCACHE_AuctionPriceReadyForDecision and CCACHE_AuctionPriceReadyForDecision(itemID, name, itemLevel) ~= true then return nil end
    return price
end

local function PendingBuyValid(pending)
    if type(pending) ~= "table" then return false end
    local startedAt = tonumber(pending.startedAt or 0) or 0
    if startedAt <= 0 then return false end
    return (Now() - startedAt) <= BUY_PENDING_TIMEOUT_SECONDS
end

local RefreshOpenAuctionPanelSoon

local function ClearPendingBuy(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.buy.pendingPurchase = nil
end

local function PendingSellValid(pending)
    if type(pending) ~= "table" then return false end
    local startedAt = tonumber(pending.startedAt or 0) or 0
    if startedAt <= 0 then return false end
    return (Now() - startedAt) <= SELL_PENDING_TIMEOUT_SECONDS
end

local function ClearPendingSell(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.pendingPost = nil
end

local function SellStatusTargetKey(entry)
    if type(entry) ~= "table" then return nil end
    local itemID = tonumber(entry.itemID or 0) or 0
    local level = tonumber(entry.itemLevel or 0) or 0
    local name = tostring(entry.name or "")
    if itemID > 0 then return tostring(itemID) .. ":" .. tostring(level) end
    if name ~= "" then return "name:" .. name:lower() .. ":" .. tostring(level) end
    return nil
end

local function SetSellStatus(auction, text, kind, targetKey)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.lastStatus = tostring(text or "")
    auction.sell.lastStatusKind = kind or "info"
    auction.sell.lastStatusAt = Now()
    auction.sell.lastStatusTargetKey = targetKey
end

local function GetSellStatus(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    local text = tostring(auction.sell.lastStatus or "")
    local at = tonumber(auction.sell.lastStatusAt or 0) or 0
    if text == "" or at <= 0 or (Now() - at) > SELL_STATUS_TTL_SECONDS then return nil end
    return text
end

local function ReadBagSlotStackCount(bag, slot)
    if not (C_Container and C_Container.GetContainerItemInfo and bag and slot) then return nil end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not ok then return nil end
    if type(info) == "table" then return tonumber(info.stackCount or info.count or 0) or 0 end
    return nil
end

local function SellLocationKey(bag, slot)
    return tostring(bag or "?") .. ":" .. tostring(slot or "?")
end

local function PruneRecentSellPosts(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.recentPosts = auction.sell.recentPosts or {}
    local recent = auction.sell.recentPosts
    for index = #recent, 1, -1 do
        local marker = recent[index]
        local startedAt = tonumber(marker and marker.startedAt or 0) or 0
        local before = tonumber(marker and marker.locationCount or 0) or 0
        local current = marker and ReadBagSlotStackCount(marker.bag, marker.slot) or nil
        if startedAt <= 0 or (Now() - startedAt) > SELL_RECENT_POST_TTL_SECONDS or (current ~= nil and before > 0 and current < before) then
            table.remove(recent, index)
        end
    end
end

local function SellLocationRecentlyPosted(auction, itemID, bag, slot)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    PruneRecentSellPosts(auction)
    local wantedID = tonumber(itemID or 0) or 0
    local key = SellLocationKey(bag, slot)
    for _, marker in ipairs(auction.sell.recentPosts or {}) do
        local markerID = tonumber(marker.itemID or 0) or 0
        if marker.locationKey == key and (wantedID <= 0 or markerID <= 0 or wantedID == markerID) then
            return true
        end
    end
    return false
end

local function MarkAcceptedSellPost(auction, pending, reason)
    if type(pending) ~= "table" then return end
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.recentPosts = auction.sell.recentPosts or {}
    local key = SellLocationKey(pending.bag, pending.slot)
    for index = #auction.sell.recentPosts, 1, -1 do
        if auction.sell.recentPosts[index].locationKey == key then table.remove(auction.sell.recentPosts, index) end
    end
    auction.sell.recentPosts[#auction.sell.recentPosts + 1] = {
        itemID = pending.itemID,
        name = pending.name,
        link = pending.link,
        bag = pending.bag,
        slot = pending.slot,
        quantity = pending.quantity,
        price = pending.price,
        startedAt = Now(),
        locationCount = tonumber(pending.locationCount or 0) or 0,
        locationKey = key,
        reason = reason or "accepted",
    }
    RecordLastSellPrice(auction, pending, pending.price)
    if CCACHE_MarkAuctionUndercutRepostPosted then CCACHE_MarkAuctionUndercutRepostPosted(pending) end
    SetSellStatus(auction, "Posted " .. ItemLabel(pending) .. ". Waiting for bags to update.", "success", SellStatusTargetKey(pending))
end

local function ExpirePendingSellIfNeeded(auction, pending)
    if type(pending) ~= "table" then return false end
    if PendingSellValid(pending) then return false end
    SetSellStatus(auction, "Blizzard did not confirm the auction post for " .. ItemLabel(pending) .. ". It remains in Sell and can be retried.", "failed", SellStatusTargetKey(pending))
    ClearPendingSell(auction)
    RefreshOpenAuctionPanelSoon(0.05, "sell-expired")
    return true
end

local function CopyAdjustedSellItem(item, locations, count)
    if type(item) ~= "table" or type(locations) ~= "table" or #locations <= 0 then return nil end
    local copy = {}
    for key, value in pairs(item) do copy[key] = value end
    copy.locations = locations
    copy.count = count
    copy.quantity = count
    local text = {}
    for index, loc in ipairs(locations) do
        if index > 2 then text[#text + 1] = "+" .. tostring(#locations - 2); break end
        text[#text + 1] = "Bag " .. tostring(loc.bag) .. "/" .. tostring(loc.slot)
    end
    copy.locationText = table.concat(text, ", ")
    return copy
end

function CCACHE_AdjustAuctionSellItemForRecentPosts(item)
    if type(item) ~= "table" then return nil end
    local auction = EnsureAuctionDB()
    PruneRecentSellPosts(auction)
    local itemID = item.itemID
    if type(item.locations) ~= "table" or #item.locations <= 0 then
        if SellLocationRecentlyPosted(auction, itemID, item.bag, item.slot) then return nil end
        return item
    end

    local kept, count, removed = {}, 0, false
    for _, loc in ipairs(item.locations) do
        local bag, slot = tonumber(loc.bag), tonumber(loc.slot)
        if bag and slot and SellLocationRecentlyPosted(auction, itemID, bag, slot) then
            removed = true
        else
            kept[#kept + 1] = loc
            count = count + (tonumber(loc.count or 1) or 1)
        end
    end
    if not removed then return item end
    return CopyAdjustedSellItem(item, kept, count)
end

function CCACHE_GetAuctionSellHiddenPostSummary()
    local auction = EnsureAuctionDB()
    PruneRecentSellPosts(auction)
    local recent = auction.sell and auction.sell.recentPosts or nil
    local count = type(recent) == "table" and #recent or 0
    if count <= 0 then return nil end

    local first = recent[1]
    local label = first and ItemLabel(first) or "posted item"
    if count == 1 then
        return "waiting for bags to update after posted " .. label
    end
    return "waiting for bags to update after " .. tostring(count) .. " posted items"
end

function CCACHE_GetAuctionSellStatusText()
    return GetSellStatus(EnsureAuctionDB())
end

function CCACHE_GetAuctionSellStatusKind()
    local auction = EnsureAuctionDB()
    local text = GetSellStatus(auction)
    if not text then return nil end
    return auction.sell.lastStatusKind or "info"
end

function CCACHE_GetAuctionSellStatusTargetKey()
    local auction = EnsureAuctionDB()
    local text = GetSellStatus(auction)
    if not text then return nil end
    return auction.sell.lastStatusTargetKey
end

function CCACHE_GetAuctionSellTargetKey(entry)
    return SellStatusTargetKey(entry)
end

local function ConfirmPendingSellIfBagChanged(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    local pending = auction.sell and auction.sell.pendingPost or nil
    if not PendingSellValid(pending) then
        ExpirePendingSellIfNeeded(auction, pending)
        return false
    end

    local before = tonumber(pending.locationCount or 0) or 0
    local current = ReadBagSlotStackCount(pending.bag, pending.slot)
    if current ~= nil and before > 0 and current < before then
        MarkAcceptedSellPost(auction, pending, "bag changed")
        if CCACHE_Print then CCACHE_Print("Posted " .. ItemLabel(pending) .. " x" .. tostring(pending.quantity or 0) .. " at " .. MoneyText(pending.price or 0) .. " each for max duration.") end
        ClearPendingSell(auction)
        RefreshOpenAuctionPanelSoon(0.05, "sell-bag-confirmed")
        return true
    end
    return false
end

function CCACHE_GetAuctionSellPendingPost()
    local auction = EnsureAuctionDB()
    local pending = auction.sell and auction.sell.pendingPost or nil
    if not PendingSellValid(pending) then
        ExpirePendingSellIfNeeded(auction, pending)
        return nil
    end
    return pending
end

local function IsCraftCachePanelVisibleForRefresh()
    return type(CCACHE_IsPanelShown) ~= "function" or CCACHE_IsPanelShown() == true
end

RefreshOpenAuctionPanelSoon = function(delay)
    if not CCACHE_RefreshOpenPanel or not IsCraftCachePanelVisibleForRefresh() then return end
    local wait = tonumber(delay or 0.05) or 0.05
    if CCACHE_RequestOpenPanelRefresh and wait < 0.50 then
        CCACHE_RequestOpenPanelRefresh(false, wait)
        return
    end
    C_Timer.After(wait, function()
        if CCACHE_RefreshOpenPanel and IsCraftCachePanelVisibleForRefresh() then CCACHE_RefreshOpenPanel() end
    end)
end

local function ReconcilePatronBuyListAfterPurchase()
    local function refreshRemaining()
        if CCACHE_ReconcileAuctionBuyEntriesWithBags then CCACHE_ReconcileAuctionBuyEntriesWithBags("purchase completed") end
        local remaining = CCACHE_GetAuctionBuyEntries and CCACHE_GetAuctionBuyEntries() or {}
        if CCACHE_EnsureAuctionPriceFirstScan then CCACHE_EnsureAuctionPriceFirstScan(remaining) end
        if type(remaining) == "table" and #remaining > 0 and AuctionHouseVisible() and CCACHE_StartAuctionPriceFirstAutomation then
            CCACHE_StartAuctionPriceFirstAutomation()
        end
        RefreshOpenAuctionPanelSoon(0.05, "purchase-reconcile")
    end

    C_Timer.After(0.25, refreshRemaining)
end

local function ResolvePurchasedBuyTarget(pending)
    if type(pending) ~= "table" then return end
    local quantity = tonumber(pending.quantity or 0) or 0
    if CCACHE_ResolveAuctionBuyEntry then
        CCACHE_ResolveAuctionBuyEntry(pending.itemID, pending.name, quantity, "purchase completed")
    end
    if CCACHE_RemoveAuctionScanRecordsForItem then
        CCACHE_RemoveAuctionScanRecordsForItem(pending.itemID, pending.name, "BUY")
    end
    ReconcilePatronBuyListAfterPurchase()
    RefreshOpenAuctionPanelSoon(0.05, "purchase-resolved")
end


local CancelCommodityPurchase

local function PendingStillCurrent(auction, pending)
    if type(auction) ~= "table" or type(pending) ~= "table" then return false end
    return auction.buy and auction.buy.pendingPurchase == pending and PendingBuyValid(pending) == true
end

local function ScheduleBuyWaitNotice(auction, pending)
    if not (C_Timer and type(C_Timer.After) == "function") then return end
    C_Timer.After(BUY_WAIT_NOTICE_SECONDS, function()
        if not PendingStillCurrent(auction, pending) then return end
        if pending.state ~= "started" then return end
        if pending.waitNoticePrinted == true then return end
        pending.waitNoticePrinted = true
        if CCACHE_Print then
            CCACHE_Print("Waiting for Blizzard price confirmation for " .. ItemLabel(pending) .. ". CraftCache will auto-confirm if the confirmed price is not higher.")
        end
    end)
end

local function ScheduleBuyConfirmationTimeout(auction, pending)
    if not (C_Timer and type(C_Timer.After) == "function") then return end
    C_Timer.After(BUY_CONFIRM_TIMEOUT_SECONDS, function()
        if not PendingStillCurrent(auction, pending) then return end
        if pending.state ~= "started" then return end
        CancelCommodityPurchase()
        ClearPendingBuy(auction)
        if CCACHE_Print then
            CCACHE_Print("CraftCache stopped purchase for " .. ItemLabel(pending) .. ": Blizzard did not return price confirmation fast enough. Click Buy Next Item again to retry.")
        end
        RefreshOpenAuctionPanelSoon(0.05, "buy-confirm-timeout")
    end)
end

function CCACHE_GetAuctionBuyPendingPurchase()
    local auction = EnsureAuctionDB()
    local pending = auction.buy.pendingPurchase
    if not PendingBuyValid(pending) then
        ClearPendingBuy(auction)
        return nil
    end
    return pending
end

local function CanUseCommodityBuyAPI()
    return C_AuctionHouse and type(C_AuctionHouse.StartCommoditiesPurchase) == "function" and type(C_AuctionHouse.ConfirmCommoditiesPurchase) == "function"
end

local function StartCommodityPurchase(target)
    if type(target) ~= "table" then return false, "missing buy target" end
    local itemID = tonumber(target.itemID or 0) or 0
    local quantity = tonumber(target.quantity or 0) or 0
    if itemID <= 0 then return false, "missing itemID" end
    if quantity <= 0 then return false, "missing quantity" end
    if not CanUseCommodityBuyAPI() then return false, "Blizzard commodity purchase API is unavailable" end
    local ok, err = pcall(C_AuctionHouse.StartCommoditiesPurchase, itemID, quantity)
    if not ok then return false, tostring(err or "Blizzard rejected commodity purchase start") end
    return true
end

local function ConfirmCommodityPurchase(pending)
    if type(pending) ~= "table" then return false, "missing pending purchase" end
    local itemID = tonumber(pending.itemID or 0) or 0
    local quantity = tonumber(pending.quantity or 0) or 0
    if itemID <= 0 or quantity <= 0 then return false, "pending purchase lost its item or quantity" end
    if not CanUseCommodityBuyAPI() then return false, "Blizzard commodity purchase API is unavailable" end
    local ok, err = pcall(C_AuctionHouse.ConfirmCommoditiesPurchase, itemID, quantity)
    if not ok then return false, tostring(err or "Blizzard rejected commodity purchase confirm") end
    return true
end

function CancelCommodityPurchase()
    if C_AuctionHouse and type(C_AuctionHouse.CancelCommoditiesPurchase) == "function" then
        pcall(C_AuctionHouse.CancelCommoditiesPurchase)
    end
end

local function StoreConfirmedBuyPrice(pending, unitPrice, source)
    if type(pending) ~= "table" then return false end
    unitPrice = tonumber(unitPrice or 0) or 0
    if unitPrice <= 0 then return false end
    if CCACHE_SaveAuctionPrice then
        return CCACHE_SaveAuctionPrice(pending.itemID, pending.name, unitPrice, source or "Blizzard buy confirmation", { itemLevel = pending.itemLevel }) == true
    elseif CCACHE_StoreBearMinimumAHPrice then
        return CCACHE_StoreBearMinimumAHPrice(pending.itemID, pending.name, unitPrice, source or "Blizzard buy confirmation", pending.itemLevel) == true
    end
    return false
end

local function ConfirmPendingBuyIfPriceSafe(auction, pending, confirmedUnitPrice, confirmedTotalPrice)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    if type(pending) ~= "table" then return false end
    if pending.state == "confirming" then return false end

    local capturedUnitPrice = tonumber(pending.price or 0) or 0
    local requestedQuantity = tonumber(pending.quantity or 0) or 0
    local unitPrice = tonumber(confirmedUnitPrice or 0) or 0
    local totalPrice = tonumber(confirmedTotalPrice or 0) or 0

    if capturedUnitPrice <= 0 or requestedQuantity <= 0 or unitPrice <= 0 then
        CancelCommodityPurchase()
        if CCACHE_Print then CCACHE_Print("Blizzard returned an unusable purchase price for " .. ItemLabel(pending) .. ". No purchase was made.") end
        ClearPendingBuy(auction)
        RefreshOpenAuctionPanelSoon(0.05, "buy-price-invalid")
        return false
    end

    local maxTotal = capturedUnitPrice * requestedQuantity
    if unitPrice > capturedUnitPrice or (totalPrice > 0 and totalPrice > maxTotal) then
        CancelCommodityPurchase()
        StoreConfirmedBuyPrice(pending, unitPrice, "Blizzard buy confirmation price changed")
        if CCACHE_Print then
            CCACHE_Print("CraftCache updated " .. ItemLabel(pending) .. " from " .. MoneyText(capturedUnitPrice) .. " to " .. MoneyText(unitPrice) .. " each. Click Buy Next Item again to buy at the updated visible price.")
        end
        ClearPendingBuy(auction)
        RefreshOpenAuctionPanelSoon(0.05, "buy-price-changed")
        return false
    end

    pending.state = "confirming"
    pending.confirmedAt = Now()
    pending.confirmedUnitPrice = unitPrice
    pending.confirmedTotalPrice = totalPrice

    local ok, err = ConfirmCommodityPurchase(pending)
    if ok then
        if CCACHE_Print then
            CCACHE_Print("Buying " .. ItemLabel(pending) .. " x" .. tostring(requestedQuantity) .. " at " .. MoneyText(unitPrice) .. " each.")
        end
        return true
    end

    CancelCommodityPurchase()
    ClearPendingBuy(auction)
    if CCACHE_Print then CCACHE_Print("CraftCache could not confirm purchase: " .. tostring(err or "unknown error")) end
    RefreshOpenAuctionPanelSoon(0.05, "buy-confirm-failed")
    return false
end

local function EnsureBuyPricesReady(preview)
    local missing = tonumber(preview and preview.missingPrice or 0) or 0
    if missing <= 0 then return true end
    if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
    if CCACHE_Print then
        CCACHE_Print("CraftCache must finish AH price capture for " .. tostring(missing) .. " buy reagent" .. (missing == 1 and "" or "s") .. " before buying. No purchase was attempted.")
    end
    return false
end

function CCACHE_RunAuctionBuyNextPurchase()
    if not AuctionHouseVisible() then
        DiagnosticEvent("auction", "purchase_rejected", { reason = "auction-house-closed" })
        if CCACHE_Print then CCACHE_Print("Open the Blizzard Auction House before using Buy Next Item.") end
        return false
    end

    local auction = EnsureAuctionDB()
    local pending = CCACHE_GetAuctionBuyPendingPurchase()
    if pending then
        if pending.state == "confirming" then
            if CCACHE_Print then CCACHE_Print("CraftCache is waiting for Blizzard to complete the purchase for " .. ItemLabel(pending) .. ".") end
        else
            if CCACHE_Print then CCACHE_Print("Waiting for Blizzard price confirmation for " .. ItemLabel(pending) .. ". CraftCache will buy automatically only if the confirmed price is not higher than the visible price.") end
        end
        DiagnosticEvent("auction", "purchase_deferred", { reason = "purchase-pending", state = pending.state or "unknown" })
        return false
    end

    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or {}
    if not EnsureBuyPricesReady(preview) then
        DiagnosticEvent("auction", "purchase_deferred", { reason = "prices-not-ready" })
        return false
    end
    local target = type(preview.next) == "table" and preview.next or nil
    if not target then
        DiagnosticEvent("auction", "purchase_rejected", { reason = "no-priced-target" })
        if CCACHE_Print then CCACHE_Print("No fully priced Patron buy target is ready. No purchase was attempted.") end
        return false
    end
    if not target.itemID then
        DiagnosticEvent("auction", "purchase_rejected", { reason = "missing-item-id", quantity = tonumber(target.quantity or 0) or 0 })
        if CCACHE_Print then CCACHE_Print("CraftCache can only buy commodity reagents by itemID right now. No purchase was attempted.") end
        return false
    end

    local unitPrice = ReadReadyPrice(target.itemID, target.name, target.itemLevel, target.link, target)
    if not unitPrice then
        DiagnosticEvent("auction", "purchase_deferred", { reason = "price-lost", itemID = tonumber(target.itemID or 0) or 0, quantity = tonumber(target.quantity or 0) or 0 })
        if CCACHE_Print then CCACHE_Print("CraftCache lost the AH price for " .. ItemLabel(target) .. ". Repricing before buy.") end
        if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
        return false
    end

    local pendingStart = {
        itemID = target.itemID,
        name = target.name,
        link = target.link,
        quantity = tonumber(target.quantity or 0) or 0,
        price = unitPrice,
        itemLevel = target.itemLevel,
        total = unitPrice * (tonumber(target.quantity or 0) or 0),
        state = "started",
        startedAt = Now(),
    }
    auction.buy.pendingPurchase = pendingStart

    local ok, err = StartCommodityPurchase(target)
    if not ok then
        if auction.buy and auction.buy.pendingPurchase == pendingStart then ClearPendingBuy(auction) end
        DiagnosticEvent("auction", "purchase_failed", { reason = tostring(err or "unknown-error"), itemID = tonumber(target.itemID or 0) or 0, quantity = tonumber(target.quantity or 0) or 0 })
        if CCACHE_Print then CCACHE_Print("CraftCache could not prepare purchase: " .. tostring(err or "unknown error")) end
        return false
    end

    DiagnosticEvent("auction", "purchase_started", {
        itemID = tonumber(target.itemID or 0) or 0,
        quantity = tonumber(target.quantity or 0) or 0,
        unitPrice = tonumber(unitPrice or 0) or 0,
    })
    ScheduleBuyWaitNotice(auction, pendingStart)
    ScheduleBuyConfirmationTimeout(auction, pendingStart)
    return true
end

local function AuctionDurationLong()
    if Enum and Enum.AuctionHouseDuration then
        return Enum.AuctionHouseDuration.Long or Enum.AuctionHouseDuration.Medium or DEFAULT_AH_DURATION
    end
    return DEFAULT_AH_DURATION
end

local FirstSellLocation
local LiveSellItemForPost

FirstSellLocation = function(item)
    if type(item) ~= "table" then return nil end
    local auction = EnsureAuctionDB()
    if type(item.locations) == "table" then
        for _, loc in ipairs(item.locations) do
            local bag = tonumber(loc.bag)
            local slot = tonumber(loc.slot)
            if bag and slot and not SellLocationRecentlyPosted(auction, item.itemID, bag, slot) then
                return bag, slot, tonumber(loc.count or item.count or 1) or 1
            end
        end
    end
    local bag = tonumber(item.bag)
    local slot = tonumber(item.slot)
    if bag and slot and not SellLocationRecentlyPosted(auction, item.itemID, bag, slot) then return bag, slot, tonumber(item.count or item.quantity or 1) or 1 end
    return nil
end


local SELL_SKIP_TTL_SECONDS = 60 * 60

local function ReadBagSlotItemID(bag, slot)
    if not (C_Container and C_Container.GetContainerItemInfo and bag and slot) then return nil end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not ok then return nil end
    if type(info) == "table" then return tonumber(info.itemID or 0) or 0 end
    return nil
end

local function SellSkipItemKey(item)
    if type(item) ~= "table" then return nil end
    local bag, slot = FirstSellLocation(item)
    local itemID = tonumber(item.itemID or 0) or 0
    if bag and slot then return "loc:" .. tostring(bag) .. ":" .. tostring(slot) .. ":" .. tostring(itemID), bag, slot end
    local targetKey = SellStatusTargetKey(item)
    if targetKey then return "target:" .. tostring(targetKey) end
    local name = tostring(item.name or "")
    if name ~= "" then return "name:" .. name:lower() end
    return nil
end

local function EnsureSkippedSell(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell = auction.sell or {}
    auction.sell.skipped = auction.sell.skipped or {}
    return auction.sell.skipped
end

local function PruneSkippedSell(auction)
    local skipped = EnsureSkippedSell(auction)
    local now = Now()
    for key, marker in pairs(skipped) do
        local at = tonumber(marker and marker.skippedAt or 0) or 0
        local expired = at <= 0 or (now - at) > SELL_SKIP_TTL_SECONDS
        if not expired and type(marker) == "table" and marker.bag and marker.slot then
            local currentID = ReadBagSlotItemID(marker.bag, marker.slot)
            local markerID = tonumber(marker.itemID or 0) or 0
            if currentID == nil or (markerID > 0 and currentID > 0 and currentID ~= markerID) then expired = true end
        end
        if expired then skipped[key] = nil end
    end
end

local function ClearSkippedSell(auction)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    if auction.sell then auction.sell.skipped = {} end
end

local function IsSellItemSkipped(item)
    local auction = EnsureAuctionDB()
    PruneSkippedSell(auction)
    local key = SellSkipItemKey(item)
    if not key then return false end
    return type(auction.sell.skipped) == "table" and type(auction.sell.skipped[key]) == "table"
end

function CCACHE_AuctionSellItemSkipped(item)
    return IsSellItemSkipped(item) == true
end

local function MarkSellItemSkipped(item)
    if type(item) ~= "table" then return false end
    local auction = EnsureAuctionDB()
    PruneSkippedSell(auction)
    local key, bag, slot = SellSkipItemKey(item)
    if not key then return false end
    local skipped = EnsureSkippedSell(auction)
    skipped[key] = {
        itemID = item.itemID,
        name = item.name,
        link = item.link,
        itemLevel = item.itemLevel,
        bag = bag,
        slot = slot,
        skippedAt = Now(),
    }
    if CCACHE_RemoveAuctionScanRecordsForItem then CCACHE_RemoveAuctionScanRecordsForItem(item.itemID, item.name, item.groupKey == "Sell" and "SELL" or "AH") end
    return true
end

local function FirstUnskippedSellItem(sellItems)
    if type(sellItems) ~= "table" then return nil end
    for _, rawItem in ipairs(sellItems) do
        if type(rawItem) == "table" then
            local item = LiveSellItemForPost(rawItem)
            if type(item) == "table" and not IsSellItemSkipped(item) then return item end
        end
    end
    return nil
end

local function CreateItemLocation(bag, slot)
    if not (ItemLocation and type(ItemLocation.CreateFromBagAndSlot) == "function") then return nil end
    local ok, location = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    if ok and location then return location end
    return nil
end

local function LocationHasItem(location)
    if not location then return false end
    if location.IsValid and type(location.IsValid) == "function" then
        local okValid, valid = pcall(location.IsValid, location)
        if okValid and valid ~= true then return false end
    end
    if C_Item and type(C_Item.DoesItemExist) == "function" then
        local ok, exists = pcall(C_Item.DoesItemExist, location)
        if ok then return exists == true end
    end
    return true
end

local function ReadAvailablePostCount(location)
    if not (location and C_AuctionHouse and type(C_AuctionHouse.GetAvailablePostCount) == "function") then return nil end
    local ok, count = pcall(C_AuctionHouse.GetAvailablePostCount, location)
    if ok then return tonumber(count or 0) or 0 end
    return nil
end

local function ValidateSellLocationForPost(location)
    if not LocationHasItem(location) then return false, "bag slot no longer has that item" end
    if C_AuctionHouse and type(C_AuctionHouse.IsSellItemValid) == "function" then
        local ok, valid = pcall(C_AuctionHouse.IsSellItemValid, location, false)
        if ok and valid ~= true then return false, "Blizzard says this item cannot be posted" end
    end
    local available = ReadAvailablePostCount(location)
    if available ~= nil and available <= 0 then return false, "Blizzard reports no available post count for that slot" end
    return true, available
end

local function IsDeleteWorkflowSellItem(item)
    if type(item) ~= "table" then return false end
    if CCACHE_IsDeleteWorkflowItem then
        local ok, canDelete = pcall(CCACHE_IsDeleteWorkflowItem, item)
        return ok and canDelete == true
    end
    return false
end

local function MarkAcceptedSellDelete(auction, item, bag, slot, locationCount)
    auction = type(auction) == "table" and auction or EnsureAuctionDB()
    auction.sell.recentPosts = auction.sell.recentPosts or {}
    local marker = {
        itemID = item.itemID,
        name = item.name,
        link = item.link,
        bag = bag,
        slot = slot,
        quantity = tonumber(item.count or item.quantity or locationCount or 1) or 1,
        price = 0,
        itemLevel = item.itemLevel,
        startedAt = Now(),
        locationCount = tonumber(locationCount or 0) or 0,
        locationKey = SellLocationKey(bag, slot),
        reason = "delete",
    }
    for index = #auction.sell.recentPosts, 1, -1 do
        if auction.sell.recentPosts[index].locationKey == marker.locationKey then table.remove(auction.sell.recentPosts, index) end
    end
    auction.sell.recentPosts[#auction.sell.recentPosts + 1] = marker
    SetSellStatus(auction, "Deleted " .. ItemLabel(item) .. ". Waiting for bags to update.", "success", SellStatusTargetKey(item))
end

local function PickupBagSlotItem(bag, slot)
    if C_Container and type(C_Container.PickupContainerItem) == "function" then
        local ok, err = pcall(C_Container.PickupContainerItem, bag, slot)
        if not ok then return false, tostring(err or "Blizzard rejected item pickup") end
        return true
    end
    if type(PickupContainerItem) == "function" then
        local ok, err = pcall(PickupContainerItem, bag, slot)
        if not ok then return false, tostring(err or "Blizzard rejected item pickup") end
        return true
    end
    return false, "Blizzard item pickup API is unavailable"
end

local function CursorHasPickedItem()
    if type(CursorHasItem) == "function" then
        local ok, hasItem = pcall(CursorHasItem)
        if ok then return hasItem == true end
    end
    return true
end

local function DeleteSellTarget(item)
    if InCombatLockdown and InCombatLockdown() then
        if CCACHE_Print then CCACHE_Print("CraftCache cannot delete items during combat.") end
        return false
    end
    if not IsDeleteWorkflowSellItem(item) then
        if CCACHE_Print then CCACHE_Print("CraftCache refused to delete " .. ItemLabel(item) .. ": it is no longer a safe manual SELL delete item.") end
        return false
    end
    local bag, slot, locationCount = FirstSellLocation(item)
    if not (bag and slot) then
        if CCACHE_Print then CCACHE_Print("CraftCache could not find the bag slot for " .. ItemLabel(item) .. ".") end
        return false
    end
    if ClearCursor then pcall(ClearCursor) end
    local picked, pickReason = PickupBagSlotItem(bag, slot)
    if not picked then
        if ClearCursor then pcall(ClearCursor) end
        if CCACHE_Print then CCACHE_Print("CraftCache could not pick up " .. ItemLabel(item) .. " for deletion: " .. tostring(pickReason or "unknown error") .. ".") end
        return false
    end
    if not CursorHasPickedItem() then
        if ClearCursor then pcall(ClearCursor) end
        if CCACHE_Print then CCACHE_Print("CraftCache could not delete " .. ItemLabel(item) .. ": cursor did not receive the item.") end
        return false
    end
    if not (DeleteCursorItem and type(DeleteCursorItem) == "function") then
        if ClearCursor then pcall(ClearCursor) end
        if CCACHE_Print then CCACHE_Print("CraftCache cannot delete " .. ItemLabel(item) .. ": DeleteCursorItem is unavailable.") end
        return false
    end
    local ok, err = pcall(DeleteCursorItem)
    if not ok then
        if ClearCursor then pcall(ClearCursor) end
        if CCACHE_Print then CCACHE_Print("CraftCache could not delete " .. ItemLabel(item) .. ": " .. tostring(err or "unknown error") .. ".") end
        return false
    end
    MarkAcceptedSellDelete(EnsureAuctionDB(), item, bag, slot, locationCount)
    if CCACHE_Print then CCACHE_Print("Deleted " .. ItemLabel(item) .. " from the manual SELL queue.") end
    RefreshOpenAuctionPanelSoon(0.05, "manual-delete")
    return true
end

local function IsProtectedSellItem(item)
    if type(item) ~= "table" then return true end
    if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then return true end
    if item.isQuestItem == true or item.isBound == true or item.isLocked == true then return true end
    if CCACHE_IsItemAuctionable then
        local ok, canAuction = pcall(CCACHE_IsItemAuctionable, item)
        if ok and canAuction ~= true then return true end
    end
    return false
end

local function SellQuantity(item, locationCount)
    local count = tonumber(locationCount or item.count or item.quantity or 1) or 1
    if count < 1 then count = 1 end
    return count
end

local function IsCommoditySellItem(item, location)
    if C_AuctionHouse and type(C_AuctionHouse.GetItemCommodityStatus) == "function" and location then
        local ok, status = pcall(C_AuctionHouse.GetItemCommodityStatus, location)
        if ok and status ~= nil then
            local commodityStatus = Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Commodity
            local itemStatus = Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Item
            if commodityStatus ~= nil and status == commodityStatus then return true end
            if itemStatus ~= nil and status == itemStatus then return false end
            if type(status) == "number" then
                -- Retail clients have historically used 2 for Commodity and 1 for Item.
                if status == 2 then return true end
                if status == 1 then return false end
            elseif status == true then
                return true
            end
        end
    end

    if type(item) ~= "table" then return false end
    if item.isCraftingReagent == true then return true end
    if tonumber(item.classID or -1) == 7 then return true end
    return false
end

LiveSellItemForPost = function(item)
    if type(item) ~= "table" then return nil end
    if CCACHE_AdjustAuctionSellItemForRecentPosts then
        local adjusted = CCACHE_AdjustAuctionSellItemForRecentPosts(item)
        if type(adjusted) ~= "table" then return nil end
        return adjusted
    end
    return item
end

local function FindReadySellTarget(sellItems)
    if type(sellItems) ~= "table" then return nil, "no sell items" end
    local sawRecentPost = false
    local sawMissingPrice = false
    for _, rawItem in ipairs(sellItems) do
        if type(rawItem) == "table" then
            local item = LiveSellItemForPost(rawItem)
            if type(item) ~= "table" then
                sawRecentPost = true
            elseif IsSellItemSkipped(item) then
                -- User skipped this item in the current Auction sell queue. Leave it
                -- in bags, but do not pick it again until the skip expires or AH closes.
            elseif IsDeleteWorkflowSellItem(item) then
                if sawMissingPrice then return nil, "prices missing before delete workflow" end
                return item, 0, "delete"
            elseif not IsProtectedSellItem(item) then
                local price = ReadReadyPrice(item.itemID, item.name, item.itemLevel, item.link, item)
                if price and price > 0 then return item, price, "post" end
                sawMissingPrice = true
            end
        end
    end
    if sawRecentPost then return nil, "waiting for bags to finish updating after the last auction post" end
    return nil, sawMissingPrice and "prices missing" or "no fully priced sell target"
end

local function CacheBlizzardPendingItemPost(location, duration, quantity, bidAmount, buyoutAmount)
    local frame = _G and _G.AuctionHouseFrame
    local sellFrame = frame and frame.ItemSellFrame
    if sellFrame and type(sellFrame.CachePendingPost) == "function" then
        pcall(sellFrame.CachePendingPost, sellFrame, location, duration, quantity, bidAmount, buyoutAmount)
    end
end

local function CacheBlizzardPendingCommodityPost(location, duration, quantity, unitPrice)
    local frame = _G and _G.AuctionHouseFrame
    local sellFrame = frame and frame.CommoditiesSellFrame
    if sellFrame and type(sellFrame.CachePendingPost) == "function" then
        pcall(sellFrame.CachePendingPost, sellFrame, location, duration, quantity, unitPrice)
    end
end

local function PostCommodity(location, quantity, price)
    if not (C_AuctionHouse and type(C_AuctionHouse.PostCommodity) == "function") then return false, "Blizzard commodity post API is unavailable" end
    local duration = AuctionDurationLong()
    local ok, err = pcall(C_AuctionHouse.PostCommodity, location, duration, quantity, price)
    if not ok then return false, tostring(err or "Blizzard rejected commodity post") end
    -- Retail commodity posts can return nil/false even after the protected post handoff succeeds
    -- and Blizzard still creates the auction. Treat pcall success as the handoff; bag/auction
    -- updates are responsible for confirming the visible result and recent-slot protection prevents repeats.
    CacheBlizzardPendingCommodityPost(location, duration, quantity, price)
    return true
end

local function PostItem(location, quantity, unitPrice)
    if not (C_AuctionHouse and type(C_AuctionHouse.PostItem) == "function") then return false, "Blizzard item post API is unavailable" end
    local duration = AuctionDurationLong()
    local buyout = unitPrice * quantity
    -- Match Blizzard-compatible item posting: omit the bid when CraftCache is matching the buyout price.
    -- Passing buyout as both bid and buyout can make PostItem return false without a Lua error.
    local ok, acceptedOrErr = pcall(C_AuctionHouse.PostItem, location, duration, quantity, nil, buyout)
    if not ok then return false, tostring(acceptedOrErr or "Blizzard rejected item post") end
    -- Retail item posts can return nil, true, or even false after a successful handoff while
    -- still creating the auction. Treat pcall success as the handoff; only Lua/API errors fail.
    -- Bag update/recent-slot protection still prevents duplicate posts while Blizzard updates bags.
    CacheBlizzardPendingItemPost(location, duration, quantity, nil, buyout)
    return true
end

function CCACHE_SkipAuctionSellNext(sellItems)
    local auction = EnsureAuctionDB()
    if CCACHE_GetAuctionSellPendingPost and CCACHE_GetAuctionSellPendingPost() then
        if CCACHE_Print then CCACHE_Print("CraftCache is waiting for Blizzard to finish the current auction post. Skip Sell is available after that finishes.") end
        return false
    end

    local item = nil
    local ready, reason = FindReadySellTarget(sellItems)
    if type(ready) == "table" then item = ready else item = FirstUnskippedSellItem(sellItems) end
    if type(item) ~= "table" then
        if CCACHE_Print then CCACHE_Print("No Auction Sell item is queued to skip" .. (reason and (": " .. tostring(reason)) or ".")) end
        return false
    end

    if not MarkSellItemSkipped(item) then
        if CCACHE_Print then CCACHE_Print("CraftCache could not identify the Auction Sell item to skip.") end
        return false
    end

    if CCACHE_Print then CCACHE_Print("Skipped Auction Sell item " .. ItemLabel(item) .. ". It will stay in your bags and be ignored by the current Auction sell queue.") end
    return true
end

function CCACHE_RunAuctionSellNextPost(sellItems)
    local auction = EnsureAuctionDB()
    local pending = CCACHE_GetAuctionSellPendingPost()
    if pending then
        if ConfirmPendingSellIfBagChanged(auction) then return true end
        if CCACHE_Print then CCACHE_Print("Waiting for Blizzard to confirm the auction post for " .. ItemLabel(pending) .. ". No duplicate post was attempted.") end
        return false
    end

    local item, priceOrReason, action = FindReadySellTarget(sellItems)
    if not item then
        if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
        if CCACHE_Print then CCACHE_Print("No fully priced CraftCache sell target is ready yet: " .. tostring(priceOrReason or "prices missing") .. ". No auction was posted.") end
        return false
    end

    if action == "delete" then
        return DeleteSellTarget(item)
    end

    if not AuctionHouseVisible() then
        if CCACHE_Print then CCACHE_Print("Open the Blizzard Auction House before using Sell Next Item.") end
        return false
    end

    local bag, slot, locationCount = FirstSellLocation(item)
    local location = bag and slot and CreateItemLocation(bag, slot) or nil
    if not (bag and slot) then
        if CCACHE_Print then CCACHE_Print("CraftCache is waiting for bags to finish updating after the last auction post. No duplicate post was attempted.") end
        return false
    end
    local locationOK, availableCountOrReason = ValidateSellLocationForPost(location)
    if not locationOK then
        if CCACHE_Print then CCACHE_Print("CraftCache could not post " .. ItemLabel(item) .. ": " .. tostring(availableCountOrReason or "bag slot is not valid for auction") .. ".") end
        return false
    end

    local quantity = SellQuantity(item, locationCount)
    local availableCount = tonumber(availableCountOrReason or 0) or 0
    if availableCount > 0 and quantity > availableCount then quantity = availableCount end
    local price = tonumber(priceOrReason or 0) or 0
    local pendingStart = {
        itemID = item.itemID,
        name = item.name,
        link = item.link,
        bag = bag,
        slot = slot,
        quantity = quantity,
        price = price,
        itemLevel = item.itemLevel,
        startedAt = Now(),
        locationCount = tonumber(locationCount or 0) or 0,
    }
    auction.sell.pendingPost = pendingStart

    local ok, err
    if IsCommoditySellItem(item, location) then
        ok, err = PostCommodity(location, quantity, price)
    else
        ok, err = PostItem(location, quantity, price)
    end

    if ok then
        if auction.sell and auction.sell.pendingPost == pendingStart then
            -- Blizzard's item post API can return nil/false even while creating the auction.
            -- Treat a protected pcall handoff as accepted, hide this exact bag slot immediately,
            -- and let BAG_UPDATE/owned-auction events refresh the visible lists.
            MarkAcceptedSellPost(auction, pendingStart, "post handoff")
            ClearPendingSell(auction)
            if CCACHE_Print then CCACHE_Print("Submitted auction post for " .. ItemLabel(item) .. " x" .. tostring(quantity) .. " at " .. MoneyText(price) .. " each. CraftCache will hide that bag slot while Blizzard updates your bags.") end
            RefreshOpenAuctionPanelSoon(0.25, "post-handoff")
            RefreshOpenAuctionPanelSoon(1.25, "post-followup")
        else
            RefreshOpenAuctionPanelSoon(0.05, "post-complete")
        end
        return true
    end

    if auction.sell and auction.sell.pendingPost == pendingStart then ClearPendingSell(auction) end
    SetSellStatus(auction, "Post failed for " .. ItemLabel(item) .. ": " .. tostring(err or "unknown error") .. ". It remains in Sell and can be retried.", "failed", SellStatusTargetKey(pendingStart))
    if CCACHE_Print then CCACHE_Print("CraftCache could not post " .. ItemLabel(item) .. ": " .. tostring(err or "unknown error")) end
    return false
end

local trackedBuyRestorePending = false

local function RestoreTrackedBuyQueueForAuctionSession()
    trackedBuyRestorePending = false
    local patronPal = BearMinimum and BearMinimum.PatronPal or nil
    if type(patronPal) == "table" and type(patronPal.StageTrackedRecipesToCraftCacheBuy) == "function" then
        patronPal.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true)
    end
end

local function ScheduleTrackedBuyQueueRestoreForAuctionSession()
    if trackedBuyRestorePending then return end
    trackedBuyRestorePending = true
    -- Run after Blizzard and CraftCache finish their AUCTION_HOUSE_SHOW
    -- initialization so a new AH session restores rows skipped only during
    -- the previous session.
    C_Timer.After(0.10, RestoreTrackedBuyQueueForAuctionSession)
end

local frame = CreateFrame("Frame")
local function SafeRegisterEvent(eventName)
    if frame and frame.RegisterEvent then pcall(frame.RegisterEvent, frame, eventName) end
end
SafeRegisterEvent("PLAYER_LOGIN")
SafeRegisterEvent("AUCTION_HOUSE_SHOW")
SafeRegisterEvent("AUCTION_HOUSE_CLOSED")
SafeRegisterEvent("AUCTION_HOUSE_AUCTION_CREATED")
SafeRegisterEvent("OWNED_AUCTIONS_UPDATED")
SafeRegisterEvent("BAG_UPDATE_DELAYED")
SafeRegisterEvent("COMMODITY_PRICE_UPDATED")
SafeRegisterEvent("COMMODITY_PRICE_UNAVAILABLE")
SafeRegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
SafeRegisterEvent("COMMODITY_PURCHASE_FAILED")
frame:SetScript("OnEvent", function(_, event, ...)
    local auction = EnsureAuctionDB()
    local pending = auction.buy and auction.buy.pendingPurchase or nil
    if event == "PLAYER_LOGIN" then
        ClearPendingBuy(auction)
        ClearPendingSell(auction)
        ClearSkippedSell(auction)
        return
    elseif event == "AUCTION_HOUSE_SHOW" then
        ScheduleTrackedBuyQueueRestoreForAuctionSession()
        return
    elseif event == "AUCTION_HOUSE_CLOSED" then
        ClearPendingBuy(auction)
        ClearPendingSell(auction)
        ClearSkippedSell(auction)
        return
    end
    if event == "AUCTION_HOUSE_AUCTION_CREATED" or event == "OWNED_AUCTIONS_UPDATED" or event == "BAG_UPDATE_DELAYED" then
        ConfirmPendingSellIfBagChanged(auction)
        if event ~= "BAG_UPDATE_DELAYED" and auction.sell and auction.sell.pendingPost then
            local sellPending = auction.sell.pendingPost
            MarkAcceptedSellPost(auction, sellPending, event)
            DiagnosticEvent("auction", "sell_post_accepted", { itemID = tonumber(sellPending.itemID or 0) or 0, quantity = tonumber(sellPending.quantity or sellPending.count or 0) or 0, reason = event })
            if CCACHE_Print then CCACHE_Print("Blizzard accepted auction post for " .. ItemLabel(sellPending) .. ".") end
            ClearPendingSell(auction)
            RefreshOpenAuctionPanelSoon(0.05, "sell-event-confirmed")
        end
        if event == "BAG_UPDATE_DELAYED" then
            if CPP_ForceCostColumnRefreshAfterInventory then CPP_ForceCostColumnRefreshAfterInventory() elseif CPP_ScheduleUpdate then CPP_ScheduleUpdate() end
        end
    end
    if type(pending) ~= "table" then return end
    if event == "COMMODITY_PRICE_UPDATED" then
        ConfirmPendingBuyIfPriceSafe(auction, pending, ...)
    elseif event == "COMMODITY_PRICE_UNAVAILABLE" then
        DiagnosticEvent("auction", "purchase_failed", { reason = "price-unavailable", itemID = tonumber(pending.itemID or 0) or 0, quantity = tonumber(pending.quantity or 0) or 0 })
        CancelCommodityPurchase()
        if CCACHE_Print then CCACHE_Print("Blizzard could not confirm a purchase price for " .. ItemLabel(pending) .. ". No purchase was made.") end
        ClearPendingBuy(auction)
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        DiagnosticEvent("auction", "purchase_succeeded", { itemID = tonumber(pending.itemID or 0) or 0, quantity = tonumber(pending.quantity or 0) or 0 })
        ResolvePurchasedBuyTarget(pending)
        if CPP_ForceCostColumnRefreshAfterInventory then CPP_ForceCostColumnRefreshAfterInventory() elseif CPP_ScheduleUpdate then CPP_ScheduleUpdate() end
        if CCACHE_Print then CCACHE_Print("CraftCache purchase completed for " .. ItemLabel(pending) .. ". Removed it from the current Buy list and will re-check remaining Patron buy needs.") end
        ClearPendingBuy(auction)
        RefreshOpenAuctionPanelSoon(0.05, "purchase-succeeded")
    elseif event == "COMMODITY_PURCHASE_FAILED" then
        DiagnosticEvent("auction", "purchase_failed", { reason = "blizzard-purchase-failed", itemID = tonumber(pending.itemID or 0) or 0, quantity = tonumber(pending.quantity or 0) or 0 })
        if CCACHE_Print then CCACHE_Print("CraftCache purchase failed for " .. ItemLabel(pending) .. ".") end
        ClearPendingBuy(auction)
    end
end)
