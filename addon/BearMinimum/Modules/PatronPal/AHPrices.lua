local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local SOURCE = "BearMinimum AH scan"
local NO_PRICE_SOURCE = "No BearMinimum AH price"

local function MissingPriceInfo()
    return {
        hasPrice = false,
        price = 0,
        source = NO_PRICE_SOURCE,
        cached = false,
    }
end

function CPP.GetAuctionPriceInfo(itemID, itemName)
    if type(CCACHE_ReadAuctionPriceInfo) == "function" then
        local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, itemID, itemName)
        if ok and type(info) == "table" then return info end
    end
    return MissingPriceInfo()
end

function CPP.GetAuctionPriceCacheSummary()
    if type(CCACHE_GetAuctionPriceCacheSummary) == "function" then
        local ok, summary = pcall(CCACHE_GetAuctionPriceCacheSummary)
        if ok and type(summary) == "table" then return summary end
    end
    return {
        items = 0,
        names = 0,
        queued = 0,
        captured = 0,
        source = SOURCE,
    }
end

