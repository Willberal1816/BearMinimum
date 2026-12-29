BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local function IsPositiveNumber(value)
    return type(value) == "number" and value > 0
end

local function SanitizeAuctionSource(source)
    local text = tostring(source or "")
    local lowered = text:lower()
    if lowered == "" or lowered:find("auction", 1, true) then
        return "BearMinimum AH cache"
    end
    return "BearMinimum AH cache"
end


function CCACHE_StoreBearMinimumAHPrice(itemID, itemName, price, source, itemLevel)
    if not IsPositiveNumber(price) then return false end
    if type(CCACHE_SaveAuctionPrice) == "function" then
        return CCACHE_SaveAuctionPrice(itemID, itemName, price, source, { itemLevel = itemLevel })
    end
    return false
end

function CCACHE_GetBearMinimumAHPriceInfo(itemID, itemName, itemLevel)
    if type(CCACHE_ReadAuctionPriceInfo) == "function" then
        local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, itemID, itemName, itemLevel)
        if ok and type(info) == "table" then return info end
    end
    return {
        hasPrice = false,
        price = 0,
        source = "No BearMinimum AH price",
        cached = false,
    }
end

function CCACHE_GetPriceInfo(item)
    item = type(item) == "table" and item or {}

    if CCACHE_IsItemAuctionable then
        local okAuction, canAuction, reason = pcall(CCACHE_IsItemAuctionable, item)
        if okAuction and canAuction ~= true then
            return {
                hasAuctionPrice = false,
                auctionPrice = 0,
                auctionSource = reason or "Cannot list on AH",
                cached = false,
            }
        end
    end

    local info = CCACHE_GetBearMinimumAHPriceInfo(item.itemID, item.name, item.itemLevel)
    if type(info) == "table" and info.hasPrice and IsPositiveNumber(info.price) then
        return {
            hasAuctionPrice = true,
            auctionPrice = info.price,
            auctionSource = SanitizeAuctionSource(info.source),
            auctionItemLevel = info.itemLevel,
            cached = info.cached == true,
        }
    end

    return {
        hasAuctionPrice = false,
        auctionPrice = 0,
        auctionSource = "No BearMinimum AH price",
        cached = false,
    }
end

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"

local function FormatNumberWithCommas(value)
    value = math.max(0, math.floor(tonumber(value) or 0))
    local text = tostring(value)
    local left, middle, right = text:match("^([^%d]*%d)(%d*)(.-)$")
    if not left then return text end
    middle = middle:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return left .. middle .. right
end

function CCACHE_FormatNumber(value)
    return FormatNumberWithCommas(value)
end

function CCACHE_FormatMoney(value)
    value = math.max(0, math.floor(tonumber(value) or 0))
    if value <= 0 then return "--" end

    if value >= 10000 then
        local gold = math.max(1, math.floor((value + 5000) / 10000))
        return FormatNumberWithCommas(gold) .. GOLD_ICON
    elseif value >= 100 then
        local silver = math.max(1, math.floor((value + 50) / 100))
        return FormatNumberWithCommas(silver) .. SILVER_ICON
    end

    return FormatNumberWithCommas(value) .. COPPER_ICON
end
