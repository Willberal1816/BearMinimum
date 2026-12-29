BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local PanelData = {}
BearMinimum.CraftCache.PanelData = PanelData

local ACTION_LABELS = {
    sell = "SELL",
    disenchant = "DE",
    warband = "BANK",
    keep = "KEEP",
    protect = "KEEP",
}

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

function PanelData.GetActionLabel(action)
    action = tostring(action or "")
    return ACTION_LABELS[action] or action
end

function PanelData.PlayerCanUseDisenchantRoute()
    if type(CCACHE_PlayerHasEnchanting) == "function" then
        local ok, hasEnchanting = pcall(CCACHE_PlayerHasEnchanting)
        return ok and hasEnchanting == true
    end
    return false
end

function PanelData.ItemCanUseDisenchantRoute(item)
    if not PanelData.PlayerCanUseDisenchantRoute() then return false end
    if type(CCACHE_IsItemDisenchantable) == "function" then
        local ok, canDisenchant = pcall(CCACHE_IsItemDisenchantable, item)
        return ok and canDisenchant == true
    end
    return false
end

function PanelData.SelectionCanUseDisenchantRoute(items)
    if type(items) ~= "table" or #items <= 0 then return false end
    for _, item in ipairs(items) do
        if not PanelData.ItemCanUseDisenchantRoute(item) then return false end
    end
    return true
end

function PanelData.IsEquipmentSlotItem(item)
    if type(item) ~= "table" then return false end
    return EQUIP_LOCS[tostring(item.equipLoc or "")] == true
end

local function ReadRuleTooltipText(itemLink)
    if not itemLink or itemLink == "" then return "" end
    if not (C_TooltipInfo and type(C_TooltipInfo.GetHyperlink) == "function") then return "" end

    local ok, data = pcall(C_TooltipInfo.GetHyperlink, itemLink)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return "" end

    local text = {}
    for _, line in ipairs(data.lines) do
        if type(line) == "table" then
            if line.leftText then text[#text + 1] = tostring(line.leftText):lower() end
            if line.rightText then text[#text + 1] = tostring(line.rightText):lower() end
        end
    end
    return table.concat(text, "\n")
end

local function TooltipHasAny(text, ...)
    text = tostring(text or ""):lower()
    for index = 1, select("#", ...) do
        local needle = select(index, ...)
        if needle and text:find(tostring(needle):lower(), 1, true) then return true end
    end
    return false
end

local function ReadDetailedItemLevel(query)
    if C_Item and type(C_Item.GetDetailedItemLevelInfo) == "function" then
        local results = { pcall(C_Item.GetDetailedItemLevelInfo, query) }
        local ok = table.remove(results, 1)
        if ok then
            for _, value in ipairs(results) do
                local level = tonumber(value or 0) or 0
                if level > 0 then return level end
            end
        end
    end

    if type(GetDetailedItemLevelInfo) == "function" then
        local results = { pcall(GetDetailedItemLevelInfo, query) }
        local ok = table.remove(results, 1)
        if ok then
            for _, value in ipairs(results) do
                local level = tonumber(value or 0) or 0
                if level > 0 then return level end
            end
        end
    end
    return nil
end

local function ApplyInstantItemInfo(item, query)
    local reader
    if C_Item and type(C_Item.GetItemInfoInstant) == "function" then
        reader = C_Item.GetItemInfoInstant
    elseif type(GetItemInfoInstant) == "function" then
        reader = GetItemInfoInstant
    end
    if not reader then return end

    local ok, _, className, subclassName, equipLoc, texture, classID, subclassID = pcall(reader, query)
    if not ok then return end
    item.className = item.className or className
    item.subclassName = item.subclassName or subclassName
    if not item.equipLoc or item.equipLoc == "" then item.equipLoc = equipLoc end
    item.texture = item.texture or texture
    item.classID = item.classID or classID
    item.subclassID = item.subclassID or subclassID
end

local function ResolveGearStatus(item, tooltipText)
    if not PanelData.IsEquipmentSlotItem(item) then return nil end

    local status = tostring(item.equipStatus or "")
    if status == "SB" or status == "BOE" or status == "BOP" or status == "WUE" then return status end

    if TooltipHasAny(tooltipText, "warbound until equipped", "warbound on equip", "warbound when equipped") then return "WUE" end
    if TooltipHasAny(tooltipText, "soulbound") then return "SB" end
    if TooltipHasAny(tooltipText, "binds when picked up", "bind on pickup", "binds on pickup") then return "BOP" end
    if TooltipHasAny(tooltipText, "binds when equipped", "bind on equip", "binds on equip") then return "BOE" end

    if item.isBound == true then return "SB" end
    local bindType = tonumber(item.bindType or 0) or 0
    if bindType == (_G.LE_ITEM_BIND_ON_EQUIP or 2) then return "BOE" end
    if bindType == (_G.LE_ITEM_BIND_ON_ACQUIRE or 1) or bindType == (_G.LE_ITEM_BIND_QUEST or 4) then return "BOP" end
    return nil
end

local function BuildRuleDisplayItem(record)
    if type(record) ~= "table" then return record end

    local item = {}
    for key, value in pairs(record) do item[key] = value end

    local itemID = tonumber(item.itemID or 0) or 0
    if itemID <= 0 then return item end

    local query = item.link or itemID
    ApplyInstantItemInfo(item, query)

    local ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent
    ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(C_Item.GetItemInfo, query)
    if (not ok or not itemName) and type(GetItemInfo) == "function" then
        ok, itemName, link, quality, itemLevel, reqLevel, className, subclassName, maxStack, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(GetItemInfo, query)
    end

    if ok and itemName then
        item.name = itemName or item.name
        item.link = item.link or link
        item.quality = item.quality or quality
        if (tonumber(item.itemLevel or 0) or 0) <= 0 then item.itemLevel = itemLevel end
        if (tonumber(item.reqLevel or 0) or 0) <= 0 then item.reqLevel = reqLevel end
        item.className = className or item.className
        item.subclassName = subclassName or item.subclassName
        item.maxStack = item.maxStack or maxStack
        item.equipLoc = (equipLoc and equipLoc ~= "") and equipLoc or item.equipLoc
        item.texture = item.texture or texture
        item.vendorPrice = item.vendorPrice or vendorPrice
        item.classID = classID or item.classID
        item.subclassID = subclassID or item.subclassID
        item.bindType = bindType or item.bindType
        item.expacID = expacID or item.expacID
        item.setID = setID or item.setID
        item.isCraftingReagent = isCraftingReagent == true or tonumber(item.classID or -1) == 7
    elseif C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end

    ApplyInstantItemInfo(item, item.link or query)

    if PanelData.IsEquipmentSlotItem(item) then
        local detailedLevel = ReadDetailedItemLevel(item.link or query)
        if detailedLevel and detailedLevel > 0 then item.itemLevel = detailedLevel end

        item.equipStatus = ResolveGearStatus(item, ReadRuleTooltipText(item.link))
        item.isBound = item.isBound == true or item.equipStatus == "SB"
    else
        item.equipStatus = nil
    end

    if (item.expacID == nil or tonumber(item.expacID or 0) == 0) and C_Item and type(C_Item.GetItemExpansion) == "function" then
        local expansionOK, expansion = pcall(C_Item.GetItemExpansion, item.link or query)
        if expansionOK and expansion ~= nil then item.expacID = expansion end
    end

    item.isGear = PanelData.IsEquipmentSlotItem(item)
    return item
end

function PanelData.BuildManualActionList()
    local list = {}
    local actions = CCACHE_GetItemActions and CCACHE_GetItemActions() or {}
    for _, record in pairs(actions) do
        if type(record) == "table" and record.itemID and record.action then
            if record.action ~= "disenchant" or PanelData.PlayerCanUseDisenchantRoute() then
                list[#list + 1] = BuildRuleDisplayItem(record)
            end
        end
    end
    table.sort(list, function(a, b)
        local aa, ba = tostring(a.action or ""), tostring(b.action or "")
        if aa ~= ba then return aa < ba end
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)
    return list
end

function PanelData.BuildProtectedList()
    local list = {}
    local protected = CCACHE_GetProtectedRules and CCACHE_GetProtectedRules() or {}
    for _, record in pairs(protected) do list[#list + 1] = BuildRuleDisplayItem(record) end
    table.sort(list, function(a, b) return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "") end)
    return list
end

local function GetReagentBagID()
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then return Enum.BagIndex.ReagentBag end
    return 5
end

local function GetBagSlotCount(bagID)
    if not (C_Container and C_Container.GetContainerNumSlots) then return 0, 0 end
    local okSlots, slots = pcall(C_Container.GetContainerNumSlots, bagID)
    slots = okSlots and (tonumber(slots or 0) or 0) or 0
    if slots <= 0 then return 0, 0 end

    local free = 0
    if C_Container.GetContainerNumFreeSlots then
        local okFree, freeSlots = pcall(C_Container.GetContainerNumFreeSlots, bagID)
        if okFree then free = tonumber(freeSlots or 0) or 0 end
    end
    if free < 0 then free = 0 end
    if free > slots then free = slots end
    return slots - free, slots
end

function PanelData.BagCounterText()
    local normalUsed, normalTotal = 0, 0
    for bag = 0, (tonumber(NUM_BAG_SLOTS or 4) or 4) do
        local used, total = GetBagSlotCount(bag)
        normalUsed = normalUsed + used
        normalTotal = normalTotal + total
    end

    local reagentUsed, reagentTotal = GetBagSlotCount(GetReagentBagID())
    if (normalTotal + reagentTotal) > 0 and (normalUsed + reagentUsed) >= (normalTotal + reagentTotal) then
        return "Bags are Full", true
    end
    return string.format("%d/%d reagents  %d/%d bags", reagentUsed, reagentTotal, normalUsed, normalTotal), false
end

function PanelData.EnchantingKPText()
    if type(CCACHE_PlayerHasEnchanting) == "function" then
        local ok, hasEnchanting = pcall(CCACHE_PlayerHasEnchanting)
        if ok and hasEnchanting ~= true then return nil end
    end
    if type(CCACHE_GetEnchantingKPText) ~= "function" then return nil end
    local ok, text = pcall(CCACHE_GetEnchantingKPText)
    if ok then return text end
    return nil
end

local function CompactBankCount(record)
    if type(record) ~= "table" or record.occupied == nil then return "--" end
    if record.slots and record.slots > 0 then return tostring(record.occupied or 0) .. "/" .. tostring(record.slots) end
    return tostring(record.occupied or 0)
end

function PanelData.BankCounterLines()
    local counts = CCACHE_GetBankHeaderCounts and CCACHE_GetBankHeaderCounts() or nil
    if type(counts) == "table" then
        return "Bank: " .. CompactBankCount(counts.personal), "Warband: " .. CompactBankCount(counts.warband)
    end
    return "Bank: --", "Warband: --"
end
