local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local BUTTON_TEXT = "CraftCache Buy"
local BUTTON_HEIGHT = 20
local BUTTON_MIN_WIDTH = 108
local BUTTON_TEXT_PADDING = 26
local UPDATE_DELAY = 0.08
local button
local quantityBox
local quantityLabel
local frame
local updateQueued = false
local hooksInstalled = false
local hookedFrames = {}
local hiddenTrackRecipeControls = {}
local trackRecipeAnchor

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
end

local SafeCall = BM_SafeCall

local function PositiveInteger(value)
    value = tonumber(value)
    if value and value > 0 then return math.floor(value) end
    return nil
end

local function ClampNonNegative(value)
    value = tonumber(value) or 0
    if value < 0 then return 0 end
    return value
end

local function SafeShown(object)
    if type(object) ~= "table" or type(object.IsShown) ~= "function" then return false end
    local ok, shown = pcall(object.IsShown, object)
    return ok and shown == true
end

local function SafeVisible(object)
    if type(object) ~= "table" or type(object.IsVisible) ~= "function" then return false end
    local ok, visible = pcall(object.IsVisible, object)
    return ok and visible == true
end

local function ProfessionsRoot()
    return _G.ProfessionsFrame
end

local function CraftingPage(root)
    root = root or ProfessionsRoot()
    if type(root) ~= "table" then return nil end
    return root.CraftingPage or root.craftingPage or root.CraftPage
end

local function SchematicForm(root)
    local page = CraftingPage(root)
    if type(page) ~= "table" then return nil end
    return page.SchematicForm or page.schematicForm or page.RecipeForm or page.RecipeDetails or page.Details
end

local function IsCraftingRecipePageVisible(root)
    root = root or ProfessionsRoot()
    local page = CraftingPage(root)
    local form = SchematicForm(root)
    return SafeShown(root) and SafeShown(page) and SafeVisible(page) and (not form or SafeVisible(form) or SafeShown(form))
end


local function SafeField(object, field)
    if (type(object) ~= "table" and type(object) ~= "userdata") or field == nil then return nil end
    local ok, value = pcall(function() return object[field] end)
    if ok then return value end
    return nil
end

local function SafeObjectName(object)
    local getName = SafeField(object, "GetName")
    if type(getName) ~= "function" then return nil end
    local ok, name = pcall(getName, object)
    if ok and type(name) == "string" then return name end
    return nil
end

local function SafeObjectType(object)
    local getObjectType = SafeField(object, "GetObjectType")
    if type(getObjectType) ~= "function" then return nil end
    local ok, objectType = pcall(getObjectType, object)
    if ok and type(objectType) == "string" then return objectType end
    return nil
end

local function SafeText(object)
    local getText = SafeField(object, "GetText")
    if type(getText) ~= "function" then return nil end
    local ok, text = pcall(getText, object)
    if ok and type(text) == "string" then return text end
    return nil
end

local function IsTrackRecipeText(text)
    if type(text) ~= "string" then return false end
    text = text:gsub("%s+", " "):match("^%s*(.-)%s*$") or text
    return text == "Track Recipe"
end

local function RememberHiddenTrackControl(object)
    if (type(object) ~= "table" and type(object) ~= "userdata") or hiddenTrackRecipeControls[object] then return end
    hiddenTrackRecipeControls[object] = SafeShown(object)
end

local function HideTrackControl(object)
    if type(object) ~= "table" and type(object) ~= "userdata" then return end
    RememberHiddenTrackControl(object)
    local hide = SafeField(object, "Hide")
    if type(hide) == "function" then pcall(hide, object) end
    local setAlpha = SafeField(object, "SetAlpha")
    if type(setAlpha) == "function" then pcall(setAlpha, object, 0) end
    local enableMouse = SafeField(object, "EnableMouse")
    if type(enableMouse) == "function" then pcall(enableMouse, object, false) end
    if not trackRecipeAnchor and type(SafeField(object, "SetPoint")) == "function" then trackRecipeAnchor = object end
end

local function RestoreTrackRecipeControls()
    for object, wasShown in pairs(hiddenTrackRecipeControls) do
        if type(object) == "table" or type(object) == "userdata" then
            local setAlpha = SafeField(object, "SetAlpha")
            if type(setAlpha) == "function" then pcall(setAlpha, object, 1) end
            local enableMouse = SafeField(object, "EnableMouse")
            if type(enableMouse) == "function" then pcall(enableMouse, object, true) end
            local show = SafeField(object, "Show")
            if wasShown and type(show) == "function" then pcall(show, object) end
        end
        hiddenTrackRecipeControls[object] = nil
    end
    trackRecipeAnchor = nil
end

local function CollectReturns(ok, ...)
    if not ok then return {} end
    return { ... }
end

local function HideTrackRecipeControls(root)
    root = root or ProfessionsRoot()
    local scanRoot = SchematicForm(root) or CraftingPage(root) or root
    if type(scanRoot) ~= "table" and type(scanRoot) ~= "userdata" then return end

    local visited = {}
    local scanned = 0

    local function scan(object, depth)
        if scanned > 220 or depth > 5 or (type(object) ~= "table" and type(object) ~= "userdata") or visited[object] then return end
        visited[object] = true
        scanned = scanned + 1

        local name = SafeObjectName(object)
        local objectType = SafeObjectType(object)
        local text = SafeText(object)
        local textObject = SafeField(object, "Text") or SafeField(object, "text") or SafeField(object, "Label") or SafeField(object, "label")
        local hasTrackText = IsTrackRecipeText(text) or IsTrackRecipeText(SafeText(textObject))
        local hasTrackName = type(name) == "string" and name:find("TrackRecipe", 1, true) ~= nil

        if hasTrackText then HideTrackControl(textObject) end
        if hasTrackText or hasTrackName or (objectType == "CheckButton" and hasTrackText) then HideTrackControl(object) end

        local getRegions = SafeField(object, "GetRegions")
        if type(getRegions) == "function" then
            local regions = CollectReturns(pcall(getRegions, object))
            for _, region in ipairs(regions) do
                if IsTrackRecipeText(SafeText(region)) then
                    HideTrackControl(region)
                    HideTrackControl(object)
                end
            end
        end

        local getChildren = SafeField(object, "GetChildren")
        if type(getChildren) == "function" then
            local children = CollectReturns(pcall(getChildren, object))
            for _, child in ipairs(children) do scan(child, depth + 1) end
        end

        for _, field in ipairs({ "TrackRecipe", "TrackRecipeCheckBox", "TrackRecipeCheckbox", "TrackRecipeCheckButton", "TrackRecipeButton", "TrackRecipeText", "TrackRecipeLabel" }) do
            local child = SafeField(object, field)
            if type(child) == "table" or type(child) == "userdata" then
                HideTrackControl(child)
                local childTextObject = SafeField(child, "Text") or SafeField(child, "text") or SafeField(child, "Label") or SafeField(child, "label")
                HideTrackControl(childTextObject)
                scan(child, depth + 1)
            end
        end
    end

    scan(scanRoot, 1)
end

local function ReadFirstNumber(object, fields)
    if type(object) ~= "table" then return nil end
    for _, field in ipairs(fields) do
        local ok, value = pcall(function() return object[field] end)
        local number = ok and PositiveInteger(value) or nil
        if number then return number end
    end
    return nil
end

local function ReadFirstString(object, fields)
    if type(object) ~= "table" then return nil end
    for _, field in ipairs(fields) do
        local ok, value = pcall(function() return object[field] end)
        if ok and type(value) == "string" and value ~= "" then return value end
    end
    return nil
end

local function CallGetterNumber(object, methodName)
    if type(object) ~= "table" or type(object[methodName]) ~= "function" then return nil end
    return PositiveInteger(SafeCall(object[methodName], object))
end

local function CallGetterTable(object, methodName)
    if type(object) ~= "table" or type(object[methodName]) ~= "function" then return nil end
    local value = SafeCall(object[methodName], object)
    if type(value) == "table" then return value end
    return nil
end

local function SearchObjectForField(root, fields, valueType, maxScan, maxDepth)
    local visited = {}
    local scanned = 0
    maxScan = maxScan or 360
    maxDepth = maxDepth or 7

    local function TryObject(object, depth)
        if scanned > maxScan or depth > maxDepth or type(object) ~= "table" or visited[object] then
            return nil
        end
        visited[object] = true
        scanned = scanned + 1

        local value
        if valueType == "number" then
            value = ReadFirstNumber(object, fields)
        elseif valueType == "string" then
            value = ReadFirstString(object, fields)
        end
        if value then return value end

        if valueType == "number" then
            for _, methodName in ipairs({ "GetRecipeID", "GetRecipeId", "GetSpellID", "GetSkillLineAbilityID" }) do
                value = CallGetterNumber(object, methodName)
                if value then return value end
            end
        end

        local recipeInfo = CallGetterTable(object, "GetRecipeInfo") or object.recipeInfo or object.selectedRecipeInfo
        if type(recipeInfo) == "table" then
            if valueType == "number" then
                value = ReadFirstNumber(recipeInfo, fields)
            elseif valueType == "string" then
                value = ReadFirstString(recipeInfo, fields)
            end
            if value then return value end
        end

        local schematic = CallGetterTable(object, "GetRecipeSchematic") or object.recipeSchematic or object.schematic
        if type(schematic) == "table" then
            if valueType == "number" then
                value = ReadFirstNumber(schematic, fields)
            elseif valueType == "string" then
                value = ReadFirstString(schematic, fields)
            end
            if value then return value end
        end

        local ok = pcall(function()
            for key, child in pairs(object) do
                if value then return end
                if type(child) == "table" and type(key) ~= "function" then
                    local keyText = tostring(key)
                    if keyText ~= "__index" and keyText ~= "parent" and keyText ~= "Parent" and keyText ~= "owner" and keyText ~= "Owner" then
                        value = TryObject(child, depth + 1)
                    end
                end
            end
        end)
        if ok and value then return value end
        return nil
    end

    return TryObject(root, 1)
end

local RECIPE_ID_FIELDS = {
    "recipeID", "recipeId", "selectedRecipeID", "selectedRecipeId", "currentRecipeID", "currentRecipeId",
    "displayRecipeID", "displayRecipeId", "spellID", "spellId", "skillLineAbilityID",
}

local NAME_FIELDS = {
    "itemName", "selectedItemName", "outputItemName", "recipeName", "name",
}

local QUALITY_FIELDS = {
    "minimumQuality", "minimumQualityID", "minQuality", "minQualityID", "quality", "qualityTier", "outputQuality", "outputItemQuality",
}

local function GetRecipeInfoName(recipeID)
    if not (recipeID and C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeInfo) == "function") then return nil end
    local info = SafeCall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    if type(info) == "table" and type(info.name) == "string" and info.name ~= "" then return info.name end
    return nil
end

local function GetOutputItemNameFromSchematic(recipeID)
    if not (recipeID and C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeSchematic) == "function") then return nil end
    local schematic = SafeCall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if type(schematic) ~= "table" then return nil end
    local outputInfo = type(schematic.outputItemInfo) == "table" and schematic.outputItemInfo or nil
    local candidates = {
        schematic.outputItemName,
        schematic.name,
        outputInfo and outputInfo.hyperlink,
        outputInfo and outputInfo.itemName,
        outputInfo and outputInfo.name,
    }
    for _, candidate in ipairs(candidates) do
        if type(candidate) == "string" and candidate ~= "" then
            return candidate:match("%[(.-)%]") or candidate
        end
    end
    return nil
end

local function TransactionFromForm(form)
    if type(form) ~= "table" then return nil end
    return form.transaction or form.Transaction or form.recipeTransaction or form.craftingTransaction
end

local function ResolveRecipeID(root)
    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local transaction = TransactionFromForm(form)

    local recipeID = CallGetterNumber(transaction, "GetRecipeID")
        or CallGetterNumber(transaction, "GetRecipeId")
        or ReadFirstNumber(transaction, RECIPE_ID_FIELDS)
        or CallGetterNumber(form, "GetRecipeID")
        or CallGetterNumber(form, "GetRecipeId")
        or ReadFirstNumber(form, RECIPE_ID_FIELDS)
        or ReadFirstNumber(page, RECIPE_ID_FIELDS)

    if recipeID then return recipeID end

    recipeID = SearchObjectForField(form, RECIPE_ID_FIELDS, "number", 320, 6)
        or SearchObjectForField(page, RECIPE_ID_FIELDS, "number", 420, 6)
    return recipeID
end

local function ResolveMinimumQuality(root)
    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local transaction = TransactionFromForm(form)
    return CallGetterNumber(transaction, "GetMinimumQuality")
        or CallGetterNumber(transaction, "GetMinimumQualityID")
        or ReadFirstNumber(transaction, QUALITY_FIELDS)
        or ReadFirstNumber(form, QUALITY_FIELDS)
        or ReadFirstNumber(page, QUALITY_FIELDS)
        or SearchObjectForField(form, QUALITY_FIELDS, "number", 180, 5)
end

local function ResolveRecipeName(root, recipeID)
    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local transaction = TransactionFromForm(form)
    return ReadFirstString(transaction, NAME_FIELDS)
        or ReadFirstString(form, NAME_FIELDS)
        or ReadFirstString(page, NAME_FIELDS)
        or SearchObjectForField(form, NAME_FIELDS, "string", 220, 5)
        or GetOutputItemNameFromSchematic(recipeID)
        or GetRecipeInfoName(recipeID)
        or (recipeID and ("Recipe " .. tostring(recipeID)))
end

local function ReadQuantityEditBox(object, depth, visited, path)
    if depth > 7 or type(object) ~= "table" or visited[object] then return nil end
    visited[object] = true
    path = path or ""

    local objectType = type(object.GetObjectType) == "function" and SafeCall(object.GetObjectType, object) or nil
    if objectType == "EditBox" and type(object.GetText) == "function" then
        local lowerPath = path:lower()
        if lowerPath:find("quantity", 1, true) or lowerPath:find("amount", 1, true) or lowerPath:find("multiple", 1, true) then
            local text = SafeCall(object.GetText, object)
            local quantity = PositiveInteger(text)
            if quantity then return quantity end
        end
    end

    local ok, found = pcall(function()
        for key, child in pairs(object) do
            if type(child) == "table" then
                local keyText = tostring(key)
                local result = ReadQuantityEditBox(child, depth + 1, visited, path .. "." .. keyText)
                if result then return result end
            end
        end
        return nil
    end)
    if ok then return found end
    return nil
end


local function ReadCustomQuantity()
    if type(quantityBox) ~= "table" or type(quantityBox.GetText) ~= "function" then return nil end
    local quantity = PositiveInteger(SafeCall(quantityBox.GetText, quantityBox))
    if quantity then return math.max(quantity, 1) end
    return nil
end

local function ResolveCraftQuantity(root, recipeID)
    local customQuantity = ReadCustomQuantity()
    if customQuantity then return customQuantity end

    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local transaction = TransactionFromForm(form)

    local quantity = CallGetterNumber(transaction, "GetQuantity")
        or CallGetterNumber(transaction, "GetCraftQuantity")
        or CallGetterNumber(transaction, "GetNumCrafts")
        or ReadFirstNumber(transaction, { "quantity", "craftQuantity", "numCrafts", "numRequested" })
        or CallGetterNumber(form, "GetQuantity")
        or CallGetterNumber(form, "GetCraftQuantity")
        or ReadFirstNumber(form, { "quantity", "craftQuantity", "numCrafts", "numRequested" })

    if quantity then return math.max(quantity, 1) end

    if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeRepeatCount) == "function" then
        quantity = PositiveInteger(SafeCall(C_TradeSkillUI.GetRecipeRepeatCount, recipeID))
        if quantity then return math.max(quantity, 1) end
    end

    quantity = ReadQuantityEditBox(form, 1, {}, "SchematicForm") or ReadQuantityEditBox(page, 1, {}, "CraftingPage")
    return math.max(PositiveInteger(quantity) or 1, 1)
end

local function ResolveSelectedRecipe(root)
    if not IsCraftingRecipePageVisible(root) then return nil end
    local recipeID = ResolveRecipeID(root)
    if not recipeID then return nil end

    return {
        recipeID = recipeID,
        itemName = ResolveRecipeName(root, recipeID),
        minimumQuality = ResolveMinimumQuality(root),
        quantity = ResolveCraftQuantity(root, recipeID),
    }
end

local function CountQualityVariants(reagent)
    local count = 0
    if reagent and type(reagent.qualityVariants) == "table" then
        for _ in pairs(reagent.qualityVariants) do count = count + 1 end
    end
    return count
end

local function NormalizeName(name)
    if not name or name == "" or name == "Unknown" then return nil end
    return tostring(name)
end

local function IsMinimumQualityMax(selection, reagent)
    local minQuality = tonumber(selection and selection.minimumQuality)
    if not minQuality or minQuality <= 0 then return false end
    if minQuality >= 5 then return true end
    local variants = CountQualityVariants(reagent)
    return variants > 0 and minQuality >= variants
end

local function ResolveShoppingReagent(reagent, selection)
    local variantCount = CountQualityVariants(reagent)
    local itemID = reagent and (reagent.minQualityItemID or reagent.itemID) or nil
    local name = NormalizeName(reagent and (reagent.minQualityItemName or reagent.item))
    local tier = nil

    if variantCount > 1 then tier = 1 end
    if IsMinimumQualityMax(selection, reagent) and reagent and reagent.maxQualityItemID then
        itemID = reagent.maxQualityItemID
        name = NormalizeName(reagent.maxQualityItemName) or name
        if variantCount > 1 then tier = math.max(variantCount, 1) end
    end

    return itemID, name, tier
end

local function OwnedTotalForEntry(entry)
    if CPP.GetInventoryCountsForReagent then
        local counts = SafeCall(CPP.GetInventoryCountsForReagent, entry, entry and entry.name)
        if type(counts) == "table" then
            local split = ClampNonNegative(counts.bags) + ClampNonNegative(counts.bank) + ClampNonNegative(counts.reagentBank) + ClampNonNegative(counts.warbandBank)
            return math.max(split, ClampNonNegative(counts.total)), counts.source or "GetItemCount include flags"
        end
    end
    if CPP.GetInventoryCounts and type(entry) == "table" then
        local counts = SafeCall(CPP.GetInventoryCounts, entry.itemID, entry.name)
        if type(counts) == "table" then
            local split = ClampNonNegative(counts.bags) + ClampNonNegative(counts.bank) + ClampNonNegative(counts.reagentBank) + ClampNonNegative(counts.warbandBank)
            return math.max(split, ClampNonNegative(counts.total)), counts.source or "GetItemCount include flags"
        end
    end
    return 0, "inventory counts unavailable"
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

local function AddQualityInfo(target, source)
    if type(target) ~= "table" or type(source) ~= "table" then return end
    if source.minQualityItemID then
        target.minQualityItemID = target.minQualityItemID or source.minQualityItemID
        target.minQualityItemName = target.minQualityItemName or source.minQualityItemName
    end
    if source.maxQualityItemID then
        target.maxQualityItemID = target.maxQualityItemID or source.maxQualityItemID
        target.maxQualityItemName = target.maxQualityItemName or source.maxQualityItemName
    end
    if type(source.qualityVariants) == "table" then
        target.qualityVariants = target.qualityVariants or {}
        for itemID, name in pairs(source.qualityVariants) do
            target.qualityVariants[itemID] = name
        end
    end
end

local function AddRecipeEntry(totals, reagent, selection)
    if type(reagent) ~= "table" or reagent.vendor == true then return end
    local perCraftRequired = tonumber(reagent.required or reagent.missing or 0) or 0
    if perCraftRequired <= 0 then return end

    local itemID, name, tier = ResolveShoppingReagent(reagent, selection)
    if not name then return end

    local rawNeed = perCraftRequired * math.max(tonumber(selection.quantity or 1) or 1, 1)
    local probe = { itemID = itemID, name = name, tier = tier, qualityVariants = reagent.qualityVariants }
    local owned, source = OwnedTotalForEntry(probe)
    local quantity = math.max(rawNeed - owned, 0)

    local key = EntryKey(probe)
    if not key then return end

    local entry = totals[key]
    if not entry then
        entry = {
            name = name,
            itemID = itemID,
            quantity = 0,
            rawNeed = 0,
            orders = 0,
            tier = tier,
            source = "Profession Recipe",
            storageAdjusted = true,
            storageBaselineQuantity = owned,
            ownedAtCapture = owned,
            storageSource = source,
        }
        totals[key] = entry
    end

    entry.rawNeed = (entry.rawNeed or 0) + rawNeed
    entry.quantity = entry.quantity + quantity
    entry.count = entry.quantity
    entry.orders = (entry.orders or 0) + 1
    entry.itemID = entry.itemID or itemID
    entry.tier = entry.tier or tier
    entry.storageBaselineQuantity = math.max(ClampNonNegative(entry.storageBaselineQuantity), owned)
    entry.ownedAtCapture = entry.storageBaselineQuantity
    entry.storageSource = source
    AddQualityInfo(entry, reagent)
end

local function BuildRecipeEntries(selection)
    local order = {
        recipeID = selection.recipeID,
        minimumQuality = selection.minimumQuality,
        minQuality = selection.minimumQuality,
        outputQuality = selection.minimumQuality,
    }

    local model = CPP.BuildUnifiedReagentModel and CPP.BuildUnifiedReagentModel(order, selection.recipeID, nil) or nil
    if type(model) ~= "table" or type(model.reagents) ~= "table" then
        return nil, "Could not read required reagents for the selected recipe."
    end

    local totals = {}
    for _, reagent in ipairs(model.reagents) do
        AddRecipeEntry(totals, reagent, selection)
    end

    local entries = {}
    local trackingEntries = {}
    for _, entry in pairs(totals) do
        if (tonumber(entry.rawNeed or 0) or 0) > 0 then table.insert(trackingEntries, entry) end
        if (tonumber(entry.quantity or 0) or 0) > 0 then table.insert(entries, entry) end
    end
    table.sort(entries, function(a, b) return tostring(a.name or "") < tostring(b.name or "") end)
    table.sort(trackingEntries, function(a, b) return tostring(a.name or "") < tostring(b.name or "") end)
    return entries, nil, trackingEntries
end

function CPP.BuildProfessionRecipeTrackingEntries(recipeID, quantity, minimumQuality, itemName)
    recipeID = PositiveInteger(recipeID)
    quantity = PositiveInteger(quantity) or 1
    if not recipeID then return nil end
    local _, errorText, trackingEntries = BuildRecipeEntries({
        recipeID = recipeID,
        quantity = quantity,
        minimumQuality = minimumQuality,
        itemName = itemName,
    })
    if errorText then return nil end
    return trackingEntries
end

function CPP.BuildSelectedProfessionRecipeBuyEntries(root)
    local selection = ResolveSelectedRecipe(root or ProfessionsRoot())
    if not selection then return nil, nil, "No selected profession recipe was detected." end
    local entries, errorText, trackingEntries = BuildRecipeEntries(selection)
    return entries, selection, errorText, trackingEntries
end

function CPP.StageSelectedProfessionRecipeToCraftCacheBuy(root)
    local entries, selection, errorText, trackingEntries = CPP.BuildSelectedProfessionRecipeBuyEntries(root)
    if not entries then
        Print(errorText or "Could not build a CraftCache buy queue for the selected recipe.")
        return false
    end
    if type(CCACHE_StageAuctionBuyEntries) ~= "function" then
        Print("CraftCache Auction buy queue is unavailable.")
        return false
    end

    local tracked = type(CPP.TrackSelectedProfessionRecipe) == "function"
        and CPP.TrackSelectedProfessionRecipe(selection, trackingEntries) == true
    if not tracked then
        Print("Blizzard recipe tracking was unavailable for the selected recipe.")
        return false
    end

    local captured, staged = false, 0
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        captured, staged = CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes")
    else
        staged = CCACHE_StageAuctionBuyEntries(entries, tonumber(selection and selection.quantity or 1) or 1, "Profession Recipes")
        captured = (tonumber(staged or 0) or 0) > 0
    end

    local count = tonumber(selection and selection.quantity or 1) or 1
    if captured then
        Print("Updated CraftCache Auction > Buy after tracking " .. tostring(selection and selection.itemName or "selected recipe") .. " x" .. tostring(count) .. ".")
        if CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
    end
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
    return true
end


local function EnsureQuantityControls(root)
    if not quantityBox then
        quantityBox = CreateFrame("EditBox", "BearMinimumProfessionRecipeBuyQuantityBox", UIParent, "InputBoxTemplate")
        quantityBox:SetSize(42, 20)
        quantityBox:SetAutoFocus(false)
        quantityBox:SetNumeric(true)
        quantityBox:SetMaxLetters(4)
        quantityBox:SetText("1")
        quantityBox:SetCursorPosition(0)
        quantityBox:Hide()
        quantityBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        quantityBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        quantityBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        quantityBox:SetScript("OnEditFocusLost", function(self)
            local value = PositiveInteger(self:GetText()) or 1
            self:SetText(tostring(value))
            self:SetCursorPosition(0)
            self:HighlightText(0, 0)
        end)
    end
    if not quantityLabel then
        quantityLabel = UIParent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        quantityLabel:SetText("Qty")
        quantityLabel:Hide()
    end

    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local parent = form or page or root or UIParent
    if quantityBox:GetParent() ~= parent then quantityBox:SetParent(parent) end
    if quantityLabel:GetParent() ~= parent then quantityLabel:SetParent(parent) end
    if quantityBox.SetFrameLevel and parent.GetFrameLevel then quantityBox:SetFrameLevel((parent:GetFrameLevel() or 1) + 81) end
    return quantityBox, quantityLabel
end

local function HideRecipeControls()
    if button then button:Hide() end
    if quantityBox then quantityBox:Hide() end
    if quantityLabel then quantityLabel:Hide() end
    RestoreTrackRecipeControls()
end

local function SizeButtonToText(b)
    if not b then return end
    local width = BUTTON_MIN_WIDTH
    local fontString = b.GetFontString and b:GetFontString() or nil
    if fontString and fontString.GetStringWidth then
        width = math.max(BUTTON_MIN_WIDTH, math.ceil((tonumber(fontString:GetStringWidth()) or 0) + BUTTON_TEXT_PADDING))
    end
    b:SetSize(width, BUTTON_HEIGHT)
end

local function AnchorButton(root, b)
    local form = SchematicForm(root)
    local page = CraftingPage(root)
    local parent = form or page or root or UIParent
    local qBox, qLabel = EnsureQuantityControls(root)

    if b:GetParent() ~= parent then b:SetParent(parent) end
    if b.SetFrameLevel and parent.GetFrameLevel then b:SetFrameLevel((parent:GetFrameLevel() or 1) + 80) end
    b:ClearAllPoints()
    qBox:ClearAllPoints()
    qLabel:ClearAllPoints()

    SizeButtonToText(b)

    if form then
        b:SetPoint("TOPRIGHT", form, "TOPRIGHT", -22, -26)
    elseif page then
        b:SetPoint("TOPRIGHT", page, "TOPRIGHT", -24, -28)
    else
        b:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -220)
    end

    qBox:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -2, -5)
    qLabel:SetPoint("RIGHT", qBox, "LEFT", -5, 1)
end

local function EnsureButton(root)
    if button then return button end
    button = CreateFrame("Button", "BearMinimumProfessionRecipeBuyButton", UIParent, "UIPanelButtonTemplate")
    button:SetText(BUTTON_TEXT)
    SizeButtonToText(button)
    button:Hide()
    button:SetScript("OnClick", function()
        if quantityBox then
            quantityBox:SetText(tostring(PositiveInteger(quantityBox:GetText()) or 1))
            quantityBox:ClearFocus()
        end
        CPP.StageSelectedProfessionRecipeToCraftCacheBuy(ProfessionsRoot())
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        local entries, selection = CPP.BuildSelectedProfessionRecipeBuyEntries(ProfessionsRoot())
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("CraftCache Buy", 1, 0.82, 0)
        GameTooltip:AddLine("Tracks the selected recipe with Blizzard and stages its missing reagents in CraftCache Auction > Buy.", 1, 1, 1, true)
        GameTooltip:AddLine("Set Qty beside the button before clicking to capture multiple crafts.", 0.8, 0.8, 0.8, true)
        if selection then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(tostring(selection.itemName or "Selected recipe") .. " x" .. tostring(selection.quantity or 1), 0.7, 0.9, 1)
        end
        if type(entries) == "table" and #entries > 0 then
            for index, entry in ipairs(entries) do
                if index > 6 then GameTooltip:AddLine("...", 0.7, 0.7, 0.7) break end
                GameTooltip:AddLine(tostring(entry.name or entry.itemID or "Reagent") .. " x" .. tostring(entry.quantity or 0), 0.7, 0.9, 1)
            end
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return button
end

local function UpdateButton()
    updateQueued = false
    local root = ProfessionsRoot()
    local b = EnsureButton(root)

    if CPP_IsEnabled and not CPP_IsEnabled() then HideRecipeControls() return end
    if not IsCraftingRecipePageVisible(root) then HideRecipeControls() return end
    if not ResolveSelectedRecipe(root) or type(CCACHE_StageAuctionBuyEntries) ~= "function" then HideRecipeControls() return end

    HideTrackRecipeControls(root)
    b:SetText(BUTTON_TEXT)
    AnchorButton(root, b)
    if quantityBox and (quantityBox:GetText() == nil or quantityBox:GetText() == "") then quantityBox:SetText("1") end
    b:Show()
    if quantityBox then quantityBox:Show() end
    if quantityLabel then quantityLabel:Show() end
end

local function ScheduleUpdate()
    if updateQueued then return end
    updateQueued = true
    C_Timer.After(UPDATE_DELAY, UpdateButton)
end

local function HookFrame(frameObject)
    if type(frameObject) ~= "table" or hookedFrames[frameObject] then return end
    hookedFrames[frameObject] = true
    if frameObject.HookScript then
        if not frameObject.HasScript or SafeCall(frameObject.HasScript, frameObject, "OnShow") then
            pcall(frameObject.HookScript, frameObject, "OnShow", ScheduleUpdate)
        end
        if not frameObject.HasScript or SafeCall(frameObject.HasScript, frameObject, "OnHide") then
            pcall(frameObject.HookScript, frameObject, "OnHide", ScheduleUpdate)
        end
    end
    for _, methodName in ipairs({ "Update", "Refresh", "Init", "SetRecipeInfo", "SetRecipeID", "SetRecipeSchematic", "SelectRecipe", "OnRecipeSelected" }) do
        if type(frameObject[methodName]) == "function" then
            pcall(hooksecurefunc, frameObject, methodName, ScheduleUpdate)
        end
    end
end

local function InstallHooks()
    if hooksInstalled then return end
    hooksInstalled = true
    local root = ProfessionsRoot()
    HookFrame(root)
    HookFrame(CraftingPage(root))
    HookFrame(SchematicForm(root))
end

local function OnEvent(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "Blizzard_Professions" and addonName ~= "Blizzard_ProfessionsTemplates" then return end
    InstallHooks()
    ScheduleUpdate()
end

frame = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_LOGIN",
    "ADDON_LOADED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DETAILS_UPDATE",
    "BAG_UPDATE_DELAYED",
    "GET_ITEM_INFO_RECEIVED",
}) do
    pcall(frame.RegisterEvent, frame, eventName)
end
frame:SetScript("OnEvent", OnEvent)

function CPP_UpdateProfessionRecipeBuyButton()
    InstallHooks()
    UpdateButton()
end
