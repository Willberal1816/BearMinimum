local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local BUTTON_TEXT = "CraftCache Buy"

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
end

local function SafeShown(frame)
    if type(frame) ~= "table" or type(frame.IsShown) ~= "function" then
        return false
    end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function SafeVisible(frame)
    if type(frame) ~= "table" or type(frame.IsVisible) ~= "function" then
        return false
    end
    local ok, visible = pcall(frame.IsVisible, frame)
    return ok and visible == true
end

local function RootFrame()
    return _G.ProfessionsCustomerOrdersFrame
end

local function GetButtonText(button)
    if type(button) ~= "table" then
        return nil
    end

    if type(button.GetText) == "function" then
        local ok, text = pcall(button.GetText, button)
        if ok and text then
            return tostring(text)
        end
    end

    if type(button.Text) == "table" and type(button.Text.GetText) == "function" then
        local ok, text = pcall(button.Text.GetText, button.Text)
        if ok and text then
            return tostring(text)
        end
    end

    return nil
end

local function FindButtonByText(root, text, includeHidden)
    if type(root) ~= "table" or type(root.GetChildren) ~= "function" then
        return nil
    end

    local wanted = tostring(text or ""):lower()
    local visited = {}
    local checked = 0

    local function Walk(frame, depth)
        if checked > 220 or depth > 6 or type(frame) ~= "table" or visited[frame] then
            return nil
        end
        visited[frame] = true
        checked = checked + 1

        if (includeHidden or SafeVisible(frame)) and tostring(GetButtonText(frame) or ""):lower() == wanted then
            return frame
        end

        if type(frame.GetChildren) ~= "function" then
            return nil
        end

        local children = { frame:GetChildren() }
        for _, child in ipairs(children) do
            local found = Walk(child, depth + 1)
            if found then
                return found
            end
        end
        return nil
    end

    return Walk(root, 1)
end

local hiddenTrackRecipeControls = {}

local function SafeField(object, field)
    if (type(object) ~= "table" and type(object) ~= "userdata") or field == nil then
        return nil
    end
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
end

local function CollectReturns(ok, ...)
    if not ok then return {} end
    return { ... }
end

local function HideTrackRecipeControls(root)
    if type(root) ~= "table" and type(root) ~= "userdata" then return end
    local visited, scanned = {}, 0
    local function scan(object, depth)
        if scanned > 220 or depth > 6 or (type(object) ~= "table" and type(object) ~= "userdata") or visited[object] then return end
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
    scan(root, 1)
end



local function PositiveInteger(value)
    value = tonumber(value)
    if value and value > 0 then
        return math.floor(value)
    end
    return nil
end

local RECIPE_ID_FIELDS = {
    "recipeID",
    "recipeId",
    "selectedRecipeID",
    "selectedRecipeId",
    "currentRecipeID",
    "currentRecipeId",
    "displayRecipeID",
    "displayRecipeId",
    "spellID",
    "spellId",
    "skillLineAbilityID",
}

local QUALITY_FIELDS = {
    "minimumQuality",
    "minimumQualityID",
    "minQuality",
    "minQualityID",
    "quality",
    "qualityTier",
    "outputQuality",
    "outputItemQuality",
}

local NAME_FIELDS = {
    "itemName",
    "selectedItemName",
    "outputItemName",
    "recipeName",
    "name",
}

local function ReadFirstNumber(object, fields)
    if type(object) ~= "table" then
        return nil
    end
    for _, field in ipairs(fields) do
        local ok, value = pcall(function() return object[field] end)
        local number = ok and PositiveInteger(value) or nil
        if number then
            return number
        end
    end
    return nil
end

local function ReadFirstString(object, fields)
    if type(object) ~= "table" then
        return nil
    end
    for _, field in ipairs(fields) do
        local ok, value = pcall(function() return object[field] end)
        if ok and type(value) == "string" and value ~= "" then
            return value
        end
    end
    return nil
end

local function CallGetterNumber(object, methodName)
    if type(object) ~= "table" or type(object[methodName]) ~= "function" then
        return nil
    end
    local ok, value = pcall(object[methodName], object)
    return ok and PositiveInteger(value) or nil
end

local function CallGetterTable(object, methodName)
    if type(object) ~= "table" or type(object[methodName]) ~= "function" then
        return nil
    end
    local ok, value = pcall(object[methodName], object)
    if ok and type(value) == "table" then
        return value
    end
    return nil
end

local function SearchObjectForField(root, fields, valueType)
    local visited = {}
    local scanned = 0

    local function TryObject(object, depth)
        if scanned > 320 or depth > 6 or type(object) ~= "table" or visited[object] then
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
        if value then
            return value
        end

        if valueType == "number" then
            value = CallGetterNumber(object, "GetRecipeID")
                or CallGetterNumber(object, "GetMinimumQuality")
                or CallGetterNumber(object, "GetMinimumQualityID")
            if value then
                return value
            end
        end

        local recipeInfo = CallGetterTable(object, "GetRecipeInfo") or object.recipeInfo or object.selectedRecipeInfo
        if type(recipeInfo) == "table" then
            if valueType == "number" then
                value = ReadFirstNumber(recipeInfo, fields)
            elseif valueType == "string" then
                value = ReadFirstString(recipeInfo, fields)
            end
            if value then
                return value
            end
        end

        local schematic = CallGetterTable(object, "GetRecipeSchematic") or object.recipeSchematic
        if type(schematic) == "table" then
            if valueType == "number" then
                value = ReadFirstNumber(schematic, fields)
            elseif valueType == "string" then
                value = ReadFirstString(schematic, fields)
            end
            if value then
                return value
            end
        end

        local ok = pcall(function()
            for key, child in pairs(object) do
                if type(child) == "table" and type(key) ~= "function" then
                    local keyText = tostring(key)
                    if keyText ~= "__index" and keyText ~= "parent" and keyText ~= "Parent" and keyText ~= "owner" and keyText ~= "Owner" then
                        local result = TryObject(child, depth + 1)
                        if result then
                            value = result
                            return
                        end
                    end
                end
            end
        end)

        if ok and value then
            return value
        end
        return nil
    end

    return TryObject(root, 1)
end

local function GetRecipeInfoName(recipeID)
    if not recipeID or not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then
        return nil
    end
    local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
        return info.name
    end
    return nil
end

local function GetOutputItemNameFromSchematic(recipeID, isRecraft)
    if not recipeID or not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        return nil
    end
    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, isRecraft == true)
    if not ok or type(schematic) ~= "table" then
        return nil
    end

    local candidates = {
        schematic.outputItemName,
        schematic.name,
        type(schematic.outputItemInfo) == "table" and schematic.outputItemInfo.hyperlink or nil,
        type(schematic.outputItemInfo) == "table" and schematic.outputItemInfo.itemName or nil,
        type(schematic.outputItemInfo) == "table" and schematic.outputItemInfo.name or nil,
    }

    for _, candidate in ipairs(candidates) do
        if type(candidate) == "string" and candidate ~= "" then
            local plain = candidate:match("%[(.-)%]") or candidate
            return plain
        end
    end

    return nil
end


local Trim = (BearMinimum and BearMinimum.Trim) or function(value)
    if value == nil then return "" end
    return tostring(value):match("^%s*(.-)%s*$") or tostring(value)
end

local function NormalizeVisibleText(text)
    text = Trim(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
    text = text:gsub("[%[%]]", ""):gsub("%s+", " ")
    return text:lower()
end

local function SafeFramePoint(frame, methodName)
    if type(frame) ~= "table" or type(frame[methodName]) ~= "function" then return nil end
    local ok, value = pcall(frame[methodName], frame)
    if ok and type(value) == "number" then return value end
    return nil
end

local function FrameBounds(frame)
    return SafeFramePoint(frame, "GetLeft"), SafeFramePoint(frame, "GetRight"), SafeFramePoint(frame, "GetTop"), SafeFramePoint(frame, "GetBottom")
end

local function GetFrameText(frame)
    if type(frame) ~= "table" or type(frame.GetText) ~= "function" then return "" end
    local ok, text = pcall(frame.GetText, frame)
    if ok and type(text) == "string" then return text end
    return ""
end

local VISIBLE_ITEM_TEXT_EXCLUDES = {
    "back",
    "craftcache buy",
    "craftcache buy queue",
    "create shopping list",
    "track recipe",
    "provide reagents",
    "provide optional reagents",
    "optional reagents",
    "reagents value",
    "use best quality reagents",
    "personal order",
    "public order",
    "guild order",
    "minimum quality",
    "note to crafter",
    "enter message here",
    "commission",
    "duration",
    "posting fee",
    "total price",
    "place order",
    "my orders",
    "none",
    "hours",
}

local function TextContainsExcludedFragment(text)
    local normalized = NormalizeVisibleText(text)
    if normalized == "" then return true end
    for _, fragment in ipairs(VISIBLE_ITEM_TEXT_EXCLUDES) do
        if normalized:find(NormalizeVisibleText(fragment), 1, true) then return true end
    end
    return false
end

local function TextLooksLikeVisibleItemName(text)
    text = Trim(text)
    if text == "" or text == UNKNOWN then return false end
    local normalized = NormalizeVisibleText(text)
    if normalized == "" or #normalized < 3 then return false end
    if TextContainsExcludedFragment(text) then return false end
    if normalized:match(" recipe$") then return false end
    if normalized:find("^%d+%s*/") or normalized:find("%d+%s*/%s*%d+") then return false end
    if normalized:find("gold", 1, true) or normalized:find("silver", 1, true) or normalized:find("copper", 1, true) then return false end
    return normalized:find("%a") ~= nil
end

local function ScoreVisibleItemText(root, region, text)
    if not TextLooksLikeVisibleItemName(text) then return -999 end
    local rootLeft, rootRight, rootTop, rootBottom = FrameBounds(root)
    local left, right, top, bottom = FrameBounds(region)
    if not rootLeft or not rootRight or not rootTop or not rootBottom or not left or not right or not top or not bottom then return -999 end
    local rootWidth = math.max(rootRight - rootLeft, 1)
    local rootHeight = math.max(rootTop - rootBottom, 1)
    local centerX = (((left + right) / 2) - rootLeft) / rootWidth
    local centerY = (rootTop - ((top + bottom) / 2)) / rootHeight
    local textWidth = math.abs(right - left)
    local score = 0
    if centerX >= 0.06 and centerX <= 0.56 then score = score + 120 elseif centerX <= 0.70 then score = score + 40 else score = score - 160 end
    if centerY >= 0.09 and centerY <= 0.25 then score = score + 140 elseif centerY <= 0.34 then score = score + 40 else score = score - 120 end
    if textWidth >= 30 and textWidth <= 360 then score = score + 30 end
    if not NormalizeVisibleText(text):find("%d") then score = score + 20 end
    return score
end

local function ResolveVisibleOrderItem(root)
    if type(root) ~= "table" then return nil end
    local bestText, bestScore = nil, -999
    local visited, scanned = {}, 0
    local function Consider(region)
        if not SafeVisible(region) then return end
        local text = GetFrameText(region)
        local score = ScoreVisibleItemText(root, region, text)
        if score > bestScore then
            bestScore = score
            bestText = Trim(text)
        end
    end
    local function ScanRegions(frame)
        if type(frame) ~= "table" or type(frame.GetRegions) ~= "function" then return end
        local regions = { frame:GetRegions() }
        for _, region in ipairs(regions) do Consider(region) end
    end
    local function Walk(frame, depth)
        if scanned > 520 or depth > 8 or type(frame) ~= "table" or visited[frame] then return end
        visited[frame] = true
        scanned = scanned + 1
        if SafeVisible(frame) then
            Consider(frame)
            ScanRegions(frame)
        end
        if type(frame.GetChildren) == "function" then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do Walk(child, depth + 1) end
        end
    end
    Walk(root, 1)
    if bestText and bestScore >= 120 then
        return { itemName = bestText, itemSource = "visible order item", itemScore = bestScore }
    end
    return nil
end

local function ResolveCraftDBForItem(itemName)
    itemName = Trim(itemName)
    if itemName == "" then return nil end
    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if craftDB and type(craftDB.ResolveCraftabilityForItem) == "function" then
        local ok, resolution = pcall(craftDB.ResolveCraftabilityForItem, itemName)
        if ok and type(resolution) == "table" then return resolution end
    end
    return nil
end

local function MatchLooksLikeExactVisibleItem(match, itemName)
    if type(match) ~= "table" or match.matchedByRecipeName == true then return false end
    local wanted = NormalizeVisibleText(itemName)
    if wanted == "" then return false end
    local item = NormalizeVisibleText(match.itemName or match.outputItemName or match.name)
    if item ~= "" and item == wanted then return true end
    return PositiveInteger(match.recipeID) ~= nil
end

local function SelectCraftDBVisibleItemMatch(resolution, itemName)
    if type(resolution) ~= "table" or (tonumber(resolution.itemMatches or 0) or 0) <= 0 then return nil end
    local best = type(resolution.bestMatch) == "table" and resolution.bestMatch or nil
    if MatchLooksLikeExactVisibleItem(best, itemName) then return best end
    for _, match in ipairs(resolution.matches or {}) do
        if MatchLooksLikeExactVisibleItem(match, itemName) then return match end
    end
    return nil
end

local function ResolveVisibleOrderRecipe(root)
    local visible = ResolveVisibleOrderItem(root)
    if type(visible) ~= "table" or Trim(visible.itemName) == "" then return nil end
    local resolution = ResolveCraftDBForItem(visible.itemName)
    local match = SelectCraftDBVisibleItemMatch(resolution, visible.itemName)
    local recipeID = PositiveInteger(type(match) == "table" and match.recipeID or nil)
    if not recipeID then return nil end
    return {
        recipeID = recipeID,
        itemName = match.itemName or visible.itemName,
        recipeName = match.recipeName,
        minimumQuality = nil,
        itemSource = visible.itemSource,
        itemScore = visible.itemScore,
        sourceCharacterKey = match.characterKey,
        sourceCharacterName = match.characterName,
        sourceProfessionName = match.professionName,
    }
end

local function UntrackBlizzardRecipe(recipeID, isRecraft)
    recipeID = PositiveInteger(recipeID)
    if recipeID and C_TradeSkillUI and type(C_TradeSkillUI.SetRecipeTracked) == "function" then
        pcall(C_TradeSkillUI.SetRecipeTracked, recipeID, false, isRecraft == true)
    end
end

local function HasTrackingLane(recipeID, isRecraft)
    if type(CPP.GetRecipeTrackingMetadata) ~= "function" then return false end
    local recipe = CPP.GetRecipeTrackingMetadata(recipeID)
    if type(recipe) ~= "table" or type(recipe.sources) ~= "table" then return false end
    for _, source in pairs(recipe.sources) do
        if type(source) == "table" and (source.isRecraft == true) == (isRecraft == true) then return true end
    end
    return false
end

local function RemoveOtherCustomerOrderRecipeSources(selectedRecipeID, selectedIsRecraft)
    selectedRecipeID = PositiveInteger(selectedRecipeID)
    selectedIsRecraft = selectedIsRecraft == true
    if not selectedRecipeID or type(CPP.GetAllRecipeTrackingMetadata) ~= "function" or type(CPP.RemoveRecipeTrackingSource) ~= "function" then return end
    local recipes = CPP.GetAllRecipeTrackingMetadata() or {}
    local toRemove = {}
    for recipeKey, recipe in pairs(recipes) do
        if type(recipe) == "table" and type(recipe.sources) == "table" and type(recipe.sources.customerOrderRecipe) == "table" then
            local recipeID = PositiveInteger(recipe.recipeID or recipeKey)
            local isRecraft = recipe.sources.customerOrderRecipe.isRecraft == true
            if recipeID and (recipeID ~= selectedRecipeID or isRecraft ~= selectedIsRecraft) then
                table.insert(toRemove, { recipeID = recipeID, isRecraft = isRecraft })
            end
        end
    end
    for _, stale in ipairs(toRemove) do
        local removedSource = CPP.RemoveRecipeTrackingSource(stale.recipeID, "customerOrderRecipe")
        if removedSource and not HasTrackingLane(stale.recipeID, stale.isRecraft) then
            UntrackBlizzardRecipe(stale.recipeID, stale.isRecraft)
        end
    end
end

local function ResolveSelectedRecipe(root)
    if type(root) ~= "table" then
        return nil
    end

    -- Blizzard's customer-order form owns the exact selected spell and whether
    -- this is a recraft. Prefer that canonical order state before UI/CraftDB
    -- fallbacks so schematic and tracker calls use the same normal/recraft lane.
    local form = type(root.Form) == "table" and root.Form or nil
    local formOrder = type(form) == "table" and type(form.order) == "table" and form.order or nil
    local formRecipeID = ReadFirstNumber(formOrder, RECIPE_ID_FIELDS)
    local isRecraft = type(formOrder) == "table" and formOrder.isRecraft == true
    local visibleSelection = ResolveVisibleOrderRecipe(root)

    if formRecipeID then
        local minimumQuality = ReadFirstNumber(formOrder, QUALITY_FIELDS)
            or ReadFirstNumber(form, QUALITY_FIELDS)
        return {
            recipeID = formRecipeID,
            itemName = type(visibleSelection) == "table" and visibleSelection.itemName
                or GetOutputItemNameFromSchematic(formRecipeID, isRecraft)
                or GetRecipeInfoName(formRecipeID)
                or ("Recipe " .. tostring(formRecipeID)),
            minimumQuality = minimumQuality,
            isRecraft = isRecraft,
            itemSource = type(visibleSelection) == "table" and visibleSelection.itemSource or "customer order form",
            itemScore = type(visibleSelection) == "table" and visibleSelection.itemScore or nil,
        }
    end

    if visibleSelection and visibleSelection.recipeID then
        visibleSelection.isRecraft = isRecraft
        return visibleSelection
    end

    local searchRoots = {
        formOrder,
        form,
        root.CreateOrderPage,
        root.OrderForm,
        root.OrderView,
        root,
        root.BrowseOrders,
    }

    local recipeID
    for _, object in ipairs(searchRoots) do
        recipeID = ReadFirstNumber(object, RECIPE_ID_FIELDS) or SearchObjectForField(object, RECIPE_ID_FIELDS, "number")
        if recipeID then
            break
        end
    end

    if not recipeID then
        return nil
    end

    local itemName
    for _, object in ipairs(searchRoots) do
        itemName = ReadFirstString(object, NAME_FIELDS) or SearchObjectForField(object, NAME_FIELDS, "string")
        if itemName then
            break
        end
    end

    itemName = itemName or GetOutputItemNameFromSchematic(recipeID, isRecraft) or GetRecipeInfoName(recipeID) or ("Recipe " .. tostring(recipeID))

    local minimumQuality
    for _, object in ipairs(searchRoots) do
        minimumQuality = ReadFirstNumber(object, QUALITY_FIELDS) or SearchObjectForField(object, QUALITY_FIELDS, "number")
        if minimumQuality then
            break
        end
    end

    return {
        recipeID = recipeID,
        itemName = itemName,
        minimumQuality = minimumQuality,
        isRecraft = isRecraft,
    }
end

function CPP.ResolveSelectedCustomerOrderRecipe(root)
    return ResolveSelectedRecipe(root or RootFrame())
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

local function NormalizeName(name)
    if not name or name == "" or name == "Unknown" then
        return nil
    end
    return tostring(name)
end

local function IsMinimumQualityMax(selection, reagent)
    local minQuality = tonumber(selection and selection.minimumQuality)
    if not minQuality or minQuality <= 0 then
        return false
    end

    -- Crafted equipment normally exposes five output ranks. Reagent families
    -- usually expose three input tiers. Treat a selected output rank of 5+ as a
    -- clear max-quality order, and also respect smaller explicit max values if
    -- Blizzard exposes them on the reagent family later.
    if minQuality >= 5 then
        return true
    end

    local variants = CountQualityVariants(reagent)
    return variants > 0 and minQuality >= variants
end

local function ResolveShoppingReagent(reagent, selection)
    local variantCount = CountQualityVariants(reagent)
    local useMaxTier = IsMinimumQualityMax(selection, reagent)
    local itemID = reagent and (reagent.minQualityItemID or reagent.itemID) or nil
    local name = NormalizeName(reagent and (reagent.minQualityItemName or reagent.item))
    local tier = nil

    if variantCount > 1 then
        tier = 1
    end

    if useMaxTier and reagent and reagent.maxQualityItemID then
        itemID = reagent.maxQualityItemID
        name = NormalizeName(reagent.maxQualityItemName) or name
        if variantCount > 1 then
            tier = math.max(variantCount, 1)
        end
    end

    return itemID, name, tier
end

local function AddEntry(totals, reagent, selection)
    if type(reagent) ~= "table" then
        return
    end

    local need = tonumber(reagent.stillNeeded or 0) or 0
    if need <= 0 or reagent.vendor == true then
        return
    end

    local itemID, name, tier = ResolveShoppingReagent(reagent, selection)
    if not name then
        return
    end

    local key = itemID and ("item:" .. tostring(itemID)) or ("name:" .. name:lower())
    if tier then
        key = key .. ":tier:" .. tostring(tier)
    end

    local rawNeed = tonumber(reagent.missing or reagent.required or need) or need
    local owned = tonumber(reagent.playerCovers or 0) or 0
    local entry = totals[key]
    if not entry then
        entry = {
            name = name,
            itemID = itemID,
            quantity = 0,
            rawNeed = 0,
            count = 0,
            orders = 0,
            tier = tier,
            source = "Place Crafting Order",
            storageAdjusted = true,
            storageBaselineQuantity = owned,
            ownedAtCapture = owned,
        }
        totals[key] = entry
    end

    entry.quantity = entry.quantity + need
    entry.rawNeed = (entry.rawNeed or 0) + math.max(rawNeed, need)
    entry.count = entry.quantity
    entry.orders = (entry.orders or 0) + 1
    entry.itemID = entry.itemID or itemID
    entry.tier = entry.tier or tier
    entry.storageBaselineQuantity = math.max(tonumber(entry.storageBaselineQuantity or 0) or 0, owned)
    entry.ownedAtCapture = entry.storageBaselineQuantity
end

local function BuildEntries(selection)
    local order = {
        recipeID = selection.recipeID,
        minimumQuality = selection.minimumQuality,
        minQuality = selection.minimumQuality,
        outputQuality = selection.minimumQuality,
        isRecraft = selection.isRecraft == true,
    }

    local model = CPP.BuildUnifiedReagentModel and CPP.BuildUnifiedReagentModel(order, selection.recipeID, nil) or nil
    if type(model) ~= "table" or type(model.reagents) ~= "table" then
        return nil, "Could not read required reagents for the selected recipe."
    end

    local totals = {}
    for _, reagent in ipairs(model.reagents) do
        AddEntry(totals, reagent, selection)
    end

    local entries = {}
    for _, entry in pairs(totals) do
        if (tonumber(entry.quantity or 0) or 0) > 0 then
            table.insert(entries, entry)
        end
    end

    table.sort(entries, function(a, b)
        return tostring(a.name or "") < tostring(b.name or "")
    end)

    return entries, nil
end

local function OnButtonClick()
    local root = RootFrame()
    local selection = ResolveSelectedRecipe(root)
    if not selection or not selection.recipeID then
        Print("No selected Place Crafting Order recipe was detected.")
        return
    end

    local entries, errorText = BuildEntries(selection)
    if not entries then
        Print(errorText or "Could not build a CraftCache buy queue for the selected recipe.")
        return
    end

    if #entries <= 0 then
        Print("No AH-needed reagents found for " .. tostring(selection.itemName or "selected recipe") .. ".")
        return
    end

    if type(CCACHE_StageAuctionBuyEntries) ~= "function" then
        Print("CraftCache Auction buy queue is unavailable.")
        return
    end

    if type(CPP.TrackSelectedCustomerOrderRecipe) ~= "function" then
        Print("BearMinimum recipe tracking is unavailable; CraftCache Buy was not staged.")
        return
    end

    -- Keep previously staged customer-order recipes so clicking a second item adds to the Buy list instead of overwriting.
    -- RemoveOtherCustomerOrderRecipeSources(selection.recipeID, selection.isRecraft)

    local tracked, commitResult = CPP.TrackSelectedCustomerOrderRecipe(selection, entries, entries)
    if not tracked or type(commitResult) ~= "table" or commitResult.ok ~= true then
        if type(CPP.RemoveRecipeTrackingSource) == "function" then
            CPP.RemoveRecipeTrackingSource(selection.recipeID, "customerOrderRecipe")
        end
        Print("Could not commit the exact selected recipe " .. tostring(selection.itemName or "selected recipe") .. "; CraftCache Buy was not staged.")
        return
    end

    local captured, staged = false, 0
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        captured, staged = CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true)
    else
        staged = CCACHE_StageAuctionBuyEntries(entries, 1, "Place Crafting Order")
        captured = (tonumber(staged or 0) or 0) > 0
    end

    if captured and type(CPP.ValidateRecipeTrackingCommit) == "function"
        and CPP.ValidateRecipeTrackingCommit(selection.recipeID, "customerOrderRecipe", selection.recipeID, selection.isRecraft) == true then
        Print("Staged " .. tostring(staged or #entries) .. " reagents in CraftCache Auction > Buy for " .. tostring(selection.itemName or "selected recipe") .. ".")
        if CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
    else
        if type(CPP.RemoveRecipeTrackingSource) == "function" then
            CPP.RemoveRecipeTrackingSource(selection.recipeID, "customerOrderRecipe")
        end
        Print("Could not stage CraftCache Buy entries for " .. tostring(selection.itemName or "selected recipe") .. "; tracking was not kept.")
    end

    if CCACHE_RequestOpenPanelRefresh then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif CCACHE_RefreshOpenPanel then
        CCACHE_RefreshOpenPanel()
    end
    return
end

local function AnchorButton(root, button, backButton)
    button:ClearAllPoints()

    if backButton and type(backButton.GetTop) == "function" and type(backButton.GetLeft) == "function" and type(root.GetTop) == "function" and type(root.GetLeft) == "function" then
        local okTop, rootTop = pcall(root.GetTop, root)
        local okLeft, rootLeft = pcall(root.GetLeft, root)
        local okBackTop, backTop = pcall(backButton.GetTop, backButton)
        local okBackLeft, backLeft = pcall(backButton.GetLeft, backButton)
        if okTop and okLeft and okBackTop and okBackLeft and rootTop and rootLeft and backTop and backLeft then
            local xOffset = backLeft - rootLeft
            local yOffset = (backTop - rootTop) - 102
            button:SetPoint("TOPLEFT", root, "TOPLEFT", xOffset, yOffset)
            return
        end
    end

    button:SetPoint("TOPLEFT", root, "TOPLEFT", 52, -126)
end




local function HideWarning(root)
    if type(root) ~= "table" then
        return
    end
    if root.CPP_CustomerOrderCraftCacheBuyUnavailableText then
        root.CPP_CustomerOrderCraftCacheBuyUnavailableText:Hide()
    end
    if root.CPP_CustomerOrderCraftCacheBuyUnavailableSubText then
        root.CPP_CustomerOrderCraftCacheBuyUnavailableSubText:Hide()
    end
end

local function SizeButtonToText(button)
    if type(button) ~= "table" then
        return
    end

    local width = 96
    local getFontString = button.GetFontString
    if type(getFontString) == "function" then
        local okFont, fontString = pcall(getFontString, button)
        if okFont and fontString and type(fontString.GetStringWidth) == "function" then
            local okWidth, textWidth = pcall(fontString.GetStringWidth, fontString)
            if okWidth and type(textWidth) == "number" then
                width = math.max(96, math.ceil(textWidth + 28))
            end
        end
    end

    button:SetSize(width, 20)
end

local function EnsureButton(root)
    if type(root) ~= "table" then
        return nil
    end

    if not root.CPP_CustomerOrderShoppingListButton then
        local button = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
        button:SetText(BUTTON_TEXT)
        SizeButtonToText(button)
        button:SetFrameLevel((root:GetFrameLevel() or 1) + 60)
        button:SetScript("OnClick", OnButtonClick)
        button:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine("CraftCache Buy Queue", 1, 0.82, 0)
                GameTooltip:AddLine("Stages missing reagents for the selected crafting order recipe in CraftCache Auction > Buy.", 1, 1, 1, true)
                GameTooltip:Show()
            end
        end)
        button:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        root.CPP_CustomerOrderShoppingListButton = button
    end

    return root.CPP_CustomerOrderShoppingListButton
end

local function UpdateButton()
    local root = RootFrame()
    if not root or not SafeShown(root) then
        return
    end

    local button = EnsureButton(root)
    if not button then
        return
    end

    SizeButtonToText(button)

    local backButton = FindButtonByText(root, "Back")
    local onRecipePage = backButton ~= nil and SafeVisible(backButton)
    if onRecipePage then
        HideTrackRecipeControls(root)
        AnchorButton(root, button, backButton)
        button:SetEnabled(true)
        button:Show()
        HideWarning(root)
    else
        button:Hide()
        RestoreTrackRecipeControls()
        HideWarning(root)
    end
end

local updateScheduled = false
local followUpScheduled = false

local function RunScheduledUpdate()
    updateScheduled = false

    local root = RootFrame()
    if root and SafeShown(root) then
        UpdateButton()
    elseif root then
        if root.CPP_CustomerOrderShoppingListButton then
            root.CPP_CustomerOrderShoppingListButton:Hide()
        end
        RestoreTrackRecipeControls()
        HideWarning(root)
    end
end

local function ScheduleButtonUpdate()
    if updateScheduled then
        return
    end
    updateScheduled = true

    if C_Timer and C_Timer.After then
        C_Timer.After(0.05, RunScheduledUpdate)
    else
        RunScheduledUpdate()
    end
end

local function ScheduleButtonFollowUp()
    ScheduleButtonUpdate()
    if followUpScheduled then
        return
    end
    followUpScheduled = true

    if C_Timer and C_Timer.After then
        C_Timer.After(0.35, function()
            followUpScheduled = false
            ScheduleButtonUpdate()
        end)
    else
        followUpScheduled = false
    end
end

local function HookFrameRefresh(frame)
    if type(frame) ~= "table" or frame.CPP_CustomerOrderShoppingListHooked then
        return
    end
    frame.CPP_CustomerOrderShoppingListHooked = true

    local methods = { "Update", "Refresh", "RefreshList", "RefreshRecipeList", "SelectRecipe", "SetSelectedRecipe", "OnRecipeSelected", "OnShow", "OnHide" }
    for _, methodName in ipairs(methods) do
        if type(frame[methodName]) == "function" and hooksecurefunc then
            hooksecurefunc(frame, methodName, ScheduleButtonFollowUp)
        end
    end

    if frame.HookScript then
        if frame.HasScript and frame:HasScript("OnShow") then
            frame:HookScript("OnShow", ScheduleButtonFollowUp)
        end
        if frame.HasScript and frame:HasScript("OnHide") then
            frame:HookScript("OnHide", ScheduleButtonUpdate)
        end
    end
end

local function HookKnownCustomerOrderFrames()
    local root = RootFrame()
    if not root then
        return
    end

    HookFrameRefresh(root)

    local backButton = FindButtonByText(root, "Back", true)
    HookFrameRefresh(backButton)

    if type(root.GetChildren) == "function" then
        local children = { root:GetChildren() }
        for _, child in ipairs(children) do
            HookFrameRefresh(child)
        end
    end
end

local driver = CreateFrame("Frame")
local events = {
    "ADDON_LOADED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_CLOSE",
    "CRAFTINGORDERS_SHOW_CUSTOMER",
    "CRAFTINGORDERS_HIDE_CUSTOMER",
}
for _, eventName in ipairs(events) do
    pcall(driver.RegisterEvent, driver, eventName)
end

driver:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "Blizzard_Professions" and addonName ~= "Blizzard_ProfessionsTemplates" then
        return
    end
    HookKnownCustomerOrderFrames()
    ScheduleButtonFollowUp()
end)

