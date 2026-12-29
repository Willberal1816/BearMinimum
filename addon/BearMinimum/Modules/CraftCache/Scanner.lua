BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local function AddUniqueBag(bags, seen, bagID)
    if type(bagID) ~= "number" or seen[bagID] then return end
    seen[bagID] = true
    bags[#bags + 1] = bagID
end

local function GetBagIDs()
    local bags, seen = {}, {}
    AddUniqueBag(bags, seen, 0)
    for bag = 1, (tonumber(NUM_BAG_SLOTS or 4) or 4) do
        AddUniqueBag(bags, seen, bag)
    end
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then
        AddUniqueBag(bags, seen, Enum.BagIndex.ReagentBag)
    end
    return bags
end

local function GetContainerItemInfoTable(bag, slot)
    if not C_Container or not C_Container.GetContainerItemInfo then return nil end
    local results = { pcall(C_Container.GetContainerItemInfo, bag, slot) }
    local ok = table.remove(results, 1)
    if not ok then return nil end
    if type(results[1]) == "table" then return results[1] end

    local texture, count, locked, quality, readable, lootable, link, filtered, noValue, itemID, bound = unpack(results)
    return {
        iconFileID = texture,
        stackCount = count,
        isLocked = locked,
        quality = quality,
        isReadable = readable,
        hasLoot = lootable,
        hyperlink = link,
        isFiltered = filtered,
        hasNoValue = noValue,
        itemID = itemID,
        isBound = bound,
    }
end

local function GetQuestInfo(bag, slot)
    if not C_Container or not C_Container.GetContainerItemQuestInfo then return nil end
    local ok, info = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
    if ok and type(info) == "table" then return info end
    return nil
end


local scannerTooltip

local EQUIP_LOCS = {
    INVTYPE_HEAD = true,
    INVTYPE_NECK = true,
    INVTYPE_SHOULDER = true,
    INVTYPE_BODY = true,
    INVTYPE_CHEST = true,
    INVTYPE_ROBE = true,
    INVTYPE_WAIST = true,
    INVTYPE_LEGS = true,
    INVTYPE_FEET = true,
    INVTYPE_WRIST = true,
    INVTYPE_HAND = true,
    INVTYPE_FINGER = true,
    INVTYPE_TRINKET = true,
    INVTYPE_CLOAK = true,
    INVTYPE_WEAPON = true,
    INVTYPE_SHIELD = true,
    INVTYPE_2HWEAPON = true,
    INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND = true,
    INVTYPE_HOLDABLE = true,
    INVTYPE_RANGED = true,
    INVTYPE_THROWN = true,
    INVTYPE_RANGEDRIGHT = true,
    INVTYPE_RELIC = true,
    INVTYPE_TABARD = true,
}

local function IsGearEquipLocation(equipLoc)
    equipLoc = tostring(equipLoc or "")
    return equipLoc ~= "" and EQUIP_LOCS[equipLoc] == true
end

local function ReadBagTooltipText(bag, slot)
    local text = ""

    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
        if ok and data and type(data.lines) == "table" then
            for _, line in ipairs(data.lines) do
                if line then
                    if line.leftText then text = text .. "\n" .. tostring(line.leftText):lower() end
                    if line.rightText then text = text .. "\n" .. tostring(line.rightText):lower() end
                end
            end
        end
    end

    -- C_TooltipInfo can omit the Equipment Sets footer on some gear. Fall back
    -- to a hidden GameTooltip whenever that marker was not found.
    if (text == "" or not text:find("equipment set", 1, true)) and GameTooltip and GameTooltip.SetBagItem then
        if not scannerTooltip then
            scannerTooltip = CreateFrame("GameTooltip", "BearMinimumCraftCacheBagScannerTooltip", nil, "GameTooltipTemplate")
            scannerTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        end

        scannerTooltip:ClearLines()
        local ok = pcall(scannerTooltip.SetBagItem, scannerTooltip, bag, slot)
        if ok then
            for i = 1, scannerTooltip:NumLines() do
                local left = _G["BearMinimumCraftCacheBagScannerTooltipTextLeft" .. i]
                local right = _G["BearMinimumCraftCacheBagScannerTooltipTextRight" .. i]
                if left and left.GetText then text = text .. "\n" .. tostring(left:GetText() or ""):lower() end
                if right and right.GetText then text = text .. "\n" .. tostring(right:GetText() or ""):lower() end
            end
        end
        scannerTooltip:Hide()
    end

    return text
end

local function TextHasAny(text, ...)
    text = tostring(text or ""):lower()
    for i = 1, select("#", ...) do
        local needle = select(i, ...)
        if needle and text:find(tostring(needle):lower(), 1, true) then return true end
    end
    return false
end

local function BuildGearEquipStatus(itemInfo, details, bag, slot, tooltipText)
    details = type(details) == "table" and details or {}
    if not IsGearEquipLocation(details.equipLoc) then return nil end

    tooltipText = tooltipText or ReadBagTooltipText(bag, slot)
    if TextHasAny(tooltipText, "warbound until equipped", "warbound on equip", "warbound when equipped") then return "WUE" end
    if TextHasAny(tooltipText, "soulbound") then return "SB" end
    if TextHasAny(tooltipText, "binds when picked up", "bind on pickup", "binds on pickup") then return "BOP" end
    if TextHasAny(tooltipText, "binds when equipped", "bind on equip", "binds on equip") then return "BOE" end

    local bindType = tonumber(details.bindType or 0) or 0
    if bindType == (_G.LE_ITEM_BIND_ON_EQUIP or 2) then return "BOE" end
    if bindType == (_G.LE_ITEM_BIND_ON_ACQUIRE or 1) then return "BOP" end
    if itemInfo and itemInfo.isBound == true then return "SB" end
    return nil
end

local function GetItemID(itemLink, itemInfo)
    if itemInfo and itemInfo.itemID then return itemInfo.itemID end
    if C_Item and C_Item.GetItemInfoInstant and itemLink then
        local ok, itemID = pcall(C_Item.GetItemInfoInstant, itemLink)
        if ok and itemID then return itemID end
    end
    if GetItemInfoInstant and itemLink then
        local ok, itemID = pcall(GetItemInfoInstant, itemLink)
        if ok and itemID then return itemID end
    end
    return nil
end

local function ReadItemInfo(itemLink, itemID)
    local itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent

    if C_Item and C_Item.GetItemInfo then
        local ok
        ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(C_Item.GetItemInfo, itemLink or itemID)
        if not ok then itemName = nil end
    end

    if not itemName and GetItemInfo then
        local ok
        ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(GetItemInfo, itemLink or itemID)
        if not ok then itemName = nil end
    end

    return {
        name = itemName,
        link = link or itemLink,
        quality = quality,
        itemLevel = itemLevel,
        className = className,
        subclassName = subclassName,
        maxStack = maxStack,
        equipLoc = equipLoc,
        texture = texture,
        vendorPrice = vendorPrice or 0,
        classID = classID,
        subclassID = subclassID,
        bindType = bindType,
        expacID = expacID,
        setID = setID,
        isCraftingReagent = isCraftingReagent == true,
    }
end


local function ReadAuctionItemKey(bag, slot)
    if not (ItemLocation and type(ItemLocation.CreateFromBagAndSlot) == "function") then return nil end
    if not (C_AuctionHouse and type(C_AuctionHouse.GetItemKeyFromItem) == "function") then return nil end
    local okLocation, location = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    if not okLocation or not location then return nil end
    local okKey, itemKey = pcall(C_AuctionHouse.GetItemKeyFromItem, location)
    if okKey and type(itemKey) == "table" then return itemKey end
    return nil
end

local function ItemLevelFromAuctionItemKey(itemKey)
    if type(itemKey) ~= "table" then return nil end
    local level = tonumber(itemKey.itemLevel or itemKey.itemLvl or itemKey.level or 0) or 0
    return level > 0 and level or nil
end

local function ItemIsGearVariant(item)
    if type(item) ~= "table" then return false end
    return IsGearEquipLocation(item.equipLoc)
end

local function AggregateKey(item)
    if type(item) ~= "table" then return nil end
    local itemID = tonumber(item.itemID or 0) or 0
    local itemLevel = tonumber(item.itemLevel or 0) or 0
    if itemID > 0 and ItemIsGearVariant(item) then
        if itemLevel > 0 then
            return table.concat({
                "variant",
                tostring(itemID),
                tostring(itemLevel),
                tostring(item.equipStatus or ""),
                item.isBound == true and "bound" or "unbound",
                item.isEquipmentSetGear == true and "set" or "noset",
            }, ":")
        end
        if item.link and item.link ~= "" then return "link:" .. tostring(item.link) end
    end
    if itemID > 0 then return "id:" .. tostring(itemID) end
    if item.link and item.link ~= "" then return "link:" .. tostring(item.link) end
    return "slot:" .. tostring(item.bag) .. ":" .. tostring(item.slot)
end

local function BuildLocationText(item)
    if not item or type(item.locations) ~= "table" then return "" end
    local text = {}
    for _, location in ipairs(item.locations) do
        text[#text + 1] = string.format("B%d:%d", tonumber(location.bag or 0) or 0, tonumber(location.slot or 0) or 0)
        if #text >= 4 then
            if #item.locations > #text then text[#text + 1] = "+" .. tostring(#item.locations - #text) end
            break
        end
    end
    return table.concat(text, "  ")
end

local function ReadBagSlot(bag, slot)
    local itemInfo = GetContainerItemInfoTable(bag, slot)
    if not itemInfo then return nil end

    local itemLink = itemInfo.hyperlink
    if not itemLink and C_Container and C_Container.GetContainerItemLink then
        local ok, link = pcall(C_Container.GetContainerItemLink, bag, slot)
        if ok then itemLink = link end
    end
    if not itemLink and not itemInfo.itemID then return nil end

    local itemID = GetItemID(itemLink, itemInfo)
    local details = ReadItemInfo(itemLink, itemID)
    local auctionItemKey = ReadAuctionItemKey(bag, slot)
    local keyItemLevel = ItemLevelFromAuctionItemKey(auctionItemKey)
    local questInfo = GetQuestInfo(bag, slot)
    local count = tonumber(itemInfo.stackCount or itemInfo.count or 1) or 1
    local isGear = IsGearEquipLocation(details.equipLoc)
    -- CS-148: binding/equipment-set tooltip inspection is gear-only. Non-gear
    -- items never consume this data, so avoid C_TooltipInfo plus hidden-tooltip
    -- fallback work on every inventory refresh.
    local tooltipText = isGear and ReadBagTooltipText(bag, slot) or ""
    local equipStatus = isGear and BuildGearEquipStatus(itemInfo, details, bag, slot, tooltipText) or nil
    local isBound = itemInfo.isBound == true or equipStatus == "SB"

    return {
        bag = bag,
        slot = slot,
        itemID = itemID,
        link = details.link or itemLink,
        name = details.name or itemLink or (itemID and ("Item " .. tostring(itemID))) or "Unknown Item",
        count = count,
        texture = details.texture or itemInfo.iconFileID or itemInfo.icon,
        quality = details.quality or itemInfo.quality,
        itemLevel = keyItemLevel or details.itemLevel or 0,
        itemKey = auctionItemKey,
        isGear = isGear,
        equipStatus = equipStatus,
        className = details.className,
        subclassName = details.subclassName,
        classID = details.classID,
        subclassID = details.subclassID,
        equipLoc = details.equipLoc,
        vendorPrice = details.vendorPrice or 0,
        bindType = details.bindType,
        setID = details.setID,
        isCraftingReagent = details.isCraftingReagent == true or details.classID == 7,
        isQuestItem = type(questInfo) == "table" and (questInfo.isQuestItem == true or questInfo.questID ~= nil),
        isBound = isBound,
        isEquipmentSetGear = isGear and TextHasAny(tooltipText, "equipment sets:", "equipment set:") or false,
        isLocked = itemInfo.isLocked == true,
        hasNoValue = itemInfo.hasNoValue == true,
        locations = { { bag = bag, slot = slot, count = count } },
    }
end

local rawBagSnapshot

function CCACHE_InvalidateRawBagSnapshot()
    rawBagSnapshot = nil
end

local function BuildRawBagSnapshot()
    local rawItems = {}
    if not C_Container or not C_Container.GetContainerNumSlots then return rawItems end

    for _, bag in ipairs(GetBagIDs()) do
        local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
        slots = ok and tonumber(slots or 0) or 0
        if slots and slots > 0 then
            for slot = 1, slots do
                local item = ReadBagSlot(bag, slot)
                if item then rawItems[#rawItems + 1] = item end
            end
        end
    end
    return rawItems
end

local function GetRawBagSnapshot()
    if type(rawBagSnapshot) ~= "table" then rawBagSnapshot = BuildRawBagSnapshot() end
    return rawBagSnapshot
end

local function CloneRawItem(item)
    local copy = {}
    for key, value in pairs(item or {}) do
        if key ~= "locations" then copy[key] = value end
    end
    copy.locations = { { bag = item.bag, slot = item.slot, count = item.count } }
    return copy
end

local function RefreshDynamicItemState(item)
    local priceInfo = CCACHE_GetPriceInfo and CCACHE_GetPriceInfo(item) or nil
    if type(priceInfo) == "table" then
        item.hasAuctionPrice = priceInfo.hasAuctionPrice == true
        item.auctionPrice = priceInfo.auctionPrice or 0
        item.auctionSource = priceInfo.auctionSource
        item.priceCached = priceInfo.cached == true
    else
        item.hasAuctionPrice = false
        item.auctionPrice = 0
        item.auctionSource = nil
        item.priceCached = false
    end
end

local function AggregateItems(items)
    local aggregated, order = {}, {}
    for _, item in ipairs(items) do
        local key = AggregateKey(item)
        local existing = aggregated[key]
        if existing then
            existing.count = (existing.count or 0) + (item.count or 1)
            existing.totalVendorPrice = (existing.totalVendorPrice or 0) + ((item.vendorPrice or 0) * (item.count or 1))
            if item.hasAuctionPrice and not existing.hasAuctionPrice then
                existing.hasAuctionPrice = true
                existing.auctionPrice = item.auctionPrice
                existing.auctionSource = item.auctionSource
            end
            if item.isGear == true then existing.isGear = true end
            if item.isBound == true then existing.isBound = true end
            if item.isEquipmentSetGear == true then existing.isEquipmentSetGear = true end
            if (not existing.equipStatus or existing.equipStatus == "") and item.equipStatus then existing.equipStatus = item.equipStatus end
            table.insert(existing.locations, { bag = item.bag, slot = item.slot, count = item.count })
        else
            item.totalVendorPrice = (item.vendorPrice or 0) * (item.count or 1)
            aggregated[key] = item
            order[#order + 1] = item
        end
    end

    for _, item in ipairs(order) do item.locationText = BuildLocationText(item) end
    table.sort(order, function(a, b)
        local an, bn = tostring(a.name or ""), tostring(b.name or "")
        if an ~= bn then return an < bn end
        return (a.itemID or 0) < (b.itemID or 0)
    end)
    return order
end

local invalidationFrame = CreateFrame("Frame")
invalidationFrame:RegisterEvent("BAG_UPDATE")
invalidationFrame:RegisterEvent("ITEM_LOCK_CHANGED")
invalidationFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
invalidationFrame:RegisterEvent("EQUIPMENT_SETS_CHANGED")
invalidationFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
invalidationFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
invalidationFrame:SetScript("OnEvent", CCACHE_InvalidateRawBagSnapshot)

function CCACHE_ScanBags()
    if not C_Container or not C_Container.GetContainerNumSlots then
        return { items = {}, groups = {}, count = 0, source = "C_Container unavailable" }
    end

    local rawSnapshot = GetRawBagSnapshot()
    local rawItems = {}
    for _, rawItem in ipairs(rawSnapshot) do
        local item = CloneRawItem(rawItem)
        RefreshDynamicItemState(item)
        rawItems[#rawItems + 1] = item
    end

    local items = AggregateItems(rawItems)
    local patronMap = CCACHE_BuildPatronNeedMap and CCACHE_BuildPatronNeedMap() or nil
    local groups = {}

    for _, item in ipairs(items) do
        local groupKey, reason = "Unknown", "No classifier"
        if CCACHE_ClassifyItem then
            groupKey, reason = CCACHE_ClassifyItem(item, patronMap)
        end
        item.groupKey = groupKey or "Unknown"
        item.groupReason = reason or ""
        groups[item.groupKey] = groups[item.groupKey] or {}
        groups[item.groupKey][#groups[item.groupKey] + 1] = item
    end

    return {
        items = items,
        groups = groups,
        count = #items,
        rawCount = #rawItems,
        patronNeedCount = patronMap and patronMap.count or 0,
        source = "bags",
    }
end