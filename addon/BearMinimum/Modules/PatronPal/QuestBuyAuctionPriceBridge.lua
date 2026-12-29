local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-112: QuestBuyAuctionResolver must use Blizzard Browse once to discover an
-- itemID when quest APIs expose only an objective name.  The Browse row already
-- contains the current AH price, so preserve that price before CraftCache stages
-- the resolved entry.  Without this handoff CraftCache sees the new Buy entry as
-- unpriced and immediately launches another AH search instead of presenting a
-- ready Buy Next Item action.

if CPP.QuestBuyAuctionPriceBridgeInstalled then return end

local BaseStageAuctionBuyEntries = CCACHE_StageAuctionBuyEntries
if type(BaseStageAuctionBuyEntries) ~= "function" then return end

local SafeCall = BM_SafeCall

local NormalizeName = BM_NormalizeItemText

local function ItemIDFromKey(itemKey)
    if type(itemKey) ~= "table" then return nil end
    local itemID = tonumber(itemKey.itemID or itemKey.itemId or 0) or 0
    return itemID > 0 and itemID or nil
end

local function ResultName(result, itemID, itemKey)
    if type(result) == "table" then
        local name = result.itemName or result.name
        if name and name ~= "" then return name end
    end
    if itemKey and C_AuctionHouse and type(C_AuctionHouse.GetItemKeyInfo) == "function" then
        local info = SafeCall(C_AuctionHouse.GetItemKeyInfo, itemKey)
        if type(info) == "table" then
            local name = info.itemName or info.name
            if name and name ~= "" then return name end
        end
    end
    if itemID and C_Item and type(C_Item.GetItemInfo) == "function" then
        local name = SafeCall(C_Item.GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    if itemID and type(GetItemInfo) == "function" then
        local name = SafeCall(GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    return nil
end

local function LowestPositive(...)
    local lowest
    for index = 1, select("#", ...) do
        local value = tonumber(select(index, ...) or 0) or 0
        if value > 0 and (not lowest or value < lowest) then lowest = value end
    end
    return lowest
end

local function BrowseResultPrice(result)
    if type(result) ~= "table" then return nil end
    local unit = LowestPositive(result.unitPrice, result.minPrice, result.price)
    if unit then return unit end
    local buyout = tonumber(result.buyoutAmount or result.buyout or 0) or 0
    local quantity = tonumber(result.quantity or result.totalQuantity or 0) or 0
    if buyout > 0 and quantity > 1 then return math.floor((buyout / quantity) + 0.5) end
    if buyout > 0 then return buyout end
    return LowestPositive(result.minBid, result.bidAmount)
end

local function VisibleExactBrowsePrice(entry)
    if type(entry) ~= "table" then return nil end
    if not (C_AuctionHouse and type(C_AuctionHouse.GetBrowseResults) == "function") then return nil end

    local wantedID = tonumber(entry.itemID or entry.itemId or 0) or 0
    local wantedName = NormalizeName(entry.name or entry.itemName or entry.item)
    if wantedID <= 0 then return nil end

    local results = SafeCall(C_AuctionHouse.GetBrowseResults)
    if type(results) ~= "table" then return nil end

    for _, result in ipairs(results) do
        if type(result) == "table" then
            local itemKey = result.itemKey
            local itemID = tonumber(result.itemID or 0) or ItemIDFromKey(itemKey) or 0
            if itemID == wantedID then
                local resultName = NormalizeName(ResultName(result, itemID, itemKey))
                if not wantedName or not resultName or resultName == wantedName then
                    local price = BrowseResultPrice(result)
                    if price and price > 0 then return price end
                end
            end
        end
    end
    return nil
end

local function SeedQuestBrowsePrices(entries)
    if type(entries) ~= "table" or type(CCACHE_SaveAuctionPrice) ~= "function" then return end
    for _, entry in ipairs(entries) do
        if type(entry) == "table" and tostring(entry.source or "") == "PatronPal Quest" then
            local price = VisibleExactBrowsePrice(entry)
            if price then
                SafeCall(
                    CCACHE_SaveAuctionPrice,
                    entry.itemID,
                    entry.name,
                    price,
                    "Quest Buy exact-name AH resolution",
                    { link = entry.link, sourceItem = entry }
                )
            end
        end
    end
end

CCACHE_StageAuctionBuyEntries = function(entries, orderCount, sourceText, silent)
    SeedQuestBrowsePrices(entries)
    return BaseStageAuctionBuyEntries(entries, orderCount, sourceText, silent)
end

CPP.QuestBuyAuctionPriceBridgeInstalled = true
