local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local function FirstNumber(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "number" then
            return value
        end
    end
    return nil
end

local function GetNestedReagentTable(reagent)
    if type(reagent) ~= "table" then
        return nil
    end

    if type(reagent.reagentInfo) == "table" then
        if type(reagent.reagentInfo.reagent) == "table" then
            return reagent.reagentInfo.reagent
        end
        return reagent.reagentInfo
    end

    if type(reagent.reagent) == "table" then
        return reagent.reagent
    end

    if type(reagent.item) == "table" then
        return reagent.item
    end

    if type(reagent.itemInfo) == "table" then
        return reagent.itemInfo
    end

    return reagent
end

local function GetItemID(reagent)
    if type(reagent) ~= "table" then
        return nil
    end

    local nested = GetNestedReagentTable(reagent)
    return reagent.itemID
        or reagent.itemId
        or reagent.reagentID
        or reagent.reagentId
        or reagent.itemIDOverride
        or (type(reagent.itemInfo) == "table" and (reagent.itemInfo.itemID or reagent.itemInfo.itemId))
        or (type(reagent.reagentInfo) == "table" and (reagent.reagentInfo.itemID or reagent.reagentInfo.itemId or reagent.reagentInfo.reagentID or reagent.reagentInfo.reagentId))
        or (type(nested) == "table" and (nested.itemID or nested.itemId or nested.reagentID or nested.reagentId))
end

local function GetItemName(reagent)
    if type(reagent) ~= "table" then
        return "Unknown"
    end

    local nested = GetNestedReagentTable(reagent)
    local name = reagent.name
        or reagent.itemName
        or reagent.reagentName
        or (type(reagent.itemInfo) == "table" and (reagent.itemInfo.itemName or reagent.itemInfo.name))
        or (type(reagent.reagentInfo) == "table" and (reagent.reagentInfo.itemName or reagent.reagentInfo.name or reagent.reagentInfo.reagentName))
        or (type(nested) == "table" and (nested.itemName or nested.name or nested.reagentName))

    if name and name ~= "" then
        return tostring(name)
    end

    local itemID = GetItemID(reagent)
    if itemID and C_Item and C_Item.GetItemInfo then
        local ok, itemName = pcall(C_Item.GetItemInfo, itemID)
        if ok and itemName then
            return itemName
        end
    end

    return "Unknown"
end

local function GetSlotIndex(reagent, fallbackIndex)
    if type(reagent) ~= "table" then
        return fallbackIndex
    end

    local nested = GetNestedReagentTable(reagent)
    return reagent.slotIndex
        or reagent.dataSlotIndex
        or reagent.slot
        or reagent.reagentSlotIndex
        or (type(reagent.reagentInfo) == "table" and (reagent.reagentInfo.slotIndex or reagent.reagentInfo.dataSlotIndex or reagent.reagentInfo.slot))
        or (type(nested) == "table" and (nested.slotIndex or nested.dataSlotIndex or nested.slot))
        or fallbackIndex
end

local function GetRequiredCount(reagent)
    if type(reagent) ~= "table" then
        return 0
    end

    local nested = GetNestedReagentTable(reagent)
    return FirstNumber(
        reagent.quantityRequired,
        reagent.requiredQuantity,
        reagent.required,
        reagent.quantity,
        reagent.numRequired,
        reagent.dataSlotQuantityRequired,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.quantityRequired or nil,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.requiredQuantity or nil,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.quantity or nil,
        type(nested) == "table" and nested.quantityRequired or nil,
        type(nested) == "table" and nested.requiredQuantity or nil,
        type(nested) == "table" and nested.quantity or nil
    ) or 0
end

local function GetSuppliedCount(reagent)
    if type(reagent) ~= "table" then
        return 0
    end

    local nested = GetNestedReagentTable(reagent)
    return FirstNumber(
        reagent.quantityProvided,
        reagent.providedQuantity,
        reagent.currentQuantity,
        reagent.availableQuantity,
        reagent.numAvailable,
        reagent.quantityAvailable,
        reagent.haveQuantity,
        reagent.count,
        reagent.quantity,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.quantityProvided or nil,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.providedQuantity or nil,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.quantity or nil,
        type(reagent.reagentInfo) == "table" and reagent.reagentInfo.count or nil,
        type(nested) == "table" and nested.quantityProvided or nil,
        type(nested) == "table" and nested.providedQuantity or nil,
        type(nested) == "table" and nested.quantity or nil,
        type(nested) == "table" and nested.count or nil
    ) or 0
end

local function NormalizeName(name)
    if not name or name == "" or name == "Unknown" then
        return nil
    end
    return tostring(name):lower()
end

local function BuildKey(slotIndex, itemID, name)
    local normalizedName = NormalizeName(name)
    if slotIndex and normalizedName then
        return "slotname:" .. tostring(slotIndex) .. ":" .. normalizedName
    end
    if itemID then
        return "item:" .. tostring(itemID)
    end
    if slotIndex then
        return "slot:" .. tostring(slotIndex)
    end
    return "unknown:" .. tostring(name or "Unknown")
end

local function NormalizeReagent(reagent, fallbackIndex, mode, slotRequired)
    if type(reagent) ~= "table" then
        return nil
    end

    -- Required schematic rows use their fallback index as a stable display/order
    -- slot when Blizzard does not expose one. Supplied reagents are order-specific
    -- and their table index is not always the recipe reagent slot, so do not use
    -- the supplied fallback index as a slot. Mismatched fallback slots caused
    -- quality variants such as Argentleaf/Azeroot to appear as separate supplied
    -- rows instead of reducing the matching required reagent.
    local slotIndex = mode == "supplied" and GetSlotIndex(reagent, nil) or GetSlotIndex(reagent, fallbackIndex)
    local itemID = GetItemID(reagent)
    local name = GetItemName(reagent)
    local count = mode == "required" and GetRequiredCount(reagent) or GetSuppliedCount(reagent)

    if mode == "required" and (not count or count <= 0) and type(slotRequired) == "number" then
        count = slotRequired
    end

    return {
        slot = slotIndex,
        itemID = itemID,
        name = name,
        count = count or 0,
        key = BuildKey(slotIndex, itemID, name),
    }
end

local function SortReagents(a, b)
    local aSlot = tonumber(a.slot or 0) or 0
    local bSlot = tonumber(b.slot or 0) or 0
    if aSlot ~= bSlot then
        return aSlot < bSlot
    end

    return tostring(a.name or "") < tostring(b.name or "")
end


local function GetFieldValue(object, ...)
    if type(object) ~= "table" then
        return nil
    end

    for i = 1, select("#", ...) do
        local key = select(i, ...)
        local value = object[key]
        if value ~= nil then
            return value
        end
    end

    return nil
end

local function GetSchematicSlotType(slot, reagent)
    local slotInfo = type(slot) == "table" and slot.slotInfo or nil
    local reagentInfo = type(reagent) == "table" and reagent.reagentInfo or nil
    local nested = type(reagent) == "table" and GetNestedReagentTable(reagent) or nil

    return GetFieldValue(slot, "reagentType", "dataSlotType", "slotType", "craftingReagentType", "orderReagentType")
        or GetFieldValue(slotInfo, "reagentType", "dataSlotType", "slotType", "craftingReagentType", "orderReagentType")
        or GetFieldValue(reagent, "reagentType", "dataSlotType", "slotType", "craftingReagentType", "orderReagentType")
        or GetFieldValue(reagentInfo, "reagentType", "dataSlotType", "slotType", "craftingReagentType", "orderReagentType")
        or GetFieldValue(nested, "reagentType", "dataSlotType", "slotType", "craftingReagentType", "orderReagentType")
end

local function SchematicSlotTypeIsBasic(slotType)
    if slotType == nil then
        return nil
    end

    if Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic ~= nil then
        return slotType == Enum.CraftingReagentType.Basic
    end

    if type(slotType) == "string" then
        local text = slotType:lower()
        if text:find("basic", 1, true) or text:find("required", 1, true) then
            return true
        end
        if text:find("optional", 1, true) or text:find("finishing", 1, true) or text:find("modifying", 1, true) then
            return false
        end
    end

    return nil
end

local function SchematicSlotLooksOptional(slot, reagent)
    local slotInfo = type(slot) == "table" and slot.slotInfo or nil
    local reagentInfo = type(reagent) == "table" and reagent.reagentInfo or nil
    local nested = type(reagent) == "table" and GetNestedReagentTable(reagent) or nil
    local objects = { slot, slotInfo, reagent, reagentInfo, nested }

    local function FirstExplicitFlag(keys)
        for _, object in ipairs(objects) do
            if type(object) == "table" then
                for _, key in ipairs(keys) do
                    local value = object[key]
                    if value ~= nil then
                        return value
                    end
                end
            end
        end
        return nil
    end

    local explicitRequired = FirstExplicitFlag({ "required", "isRequired", "requiredSlot" })
    if explicitRequired == false then
        return true
    end

    local explicitOptional = FirstExplicitFlag({ "optional", "isOptional", "optionalSlot" })
    if explicitOptional == true then
        return true
    end

    local slotType = GetSchematicSlotType(slot, reagent)
    local isBasic = SchematicSlotTypeIsBasic(slotType)
    if isBasic == false then
        return true
    end

    return false
end

local function BuildRequirementDedupeKey(reagent)
    local slot = reagent and reagent.slot or "?"
    local normalizedName = NormalizeName(reagent and reagent.name)
    if normalizedName then
        -- Quality variants can expose separate item IDs for the same required
        -- reagent. The patron order needs the reagent family once, not every
        -- item-quality option, so required reagents are deduped by slot + name.
        return "slotname:" .. tostring(slot) .. ":" .. normalizedName
    end
    if reagent and reagent.itemID then
        return "slotitem:" .. tostring(slot) .. ":" .. tostring(reagent.itemID)
    end
    return "slot:" .. tostring(slot)
end

local function AddRequiredReagent(result, reagent, slotRequired, seen)
    local normalized = NormalizeReagent(reagent, #result.reagents + 1, "required", slotRequired)
    if not normalized or not normalized.count or normalized.count <= 0 then
        return
    end

    local key = BuildRequirementDedupeKey(normalized)
    local existing = seen[key]
    if existing then
        -- Keep track of quality variants even when the requirement is narrowed
        -- down to one reagent family. The shopping-list exporter can then prefer
        -- the selected/lowest variant normally, while still having a safe max-
        -- quality fallback for max-rank orders.
        existing.qualityVariants = existing.qualityVariants or {}
        if normalized.itemID then
            existing.qualityVariants[normalized.itemID] = normalized.name or existing.name
            if not existing.minQualityItemID or normalized.itemID < existing.minQualityItemID then
                existing.minQualityItemID = normalized.itemID
                existing.minQualityItemName = normalized.name or existing.name
            end
            if not existing.maxQualityItemID or normalized.itemID > existing.maxQualityItemID then
                existing.maxQualityItemID = normalized.itemID
                existing.maxQualityItemName = normalized.name or existing.name
            end
        end
        return
    end

    normalized.qualityVariants = {}
    if normalized.itemID then
        normalized.qualityVariants[normalized.itemID] = normalized.name
        normalized.minQualityItemID = normalized.itemID
        normalized.minQualityItemName = normalized.name
        normalized.maxQualityItemID = normalized.itemID
        normalized.maxQualityItemName = normalized.name
    end

    seen[key] = normalized
    table.insert(result.reagents, normalized)
end

local function CollectRequiredFromSchematic(recipeID, isRecraft)
    local result = { source = "C_TradeSkillUI.GetRecipeSchematic narrowed", found = false, reagents = {}, errorText = nil, rawCount = 0 }
    if not recipeID or not C_TradeSkillUI or not C_TradeSkillUI.GetRecipeSchematic then
        result.errorText = "API unavailable"
        return result
    end

    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, isRecraft == true)
    if not ok or type(schematic) ~= "table" then
        result.errorText = ok and "No schematic" or tostring(schematic)
        return result
    end

    local slots = schematic.reagentSlotSchematics or schematic.reagentSlots or schematic.reagents
    if type(slots) ~= "table" then
        result.errorText = "No reagent slots"
        return result
    end

    local seen = {}
    for slotIndex, slot in pairs(slots) do
        if type(slot) == "table" then
            local slotRequired = GetRequiredCount(slot)
            local slotReagents = slot.reagents or slot.reagentOptions or slot.reagentInfo or slot.reagentInfos

            if type(slotReagents) == "table" then
                for _, reagent in pairs(slotReagents) do
                    if type(reagent) == "table" then
                        result.rawCount = result.rawCount + 1
                        if not SchematicSlotLooksOptional(slot, reagent) then
                            reagent.slotIndex = reagent.slotIndex or slot.dataSlotIndex or slot.slotIndex or slotIndex
                            AddRequiredReagent(result, reagent, slotRequired, seen)
                        end
                    end
                end
            else
                result.rawCount = result.rawCount + 1
                if not SchematicSlotLooksOptional(slot, slot) then
                    slot.slotIndex = slot.slotIndex or slot.dataSlotIndex or slotIndex
                    AddRequiredReagent(result, slot, slotRequired, seen)
                end
            end
        end
    end

    table.sort(result.reagents, SortReagents)
    result.found = #result.reagents > 0
    if not result.found then
        result.errorText = "0 required reagents after narrowing"
    elseif result.rawCount and result.rawCount > #result.reagents then
        result.errorText = "Narrowed from " .. tostring(result.rawCount)
    end
    return result
end

local function CollectPatronSuppliedFromOrder(order)
    local result = { source = "order.option.reagents", found = false, reagents = {}, errorText = nil }
    local reagents = type(order) == "table" and type(order.option) == "table" and order.option.reagents or nil
    if type(reagents) ~= "table" then
        result.errorText = "No order.option.reagents"
        return result
    end

    for index, reagent in pairs(reagents) do
        local normalized = NormalizeReagent(reagent, index, "supplied")
        if normalized then
            table.insert(result.reagents, normalized)
        end
    end

    table.sort(result.reagents, SortReagents)
    result.found = #result.reagents > 0
    if not result.found then
        result.errorText = "0 supplied reagents"
    end
    return result
end

local function GetRecipeID(order)
    if type(order) ~= "table" then
        return nil
    end

    local option = order.option
    return order.recipeID
        or order.recipeId
        or order.spellID
        or order.spellId
        or order.skillLineAbilityID
        or (type(option) == "table" and (option.recipeID or option.recipeId or option.spellID or option.spellId or option.skillLineAbilityID))
end

local function GetNameKey(name)
    return NormalizeName(name)
end

local function FindEntriesByName(model, name)
    local nameKey = GetNameKey(name)
    if not nameKey or not model or type(model.reagents) ~= "table" then
        return nil
    end

    local matches = {}
    for _, entry in ipairs(model.reagents) do
        if GetNameKey(entry.item) == nameKey then
            table.insert(matches, entry)
        end
    end

    if #matches <= 0 then
        return nil
    end

    table.sort(matches, function(a, b)
        local aRemaining = math.max((a.required or 0) - (a.patron or 0), 0)
        local bRemaining = math.max((b.required or 0) - (b.patron or 0), 0)
        if (aRemaining > 0) ~= (bRemaining > 0) then
            return aRemaining > 0
        end

        local aSlot = tonumber(a.slot or 0) or 0
        local bSlot = tonumber(b.slot or 0) or 0
        if aSlot ~= bSlot then
            return aSlot < bSlot
        end

        return tostring(a.itemID or "") < tostring(b.itemID or "")
    end)

    return matches
end

local function EnsureModelEntry(model, reagent)
    local key = reagent.key or BuildKey(reagent.slot, reagent.itemID, reagent.name)
    local entry = model.byKey[key]
    if not entry then
        entry = {
            itemID = reagent.itemID,
            item = reagent.name or "Unknown",
            slot = reagent.slot,
            required = 0,
            patron = 0,
            missing = 0,
            player = 0,
            playerBags = 0,
            playerBank = 0,
            playerReagentBank = 0,
            playerWarbandBank = 0,
            playerCovers = 0,
            stillNeeded = 0,
            vendor = false,
            vendorPrice = 0,
            vendorStackSize = 1,
            vendorSource = nil,
            auctionPrice = 0,
            auctionSource = nil,
            auctionPriced = false,
            auctionCost = 0,
            qualityVariants = reagent.qualityVariants,
            minQualityItemID = reagent.minQualityItemID,
            minQualityItemName = reagent.minQualityItemName,
            maxQualityItemID = reagent.maxQualityItemID,
            maxQualityItemName = reagent.maxQualityItemName,
            key = key,
        }
        model.byKey[key] = entry
        table.insert(model.reagents, entry)
    else
        entry.itemID = entry.itemID or reagent.itemID
        if (not entry.item or entry.item == "Unknown") and reagent.name then
            entry.item = reagent.name
        end
        entry.slot = entry.slot or reagent.slot
        if type(reagent.qualityVariants) == "table" then
            entry.qualityVariants = entry.qualityVariants or {}
            for itemID, name in pairs(reagent.qualityVariants) do
                entry.qualityVariants[itemID] = name
            end
        end
        if reagent.minQualityItemID and (not entry.minQualityItemID or reagent.minQualityItemID < entry.minQualityItemID) then
            entry.minQualityItemID = reagent.minQualityItemID
            entry.minQualityItemName = reagent.minQualityItemName or reagent.name
        end
        if reagent.maxQualityItemID and (not entry.maxQualityItemID or reagent.maxQualityItemID > entry.maxQualityItemID) then
            entry.maxQualityItemID = reagent.maxQualityItemID
            entry.maxQualityItemName = reagent.maxQualityItemName or reagent.name
        end
    end
    return entry
end

local function NormalizeStatus(status)
    status = status and tostring(status):lower() or nil
    if status == "all" or status == "some" or status == "none" then
        return status
    end
    return nil
end

local function GetPlayerInventoryCounts(itemID, itemName)
    if CPP.GetInventoryCounts then
        local counts = CPP.GetInventoryCounts(itemID, itemName)
        if type(counts) == "table" then
            return counts
        end
    end

    return {
        bags = 0,
        bank = 0,
        reagentBank = 0,
        warbandBank = 0,
        total = 0,
        source = "Inventory helper unavailable",
    }
end


local function ToNumber(value)
    return tonumber(value) or 0
end

local function ClampNonNegative(value)
    value = ToNumber(value)
    if value < 0 then
        return 0
    end
    return value
end

local function MergeReagents(required, supplied, blizzardStatus)
    blizzardStatus = NormalizeStatus(blizzardStatus)
    local model = {
        requiredSource = required and required.source or nil,
        suppliedSource = supplied and supplied.source or nil,
        requiredFound = required and required.found or false,
        suppliedFound = supplied and supplied.found or false,
        requiredError = required and required.errorText or nil,
        suppliedError = supplied and supplied.errorText or nil,
        patronFallback = nil,
        reagents = {},
        byKey = {},
        totalRequired = 0,
        totalPatron = 0,
        totalMissing = 0,
        totalPlayer = 0,
        totalPlayerBags = 0,
        totalPlayerBank = 0,
        totalPlayerReagentBank = 0,
        totalPlayerWarbandBank = 0,
        totalPlayerCovers = 0,
        totalStillNeeded = 0,
        totalVendorReagents = 0,
        totalVendorStillNeeded = 0,
        totalNonVendorStillNeeded = 0,
        totalAuctionPricedReagents = 0,
        totalAuctionPricedNeed = 0,
        totalAuctionUnknownNeed = 0,
        totalAuctionCost = 0,
        totalVendorCost = 0,
        totalKnownCost = 0,
        totalCostUnknownNeed = 0,
        vendorCacheSummary = CPP.GetVendorReagentCacheSummary and CPP.GetVendorReagentCacheSummary() or nil,
        auctionCacheSummary = CPP.GetAuctionPriceCacheSummary and CPP.GetAuctionPriceCacheSummary() or nil,
    }

    if required and type(required.reagents) == "table" then
        for _, reagent in ipairs(required.reagents) do
            local entry = EnsureModelEntry(model, reagent)
            entry.required = entry.required + (reagent.count or 0)
        end
    end

    local suppliedCount = 0
    if supplied and type(supplied.reagents) == "table" then
        for _, reagent in ipairs(supplied.reagents) do
            local count = reagent.count or 0
            if count > 0 then
                suppliedCount = suppliedCount + count
            end

            -- Patron supplied reagents can arrive as a different quality itemID,
            -- and their option.reagents table index is not always the required
            -- schematic slot. Apply them to existing required entries by reagent
            -- name/family first, then only create a standalone supplied row if no
            -- required reagent with that name exists.
            local remaining = count
            local matches = FindEntriesByName(model, reagent.name)
            if matches then
                for _, entry in ipairs(matches) do
                    if remaining <= 0 then
                        break
                    end

                    local capacity = math.max((entry.required or 0) - (entry.patron or 0), 0)
                    if capacity > 0 then
                        local applied = math.min(remaining, capacity)
                        entry.patron = entry.patron + applied
                        remaining = remaining - applied
                    end
                end

                if remaining > 0 and matches[1] then
                    matches[1].patron = (matches[1].patron or 0) + remaining
                    remaining = 0
                end
            end

            if remaining > 0 or not matches then
                local entry = EnsureModelEntry(model, reagent)
                entry.patron = entry.patron + remaining
            end
        end
    end

    -- Blizzard's native row status is the authoritative signal for rows marked
    -- All. Testing showed order.option.reagents can still contain only a partial
    -- supplied list on these rows, so the fallback must override partial data too.
    if blizzardStatus == "all" then
        model.patronFallback = "Blizzard status: All"
        model.suppliedFound = true
        for _, entry in ipairs(model.reagents) do
            entry.patron = entry.required or 0
        end
    end

    for _, entry in ipairs(model.reagents) do
        entry.missing = math.max((entry.required or 0) - (entry.patron or 0), 0)

        local inventory = nil
        if CPP.GetInventoryCountsForReagent then
            inventory = CPP.GetInventoryCountsForReagent(entry, entry.item)
        end
        if type(inventory) ~= "table" then
            inventory = GetPlayerInventoryCounts(entry.itemID, entry.item)
        end
        entry.playerBags = ClampNonNegative(inventory.bags)
        entry.playerBank = ClampNonNegative(inventory.bank)
        entry.playerReagentBank = ClampNonNegative(inventory.reagentBank)
        entry.playerWarbandBank = ClampNonNegative(inventory.warbandBank)
        entry.playerInventorySource = inventory.source
        entry.playerInventorySourceItem = inventory.sourceItem

        -- Derive the usable player total from the visible split counts instead
        -- of trusting a single API aggregate. This keeps the diagnostic split and
        -- the coverage math in sync, and prevents stale/partial aggregate values
        -- from leaving Still Needed unchanged after bank/reagent/warband counts
        -- are discovered.
        local playerTotal = entry.playerBags + entry.playerBank + entry.playerReagentBank + entry.playerWarbandBank
        local aggregateTotal = ClampNonNegative(inventory.total)
        if aggregateTotal > playerTotal then
            playerTotal = aggregateTotal
        end

        entry.player = playerTotal
        entry.playerCovers = math.min(ClampNonNegative(entry.missing), ClampNonNegative(entry.player))
        entry.stillNeeded = math.max(ClampNonNegative(entry.missing) - ClampNonNegative(entry.playerCovers), 0)

        local vendorInfo = CPP.GetVendorReagentInfo and CPP.GetVendorReagentInfo(entry.itemID, entry.item) or nil
        entry.vendor = vendorInfo and vendorInfo.isVendor == true or false
        entry.vendorPrice = vendorInfo and vendorInfo.price or 0
        entry.vendorStackSize = vendorInfo and vendorInfo.stackSize or 1
        entry.vendorSource = vendorInfo and vendorInfo.source or nil
        entry.vendorUnitPrice = 0
        if entry.vendor and (entry.vendorPrice or 0) > 0 then
            local stackSize = math.max(tonumber(entry.vendorStackSize) or 1, 1)
            entry.vendorUnitPrice = math.ceil((entry.vendorPrice or 0) / stackSize)
        end
        entry.vendorCost = entry.vendor and ((entry.stillNeeded or 0) * (entry.vendorUnitPrice or 0)) or 0

        local auctionInfo = CPP.GetAuctionPriceInfo and CPP.GetAuctionPriceInfo(entry.itemID, entry.item) or nil
        entry.auctionPriced = auctionInfo and auctionInfo.hasPrice == true or false
        entry.auctionPrice = auctionInfo and auctionInfo.price or 0
        entry.auctionSource = auctionInfo and auctionInfo.source or nil
        entry.auctionCost = (not entry.vendor and entry.auctionPriced) and ((entry.stillNeeded or 0) * (entry.auctionPrice or 0)) or 0

        model.totalRequired = model.totalRequired + (entry.required or 0)
        model.totalPatron = model.totalPatron + (entry.patron or 0)
        model.totalMissing = model.totalMissing + (entry.missing or 0)
        model.totalPlayer = model.totalPlayer + (entry.player or 0)
        model.totalPlayerBags = model.totalPlayerBags + (entry.playerBags or 0)
        model.totalPlayerBank = model.totalPlayerBank + (entry.playerBank or 0)
        model.totalPlayerReagentBank = model.totalPlayerReagentBank + (entry.playerReagentBank or 0)
        model.totalPlayerWarbandBank = model.totalPlayerWarbandBank + (entry.playerWarbandBank or 0)
        model.totalPlayerCovers = model.totalPlayerCovers + (entry.playerCovers or 0)
        model.totalStillNeeded = model.totalStillNeeded + (entry.stillNeeded or 0)

        if entry.vendor then
            model.totalVendorReagents = model.totalVendorReagents + 1
            model.totalVendorStillNeeded = model.totalVendorStillNeeded + (entry.stillNeeded or 0)
            model.totalVendorCost = model.totalVendorCost + (entry.vendorCost or 0)
        else
            model.totalNonVendorStillNeeded = model.totalNonVendorStillNeeded + (entry.stillNeeded or 0)
            if entry.auctionPriced then
                model.totalAuctionPricedReagents = model.totalAuctionPricedReagents + 1
                model.totalAuctionPricedNeed = model.totalAuctionPricedNeed + (entry.stillNeeded or 0)
                model.totalAuctionCost = model.totalAuctionCost + (entry.auctionCost or 0)
            else
                model.totalAuctionUnknownNeed = model.totalAuctionUnknownNeed + (entry.stillNeeded or 0)
            end
        end

        model.totalKnownCost = model.totalVendorCost + model.totalAuctionCost
        model.totalCostUnknownNeed = model.totalAuctionUnknownNeed
    end

    table.sort(model.reagents, SortReagents)
    model.byKey = nil
    return model
end

function CPP.GetPatronPalRecipeID(order)
    return GetRecipeID(order)
end

function CPP.BuildUnifiedReagentModel(order, recipeID, blizzardStatus)
    recipeID = recipeID or GetRecipeID(order)
    local isRecraft = type(order) == "table" and order.isRecraft == true
    local required = CollectRequiredFromSchematic(recipeID, isRecraft)
    local supplied = CollectPatronSuppliedFromOrder(order)
    local model = MergeReagents(required, supplied, blizzardStatus)

    if CPP.GetRecipeKnownStatus then
        local known, source = CPP.GetRecipeKnownStatus(order, recipeID)
        model.recipeKnown = known
        model.recipeKnownSource = source
    else
        model.recipeKnown = nil
        model.recipeKnownSource = "unavailable"
    end

    return model
end
