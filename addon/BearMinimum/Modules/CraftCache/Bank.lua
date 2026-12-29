BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local bankState = {
    bankOpen = false,
    lastEvent = nil,
    visitID = 0,
    autoVisitID = nil,
    autoRunning = false,
    autoStatus = "Open a bank to run automatic Ledger and BANK-route deposits.",
    autoLedgerStatus = "Ledger has not run this visit.",
    autoDepositStatus = "BANK-route deposit has not run this visit.",
    autoMovedWarband = 0,
    autoMovedPersonal = 0,
    autoSkipped = 0,
}

local hiddenWithdrawnBankSlots = {}

local function HiddenBankSlotKey(source, bag, slot)
    if source == nil or bag == nil or slot == nil then return nil end
    return tostring(source) .. ":" .. tostring(bag) .. ":" .. tostring(slot)
end

local function IsHiddenWithdrawnBankSlot(source, bag, slot)
    local key = HiddenBankSlotKey(source, bag, slot)
    return key ~= nil and hiddenWithdrawnBankSlots[key] == true
end

local function MarkHiddenWithdrawnBankSlot(source, bag, slot)
    local key = HiddenBankSlotKey(source, bag, slot)
    if key then hiddenWithdrawnBankSlots[key] = true end
end

local function ClearHiddenWithdrawnBankSlots()
    hiddenWithdrawnBankSlots = {}
end

local function MarkHiddenWithdrawnBankItem(item)
    if type(item) ~= "table" then return end
    local locations = type(item.groupLocations) == "table" and item.groupLocations or nil
    if locations and #locations > 0 then
        for _, location in ipairs(locations) do MarkHiddenWithdrawnBankItem(location) end
        return
    end

    local source = tostring(item.sourceLabel or "")
    if source ~= "Personal Bank" and source ~= "Reagent Bank" and source ~= "Warband Bank" then return end
    local bag = item.bag
    if bag == nil then bag = item.containerID end
    MarkHiddenWithdrawnBankSlot(source, bag, item.slot)
end

local function AsNumber(value, fallback)
    value = tonumber(value)
    if value == nil then return fallback end
    return value
end

local function GlobalNumber(name, fallback)
    local value = _G and _G[name]
    if type(value) == "number" then return value end
    return fallback
end

local function EquippedReagentBagID()
    if Enum and Enum.BagIndex and type(Enum.BagIndex.ReagentBag) == "number" then return Enum.BagIndex.ReagentBag end
    return nil
end

local function FirstPersonalBankBagID()
    local highestEquipped = GlobalNumber("NUM_BAG_SLOTS", 4)
    local totalEquipped = GlobalNumber("NUM_TOTAL_EQUIPPED_BAG_SLOTS", nil)
    if type(totalEquipped) == "number" and totalEquipped > highestEquipped then highestEquipped = totalEquipped end
    local reagentBag = EquippedReagentBagID()
    if type(reagentBag) == "number" and reagentBag > highestEquipped then highestEquipped = reagentBag end
    return highestEquipped + 1
end

local Trim = BM_Trim

local function MoneyText(copper)
    if CCACHE_FormatMoney then return CCACHE_FormatMoney(copper or 0) end
    copper = math.max(0, math.floor(tonumber(copper or 0) or 0))
    if copper >= 10000 then return tostring(math.floor((copper + 5000) / 10000)) .. "g" end
    if copper >= 100 then return tostring(math.floor((copper + 50) / 100)) .. "s" end
    return tostring(copper) .. "c"
end

local function BankTypeByNames(names)
    if not (Enum and Enum.BankType) then return nil end
    for _, name in ipairs(names) do
        local value = Enum.BankType[name]
        if value ~= nil then return value end
    end
    return nil
end

local function FrameShown(name)
    local frame = _G and _G[name]
    return frame and frame.IsShown and frame:IsShown() == true
end

function CCACHE_IsBankOpen()
    if bankState.bankOpen == true then return true end
    if FrameShown("BankFrame") or FrameShown("AccountBankPanel") or FrameShown("WarbandBankPanel") or FrameShown("ReagentBankFrame") then return true end
    return false
end


local function RequestBankPanelRefresh(keepScroll, delay)
    if CCACHE_RequestOpenPanelRefresh then
        CCACHE_RequestOpenPanelRefresh(keepScroll == true, delay or 0.20)
    elseif CCACHE_RefreshOpenPanel then
        CCACHE_RefreshOpenPanel(keepScroll == true)
    end
end

local function ContainerNumSlots(containerID)
    if C_Container and type(C_Container.GetContainerNumSlots) == "function" then
        local ok, slots = pcall(C_Container.GetContainerNumSlots, containerID)
        if ok and type(slots) == "number" then return slots end
    end
    if type(GetContainerNumSlots) == "function" then
        local ok, slots = pcall(GetContainerNumSlots, containerID)
        if ok and type(slots) == "number" then return slots end
    end
    return 0
end

local function ContainerItemInfo(containerID, slot)
    if C_Container and type(C_Container.GetContainerItemInfo) == "function" then
        local ok, info = pcall(C_Container.GetContainerItemInfo, containerID, slot)
        if ok then return info end
    end
    if type(GetContainerItemInfo) == "function" then
        local ok, texture, count, locked, quality, readable, lootable, link = pcall(GetContainerItemInfo, containerID, slot)
        if ok then
            return { iconFileID = texture, stackCount = count, locked = locked, quality = quality, isReadable = readable, hasLoot = lootable, hyperlink = link }
        end
    end
    return nil
end

local function CountContainer(containerID)
    local slots = ContainerNumSlots(containerID)
    local occupied, quantity = 0, 0
    for slot = 1, slots do
        local info = ContainerItemInfo(containerID, slot)
        if type(info) == "table" and (info.itemID or info.hyperlink or info.iconFileID or info.texture or info.stackCount) then
            occupied = occupied + 1
            quantity = quantity + math.max(1, AsNumber(info.stackCount or info.quantity or info.count, 1))
        end
    end
    return occupied, slots, quantity
end

local function AddContainerCount(total, containerID)
    local occupied, slots, quantity = CountContainer(containerID)
    total.occupied = total.occupied + occupied
    total.slots = total.slots + slots
    total.quantity = total.quantity + quantity
end

local CharacterBankTabIDs, AccountBankTabIDs, HasNewCharacterBankTabs, CountContainerIDs
local ItemLocationFromBagSlot

local function CountPersonalBank()
    local ids, knownTabs = CharacterBankTabIDs()
    if knownTabs then
        local total = CountContainerIDs(ids)
        local known = total.slots > 0 or CCACHE_IsBankOpen()
        local available = total.slots > 0 and math.max(0, total.slots - total.occupied) or nil
        return { status = known and "Open" or "Unavailable", occupied = total.occupied, slots = total.slots, available = available, quantity = total.quantity, known = known }
    end

    local total = { occupied = 0, slots = 0, quantity = 0 }
    AddContainerCount(total, GlobalNumber("BANK_CONTAINER", -1))

    local firstBankBag = FirstPersonalBankBagID()
    local bankBagSlots = GlobalNumber("NUM_BANKBAGSLOTS", 7)
    for containerID = firstBankBag, firstBankBag + bankBagSlots - 1 do
        AddContainerCount(total, containerID)
    end

    local known = total.slots > 0 or CCACHE_IsBankOpen()
    local available = total.slots > 0 and math.max(0, total.slots - total.occupied) or nil
    return { status = known and "Open" or "Unavailable", occupied = total.occupied, slots = total.slots, available = available, quantity = total.quantity, known = known }
end

local function ReagentBankContainerID()
    if HasNewCharacterBankTabs() then return nil end
    if Enum and Enum.BagIndex then
        if type(Enum.BagIndex.Reagentbank) == "number" then return Enum.BagIndex.Reagentbank end
        if type(Enum.BagIndex.ReagentBank) == "number" then return Enum.BagIndex.ReagentBank end
    end
    if type(REAGENTBANK_CONTAINER) == "number" then return REAGENTBANK_CONTAINER end
    return nil
end

local function CountReagentBank()
    local reagentID = ReagentBankContainerID()
    if reagentID == nil then
        return { status = "Unavailable", occupied = 0, slots = 0, available = 0, quantity = 0, known = false }
    end
    local total = { occupied = 0, slots = 0, quantity = 0 }
    AddContainerCount(total, reagentID)
    local known = total.slots > 0 or CCACHE_IsBankOpen()
    local available = total.slots > 0 and math.max(0, total.slots - total.occupied) or nil
    return { status = known and "Open" or "Unavailable", occupied = total.occupied, slots = total.slots, available = available, quantity = total.quantity, known = known }
end

local BANK_TAB_SLOT_FALLBACK = 98

local function SafeBankType(names)
    return BankTypeByNames(names)
end


local function AddBankTabID(list, seen, value)
    local id = tonumber(value)
    if not id or seen[id] then return false end
    seen[id] = true
    list[#list + 1] = id
    return true
end

local function FetchPurchasedBankTabIDsForType(bankType)
    local list, seen = {}, {}
    if bankType == nil or not (C_Bank and type(C_Bank.FetchPurchasedBankTabIDs) == "function") then return list, false end
    local ok, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
    if ok and type(ids) == "table" then
        for _, id in ipairs(ids) do AddBankTabID(list, seen, id) end
    end
    table.sort(list)
    return list, #list > 0
end

local function EnumBagValue(name)
    if Enum and Enum.BagIndex and type(Enum.BagIndex[name]) == "number" then return Enum.BagIndex[name] end
    return nil
end

local function AddEnumBankTabIDs(list, seen, prefixes, maxTabs)
    if not (Enum and Enum.BagIndex) then return end
    for index = 1, maxTabs do
        for _, prefix in ipairs(prefixes) do
            AddBankTabID(list, seen, EnumBagValue(prefix .. tostring(index)))
            AddBankTabID(list, seen, EnumBagValue(prefix .. "_" .. tostring(index)))
        end
    end
end

local function NewBankTabIDs(bankNames, enumPrefixes, maxTabs)
    local bankType = SafeBankType(bankNames)
    local list, known = FetchPurchasedBankTabIDsForType(bankType)
    if known then return list, true end

    local fallback, seen = {}, {}
    AddEnumBankTabIDs(fallback, seen, enumPrefixes, maxTabs or 12)
    table.sort(fallback)
    return fallback, #fallback > 0
end

CharacterBankTabIDs = function()
    local maxTabs = 12
    if Constants and Constants.InventoryConstants and type(Constants.InventoryConstants.NumCharacterBankSlots) == "number" then
        maxTabs = math.max(1, Constants.InventoryConstants.NumCharacterBankSlots)
    end

    local bankType = SafeBankType({ "Character", "Player" })
    local list, known = FetchPurchasedBankTabIDsForType(bankType)
    if known then return list, true end

    local fallback, seen = {}, {}
    local offset = GlobalNumber("ITEM_INVENTORY_BANK_BAG_OFFSET", nil)
    local backpack = GlobalNumber("BACKPACK_CONTAINER", 0)
    if type(offset) == "number" then
        for containerID = backpack + offset + 1, offset + maxTabs do AddBankTabID(fallback, seen, containerID) end
    end
    AddEnumBankTabIDs(fallback, seen, { "CharacterBankTab", "Characterbanktab", "CharacterBanktab" }, maxTabs)
    table.sort(fallback)
    return fallback, #fallback > 0
end

AccountBankTabIDs = function()
    local maxTabs = 5
    if Constants and Constants.InventoryConstants and type(Constants.InventoryConstants.NumAccountBankSlots) == "number" then
        maxTabs = math.max(1, Constants.InventoryConstants.NumAccountBankSlots)
    end
    return NewBankTabIDs(
        { "Account", "Warband" },
        { "AccountBankTab", "Accountbanktab", "AccountBanktab" },
        maxTabs
    )
end

HasNewCharacterBankTabs = function()
    local ids, known = CharacterBankTabIDs()
    return known == true and type(ids) == "table" and #ids > 0
end

local function AddContainerCountsForIDs(total, ids)
    if type(ids) ~= "table" then return end
    for _, containerID in ipairs(ids) do AddContainerCount(total, containerID) end
end

CountContainerIDs = function(ids)
    local total = { occupied = 0, slots = 0, quantity = 0 }
    AddContainerCountsForIDs(total, ids)
    return total
end

local function CountWarbandBank()
    local ids, knownTabs = AccountBankTabIDs()
    if not knownTabs then
        if CCACHE_IsBankOpen() then
            return { status = "Detected", occupied = nil, slots = nil, available = nil, quantity = nil, known = false }
        end
        return { status = "Unavailable", occupied = 0, slots = nil, available = nil, quantity = nil, known = false }
    end

    local total = CountContainerIDs(ids)
    if total.slots <= 0 and CCACHE_IsBankOpen() and #ids > 0 then
        total.slots = #ids * BANK_TAB_SLOT_FALLBACK
    end
    local available = total.slots > 0 and math.max(0, total.slots - total.occupied) or nil
    local known = total.slots > 0 or total.occupied > 0 or CCACHE_IsBankOpen()
    return { status = known and "Open" or "Unavailable", occupied = total.occupied, slots = total.slots > 0 and total.slots or nil, available = available, quantity = total.quantity, known = known }
end

local function CountText(record)
    if type(record) ~= "table" then return "--" end
    if record.occupied == nil then return "count unavailable" end
    if record.slots and record.slots > 0 then
        return tostring(record.occupied or 0) .. " / " .. tostring(record.slots) .. " slots"
    end
    return tostring(record.occupied or 0) .. " items"
end


function CCACHE_GetBankHeaderCounts()
    local personal = CountPersonalBank()
    local warband = CountWarbandBank()
    local personalText = CountText(personal)
    local warbandText = CountText(warband)
    return {
        personal = personal,
        warband = warband,
        personalText = personalText,
        warbandText = warbandText,
    }
end


local SOURCE_ORDER = {
    ["Personal Bank"] = 1,
    ["Reagent Bank"] = 2,
    ["Warband Bank"] = 3,
    Bags = 99,
}

local SOURCE_SHORT = {
    Bags = "BAG",
    ["Personal Bank"] = "BANK",
    ["Warband Bank"] = "WB",
    ["Reagent Bank"] = "REAG",
}

local BANK_GEAR_EQUIP_LOCS = {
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

local function IsBankGearEquipLocation(equipLoc)
    equipLoc = tostring(equipLoc or "")
    return equipLoc ~= "" and BANK_GEAR_EQUIP_LOCS[equipLoc] == true
end

local bankScanTooltip

local function ReadBankContainerTooltipText(containerID, slot)
    if containerID == nil or slot == nil then return "" end
    if not bankScanTooltip and type(CreateFrame) == "function" and UIParent then
        bankScanTooltip = CreateFrame("GameTooltip", "CraftCacheBankScanTooltip", UIParent, "GameTooltipTemplate")
        bankScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    end
    if not bankScanTooltip then return "" end

    bankScanTooltip:ClearLines()
    if bankScanTooltip.SetBagItem then
        pcall(bankScanTooltip.SetBagItem, bankScanTooltip, containerID, slot)
    end

    local text = ""
    for line = 1, 18 do
        local left = _G["CraftCacheBankScanTooltipTextLeft" .. tostring(line)]
        local right = _G["CraftCacheBankScanTooltipTextRight" .. tostring(line)]
        if left and left.GetText then text = text .. "\n" .. tostring(left:GetText() or "") end
        if right and right.GetText then text = text .. "\n" .. tostring(right:GetText() or "") end
    end
    bankScanTooltip:Hide()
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

local function BuildBankGearEquipStatus(itemInfo, details, containerID, slot)
    details = type(details) == "table" and details or {}
    if not IsBankGearEquipLocation(details.equipLoc) then return nil end

    local tooltipText = ReadBankContainerTooltipText(containerID, slot)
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

local function ShallowCopyTable(value)
    local copy = {}
    if type(value) ~= "table" then return copy end
    for key, entry in pairs(value) do copy[key] = entry end
    return copy
end

local function ItemIDFromLink(itemLink, itemInfo)
    if type(itemInfo) == "table" and itemInfo.itemID then return itemInfo.itemID end
    if not itemLink then return nil end
    local ok, itemID = pcall(C_Item.GetItemInfoInstant, itemLink)
    if ok and itemID then return itemID end
    if type(GetItemInfoInstant) == "function" then
        local ok, itemID = pcall(GetItemInfoInstant, itemLink)
        if ok and itemID then return itemID end
    end
    return nil
end

local function ReadBasicItemInfo(itemLink, itemID)
    local itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent
    local query = itemLink or itemID

    if query and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok
        ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(C_Item.GetItemInfo, query)
        if not ok then itemName = nil end
    end

    if query and not itemName and type(GetItemInfo) == "function" then
        local ok
        ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(GetItemInfo, query)
        if not ok then itemName = nil end
    end

    if (expacID == nil or tonumber(expacID or 0) == 0) and query and C_Item and type(C_Item.GetItemExpansion) == "function" then
        local expOK, expansion = pcall(C_Item.GetItemExpansion, query)
        if expOK and expansion ~= nil then expacID = expansion end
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

local function ApplyBankSource(item, sourceLabel, locationText)
    item = type(item) == "table" and item or {}
    item.sourceLabel = sourceLabel
    item.sourceShort = SOURCE_SHORT[sourceLabel] or tostring(sourceLabel or "SRC")
    item.sourceOrder = SOURCE_ORDER[sourceLabel] or 99
    item.locationText = locationText or item.locationText or tostring(sourceLabel or "Bank")
    item.readOnlyBank = true
    return item
end

local function AddPriceInfo(item)
    if type(item) ~= "table" then return item end
    if type(CCACHE_GetPriceInfo) == "function" then
        local ok, priceInfo = pcall(CCACHE_GetPriceInfo, item)
        if ok and type(priceInfo) == "table" then
            for key, value in pairs(priceInfo) do item[key] = value end
        end
    end
    return item
end

local function BuildContainerItem(containerID, slot, sourceLabel)
    local itemInfo = ContainerItemInfo(containerID, slot)
    if type(itemInfo) ~= "table" then return nil end

    local itemLink = itemInfo.hyperlink
    if not itemLink and C_Container and type(C_Container.GetContainerItemLink) == "function" then
        local ok, link = pcall(C_Container.GetContainerItemLink, containerID, slot)
        if ok then itemLink = link end
    end
    if not itemLink and not itemInfo.itemID then return nil end

    local itemID = ItemIDFromLink(itemLink, itemInfo)
    local details = ReadBasicItemInfo(itemLink, itemID)
    if IsHiddenWithdrawnBankSlot(sourceLabel, containerID, slot) then return nil end
    local count = math.max(1, AsNumber(itemInfo.stackCount or itemInfo.quantity or itemInfo.count, 1))
    local isGear = IsBankGearEquipLocation(details.equipLoc)
    local equipStatus = BuildBankGearEquipStatus(itemInfo, details, containerID, slot)
    local item = {
        containerID = containerID,
        slot = slot,
        itemID = itemID,
        link = details.link or itemLink,
        name = details.name or itemLink or (itemID and ("Item " .. tostring(itemID))) or "Unknown Item",
        count = count,
        texture = details.texture or itemInfo.iconFileID or itemInfo.texture or itemInfo.icon,
        quality = details.quality or itemInfo.quality,
        itemLevel = details.itemLevel or 0,
        isGear = isGear,
        equipStatus = equipStatus,
        className = details.className,
        subclassName = details.subclassName,
        classID = details.classID,
        subclassID = details.subclassID,
        expacID = details.expacID,
        equipLoc = details.equipLoc,
        vendorPrice = details.vendorPrice or 0,
        totalVendorPrice = (details.vendorPrice or 0) * count,
        bindType = details.bindType,
        setID = details.setID,
        isCraftingReagent = details.isCraftingReagent == true or details.classID == 7,
    }
    ApplyBankSource(item, sourceLabel, tostring(sourceLabel or "Bank") .. " • " .. tostring(containerID) .. ":" .. tostring(slot))
    return AddPriceInfo(item)
end

local function AddContainerItems(list, sourceCounts, containerID, sourceLabel)
    local slots = ContainerNumSlots(containerID)
    for slot = 1, slots do
        local item = BuildContainerItem(containerID, slot, sourceLabel)
        if item then
            list[#list + 1] = item
            sourceCounts[sourceLabel] = (sourceCounts[sourceLabel] or 0) + 1
        end
    end
end

local function AddBagItems(list, sourceCounts)
    local scan = CCACHE_ScanBags and CCACHE_ScanBags() or nil
    if type(scan) ~= "table" or type(scan.items) ~= "table" then return end
    for _, entry in ipairs(scan.items) do
        if type(entry) == "table" then
            local locations = type(entry.locations) == "table" and entry.locations or nil
            if locations and #locations > 0 then
                for _, location in ipairs(locations) do
                    local item = ShallowCopyTable(entry)
                    item.bag = location.bag
                    item.slot = location.slot
                    item.count = math.max(1, AsNumber(location.count or entry.count, 1))
                    item.locations = { location }
                    local locationText = "Bags"
                    if item.bag ~= nil and item.slot ~= nil then locationText = locationText .. " • " .. tostring(item.bag) .. ":" .. tostring(item.slot) end
                    ApplyBankSource(item, "Bags", locationText)
                    list[#list + 1] = item
                    sourceCounts["Bags"] = (sourceCounts["Bags"] or 0) + 1
                end
            else
                local item = ShallowCopyTable(entry)
                local locationText = item.locationText and ("Bags • " .. tostring(item.locationText)) or "Bags"
                ApplyBankSource(item, "Bags", locationText)
                list[#list + 1] = item
                sourceCounts["Bags"] = (sourceCounts["Bags"] or 0) + 1
            end
        end
    end
end

local function AddPersonalBankItems(list, sourceCounts)
    local ids, knownTabs = CharacterBankTabIDs()
    if knownTabs then
        for _, containerID in ipairs(ids) do AddContainerItems(list, sourceCounts, containerID, "Personal Bank") end
        return
    end

    AddContainerItems(list, sourceCounts, GlobalNumber("BANK_CONTAINER", -1), "Personal Bank")
    local firstBankBag = FirstPersonalBankBagID()
    local bankBagSlots = GlobalNumber("NUM_BANKBAGSLOTS", 7)
    for containerID = firstBankBag, firstBankBag + bankBagSlots - 1 do
        AddContainerItems(list, sourceCounts, containerID, "Personal Bank")
    end
end

local function AddReagentBankItems(list, sourceCounts)
    local reagentID = ReagentBankContainerID()
    if reagentID ~= nil then AddContainerItems(list, sourceCounts, reagentID, "Reagent Bank") end
end

local function AddWarbandBankItems(list, sourceCounts)
    local ids = AccountBankTabIDs()
    if type(ids) ~= "table" or #ids <= 0 then return end
    for _, containerID in ipairs(ids) do AddContainerItems(list, sourceCounts, containerID, "Warband Bank") end
end

local function BankSortExpansion(item)
    return tonumber(type(item) == "table" and item.expacID or 0) or 0
end

local function BankSortLevel(item)
    local level = tonumber(type(item) == "table" and item.itemLevel or 0) or 0
    if level <= 0 and type(item) == "table" and type(item.itemKey) == "table" then
        level = tonumber(item.itemKey.itemLevel or item.itemKey.itemLvl or item.itemKey.level or 0) or 0
    end
    return level
end

local function SortBankItems(items)
    if CCACHE_SortBankSmartItems then return CCACHE_SortBankSmartItems(items) end
    if CCACHE_SortSmartDisplayItems then return CCACHE_SortSmartDisplayItems(items) end
    return items
end

local function BankGroupKey(item)
    if type(item) ~= "table" then return nil end
    local source = tostring(item.sourceLabel or "Bank")
    local itemID = tonumber(item.itemID or 0) or 0
    local level = BankSortLevel(item)
    local expac = BankSortExpansion(item)
    local quality = tonumber(item.quality or 0) or 0
    if itemID > 0 then
        if item.isGear == true or tostring(item.equipLoc or "") ~= "" then
            return table.concat({ source, "gear", tostring(itemID), tostring(level), tostring(quality), tostring(expac) }, ":")
        end
        return table.concat({ source, "item", tostring(itemID), tostring(quality), tostring(expac) }, ":")
    end
    if item.link and item.link ~= "" then return source .. ":link:" .. tostring(item.link) end
    return source .. ":name:" .. tostring(item.name or "Unknown") .. ":" .. tostring(level)
end

local function CopyBankGroupDisplay(item)
    local copy = ShallowCopyTable(item)
    copy.groupLocations = { item }
    copy.groupStackCount = 1
    copy.groupedBankItem = true
    copy.count = math.max(1, AsNumber(item.count, 1))
    return copy
end

local function MergeBankItems(items)
    if type(items) ~= "table" or #items <= 1 then return items or {} end
    local grouped, order = {}, {}
    for _, item in ipairs(items) do
        local key = BankGroupKey(item)
        if key then
            local group = grouped[key]
            if not group then
                group = CopyBankGroupDisplay(item)
                grouped[key] = group
                order[#order + 1] = group
            else
                group.groupLocations[#group.groupLocations + 1] = item
                group.groupStackCount = (group.groupStackCount or 1) + 1
                group.count = math.max(0, AsNumber(group.count, 0)) + math.max(1, AsNumber(item.count, 1))
                local groupLevel, itemLevel = BankSortLevel(group), BankSortLevel(item)
                if itemLevel > groupLevel then group.itemLevel = itemLevel end
            end
        else
            order[#order + 1] = item
        end
    end
    return order
end





local function FilterBankItemsBySource(items, allowedSources)
    local filtered = {}
    if type(items) ~= "table" or type(allowedSources) ~= "table" then return filtered end
    for _, item in ipairs(items) do
        local source = tostring(type(item) == "table" and item.sourceLabel or "")
        if allowedSources[source] == true then filtered[#filtered + 1] = item end
    end
    return filtered
end

local function BankMoveBagSlot(item)
    if type(item) ~= "table" then return nil, nil end
    local bag = item.bag
    if bag == nil then bag = item.containerID end
    local slot = item.slot
    if bag == nil or slot == nil then return nil, nil end
    return bag, slot
end

local function BankMoveSource(item)
    return tostring(type(item) == "table" and item.sourceLabel or "")
end

local function BankMoveProtectedReason(item)
    if type(item) ~= "table" then return "No item selected." end
    if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then
        return "Blocked: selected item is KEEP/protected. Remove KEEP before moving it."
    end
    if CCACHE_IsAutoProtectedItem then
        local ok, protected, reason = pcall(CCACHE_IsAutoProtectedItem, item)
        if ok and protected == true then
            return "Blocked: " .. tostring(reason or "selected item is protected") .. "."
        end
    end
    if CCACHE_GetRecommendedRoute then
        local ok, route = pcall(CCACHE_GetRecommendedRoute, item)
        if ok and route == "KEEP" then
            return "Blocked: selected item currently routes to KEEP. Remove protection before moving it."
        end
    end
    return nil
end

local function BankMoveSlotLocked(bag, slot)
    local info = ContainerItemInfo(bag, slot)
    if type(info) ~= "table" then return false end
    return info.isLocked == true or info.locked == true
end

local function UseBankMoveSlot(bag, slot)
    if ClearCursor then pcall(ClearCursor) end
    if C_Container and type(C_Container.UseContainerItem) == "function" then
        local ok = pcall(C_Container.UseContainerItem, bag, slot)
        if ok then return true end
    end
    if type(UseContainerItem) == "function" then
        local ok = pcall(UseContainerItem, bag, slot)
        if ok then return true end
    end
    return false
end

local function PickupBankMoveSlot(bag, slot)
    if bag == nil or slot == nil then return false end
    if C_Container and type(C_Container.PickupContainerItem) == "function" then
        local ok = pcall(C_Container.PickupContainerItem, bag, slot)
        if ok then return true end
    end
    if type(PickupContainerItem) == "function" then
        local ok = pcall(PickupContainerItem, bag, slot)
        if ok then return true end
    end
    return false
end

local function BankSourceContainerIDs(source)
    source = tostring(source or "")
    if source == "Warband Bank" then
        local ids = AccountBankTabIDs()
        return type(ids) == "table" and ids or {}
    end
    if source == "Personal Bank" then
        local ids, knownTabs = CharacterBankTabIDs()
        if knownTabs and type(ids) == "table" and #ids > 0 then return ids end

        local fallback = { GlobalNumber("BANK_CONTAINER", -1) }
        local firstBankBag = FirstPersonalBankBagID()
        local bankBagSlots = GlobalNumber("NUM_BANKBAGSLOTS", 7)
        for containerID = firstBankBag, firstBankBag + bankBagSlots - 1 do
            fallback[#fallback + 1] = containerID
        end
        return fallback
    end
    return {}
end

local function BankSlotHasItem(containerID, slot)
    local info = ContainerItemInfo(containerID, slot)
    return type(info) == "table" and (info.itemID or info.hyperlink or info.iconFileID or info.texture or info.stackCount) ~= nil
end

local function FindEmptyBankSlotForSource(source)
    local ids = BankSourceContainerIDs(source)
    for _, containerID in ipairs(ids) do
        local slots = ContainerNumSlots(containerID)
        for slot = 1, slots do
            if not BankSlotHasItem(containerID, slot) and not BankMoveSlotLocked(containerID, slot) then
                return containerID, slot
            end
        end
    end
    return nil, nil
end

local function CursorStillHasItem()
    if type(CursorHasItem) == "function" then
        local ok, hasItem = pcall(CursorHasItem)
        return ok and hasItem == true
    end
    return false
end

local function SafeNow()
    if type(GetTime) == "function" then
        local ok, value = pcall(GetTime)
        if ok and type(value) == "number" then return value end
    end
    return 0
end

local function AfterDelay(delay, fn)
    C_Timer.After(delay or 0, fn)
end

local function BankDebugEvent(category, message, details)
    if type(BearMinimum_RecordDebugEvent) == "function" then
        pcall(BearMinimum_RecordDebugEvent, category or "Bank", message or "", details)
    end
end

local function ContainsContainerID(ids, containerID)
    if type(ids) ~= "table" then return false end
    local target = tonumber(containerID)
    if target == nil then return false end
    for _, id in ipairs(ids) do
        if tonumber(id) == target then return true end
    end
    return false
end

local function BankSourceForContainerID(containerID)
    if ContainsContainerID(AccountBankTabIDs(), containerID) then return "Warband Bank" end
    if ContainsContainerID(BankSourceContainerIDs("Personal Bank"), containerID) then return "Personal Bank" end
    local reagentID = ReagentBankContainerID and ReagentBankContainerID() or nil
    if reagentID ~= nil and tonumber(reagentID) == tonumber(containerID) then return "Reagent Bank" end
    return "Bags"
end

local function BagContainerIDs()
    local ids = {}
    local backpack = Enum and Enum.BagIndex and Enum.BagIndex.Backpack or 0
    ids[#ids + 1] = backpack
    local bagSlots = GlobalNumber("NUM_BAG_SLOTS", 4)
    for containerID = 1, bagSlots do ids[#ids + 1] = containerID end
    local reagentBag = EquippedReagentBagID()
    if type(reagentBag) == "number" then ids[#ids + 1] = reagentBag end
    return ids
end

local function FindEmptyBagSlot()
    for _, containerID in ipairs(BagContainerIDs()) do
        local slots = ContainerNumSlots(containerID)
        for slot = 1, slots do
            if not BankSlotHasItem(containerID, slot) and not BankMoveSlotLocked(containerID, slot) then
                return containerID, slot
            end
        end
    end
    return nil, nil
end

local function FormatSlotSignature(signature)
    if type(signature) ~= "table" then return "empty" end
    return "id=" .. tostring(signature.itemID or 0) .. ", count=" .. tostring(signature.count or 0) .. ", link=" .. tostring(signature.link or "")
end

local warbandErrorHooked = false

local function IsWarbandRejectionMessage(message)
    local text = tostring(message or ""):lower()
    if not text:find("warband bank", 1, true) then return false end
    if text:find("cannot be stored", 1, true) then return true end
    if text:find("can't be stored", 1, true) then return true end
    if text:find("can not be stored", 1, true) then return true end
    if text:find("cannot be placed", 1, true) then return true end
    if text:find("can't be placed", 1, true) then return true end
    return false
end

local function SuppressWarbandRejectionErrors(seconds)
    bankState.suppressWarbandErrorsUntil = math.max(tonumber(bankState.suppressWarbandErrorsUntil or 0) or 0, SafeNow() + (tonumber(seconds or 0) or 0))
    if warbandErrorHooked or not (UIErrorsFrame and type(UIErrorsFrame.AddMessage) == "function") then return end
    warbandErrorHooked = true
    local originalAddMessage = UIErrorsFrame.AddMessage
    UIErrorsFrame.AddMessage = function(self, message, ...)
        local untilTime = tonumber(bankState.suppressWarbandErrorsUntil or 0) or 0
        if untilTime >= SafeNow() and IsWarbandRejectionMessage(message) then
            bankState.lastWarbandRejectionAt = SafeNow()
            return
        end
        return originalAddMessage(self, message, ...)
    end
end

local function BagSlotSignature(bag, slot)
    local info = ContainerItemInfo(bag, slot)
    if type(info) ~= "table" then return nil end
    if not (info.itemID or info.hyperlink or info.itemLink or info.iconFileID or info.texture or info.stackCount) then return nil end
    local link = info.hyperlink or info.itemLink or info.link
    local itemID = tonumber(info.itemID or ItemIDFromLink(link, info) or 0) or 0
    local count = math.max(1, AsNumber(info.stackCount or info.quantity or info.count, 1))
    return {
        itemID = itemID,
        link = tostring(link or ""),
        icon = tostring(info.iconFileID or info.texture or ""),
        count = count,
    }
end

local function SameBagSlotSignature(left, right)
    if left == nil or right == nil then return left == right end
    if left.itemID and right.itemID and left.itemID > 0 and right.itemID > 0 then
        return left.itemID == right.itemID and left.count == right.count
    end
    if left.link ~= "" and right.link ~= "" then return left.link == right.link and left.count == right.count end
    return left.icon ~= "" and left.icon == right.icon and left.count == right.count
end

local function BagSlotChangedSince(bag, slot, signature)
    return not SameBagSlotSignature(signature, BagSlotSignature(bag, slot))
end

local function IsBagItemAllowedInBankType(item, bankType)
    if bankType == nil or not (C_Bank and type(C_Bank.IsItemAllowedInBankType) == "function") then return nil end
    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return nil end
    local location = ItemLocationFromBagSlot(bag, slot)
    if not location then return nil end
    local ok, allowed = pcall(C_Bank.IsItemAllowedInBankType, bankType, location)
    if ok and allowed == true then return true end
    if ok and allowed == false then return false end
    return nil
end

local function WaitForUnlockedBagSlot(bag, slot, attempts, callback)
    if attempts <= 0 or not BankMoveSlotLocked(bag, slot) then
        callback()
        return
    end
    AfterDelay(0.10, function() WaitForUnlockedBagSlot(bag, slot, attempts - 1, callback) end)
end

local function WaitForBagSlotChange(bag, slot, signature, attempts, interval, onChanged, onUnchanged)
    if BagSlotChangedSince(bag, slot, signature) then
        if type(onChanged) == "function" then onChanged() end
        return
    end

    attempts = tonumber(attempts or 0) or 0
    if attempts <= 0 then
        if type(onUnchanged) == "function" then onUnchanged() end
        return
    end

    AfterDelay(interval or 0.12, function()
        WaitForBagSlotChange(bag, slot, signature, attempts - 1, interval, onChanged, onUnchanged)
    end)
end

local WAR_MOVE_POLL_INTERVAL = 0.08
local WAR_MOVE_STABLE_DELAY = 0.90

local function WarbandRejectedAfter(rejectionToken)
    return (tonumber(bankState.lastWarbandRejectionAt or 0) or 0) > (tonumber(rejectionToken or 0) or 0)
end

local function WaitForWarbandMoveResult(bag, slot, signature, rejectionToken, attempts, onChanged, onRejected, onUnchanged)
    if BagSlotChangedSince(bag, slot, signature) then
        -- Warband Bank moves can briefly look successful and then roll back.
        -- Treat the move as complete only after the source slot stays changed briefly.
        AfterDelay(WAR_MOVE_STABLE_DELAY, function()
            if BagSlotChangedSince(bag, slot, signature) then
                if type(onChanged) == "function" then onChanged() end
            elseif WarbandRejectedAfter(rejectionToken) then
                if type(onRejected) == "function" then onRejected() end
            elseif type(onUnchanged) == "function" then
                onUnchanged()
            end
        end)
        return
    end
    if WarbandRejectedAfter(rejectionToken) then
        if type(onRejected) == "function" then onRejected() end
        return
    end

    attempts = tonumber(attempts or 0) or 0
    if attempts <= 0 then
        if type(onUnchanged) == "function" then onUnchanged() end
        return
    end

    AfterDelay(WAR_MOVE_POLL_INTERVAL, function()
        WaitForWarbandMoveResult(bag, slot, signature, rejectionToken, attempts - 1, onChanged, onRejected, onUnchanged)
    end)
end

local function MoveSlotToEmptyBankSource(sourceBag, sourceSlot, targetSource)
    if not ((C_Container and type(C_Container.PickupContainerItem) == "function") or type(PickupContainerItem) == "function") then
        return false, "Blizzard pickup movement API is unavailable."
    end

    if ClearCursor then pcall(ClearCursor) end
    local sourceKind = BankSourceForContainerID(sourceBag)
    local sourceSignature = BagSlotSignature(sourceBag, sourceSlot)
    local targetBag, targetSlot
    if targetSource == "Bags" then
        targetBag, targetSlot = FindEmptyBagSlot()
    else
        targetBag, targetSlot = FindEmptyBankSlotForSource(targetSource)
    end
    local warbandTouch = sourceKind == "Warband Bank" or targetSource == "Warband Bank"
    if targetBag == nil or targetSlot == nil then
        if warbandTouch then
            BankDebugEvent("Warband Bank", "Move blocked: no target slot", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource) .. " sourceSlot=" .. tostring(sourceBag) .. ":" .. tostring(sourceSlot))
        end
        return false, "No open " .. tostring(targetSource or "bank") .. " slot was found."
    end
    if BankMoveSlotLocked(sourceBag, sourceSlot) then return false, "Selected item is locked." end

    if warbandTouch then
        BankDebugEvent("Warband Bank", "Move start", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource) .. " from=" .. tostring(sourceBag) .. ":" .. tostring(sourceSlot) .. " to=" .. tostring(targetBag) .. ":" .. tostring(targetSlot) .. " before=" .. FormatSlotSignature(sourceSignature))
    end

    if not PickupBankMoveSlot(sourceBag, sourceSlot) or not CursorStillHasItem() then
        if warbandTouch then
            BankDebugEvent("Warband Bank", "Move failed: pickup", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource) .. " cursor=" .. tostring(CursorStillHasItem()))
        end
        if ClearCursor then pcall(ClearCursor) end
        return false, "Could not pick up selected item."
    end
    if not PickupBankMoveSlot(targetBag, targetSlot) then
        if warbandTouch then
            BankDebugEvent("Warband Bank", "Move failed: place", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource) .. " cursor=" .. tostring(CursorStillHasItem()))
        end
        if ClearCursor then pcall(ClearCursor) end
        return false, "Could not place selected item into " .. tostring(targetSource or "bank") .. "."
    end
    if CursorStillHasItem() then
        if warbandTouch then
            BankDebugEvent("Warband Bank", "Move failed: cursor still held", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource))
        end
        if ClearCursor then pcall(ClearCursor) end
        return false, "Blizzard did not accept the selected item into " .. tostring(targetSource or "bank") .. "."
    end
    if warbandTouch then
        AfterDelay(0.80, function()
            local changed = BagSlotChangedSince(sourceBag, sourceSlot, sourceSignature)
            BankDebugEvent("Warband Bank", "Move verify", "source=" .. tostring(sourceKind) .. " target=" .. tostring(targetSource) .. " changed=" .. tostring(changed) .. " after=" .. FormatSlotSignature(BagSlotSignature(sourceBag, sourceSlot)))
        end)
    end
    return true, "Moved selected stack to " .. tostring(targetSource or "bank") .. "."
end

local function DepositBagStackToSource(item, targetSource)
    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return false, "No bag slot was found for the selected item." end
    if BankMoveSlotLocked(bag, slot) then return false, "Selected item is locked." end

    local ok, message = MoveSlotToEmptyBankSource(bag, slot, targetSource)
    if ok then return true, message end

    if targetSource == "Personal Bank" and UseBankMoveSlot(bag, slot) then
        return true, "Moved selected stack to Personal Bank."
    end
    return false, message
end

local function DepositBagStackToPersonalBankOnly(item)
    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return false, "No bag slot was found for the selected item." end
    if BankMoveSlotLocked(bag, slot) then return false, "Selected item is locked." end
    return MoveSlotToEmptyBankSource(bag, slot, "Personal Bank")
end

function CCACHE_GetBankTransferPreview(item)
    local result = {
        enabled = false,
        buttonText = "Transfer",
        status = "Select a Personal or Warband Bank item to move between banks.",
        reason = nil,
    }

    if not CCACHE_IsBankOpen() then
        result.status = "Open a bank before moving items between banks."
        result.reason = result.status
        return result
    end
    if InCombatLockdown and InCombatLockdown() then
        result.status = "Bank-to-bank movement is blocked in combat."
        result.reason = result.status
        return result
    end
    if type(item) ~= "table" then return result end

    local source = BankMoveSource(item)
    if source ~= "Personal Bank" and source ~= "Warband Bank" then
        result.status = "Selected source cannot move directly between banks."
        result.reason = result.status
        return result
    end

    local protectedReason = BankMoveProtectedReason(item)
    if protectedReason then
        result.status = protectedReason
        result.reason = protectedReason
        return result
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then
        result.status = "Selected item has no safe bank slot to move."
        result.reason = result.status
        return result
    end
    if BankMoveSlotLocked(bag, slot) then
        result.status = "Selected item is locked. Try again after the item finishes moving."
        result.reason = result.status
        return result
    end

    local target = source == "Personal Bank" and "Warband Bank" or "Personal Bank"
    local targetBag, targetSlot = FindEmptyBankSlotForSource(target)
    if targetBag == nil or targetSlot == nil then
        result.status = "No open " .. target .. " slot was found."
        result.reason = result.status
        return result
    end

    result.enabled = true
    result.targetSource = target
    result.status = "Click once to move selected stack to " .. target .. "."
    result.success = "Moved selected stack to " .. target .. "."
    return result
end

function CCACHE_TransferBankItem(item)
    local preview = CCACHE_GetBankTransferPreview and CCACHE_GetBankTransferPreview(item) or nil
    if not preview or preview.enabled ~= true then
        return false, preview and (preview.reason or preview.status) or "Selected item cannot move between banks."
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return false, "Selected item has no safe bank slot to move." end
    local ok, message = MoveSlotToEmptyBankSource(bag, slot, preview.targetSource)
    return ok, ok and (preview.success or message) or message
end

local function FirstBankTransferSource(item)
    if type(item) ~= "table" then return nil end
    local locations = type(item.groupLocations) == "table" and item.groupLocations or nil
    if locations and #locations > 0 then
        for _, location in ipairs(locations) do
            local source = FirstBankTransferSource(location)
            if source then return source end
        end
        return nil
    end

    local source = BankMoveSource(item)
    if source == "Personal Bank" or source == "Warband Bank" then return source end
    return nil
end

local function AddExpandedBankTransferItem(queue, seen, item, requiredSource)
    if type(item) ~= "table" then return 0, 0 end
    local moved, skipped = 0, 0
    local locations = type(item.groupLocations) == "table" and item.groupLocations or nil
    if locations and #locations > 0 then
        for _, location in ipairs(locations) do
            local add, skip = AddExpandedBankTransferItem(queue, seen, location, requiredSource)
            moved = moved + add
            skipped = skipped + skip
        end
        return moved, skipped
    end

    local source = BankMoveSource(item)
    if source ~= "Personal Bank" and source ~= "Warband Bank" then return 0, 0 end
    if requiredSource and source ~= requiredSource then return 0, 1 end
    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return 0, 0 end
    local key = source .. ":" .. tostring(bag) .. ":" .. tostring(slot)
    if seen[key] then return 0, 0 end
    seen[key] = true
    local preview = CCACHE_GetBankTransferPreview and CCACHE_GetBankTransferPreview(item) or nil
    if preview and preview.enabled == true then
        queue[#queue + 1] = item
        moved = 1
    end
    return moved, skipped
end

local function FinishBankTransferQueue(moved, skipped)
    if CCACHE_Print then
        CCACHE_Print("Moved " .. tostring(moved or 0) .. " bank stack(s) between banks." .. ((skipped or 0) > 0 and (" Skipped " .. tostring(skipped) .. ".") or ""))
    end
    RequestBankPanelRefresh(true, 0.20)
end

local function WarbandMoveDelayForItem(item, fallback)
    local source = BankMoveSource(item)
    if source == "Warband Bank" then return 0.12 end
    local preview = CCACHE_GetBankTransferPreview and CCACHE_GetBankTransferPreview(item) or nil
    if preview and preview.targetSource == "Warband Bank" then return 0.12 end
    return fallback or 0.16
end

local function CompleteAsyncWarbandMove(sourceBag, sourceSlot, sourceSignature, rejectionToken, details, successMessage, callback)
    WaitForWarbandMoveResult(sourceBag, sourceSlot, sourceSignature, rejectionToken, 22, function()
        if type(callback) == "function" then callback(true, successMessage) end
    end, function()
        BankDebugEvent("Warband Bank", "Move rejected", tostring(details or ""))
        if type(callback) == "function" then callback(false, "Warband Bank rejected the item move.") end
    end, function()
        BankDebugEvent("Warband Bank", "Move rolled back", tostring(details or ""))
        if type(callback) == "function" then callback(false, "Warband Bank did not complete the item move.") end
    end)
end

local function TransferBankItemAsync(item, callback)
    local preview = CCACHE_GetBankTransferPreview and CCACHE_GetBankTransferPreview(item) or nil
    if not preview or preview.enabled ~= true then
        if type(callback) == "function" then callback(false, preview and (preview.reason or preview.status) or "Selected item cannot move between banks.") end
        return
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then
        if type(callback) == "function" then callback(false, "Selected item has no safe bank slot to move.") end
        return
    end

    local source = BankMoveSource(item)
    local target = preview.targetSource
    local warbandTouch = source == "Warband Bank" or target == "Warband Bank"
    local sourceSignature = warbandTouch and BagSlotSignature(bag, slot) or nil
    local rejectionToken = tonumber(bankState.lastWarbandRejectionAt or 0) or 0
    local ok, message = MoveSlotToEmptyBankSource(bag, slot, target)
    if not ok or not warbandTouch then
        if type(callback) == "function" then callback(ok == true, ok and (preview.success or message) or message) end
        return
    end

    CompleteAsyncWarbandMove(bag, slot, sourceSignature, rejectionToken, "source=" .. tostring(source) .. " target=" .. tostring(target) .. " from=" .. tostring(bag) .. ":" .. tostring(slot), preview.success or message or "Moved selected stack.", callback)
end

local function RunBankTransferQueue(queue, index, moved, skipped, limit)
    if not CCACHE_IsBankOpen() then FinishBankTransferQueue(moved, (skipped or 0) + math.max(0, #queue - index + 1)); return end
    if InCombatLockdown and InCombatLockdown() then FinishBankTransferQueue(moved, (skipped or 0) + math.max(0, #queue - index + 1)); return end
    if index > #queue or index > limit then FinishBankTransferQueue(moved, skipped); return end

    local item = queue[index]
    TransferBankItemAsync(item, function(ok)
        if ok then moved = (moved or 0) + 1 else skipped = (skipped or 0) + 1 end

        local delay = WarbandMoveDelayForItem(item, 0.16)
        if C_Timer and C_Timer.After then
            C_Timer.After(delay, function() RunBankTransferQueue(queue, index + 1, moved, skipped, limit) end)
        else
            RunBankTransferQueue(queue, index + 1, moved, skipped, limit)
        end
    end)
end

function CCACHE_TransferBankItems(items)
    if type(items) ~= "table" or #items <= 0 then return false, "Select one or more Personal/Warband Bank items first." end
    if not CCACHE_IsBankOpen() then return false, "Open a bank before moving items between banks." end
    if InCombatLockdown and InCombatLockdown() then return false, "Bank-to-bank movement is blocked in combat." end

    local transferSource
    for _, item in ipairs(items) do
        transferSource = FirstBankTransferSource(item)
        if transferSource then break end
    end
    if not transferSource then return false, "No selected bank item can move between banks." end

    local queue, seen, skippedMixed = {}, {}, 0
    for _, item in ipairs(items) do
        local _, skipped = AddExpandedBankTransferItem(queue, seen, item, transferSource)
        skippedMixed = skippedMixed + (skipped or 0)
    end
    if #queue <= 0 then return false, "No selected bank item can move between banks." end

    local limit = math.min(#queue, 40)
    RunBankTransferQueue(queue, 1, 0, (#queue > limit and (#queue - limit) or 0) + skippedMixed, limit)
    local target = transferSource == "Personal Bank" and "Warband Bank" or "Personal Bank"
    local skippedText = skippedMixed > 0 and (" Skipped " .. tostring(skippedMixed) .. " opposite-bank selection(s).") or ""
    return true, "Moving " .. tostring(limit) .. " " .. transferSource .. " stack(s) to " .. target .. "." .. skippedText
end


function CCACHE_GetBankMovePreview(item)
    local result = {
        enabled = false,
        buttonText = "Move Selected",
        status = "Select one item from the bank grid below.",
        reason = nil,
    }

    if not CCACHE_IsBankOpen() then
        result.status = "Open a bank before moving items."
        result.reason = result.status
        return result
    end
    if InCombatLockdown and InCombatLockdown() then
        result.status = "Blocked in combat."
        result.reason = result.status
        return result
    end
    if type(item) ~= "table" then return result end

    local source = BankMoveSource(item)

    local protectedReason = BankMoveProtectedReason(item)
    if protectedReason then
        result.status = protectedReason
        result.reason = protectedReason
        return result
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then
        result.status = "Selected item has no safe bag/bank slot to move."
        result.reason = result.status
        return result
    end
    if BankMoveSlotLocked(bag, slot) then
        result.status = "Selected item is locked. Try again after the item finishes moving."
        result.reason = result.status
        return result
    end
    if not ((C_Container and type(C_Container.UseContainerItem) == "function") or type(UseContainerItem) == "function") then
        result.status = "Blizzard item movement API is unavailable."
        result.reason = result.status
        return result
    end

    result.enabled = true
    if source == "Bags" then
        result.buttonText = "Deposit Stack"
        result.status = "Click once to deposit the selected bag stack using Blizzard bank behavior."
        result.success = "Deposited selected stack."
    elseif source == "Personal Bank" or source == "Reagent Bank" or source == "Warband Bank" then
        result.buttonText = "Withdraw Stack"
        result.status = "Click once to withdraw the selected bank stack to bags."
        result.success = "Withdrew selected stack."
    else
        result.enabled = false
        result.status = "Selected source is not movable in this build."
        result.reason = result.status
    end
    return result
end

function CCACHE_MoveBankItem(item)
    local preview = CCACHE_GetBankMovePreview and CCACHE_GetBankMovePreview(item) or nil
    if not preview or preview.enabled ~= true then
        return false, preview and (preview.reason or preview.status) or "Selected item cannot be moved."
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return false, "Selected item has no safe bag/bank slot to move." end
    local source = BankMoveSource(item)
    local ok, message
    if source == "Warband Bank" then
        ok, message = MoveSlotToEmptyBankSource(bag, slot, "Bags")
    else
        ok = UseBankMoveSlot(bag, slot)
        message = ok and (preview.success or "Moved selected stack.") or "Blizzard did not move the selected stack."
    end
    if not ok then return false, message or "Blizzard did not move the selected stack." end
    if source == "Personal Bank" or source == "Reagent Bank" or source == "Warband Bank" then MarkHiddenWithdrawnBankItem(item) end
    return true, preview.success or message or "Moved selected stack."
end

local function AddExpandedBankMoveItem(queue, seen, item)
    if type(item) ~= "table" then return 0 end
    local moved = 0
    local locations = type(item.groupLocations) == "table" and item.groupLocations or nil
    if locations and #locations > 0 then
        for _, location in ipairs(locations) do
            moved = moved + AddExpandedBankMoveItem(queue, seen, location)
        end
        return moved
    end

    local source = BankMoveSource(item)
    if source ~= "Personal Bank" and source ~= "Reagent Bank" and source ~= "Warband Bank" then return 0 end
    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then return 0 end
    local key = source .. ":" .. tostring(bag) .. ":" .. tostring(slot)
    if seen[key] then return 0 end
    seen[key] = true
    local preview = CCACHE_GetBankMovePreview and CCACHE_GetBankMovePreview(item) or nil
    if preview and preview.enabled == true then
        queue[#queue + 1] = item
        moved = 1
    end
    return moved
end

local function FinishBankMoveQueue(moved, skipped)
    if CCACHE_Print then
        CCACHE_Print("Withdrew " .. tostring(moved or 0) .. " bank stack(s)." .. ((skipped or 0) > 0 and (" Skipped " .. tostring(skipped) .. ".") or ""))
    end
    RequestBankPanelRefresh(true, 0.20)
end

local function MoveBankItemAsync(item, callback)
    local preview = CCACHE_GetBankMovePreview and CCACHE_GetBankMovePreview(item) or nil
    if not preview or preview.enabled ~= true then
        if type(callback) == "function" then callback(false, preview and (preview.reason or preview.status) or "Selected item cannot be moved.") end
        return
    end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then
        if type(callback) == "function" then callback(false, "Selected item has no safe bag/bank slot to move.") end
        return
    end

    local source = BankMoveSource(item)
    if source ~= "Warband Bank" then
        local ok = CCACHE_MoveBankItem and CCACHE_MoveBankItem(item) == true
        if type(callback) == "function" then callback(ok, ok and (preview.success or "Moved selected stack.") or "Blizzard did not move the selected stack.") end
        return
    end

    local sourceSignature = BagSlotSignature(bag, slot)
    local rejectionToken = tonumber(bankState.lastWarbandRejectionAt or 0) or 0
    local ok, message = MoveSlotToEmptyBankSource(bag, slot, "Bags")
    if not ok then
        if type(callback) == "function" then callback(false, message or "Blizzard did not move the selected stack.") end
        return
    end

    CompleteAsyncWarbandMove(bag, slot, sourceSignature, rejectionToken, "source=Warband Bank target=Bags from=" .. tostring(bag) .. ":" .. tostring(slot), preview.success or message or "Withdrew selected stack.", function(success, asyncMessage)
        if success then MarkHiddenWithdrawnBankItem(item) end
        if type(callback) == "function" then callback(success, asyncMessage) end
    end)
end

local function RunBankMoveQueue(queue, index, moved, skipped, limit)
    if not CCACHE_IsBankOpen() then FinishBankMoveQueue(moved, (skipped or 0) + math.max(0, #queue - index + 1)); return end
    if InCombatLockdown and InCombatLockdown() then FinishBankMoveQueue(moved, (skipped or 0) + math.max(0, #queue - index + 1)); return end
    if index > #queue or index > limit then FinishBankMoveQueue(moved, skipped); return end

    local item = queue[index]
    MoveBankItemAsync(item, function(ok)
        if ok then moved = (moved or 0) + 1 else skipped = (skipped or 0) + 1 end

        local delay = BankMoveSource(item) == "Warband Bank" and 0.12 or 0.12
        if C_Timer and C_Timer.After then
            C_Timer.After(delay, function() RunBankMoveQueue(queue, index + 1, moved, skipped, limit) end)
        else
            RunBankMoveQueue(queue, index + 1, moved, skipped, limit)
        end
    end)
end

function CCACHE_MoveBankItems(items)
    if type(items) ~= "table" or #items <= 0 then return false, "Select one or more Bank items first." end
    if not CCACHE_IsBankOpen() then return false, "Open a bank before withdrawing items." end
    if InCombatLockdown and InCombatLockdown() then return false, "Bank withdrawals are blocked in combat." end

    local queue, seen = {}, {}
    for _, item in ipairs(items) do AddExpandedBankMoveItem(queue, seen, item) end
    if #queue <= 0 then return false, "No selected Bank item can be withdrawn." end

    local limit = math.min(#queue, 60)
    RunBankMoveQueue(queue, 1, 0, #queue > limit and (#queue - limit) or 0, limit)
    return true, "Withdrawing " .. tostring(limit) .. " bank stack(s)."
end


local function BankWorkflowItemLabel(item)
    if type(item) ~= "table" then return "item" end
    return tostring(item.link or item.name or "item")
end

local function BankWorkflowRoute(item)
    if type(item) ~= "table" or type(CCACHE_GetRecommendedRoute) ~= "function" then return nil end
    local ok, route = pcall(CCACHE_GetRecommendedRoute, item)
    if ok then return route end
    return nil
end

local function BankWorkflowCanMove(item)
    local preview = CCACHE_GetBankMovePreview and CCACHE_GetBankMovePreview(item) or nil
    return preview and preview.enabled == true
end

local function BankWorkflowDepositCandidate(item)
    if BankMoveSource(item) ~= "Bags" then return false end
    if BankMoveProtectedReason(item) then return false end
    if BankWorkflowRoute(item) ~= "BANK" then return false end
    return BankWorkflowCanMove(item)
end

local function BuildBankRouteBagCandidates()
    local bagItems, counts = {}, {}
    AddBagItems(bagItems, counts)
    local candidates = {}
    for _, item in ipairs(bagItems) do
        if BankWorkflowDepositCandidate(item) then candidates[#candidates + 1] = item end
    end
    return candidates
end

ItemLocationFromBagSlot = function(bag, slot)
    if ItemLocation and type(ItemLocation.CreateFromBagAndSlot) == "function" then
        local ok, location = pcall(ItemLocation.CreateFromBagAndSlot, bag, slot)
        if ok and location then return location end
    end
    if C_Item and C_Item.ItemLocation and type(C_Item.ItemLocation.CreateFromBagAndSlot) == "function" then
        local ok, location = pcall(C_Item.ItemLocation.CreateFromBagAndSlot, bag, slot)
        if ok and location then return location end
    end
    return nil
end

local function WarbandRejectKey(item)
    if type(item) ~= "table" then return nil end
    local itemID = tonumber(item.itemID or 0) or 0
    if itemID > 0 then return "id:" .. tostring(itemID) end
    if item.link then return "link:" .. tostring(item.link) end
    return nil
end

local function IsKnownWarbandRejected(item)
    local key = WarbandRejectKey(item)
    return key ~= nil and type(bankState.warbandRejectedKeys) == "table" and bankState.warbandRejectedKeys[key] == true
end

local function MarkKnownWarbandRejected(item)
    local key = WarbandRejectKey(item)
    if not key then return end
    if type(bankState.warbandRejectedKeys) ~= "table" then bankState.warbandRejectedKeys = {} end
    bankState.warbandRejectedKeys[key] = true
end

local function DepositBagItemPreferWarband(item)
    if type(item) ~= "table" then return false, "No BANK-routed bag item is ready to deposit.", nil end
    if BankMoveSource(item) ~= "Bags" then return false, "Auto BANK deposit only moves items from bags.", nil end
    if BankMoveProtectedReason(item) then return false, BankMoveProtectedReason(item), nil end

    local exactWarbandOK = false
    local exactWarbandMessage = nil
    local bankType = BankTypeByNames({ "Account", "Warband" })
    local warbandAllowed = IsBagItemAllowedInBankType(item, bankType)
    if warbandAllowed ~= false then
        SuppressWarbandRejectionErrors(1.25)
        exactWarbandOK, exactWarbandMessage = DepositBagStackToSource(item, "Warband Bank")
        if exactWarbandOK then
            return true, "Deposited " .. BankWorkflowItemLabel(item) .. " into Warband Bank.", "warband"
        end

        -- Avoid repeated speculative Warband API attempts here; exact-slot movement already made the Warband try.
    else
        exactWarbandMessage = "Warband Bank cannot accept this item."
    end

    local personalOK, personalMessage = DepositBagStackToPersonalBankOnly(item)
    if personalOK then
        return true, "Deposited " .. BankWorkflowItemLabel(item) .. " into Personal Bank.", "personal"
    end
    return false, personalMessage or exactWarbandMessage or "Could not deposit BANK-routed bag item.", nil
end

local BANK_DEPOSIT_VERIFY_ATTEMPTS = 10
local BANK_DEPOSIT_VERIFY_INTERVAL = 0.10
local BANK_DEPOSIT_FALLBACK_DELAY = 0.06

local function DepositBagItemPreferWarbandAsync(item, callback)
    if type(callback) ~= "function" then return end
    if type(item) ~= "table" then callback(false, "No BANK-routed bag item is ready to deposit.", nil); return end
    if BankMoveSource(item) ~= "Bags" then callback(false, "Auto BANK deposit only moves items from bags.", nil); return end
    local protectedReason = BankMoveProtectedReason(item)
    if protectedReason then callback(false, protectedReason, nil); return end

    local bag, slot = BankMoveBagSlot(item)
    if bag == nil or slot == nil then callback(false, "No bag slot was found for the selected item.", nil); return end
    local startingSignature = BagSlotSignature(bag, slot)
    if not startingSignature then callback(false, "Selected bag slot no longer contains the BANK-routed item.", nil); return end

    local label = BankWorkflowItemLabel(item)
    local bankType = BankTypeByNames({ "Account", "Warband" })
    local warbandAllowed = IsBagItemAllowedInBankType(item, bankType)
    if IsKnownWarbandRejected(item) then warbandAllowed = false end
    local finished = false

    local function finish(ok, message, destination)
        if finished then return end
        finished = true
        callback(ok == true, message, destination)
    end

    local function finishIfMoved(destination, successMessage)
        if BagSlotChangedSince(bag, slot, startingSignature) then
            finish(true, successMessage, destination)
            return true
        end
        return false
    end

    local function waitForDeparture(signature, destination, successMessage, unchanged)
        WaitForBagSlotChange(bag, slot, signature, BANK_DEPOSIT_VERIFY_ATTEMPTS, BANK_DEPOSIT_VERIFY_INTERVAL, function()
            finish(true, successMessage, destination)
        end, unchanged)
    end

    local function tryPersonal(fallbackMessage)
        AfterDelay(BANK_DEPOSIT_FALLBACK_DELAY, function()
            if finishIfMoved("warband", "Deposited " .. label .. " into Warband Bank.") then return end
            WaitForUnlockedBagSlot(bag, slot, 8, function()
                if finishIfMoved("warband", "Deposited " .. label .. " into Warband Bank.") then return end
                local personalSignature = BagSlotSignature(bag, slot)
                if not personalSignature then finish(false, "Selected bag slot no longer contains the BANK-routed item.", nil); return end
                local personalOK, personalMessage = DepositBagStackToPersonalBankOnly(item)
                if not personalOK then
                    finish(false, personalMessage or fallbackMessage or "Could not deposit BANK-routed bag item into Personal Bank.", nil)
                    return
                end
                waitForDeparture(personalSignature, "personal", "Deposited " .. label .. " into Personal Bank.", function()
                    finish(false, personalMessage or fallbackMessage or "Personal Bank did not accept the BANK-routed bag item.", nil)
                end)
            end)
        end)
    end

    if warbandAllowed == false then
        tryPersonal("Warband Bank cannot accept this item; Personal Bank fallback did not complete.")
        return
    end

    local rejectionToken = tonumber(bankState.lastWarbandRejectionAt or 0) or 0
    SuppressWarbandRejectionErrors(1.25)
    local warbandOK, warbandMessage = DepositBagStackToSource(item, "Warband Bank")
    if warbandOK then
        WaitForWarbandMoveResult(bag, slot, startingSignature, rejectionToken, 14, function()
            finish(true, "Deposited " .. label .. " into Warband Bank.", "warband")
        end, function()
            MarkKnownWarbandRejected(item)
            tryPersonal(warbandMessage or "Warband Bank did not accept the BANK-routed bag item.")
        end, function()
            MarkKnownWarbandRejected(item)
            tryPersonal(warbandMessage or "Warband Bank did not accept the BANK-routed bag item.")
        end)
        return
    end

    MarkKnownWarbandRejected(item)
    tryPersonal(warbandMessage or "Warband Bank cannot accept the BANK-routed bag item.")
end

local function ResetBankAutoCounters()
    bankState.autoMovedWarband = 0
    bankState.autoMovedPersonal = 0
    bankState.autoSkipped = 0
    bankState.warbandRejectedKeys = {}
end

local function FinishBankAutoDeposit(message)
    bankState.autoRunning = false
    local moved = (bankState.autoMovedWarband or 0) + (bankState.autoMovedPersonal or 0)
    bankState.autoDepositStatus = message or ("Auto BANK deposit complete: " .. tostring(moved) .. " moved, " .. tostring(bankState.autoSkipped or 0) .. " skipped.")
    bankState.autoStatus = bankState.autoLedgerStatus .. "  " .. bankState.autoDepositStatus
    if CCACHE_Print then CCACHE_Print(bankState.autoStatus) end
    RequestBankPanelRefresh(true, 0.20)
end

local function RunBankAutoDepositQueue(queue, index, limit)
    if not CCACHE_IsBankOpen() then FinishBankAutoDeposit("Auto BANK deposit stopped: bank closed."); return end
    if InCombatLockdown and InCombatLockdown() then FinishBankAutoDeposit("Auto BANK deposit blocked in combat."); return end
    if index > #queue then FinishBankAutoDeposit(nil); return end
    if index > limit then FinishBankAutoDeposit("Auto BANK deposit stopped after " .. tostring(limit) .. " stacks to avoid an unsafe loop. Reopen the bank to continue."); return end

    local item = queue[index]
    DepositBagItemPreferWarbandAsync(item, function(ok, message, destination)
        if ok and destination == "warband" then
            bankState.autoMovedWarband = (bankState.autoMovedWarband or 0) + 1
        elseif ok and destination == "personal" then
            bankState.autoMovedPersonal = (bankState.autoMovedPersonal or 0) + 1
        else
            bankState.autoSkipped = (bankState.autoSkipped or 0) + 1
        end

        local nextDelay = ok and destination == "warband" and 0.12 or 0.10
        AfterDelay(nextDelay, function() RunBankAutoDepositQueue(queue, index + 1, limit) end)
    end)
end

local function RunBankAutoDeposit()
    local candidates = BuildBankRouteBagCandidates()
    if #candidates <= 0 then
        bankState.autoDepositStatus = "Auto BANK deposit: no BANK-routed bag stacks found."
        bankState.autoStatus = bankState.autoLedgerStatus .. "  " .. bankState.autoDepositStatus
        bankState.autoRunning = false
        RequestBankPanelRefresh(true, 0.20)
        return
    end

    bankState.autoRunning = true
    bankState.autoDepositStatus = "Auto BANK deposit running: " .. tostring(#candidates) .. " BANK-routed bag stack(s) found."
    RequestBankPanelRefresh(true, 0.20)
    RunBankAutoDepositQueue(candidates, 1, 60)
end


function CCACHE_RunBankRouteDepositNow(reason)
    if not CCACHE_IsBankOpen() then return false, "Open a bank first." end
    if InCombatLockdown and InCombatLockdown() then
        bankState.autoDepositStatus = "Auto BANK deposit blocked in combat."
        bankState.autoStatus = tostring(bankState.autoLedgerStatus or "Auto Ledger unchanged.") .. "  " .. bankState.autoDepositStatus
        return false, bankState.autoDepositStatus
    end
    if bankState.autoRunning == true then
        return false, "Auto BANK deposit is already running."
    end

    ResetBankAutoCounters()
    bankState.autoDepositStatus = "Auto BANK deposit queued" .. (reason and (": " .. tostring(reason)) or ".")
    bankState.autoStatus = tostring(bankState.autoLedgerStatus or "Auto Ledger unchanged.") .. "  " .. bankState.autoDepositStatus

    local function runDeposit()
        if not CCACHE_IsBankOpen() then return end
        if InCombatLockdown and InCombatLockdown() then
            bankState.autoDepositStatus = "Auto BANK deposit blocked in combat."
            bankState.autoStatus = tostring(bankState.autoLedgerStatus or "Auto Ledger unchanged.") .. "  " .. bankState.autoDepositStatus
            return
        end
        if bankState.autoRunning ~= true then RunBankAutoDeposit() end
    end

    if C_Timer and C_Timer.After then C_Timer.After(0.08, runDeposit) else runDeposit() end
    return true, bankState.autoDepositStatus
end

function CCACHE_RunBankOpenAutomation()
    if not CCACHE_IsBankOpen() then return false, "Open a bank first." end
    if InCombatLockdown and InCombatLockdown() then
        bankState.autoStatus = "Automatic banking blocked in combat."
        return false, bankState.autoStatus
    end
    if bankState.autoVisitID == bankState.visitID then
        return false, "Automatic banking already ran for this bank visit."
    end

    bankState.autoVisitID = bankState.visitID
    ResetBankAutoCounters()
    bankState.autoStatus = "Automatic banking running."

    local target = CCACHE_GetLedgerTargetCopper and CCACHE_GetLedgerTargetCopper() or nil
    if target then
        local ok, message = false, "Ledger did not run."
        if CCACHE_BalanceLedger then ok, message = CCACHE_BalanceLedger() end
        bankState.autoLedgerStatus = "Auto Ledger: " .. tostring(message or (ok and "balanced." or "not ready."))
    else
        bankState.autoLedgerStatus = "Auto Ledger: no target set."
    end

    RunBankAutoDeposit()
    return true, bankState.autoStatus
end

function CCACHE_GetBankAutomationStatus()
    return {
        running = bankState.autoRunning == true,
        status = bankState.autoStatus,
        ledgerStatus = bankState.autoLedgerStatus,
        depositStatus = bankState.autoDepositStatus,
        warbandMoved = bankState.autoMovedWarband or 0,
        personalMoved = bankState.autoMovedPersonal or 0,
        skipped = bankState.autoSkipped or 0,
        visitID = bankState.visitID or 0,
    }
end

function CCACHE_GetBankWorkflowPreview()
    local result = {
        depositEnabled = false,
        depositText = "Deposit Next BANK Item",
        depositStatus = "No BANK-routed bag item is ready to deposit.",
        bankRouteCount = 0,
    }

    if not CCACHE_IsBankOpen() then
        result.depositStatus = "Open a bank before using Bank Workflow."
        return result
    end
    if InCombatLockdown and InCombatLockdown() then
        result.depositStatus = "Blocked in combat."
        return result
    end

    local items = BuildBankRouteBagCandidates()
    local deposit = items[1]
    local depositCount = #items
    result.bankRouteCount = depositCount or 0

    if deposit then
        result.depositEnabled = true
        result.depositItem = deposit
        result.depositStatus = "Ready: " .. BankWorkflowItemLabel(deposit) .. " x" .. tostring(deposit.count or 1) .. " is routed BANK and will auto-deposit on bank open."
    elseif depositCount and depositCount > 0 then
        result.depositStatus = "BANK-routed items were found, but none has a safe movable bag slot yet."
    end

    return result
end

function CCACHE_DepositNextBankRoutedItem()
    local preview = CCACHE_GetBankWorkflowPreview and CCACHE_GetBankWorkflowPreview() or nil
    if not preview or preview.depositEnabled ~= true or type(preview.depositItem) ~= "table" then
        return false, preview and preview.depositStatus or "No BANK-routed bag item is ready to deposit."
    end
    local ok, message = DepositBagItemPreferWarband(preview.depositItem)
    return ok, message
end

function CCACHE_GetUnifiedBankItems()
    if not CCACHE_IsBankOpen() then
        return { isOpen = false, items = {}, count = 0, sourceCounts = {}, personalItems = {}, warbandItems = {} }
    end

    local personalItems, personalCounts = {}, {}
    local warbandItems, warbandCounts = {}, {}
    AddPersonalBankItems(personalItems, personalCounts)
    AddReagentBankItems(personalItems, personalCounts)
    AddWarbandBankItems(warbandItems, warbandCounts)
    local personalStackCount = #personalItems
    local warbandStackCount = #warbandItems
    personalItems = FilterBankItemsBySource(MergeBankItems(personalItems), { ["Personal Bank"] = true, ["Reagent Bank"] = true })
    warbandItems = FilterBankItemsBySource(MergeBankItems(warbandItems), { ["Warband Bank"] = true })
    SortBankItems(personalItems)
    SortBankItems(warbandItems)

    local items, sourceCounts = {}, {}
    for _, item in ipairs(personalItems) do items[#items + 1] = item end
    for _, item in ipairs(warbandItems) do items[#items + 1] = item end
    sourceCounts["Personal Bank"] = personalCounts["Personal Bank"] or 0
    sourceCounts["Reagent Bank"] = personalCounts["Reagent Bank"] or 0
    sourceCounts["Warband Bank"] = warbandCounts["Warband Bank"] or 0

    return {
        isOpen = true,
        items = items,
        count = #items,
        sourceCounts = sourceCounts,
        sourceOrder = { "Personal Bank", "Warband Bank" },
        personalItems = personalItems,
        warbandItems = warbandItems,
        personalCount = #personalItems,
        warbandCount = #warbandItems,
        personalStackCount = personalStackCount,
        warbandStackCount = warbandStackCount,
    }
end

function CCACHE_GetBankAwareness()
    local open = CCACHE_IsBankOpen()
    return {
        isOpen = open,
        rows = {
            { label = "Personal Bank", data = CountPersonalBank() },
            { label = "Warband Bank", data = CountWarbandBank() },
            { label = "Reagent Bank", data = CountReagentBank() },
        },
        countText = CountText,
    }
end

local function LedgerDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or CCACHE_DB()
    db.ledger = db.ledger or {}
    return db.ledger
end

function CCACHE_ParseLedgerMoneyText(text)
    text = Trim(text):lower():gsub(",", "")
    if text == "" then return nil, "Enter a target such as 30000g." end

    local total = 0
    local matched = false
    for amount, unit in text:gmatch("([%d%.]+)%s*([gsc])") do
        local value = tonumber(amount)
        if value then
            matched = true
            if unit == "g" then total = total + (value * 10000)
            elseif unit == "s" then total = total + (value * 100)
            elseif unit == "c" then total = total + value end
        end
    end

    if not matched then
        local value = tonumber(text)
        if not value then return nil, "Enter a target such as 30000g." end
        total = value * 10000
    end

    total = math.floor(total + 0.5)
    if total < 0 then total = 0 end
    return total
end

function CCACHE_GetLedgerTargetCopper()
    local target = LedgerDB().characterTargetCopper
    target = tonumber(target)
    if target and target > 0 then return math.floor(target) end
    return nil
end

function CCACHE_GetLedgerTargetInputText()
    local target = CCACHE_GetLedgerTargetCopper()
    if not target then return "" end
    local text = MoneyText(target):gsub("|T.-|t", "g")
    return text
end

function CCACHE_SetLedgerTargetFromText(text)
    local target, errorText = CCACHE_ParseLedgerMoneyText(text)
    if not target then return false, errorText end
    LedgerDB().characterTargetCopper = target
    return true
end

local function TryBankBoolean(fnName, bankType, amount)
    if not (C_Bank and type(C_Bank[fnName]) == "function") then return nil end

    local ok, value = pcall(C_Bank[fnName], bankType, amount)
    if ok and type(value) == "boolean" then return value end

    ok, value = pcall(C_Bank[fnName], bankType)
    if ok and type(value) == "boolean" then return value end

    return ok and value ~= false or nil
end

local function BankSupportsMoneyTransfer(bankType)
    local supported = TryBankBoolean("DoesBankTypeSupportMoneyTransfer", bankType)
    if supported == false then return false end
    return true
end

local function CanMoveLedgerMoney(direction, bankType, amount)
    if direction == "deposit" then
        local allowed = TryBankBoolean("CanDepositMoney", bankType, amount)
        return allowed ~= false
    elseif direction == "withdraw" then
        local allowed = TryBankBoolean("CanWithdrawMoney", bankType, amount)
        return allowed ~= false
    end
    return false
end

local function BankMoneyTransferFunctionName(direction)
    if direction == "deposit" then return "DepositMoney" end
    if direction == "withdraw" then return "WithdrawMoney" end
    return nil
end

local function HasBankMoneyTransferFunction(direction)
    local fnName = BankMoneyTransferFunctionName(direction)
    return C_Bank and fnName and type(C_Bank[fnName]) == "function"
end

local function RunBankMoneyTransfer(direction, bankType, amount)
    if not (bankType ~= nil and amount and amount > 0) then return false end
    local fnName = BankMoneyTransferFunctionName(direction)
    if not (C_Bank and fnName and type(C_Bank[fnName]) == "function") then return false end
    local ok = pcall(C_Bank[fnName], bankType, amount)
    return ok == true
end

function CCACHE_MoveWarbandBankMoney(direction, amount)
    amount = math.max(0, math.floor(tonumber(amount or 0) or 0))
    direction = tostring(direction or "")
    if amount <= 0 then return false, "Enter an amount first." end
    if direction ~= "deposit" and direction ~= "withdraw" then return false, "Unknown money movement direction." end
    if not CCACHE_IsBankOpen() then return false, "Open a bank before moving gold." end
    if InCombatLockdown and InCombatLockdown() then return false, "Gold movement is blocked during combat." end

    local bankType = BankTypeByNames({ "Account", "Warband" })
    if bankType == nil then return false, "Warband Bank money transfer API is unavailable." end
    if not HasBankMoneyTransferFunction(direction) then return false, "Blizzard Warband Bank money transfer function is unavailable." end
    if not BankSupportsMoneyTransfer(bankType) then return false, "This bank type does not support money transfer." end

    if direction == "deposit" then
        local current = GetMoney and GetMoney() or 0
        if current < amount then return false, "Not enough character gold to deposit." end
    elseif direction == "withdraw" then
        local summary = CCACHE_GetGoldSummary and CCACHE_GetGoldSummary() or nil
        local hasWarband = summary and summary.hasWarband == true or false
        local warband = summary and tonumber(summary.warband or 0) or 0
        if hasWarband and warband < amount then return false, "Not enough tracked Warband Bank gold to withdraw." end
    end

    if not CanMoveLedgerMoney(direction, bankType, amount) then
        return false, direction == "deposit" and "Blizzard API is not allowing this deposit right now." or "Blizzard API is not allowing this withdrawal right now."
    end
    if not RunBankMoneyTransfer(direction, bankType, amount) then return false, "Gold transfer failed." end

    if CCACHE_RecordGoldSnapshot then CCACHE_RecordGoldSnapshot() end
    if BearMinimum_OrderScout_RefreshGoldTracker then BearMinimum_OrderScout_RefreshGoldTracker() end
    RequestBankPanelRefresh(true, 0.20)
    local verb = direction == "deposit" and "Deposited " or "Withdrew "
    return true, verb .. MoneyText(amount) .. (direction == "deposit" and " into Warband Bank." or " from Warband Bank.")
end

function CCACHE_DepositWarbandBankMoney(amount)
    return CCACHE_MoveWarbandBankMoney("deposit", amount)
end

function CCACHE_WithdrawWarbandBankMoney(amount)
    return CCACHE_MoveWarbandBankMoney("withdraw", amount)
end

function CCACHE_GetLedgerPreview()
    if CCACHE_RecordGoldSnapshot then CCACHE_RecordGoldSnapshot() end

    local current = GetMoney and GetMoney() or 0
    local target = CCACHE_GetLedgerTargetCopper()
    local summary = CCACHE_GetGoldSummary and CCACHE_GetGoldSummary() or nil
    local warband = summary and tonumber(summary.warband or 0) or 0
    local hasWarband = summary and summary.hasWarband == true or false
    local bankType = BankTypeByNames({ "Account", "Warband" })
    local diff = target and (current - target) or nil
    local action, actionColor, amount, direction, balanceEnabled, balanceText, balanceStatus

    balanceText = "Balance Ledger"
    balanceStatus = "Set a target to enable Ledger balancing."

    if not target then
        action = "Set a target to enable Ledger balancing."
        actionColor = "dim"
    elseif math.abs(diff or 0) < 1 then
        action = "Balanced. No deposit or withdrawal needed."
        actionColor = "green"
        amount = 0
        balanceStatus = "Ledger is already balanced."
    elseif diff > 0 then
        amount = diff
        direction = "deposit"
        action = "Ready: deposit " .. MoneyText(amount) .. " into Warband Bank."
        actionColor = "green"
        balanceText = "Deposit " .. MoneyText(amount)
        balanceStatus = "Will auto-deposit " .. MoneyText(amount) .. " into Warband Bank when a bank opens."
    else
        amount = math.abs(diff)
        direction = "withdraw"
        balanceText = "Withdraw " .. MoneyText(amount)
        if hasWarband and warband < amount then
            action = "Ready: withdraw " .. MoneyText(amount) .. " from Warband Bank; available tracked gold is " .. MoneyText(warband) .. "."
            actionColor = "red"
            balanceStatus = "Not enough tracked Warband Bank gold to withdraw the target amount."
        else
            action = "Ready: withdraw " .. MoneyText(amount) .. " from Warband Bank."
            actionColor = "gold"
            balanceStatus = "Will auto-withdraw " .. MoneyText(amount) .. " from Warband Bank when a bank opens."
        end
    end

    if direction and amount and amount > 0 then
        if not CCACHE_IsBankOpen() then
            balanceStatus = "Open a bank to balance the Ledger."
        elseif InCombatLockdown and InCombatLockdown() then
            balanceStatus = "Ledger balancing is blocked during combat."
        elseif bankType == nil then
            balanceStatus = "Warband Bank money transfer API is unavailable."
        elseif not HasBankMoneyTransferFunction(direction) then
            balanceStatus = "Blizzard Warband Bank money transfer function is unavailable."
        elseif not BankSupportsMoneyTransfer(bankType) then
            balanceStatus = "This bank type does not support money transfer."
        elseif direction == "withdraw" and (not hasWarband or warband < amount) then
            balanceStatus = "Not enough tracked Warband Bank gold to withdraw the target amount."
        elseif not CanMoveLedgerMoney(direction, bankType, amount) then
            balanceStatus = direction == "deposit" and "Blizzard API is not allowing this deposit right now." or "Blizzard API is not allowing this withdrawal right now."
        else
            balanceEnabled = true
        end
    end

    return {
        current = current,
        target = target,
        warband = warband,
        hasWarband = hasWarband,
        difference = diff,
        amount = amount,
        direction = direction,
        action = action,
        actionColor = actionColor,
        balanceEnabled = balanceEnabled == true,
        balanceText = balanceText,
        balanceStatus = balanceStatus,
        moneyText = MoneyText,
    }
end

function CCACHE_BalanceLedger()
    local preview = CCACHE_GetLedgerPreview and CCACHE_GetLedgerPreview() or nil
    if type(preview) ~= "table" then return false, "Ledger preview is unavailable." end
    if preview.balanceEnabled ~= true then return false, preview.balanceStatus or "Ledger is not ready to balance." end

    local bankType = BankTypeByNames({ "Account", "Warband" })
    local amount = math.max(0, math.floor(tonumber(preview.amount or 0) or 0))
    local direction = preview.direction

    if not CCACHE_IsBankOpen() then return false, "Open a bank before balancing the Ledger." end
    if InCombatLockdown and InCombatLockdown() then return false, "Ledger balancing is blocked during combat." end
    if not direction or amount <= 0 then return false, "Ledger is already balanced." end
    if bankType == nil then return false, "Warband Bank money transfer API is unavailable." end
    if not HasBankMoneyTransferFunction(direction) then return false, "Blizzard Warband Bank money transfer function is unavailable." end

    if direction == "deposit" then
        local current = GetMoney and GetMoney() or 0
        if current < amount then return false, "Not enough character gold to deposit." end
    elseif direction == "withdraw" then
        if preview.hasWarband == true and tonumber(preview.warband or 0) < amount then
            return false, "Not enough tracked Warband Bank gold to withdraw."
        end
    else
        return false, "Ledger direction is unknown."
    end

    if not CanMoveLedgerMoney(direction, bankType, amount) then
        return false, direction == "deposit" and "Blizzard API is not allowing this deposit right now." or "Blizzard API is not allowing this withdrawal right now."
    end

    if not RunBankMoneyTransfer(direction, bankType, amount) then
        return false, "Ledger transfer failed."
    end

    if CCACHE_RecordGoldSnapshot then CCACHE_RecordGoldSnapshot() end
    if BearMinimum_OrderScout_RefreshGoldTracker then BearMinimum_OrderScout_RefreshGoldTracker() end
    RequestBankPanelRefresh(true, 0.20)
    local verb = direction == "deposit" and "Deposited " or "Withdrew "
    return true, verb .. MoneyText(amount) .. (direction == "deposit" and " into Warband Bank." or " from Warband Bank.")
end

function CCACHE_OnBankEvent(eventName)
    bankState.lastEvent = eventName
    if eventName == "BANKFRAME_OPENED" then
        ClearHiddenWithdrawnBankSlots()
        bankState.bankOpen = true
        bankState.visitID = (bankState.visitID or 0) + 1
        bankState.autoStatus = "Bank opened. Automatic banking will run once this visit."
        bankState.autoLedgerStatus = "Auto Ledger pending."
        bankState.autoDepositStatus = "Auto BANK deposit pending."
        ResetBankAutoCounters()
        if C_Timer and C_Timer.After then
            local visitID = bankState.visitID
            C_Timer.After(0.45, function()
                if bankState.bankOpen == true and bankState.visitID == visitID and CCACHE_RunBankOpenAutomation then
                    CCACHE_RunBankOpenAutomation()
                end
            end)
        elseif CCACHE_RunBankOpenAutomation then
            CCACHE_RunBankOpenAutomation()
        end
    elseif eventName == "BANKFRAME_CLOSED" then
        ClearHiddenWithdrawnBankSlots()
        bankState.bankOpen = false
        bankState.autoRunning = false
        if ClearCursor then pcall(ClearCursor) end
    end
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    local function SafeRegister(eventName)
        if eventFrame.RegisterEvent then pcall(eventFrame.RegisterEvent, eventFrame, eventName) end
    end
    SafeRegister("BANKFRAME_OPENED")
    SafeRegister("BANKFRAME_CLOSED")
    SafeRegister("PLAYERBANKSLOTS_CHANGED")
    SafeRegister("PLAYERREAGENTBANKSLOTS_CHANGED")
    SafeRegister("BAG_UPDATE_DELAYED")
    SafeRegister("PLAYER_MONEY")
    SafeRegister("ACCOUNT_MONEY")
    SafeRegister("BANK_TABS_CHANGED")
    SafeRegister("PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED")
    eventFrame:SetScript("OnEvent", function(_, eventName)
        CCACHE_OnBankEvent(eventName)
        if eventName == "PLAYER_MONEY" or eventName == "ACCOUNT_MONEY" then
            if BearMinimum_OrderScout_RefreshGoldTracker then BearMinimum_OrderScout_RefreshGoldTracker() end
        end
        if eventName == "BANKFRAME_OPENED" or eventName == "BANKFRAME_CLOSED" then
            RequestBankPanelRefresh(true, 0.20, eventName)
        elseif CCACHE_IsBankOpen() and (eventName == "PLAYERBANKSLOTS_CHANGED" or eventName == "PLAYERREAGENTBANKSLOTS_CHANGED" or eventName == "BAG_UPDATE_DELAYED" or eventName == "PLAYER_MONEY" or eventName == "ACCOUNT_MONEY" or eventName == "BANK_TABS_CHANGED" or eventName == "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED") then
            RequestBankPanelRefresh(true, 0.20, eventName)
        end
    end)
end
