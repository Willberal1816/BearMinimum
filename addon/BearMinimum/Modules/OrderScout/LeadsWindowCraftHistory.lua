-- BearMinimum OrderScout completed-craft history helpers.
-- Split out of LeadsWindow.lua to reduce top-level local pressure.

local function COS_LW_CraftTrim(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

function GetCompletedCraftListSafe(customerName)
    if customerName and COS_GetCompletedCraftsForCustomer then
        return COS_GetCompletedCraftsForCustomer(customerName)
    end
    if COS_GetCompletedCraftList then
        return COS_GetCompletedCraftList()
    end

    return {}
end

function FormatCraftValue(value)
    value = tostring(value or "")
    if value == "" then
        return "|cff808080—|r"
    end

    return value
end

function GetCurrentPlayerClassTokenForCraftName(name)
    name = COS_LW_CraftTrim(name)
    if name == "" or not UnitName or not UnitClass then
        return nil
    end

    local currentName = COS_LW_CraftTrim(UnitName("player"))
    local currentRealm = COS_LW_CraftTrim(GetRealmName and GetRealmName() or ""):gsub("%s+", "")
    local candidateBase = name:match("^([^%-]+)") or name
    local candidateRealm = name:match("%-(.+)$") or ""
    candidateRealm = candidateRealm:gsub("%s+", "")

    if name == currentName or (candidateBase == currentName and (candidateRealm == "" or candidateRealm == currentRealm)) then
        local _, classToken = UnitClass("player")
        return classToken
    end

    return nil
end

function FormatCraftPlayerName(name, classToken)
    name = COS_LW_CraftTrim(name)
    if name == "" then
        return FormatCraftValue(name)
    end

    classToken = classToken or GetCurrentPlayerClassTokenForCraftName(name)

    if COS_FormatPlayerNameWithClassColor then
        return COS_FormatPlayerNameWithClassColor(name, classToken)
    end

    return "|cffffd100" .. name .. "|r"
end


function GetCraftCustomerName(craft)
    return tostring(craft and (craft.customerName or craft.name) or "")
end

function GetCraftItemName(craft)
    local itemName = tostring(craft and (craft.itemName or craft.item or craft.itemLink) or "")
    if COS_CleanCraftedItemName then
        itemName = COS_CleanCraftedItemName(itemName)
        if craft and itemName ~= "" and craft.itemName ~= itemName then
            craft.itemName = itemName
        end
    end

    return itemName
end

function GetCraftItemDisplayText(craft)
    if not craft then
        return ""
    end

    local itemName = GetCraftItemName(craft)
    local itemLink = tostring(craft.itemLink or "")
    if (itemLink == "" or not itemLink:find("|Hitem:", 1, true)) and COS_ResolveItemLinkFromName then
        itemLink = COS_ResolveItemLinkFromName(craft.itemLink or craft.link or itemName) or ""
        if itemLink ~= "" then
            craft.itemLink = itemLink
        end
    end

    if itemLink ~= "" then
        return itemLink
    end

    return itemName
end

function GetCraftCommissionNumber(craft)
    local value = craft and craft.commission
    if type(value) == "number" then
        return value
    end

    value = tostring(value or "")
    local normalized = value:gsub(",", "")
    local total = 0
    local matched = false

    for amount, unit in normalized:gmatch("([%d%.]+)%s*([gGsScC])") do
        amount = tonumber(amount)
        if amount then
            unit = unit:lower()
            if unit == "g" then
                total = total + (amount * 10000)
            elseif unit == "s" then
                total = total + (amount * 100)
            else
                total = total + amount
            end
            matched = true
        end
    end

    if matched then
        return total
    end

    return tonumber(normalized:match("[%d%.]+")) or 0
end

function FormatCommissionTotal(crafts)
    local total = 0
    local hasCommission = false
    for _, craft in ipairs(crafts or {}) do
        local raw = craft and craft.commission
        if raw ~= nil and tostring(raw) ~= "" then
            total = total + GetCraftCommissionNumber(craft)
            hasCommission = true
        end
    end

    if not hasCommission then
        return "|cff808080—|r"
    end

    local copper = math.floor(total + 0.5)
    if BearMinimum and BearMinimum.FormatMoney then
        return BearMinimum.FormatMoney(copper, true)
    end
    return tostring(copper)
end

function GetCraftSortValue(craft, key)
    if key == "crafter" then
        return tostring(craft and craft.crafter or ""):lower()
    elseif key == "customerName" then
        return GetCraftCustomerName(craft):lower()
    elseif key == "itemName" then
        return GetCraftItemName(craft):lower()
    elseif key == "commission" then
        return GetCraftCommissionNumber(craft)
    end

    return tonumber(craft and craft.timestamp) or 0
end


function COS_FormatCraftCommissionCopper(copper, hasCommission)
    if not hasCommission then
        return "|cff808080—|r"
    end

    copper = math.floor((tonumber(copper) or 0) + 0.5)
    if BearMinimum and BearMinimum.FormatMoney then
        return BearMinimum.FormatMoney(copper, true)
    end
    return tostring(copper)
end

function COS_FormatCraftCommissionValue(value)
    if value == nil or tostring(value) == "" then
        return "|cff808080—|r"
    end

    if type(value) == "number" then
        return COS_FormatCraftCommissionCopper(value, true)
    end

    local text = tostring(value)
    local normalized = text:gsub(",", "")
    if normalized:find("[%d%.]+%s*[gGsScC]") then
        local fakeCraft = { commission = text }
        return COS_FormatCraftCommissionCopper(GetCraftCommissionNumber(fakeCraft), true)
    end

    return text
end

local function COS_LW_CraftSummaryKey(text)
    return COS_LW_CraftTrim(text):lower():gsub("%s+", " ")
end

local COS_LW_BASE_PROFESSION_SEQUENCE = {
    "alchemy",
    "blacksmithing",
    "enchanting",
    "engineering",
    "inscription",
    "jewelcrafting",
    "leatherworking",
    "tailoring",
}

local COS_LW_BASE_PROFESSION_NAMES = {
    alchemy = "Alchemy",
    blacksmithing = "Blacksmithing",
    enchanting = "Enchanting",
    engineering = "Engineering",
    inscription = "Inscription",
    jewelcrafting = "Jewelcrafting",
    leatherworking = "Leatherworking",
    tailoring = "Tailoring",
}

local function COS_LW_GetBaseCraftProfessionKey(professionName)
    local key = COS_LW_CraftSummaryKey(professionName)
    if key == "" then
        return ""
    end

    for _, baseKey in ipairs(COS_LW_BASE_PROFESSION_SEQUENCE) do
        if key == baseKey or key:find(baseKey, 1, true) then
            return baseKey
        end
    end

    return key
end

local function COS_LW_GetBaseCraftProfessionName(professionName)
    local key = COS_LW_GetBaseCraftProfessionKey(professionName)
    return COS_LW_BASE_PROFESSION_NAMES[key] or COS_LW_CraftTrim(professionName)
end


local function COS_LW_NormalizeCrafterName(name)
    name = COS_LW_CraftTrim(name):lower()
    local realmFirstName = name:match("^.+%s+%-%s+(.+)$")
    if realmFirstName then
        name = COS_LW_CraftTrim(realmFirstName)
    end
    name = name:match("^([^%-]+)") or name
    return COS_LW_CraftTrim(name)
end

local function COS_LW_GetCrafterDisplayName(name)
    name = COS_LW_CraftTrim(name)
    if name == "" then
        return "Unknown"
    end

    local realmFirstName = name:match("^.+%s+%-%s+(.+)$")
    if realmFirstName then
        name = COS_LW_CraftTrim(realmFirstName)
    end

    local playerFirstName = name:match("^([^%-]+)%-.+$")
    if playerFirstName then
        name = COS_LW_CraftTrim(playerFirstName)
    end

    if name == "" then
        return "Unknown"
    end
    return name
end

local function COS_LW_GetCrafterSummaryKey(name)
    local key = COS_LW_NormalizeCrafterName(name)
    if key == "" then
        return "unknown"
    end
    return key
end

local function COS_LW_GetCraftDatabase()
    return BearMinimum and BearMinimum.CraftDatabase or nil
end

local COS_LW_CRAFTING_SUMMARY_CACHE

local function ResolveCraftSummaryProfession(craft, itemName, cache)
    local profession = COS_LW_CraftTrim(craft and (craft.profession or craft.professionName))
    if profession ~= "" then
        return profession
    end

    local crafterName = COS_LW_CraftTrim(craft and craft.crafter)
    local query = COS_LW_CraftTrim((craft and (craft.itemLink or craft.link)) or itemName)
    local cacheKey = query .. "|" .. COS_LW_NormalizeCrafterName(crafterName)
    if query ~= "" and cache[cacheKey] ~= nil then
        return cache[cacheKey]
    end

    local resolved = ""
    local craftDB = COS_LW_GetCraftDatabase()
    if craftDB and type(craftDB.FindProfessionForItemFast) == "function" then
        resolved = COS_LW_CraftTrim(craftDB.FindProfessionForItemFast(query, crafterName))
    end

    if query ~= "" then
        cache[cacheKey] = resolved
    end
    return resolved
end

local function AddCraftSummaryProfessionItem(summaryData, professionName, craft, itemName)
    professionName = COS_LW_CraftTrim(professionName)
    if professionName == "" or professionName == "Unknown" then
        return
    end

    local key = COS_LW_GetBaseCraftProfessionKey(professionName)
    if key == "" then
        return
    end

    local profession = summaryData.professionItemMap[key]
    if not profession then
        profession = {
            professionName = COS_LW_GetBaseCraftProfessionName(professionName),
            sourceProfessionName = professionName,
            count = 0,
            commission = 0,
            hasCommission = false,
            itemMap = {},
            itemRows = {},
        }
        summaryData.professionItemMap[key] = profession
        table.insert(summaryData.professionRows, profession)
    end

    profession.count = profession.count + 1
    local rawCommission = craft and craft.commission
    if rawCommission ~= nil and tostring(rawCommission) ~= "" then
        profession.commission = (tonumber(profession.commission) or 0) + GetCraftCommissionNumber(craft)
        profession.hasCommission = true
    end

    itemName = COS_LW_CraftTrim(itemName)
    if itemName == "" then
        return
    end

    local itemKey = COS_LW_CraftSummaryKey(itemName)
    local item = profession.itemMap[itemKey]
    if not item then
        item = {
            name = itemName,
            itemName = itemName,
            itemLink = craft and craft.itemLink,
            itemID = craft and craft.itemID,
            count = 0,
        }
        profession.itemMap[itemKey] = item
        table.insert(profession.itemRows, item)
    end

    item.count = item.count + 1
    if not item.itemLink and craft and craft.itemLink then
        item.itemLink = craft.itemLink
    end
end

local function SortCraftSummaryProfessionRows(summaryData)
    for _, profession in ipairs(summaryData.professionRows or {}) do
        table.sort(profession.itemRows, function(a, b)
            if (tonumber(a.count) or 0) ~= (tonumber(b.count) or 0) then
                return (tonumber(a.count) or 0) > (tonumber(b.count) or 0)
            end
            return tostring(a.itemName or a.name or "") < tostring(b.itemName or b.name or "")
        end)
    end

    table.sort(summaryData.professionRows or {}, function(a, b)
        if (tonumber(a.count) or 0) ~= (tonumber(b.count) or 0) then
            return (tonumber(a.count) or 0) > (tonumber(b.count) or 0)
        end
        return tostring(a.professionName or "") < tostring(b.professionName or "")
    end)
end


local function GetOrCreateCraftingCrafterSummary(byCrafter, crafterRows, crafterName, classToken)
    local key = COS_LW_GetCrafterSummaryKey(crafterName)
    local crafter = byCrafter[key]
    if not crafter then
        crafter = {
            crafter = COS_LW_GetCrafterDisplayName(crafterName),
            crafterKey = key,
            classToken = classToken,
            count = 0,
            orders = 0,
            commission = 0,
            hasCommission = false,
        }
        byCrafter[key] = crafter
        table.insert(crafterRows, crafter)
    else
        if (not crafter.classToken or crafter.classToken == "") and classToken then
            crafter.classToken = classToken
        end
        if crafter.crafter == "Unknown" then
            crafter.crafter = COS_LW_GetCrafterDisplayName(crafterName)
        end
    end
    return crafter
end

local function IsCompletedSentCraftOrder(order)
    return type(order) == "table" and (order.source == "sent_activator_completed_craft" or COS_LW_CraftTrim(order.completedCraftID) ~= "")
end

local function AddCraftOrderSummaryData(summaryData, byCrafter, crafterRows, orders)
    if not COS_GetReceivedCraftOrderList then
        summaryData.totalOrders = 0
        return
    end

    local totalOrders = 0
    for _, order in ipairs(orders or {}) do
        if IsCompletedSentCraftOrder(order) then
            local crafter = GetOrCreateCraftingCrafterSummary(byCrafter, crafterRows, order.crafter, order.crafterClass)
            crafter.orders = (tonumber(crafter.orders) or 0) + 1
            totalOrders = totalOrders + 1
        end
    end

    summaryData.totalOrders = totalOrders
end

local function GetCraftingSummaryListToken(list)
    list = type(list) == "table" and list or {}
    local first = list[1]
    local last = list[#list]
    return table.concat({
        tostring(#list),
        COS_LW_CraftTrim(first and first.id),
        tostring(tonumber(first and first.timestamp) or 0),
        COS_LW_CraftTrim(last and last.id),
        tostring(tonumber(last and last.timestamp) or 0),
    }, "|")
end

local function GetCraftingSummaryCacheKey(crafts, orders)
    return GetCraftingSummaryListToken(crafts) .. "::" .. GetCraftingSummaryListToken(orders)
end

function COS_BuildCraftingSummary(crafts)
    local orders = COS_GetReceivedCraftOrderList and COS_GetReceivedCraftOrderList() or {}
    local cacheKey = GetCraftingSummaryCacheKey(crafts, orders)
    if COS_LW_CRAFTING_SUMMARY_CACHE and COS_LW_CRAFTING_SUMMARY_CACHE.key == cacheKey then
        return COS_LW_CRAFTING_SUMMARY_CACHE.data
    end

    local byCrafter = {}
    local crafterRows = {}
    local byItem = {}
    local itemRows = {}
    local totalCommission = 0
    local hasCommission = false
    local totalCrafts = 0
    local professionCache = {}
    local summaryData = {
        professionItemMap = {},
        professionRows = {},
    }

    for _, craft in ipairs(crafts or {}) do
        if type(craft) == "table" then
            totalCrafts = totalCrafts + 1
            local crafter = GetOrCreateCraftingCrafterSummary(byCrafter, crafterRows, craft.crafter, craft.crafterClass)
            crafter.count = crafter.count + 1
            local rawCommission = craft.commission
            local craftCommission = 0
            local craftHasCommission = false
            if rawCommission ~= nil and tostring(rawCommission) ~= "" then
                craftCommission = GetCraftCommissionNumber(craft)
                craftHasCommission = true
                crafter.commission = crafter.commission + craftCommission
                crafter.hasCommission = true
                totalCommission = totalCommission + craftCommission
                hasCommission = true
            end

            local itemName = COS_LW_CraftTrim(GetCraftItemName(craft))
            if itemName ~= "" then
                local item = byItem[itemName]
                if not item then
                    item = { name = itemName, itemName = itemName, itemLink = craft.itemLink, itemID = craft.itemID, count = 0 }
                    byItem[itemName] = item
                    table.insert(itemRows, item)
                end
                item.count = item.count + 1
                if craftHasCommission then
                    item.commission = (tonumber(item.commission) or 0) + craftCommission
                    item.hasCommission = true
                end
                if not item.itemLink and craft.itemLink then
                    item.itemLink = craft.itemLink
                end

                local professionName = ResolveCraftSummaryProfession(craft, itemName, professionCache)
                AddCraftSummaryProfessionItem(summaryData, professionName, craft, itemName)
            end
        end
    end

    AddCraftOrderSummaryData(summaryData, byCrafter, crafterRows, orders)

    table.sort(crafterRows, function(a, b)
        local ao = tonumber(a.orders) or 0
        local bo = tonumber(b.orders) or 0
        if ao ~= bo then
            return ao > bo
        end
        if a.count ~= b.count then
            return a.count > b.count
        end
        if a.commission ~= b.commission then
            return a.commission > b.commission
        end
        return tostring(a.crafter or "") < tostring(b.crafter or "")
    end)

    table.sort(itemRows, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    SortCraftSummaryProfessionRows(summaryData)

    summaryData.totalCrafts = totalCrafts
    summaryData.totalOrders = tonumber(summaryData.totalOrders) or 0
    summaryData.totalCommission = totalCommission
    summaryData.hasCommission = hasCommission
    summaryData.crafterRows = crafterRows
    summaryData.itemRows = itemRows

    COS_LW_CRAFTING_SUMMARY_CACHE = {
        key = cacheKey,
        data = summaryData,
    }
    return summaryData
end
