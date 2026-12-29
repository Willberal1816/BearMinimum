BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local EQUIP_SLOT_ORDER = {
    INVTYPE_HEAD = 1,
    INVTYPE_NECK = 2,
    INVTYPE_SHOULDER = 3,
    INVTYPE_CLOAK = 4,
    INVTYPE_CHEST = 5,
    INVTYPE_ROBE = 5,
    INVTYPE_BODY = 5,
    INVTYPE_WRIST = 6,
    INVTYPE_HAND = 7,
    INVTYPE_WAIST = 8,
    INVTYPE_LEGS = 9,
    INVTYPE_FEET = 10,
    INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 12,
    INVTYPE_WEAPON = 13,
    INVTYPE_WEAPONMAINHAND = 13,
    INVTYPE_2HWEAPON = 13,
    INVTYPE_RANGED = 13,
    INVTYPE_RANGEDRIGHT = 13,
    INVTYPE_THROWN = 13,
    INVTYPE_WEAPONOFFHAND = 14,
    INVTYPE_HOLDABLE = 14,
    INVTYPE_SHIELD = 14,
    INVTYPE_RELIC = 14,
    INVTYPE_TABARD = 15,
}

local MATERIAL_FAMILIES = {
    "ore", "metal", "stone", "bar", "herb", "pigment", "ink", "cloth", "thread",
    "leather", "hide", "skin", "scale", "chitin", "lumber", "wood", "log",
    "dust", "essence", "shard", "crystal", "gem", "jewel",
    "meat", "fish", "spice", "flask", "potion", "phial", "vial", "rune", "oil",
}

local MATERIAL_FAMILY_ALIASES = {
    metal = "ore",
    skin = "leather",
    wood = "lumber",
    log = "lumber",
    jewel = "gem",
    phial = "flask",
    vial = "flask",
}

local MATERIAL_FAMILY_ORDER = {}
for index, family in ipairs(MATERIAL_FAMILIES) do
    local normalized = MATERIAL_FAMILY_ALIASES[family] or family
    if not MATERIAL_FAMILY_ORDER[normalized] then MATERIAL_FAMILY_ORDER[normalized] = index end
end

local GEAR_EQUIP_LOCS = {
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
    INVTYPE_RANGEDRIGHT = true,
    INVTYPE_THROWN = true,
    INVTYPE_RELIC = true,
    INVTYPE_TABARD = true,
}

local function LowerText(value)
    return tostring(value or ""):lower()
end

local function TextContainsWord(text, word)
    word = tostring(word or "")
    if word == "" then return false end
    return text:find("%f[%a]" .. word .. "s?%f[%A]") ~= nil
end

local function SortName(item)
    local name = tostring(type(item) == "table" and (item.name or item.link or item.itemID) or "")
    return name:lower()
end

local function SortExpansion(item)
    return tonumber(type(item) == "table" and item.expacID or 0) or 0
end

local function SortLevel(item)
    local level = tonumber(type(item) == "table" and item.itemLevel or 0) or 0
    if level <= 0 and type(item) == "table" and type(item.itemKey) == "table" then
        level = tonumber(item.itemKey.itemLevel or item.itemKey.itemLvl or item.itemKey.level or 0) or 0
    end
    return level
end

local function IsGear(item)
    local equipLoc = tostring(type(item) == "table" and item.equipLoc or "")
    return type(item) == "table" and (item.isGear == true or GEAR_EQUIP_LOCS[equipLoc] == true)
end

local function EquipSlotOrder(item)
    return EQUIP_SLOT_ORDER[tostring(type(item) == "table" and item.equipLoc or "")] or 99
end

local function EquipmentSetInfo(item)
    if not IsGear(item) then return nil end
    if CCACHE_GetEquipmentSetSortInfoForItem then return CCACHE_GetEquipmentSetSortInfoForItem(item) end
    return nil
end

local function NormalizeMaterialFamily(family)
    family = LowerText(family)
    return MATERIAL_FAMILY_ALIASES[family] or family
end

local function MaterialFamily(item)
    local text = LowerText((type(item) == "table" and (item.name or "") or "") .. " " .. (type(item) == "table" and (item.subclassName or "") or ""))
    for _, family in ipairs(MATERIAL_FAMILIES) do
        if TextContainsWord(text, family) then return NormalizeMaterialFamily(family) end
    end
    return LowerText(type(item) == "table" and (item.subclassName or item.className or "") or "")
end

local function MaterialFamilyOrder(item)
    local family = MaterialFamily(item)
    return MATERIAL_FAMILY_ORDER[family] or 99, family
end

local function ExpansionRank(item)
    local expac = SortExpansion(item)
    if expac > 0 then return 100000 + expac end

    local level = SortLevel(item)
    if level >= 650 then return 90000 + math.floor(level / 25) end
    if level >= 400 then return 80000 + math.floor(level / 25) end
    if level >= 200 then return 70000 + math.floor(level / 25) end
    if level > 0 then return 60000 + math.floor(level / 25) end

    local itemID = tonumber(type(item) == "table" and item.itemID or 0) or 0
    if itemID > 0 then return math.floor(itemID / 10000) end
    return 0
end

local function LikeGroupKey(item)
    if type(item) ~= "table" then return "" end
    local family = MaterialFamily(item)
    if family and family ~= "" then return family end
    local subclass = LowerText(item.subclassName or "")
    if subclass ~= "" then return subclass end
    return LowerText(item.className or "")
end

local function SmartSortClass(item)
    if EquipmentSetInfo(item) then return 1 end
    if IsGear(item) then return 2 end
    local classID = tonumber(type(item) == "table" and item.classID or -1) or -1
    if classID == 7 or (type(item) == "table" and item.isCraftingReagent == true) then return 3 end
    if classID == 0 then return 4 end
    if classID == 9 then return 5 end
    if classID == 1 then return 6 end
    if classID == 12 then return 7 end
    return 8
end

local function SortTie(a, b)
    local an, bn = SortName(a), SortName(b)
    if an ~= bn then return an < bn end
    local ai, bi = tonumber(a and a.itemID or 0) or 0, tonumber(b and b.itemID or 0) or 0
    if ai ~= bi then return ai < bi end
    return tostring(a and a.locationText or "") < tostring(b and b.locationText or "")
end

local function CompareGearSetItems(a, b)
    local as, bs = EquipmentSetInfo(a), EquipmentSetInfo(b)
    local ao, bo = as and as.order or 9999, bs and bs.order or 9999
    if ao ~= bo then return ao < bo end
    local asl, bsl = EquipSlotOrder(a), EquipSlotOrder(b)
    if asl ~= bsl then return asl < bsl end
    return SortTie(a, b)
end

local function CompareLooseGear(a, b)
    local ae, be = ExpansionRank(a), ExpansionRank(b)
    if ae ~= be then return ae > be end
    local asl, bsl = EquipSlotOrder(a), EquipSlotOrder(b)
    if asl ~= bsl then return asl < bsl end
    local al, bl = SortLevel(a), SortLevel(b)
    if al ~= bl then return al > bl end
    local aq, bq = tonumber(a and a.quality or 0) or 0, tonumber(b and b.quality or 0) or 0
    if aq ~= bq then return aq > bq end
    return SortTie(a, b)
end

local function CompareNonGear(a, b)
    local afOrder, af = MaterialFamilyOrder(a)
    local bfOrder, bf = MaterialFamilyOrder(b)
    if afOrder ~= bfOrder then return afOrder < bfOrder end
    if af ~= bf then return af < bf end

    local ag, bg = LikeGroupKey(a), LikeGroupKey(b)
    if ag ~= bg then return ag < bg end

    local ae, be = ExpansionRank(a), ExpansionRank(b)
    if ae ~= be then return ae > be end

    local aq, bq = tonumber(a and a.quality or 0) or 0, tonumber(b and b.quality or 0) or 0
    if aq ~= bq then return aq < bq end

    return SortTie(a, b)
end

local function SortSmartDisplayItems(items)
    if type(items) ~= "table" then return items end
    table.sort(items, function(a, b)
        local ac, bc = SmartSortClass(a), SmartSortClass(b)
        if ac ~= bc then return ac < bc end
        if ac == 1 then return CompareGearSetItems(a, b) end
        if ac == 2 then return CompareLooseGear(a, b) end
        return CompareNonGear(a, b)
    end)
    return items
end

BearMinimum.CraftCache.Sort = BearMinimum.CraftCache.Sort or {}
BearMinimum.CraftCache.Sort.SmartDisplayItems = SortSmartDisplayItems

function CCACHE_SortSmartDisplayItems(items)
    return SortSmartDisplayItems(items)
end

function CCACHE_SortBankSmartItems(items)
    return SortSmartDisplayItems(items)
end
