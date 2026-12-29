local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local function TryGetItemCount(item, includeBank, includeReagentBank, includeAccountBank)
    if not item then
        return nil
    end

    includeBank = includeBank and true or false
    includeReagentBank = includeReagentBank and true or false
    includeAccountBank = includeAccountBank and true or false

    if C_Item and C_Item.GetItemCount then
        local ok, value = pcall(C_Item.GetItemCount, item, includeBank, false, includeReagentBank, includeAccountBank)
        if ok and type(value) == "number" then
            return value
        end
    end

    if GetItemCount then
        local ok, value = pcall(GetItemCount, item, includeBank, false, includeReagentBank, includeAccountBank)
        if ok and type(value) == "number" then
            return value
        end
    end

    return nil
end

local function ClampDiff(total, previous)
    total = tonumber(total) or 0
    previous = tonumber(previous) or 0
    return math.max(total - previous, 0)
end

local function CountStorageForItem(item)
    local bags = TryGetItemCount(item, false, false, false) or 0
    local bagsAndBank = TryGetItemCount(item, true, false, false)
    local bagsBankAndReagent = TryGetItemCount(item, true, true, false)
    local allStorage = TryGetItemCount(item, true, true, true)

    bagsAndBank = type(bagsAndBank) == "number" and math.max(bagsAndBank, bags) or bags
    bagsBankAndReagent = type(bagsBankAndReagent) == "number" and math.max(bagsBankAndReagent, bagsAndBank) or bagsAndBank
    allStorage = type(allStorage) == "number" and math.max(allStorage, bagsBankAndReagent) or bagsBankAndReagent

    local bank = ClampDiff(bagsAndBank, bags)
    local reagentBank = ClampDiff(bagsBankAndReagent, bagsAndBank)
    local warbandBank = ClampDiff(allStorage, bagsBankAndReagent)

    return {
        bags = bags,
        bank = bank,
        reagentBank = reagentBank,
        warbandBank = warbandBank,
        total = allStorage,
        source = "GetItemCount include flags",
    }
end

local function EmptyCounts(source)
    return {
        bags = 0,
        bank = 0,
        reagentBank = 0,
        warbandBank = 0,
        total = 0,
        source = source or "No item",
    }
end


local function AddCountTotals(target, counts)
    if type(target) ~= "table" or type(counts) ~= "table" then
        return
    end

    target.bags = (target.bags or 0) + (counts.bags or 0)
    target.bank = (target.bank or 0) + (counts.bank or 0)
    target.reagentBank = (target.reagentBank or 0) + (counts.reagentBank or 0)
    target.warbandBank = (target.warbandBank or 0) + (counts.warbandBank or 0)
    target.total = (target.total or 0) + (counts.total or 0)
end

function CPP.GetInventoryCountsForReagent(reagent, fallbackName)
    if type(reagent) ~= "table" then
        return CPP.GetInventoryCounts(nil, fallbackName)
    end

    local total = EmptyCounts("Quality-family inventory count")
    local seen = {}
    local added = false

    local function AddItem(item)
        if not item then
            return
        end

        local numeric = tonumber(item)
        if numeric then
            item = numeric
        end

        local key = tostring(item)
        if seen[key] then
            return
        end
        seen[key] = true
        added = true

        AddCountTotals(total, CountStorageForItem(item))
    end

    AddItem(reagent.itemID)
    AddItem(reagent.minQualityItemID)
    AddItem(reagent.maxQualityItemID)

    if type(reagent.qualityVariants) == "table" then
        for itemID in pairs(reagent.qualityVariants) do
            AddItem(itemID)
        end
    end

    if not added then
        return CPP.GetInventoryCounts(nil, reagent.item or reagent.name or fallbackName)
    end

    -- If the schematic exposed quality itemIDs that are not yet cached by the
    -- client, fall back to the reagent family name instead of reporting zero.
    if (total.total or 0) <= 0 then
        local name = reagent.item or reagent.name or fallbackName
        if name and name ~= "" and name ~= "Unknown" then
            local byName = CPP.GetInventoryCounts(nil, name)
            if type(byName) == "table" and (byName.total or 0) > 0 then
                byName.source = "Name fallback after quality-family count"
                return byName
            end
        end
    end

    total.source = "Quality-family inventory count"
    total.sourceItem = "qualityVariants"
    return total
end

function CPP.GetInventoryCounts(itemID, itemName)
    local counts

    if itemID then
        counts = CountStorageForItem(itemID)
        counts.sourceItem = "itemID"
    end

    -- Reagent quality families can be represented by a specific quality itemID
    -- even though the order row shows a shared reagent name. Only use the name
    -- fallback when the exact itemID reports nothing, so counts are not doubled.
    if (not counts or (counts.total or 0) <= 0) and itemName and itemName ~= "" and itemName ~= "Unknown" then
        counts = CountStorageForItem(itemName)
        counts.sourceItem = "name"
    end

    return counts or EmptyCounts("Unavailable")
end
