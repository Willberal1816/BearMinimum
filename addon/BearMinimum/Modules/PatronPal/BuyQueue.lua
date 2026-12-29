local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end
BearMinimum.PatronPal = CPP


local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
end


local CAPTURE_WARNING_TEXT = "Items captured for purchase, open the Auction House"
local captureWarningFrame = nil
local captureWarningText = nil
local captureWarningSerial = 0

local function EnsureCaptureWarningFrame()
    if captureWarningFrame or not UIParent or not CreateFrame then
        return captureWarningFrame
    end

    captureWarningFrame = CreateFrame("Frame", "BearMinimumItemsCapturedAuctionWarningFrame", UIParent)
    captureWarningFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    captureWarningFrame:SetSize(900, 80)
    captureWarningFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
    captureWarningFrame:EnableMouse(false)
    captureWarningFrame:Hide()

    captureWarningText = captureWarningFrame:CreateFontString(nil, "OVERLAY")
    captureWarningText:SetPoint("CENTER", captureWarningFrame, "CENTER", 0, 0)
    captureWarningText:SetWidth(880)
    captureWarningText:SetJustifyH("CENTER")
    captureWarningText:SetJustifyV("MIDDLE")
    captureWarningText:SetTextColor(1, 0.05, 0.05, 1)
    if STANDARD_TEXT_FONT then
        captureWarningText:SetFont(STANDARD_TEXT_FONT, 30, "OUTLINE")
    elseif GameFontNormalHuge then
        captureWarningText:SetFontObject(GameFontNormalHuge)
    end

    return captureWarningFrame
end

function CPP.ShowItemsCapturedAuctionWarning()
    local frame = EnsureCaptureWarningFrame()
    if not frame or not captureWarningText then
        Print(CAPTURE_WARNING_TEXT)
        return
    end

    captureWarningSerial = captureWarningSerial + 1
    local serial = captureWarningSerial
    captureWarningText:SetText(CAPTURE_WARNING_TEXT)
    frame:SetAlpha(1)
    frame:Show()

    if C_Timer and C_Timer.After then
        C_Timer.After(3, function()
            if serial == captureWarningSerial and captureWarningFrame then
                captureWarningFrame:Hide()
            end
        end)
    end
end

local function NormalizeName(name)
    if not name or name == "" or name == "Unknown" then
        return nil
    end
    return tostring(name)
end


local function FirstNumber(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "number" then
            return value
        end
    end
    return nil
end

local function GetNestedField(object, ...)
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

local function GetOrderOutputQuality(order)
    if type(order) ~= "table" then
        return nil
    end

    local option = type(order.option) == "table" and order.option or nil
    local item = type(order.item) == "table" and order.item or nil
    local outputItem = type(order.outputItem) == "table" and order.outputItem or nil
    local resultItem = type(order.resultItem) == "table" and order.resultItem or nil

    return FirstNumber(
        order.quality,
        order.qualityTier,
        order.minQuality,
        order.minimumQuality,
        order.outputQuality,
        order.outputItemQuality,
        order.itemQuality,
        GetNestedField(option, "quality", "qualityTier", "minQuality", "minimumQuality", "outputQuality", "outputItemQuality", "itemQuality"),
        GetNestedField(item, "quality", "qualityTier", "minQuality", "minimumQuality", "outputQuality", "outputItemQuality", "itemQuality"),
        GetNestedField(outputItem, "quality", "qualityTier", "minQuality", "minimumQuality", "outputQuality", "outputItemQuality", "itemQuality"),
        GetNestedField(resultItem, "quality", "qualityTier", "minQuality", "minimumQuality", "outputQuality", "outputItemQuality", "itemQuality")
    )
end

local function GetOrderMaxQuality(order)
    if type(order) ~= "table" then
        return nil
    end

    local option = type(order.option) == "table" and order.option or nil
    local item = type(order.item) == "table" and order.item or nil
    local outputItem = type(order.outputItem) == "table" and order.outputItem or nil
    local resultItem = type(order.resultItem) == "table" and order.resultItem or nil

    return FirstNumber(
        order.maxQuality,
        order.maximumQuality,
        order.numQualityTiers,
        order.numQualities,
        GetNestedField(option, "maxQuality", "maximumQuality", "numQualityTiers", "numQualities"),
        GetNestedField(item, "maxQuality", "maximumQuality", "numQualityTiers", "numQualities"),
        GetNestedField(outputItem, "maxQuality", "maximumQuality", "numQualityTiers", "numQualities"),
        GetNestedField(resultItem, "maxQuality", "maximumQuality", "numQualityTiers", "numQualities")
    )
end

local function OrderLooksMaxRank(order)
    local outputQuality = GetOrderOutputQuality(order)
    if not outputQuality then
        return false
    end

    local maxQuality = GetOrderMaxQuality(order)
    if maxQuality and outputQuality >= maxQuality then
        return true
    end

    -- If Blizzard does not expose maxQuality, only treat rank 5+ as clearly
    -- max-rank. Rank 3 can also mean item rarity on some objects, so avoid
    -- forcing max-rank materials unless the maxQuality comparison above was
    -- available.
    return outputQuality >= 5
end

local function CountQualityVariants(reagent)
    local count = 0
    if reagent and type(reagent.qualityVariants) == "table" then
        for _ in pairs(reagent.qualityVariants) do
            count = count + 1
        end
    end
    return count
end

local function ResolveShoppingReagent(reagent, order)
    local itemID = reagent and (reagent.minQualityItemID or reagent.itemID) or nil
    local name = NormalizeName(reagent and (reagent.minQualityItemName or reagent.item))
    local tier = nil

    -- CraftCache keeps reagent tier information so the future native AH buy
    -- flow can choose the intended reagent quality. Full profession-skill
    -- simulation is intentionally not attempted here. For normal orders,
    -- request Tier 1. If the order exposes a clear max-rank quality signal,
    -- use the highest known reagent tier for that family. Single-quality or
    -- no-quality reagents keep Tier unset.
    local variantCount = CountQualityVariants(reagent)
    if variantCount > 1 then
        tier = 1
    end

    if OrderLooksMaxRank(order) and reagent and reagent.maxQualityItemID then
        itemID = reagent.maxQualityItemID
        name = NormalizeName(reagent.maxQualityItemName) or name
        if variantCount > 1 then
            tier = math.max(variantCount, 1)
        end
    end

    return itemID, name, tier
end


local function ClampNonNegative(value)
    value = tonumber(value) or 0
    if value < 0 then return 0 end
    return value
end

local function GetOwnedTotalFromCounts(counts)
    if type(counts) ~= "table" then
        return 0, "inventory counts unavailable"
    end

    local bags = ClampNonNegative(counts.bags)
    local bank = ClampNonNegative(counts.bank)
    local reagentBank = ClampNonNegative(counts.reagentBank)
    local warbandBank = ClampNonNegative(counts.warbandBank)
    local splitTotal = bags + bank + reagentBank + warbandBank
    local aggregateTotal = ClampNonNegative(counts.total)
    return math.max(splitTotal, aggregateTotal), counts.source or "GetItemCount include flags"
end

local function GetCraftUsableOwnedTotal(entry)
    if CPP.GetInventoryCountsForReagent then
        local ok, counts = pcall(CPP.GetInventoryCountsForReagent, entry, entry and entry.name)
        if ok and type(counts) == "table" then
            return GetOwnedTotalFromCounts(counts)
        end
    end

    if CPP.GetInventoryCounts and type(entry) == "table" then
        local ok, counts = pcall(CPP.GetInventoryCounts, entry.itemID, entry.name)
        if ok and type(counts) == "table" then
            return GetOwnedTotalFromCounts(counts)
        end
    end
    return 0, "inventory counts unavailable"
end

local function AddQualityInfo(entry, reagent)
    if type(entry) ~= "table" or type(reagent) ~= "table" then
        return
    end

    entry.qualityVariants = entry.qualityVariants or {}
    local function AddVariant(itemID, name)
        if itemID then
            local numeric = tonumber(itemID)
            if numeric then
                itemID = numeric
            end
            entry.qualityVariants[itemID] = name or entry.name
        end
    end

    AddVariant(reagent.itemID, reagent.item)
    AddVariant(reagent.minQualityItemID, reagent.minQualityItemName)
    AddVariant(reagent.maxQualityItemID, reagent.maxQualityItemName)

    if type(reagent.qualityVariants) == "table" then
        for itemID, name in pairs(reagent.qualityVariants) do
            AddVariant(itemID, name)
        end
    end

    entry.minQualityItemID = entry.minQualityItemID or reagent.minQualityItemID
    entry.minQualityItemName = entry.minQualityItemName or reagent.minQualityItemName
    entry.maxQualityItemID = entry.maxQualityItemID or reagent.maxQualityItemID
    entry.maxQualityItemName = entry.maxQualityItemName or reagent.maxQualityItemName
end

local function AddNeededReagent(totals, reagent, order, orderCount)
    if type(reagent) ~= "table" then
        return
    end

    -- Aggregate the post-patron missing amount first, then subtract player
    -- storage once per reagent family after all visible Patron Orders have been
    -- counted. Using per-order stillNeeded here double-spends the same bank/bag
    -- stack across multiple visible orders and can under-buy shared reagents.
    local need = tonumber(reagent.missing or reagent.stillNeeded or 0) or 0
    if need <= 0 then
        return
    end

    -- CraftCache buy queues are for Auction House purchases. Vendor-only
    -- reagents remain tracked in PatronPal diagnostics/costs, but are not pushed
    -- into the Auction buy queue.
    if reagent.vendor == true then
        return
    end

    local itemID, name, tier = ResolveShoppingReagent(reagent, order)
    if not name then
        return
    end

    local key
    if itemID then
        key = "item:" .. tostring(itemID)
    else
        key = "name:" .. name:lower()
    end
    if tier then
        key = key .. ":tier:" .. tostring(tier)
    end

    local entry = totals[key]
    if not entry then
        entry = {
            name = name,
            itemID = itemID,
            quantity = 0,
            rawNeed = 0,
            orders = 0,
            tier = tier,
        }
        totals[key] = entry
    end

    entry.quantity = entry.quantity + need
    entry.rawNeed = (entry.rawNeed or 0) + need
    entry.orders = (entry.orders or 0) + (orderCount or 1)
    entry.itemID = entry.itemID or itemID
    entry.tier = entry.tier or tier
    AddQualityInfo(entry, reagent)
end

local function AddTrackingReagent(totals, reagent, order, orderCount)
    if type(totals) ~= "table" or type(reagent) ~= "table" then return end

    -- Tracker rows represent the full recipe requirement, not just what the
    -- player must buy. A standalone supplied row can have patron > required,
    -- so retain the larger value rather than dropping a Patron-provided item.
    local required = math.max(
        tonumber(reagent.required or 0) or 0,
        tonumber(reagent.patron or 0) or 0,
        0
    )
    if required <= 0 then return end
    local patronProvided = math.min(required, math.max(tonumber(reagent.patron or 0) or 0, 0))

    local itemID, name, tier = ResolveShoppingReagent(reagent, order)
    if not name then return end

    local key = itemID and ("item:" .. tostring(itemID)) or ("name:" .. name:lower())
    if tier then key = key .. ":tier:" .. tostring(tier) end

    local entry = totals[key]
    if not entry then
        entry = {
            name = name,
            itemID = itemID,
            quantity = 0,
            rawNeed = 0,
            patronProvided = 0,
            orders = 0,
            tier = tier,
        }
        totals[key] = entry
    end

    entry.quantity = entry.quantity + required
    entry.rawNeed = entry.rawNeed + required
    entry.patronProvided = entry.patronProvided + patronProvided
    entry.orders = entry.orders + (orderCount or 1)
    entry.itemID = entry.itemID or itemID
    entry.tier = entry.tier or tier
    AddQualityInfo(entry, reagent)
end

local function ApplyCraftUsableStorageToTotals(totals)
    if type(totals) ~= "table" then return end
    for _, entry in pairs(totals) do
        local need = ClampNonNegative(entry.rawNeed or entry.quantity)
        local owned, source = GetCraftUsableOwnedTotal(entry)
        entry.rawNeed = need
        entry.storageBaselineQuantity = owned
        entry.ownedAtCapture = owned
        entry.storageSource = source
        entry.storageAdjusted = true
        entry.quantity = math.max(need - owned, 0)
    end
end


local function SortEntries(entries)
    table.sort(entries, function(a, b)
        return tostring(a.name or "") < tostring(b.name or "")
    end)
end

local function EntryKey(entry)
    if type(entry) ~= "table" then return nil end
    local itemID = tonumber(entry.itemID or 0) or 0
    local name = tostring(entry.name or entry.itemName or entry.item or "")
    if itemID <= 0 and name == "" then return nil end
    local key = itemID > 0 and ("item:" .. tostring(itemID)) or ("name:" .. name:lower())
    if entry.tier then key = key .. ":tier:" .. tostring(entry.tier) end
    return key
end

local function AddSnapshotEntry(totals, snapshot)
    if type(totals) ~= "table" or type(snapshot) ~= "table" then return end
    local rawNeed = ClampNonNegative(snapshot.rawNeed or snapshot.quantity or snapshot.count)
    if rawNeed <= 0 then return end
    local key = EntryKey(snapshot)
    if not key then return end

    local entry = totals[key]
    if not entry then
        entry = {
            name = snapshot.name or snapshot.itemName or snapshot.item,
            itemID = snapshot.itemID,
            tier = snapshot.tier,
            quantity = 0,
            rawNeed = 0,
            orders = 0,
            source = "Tracked Recipes",
        }
        totals[key] = entry
    end

    entry.rawNeed = (entry.rawNeed or 0) + rawNeed
    entry.quantity = entry.rawNeed
    entry.orders = (entry.orders or 0) + math.max(tonumber(snapshot.orders or 0) or 0, 1)
    entry.itemID = entry.itemID or snapshot.itemID
    entry.tier = entry.tier or snapshot.tier
    AddQualityInfo(entry, snapshot)
end

local function RawEntriesFromTotals(totals)
    local entries = {}
    for _, entry in pairs(totals or {}) do
        local rawNeed = ClampNonNegative(entry.rawNeed or entry.quantity)
        if rawNeed > 0 then
            entry.rawNeed = rawNeed
            entry.quantity = rawNeed
            entry.count = rawNeed
            entry.storageAdjusted = false
            entries[#entries + 1] = entry
        end
    end
    SortEntries(entries)
    return entries
end

local function BuildSnapshotPurchaseEntries(snapshot)
    local totals = {}
    if type(snapshot) == "table" then
        for _, entry in ipairs(type(snapshot.entries) == "table" and snapshot.entries or {}) do
            AddSnapshotEntry(totals, entry)
        end
    end

    ApplyCraftUsableStorageToTotals(totals)
    local entries = {}
    for _, entry in pairs(totals) do
        if (tonumber(entry.quantity or 0) or 0) > 0 then
            entries[#entries + 1] = entry
        end
    end
    SortEntries(entries)
    return entries
end

function CPP.PatronTrackingSnapshotHasAHNeed(snapshot)
    local purchaseEntries = BuildSnapshotPurchaseEntries(snapshot)
    return #purchaseEntries > 0, purchaseEntries
end

local function RecipeName(recipeID)
    if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeInfo) == "function" then
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
            return info.name
        end
    end
    return nil
end

local function PatronSnapshotOrderID(order)
    if type(order) ~= "table" then return nil end
    local option = type(order.option) == "table" and order.option or nil
    local value = tonumber(
        order.orderID
        or order.orderId
        or order.orderGuid
        or order.orderGUID
        or order.craftingOrderID
        or order.craftingOrderId
        or (option and (
            option.orderID
            or option.orderId
            or option.orderGuid
            or option.orderGUID
            or option.craftingOrderID
            or option.craftingOrderId
        ))
    )
    if not value or value <= 0 then return nil end
    return math.floor(value)
end

function CPP.GetPatronTrackingOrderID(order)
    return PatronSnapshotOrderID(order)
end

function CPP.BuildCurrentPatronRecipeTrackingSnapshots(excludedOrderID)
    excludedOrderID = tonumber(excludedOrderID)
    if excludedOrderID and excludedOrderID > 0 then excludedOrderID = math.floor(excludedOrderID) else excludedOrderID = nil end

    local orderInfos = CPP.GetCurrentPatronOrderInfos and CPP.GetCurrentPatronOrderInfos() or {}
    local groups = {}

    for _, info in ipairs(orderInfos) do
        local order = type(info) == "table" and info.order or info
        local status = type(info) == "table" and info.blizzardStatus or nil
        local orderID = PatronSnapshotOrderID(order)
        local suppressed = orderID and type(CPP.IsPatronOrderSuppressedAfterFulfillment) == "function"
            and CPP.IsPatronOrderSuppressedAfterFulfillment(orderID) == true
        if type(order) == "table"
            and (not excludedOrderID or orderID ~= excludedOrderID)
            and suppressed ~= true
            and type(CPP.GetPatronPalRecipeID) == "function"
            and type(CPP.BuildUnifiedReagentModel) == "function"
        then
            local recipeID = tonumber(CPP.GetPatronPalRecipeID(order) or 0) or 0
            local known = recipeID > 0 and CPP.GetRecipeKnownStatus and select(1, CPP.GetRecipeKnownStatus(order, recipeID)) or nil
            if recipeID > 0 and known == true then
                local model = CPP.BuildUnifiedReagentModel(order, recipeID, status)
                if type(model) == "table" and type(model.reagents) == "table" then
                    local group = groups[recipeID]
                    if not group then
                        group = {
                            recipeID = recipeID,
                            name = RecipeName(recipeID),
                            count = 0,
                            purchaseTotals = {},
                            trackingTotals = {},
                        }
                        groups[recipeID] = group
                    end
                    group.count = group.count + 1
                    for _, reagent in ipairs(model.reagents) do
                        AddNeededReagent(group.purchaseTotals, reagent, order, 1)
                        AddTrackingReagent(group.trackingTotals, reagent, order, 1)
                    end
                end
            end
        end
    end

    local snapshots = {}
    for recipeID, group in pairs(groups) do
        local snapshot = {
            recipeID = recipeID,
            name = group.name,
            count = group.count,
            entries = RawEntriesFromTotals(group.purchaseTotals),
            trackingEntries = RawEntriesFromTotals(group.trackingTotals),
        }
        snapshot.hasAHNeed, snapshot.purchaseEntries = CPP.PatronTrackingSnapshotHasAHNeed(snapshot)
        snapshots[recipeID] = snapshot
    end
    return snapshots
end

function CPP.GetEnhancedDiagnosticsReagentState()
    local orderInfos = CPP.GetCurrentPatronOrderInfos and CPP.GetCurrentPatronOrderInfos() or {}
    local state = {
        orders = 0,
        recipes = 0,
        required = 0,
        patron = 0,
        missing = 0,
        ownedCover = 0,
        stillNeed = 0,
        vendorNeed = 0,
        unknownAH = 0,
    }
    local seenRecipes = {}
    local onlyRecipeID = nil
    local onlyOrderID = nil

    for _, info in ipairs(orderInfos) do
        local order = type(info) == "table" and (info.order or info) or nil
        local status = type(info) == "table" and info.blizzardStatus or nil
        local recipeID = type(order) == "table" and type(CPP.GetPatronPalRecipeID) == "function"
            and tonumber(CPP.GetPatronPalRecipeID(order) or 0) or 0
        if recipeID and recipeID > 0 and type(CPP.BuildUnifiedReagentModel) == "function" then
            local ok, model = pcall(CPP.BuildUnifiedReagentModel, order, recipeID, status)
            if ok and type(model) == "table" then
                state.orders = state.orders + 1
                recipeID = math.floor(recipeID)
                if not seenRecipes[recipeID] then
                    seenRecipes[recipeID] = true
                    state.recipes = state.recipes + 1
                    onlyRecipeID = state.recipes == 1 and recipeID or nil
                end
                local orderID = PatronSnapshotOrderID(order)
                onlyOrderID = state.orders == 1 and orderID or nil
                state.required = state.required + (tonumber(model.totalRequired or 0) or 0)
                state.patron = state.patron + (tonumber(model.totalPatron or 0) or 0)
                state.missing = state.missing + (tonumber(model.totalMissing or 0) or 0)
                state.ownedCover = state.ownedCover + (tonumber(model.totalPlayerCovers or 0) or 0)
                state.stillNeed = state.stillNeed + (tonumber(model.totalStillNeeded or 0) or 0)
                state.vendorNeed = state.vendorNeed + (tonumber(model.totalVendorStillNeeded or 0) or 0)
                state.unknownAH = state.unknownAH + (tonumber(model.totalAuctionUnknownNeed or 0) or 0)
            end
        end
    end

    state.recipeID = onlyRecipeID
    state.orderID = onlyOrderID
    return state
end

if BearMinimum.EnhancedDiagnostics and type(BearMinimum.EnhancedDiagnostics.RegisterDomainSnapshot) == "function" then
    BearMinimum.EnhancedDiagnostics:RegisterDomainSnapshot("patron.reagents", CPP.GetEnhancedDiagnosticsReagentState)
end

function CPP.BuildTrackedRecipeBuyEntries(patronSnapshots)
    local recipes = type(CPP.GetAllRecipeTrackingMetadata) == "function" and CPP.GetAllRecipeTrackingMetadata() or {}
    local freshPatron = type(patronSnapshots) == "table" and patronSnapshots
        or (type(CPP.BuildCurrentPatronRecipeTrackingSnapshots) == "function" and CPP.BuildCurrentPatronRecipeTrackingSnapshots() or {})
    local totals = {}
    local trackedRecipeCount = 0
    local trackedQuantity = 0

    -- Metadata is added only after BearMinimum successfully requests Blizzard
    -- tracking. Exact SetRecipeTracked(..., false) hooks remove individual
    -- recipes. Do not infer state here from GetRecipesTracked/IsRecipeTracked:
    -- those APIs can report an empty set while the Professions UI is closed.
    for recipeKey, recipe in pairs(recipes) do
        if type(recipe) == "table" and type(recipe.sources) == "table" then
            local recipeID = tonumber(recipe.recipeID or recipeKey)
            if recipeID then recipeID = math.floor(recipeID) end
            local contributed = false
            for sourceKey, source in pairs(recipe.sources) do
                if type(source) == "table" then
                    local sourceEntries = source.buyEntries
                    local sourceQuantity = tonumber(source.quantity or 0) or 0

                    if sourceKey == "patronOrders" and recipeID and type(freshPatron[recipeID]) == "table" then
                        local snapshot = freshPatron[recipeID]
                        sourceEntries = snapshot.entries
                        sourceQuantity = tonumber(snapshot.count or sourceQuantity) or sourceQuantity
                        if type(CPP.UpdateRecipeTrackingSourceEntries) == "function" then
                            local updateDetails = {
                                orderCount = sourceQuantity,
                            }
                            -- Patron snapshots can be context-limited while a customer-order
                            -- page is active. Never replace a verified exact tracking snapshot
                            -- with an empty one; preserve the stored Patron reagent rows until
                            -- PatronPal can rebuild a complete snapshot again.
                            if type(snapshot.trackingEntries) == "table" and #snapshot.trackingEntries > 0 then
                                updateDetails.trackingEntries = snapshot.trackingEntries
                            end
                            CPP.UpdateRecipeTrackingSourceEntries(recipeID, sourceKey, sourceEntries, sourceQuantity, updateDetails)
                        end
                    elseif sourceKey == "professionRecipe" and recipeID and type(sourceEntries) ~= "table" and type(CPP.BuildProfessionRecipeTrackingEntries) == "function" then
                        sourceEntries = CPP.BuildProfessionRecipeTrackingEntries(recipeID, sourceQuantity, source.minimumQuality, recipe.name)
                        if type(sourceEntries) == "table" and type(CPP.UpdateRecipeTrackingSourceEntries) == "function" then
                            CPP.UpdateRecipeTrackingSourceEntries(recipeID, sourceKey, sourceEntries, sourceQuantity, { minimumQuality = source.minimumQuality })
                        end
                    end

                    if type(sourceEntries) == "table" then
                        for _, entry in ipairs(sourceEntries) do AddSnapshotEntry(totals, entry) end
                        contributed = true
                    end
                end
            end

            if contributed then
                trackedRecipeCount = trackedRecipeCount + 1
                trackedQuantity = trackedQuantity + (tonumber(recipe.quantity or 0) or 0)
            end
        end
    end

    ApplyCraftUsableStorageToTotals(totals)
    local entries = {}
    for _, entry in pairs(totals) do
        if (tonumber(entry.quantity or 0) or 0) > 0 then entries[#entries + 1] = entry end
    end
    SortEntries(entries)
    return entries, trackedQuantity, trackedRecipeCount
end

function CPP.StageTrackedRecipesToCraftCacheBuy(sourceText, silent, patronSnapshots)
    if type(CCACHE_StageAuctionBuyEntries) ~= "function" then
        DiagnosticEvent("reagents", "queue_rejected", { reason = "craftcache-unavailable" })
        Print("CraftCache Auction buy queue is unavailable.")
        return false, 0, 0
    end

    local entries, trackedQuantity, trackedRecipeCount = CPP.BuildTrackedRecipeBuyEntries(patronSnapshots)
    local staged = CCACHE_StageAuctionBuyEntries(entries, trackedQuantity, sourceText or "Tracked Recipes", silent == true)
    DiagnosticEvent("reagents", (tonumber(staged or 0) or 0) > 0 and "queue_staged" or "queue_empty", {
        trackedRecipes = trackedRecipeCount,
        trackedQty = trackedQuantity,
        entries = #entries,
        staged = tonumber(staged or 0) or 0,
        silent = silent == true,
    })
    if not silent then
        if #entries > 0 then
            Print("Staged " .. tostring(staged or #entries) .. " reagents for " .. tostring(trackedRecipeCount) .. " tracked recipe" .. (trackedRecipeCount == 1 and "" or "s") .. ".")
        else
            Print("No AH-needed reagents remain for the currently tracked BearMinimum recipes.")
        end
    end
    return (tonumber(staged or 0) or 0) > 0, tonumber(staged or 0) or 0, trackedRecipeCount
end

function CPP.BuildCraftCacheBuyEntries()
    local orderInfos = CPP.GetCurrentPatronOrderInfos and CPP.GetCurrentPatronOrderInfos() or {}
    local totals = {}
    local orderTotal = 0

    for _, info in ipairs(orderInfos) do
        local order = type(info) == "table" and info.order or info
        local status = type(info) == "table" and info.blizzardStatus or nil
        if type(order) == "table" and CPP.BuildUnifiedReagentModel then
            local model = CPP.BuildUnifiedReagentModel(order, nil, status)
            orderTotal = orderTotal + 1
            -- Do not buy reagents for recipes the current character does not
            -- know. Unknown/nil is treated as eligible so orders are not skipped
            -- unless Blizzard/PatronPal can confirm they are unlearned.
            if type(model) == "table" and model.recipeKnown ~= false and type(model.reagents) == "table" then
                for _, reagent in ipairs(model.reagents) do
                    AddNeededReagent(totals, reagent, order, 1)
                end
            end
        end
    end

    ApplyCraftUsableStorageToTotals(totals)

    local entries = {}
    for _, entry in pairs(totals) do
        if (tonumber(entry.quantity or 0) or 0) > 0 then
            table.insert(entries, entry)
        end
    end
    SortEntries(entries)

    return entries, orderTotal
end


local patronStageGeneration = 0

local function ExecuteCurrentPatronOrderStage(generation)
    if generation ~= patronStageGeneration then return false end
    local snapshots = CPP.BuildCurrentPatronRecipeTrackingSnapshots()
    if type(CPP.TrackCurrentPatronOrderRecipes) == "function" then
        CPP.TrackCurrentPatronOrderRecipes(snapshots)
    end
    local captured = CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", false, snapshots)
    if captured and CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
    if CCACHE_RequestOpenPanelRefresh then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif CCACHE_RefreshOpenPanel then
        CCACHE_RefreshOpenPanel()
    end
    return true
end

function CPP.StageCurrentPatronOrdersToCraftCacheBuy()
    patronStageGeneration = patronStageGeneration + 1
    local generation = patronStageGeneration
    local delay = type(CPP.GetPatronOrderDataSettleDelay) == "function"
        and tonumber(CPP.GetPatronOrderDataSettleDelay() or 0) or 0

    if delay > 0 and C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay + 0.08, function()
            ExecuteCurrentPatronOrderStage(generation)
        end)
        return true
    end

    return ExecuteCurrentPatronOrderStage(generation)
end
