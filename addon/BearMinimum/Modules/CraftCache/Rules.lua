BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local QUALITY_POOR = 0
local QUALITY_UNCOMMON = 2
local QUALITY_EPIC = 4
local CLASS_WEAPON = 2
local CLASS_ARMOR = 4
local CLASS_TRADEGOODS = 7


local BIND_ON_PICKUP = _G.LE_ITEM_BIND_ON_ACQUIRE or 1
local BIND_QUEST = _G.LE_ITEM_BIND_QUEST or 4
local BIND_WUE = (Enum and Enum.ItemBind and Enum.ItemBind.ToBnetAccountUntilEquipped) or 9

local function GetBindType(item)
    item = type(item) == "table" and item or {}
    local bindType = tonumber(item.bindType or 0) or 0
    if bindType > 0 then return bindType end
    local ref = item.link or item.itemID
    if ref and C_Item and type(C_Item.GetItemInfo) == "function" then
        -- GetItemInfo return #14 is bindType. Keep the placeholder count exact:
        -- #12 classID, #13 subclassID, #14 bindType. A previous build read
        -- subclassID as bindType, causing normal reagents to look quest-bound.
        local ok, _, _, _, _, _, _, _, _, _, _, _, _, _, foundBindType = pcall(C_Item.GetItemInfo, ref)
        if ok and tonumber(foundBindType or 0) and tonumber(foundBindType or 0) > 0 then return tonumber(foundBindType) end
    end
    if ref and GetItemInfo then
        local ok, _, _, _, _, _, _, _, _, _, _, _, _, _, foundBindType = pcall(GetItemInfo, ref)
        if ok and tonumber(foundBindType or 0) and tonumber(foundBindType or 0) > 0 then return tonumber(foundBindType) end
    end
    return bindType
end

-- Single routing predicate for WuE, including native-bag readers that lack
-- the Scanner's already verified equipStatus field. No shared GameTooltip use.
local function HasWuEBagTooltip(item)
    if not C_TooltipInfo or type(C_TooltipInfo.GetBagItem) ~= "function" then return false end
    if item.bag == nil or item.slot == nil then return false end
    local classID = tonumber(item.classID or -1) or -1
    if classID ~= CLASS_WEAPON and classID ~= CLASS_ARMOR
        and tostring(item.equipLoc or "") == "" and item.isGear ~= true then return false end
    local ok, data = pcall(C_TooltipInfo.GetBagItem, item.bag, item.slot)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return false end
    for _, line in ipairs(data.lines) do
        if type(line) == "table" then
            local value = line.leftText
            if type(value) == "string" and (not issecretvalue or not issecretvalue(value)) then
                local label = value:lower()
                if label:find("warbound until equipped", 1, true)
                    or label:find("warbound on equip", 1, true)
                    or label:find("warbound when equipped", 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

function CCACHE_IsWarboundUntilEquipped(item)
    if type(item) ~= "table" then return false end
    if item.equipStatus == "WUE" then return true end
    local binding = GetBindType(item)
    if binding == BIND_WUE then return true end
    -- Check visible bag tooltip only for ambiguous BoE or unknown binding.
    if binding ~= 0 and binding ~= (_G.LE_ITEM_BIND_ON_EQUIP or 2) then return false end
    return HasWuEBagTooltip(item)
end

function CCACHE_IsItemAuctionable(item)
    item = type(item) == "table" and item or {}
    if item.isQuestItem == true then return false, "Quest item cannot be listed on AH" end
    if item.isBound == true then return false, "Soulbound item cannot be listed on AH" end
    if CCACHE_IsWarboundUntilEquipped(item) then
        return false, "Warbound Until Equipped gear cannot be listed on AH"
    end
    local bindType = GetBindType(item)
    if bindType == BIND_ON_PICKUP then return false, "Bind-on-pickup item cannot be listed on AH" end
    if bindType == BIND_QUEST then return false, "Quest-bound item cannot be listed on AH" end
    return true, nil
end

function CCACHE_IsItemVendorable(item)
    item = type(item) == "table" and item or {}
    if item.isQuestItem == true then return false, "Quest item cannot be vendored" end
    if item.hasNoValue == true then return false, "No vendor sell value" end
    local vendorEach = tonumber(item.vendorPrice or 0) or 0
    if vendorEach <= 0 then return false, "No vendor sell value" end
    return true, nil
end


local equipmentSetCache = { builtAt = 0, items = {} }

local function IsTeleportItemID(itemID)
    itemID = tonumber(itemID or 0) or 0
    if itemID <= 0 then return false end

    local teleports = BearMinimum and BearMinimum.Teleports
    if teleports and type(teleports.IsTeleportItemID) == "function" then
        return teleports.IsTeleportItemID(itemID) == true
    end

    return itemID == 6948 -- Default Hearthstone fallback if the shared registry did not load.
end

local function GetEquipmentSetItemMap()
    local now = time and time() or 0
    if now > 0 and equipmentSetCache.builtAt > 0 and (now - equipmentSetCache.builtAt) < 5 then
        return equipmentSetCache.items
    end

    local map = {}
    if C_EquipmentSet and type(C_EquipmentSet.GetEquipmentSetIDs) == "function" then
        local okIDs, ids = pcall(C_EquipmentSet.GetEquipmentSetIDs)
        if okIDs and type(ids) == "table" then
            for _, setID in ipairs(ids) do
                if type(C_EquipmentSet.GetItemIDs) == "function" then
                    local okItems, itemIDs = pcall(C_EquipmentSet.GetItemIDs, setID)
                    if okItems and type(itemIDs) == "table" then
                        for _, itemID in pairs(itemIDs) do
                            itemID = tonumber(itemID or 0) or 0
                            if itemID > 0 then map[itemID] = true end
                        end
                    end
                end
            end
        end
    elseif type(GetEquipmentSetIDs) == "function" and type(GetEquipmentSetItemIDs) == "function" then
        local okIDs, ids = pcall(GetEquipmentSetIDs)
        if okIDs and type(ids) == "table" then
            for _, setID in ipairs(ids) do
                local okItems, itemIDs = pcall(GetEquipmentSetItemIDs, setID)
                if okItems and type(itemIDs) == "table" then
                    for _, itemID in pairs(itemIDs) do
                        itemID = tonumber(itemID or 0) or 0
                        if itemID > 0 then map[itemID] = true end
                    end
                end
            end
        end
    end
    equipmentSetCache.items = map
    equipmentSetCache.builtAt = now
    return map
end

local function ItemIsTeleportUtility(item)
    item = type(item) == "table" and item or {}
    local id = tonumber(item.itemID or 0) or 0
    if id > 0 and IsTeleportItemID(id) then return true end
    local name = tostring(item.name or ""):lower()
    if name ~= "" and (name:find("hearthstone", 1, true) or name:find("teleport", 1, true) or name:find("wormhole", 1, true)) then
        return true
    end
    return false
end

local function ItemIsEquipmentSetGear(item)
    item = type(item) == "table" and item or {}
    if item.isEquipmentSetGear ~= nil then return item.isEquipmentSetGear == true end
    local id = tonumber(item.itemID or 0) or 0
    if id > 0 and GetEquipmentSetItemMap()[id] then return true end
    return false
end

function CCACHE_IsAutoProtectedItem(item)
    item = type(item) == "table" and item or {}
    if ItemIsTeleportUtility(item) then return true, "Teleport/hearthstone utility item" end
    if ItemIsEquipmentSetGear(item) then return true, "Gear appears in an equipment set" end
    return false, nil
end

local function LegacyRuleKey(itemID)
    local id = tonumber(itemID or 0) or 0
    return id > 0 and tostring(id) or nil
end

local function RuleKey(itemID, item)
    local legacyKey = LegacyRuleKey(itemID)
    if not legacyKey then return nil end
    item = type(item) == "table" and item or {}
    local itemLevel = tonumber(item.itemLevel or 0) or 0
    local equipLoc = tostring(item.equipLoc or "")
    local classID = tonumber(item.classID or -1) or -1
    if itemLevel > 0 and (equipLoc ~= "" or classID == CLASS_WEAPON or classID == CLASS_ARMOR) then
        return "variant:" .. legacyKey .. ":" .. tostring(itemLevel)
    end
    return legacyKey
end

local function ResolveRuleEntry(rules, itemID, item)
    if type(rules) ~= "table" then return nil, nil end
    local key = RuleKey(itemID, item)
    if not key then return nil, nil end
    if rules[key] ~= nil then return key, rules[key] end

    local legacyKey = LegacyRuleKey(itemID)
    if legacyKey and key ~= legacyKey then
        local legacyRule = rules[legacyKey]
        if type(legacyRule) == "table" and RuleKey(itemID, legacyRule) == key then
            rules[key] = legacyRule
            rules[legacyKey] = nil
            return key, legacyRule
        end
    end
    return key, nil
end

function CCACHE_GetProtectedRules()
    local db = CCACHE_InitDB()
    db.rules.protected = db.rules.protected or {}
    return db.rules.protected
end

function CCACHE_IsProtected(itemID, item)
    local _, rule = ResolveRuleEntry(CCACHE_GetProtectedRules(), itemID, item)
    return rule ~= nil
end

function CCACHE_AddProtected(itemID, itemLink, itemName, texture, itemData)
    itemData = type(itemData) == "table" and itemData or {}
    local key = RuleKey(itemID, itemData)
    if not key then return false end
    CCACHE_GetProtectedRules()[key] = {
        itemID = itemID,
        link = itemLink,
        name = itemName,
        texture = texture,
        quality = itemData.quality,
        itemLevel = itemData.itemLevel,
        equipLoc = itemData.equipLoc,
        equipStatus = itemData.equipStatus,
        isBound = itemData.isBound == true,
        bindType = itemData.bindType,
        classID = itemData.classID,
        subclassID = itemData.subclassID,
        addedAt = time and time() or 0,
    }
    return true
end

function CCACHE_RemoveProtected(itemID, item)
    local rules = CCACHE_GetProtectedRules()
    local key = ResolveRuleEntry(rules, itemID, item)
    if not key then return false end
    rules[key] = nil
    return true
end

function CCACHE_GetItemActions()
    local db = CCACHE_InitDB()
    db.rules.actions = db.rules.actions or {}
    return db.rules.actions
end

local ItemLooksDisenchantable
local enchantingCheckCache = { checkedAt = 0, hasEnchanting = false }

local function EnchantingSpellName()
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, 7411)
        if ok and type(info) == "table" and info.name and info.name ~= "" then return info.name end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, 7411)
        if ok and name and name ~= "" then return name end
    end
    return "Enchanting"
end

function CCACHE_PlayerHasEnchanting(forceRefresh)
    local now = time and time() or 0
    if forceRefresh ~= true and now > 0 and enchantingCheckCache.checkedAt > 0 and (now - enchantingCheckCache.checkedAt) < 5 then
        return enchantingCheckCache.hasEnchanting == true
    end

    local hasEnchanting = false
    local enchantingName = string.lower(tostring(EnchantingSpellName() or "Enchanting"))
    if GetProfessions and GetProfessionInfo then
        local professions = { GetProfessions() }
        for _, profIndex in ipairs(professions) do
            if profIndex then
                local ok, name, _, _, _, _, _, skillLine = pcall(GetProfessionInfo, profIndex)
                if ok then
                    local lowerName = string.lower(tostring(name or ""))
                    if tonumber(skillLine or 0) == 333 or lowerName == enchantingName or lowerName == "enchanting" then
                        hasEnchanting = true
                        break
                    end
                end
            end
        end
    end

    if not hasEnchanting and IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, 7411)
        hasEnchanting = ok and known == true
    end
    if not hasEnchanting and IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, 7411)
        hasEnchanting = ok and known == true
    end

    enchantingCheckCache.checkedAt = now
    enchantingCheckCache.hasEnchanting = hasEnchanting
    return hasEnchanting
end

function CCACHE_SetItemAction(itemID, action, item)
    item = type(item) == "table" and item or {}
    local actions = CCACHE_GetItemActions()
    local key = ResolveRuleEntry(actions, itemID, item)
    if not key then return false end
    if not action or action == "" or action == "auto" then
        actions[key] = nil
        return true
    end
    if action == "disenchant" then
        if not CCACHE_PlayerHasEnchanting() then
            if CCACHE_Print then CCACHE_Print("DE is only available on characters with Enchanting.") end
            return false
        end
        if not (ItemLooksDisenchantable and ItemLooksDisenchantable(item)) then
            if CCACHE_Print then CCACHE_Print("DE was not applied because this item is not disenchantable: " .. tostring(item.link or item.name or itemID)) end
            return false
        end
    end
    if action and action ~= "" and action ~= "auto" and action ~= "keep" and action ~= "protect" and CCACHE_IsAutoProtectedItem then
        local protected, reason = CCACHE_IsAutoProtectedItem(item)
        if protected then
            if CCACHE_Print then CCACHE_Print("Auto-protected item was not routed to " .. tostring(action) .. ": " .. tostring(item.link or item.name or itemID) .. " (" .. tostring(reason or "protected") .. ")") end
            return false
        end
    end
    actions[key] = {
        action = action,
        itemID = itemID,
        link = item.link,
        name = item.name,
        texture = item.texture,
        quality = item.quality,
        itemLevel = item.itemLevel,
        equipLoc = item.equipLoc,
        equipStatus = item.equipStatus,
        isBound = item.isBound == true,
        bindType = item.bindType,
        classID = item.classID,
        subclassID = item.subclassID,
        updatedAt = time and time() or 0,
    }
    if action == "sell" and CCACHE_ClearAuctionPrice then
        CCACHE_ClearAuctionPrice(itemID, item.name, item.itemLevel)
    end
    return true
end

function CCACHE_GetItemAction(itemID, item)
    local _, rule = ResolveRuleEntry(CCACHE_GetItemActions(), itemID, item)
    if type(rule) == "table" then return rule.action, rule end
    if type(rule) == "string" then return rule, nil end
    return nil
end

ItemLooksDisenchantable = function(item)
    if type(item) ~= "table" then return false end
    if not CCACHE_PlayerHasEnchanting() then return false end
    if item.isQuestItem == true or item.isLocked == true then return false end

    local quality = tonumber(item.quality or -1) or -1
    if quality < QUALITY_UNCOMMON or quality > QUALITY_EPIC then return false end

    local classID = tonumber(item.classID or -1) or -1
    if classID ~= CLASS_WEAPON and classID ~= CLASS_ARMOR then return false end
    if not item.equipLoc or item.equipLoc == "" then return false end
    if tonumber(item.setID or 0) > 0 then return false end
    if item.isGear == false then return false end
    if item.link and C_Item and type(C_Item.IsEquippableItem) == "function" then
        local ok, equippable = pcall(C_Item.IsEquippableItem, item.link)
        if ok and equippable ~= true then return false end
    end
    return true
end

function CCACHE_IsItemDisenchantable(item)
    return ItemLooksDisenchantable(item) == true
end

local function BuildPatronNeedMapFromEntries(entries)
    local map = { byItemID = {}, byName = {}, entries = {}, count = 0 }
    if type(entries) ~= "table" then return map end

    map.entries = entries
    map.count = #entries
    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            if entry.itemID then map.byItemID[tostring(entry.itemID)] = entry end
            if entry.name and entry.name ~= "" then map.byName[string.lower(tostring(entry.name))] = entry end
        end
    end
    return map
end

local function ReadCapturedAuctionBuyEntriesForPatronMap()
    -- This must stay read-only. Bag/mail/AH refreshes call this path often, so it
    -- must not resolve prices, rescan bags, reconcile purchases, or rebuild the
    -- PatronPal order model. Captured Patron orders are staged into the Auction
    -- Buy list by the Capture button; passive scans should only read that staged
    -- list.
    local fn = CCACHE_PeekAuctionBuyEntries
    if type(fn) ~= "function" then return nil end
    local ok, entries = pcall(fn)
    if ok and type(entries) == "table" and #entries > 0 then return entries end
    return nil
end

function CCACHE_BuildPatronNeedMap()
    local stagedEntries = ReadCapturedAuctionBuyEntriesForPatronMap()
    if stagedEntries then
        return BuildPatronNeedMapFromEntries(stagedEntries)
    end

    -- Diagnostic 1.6.82 showed that calling PatronPal.BuildCraftCacheBuyEntries
    -- from passive bag scans can cost hundreds of ms after the crafting table has
    -- been opened. Never rebuild PatronPal needs from CraftCache refresh paths.
    return BuildPatronNeedMapFromEntries(nil)
end

local function ItemMatchesPatronNeed(item, patronMap)
    if type(item) ~= "table" or type(patronMap) ~= "table" then return false end
    if item.itemID and patronMap.byItemID[tostring(item.itemID)] then return true end
    if item.name and patronMap.byName[string.lower(tostring(item.name))] then return true end
    return false
end


local function RouteValue(value)
    return tonumber(value or 0) or 0
end

local function DisenchantKnowledgeCapReached()
    if type(CCACHE_IsDisenchantKnowledgeCapReached) ~= "function" then return false end
    local ok, capped = pcall(CCACHE_IsDisenchantKnowledgeCapReached)
    return ok and capped == true
end

local function ExpectedDisenchantValue(item)
    if type(CCACHE_GetExpectedDisenchantValue) ~= "function" then return 0 end
    local ok, value = pcall(CCACHE_GetExpectedDisenchantValue, item)
    if ok then return RouteValue(value) end
    return 0
end

local function RecommendPostKnowledgeDisenchantRoute(item, canAuction, hasAuction, auctionTotal, canVendor, vendorTotal)
    local deValue = ExpectedDisenchantValue(item)
    local bestSellValue = 0
    if canAuction and hasAuction then bestSellValue = math.max(bestSellValue, RouteValue(auctionTotal)) end
    if canVendor and RouteValue(vendorTotal) > 0 then bestSellValue = math.max(bestSellValue, RouteValue(vendorTotal)) end

    if deValue > 0 and deValue >= bestSellValue then
        return "DE", "Weekly knowledge cap reached; DE value is best"
    end
    if canAuction and hasAuction and RouteValue(auctionTotal) > RouteValue(vendorTotal) then
        return "AH", "Weekly knowledge cap reached; auction value beats DE/vendor"
    end
    if canVendor and RouteValue(vendorTotal) > 0 then
        return "VEND", "Weekly knowledge cap reached; vendor value beats DE/AH"
    end
    if canAuction and not hasAuction then
        return "SELL", "Weekly knowledge cap reached; AH price needed before value route"
    end
    if deValue > 0 then
        return "DE", "Weekly knowledge cap reached; DE value is the only known value"
    end
    return "DE", "Weekly knowledge cap reached; no safer sell value is known"
end

function CCACHE_GetRecommendedRoute(item)
    item = type(item) == "table" and item or {}

    if item.itemID and CCACHE_IsProtected(item.itemID, item) then
        return "KEEP", "Protected by BearMinimum rule"
    end
    if CCACHE_IsAutoProtectedItem then
        local protected, reason = CCACHE_IsAutoProtectedItem(item)
        if protected then return "KEEP", reason or "Auto-protected item" end
    end

    local explicitAction = CCACHE_GetItemAction(item.itemID, item)
    if explicitAction == "keep" then return "KEEP", "Manual keep rule" end
    if explicitAction == "warband" then return "BANK", "Manual Bank rule" end
    if explicitAction == "disenchant" then
        if ItemLooksDisenchantable(item) then return "DE", "Manual disenchant rule" end
        return nil, "Manual DE rule ignored; item is not disenchantable"
    end

    -- A WuE item can be automatically vendored ONLY with an explicit saved
    -- SELL rule. Unmarked WuE is not subject to implicit value routing.
    if CCACHE_IsWarboundUntilEquipped(item) then
        if explicitAction ~= "sell" then
            return nil, "WuE gear is not marked SELL; keep it in bags"
        end
        local canVendor = CCACHE_IsItemVendorable(item)
        if canVendor then return "VEND", "Explicit SELL-marked WuE gear; vendor only" end
        return nil, "SELL-marked WuE has no verified vendor sell value"
    end

    local vendorEach = RouteValue(item.vendorPrice)
    local vendorTotal = RouteValue(item.totalVendorPrice)
    if vendorTotal <= 0 and vendorEach > 0 then
        vendorTotal = vendorEach * (tonumber(item.count or 1) or 1)
    end

    local canAuction, auctionSafetyReason = true, nil
    if CCACHE_IsItemAuctionable then
        local okAuction, safe, reason = pcall(CCACHE_IsItemAuctionable, item)
        if okAuction then
            canAuction = safe == true
            auctionSafetyReason = reason
        end
    end
    local canVendor, vendorSafetyReason = true, nil
    if CCACHE_IsItemVendorable then
        local okVendor, safe, reason = pcall(CCACHE_IsItemVendorable, item)
        if okVendor then
            canVendor = safe == true
            vendorSafetyReason = reason
        end
    end

    if canAuction and CCACHE_GetBearMinimumAHPriceInfo then
        local ok, liveInfo = pcall(CCACHE_GetBearMinimumAHPriceInfo, item.itemID, item.name, item.itemLevel)
        if ok and type(liveInfo) == "table" and liveInfo.hasPrice == true and RouteValue(liveInfo.price) > 0 then
            item.hasAuctionPrice = true
            item.auctionPrice = liveInfo.price
            item.auctionSource = liveInfo.source or "BearMinimum AH cache"
            item.auctionItemLevel = liveInfo.itemLevel
            item.priceCached = liveInfo.cached == true
        end
    elseif not canAuction then
        item.hasAuctionPrice = false
        item.auctionPrice = 0
        item.auctionSource = auctionSafetyReason or "Cannot list on AH"
        item.priceCached = false
    end

    local auctionEach = canAuction and RouteValue(item.auctionPrice) or 0
    local auctionTotal = auctionEach * (tonumber(item.count or 1) or 1)
    local hasAuction = canAuction and item.hasAuctionPrice == true and auctionEach > 0

    local repostMatch = false
    if CCACHE_ItemMatchesAuctionUndercutRepostQueue then
        local okRepost, matches = pcall(CCACHE_ItemMatchesAuctionUndercutRepostQueue, item)
        repostMatch = okRepost and matches == true
    end
    if repostMatch and canAuction then
        if hasAuction then return "AH", "Undercut cancel queued this item for repost" end
        return "SELL", "Undercut cancel queued this item for repost; AH price needed"
    end

    if explicitAction == "sell" then
        if tonumber(item.quality or -1) == QUALITY_POOR and canVendor and vendorTotal > 0 then
            return "VEND", "Manual Sell rule; poor-quality item vendors safely"
        end
        if canAuction and hasAuction and auctionTotal > math.max(vendorTotal * 2, vendorTotal + 10000) then
            return "AH", "Manual Sell rule; auction value beats vendor value"
        end
        if canAuction and not hasAuction then
            return "SELL", "Manual Sell rule; AH price needed"
        end
        if canVendor and vendorTotal > 0 then
            return "VEND", "Manual Sell rule; vendor is the known safe route"
        end
        if canAuction and hasAuction then
            return "AH", "Manual Sell rule; auction value is known"
        end
        if not canAuction and not canVendor then
            return "SELL", "Manual Sell rule; item needs delete workflow"
        end
        if not canAuction then
            return "SELL", "Manual Sell rule; item cannot be listed on AH"
        end
        if not canVendor then
            return "SELL", "Manual Sell rule; item cannot be vendored"
        end
        return "SELL", "Manual Sell rule; route needs more data"
    end

    if item.quality == QUALITY_POOR and canVendor and vendorTotal > 0 then
        return "VEND", "Poor-quality vendor trash"
    end

    if ItemLooksDisenchantable(item) then
        if not DisenchantKnowledgeCapReached() then
            return "DE", "Disenchantable gear for weekly enchanting knowledge"
        end
        return RecommendPostKnowledgeDisenchantRoute(item, canAuction, hasAuction, auctionTotal, canVendor, vendorTotal)
    end

    if canAuction and hasAuction then
        if canVendor and vendorTotal > 0 and auctionTotal <= vendorTotal then
            return "VEND", "Vendor value is at least as good as known auction value"
        end
        return "AH", "Auction value known"
    end

    if canVendor and vendorTotal > 0 and item.groupKey == "Sell" then
        return "VEND", "Vendor value known"
    end

    return nil, "No route recommendation yet"
end

local function GetLiveAuctionInfo(item)
    if type(item) ~= "table" or not CCACHE_GetBearMinimumAHPriceInfo then return nil end
    if CCACHE_IsItemAuctionable then
        local okAuction, canAuction = pcall(CCACHE_IsItemAuctionable, item)
        if okAuction and canAuction ~= true then return nil end
    end
    local ok, info = pcall(CCACHE_GetBearMinimumAHPriceInfo, item.itemID, item.name, item.itemLevel)
    if ok and type(info) == "table" and info.hasPrice == true and RouteValue(info.price) > 0 then
        return info
    end
    return nil
end

local function ApplyLiveAuctionInfo(item)
    item = type(item) == "table" and item or {}
    local live = GetLiveAuctionInfo(item)
    if live then
        item.hasAuctionPrice = true
        item.auctionPrice = live.price
        item.auctionSource = live.source or "BearMinimum AH cache"
        item.auctionItemLevel = live.itemLevel
        item.priceCached = live.cached == true
    end
    return item, live
end


function CCACHE_IsDeleteWorkflowItem(item)
    item = type(item) == "table" and item or {}
    local itemID = tonumber(item.itemID or 0) or 0
    if itemID <= 0 then return false, "Missing itemID" end
    if CCACHE_IsProtected and CCACHE_IsProtected(itemID, item) then return false, "Protected by BearMinimum rule" end
    if CCACHE_IsAutoProtectedItem then
        local protected, reason = CCACHE_IsAutoProtectedItem(item)
        if protected then return false, reason or "Auto-protected item" end
    end
    -- Quest items default to KEEP, but an explicit SELL rule may authorize
    -- a manual delete when neither vendor nor auction routes are possible.
    if item.isLocked == true then return false, "Locked item" end
    if type(CCACHE_GetItemAction) ~= "function" or CCACHE_GetItemAction(itemID, item) ~= "sell" then
        return false, "Only explicitly marked SELL items use delete workflow"
    end
    if CCACHE_IsWarboundUntilEquipped(item) then
        return false, "WuE gear must be sold to a vendor, never deleted by CraftCache"
    end

    -- Fail closed if routing eligibility cannot be verified. Never treat
    -- an absent or errored safety check as permission to destroy an item.
    if type(CCACHE_IsItemVendorable) ~= "function"
        or type(CCACHE_IsItemAuctionable) ~= "function" then
        return false, "Routing eligibility checks unavailable"
    end
    local okVendor, canVendor = pcall(CCACHE_IsItemVendorable, item)
    if not okVendor or canVendor ~= false then return false, "Vendor eligibility not ruled out" end
    local okAuction, canAuction = pcall(CCACHE_IsItemAuctionable, item)
    if not okAuction or canAuction ~= false then return false, "Auction eligibility not ruled out" end

    return true, "Manual Sell rule; delete workflow"
end

function CCACHE_GetRoutePriceBreakdown(item)
    item = type(item) == "table" and item or {}
    local live
    local canAuction, auctionSafetyReason = true, nil
    if CCACHE_IsItemAuctionable then
        local okAuction, safe, reason = pcall(CCACHE_IsItemAuctionable, item)
        if okAuction then
            canAuction = safe == true
            auctionSafetyReason = reason
        end
    end
    local canVendor, vendorSafetyReason = true, nil
    if CCACHE_IsItemVendorable then
        local okVendor, safe, reason = pcall(CCACHE_IsItemVendorable, item)
        if okVendor then
            canVendor = safe == true
            vendorSafetyReason = reason
        end
    end
    if canAuction then
        item, live = ApplyLiveAuctionInfo(item)
    else
        item.hasAuctionPrice = false
        item.auctionPrice = 0
        item.auctionSource = auctionSafetyReason or "Cannot list on AH"
        item.priceCached = false
    end

    local count = tonumber(item.count or 1) or 1
    if count < 1 then count = 1 end

    local vendorEach = RouteValue(item.vendorPrice)
    local vendorTotal = RouteValue(item.totalVendorPrice)
    if vendorTotal <= 0 and vendorEach > 0 then
        vendorTotal = vendorEach * count
    end

    local auctionEach = canAuction and RouteValue(item.auctionPrice) or 0
    local auctionTotal = auctionEach * count
    local hasAuction = canAuction and auctionEach > 0 and (item.hasAuctionPrice == true or live ~= nil)
    local explicitAction = CCACHE_GetItemAction(item.itemID, item)

    local threshold = nil
    if explicitAction == "sell" then
        threshold = math.max(vendorTotal * 2, vendorTotal + 10000)
    elseif vendorTotal > 0 then
        threshold = vendorTotal
    end

    return {
        count = count,
        vendorEach = vendorEach,
        vendorTotal = vendorTotal,
        auctionEach = auctionEach,
        auctionTotal = auctionTotal,
        hasAuction = hasAuction,
        auctionable = canAuction,
        auctionSafetyReason = auctionSafetyReason,
        vendorable = canVendor,
        vendorSafetyReason = vendorSafetyReason,
        auctionSource = item.auctionSource or (hasAuction and "BearMinimum AH cache" or (canAuction and "No BearMinimum AH price" or (auctionSafetyReason or "Cannot list on AH"))),
        auctionItemLevel = item.auctionItemLevel or (live and live.itemLevel),
        cached = canAuction and (item.priceCached == true or (live and live.cached == true) or false) or false,
        explicitAction = explicitAction,
        threshold = threshold,
    }
end


local function RouteGroupForItem(item)
    if type(item) ~= "table" or not CCACHE_GetRecommendedRoute then return nil, nil end
    local route, reason = CCACHE_GetRecommendedRoute(item)
    if route == "AH" then return "Auction", reason or "Auction value known" end
    if route == "VEND" then return "Auction", reason or "Vendor value known" end
    if route == "SELL" then return "Sell", reason or "Unresolved sell route" end
    if route == "DE" then return "Disenchant", reason or "Disenchant route" end
    if route == "BANK" then return "Warband", reason or "Bank route" end
    if route == "KEEP" then return "Keep", reason or "Protected route" end
    return nil, reason
end

function CCACHE_ClassifyItem(item, patronMap)
    item = type(item) == "table" and item or {}
    ApplyLiveAuctionInfo(item)

    if CCACHE_IsProtected(item.itemID, item) then return "Keep", "Protected by BearMinimum rule" end
    if CCACHE_IsAutoProtectedItem then
        local protected, reason = CCACHE_IsAutoProtectedItem(item)
        if protected then return "Keep", reason or "Auto-protected item" end
    end

    local explicitAction = CCACHE_GetItemAction(item.itemID, item)
    if explicitAction == "keep" then return "Keep", "Manual keep rule" end
    if explicitAction == "warband" then return "Warband", "Manual Bank rule" end
    if explicitAction == "disenchant" then
        if ItemLooksDisenchantable(item) then return "Disenchant", "Manual disenchant rule" end
        return "Unknown", "Manual DE rule ignored; item is not disenchantable"
    end

    -- Player opt-in SELL takes precedence over the default quest-item KEEP
    -- classification, but all protection/vendor/AH/delete guards still apply.
    if item.isQuestItem and explicitAction ~= "sell" then return "Keep", "Quest item" end

    local routeGroup, routeReason = RouteGroupForItem(item)
    if explicitAction == "sell" and routeGroup then return routeGroup, routeReason or "Manual Sell route" end

    if ItemMatchesPatronNeed(item, patronMap) then return "Patron", "Needed by current Patron buy list" end

    if routeGroup then return routeGroup, routeReason or "CraftCache route" end

    if item.isCraftingReagent or item.classID == CLASS_TRADEGOODS then return "Crafting", "Crafting material" end
    if ItemLooksDisenchantable(item) then return "Disenchant", "CraftCache disenchant candidate" end

    return "Unknown", "No rule yet"
end
