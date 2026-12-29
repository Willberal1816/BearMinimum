BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local UNDERCUT_REPOST_TTL_SECONDS = 7 * 24 * 60 * 60
local OWNED_AUCTION_QUERY_DELAY_SECONDS = 0.45
local CANCEL_PENDING_TIMEOUT_SECONDS = 8

local function Now()
    return time and time() or 0
end

local function EnsureAuctionDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or (CCACHE_DB and CCACHE_DB() or {})
    db.auction = db.auction or {}
    db.auction.undercut = db.auction.undercut or {}
    local uc = db.auction.undercut
    uc.owned = type(uc.owned) == "table" and uc.owned or {}
    uc.repostQueue = type(uc.repostQueue) == "table" and uc.repostQueue or {}
    uc.cancelled = type(uc.cancelled) == "table" and uc.cancelled or {}
    uc.lastStatus = uc.lastStatus or "No undercut scan has run yet."
    uc.lastStatusKind = uc.lastStatusKind or "dim"
    return db.auction
end

local function SetStatus(text, kind)
    local auction = EnsureAuctionDB()
    auction.undercut.lastStatus = tostring(text or "")
    auction.undercut.lastStatusKind = kind or "dim"
    auction.undercut.lastStatusAt = Now()
end

local function IsCraftCachePanelVisibleForRefresh()
    return type(CCACHE_IsPanelShown) ~= "function" or CCACHE_IsPanelShown() == true
end

local function RefreshPanelSoon(delay)
    if not CCACHE_RefreshOpenPanel or not IsCraftCachePanelVisibleForRefresh() then return end
    local wait = tonumber(delay or 0.05) or 0.05
    if CCACHE_RequestOpenPanelRefresh then
        CCACHE_RequestOpenPanelRefresh(false, wait)
        return
    end
    C_Timer.After(wait, function()
        if CCACHE_RefreshOpenPanel and IsCraftCachePanelVisibleForRefresh() then CCACHE_RefreshOpenPanel() end
    end)
end

local function MoneyText(value)
    if CCACHE_FormatMoney then return CCACHE_FormatMoney(tonumber(value or 0) or 0) end
    return tostring(tonumber(value or 0) or 0) .. "c"
end

local function ItemKeyValue(itemKey, key)
    if type(itemKey) ~= "table" then return nil end
    return itemKey[key]
end

local function ItemIDFromKey(itemKey)
    local id = tonumber(ItemKeyValue(itemKey, "itemID") or ItemKeyValue(itemKey, "itemId") or 0) or 0
    return id > 0 and id or nil
end

local function ItemLevelFromKey(itemKey)
    local level = tonumber(ItemKeyValue(itemKey, "itemLevel") or ItemKeyValue(itemKey, "itemLvl") or ItemKeyValue(itemKey, "level") or 0) or 0
    return level > 0 and level or nil
end

local function NameFromLink(link)
    if type(link) ~= "string" then return nil end
    local name = link:match("%[(.-)%]")
    return name ~= "" and name or nil
end

local function ReadItemDetails(itemID, link)
    local details = { name = NameFromLink(link), link = link }
    local ref = link or itemID
    if ref and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, name, itemLink, quality, itemLevel, _, _, _, _, _, texture, vendorPrice, classID, subclassID, bindType = pcall(C_Item.GetItemInfo, ref)
        if ok then
            details.name = details.name or name
            details.link = details.link or itemLink
            details.quality = quality
            details.itemLevel = itemLevel
            details.texture = texture
            details.vendorPrice = vendorPrice
            details.classID = classID
            details.subclassID = subclassID
            details.bindType = bindType
        end
    end
    if (not details.name or not details.texture) and ref and type(GetItemInfo) == "function" then
        local ok, name, itemLink, quality, itemLevel, _, _, _, _, _, texture, vendorPrice, classID, subclassID, bindType = pcall(GetItemInfo, ref)
        if ok then
            details.name = details.name or name
            details.link = details.link or itemLink
            details.quality = details.quality or quality
            details.itemLevel = details.itemLevel or itemLevel
            details.texture = details.texture or texture
            details.vendorPrice = details.vendorPrice or vendorPrice
            details.classID = details.classID or classID
            details.subclassID = details.subclassID or subclassID
            details.bindType = details.bindType or bindType
        end
    end
    if not details.texture and itemID and C_Item and type(C_Item.GetItemIconByID) == "function" then
        local ok, texture = pcall(C_Item.GetItemIconByID, itemID)
        if ok then details.texture = texture end
    end
    return details
end

local function LowestPositive(...)
    local lowest
    for index = 1, select("#", ...) do
        local value = tonumber(select(index, ...) or 0) or 0
        if value > 0 and (not lowest or value < lowest) then lowest = value end
    end
    return lowest
end

local function UnitPriceFromOwnedAuction(info)
    if type(info) ~= "table" then return nil end
    local unit = LowestPositive(info.unitPrice, info.price, info.minPrice)
    if unit then return unit end
    local buyout = tonumber(info.buyoutAmount or info.buyout or 0) or 0
    local quantity = tonumber(info.quantity or info.stackSize or 1) or 1
    if buyout <= 0 then return nil end
    if quantity > 1 then return math.floor((buyout / quantity) + 0.5) end
    return buyout
end

local function IsActiveOwnedAuction(info)
    if type(info) ~= "table" then return false end
    local status = info.status
    if status == nil then return true end
    local active = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Active or 0
    return tonumber(status) == tonumber(active)
end

local function AuctionRecordKey(record)
    if type(record) ~= "table" then return nil end
    local auctionID = tonumber(record.auctionID or 0) or 0
    if auctionID > 0 then return "auction:" .. tostring(auctionID) end
    local itemID = tonumber(record.itemID or 0) or 0
    local level = tonumber(record.itemLevel or 0) or 0
    local unit = tonumber(record.unitPrice or 0) or 0
    local qty = tonumber(record.quantity or 0) or 0
    if itemID > 0 then return "item:" .. tostring(itemID) .. ":" .. tostring(level) .. ":" .. tostring(unit) .. ":" .. tostring(qty) end
    local name = tostring(record.name or "")
    if name ~= "" then return "name:" .. name:lower() .. ":" .. tostring(level) .. ":" .. tostring(unit) .. ":" .. tostring(qty) end
    return nil
end

local function NormalizeOwnedAuction(info, index)
    if type(info) ~= "table" or not IsActiveOwnedAuction(info) then return nil end
    local itemKey = info.itemKey
    local itemID = tonumber(info.itemID or ItemIDFromKey(itemKey) or 0) or 0
    local link = info.itemLink or info.link
    if itemID <= 0 and not link then return nil end
    local unitPrice = UnitPriceFromOwnedAuction(info)
    if not unitPrice or unitPrice <= 0 then return nil end
    local details = ReadItemDetails(itemID > 0 and itemID or nil, link)
    local itemLevel = tonumber(info.itemLevel or ItemLevelFromKey(itemKey) or details.itemLevel or 0) or 0
    local quantity = tonumber(info.quantity or info.stackSize or 1) or 1
    local record = {
        auctionID = tonumber(info.auctionID or info.auctionId or 0) or 0,
        ownedIndex = index,
        itemID = itemID > 0 and itemID or nil,
        itemKey = itemKey,
        itemLevel = itemLevel > 0 and itemLevel or nil,
        name = info.itemName or info.name or details.name or (itemID > 0 and ("Item " .. tostring(itemID)) or "Owned auction"),
        link = link or details.link,
        texture = info.texture or details.texture,
        quality = info.quality or details.quality,
        quantity = quantity,
        count = quantity,
        unitPrice = unitPrice,
        buyoutAmount = tonumber(info.buyoutAmount or info.buyout or 0) or 0,
        timeLeftSeconds = info.timeLeftSeconds,
        timeLeft = info.timeLeft,
        classID = details.classID,
        subclassID = details.subclassID,
        bindType = details.bindType,
        capturedAt = Now(),
        groupReason = "Owned auction undercut scan",
        locationText = "Current owned auction",
    }
    record.recordKey = AuctionRecordKey(record)
    return record
end

local function ReadOwnedAuctionsFromAPI()
    local rows = {}
    if not C_AuctionHouse then return rows end
    if type(C_AuctionHouse.GetOwnedAuctions) == "function" then
        local ok, owned = pcall(C_AuctionHouse.GetOwnedAuctions)
        if ok and type(owned) == "table" then
            for index, info in ipairs(owned) do
                local record = NormalizeOwnedAuction(info, index)
                if record then rows[#rows + 1] = record end
            end
            return rows
        end
    end
    if type(C_AuctionHouse.GetNumOwnedAuctions) == "function" and type(C_AuctionHouse.GetOwnedAuctionInfo) == "function" then
        local okNum, num = pcall(C_AuctionHouse.GetNumOwnedAuctions)
        num = okNum and tonumber(num or 0) or 0
        for index = 1, num do
            local okInfo, info = pcall(C_AuctionHouse.GetOwnedAuctionInfo, index)
            if okInfo then
                local record = NormalizeOwnedAuction(info, index)
                if record then rows[#rows + 1] = record end
            end
        end
    end
    return rows
end

local function SortOwnedRows(rows)
    table.sort(rows, function(a, b)
        local an = tostring(a and (a.name or a.itemID) or "")
        local bn = tostring(b and (b.name or b.itemID) or "")
        if an ~= bn then return an < bn end
        return (tonumber(a and a.unitPrice or 0) or 0) > (tonumber(b and b.unitPrice or 0) or 0)
    end)
end

local function SaveOwnedAuctionSnapshot(rows)
    local auction = EnsureAuctionDB()
    auction.undercut.owned = rows
    auction.undercut.lastCapture = Now()
    auction.undercut.captured = #rows
    auction.undercut.scanState = "captured"
    return #rows
end

local function BuildPriceScanEntries(rows)
    local entries = {}
    if type(rows) ~= "table" then return entries end
    for _, row in ipairs(rows) do
        if type(row) == "table" and (row.itemID or row.name) then
            entries[#entries + 1] = {
                itemID = row.itemID,
                name = row.name,
                link = row.link,
                texture = row.texture,
                quantity = row.quantity or row.count or 1,
                itemLevel = row.itemLevel,
                classID = row.classID,
                subclassID = row.subclassID,
                bindType = row.bindType,
                route = "UNDERCUT",
            }
        end
    end
    return entries
end

local function QueueOwnedAuctionPrices(rows)
    if type(CCACHE_QueueAuctionPriceScan) ~= "function" then return 0 end
    local entries = BuildPriceScanEntries(rows)
    if #entries <= 0 then return 0 end
    local queued = CCACHE_QueueAuctionPriceScan(entries, "CraftCache Undercut Scan") or 0
    if queued > 0 and CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
    return queued
end

local function OwnedAuctionSorts()
    if Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Name then
        return { { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false } }
    end
    return {}
end

local function IsAuctionHouseOpen()
    if CCACHE_IsAuctionHouseVisible then return CCACHE_IsAuctionHouseVisible() == true end
    return AuctionHouseFrame and AuctionHouseFrame:IsShown()
end

function CCACHE_CaptureOwnedAuctionUndercutScan(queuePrices)
    local rows = ReadOwnedAuctionsFromAPI()
    SortOwnedRows(rows)
    local captured = SaveOwnedAuctionSnapshot(rows)
    local queued = 0
    if queuePrices ~= false then queued = QueueOwnedAuctionPrices(rows) end
    if captured <= 0 then
        SetStatus("No active owned auctions were found.", "dim")
    elseif queued > 0 then
        SetStatus("Captured " .. tostring(captured) .. " owned auctions and queued " .. tostring(queued) .. " price checks.", "gold")
    else
        SetStatus("Captured " .. tostring(captured) .. " owned auctions. No new price checks were queued.", "gold")
    end
    RefreshPanelSoon(0.05, "scan-captured")
    return captured, queued
end

function CCACHE_StartAuctionUndercutScan()
    if not IsAuctionHouseOpen() then
        SetStatus("Open the Blizzard Auction House before scanning owned auctions.", "red")
        if CCACHE_Print then CCACHE_Print("Open the Blizzard Auction House before scanning owned auctions.") end
        RefreshPanelSoon(0.05, "scan-unavailable")
        return false
    end
    if not (C_AuctionHouse and type(C_AuctionHouse.QueryOwnedAuctions) == "function") then
        SetStatus("Blizzard owned-auction query API is unavailable.", "red")
        if CCACHE_Print then CCACHE_Print("Blizzard owned-auction query API is unavailable.") end
        return false
    end
    local auction = EnsureAuctionDB()
    auction.undercut.scanState = "querying"
    auction.undercut.lastScan = Now()
    SetStatus("Scanning current owned auctions...", "gold")
    local ok, err = pcall(C_AuctionHouse.QueryOwnedAuctions, OwnedAuctionSorts())
    if not ok then
        SetStatus("Owned-auction scan failed: " .. tostring(err or "unknown error"), "red")
        if CCACHE_Print then CCACHE_Print("Owned-auction scan failed: " .. tostring(err or "unknown error")) end
        RefreshPanelSoon(0.05, "scan-unavailable")
        return false
    end
    C_Timer.After(OWNED_AUCTION_QUERY_DELAY_SECONDS, function()
        CCACHE_CaptureOwnedAuctionUndercutScan(true)
    end)
    RefreshPanelSoon(0.05, "scan-started")
    return true
end

local function PriceReadyForOwned(row)
    if type(row) ~= "table" then return nil end
    local info = CCACHE_ReadAuctionPriceInfo and CCACHE_ReadAuctionPriceInfo(row.itemID, row.name, row.itemLevel) or nil
    local price = type(info) == "table" and tonumber(info.price or 0) or 0
    if not (type(info) == "table" and info.hasPrice == true and price > 0) then return nil end
    if CCACHE_AuctionPriceReadyForDecision and CCACHE_AuctionPriceReadyForDecision(row.itemID, row.name, row.itemLevel) ~= true then return nil end
    return price, info
end

local function RecordWasCancelled(row)
    local auction = EnsureAuctionDB()
    local key = AuctionRecordKey(row)
    if not key then return false end
    return auction.undercut.cancelled[key] ~= nil
end

local function BuildUndercutItem(row, currentLowest)
    local loss = (tonumber(row.unitPrice or 0) or 0) - (tonumber(currentLowest or 0) or 0)
    local percent = 0
    if (tonumber(row.unitPrice or 0) or 0) > 0 then percent = loss / row.unitPrice end
    return {
        auctionID = row.auctionID,
        itemID = row.itemID,
        itemKey = row.itemKey,
        name = row.name,
        link = row.link,
        texture = row.texture,
        quality = row.quality,
        quantity = row.quantity or row.count or 1,
        count = row.quantity or row.count or 1,
        itemLevel = row.itemLevel,
        classID = row.classID,
        subclassID = row.subclassID,
        bindType = row.bindType,
        ownPrice = row.unitPrice,
        currentLowest = currentLowest,
        undercutBy = loss,
        undercutPercent = percent,
        undercutWorkflow = true,
        groupReason = "Undercut: your price is higher than the current lowest AH price",
        locationText = "Ours " .. MoneyText(row.unitPrice) .. " • Lowest " .. MoneyText(currentLowest),
        auctionPrice = currentLowest,
        hasAuctionPrice = true,
        recordKey = AuctionRecordKey(row),
    }
end

local function PruneRepostQueue()
    local auction = EnsureAuctionDB()
    local queue = auction.undercut.repostQueue
    local now = Now()
    for index = #queue, 1, -1 do
        local record = queue[index]
        local at = tonumber(record and record.cancelledAt or 0) or 0
        local remaining = tonumber(record and record.remaining or 0) or 0
        if remaining <= 0 or (at > 0 and (now - at) > UNDERCUT_REPOST_TTL_SECONDS) then table.remove(queue, index) end
    end
end

local function RepostKeyFor(itemID, name, itemLevel)
    local id = tonumber(itemID or 0) or 0
    local level = tonumber(itemLevel or 0) or 0
    if id > 0 then return "id:" .. tostring(id) .. ":" .. tostring(level) end
    local text = tostring(name or "")
    if text ~= "" then return "name:" .. text:lower() .. ":" .. tostring(level) end
    return nil
end

local function RepostKeyFromRecord(record)
    if type(record) ~= "table" then return nil end
    return RepostKeyFor(record.itemID, record.name, record.itemLevel)
end

function CCACHE_ItemMatchesAuctionUndercutRepostQueue(item)
    if type(item) ~= "table" then return false end
    PruneRepostQueue()
    local key = RepostKeyFor(item.itemID, item.name, item.itemLevel)
    if not key then return false end
    local auction = EnsureAuctionDB()
    for _, record in ipairs(auction.undercut.repostQueue or {}) do
        if record.repostKey == key and (tonumber(record.remaining or 0) or 0) > 0 then return true, record end
    end
    return false
end

local function AddRepostQueueRecord(row)
    if type(row) ~= "table" then return false end
    local auction = EnsureAuctionDB()
    local key = RepostKeyFromRecord(row)
    if not key then return false end
    PruneRepostQueue()
    local quantity = tonumber(row.quantity or row.count or 1) or 1
    for _, record in ipairs(auction.undercut.repostQueue) do
        if record.repostKey == key then
            record.remaining = (tonumber(record.remaining or 0) or 0) + quantity
            record.quantity = (tonumber(record.quantity or 0) or 0) + quantity
            record.cancelledAt = Now()
            record.lastKnownPrice = row.unitPrice or row.ownPrice or record.lastKnownPrice
            record.currentLowest = row.currentLowest or record.currentLowest
            return true
        end
    end
    auction.undercut.repostQueue[#auction.undercut.repostQueue + 1] = {
        repostKey = key,
        itemID = row.itemID,
        name = row.name,
        link = row.link,
        texture = row.texture,
        itemLevel = row.itemLevel,
        quantity = quantity,
        remaining = quantity,
        lastKnownPrice = row.unitPrice or row.ownPrice,
        currentLowest = row.currentLowest,
        cancelledAt = Now(),
    }
    return true
end

function CCACHE_MarkAuctionUndercutRepostPosted(item)
    if type(item) ~= "table" then return false end
    PruneRepostQueue()
    local key = RepostKeyFor(item.itemID, item.name, item.itemLevel)
    if not key then return false end
    local auction = EnsureAuctionDB()
    local quantity = tonumber(item.quantity or item.count or 1) or 1
    for index = #auction.undercut.repostQueue, 1, -1 do
        local record = auction.undercut.repostQueue[index]
        if record.repostKey == key then
            record.remaining = (tonumber(record.remaining or 0) or 0) - quantity
            if record.remaining <= 0 then table.remove(auction.undercut.repostQueue, index) end
            return true
        end
    end
    return false
end

function CCACHE_GetAuctionUndercutRepostSummary()
    PruneRepostQueue()
    local auction = EnsureAuctionDB()
    local items, quantity = 0, 0
    for _, record in ipairs(auction.undercut.repostQueue or {}) do
        local remaining = tonumber(record.remaining or 0) or 0
        if remaining > 0 then
            items = items + 1
            quantity = quantity + remaining
        end
    end
    return { items = items, quantity = quantity }
end

local function BuildPreviewFromOwnedRows(rows)
    local preview = { owned = 0, undercut = 0, unpriced = 0, cancelled = 0, items = {}, next = nil, repost = CCACHE_GetAuctionUndercutRepostSummary() }
    if type(rows) ~= "table" then return preview end
    for _, row in ipairs(rows) do
        if type(row) == "table" then
            preview.owned = preview.owned + 1
            if RecordWasCancelled(row) then
                preview.cancelled = preview.cancelled + 1
            else
                local current = PriceReadyForOwned(row)
                if not current then
                    preview.unpriced = preview.unpriced + 1
                elseif current < (tonumber(row.unitPrice or 0) or 0) then
                    local item = BuildUndercutItem(row, current)
                    preview.undercut = preview.undercut + 1
                    preview.items[#preview.items + 1] = item
                    if not preview.next then preview.next = item end
                end
            end
        end
    end
    table.sort(preview.items, function(a, b)
        local al = tonumber(a and a.undercutBy or 0) or 0
        local bl = tonumber(b and b.undercutBy or 0) or 0
        if al ~= bl then return al > bl end
        return tostring(a and (a.name or a.itemID) or "") < tostring(b and (b.name or b.itemID) or "")
    end)
    preview.next = preview.items[1]
    return preview
end

function CCACHE_GetAuctionUndercutPreview()
    local auction = EnsureAuctionDB()
    local preview = BuildPreviewFromOwnedRows(auction.undercut.owned)
    preview.lastScan = auction.undercut.lastScan or 0
    preview.lastCapture = auction.undercut.lastCapture or 0
    preview.status = auction.undercut.lastStatus or "No undercut scan has run yet."
    preview.statusKind = auction.undercut.lastStatusKind or "dim"
    preview.scanState = auction.undercut.scanState
    preview.pendingCancel = auction.undercut.pendingCancel
    return preview
end

function CCACHE_GetAuctionUndercutStatusText()
    local preview = CCACHE_GetAuctionUndercutPreview()
    local pending = type(preview.pendingCancel) == "table" and preview.pendingCancel or nil
    if pending then
        return "Cancel requested for " .. tostring(pending.link or pending.name or "auction") .. ". Waiting for Blizzard to update owned auctions.", "gold"
    end
    if preview.scanState == "querying" then return "Scanning current owned auctions...", "gold" end
    if preview.undercut > 0 then
        return tostring(preview.undercut) .. " undercut auction" .. (preview.undercut == 1 and "" or "s") .. " ready to cancel.", "red"
    end
    if preview.unpriced > 0 then
        return tostring(preview.unpriced) .. " owned auction" .. (preview.unpriced == 1 and "" or "s") .. " still need current AH prices.", "gold"
    end
    if preview.owned > 0 then return "No undercut owned auctions found in the latest scan.", "green" end
    return preview.status or "No undercut scan has run yet.", preview.statusKind or "dim"
end

function CCACHE_FormatAuctionUndercutNextDetail()
    local preview = CCACHE_GetAuctionUndercutPreview()
    local nextItem = type(preview.next) == "table" and preview.next or nil
    if nextItem then
        return string.format("%s x%d • ours %s • lowest %s • undercut by %s", tostring(nextItem.link or nextItem.name or "auction"), tonumber(nextItem.quantity or 1) or 1, MoneyText(nextItem.ownPrice), MoneyText(nextItem.currentLowest), MoneyText(nextItem.undercutBy))
    end
    local status, _ = CCACHE_GetAuctionUndercutStatusText()
    local repost = preview.repost or {}
    local items = tonumber(repost.items or 0) or 0
    if items > 0 then
        return status .. " Repost queue: " .. tostring(items) .. " item" .. (items == 1 and "" or "s") .. " waiting to return to bags."
    end
    return status
end

local function FindOwnedByRecordKey(key)
    if not key then return nil end
    local auction = EnsureAuctionDB()
    for _, row in ipairs(auction.undercut.owned or {}) do
        if AuctionRecordKey(row) == key then return row end
    end
    return nil
end

local function CompletePendingCancel(reason)
    local auction = EnsureAuctionDB()
    local pending = auction.undercut.pendingCancel
    if type(pending) ~= "table" then return false end
    local key = pending.recordKey or AuctionRecordKey(pending)
    auction.undercut.cancelled[key] = Now()
    AddRepostQueueRecord(pending)
    auction.undercut.pendingCancel = nil
    SetStatus("Cancelled " .. tostring(pending.link or pending.name or "auction") .. "; queued for repost when it returns to bags.", "green")
    RefreshPanelSoon(0.05, "cancel-completed")
    return true
end

local function ExpirePendingCancelIfNeeded()
    local auction = EnsureAuctionDB()
    local pending = auction.undercut.pendingCancel
    if type(pending) ~= "table" then return false end
    local started = tonumber(pending.startedAt or 0) or 0
    if started > 0 and (Now() - started) <= CANCEL_PENDING_TIMEOUT_SECONDS then return false end
    auction.undercut.pendingCancel = nil
    SetStatus("Blizzard did not confirm the cancel yet. Re-scan undercuts before retrying.", "red")
    RefreshPanelSoon(0.05, "cancel-expired")
    return true
end

function CCACHE_CancelNextAuctionUndercut()
    if InCombatLockdown and InCombatLockdown() then
        SetStatus("Cannot cancel auctions in combat.", "red")
        return false
    end
    if not IsAuctionHouseOpen() then
        SetStatus("Open the Blizzard Auction House before cancelling undercut auctions.", "red")
        if CCACHE_Print then CCACHE_Print("Open the Blizzard Auction House before cancelling undercut auctions.") end
        return false
    end
    local auction = EnsureAuctionDB()
    if type(auction.undercut.pendingCancel) == "table" then
        ExpirePendingCancelIfNeeded()
        if type(auction.undercut.pendingCancel) == "table" then return false end
    end
    local preview = CCACHE_GetAuctionUndercutPreview()
    local item = type(preview.next) == "table" and preview.next or nil
    if not item then
        SetStatus("No undercut auction is ready to cancel.", "dim")
        if CCACHE_Print then CCACHE_Print("No undercut auction is ready to cancel.") end
        return false
    end
    local auctionID = tonumber(item.auctionID or 0) or 0
    if auctionID <= 0 then
        SetStatus("Cannot cancel this auction because Blizzard did not expose an auction ID.", "red")
        return false
    end
    if C_AuctionHouse and type(C_AuctionHouse.CanCancelAuction) == "function" then
        local okCan, canCancel = pcall(C_AuctionHouse.CanCancelAuction, auctionID)
        if okCan and canCancel ~= true then
            SetStatus("Blizzard says this auction is not ready to cancel yet. Re-scanning owned auctions.", "gold")
            if C_AuctionHouse.QueryOwnedAuctions then pcall(C_AuctionHouse.QueryOwnedAuctions, OwnedAuctionSorts()) end
            RefreshPanelSoon(0.05, "cancel-can-cancel-requery")
            return false
        end
    end
    if not (C_AuctionHouse and type(C_AuctionHouse.CancelAuction) == "function") then
        SetStatus("Blizzard cancel-auction API is unavailable.", "red")
        return false
    end
    local pending = FindOwnedByRecordKey(item.recordKey) or item
    pending.currentLowest = item.currentLowest
    pending.undercutBy = item.undercutBy
    pending.recordKey = item.recordKey or AuctionRecordKey(item)
    pending.startedAt = Now()
    local ok, err = pcall(C_AuctionHouse.CancelAuction, auctionID)
    if not ok then
        SetStatus("Cancel failed: " .. tostring(err or "unknown error"), "red")
        if CCACHE_Print then CCACHE_Print("Cancel failed: " .. tostring(err or "unknown error")) end
        return false
    end
    auction.undercut.pendingCancel = pending
    SetStatus("Cancel requested for " .. tostring(item.link or item.name or "auction") .. ".", "gold")
    C_Timer.After(0.60, function()
        CompletePendingCancel("cancel request")
        if C_AuctionHouse and type(C_AuctionHouse.QueryOwnedAuctions) == "function" then pcall(C_AuctionHouse.QueryOwnedAuctions, OwnedAuctionSorts()) end
    end)
    C_Timer.After(CANCEL_PENDING_TIMEOUT_SECONDS + 0.25, ExpirePendingCancelIfNeeded)
    if CCACHE_Print then CCACHE_Print("Cancel requested for undercut auction: " .. tostring(item.link or item.name or "auction") .. ".") end
    RefreshPanelSoon(0.05, "cancel-requested")
    return true
end

local frame = CreateFrame("Frame")
local function SafeRegister(eventName)
    if frame and frame.RegisterEvent then pcall(frame.RegisterEvent, frame, eventName) end
end
SafeRegister("AUCTION_HOUSE_SHOW")
SafeRegister("AUCTION_HOUSE_CLOSED")
SafeRegister("OWNED_AUCTIONS_UPDATED")
SafeRegister("OWNED_AUCTION_REMOVED")
frame:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_CLOSED" then
        local auction = EnsureAuctionDB()
        auction.undercut.scanState = nil
        auction.undercut.pendingCancel = nil
        return
    elseif event == "OWNED_AUCTIONS_UPDATED" then
        local auction = EnsureAuctionDB()
        if auction.undercut.scanState == "querying" or auction.undercut.scanState == "captured" then
            CCACHE_CaptureOwnedAuctionUndercutScan(auction.undercut.scanState == "querying")
        end
    elseif event == "OWNED_AUCTION_REMOVED" then
        CompletePendingCancel("owned auction removed")
    end
end)
