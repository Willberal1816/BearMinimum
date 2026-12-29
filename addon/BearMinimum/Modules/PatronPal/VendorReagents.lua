local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local frame
local vendorScanCount = 0

local function EnsureVendorDB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.PatronPal = BearMinimumDB.craft.PatronPal or {}
    BearMinimumDB.craft.PatronPal.vendorReagents = BearMinimumDB.craft.PatronPal.vendorReagents or {}
    BearMinimumDB.craft.PatronPal.vendorReagents.byItemID = BearMinimumDB.craft.PatronPal.vendorReagents.byItemID or {}
    BearMinimumDB.craft.PatronPal.vendorReagents.byName = BearMinimumDB.craft.PatronPal.vendorReagents.byName or {}
    return BearMinimumDB.craft.PatronPal.vendorReagents
end

local function NormalizeName(name)
    if not name or name == "" then
        return nil
    end
    return tostring(name):lower()
end

local function GetItemIDFromLink(link)
    if not link then
        return nil
    end

    if C_Item and C_Item.GetItemInfoInstant then
        local ok, itemID = pcall(C_Item.GetItemInfoInstant, link)
        if ok and type(itemID) == "number" then
            return itemID
        end
    end

    local itemID = tostring(link):match("item:(%d+)")
    return itemID and tonumber(itemID) or nil
end

local function GetVendorFrameLink(index)
    if GetMerchantItemLink then
        local ok, link = pcall(GetMerchantItemLink, index)
        if ok and link then
            return link
        end
    end

    if C_MerchantFrame and C_MerchantFrame.GetMerchantItemLink then
        local ok, link = pcall(C_MerchantFrame.GetMerchantItemLink, index)
        if ok and link then
            return link
        end
    end

    return nil
end

local function GetVendorFrameItem(index)
    if GetMerchantItemInfo then
        local ok, name, texture, price, quantity, numAvailable, isUsable, extendedCost = pcall(GetMerchantItemInfo, index)
        if ok then
            return name, texture, price, quantity, numAvailable, isUsable, extendedCost
        end
    end

    if C_MerchantFrame and C_MerchantFrame.GetMerchantItemInfo then
        local ok, info = pcall(C_MerchantFrame.GetMerchantItemInfo, index)
        if ok and type(info) == "table" then
            return info.name, info.texture, info.price, info.quantity, info.numAvailable, info.isUsable, info.hasExtendedCost
        end
    end

    return nil
end

local function GetVendorFrameItemCount()
    if GetMerchantNumItems then
        local ok, count = pcall(GetMerchantNumItems)
        if ok and type(count) == "number" then
            return count
        end
    end

    if C_MerchantFrame and C_MerchantFrame.GetNumMerchantItems then
        local ok, count = pcall(C_MerchantFrame.GetNumMerchantItems)
        if ok and type(count) == "number" then
            return count
        end
    end

    return 0
end

local function LearnVendorItem(itemID, itemName, price, stackSize)
    if not itemID and not itemName then
        return
    end

    local db = EnsureVendorDB()
    local record = {
        itemID = itemID,
        name = itemName,
        price = type(price) == "number" and price or 0,
        stackSize = type(stackSize) == "number" and stackSize or 1,
        lastSeen = time and time() or 0,
    }

    if itemID then
        db.byItemID[tostring(itemID)] = record
    end

    local normalizedName = NormalizeName(itemName)
    if normalizedName then
        db.byName[normalizedName] = record
    end
end

local function ScanVendorFrame()
    local count = GetVendorFrameItemCount()
    if count <= 0 then
        return
    end

    local learned = 0
    for index = 1, count do
        local name, texture, price, quantity, numAvailable, isUsable, extendedCost = GetVendorFrameItem(index)
        local link = GetVendorFrameLink(index)
        local itemID = GetItemIDFromLink(link)

        -- Only normal vendor gold purchases are vendor-purchasable here.
        -- Extended-cost items are not included in vendor-price totals.
        if (itemID or name) and not extendedCost then
            LearnVendorItem(itemID, name, price, quantity)
            learned = learned + 1
        end
    end

    if learned > 0 then
        vendorScanCount = vendorScanCount + 1
    end
end

local function GetVendorReagentInfo(itemID, itemName)
    local db = EnsureVendorDB()
    local record

    if itemID then
        record = db.byItemID[tostring(itemID)]
    end

    if not record then
        local normalizedName = NormalizeName(itemName)
        if normalizedName then
            record = db.byName[normalizedName]
        end
    end

    if type(record) == "table" then
        return {
            isVendor = true,
            price = type(record.price) == "number" and record.price or 0,
            stackSize = type(record.stackSize) == "number" and record.stackSize or 1,
            source = "Vendor cache",
            lastSeen = record.lastSeen,
        }
    end

    return {
        isVendor = false,
        price = 0,
        stackSize = 1,
        source = "Not detected",
    }
end

function CPP.GetVendorReagentInfo(itemID, itemName)
    return GetVendorReagentInfo(itemID, itemName)
end

function CPP.GetVendorReagentCacheSummary()
    local db = EnsureVendorDB()
    local itemCount = 0
    for _ in pairs(db.byItemID or {}) do
        itemCount = itemCount + 1
    end

    local nameCount = 0
    for _ in pairs(db.byName or {}) do
        nameCount = nameCount + 1
    end

    return {
        items = itemCount,
        names = nameCount,
        scans = vendorScanCount,
    }
end

frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_UPDATE")
frame:SetScript("OnEvent", function(_, eventName)
    EnsureVendorDB()

    if eventName == "MERCHANT_SHOW" or eventName == "MERCHANT_UPDATE" then
        ScanVendorFrame()
    end
end)
