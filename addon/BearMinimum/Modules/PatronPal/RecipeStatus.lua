-- PatronPal recipe learned-state and Blizzard recipe tracking helpers.
local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local TRACKING_SCHEMA_VERSION = 1
local PROFESSION_SOURCE = "professionRecipe"
local PATRON_SOURCE = "patronOrders"
local CUSTOMER_ORDER_SOURCE = "customerOrderRecipe"

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end

local function FirstBoolean(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "boolean" then
            return value
        end
    end
    return nil
end

local function PositiveInteger(value)
    local ok, number = pcall(tonumber, value)
    if not ok or not number or number <= 0 then return nil end
    return math.floor(number)
end

local function CopyQualityVariants(variants)
    if type(variants) ~= "table" then return nil end
    local copied = {}
    for itemID, name in pairs(variants) do
        copied[itemID] = name
    end
    return copied
end

local function CopyBuyEntries(entries)
    if type(entries) ~= "table" then return nil end
    local copied = {}
    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            local rawNeed = tonumber(entry.rawNeed or entry.quantity or entry.count or 0) or 0
            if rawNeed > 0 then
                copied[#copied + 1] = {
                    itemID = entry.itemID,
                    name = entry.name or entry.itemName or entry.item,
                    tier = entry.tier,
                    rawNeed = rawNeed,
                    quantity = rawNeed,
                    count = rawNeed,
                    orders = tonumber(entry.orders or 0) or 0,
                    patronProvided = math.max(tonumber(entry.patronProvided or entry.patron or 0) or 0, 0),
                    minQualityItemID = entry.minQualityItemID,
                    minQualityItemName = entry.minQualityItemName,
                    maxQualityItemID = entry.maxQualityItemID,
                    maxQualityItemName = entry.maxQualityItemName,
                    qualityVariants = CopyQualityVariants(entry.qualityVariants),
                }
            end
        end
    end
    return copied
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

local function GetOrderLearnedFlag(order)
    if type(order) ~= "table" then
        return nil
    end

    local option = order.option
    return FirstBoolean(
        order.learned,
        order.isLearned,
        order.recipeLearned,
        order.isRecipeLearned,
        order.unlocked,
        order.isUnlocked,
        type(option) == "table" and option.learned or nil,
        type(option) == "table" and option.isLearned or nil,
        type(option) == "table" and option.recipeLearned or nil,
        type(option) == "table" and option.isRecipeLearned or nil,
        type(option) == "table" and option.unlocked or nil,
        type(option) == "table" and option.isUnlocked or nil
    )
end

local function GetRecipeInfo(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID or not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then
        return nil
    end

    local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    if ok and type(info) == "table" then return info end
    return nil
end

local function GetRecipeInfoLearnedFlag(recipeID)
    local info = GetRecipeInfo(recipeID)
    if not info then return nil end

    -- Patron-order eligibility follows the recipeInfo learned fields exposed
    -- for the order recipe. Keep this separate from the profession helper so
    -- a profession API signal cannot mark an unlearned Patron recipe eligible.
    return FirstBoolean(
        info.learned, info.isLearned, info.recipeLearned,
        info.isRecipeLearned, info.unlocked, info.isUnlocked
    )
end

local function GetProfessionLearnedFlag(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return nil end
    if C_TradeSkillUI and type(C_TradeSkillUI.IsRecipeProfessionLearned) == "function" then
        local ok, learned = pcall(C_TradeSkillUI.IsRecipeProfessionLearned, recipeID)
        if ok and type(learned) == "boolean" then return learned end
    end
    return GetRecipeInfoLearnedFlag(recipeID)
end

local function GetRecipeName(recipeID, fallback)
    if type(fallback) == "string" and fallback ~= "" then return fallback end
    local info = GetRecipeInfo(recipeID)
    if info and type(info.name) == "string" and info.name ~= "" then return info.name end
    return "Recipe " .. tostring(recipeID or "unknown")
end

local function CharacterStorageKey()
    if type(UnitGUID) == "function" then
        local ok, guid = pcall(UnitGUID, "player")
        if ok and type(guid) == "string" and guid ~= "" then return guid end
    end

    local name = type(UnitName) == "function" and UnitName("player") or "Unknown"
    local realm = type(GetRealmName) == "function" and GetRealmName() or "Unknown"
    return tostring(realm or "Unknown") .. ":" .. tostring(name or "Unknown")
end

local function TrackingCharacterDB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.PatronPal = BearMinimumDB.craft.PatronPal or {}

    local root = BearMinimumDB.craft.PatronPal.recipeTracking
    if type(root) ~= "table" then
        root = {}
        BearMinimumDB.craft.PatronPal.recipeTracking = root
    end
    root.version = TRACKING_SCHEMA_VERSION
    root.characters = type(root.characters) == "table" and root.characters or {}

    local key = CharacterStorageKey()
    local character = root.characters[key]
    if type(character) ~= "table" then
        character = {}
        root.characters[key] = character
    end
    character.recipes = type(character.recipes) == "table" and character.recipes or {}
    character.name = type(UnitName) == "function" and UnitName("player") or character.name
    character.realm = type(GetRealmName) == "function" and GetRealmName() or character.realm
    character.updatedAt = type(time) == "function" and time() or 0
    return character
end

local function RecalculateTrackingEntry(entry)
    if type(entry) ~= "table" then return end
    local total = 0
    local sourceCount = 0
    if type(entry.sources) == "table" then
        for _, source in pairs(entry.sources) do
            if type(source) == "table" then
                total = total + (PositiveInteger(source.quantity) or 0)
                sourceCount = sourceCount + 1
            end
        end
    end
    entry.quantity = total
    entry.sourceCount = sourceCount
    entry.updatedAt = type(time) == "function" and time() or 0
end

local function StoreTrackingMetadata(recipeID, sourceKey, quantity, details)
    recipeID = PositiveInteger(recipeID)
    quantity = PositiveInteger(quantity)
    if not recipeID or not quantity or type(sourceKey) ~= "string" or sourceKey == "" then return false end

    local character = TrackingCharacterDB()
    local entry = character.recipes[recipeID]
    if type(entry) ~= "table" then
        entry = { recipeID = recipeID, sources = {} }
        character.recipes[recipeID] = entry
    end
    entry.sources = type(entry.sources) == "table" and entry.sources or {}
    entry.name = GetRecipeName(recipeID, details and details.name)

    local source = {
        quantity = quantity,
        updatedAt = type(time) == "function" and time() or 0,
    }
    if type(details) == "table" then
        if details.minimumQuality ~= nil then source.minimumQuality = details.minimumQuality end
        if details.isRecraft ~= nil then source.isRecraft = details.isRecraft == true end
        if details.orderCount ~= nil then source.orderCount = PositiveInteger(details.orderCount) or quantity end
        if type(details.buyEntries) == "table" then source.buyEntries = CopyBuyEntries(details.buyEntries) end
        if type(details.trackingEntries) == "table" then source.trackingEntries = CopyBuyEntries(details.trackingEntries) end
    end
    entry.sources[sourceKey] = source
    RecalculateTrackingEntry(entry)
    if type(CPP.ScheduleRecipeTrackerQuantityRefresh) == "function" then
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end
    return true
end

local function IsRecipeTracked(recipeID, isRecraft)
    if not C_TradeSkillUI or type(C_TradeSkillUI.IsRecipeTracked) ~= "function" then
        return nil
    end
    local ok, tracked = pcall(C_TradeSkillUI.IsRecipeTracked, recipeID, isRecraft == true)
    if ok and type(tracked) == "boolean" then return tracked end
    return nil
end

local function RequestBlizzardRecipeTracking(recipeID, isRecraft)
    recipeID = PositiveInteger(recipeID)
    isRecraft = isRecraft == true
    if not recipeID or not C_TradeSkillUI or type(C_TradeSkillUI.SetRecipeTracked) ~= "function" then
        return false
    end

    if IsRecipeTracked(recipeID, isRecraft) == true then return true end

    local ok = pcall(C_TradeSkillUI.SetRecipeTracked, recipeID, true, isRecraft)
    if not ok then return false end

    -- Retail can apply tracked-state changes after the SetRecipeTracked call
    -- returns. A successful request is enough to commit BearMinimum metadata;
    -- requiring a same-stack IsRecipeTracked readback can drop the Buy queue.
    return true
end

function CPP.GetAllRecipeTrackingMetadata()
    return TrackingCharacterDB().recipes
end

function CPP.RemoveRecipeTrackingMetadata(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return false end
    local recipes = TrackingCharacterDB().recipes
    local removed = false
    if recipes[recipeID] ~= nil then
        recipes[recipeID] = nil
        removed = true
    end
    local stringKey = tostring(recipeID)
    if recipes[stringKey] ~= nil then
        recipes[stringKey] = nil
        removed = true
    end
    if removed and type(CPP.ScheduleRecipeTrackerQuantityRefresh) == "function" then
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end
    return removed
end

function CPP.RemoveRecipeTrackingSource(recipeID, sourceKey)
    recipeID = PositiveInteger(recipeID)
    if not recipeID or type(sourceKey) ~= "string" or sourceKey == "" then
        return false, false
    end

    local recipes = TrackingCharacterDB().recipes
    local entry = recipes[recipeID]
    local entryKey = recipeID
    if type(entry) ~= "table" then
        entryKey = tostring(recipeID)
        entry = recipes[entryKey]
    end
    if type(entry) ~= "table" or type(entry.sources) ~= "table" or type(entry.sources[sourceKey]) ~= "table" then
        return false, false
    end

    entry.sources[sourceKey] = nil
    RecalculateTrackingEntry(entry)

    local removedRecipe = false
    if (tonumber(entry.sourceCount or 0) or 0) <= 0 or (tonumber(entry.quantity or 0) or 0) <= 0 then
        recipes[entryKey] = nil
        recipes[recipeID] = nil
        recipes[tostring(recipeID)] = nil
        removedRecipe = true
    end

    if type(CPP.ScheduleRecipeTrackerQuantityRefresh) == "function" then
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end
    return true, removedRecipe
end

function CPP.UpdateRecipeTrackingSourceEntries(recipeID, sourceKey, entries, quantity, details)
    recipeID = PositiveInteger(recipeID)
    if not recipeID or type(sourceKey) ~= "string" or sourceKey == "" then return false end
    local recipes = TrackingCharacterDB().recipes
    local entry = recipes[recipeID]
    if type(entry) ~= "table" or type(entry.sources) ~= "table" then return false end
    local source = entry.sources[sourceKey]
    if type(source) ~= "table" then return false end
    if quantity ~= nil then source.quantity = PositiveInteger(quantity) or source.quantity end
    if type(details) == "table" then
        if details.minimumQuality ~= nil then source.minimumQuality = details.minimumQuality end
        if details.orderCount ~= nil then source.orderCount = PositiveInteger(details.orderCount) or source.quantity end
        if type(details.trackingEntries) == "table" then source.trackingEntries = CopyBuyEntries(details.trackingEntries) end
    end
    if type(entries) == "table" then source.buyEntries = CopyBuyEntries(entries) end
    source.updatedAt = type(time) == "function" and time() or 0
    RecalculateTrackingEntry(entry)
    if type(CPP.ScheduleRecipeTrackerQuantityRefresh) == "function" then
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end
    return true
end

local function GetBlizzardTrackedRecipeSet(isRecraft)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipesTracked) ~= "function" then
        return nil
    end

    local ok, trackedRecipes = pcall(C_TradeSkillUI.GetRecipesTracked, isRecraft == true)
    if not ok or type(trackedRecipes) ~= "table" then
        return nil
    end

    local trackedSet = {}
    for _, value in pairs(trackedRecipes) do
        local trackedRecipeID = PositiveInteger(value)
        if trackedRecipeID then trackedSet[trackedRecipeID] = true end
    end
    return trackedSet
end

local function ReconcileTrackingMetadataFromBlizzard(anchorRecipeID, isRecraft)
    anchorRecipeID = PositiveInteger(anchorRecipeID)
    isRecraft = isRecraft == true
    if not anchorRecipeID then return false end

    -- GetRecipesTracked is context-sensitive on Retail. Only trust a snapshot
    -- taken immediately after BearMinimum successfully tracks a known anchor
    -- recipe and the anchor is present in that same snapshot. Reconcile only
    -- BearMinimum sources from the same normal/recraft tracking lane.
    local trackedSet = GetBlizzardTrackedRecipeSet(isRecraft)
    if type(trackedSet) ~= "table" or trackedSet[anchorRecipeID] ~= true then
        return false
    end

    local recipes = TrackingCharacterDB().recipes
    local staleSources = {}
    for recipeKey, entry in pairs(recipes) do
        local storedRecipeID = PositiveInteger(type(entry) == "table" and entry.recipeID or recipeKey)
        if storedRecipeID and trackedSet[storedRecipeID] ~= true and type(entry) == "table" and type(entry.sources) == "table" then
            for sourceKey, source in pairs(entry.sources) do
                if type(source) == "table" and (source.isRecraft == true) == isRecraft then
                    staleSources[#staleSources + 1] = { recipeID = storedRecipeID, sourceKey = sourceKey }
                end
            end
        end
    end
    for _, stale in ipairs(staleSources) do
        CPP.RemoveRecipeTrackingSource(stale.recipeID, stale.sourceKey)
    end
    return true
end

local function BuildCommitResult(ok, recipeID, sourceKey, errorText)
    return {
        ok = ok == true,
        recipeID = PositiveInteger(recipeID),
        sourceKey = sourceKey,
        error = errorText,
    }
end

local function ValidateTrackingSourceCommit(recipeID, sourceKey, expectedRecipeID, isRecraft)
    recipeID = PositiveInteger(recipeID)
    expectedRecipeID = PositiveInteger(expectedRecipeID) or recipeID
    if not recipeID or not expectedRecipeID or type(sourceKey) ~= "string" or sourceKey == "" then return false end

    local entry = TrackingCharacterDB().recipes[recipeID]
    if type(entry) ~= "table" or PositiveInteger(entry.recipeID or recipeID) ~= expectedRecipeID then return false end
    local source = type(entry.sources) == "table" and entry.sources[sourceKey] or nil
    if type(source) ~= "table" then return false end
    if isRecraft ~= nil and (source.isRecraft == true) ~= (isRecraft == true) then return false end
    return true
end

local function CommitRecipeTrackingSource(request)
    if type(request) ~= "table" then return BuildCommitResult(false, nil, nil, "invalid-request") end

    local recipeID = PositiveInteger(request.recipeID)
    local sourceKey = request.sourceKey
    local quantity = PositiveInteger(request.quantity)
    local expectedRecipeID = PositiveInteger(request.expectedRecipeID) or recipeID
    local isRecraft = type(request.details) == "table" and request.details.isRecraft == true

    if not recipeID or not expectedRecipeID then return BuildCommitResult(false, recipeID, sourceKey, "missing-recipe") end
    if type(sourceKey) ~= "string" or sourceKey == "" then return BuildCommitResult(false, recipeID, sourceKey, "missing-source") end
    if not quantity then return BuildCommitResult(false, recipeID, sourceKey, "missing-quantity") end

    if not RequestBlizzardRecipeTracking(recipeID, isRecraft) then
        return BuildCommitResult(false, recipeID, sourceKey, "blizzard-tracking-failed")
    end
    if not StoreTrackingMetadata(recipeID, sourceKey, quantity, request.details) then
        return BuildCommitResult(false, recipeID, sourceKey, "metadata-store-failed")
    end

    ReconcileTrackingMetadataFromBlizzard(recipeID, isRecraft)

    if not ValidateTrackingSourceCommit(recipeID, sourceKey, expectedRecipeID, isRecraft) then
        return BuildCommitResult(false, recipeID, sourceKey, "commit-validation-failed")
    end

    return BuildCommitResult(true, recipeID, sourceKey, nil)
end

function CPP.ValidateRecipeTrackingCommit(recipeID, sourceKey, expectedRecipeID, isRecraft)
    return ValidateTrackingSourceCommit(recipeID, sourceKey, expectedRecipeID, isRecraft)
end

local function TrackRecipe(recipeID, sourceKey, quantity, details, expectedRecipeID)
    local result = CommitRecipeTrackingSource({
        recipeID = recipeID,
        sourceKey = sourceKey,
        quantity = quantity,
        details = details,
        expectedRecipeID = expectedRecipeID or recipeID,
    })
    DiagnosticEvent("tracking", result.ok and "track_committed" or "track_rejected", {
        recipeID = result.recipeID or recipeID,
        source = result.sourceKey or sourceKey,
        quantity = quantity,
        isRecraft = type(details) == "table" and details.isRecraft == true,
        reason = result.error or "ok",
    })
    return result.ok == true, result
end

function CPP.GetRecipeKnownStatus(order, recipeID)
    local orderFlag = GetOrderLearnedFlag(order)
    if type(orderFlag) == "boolean" then
        return orderFlag, "order"
    end

    recipeID = recipeID or GetRecipeID(order)
    local recipeInfoFlag = GetRecipeInfoLearnedFlag(recipeID)
    if type(recipeInfoFlag) == "boolean" then
        return recipeInfoFlag, "C_TradeSkillUI.GetRecipeInfo"
    end

    -- Unknown is intentionally nil. Display code may remain permissive, while
    -- recipe tracking uses a conservative confirmed-learned gate.
    return nil, "unknown"
end

function CPP.TrackSelectedProfessionRecipe(selection, buyEntries)
    if type(selection) ~= "table" then
        DiagnosticEvent("tracking", "track_rejected", { source = PROFESSION_SOURCE, reason = "invalid-selection" })
        return false
    end
    local recipeID = PositiveInteger(selection.recipeID)
    local quantity = PositiveInteger(selection.quantity) or 1
    local learned = recipeID and GetProfessionLearnedFlag(recipeID) or nil
    if not recipeID or learned ~= true then
        DiagnosticEvent("tracking", "track_rejected", {
            recipeID = recipeID or 0,
            source = PROFESSION_SOURCE,
            quantity = quantity,
            reason = not recipeID and "missing-recipe" or (learned == false and "recipe-unlearned" or "recipe-learned-unknown"),
        })
        return false
    end

    return TrackRecipe(recipeID, PROFESSION_SOURCE, quantity, {
        name = selection.itemName,
        minimumQuality = selection.minimumQuality,
        buyEntries = buyEntries,
    }, recipeID)
end

function CPP.TrackSelectedCustomerOrderRecipe(selection, buyEntries, trackingEntries)
    if type(selection) ~= "table" then
        DiagnosticEvent("tracking", "track_rejected", { source = CUSTOMER_ORDER_SOURCE, reason = "invalid-selection" })
        return false
    end
    local recipeID = PositiveInteger(selection.recipeID)
    local quantity = PositiveInteger(selection.quantity) or 1
    if not recipeID then
        DiagnosticEvent("tracking", "track_rejected", { source = CUSTOMER_ORDER_SOURCE, quantity = quantity, reason = "missing-recipe" })
        return false
    end

    return TrackRecipe(recipeID, CUSTOMER_ORDER_SOURCE, quantity, {
        name = selection.itemName,
        minimumQuality = selection.minimumQuality,
        isRecraft = selection.isRecraft == true,
        buyEntries = buyEntries,
        trackingEntries = trackingEntries,
    }, recipeID)
end

local function RequestBlizzardRecipeUntracking(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID or not C_TradeSkillUI or type(C_TradeSkillUI.SetRecipeTracked) ~= "function" then
        return false
    end
    return pcall(C_TradeSkillUI.SetRecipeTracked, recipeID, false, false) == true
end

local function RemovePatronTrackingSource(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return false end
    local entry = CPP.GetRecipeTrackingMetadata(recipeID)
    local source = type(entry) == "table" and type(entry.sources) == "table" and entry.sources[PATRON_SOURCE] or nil
    if type(source) ~= "table" then return false end

    local removedSource, removedRecipe = CPP.RemoveRecipeTrackingSource(recipeID, PATRON_SOURCE)
    if removedSource and removedRecipe then RequestBlizzardRecipeUntracking(recipeID) end
    return removedSource == true
end

function CPP.TrackCurrentPatronOrderRecipes(snapshots)
    if type(CPP.GetCurrentPatronOrderInfos) ~= "function" or type(CPP.GetPatronPalRecipeID) ~= "function" then
        return 0
    end

    if type(snapshots) ~= "table" and type(CPP.BuildCurrentPatronRecipeTrackingSnapshots) == "function" then
        local ok, built = pcall(CPP.BuildCurrentPatronRecipeTrackingSnapshots)
        if ok and type(built) == "table" then snapshots = built end
    end

    local orderInfos = CPP.GetCurrentPatronOrderInfos()
    if type(orderInfos) ~= "table" then return 0 end

    local requests = {}
    for _, info in ipairs(orderInfos) do
        local order = type(info) == "table" and (info.order or info) or nil
        local orderID = type(CPP.GetPatronTrackingOrderID) == "function"
            and CPP.GetPatronTrackingOrderID(order)
            or nil
        local suppressed = orderID and type(CPP.IsPatronOrderSuppressedAfterFulfillment) == "function"
            and CPP.IsPatronOrderSuppressedAfterFulfillment(orderID) == true
        if type(order) == "table" and suppressed ~= true then
            local recipeID = PositiveInteger(CPP.GetPatronPalRecipeID(order))
            if recipeID then
                local request = requests[recipeID]
                if not request then
                    request = {
                        recipeID = recipeID,
                        count = 0,
                        learned = 0,
                        unlearned = 0,
                        unknown = 0,
                    }
                    requests[recipeID] = request
                end

                request.count = request.count + 1
                local known = CPP.GetRecipeKnownStatus and select(1, CPP.GetRecipeKnownStatus(order, recipeID)) or nil
                if known == true then
                    request.learned = request.learned + 1
                elseif known == false then
                    request.unlearned = request.unlearned + 1
                else
                    request.unknown = request.unknown + 1
                end
            end
        end
    end

    local trackedCount = 0
    for recipeID, request in pairs(requests) do
        local confirmedLearned = request.count > 0
            and request.learned == request.count
            and request.unlearned == 0
            and request.unknown == 0

        local snapshot = type(snapshots) == "table" and snapshots[recipeID] or nil
        -- Keep every unfulfilled Patron order tracked. Purchase entries omit
        -- Patron-supplied reagents; tracking entries retain the full requirement
        -- plus its Patron-provided coverage for objective-tracker rendering.
        if confirmedLearned and type(snapshot) == "table" and TrackRecipe(recipeID, PATRON_SOURCE, request.count, {
            name = snapshot.name,
            orderCount = request.count,
            buyEntries = snapshot.entries,
            trackingEntries = snapshot.trackingEntries,
        }, recipeID) then
            trackedCount = trackedCount + 1
        end
    end
    return trackedCount
end

function CPP.GetRecipeTrackingMetadata(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return nil end
    local character = TrackingCharacterDB()
    return character.recipes[recipeID]
end

-- Patron fulfillment reconciliation. Blizzard exposes the exact Patron orderID
-- to ClaimOrder/FulfillOrder. Complete Order calls FulfillOrder, so suppress that
-- exact order immediately and rebuild only its recipe from the remaining rows.
local PATRON_ORDER_TYPE = 3
local PATRON_ORDER_TYPE_FIELDS = { "Npc", "NPC", "Patron" }
local PATRON_FULFILLMENT_RETRY_DELAYS = { 0.35, 0.85, 1.25, 1.85, 2.75, 4.50, 7.00 }
local PATRON_FULFILLMENT_SUPPRESSION_SECONDS = 30
local PATRON_CLAIM_RESOLVE_DELAYS = { 0.05, 0.35 }
local patronFulfillmentClaims = {}
local patronFulfillmentSuppressions = {}
local patronFulfillmentHooksInstalled = false
local patronFulfillmentDriver

local function LifecycleNow()
    if type(GetTime) == "function" then
        local ok, value = pcall(GetTime)
        if ok and type(value) == "number" then return value end
    end
    return 0
end

function CPP.IsPatronOrderSuppressedAfterFulfillment(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID then return false end
    local suppressedAt = tonumber(patronFulfillmentSuppressions[orderID])
    if not suppressedAt then return false end
    if LifecycleNow() - suppressedAt > PATRON_FULFILLMENT_SUPPRESSION_SECONDS then
        patronFulfillmentSuppressions[orderID] = nil
        return false
    end
    return true
end

local function SuppressFulfilledPatronOrder(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID then return false end
    patronFulfillmentSuppressions[orderID] = LifecycleNow()
    return true
end

local function PatronOrderID(order)
    if type(order) ~= "table" then return nil end
    local option = type(order.option) == "table" and order.option or nil
    return PositiveInteger(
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
end

local function IsPatronOrderType(orderType)
    if tonumber(orderType) == PATRON_ORDER_TYPE then return true end
    local enum = _G and _G.Enum and _G.Enum.CraftingOrderType or nil
    if type(enum) == "table" then
        for _, field in ipairs(PATRON_ORDER_TYPE_FIELDS) do
            if enum[field] ~= nil and enum[field] == orderType then return true end
        end
    end
    return false
end

local function FindVisiblePatronOrderByID(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID or type(CPP.GetCurrentPatronOrderInfos) ~= "function" then return nil end
    local infos = CPP.GetCurrentPatronOrderInfos()
    for _, info in ipairs(type(infos) == "table" and infos or {}) do
        local order = type(info) == "table" and (info.order or info) or nil
        if PatronOrderID(order) == orderID then return order end
    end
    return nil
end

local function CurrentClaimedOrder()
    if not C_CraftingOrders or type(C_CraftingOrders.GetClaimedOrder) ~= "function" then return nil end
    local ok, order = pcall(C_CraftingOrders.GetClaimedOrder)
    if ok and type(order) == "table" then return order end
    return nil
end

local function ConfirmedPatronOrderByID(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID then return nil end

    local function Confirm(order)
        if type(order) ~= "table" then return nil end
        local option = type(order.option) == "table" and order.option or nil
        local orderType = order.orderType or (option and option.orderType)
        if PatronOrderID(order) == orderID and IsPatronOrderType(orderType) then return order end
        return nil
    end

    local order = Confirm(FindVisiblePatronOrderByID(orderID))
    if order then return order end

    return Confirm(CurrentClaimedOrder())
end

local function PatronRecipeID(order)
    if type(order) ~= "table" then return nil end
    return PositiveInteger(
        type(CPP.GetPatronPalRecipeID) == "function"
            and CPP.GetPatronPalRecipeID(order)
            or GetRecipeID(order)
    )
end

local function ResolveClaimRecipe(claim)
    if type(claim) ~= "table" then return nil end
    if PositiveInteger(claim.recipeID) then return claim.recipeID end

    local order = FindVisiblePatronOrderByID(claim.orderID)
    if type(order) == "table" then
        claim.recipeID = PatronRecipeID(order)
    end

    if not claim.recipeID then
        local claimedOrder = CurrentClaimedOrder()
        local claimedOrderID = PatronOrderID(claimedOrder)
        if claimedOrder and (not claimedOrderID or claimedOrderID == claim.orderID) then
            claim.recipeID = PatronRecipeID(claimedOrder)
        end
    end

    return PositiveInteger(claim.recipeID)
end

local function RefreshAfterPatronFulfillment(patronSnapshots)
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true, patronSnapshots)
    end
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
    if type(CPP.ScheduleRecipeTrackerQuantityRefresh) == "function" then
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end
    if type(CPP_ScheduleUpdate) == "function" then CPP_ScheduleUpdate() end
end

local function FinishPatronFulfillmentClaim(claim)
    if type(claim) ~= "table" then return end
    patronFulfillmentClaims[claim.orderID] = nil
end

local function ApplyPatronFulfillmentSnapshot(claim, recipeID, snapshot, allSnapshots)
    local entry = CPP.GetRecipeTrackingMetadata(recipeID)
    local source = type(entry) == "table"
        and type(entry.sources) == "table"
        and entry.sources[PATRON_SOURCE]
        or nil
    if type(source) ~= "table" then
        FinishPatronFulfillmentClaim(claim)
        return true
    end

    local remainingCount = type(snapshot) == "table" and PositiveInteger(snapshot.count) or nil

    if remainingCount then
        if type(CPP.UpdateRecipeTrackingSourceEntries) ~= "function"
            or CPP.UpdateRecipeTrackingSourceEntries(
                recipeID,
                PATRON_SOURCE,
                snapshot.entries,
                remainingCount,
                {
                    orderCount = remainingCount,
                    trackingEntries = snapshot.trackingEntries,
                }
            ) ~= true
        then
            return false
        end
    else
        RemovePatronTrackingSource(recipeID)
    end

    RefreshAfterPatronFulfillment(allSnapshots)
    FinishPatronFulfillmentClaim(claim)
    return true
end

local function ReconcilePatronFulfillmentClaim(claim)
    if type(claim) ~= "table" or not claim.fulfilledAt then return false end
    local recipeID = ResolveClaimRecipe(claim)
    if not recipeID then return false end

    -- The order list is hidden while Blizzard shows the claimed-order detail.
    -- Its accessor returns an empty collection in that state, which is not a
    -- trustworthy "zero remaining orders" snapshot. Wait for the full Patron
    -- list to be visible and settled before changing this recipe's tracking.
    if type(CPP.IsCurrentPatronOrderListVisible) ~= "function"
        or CPP.IsCurrentPatronOrderListVisible() ~= true
    then
        return false
    end
    if type(CPP.IsPatronOrderDataSettling) == "function"
        and CPP.IsPatronOrderDataSettling() == true
    then
        return false
    end

    -- FulfillOrder is the Complete Order action. Suppress its exact orderID
    -- while rebuilding the settled list. If another order uses the same recipe,
    -- its own row and reagent model remain in the replacement snapshot.
    if CPP.IsPatronOrderSuppressedAfterFulfillment(claim.orderID) == true
        and type(CPP.BuildCurrentPatronRecipeTrackingSnapshots) == "function"
    then
        local ok, snapshots = pcall(CPP.BuildCurrentPatronRecipeTrackingSnapshots)
        if ok and type(snapshots) == "table" then
            return ApplyPatronFulfillmentSnapshot(claim, recipeID, snapshots[recipeID], snapshots)
        end
    end

    -- Fallback for an unavailable immediate snapshot: wait until Blizzard's
    -- refreshed list no longer contains the exact fulfilled order.
    if FindVisiblePatronOrderByID(claim.orderID) then return false end

    local snapshots = type(CPP.BuildCurrentPatronRecipeTrackingSnapshots) == "function"
        and CPP.BuildCurrentPatronRecipeTrackingSnapshots()
        or nil
    if type(snapshots) ~= "table" then return false end
    return ApplyPatronFulfillmentSnapshot(claim, recipeID, snapshots[recipeID], snapshots)
end

local function AttemptPendingPatronFulfillments()
    for _, claim in pairs(patronFulfillmentClaims) do
        if type(claim) == "table" and claim.fulfilledAt then
            ReconcilePatronFulfillmentClaim(claim)
        end
    end
end

local function SchedulePatronFulfillmentAttempts(claim)
    if type(claim) ~= "table" then return end
    claim.generation = (tonumber(claim.generation) or 0) + 1
    local generation = claim.generation
    local function Attempt()
        if patronFulfillmentClaims[claim.orderID] ~= claim or claim.generation ~= generation then return end
        ReconcilePatronFulfillmentClaim(claim)
    end
    for _, delay in ipairs(PATRON_FULFILLMENT_RETRY_DELAYS) do
        C_Timer.After(delay, Attempt)
    end
end

local function RecordPatronClaim(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID then return end
    local order = ConfirmedPatronOrderByID(orderID)
    if not order then return end
    local claim = patronFulfillmentClaims[orderID] or { orderID = orderID }
    claim.claimedAt = LifecycleNow()
    claim.fulfilledAt = nil
    claim.recipeID = PatronRecipeID(order)
    patronFulfillmentClaims[orderID] = claim
    ResolveClaimRecipe(claim)

    local function ResolveIfCurrent()
        if patronFulfillmentClaims[orderID] == claim then ResolveClaimRecipe(claim) end
    end
    for _, delay in ipairs(PATRON_CLAIM_RESOLVE_DELAYS) do
        C_Timer.After(delay, ResolveIfCurrent)
    end
end

local function RecordPatronFulfillment(orderID)
    orderID = PositiveInteger(orderID)
    if not orderID then return end
    local claim = patronFulfillmentClaims[orderID]
    if not claim then
        local order = ConfirmedPatronOrderByID(orderID)
        if not order then return end
        claim = {
            orderID = orderID,
            recipeID = PatronRecipeID(order),
        }
    end
    patronFulfillmentClaims[orderID] = claim
    ResolveClaimRecipe(claim)
    claim.fulfilledAt = LifecycleNow()
    SuppressFulfilledPatronOrder(orderID)
    if ReconcilePatronFulfillmentClaim(claim) ~= true then
        SchedulePatronFulfillmentAttempts(claim)
    end
end

local function ClearPatronClaim(orderID)
    orderID = PositiveInteger(orderID)
    if orderID then
        patronFulfillmentClaims[orderID] = nil
        patronFulfillmentSuppressions[orderID] = nil
    end
end

local function InstallPatronFulfillmentHooks()
    if patronFulfillmentHooksInstalled then return true end
    local api = _G and _G.C_CraftingOrders or nil
    if type(api) ~= "table" or type(hooksecurefunc) ~= "function" then return false end
    if type(api.ClaimOrder) ~= "function" or type(api.FulfillOrder) ~= "function" then return false end

    local claimOK = pcall(hooksecurefunc, api, "ClaimOrder", function(orderID)
        RecordPatronClaim(orderID)
    end)
    local fulfillOK = pcall(hooksecurefunc, api, "FulfillOrder", function(orderID)
        RecordPatronFulfillment(orderID)
    end)
    if not claimOK or not fulfillOK then return false end

    if type(api.ReleaseOrder) == "function" then
        pcall(hooksecurefunc, api, "ReleaseOrder", function(orderID) ClearPatronClaim(orderID) end)
    end
    if type(api.CancelOrder) == "function" then
        pcall(hooksecurefunc, api, "CancelOrder", function(orderID) ClearPatronClaim(orderID) end)
    end
    patronFulfillmentHooksInstalled = true
    return true
end

patronFulfillmentDriver = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_LOGIN",
    "ADDON_LOADED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_LIST_UPDATE",
}) do
    pcall(patronFulfillmentDriver.RegisterEvent, patronFulfillmentDriver, eventName)
end
patronFulfillmentDriver:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED"
        and addonName ~= "Blizzard_Professions"
        and addonName ~= "Blizzard_ProfessionsTemplates"
    then
        return
    end
    InstallPatronFulfillmentHooks()
    C_Timer.After(0.05, AttemptPendingPatronFulfillments)
    C_Timer.After(0.45, AttemptPendingPatronFulfillments)
end)
InstallPatronFulfillmentHooks()

-- Blizzard's tracked-list query can be empty outside the Professions context.
-- Observe the exact successful untrack call instead, remove only that recipe's
-- BearMinimum metadata, and rebuild the queue from the remaining metadata.
local untrackHookInstalled = false
local untrackQueueRefreshPending = false
local untrackHookDriver

local function RefreshTrackedBuyQueueAfterUntrack()
    untrackQueueRefreshPending = false
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true)
    end
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
end

local function ScheduleTrackedBuyQueueRefreshAfterUntrack()
    if untrackQueueRefreshPending then return end
    untrackQueueRefreshPending = true
    C_Timer.After(0.05, RefreshTrackedBuyQueueAfterUntrack)
end

local function RemoveRecipeTrackingLane(recipeID, isRecraft)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return false end
    local entry = CPP.GetRecipeTrackingMetadata(recipeID)
    if type(entry) ~= "table" or type(entry.sources) ~= "table" then return false end

    local sourceKeys = {}
    for sourceKey, source in pairs(entry.sources) do
        if type(source) == "table" and (source.isRecraft == true) == (isRecraft == true) then
            sourceKeys[#sourceKeys + 1] = sourceKey
        end
    end

    local removed = false
    for _, sourceKey in ipairs(sourceKeys) do
        local removedSource = CPP.RemoveRecipeTrackingSource(recipeID, sourceKey)
        removed = removedSource == true or removed
    end
    return removed
end

local function InstallRecipeUntrackHook()
    if untrackHookInstalled then return true end
    if not C_TradeSkillUI or type(C_TradeSkillUI.SetRecipeTracked) ~= "function" or type(hooksecurefunc) ~= "function" then
        return false
    end

    hooksecurefunc(C_TradeSkillUI, "SetRecipeTracked", function(recipeID, tracked, isRecraft)
        if tracked ~= false then return end
        if RemoveRecipeTrackingLane(recipeID, isRecraft) then
            ScheduleTrackedBuyQueueRefreshAfterUntrack()
        end
    end)
    untrackHookInstalled = true
    return true
end

untrackHookDriver = CreateFrame("Frame")
for _, eventName in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "TRADE_SKILL_SHOW" }) do
    pcall(untrackHookDriver.RegisterEvent, untrackHookDriver, eventName)
end
untrackHookDriver:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "Blizzard_Professions" and addonName ~= "Blizzard_ProfessionsTemplates" then
        return
    end
    InstallRecipeUntrackHook()
end)
InstallRecipeUntrackHook()
