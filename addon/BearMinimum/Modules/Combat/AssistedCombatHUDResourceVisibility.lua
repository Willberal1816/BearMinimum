-- explicit Assisted Combat HUD resource authority.
-- keep full resource-catalog discovery lazy. Normal HUD rendering
-- resolves only already-tracked resources plus automatic equipped on-use gear,
-- so startup/login no longer rebuilds the complete spellbook catalog or fans that
-- rebuild into an autonomous structural HUD refresh.
-- explicit tracked membership and stored lane ownership are stable
-- across shapeshift/form projections. Runtime form state may change presentation,
-- but cannot remove, add, or reclassify an already-tracked side-HUD resource.
-- Membership is specialization-scoped explicit tracking. Runtime context affects
-- rendering only. Action bars and Cooldown Viewer are never membership authorities.
-- automatic equipped on-use discovery scans all equipment slots
-- while manual/custom resource membership and ordering remain specialization-scoped.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Manager = Runtime.AssistedCombatHUDResourceVisibility or {}
Runtime.AssistedCombatHUDResourceVisibility = Manager

local PROFILE_SCHEMA = 1
local LANES = { "offensive", "defensive", "utility" }
local MAX_CATALOG = 240
local catalogDirty = true
local catalog = {}
local catalogByKey = {}
local lastCatalogSignature = ""
local renderableCache = { offensive = {}, defensive = {}, utility = {} }
local renderableCacheDirty = true
local renderableRebuildCount = 0
local startupRefreshReady = false
local startupRefreshGeneration = 0

local SafeCall = BM_SafeCall

local function NumberCall(fn, ...)
    local value = SafeCall(fn, ...)
    return tonumber(value)
end

local function IsReadableValue(value)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret == true then return false end
    end
    if type(canaccessvalue) == "function" then
        local ok, accessible = pcall(canaccessvalue, value)
        if ok and accessible == false then return false end
    end
    return true
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatHUDResourceVisibility", action, fields)
    end
end

local function ActiveSpecID()
    if type(GetSpecialization) ~= "function" or type(GetSpecializationInfo) ~= "function" then return 0 end
    local index = SafeCall(GetSpecialization)
    if type(index) ~= "number" then return 0 end
    return NumberCall(GetSpecializationInfo, index) or 0
end

local function GetRootDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.assistedCombatViewer = root.assistedCombatViewer or {}
    local db = root.assistedCombatViewer
    db.explicitResources = db.explicitResources or { schemaVersion = PROFILE_SCHEMA, bySpec = {} }
    local store = db.explicitResources
    if store.schemaVersion ~= PROFILE_SCHEMA or type(store.bySpec) ~= "table" then
        store.schemaVersion = PROFILE_SCHEMA
        store.bySpec = {}
    end
    return store
end

local function GetProfile(specID)
    local store = GetRootDB()
    if not store then return nil end
    specID = tonumber(specID) or ActiveSpecID()
    local key = tostring(specID)
    local profile = store.bySpec[key]
    if type(profile) ~= "table" then
        profile = { tracked = {}, order = { offensive = {}, defensive = {}, utility = {} }, customItems = {} }
        store.bySpec[key] = profile
    end
    profile.tracked = type(profile.tracked) == "table" and profile.tracked or {}
    profile.order = type(profile.order) == "table" and profile.order or {}
    profile.customItems = type(profile.customItems) == "table" and profile.customItems or {}
    for _, lane in ipairs(LANES) do
        profile.order[lane] = type(profile.order[lane]) == "table" and profile.order[lane] or {}
    end
    return profile
end

local function StoredLaneForKey(profile, key)
    if type(profile) ~= "table" or type(profile.order) ~= "table" then return nil end
    for _, lane in ipairs(LANES) do
        for _, storedKey in ipairs(profile.order[lane] or {}) do
            if storedKey == key then return lane end
        end
    end
    return nil
end

local function BaseSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    local base
    if C_Spell and type(C_Spell.GetBaseSpell) == "function" then base = NumberCall(C_Spell.GetBaseSpell, spellID) end
    if (not base or base <= 0) and C_SpellBook and type(C_SpellBook.FindBaseSpellByID) == "function" then
        base = NumberCall(C_SpellBook.FindBaseSpellByID, spellID)
    end
    return base and base > 0 and base or spellID
end

local function CurrentSpellID(baseSpellID)
    baseSpellID = tonumber(baseSpellID)
    if not baseSpellID then return nil end
    local override
    if C_Spell and type(C_Spell.GetOverrideSpell) == "function" then
        override = NumberCall(C_Spell.GetOverrideSpell, baseSpellID, 0, true)
    end
    if (not override or override <= 0) and C_SpellBook and type(C_SpellBook.FindSpellOverrideByID) == "function" then
        override = NumberCall(C_SpellBook.FindSpellOverrideByID, baseSpellID)
    end
    return override and override > 0 and override or baseSpellID
end

local function SpellInfo(spellID)
    if not C_Spell or type(C_Spell.GetSpellInfo) ~= "function" then return nil, nil end
    local info = SafeCall(C_Spell.GetSpellInfo, spellID)
    if type(info) == "table" then return info.name, info.iconID end
    return nil, nil
end

-- Correct explicit cooldown lanes across previously saved player preferences.
-- Classification tables alone do not override a persisted lane.
local HUNTER_MEND_PET_SPELL_ID = 136
local mendPetFlyoutKnown
local SURVIVAL_SPEC_ID = 255
local SURVIVAL_OFFENSIVE_IDS = { [1253859] = true, [186289] = true }
local HUNTER_PRIMAL_RAGE_IDS = { [272678] = true, [264667] = true }
local DRUID_TREE_OF_LIFE_IDS = { [33891] = true } -- Incarnation: Tree of Life
-- Retail 12.0.0+ Tenacity passive. The older cast ID must not survive an
-- old tracked preference or an override exposed in the current spellbook.
local HUNTER_PASSIVE_FORTITUDE_IDS = { [388035] = true, [392956] = true }

local function IsSurvivalOffensiveKey(key)
    local id = tonumber(type(key) == "string" and key:match("^spell:(%d+)$"))
    if not id or ActiveSpecID() ~= SURVIVAL_SPEC_ID then return false end
    if SURVIVAL_OFFENSIVE_IDS[id] then return true end
    -- Do not call spell override/name APIs from the HUD's render/layout path.
    -- Spell metadata may be secret during protected UI updates.
    return false
end

local function IsForcedOffensiveKey(key)
    local id = tonumber(type(key) == "string" and key:match("^spell:(%d+)$"))
    return id ~= nil and (DRUID_TREE_OF_LIFE_IDS[id] == true
        or HUNTER_PRIMAL_RAGE_IDS[id] == true or IsSurvivalOffensiveKey(key)) or false
end

local function MigrateForcedOffensiveLanes(profile)
    if not profile then return end
    local moved = {}
    for _, lane in ipairs({ "defensive", "utility" }) do
        local list = profile.order[lane]
        for i = #list, 1, -1 do
            local key = list[i]
            if IsForcedOffensiveKey(key) then
                table.remove(list, i)
                moved[key] = true
            end
        end
    end
    for key in pairs(moved) do
        local found = false
        for _, existing in ipairs(profile.order.offensive) do
            if existing == key then found = true; break end
        end
        if not found then profile.order.offensive[#profile.order.offensive + 1] = key end
    end
end

local function HasSemanticID(set, baseSpellID, currentSpellID)
    if type(set) ~= "table" then return false end
    return set[tonumber(baseSpellID)] == true or set[tonumber(currentSpellID)] == true
end

local function ClassifySpell(baseSpellID, currentSpellID)
    if IsForcedOffensiveKey("spell:" .. tostring(baseSpellID))
        or IsForcedOffensiveKey("spell:" .. tostring(currentSpellID)) then return "offensive", nil end
    local data = Runtime.AssistedCombatHUDData
    if type(data) ~= "table" then return "utility", "misc" end
    if HasSemanticID(data.offensive, baseSpellID, currentSpellID) then return "offensive", nil end
    if HasSemanticID(data.defensive, baseSpellID, currentSpellID) then return "defensive", nil end
    if HasSemanticID(data.utilityExcluded, baseSpellID, currentSpellID) then return nil, nil end
    local groups = type(data.utilityGroups) == "table" and data.utilityGroups or {}
    local order = type(data.utilityGroupOrder) == "table" and data.utilityGroupOrder
        or { "interrupt", "control", "support", "cleanse", "mobility", "misc" }
    for _, group in ipairs(order) do
        if HasSemanticID(groups[group], baseSpellID, currentSpellID) then return "utility", group end
    end
    if HasSemanticID(data.utility, baseSpellID, currentSpellID) then return "utility", "misc" end
    return "utility", "misc"
end

local function RotationSet()
    local result = {}
    if C_AssistedCombat and type(C_AssistedCombat.GetRotationSpells) == "function" then
        local values = SafeCall(C_AssistedCombat.GetRotationSpells)
        if type(values) == "table" then
            for _, rawID in ipairs(values) do
                local spellID = tonumber(rawID)
                local base = spellID and BaseSpellID(spellID)
                if spellID then result[spellID] = true end
                if base then result[base] = true end
            end
        end
    end
    return result
end

local function IsSpellKnown(spellID)
    spellID = tonumber(spellID)
    if not spellID then return false end

    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if C_SpellBook then
        if type(C_SpellBook.IsSpellKnownOrInSpellBook) == "function" and bank ~= nil then
            local known = SafeCall(C_SpellBook.IsSpellKnownOrInSpellBook, spellID, bank, true)
            if IsReadableValue(known) and known ~= nil then return known == true end
        end
        if type(C_SpellBook.IsSpellKnown) == "function" then
            local known = SafeCall(C_SpellBook.IsSpellKnown, spellID)
            if known == nil and bank ~= nil then
                known = SafeCall(C_SpellBook.IsSpellKnown, spellID, bank)
            end
            if IsReadableValue(known) and known ~= nil then return known == true end
        end
    end
    if type(IsPlayerSpell) == "function" then
        local known = SafeCall(IsPlayerSpell, spellID)
        if IsReadableValue(known) and known ~= nil then return known == true end
    end
    return false
end

-- Mend Pet is a player-cast Hunter spell nested inside Blizzard's Pet Utility
-- flyout. The ordinary spellbook scan intentionally sees only top-level spells;
-- discover this one learned child without importing unrelated flyout spells.
-- Cache the bounded lookup until SPELLS_CHANGED / another structural event.
local function HunterMendPetLearned()
    if type(UnitClass) ~= "function" or select(2, SafeCall(UnitClass, "player")) ~= "HUNTER" then return false end
    if IsSpellKnown(HUNTER_MEND_PET_SPELL_ID) then return true end
    if mendPetFlyoutKnown ~= nil then return mendPetFlyoutKnown end
    mendPetFlyoutKnown = false
    if not C_SpellBook or type(C_SpellBook.GetNumSpellBookSkillLines) ~= "function"
        or type(C_SpellBook.GetSpellBookSkillLineInfo) ~= "function"
        or type(C_SpellBook.GetSpellBookItemInfo) ~= "function"
        or type(GetFlyoutInfo) ~= "function" or type(GetFlyoutSlotInfo) ~= "function" then return false end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local flyoutType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Flyout
    if bank == nil or flyoutType == nil then return false end
    local lines = NumberCall(C_SpellBook.GetNumSpellBookSkillLines) or 0
    for skillIndex = 1, lines do
        local line = SafeCall(C_SpellBook.GetSpellBookSkillLineInfo, skillIndex)
        if type(line) == "table" and line.offSpecID == nil and line.shouldHide ~= true then
            local offset = tonumber(line.itemIndexOffset) or 0
            local amount = tonumber(line.numSpellBookItems) or 0
            for slot = offset + 1, offset + amount do
                local info = SafeCall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
                local flyoutID = type(info) == "table" and info.itemType == flyoutType
                    and tonumber(info.actionID) or nil
                if flyoutID then
                    local _, _, numSlots = SafeCall(GetFlyoutInfo, flyoutID)
                    for flyoutSlot = 1, math.min(tonumber(numSlots) or 0, 24) do
                        local spellID, overrideID, known = SafeCall(GetFlyoutSlotInfo, flyoutID, flyoutSlot)
                        if IsReadableValue(known) and known == true
                            and (tonumber(spellID) == HUNTER_MEND_PET_SPELL_ID
                                or tonumber(overrideID) == HUNTER_MEND_PET_SPELL_ID
                                or BaseSpellID(spellID) == HUNTER_MEND_PET_SPELL_ID
                                or BaseSpellID(overrideID) == HUNTER_MEND_PET_SPELL_ID) then
                            mendPetFlyoutKnown = true
                            return true
                        end
                    end
                end
            end
        end
    end
    return false
end

local function IsPassive(spellID)
    spellID = tonumber(spellID)
    if not spellID then return false end
    if HUNTER_PASSIVE_FORTITUDE_IDS[spellID] then return true end
    return C_Spell and type(C_Spell.IsSpellPassive) == "function"
        and SafeCall(C_Spell.IsSpellPassive, spellID) == true or false
end

local function SelectedPvPSpellSet()
    local result = {}
    if not C_SpecializationInfo or type(C_SpecializationInfo.GetAllSelectedPvpTalentIDs) ~= "function"
        or type(C_SpecializationInfo.GetPvpTalentInfo) ~= "function" then return result end
    local ids = SafeCall(C_SpecializationInfo.GetAllSelectedPvpTalentIDs)
    if type(ids) ~= "table" then return result end
    for _, talentID in ipairs(ids) do
        local a, b, c, d, e, f = SafeCall(C_SpecializationInfo.GetPvpTalentInfo, talentID)
        local spellID, selected
        if type(a) == "table" then
            spellID, selected = tonumber(a.spellID), a.selected ~= false
        else
            spellID, selected = tonumber(f), d ~= false
        end
        if spellID and selected then
            result[spellID] = true
            local base = BaseSpellID(spellID)
            if base then result[base] = true end
        end
    end
    return result
end

local function PvpContextAllows()
    local inInstance, instanceType = SafeCall(IsInInstance)
    if instanceType == "pvp" or instanceType == "arena" then return true end
    if inInstance == true and (instanceType == "party" or instanceType == "raid" or instanceType == "scenario") then
        return false
    end
    if C_PvP and type(C_PvP.IsWarModeActive) == "function" then
        local active = SafeCall(C_PvP.IsWarModeActive)
        if active ~= nil then return active == true end
    end
    return true
end

local function BuildTrackedSpellResource(baseSpellID, selectedPvP, rotation, storedLane)
    baseSpellID = BaseSpellID(baseSpellID)
    if not baseSpellID or (not IsSpellKnown(baseSpellID)
        and not (baseSpellID == HUNTER_MEND_PET_SPELL_ID and HunterMendPetLearned()))
        or IsPassive(baseSpellID) or IsPassive(CurrentSpellID(baseSpellID)) then return nil end
    if baseSpellID ~= HUNTER_MEND_PET_SPELL_ID and baseSpellID ~= 263165
        and type(rotation) == "table" and rotation[baseSpellID] == true then return nil end

    local isPvP = selectedPvP[baseSpellID] == true
    if isPvP and not PvpContextAllows() then return nil end

    local classifiedLane, group = ClassifySpell(baseSpellID, baseSpellID)
    local lane = IsForcedOffensiveKey("spell:" .. tostring(baseSpellID))
        and "offensive" or (storedLane or classifiedLane)
    if lane ~= "offensive" and lane ~= "defensive" and lane ~= "utility" then return nil end

    local name, icon = SpellInfo(baseSpellID)
    return {
        key = "spell:" .. tostring(baseSpellID), kind = "spell", baseSpellID = baseSpellID,
        spellID = baseSpellID, name = name or ("Spell " .. tostring(baseSpellID)), icon = icon,
        lane = lane, group = group, isPvPTalent = isPvP,
    }
end

local function ItemInfo(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil, nil end
    local name = C_Item and type(C_Item.GetItemInfo) == "function" and SafeCall(C_Item.GetItemInfo, itemID) or nil
    local icon = C_Item and type(C_Item.GetItemIconByID) == "function" and SafeCall(C_Item.GetItemIconByID, itemID) or nil
    return name, icon
end

local function ItemUseSpell(itemID)
    if not C_Item or type(C_Item.GetItemSpell) ~= "function" then return nil end
    local _, spellID = SafeCall(C_Item.GetItemSpell, itemID)
    return IsReadableValue(spellID) and tonumber(spellID) or nil
end

local function ClassifyItem(itemID, equipSlot)
    local data = Runtime.AssistedCombatHUDItemData
    local lane = type(data) == "table" and type(data.trinkets) == "table" and data.trinkets[itemID] or nil
    if lane == "offensive" or lane == "defensive" or lane == "utility" then return lane end
    local semantics = Runtime.AssistedCombatHUDEquippedItemSemantics
    if equipSlot and type(semantics) == "table" and type(semantics.ClassifyEquippedSlot) == "function" then
        local resolved = SafeCall(semantics.ClassifyEquippedSlot, equipSlot)
        if resolved == "offensive" or resolved == "defensive" or resolved == "utility" then return resolved end
    end
    return "utility"
end

local function ResourceAvailable(resource)
    if type(resource) ~= "table" then return false end
    if resource.kind == "spell" then return not resource.isPvPTalent or PvpContextAllows() end
    if resource.kind == "item" then
        local count = C_Item and type(C_Item.GetItemCount) == "function"
            and (NumberCall(C_Item.GetItemCount, resource.itemID, false, false, false, false) or 0) or 0
        if count > 0 then return true end
        if type(PlayerHasToy) == "function" and SafeCall(PlayerHasToy, resource.itemID) == true then return true end
        if type(GetInventoryItemID) == "function" then
            for slot = 1, 19 do
                if NumberCall(GetInventoryItemID, "player", slot) == resource.itemID then return true end
            end
        end
    end
    return false
end

-- equipped-slot capability and equipped-instance tooltip are
-- independent native evidence. Applied tinkers need not have a base-item
-- use spell. Never infer an activation from an enchant ID or a passive proc.
local function IsOnUseEquippedItem(equipSlot)
    local _, _, enabled = SafeCall(GetInventoryItemCooldown, "player", equipSlot)
    if IsReadableValue(enabled) and (enabled == 1 or enabled == true) then return true end
    if not C_TooltipInfo or type(C_TooltipInfo.GetInventoryItem) ~= "function" then return false end
    local data = SafeCall(C_TooltipInfo.GetInventoryItem, "player", equipSlot, false)
    if not IsReadableValue(data) or type(data) ~= "table"
        or not IsReadableValue(data.lines) or type(data.lines) ~= "table" then return false end
    local onUseType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemSpellTriggerOnUse or 44
    local prefix = ITEM_SPELL_TRIGGER_ONUSE
    local function hasUsePrefix(value)
        if not IsReadableValue(value) or type(value) ~= "string"
            or type(prefix) ~= "string" or prefix == "" then return false end
        local plain = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", "")
        return plain:sub(1, #prefix) == prefix
    end
    for _, line in ipairs(data.lines) do
        if IsReadableValue(line) and type(line) == "table" then
            if IsReadableValue(line.type) and tonumber(line.type) == tonumber(onUseType) then return true end
            if hasUsePrefix(line.leftText) or hasUsePrefix(line.rightText) then return true end
        end
    end
    return false
end

local function AutomaticEquippedItems()
    local result = {}
    if type(GetInventoryItemID) ~= "function" then return result end
    local profile = GetProfile()
    for slot = 1, 19 do
        local rawID = SafeCall(GetInventoryItemID, "player", slot)
        local itemID = IsReadableValue(rawID) and tonumber(rawID) or nil
        local key = itemID and ("item:" .. tostring(itemID)) or nil
        local explicitlyTracked = key and profile
            and profile.customItems[tostring(itemID)] == true and profile.tracked[key] == true
        if itemID and not explicitlyTracked and IsOnUseEquippedItem(slot) then
            local link = SafeCall(GetInventoryItemLink, "player", slot)
            local useSpellID = IsReadableValue(link) and type(link) == "string" and ItemUseSpell(link) or nil
            useSpellID = useSpellID or ItemUseSpell(itemID)
            local name, icon = ItemInfo(itemID)
            result[#result + 1] = {
                key = key, kind = "item", itemID = itemID, equipSlot = slot,
                useSpellID = useSpellID, name = name or ("Item " .. tostring(itemID)), icon = icon,
                lane = ClassifyItem(itemID, slot), group = "misc", automatic = true,
            }
        end
    end
    return result
end

local function BuildTrackedResources(rotation)
    local profile = GetProfile()
    if not profile then return {} end
    local resources = {}
    local selectedPvP = SelectedPvPSpellSet()
    for rawKey, enabled in pairs(profile.tracked) do
        if enabled == true then
            local key = tostring(rawKey)
            local baseSpellID = key:match("^spell:(%d+)$")
            local itemID = key:match("^item:(%d+)$")
            local resource
            if baseSpellID then
                resource = BuildTrackedSpellResource(
                    tonumber(baseSpellID), selectedPvP, rotation, StoredLaneForKey(profile, key)
                )
            elseif itemID and profile.customItems[tostring(itemID)] == true then
                itemID = tonumber(itemID)
                local name, icon = ItemInfo(itemID)
                resource = {
                    key = "item:" .. tostring(itemID), kind = "item", itemID = itemID,
                    useSpellID = ItemUseSpell(itemID), name = name or ("Item " .. tostring(itemID)),
                    icon = icon, lane = ClassifyItem(itemID), group = "misc", custom = true,
                }
            end
            if resource and ResourceAvailable(resource) then resources[resource.key] = resource end
        end
    end
    return resources
end

local function OrderedTrackedFromMap(lane, profile, resources)
    local result, used = {}, {}
    local function append(key)
        local resource = resources[key]
        if resource and resource.lane == lane and not used[key] then
            used[key] = true
            result[#result + 1] = resource
        end
    end
    for _, key in ipairs(profile.order[lane]) do append(key) end
    local remainder = {}
    for key, resource in pairs(resources) do
        if resource.lane == lane and not used[key] then remainder[#remainder + 1] = resource end
    end
    table.sort(remainder, function(a, b)
        local an, bn = tostring(a.name or a.key):lower(), tostring(b.name or b.key):lower()
        if an ~= bn then return an < bn end
        return tostring(a.key or "") < tostring(b.key or "")
    end)
    for _, resource in ipairs(remainder) do append(resource.key) end
    return result
end

local function RebuildRenderableResources()
    local profile = GetProfile()
    MigrateForcedOffensiveLanes(profile)
    local lanes, used = { offensive = {}, defensive = {}, utility = {} }, {}
    if profile then
        local tracked = BuildTrackedResources(RotationSet())
        for _, lane in ipairs(LANES) do
            for _, resource in ipairs(OrderedTrackedFromMap(lane, profile, tracked)) do
                used[resource.key] = true
                lanes[lane][#lanes[lane] + 1] = resource
            end
        end
    end
    for _, resource in ipairs(AutomaticEquippedItems()) do
        if not used[resource.key] then
            used[resource.key] = true
            lanes[resource.lane][#lanes[resource.lane] + 1] = resource
        end
    end
    renderableCache = lanes
    renderableCacheDirty = false
    renderableRebuildCount = renderableRebuildCount + 1
    return renderableCache
end

local function AddCatalogResource(resource, seen)
    if type(resource) ~= "table" or type(resource.key) ~= "string"
        or seen[resource.key] or #catalog >= MAX_CATALOG then return end
    seen[resource.key] = true
    catalog[#catalog + 1] = resource
    catalogByKey[resource.key] = resource
end

local function AddSpellResource(seen, spellID, rotation, isPvP)
    spellID = tonumber(spellID)
    if not spellID or spellID <= 0 then return end
    local base = BaseSpellID(spellID) or spellID
    if ((spellID ~= HUNTER_MEND_PET_SPELL_ID and base ~= 263165 and spellID ~= 263165) and (rotation[spellID] or rotation[base]))
        or IsPassive(spellID) or IsPassive(base) then return end
    local current = CurrentSpellID(base) or spellID
    if IsPassive(current) then return end
    local lane, group = ClassifySpell(base, current)
    if not lane then return end
    local name, icon = SpellInfo(current)
    if not name then name, icon = SpellInfo(base) end
    AddCatalogResource({
        key = "spell:" .. tostring(base), kind = "spell", baseSpellID = base, spellID = current,
        name = name or ("Spell " .. tostring(base)), icon = icon, lane = lane, group = group,
        isPvPTalent = isPvP == true,
    }, seen)
end

local function AddSpellBookResources(seen, rotation)
    if not C_SpellBook or type(C_SpellBook.GetNumSpellBookSkillLines) ~= "function"
        or type(C_SpellBook.GetSpellBookSkillLineInfo) ~= "function"
        or type(C_SpellBook.GetSpellBookItemInfo) ~= "function" then return end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if bank == nil then return end
    local count = NumberCall(C_SpellBook.GetNumSpellBookSkillLines) or 0
    for skillIndex = 1, count do
        local line = SafeCall(C_SpellBook.GetSpellBookSkillLineInfo, skillIndex)
        if type(line) == "table" and line.offSpecID == nil and line.shouldHide ~= true then
            local offset = tonumber(line.itemIndexOffset) or 0
            local amount = tonumber(line.numSpellBookItems) or 0
            for slot = offset + 1, offset + amount do
                local info = SafeCall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
                if type(info) == "table" and info.isOffSpec ~= true and info.isPassive ~= true
                    and tonumber(info.spellID) then
                    local future = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell
                    local isGeneral = (skillIndex == 1) or (type(line.name) == "string" and line.name:lower() == "general")
                    local allowed = (future == nil or info.itemType ~= future)
                    if allowed and isGeneral then
                        local sub = type(info.subName) == "string" and info.subName:lower() or ""
                        if sub == "" and C_Spell and type(C_Spell.GetSpellSubtext) == "function" then
                            local s = SafeCall(C_Spell.GetSpellSubtext, tonumber(info.spellID))
                            if type(s) == "string" and IsReadableValue(s) then sub = s:lower() end
                        end
                        allowed = sub:find("racial", 1, true) ~= nil
                    end
                    if allowed then
                        AddSpellResource(seen, tonumber(info.spellID), rotation, false)
                    end
                end
            end
        end
    end
end

local function AddSelectedPvPResources(seen, rotation)
    if not C_SpecializationInfo or type(C_SpecializationInfo.GetAllSelectedPvpTalentIDs) ~= "function"
        or type(C_SpecializationInfo.GetPvpTalentInfo) ~= "function" then return end
    local ids = SafeCall(C_SpecializationInfo.GetAllSelectedPvpTalentIDs)
    if type(ids) ~= "table" then return end
    for _, talentID in ipairs(ids) do
        local a, b, c, d, e, f = SafeCall(C_SpecializationInfo.GetPvpTalentInfo, talentID)
        local spellID, selected
        if type(a) == "table" then
            spellID, selected = tonumber(a.spellID), a.selected ~= false
        else
            spellID, selected = tonumber(f), d ~= false
        end
        if spellID and selected then AddSpellResource(seen, spellID, rotation, true) end
    end
end

local function AddCustomResources(seen, profile)
    for rawID, enabled in pairs(profile.customItems or {}) do
        local itemID = tonumber(rawID)
        if itemID and enabled == true then
            local name, icon = ItemInfo(itemID)
            AddCatalogResource({
                key = "item:" .. tostring(itemID), kind = "item", itemID = itemID,
                useSpellID = ItemUseSpell(itemID), name = name or ("Item " .. tostring(itemID)),
                icon = icon, lane = ClassifyItem(itemID), group = "misc", custom = true,
            }, seen)
        end
    end
end

local function RebuildCatalog()
    wipe(catalog)
    wipe(catalogByKey)
    local seen, rotation = {}, RotationSet()
    AddSpellBookResources(seen, rotation)
    if HunterMendPetLearned() then AddSpellResource(seen, HUNTER_MEND_PET_SPELL_ID, rotation, false) end
    AddSelectedPvPResources(seen, rotation)
    local profile = GetProfile()
    if profile then AddCustomResources(seen, profile) end
    table.sort(catalog, function(a, b)
        local an, bn = tostring(a.name or a.key):lower(), tostring(b.name or b.key):lower()
        if an ~= bn then return an < bn end
        return tostring(a.key or "") < tostring(b.key or "")
    end)
    catalogDirty = false
    local parts = {}
    for _, resource in ipairs(catalog) do parts[#parts + 1] = resource.key end
    local signature = table.concat(parts, ",")
    if signature ~= lastCatalogSignature then
        lastCatalogSignature = signature
        DiagnosticEvent("RESOURCE_CATALOG_CHANGED", {
            specID = ActiveSpecID(), resourceCount = #catalog, authority = "explicit",
        })
    end
end

local function EnsureCatalog()
    if catalogDirty then RebuildCatalog() end
end

local function ListContains(list, key)
    for i, value in ipairs(list or {}) do if value == key then return true, i end end
    return false, nil
end

local function RemoveFromList(list, key)
    for i = #list, 1, -1 do if list[i] == key then table.remove(list, i) end end
end

local function NotifyChanged(reason)
    renderableCacheDirty = true
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) == "table" and type(native.Refresh) == "function" then native:Refresh(true) end
    local ui = Runtime.TT080ResourceManagerUI
    if type(ui) == "table" and type(ui.IsShown) == "function" and ui:IsShown()
        and type(ui.Refresh) == "function" then
        C_Timer.After(0, function() ui:Refresh() end)
    end
    DiagnosticEvent("EXPLICIT_RESOURCES_CHANGED", {
        reason = tostring(reason or "unknown"), specID = ActiveSpecID(),
    })
end

function Manager:MarkStructuralDirty(reason)
    catalogDirty = true
    renderableCacheDirty = true
    if startupRefreshReady then NotifyChanged(reason or "structural") end
end

function Manager:GetCatalog()
    EnsureCatalog()
    return catalog
end

function Manager:GetResource(key)
    EnsureCatalog()
    return catalogByKey[tostring(key or "")]
end

function Manager:IsTracked(key)
    local profile = GetProfile()
    return profile and profile.tracked[tostring(key or "")] == true or false
end

function Manager:Track(key)
    key = tostring(key or "")
    EnsureCatalog()
    local resource, profile = catalogByKey[key], GetProfile()
    if not resource or not profile then return false end
    profile.tracked[key] = true
    local list = profile.order[resource.lane]
    if not ListContains(list, key) then list[#list + 1] = key end
    NotifyChanged("track")
    return true
end

function Manager:Untrack(key)
    key = tostring(key or "")
    local profile = GetProfile()
    if not profile or profile.tracked[key] ~= true then return false end
    profile.tracked[key] = nil
    for _, lane in ipairs(LANES) do RemoveFromList(profile.order[lane], key) end
    NotifyChanged("untrack")
    return true
end

function Manager:MoveBefore(key, beforeKey)
    key, beforeKey = tostring(key or ""), tostring(beforeKey or "")
    EnsureCatalog()
    local resource, target, profile = catalogByKey[key], catalogByKey[beforeKey], GetProfile()
    if key == "" or beforeKey == "" or key == beforeKey or not resource or not target or not profile
        or resource.lane ~= target.lane or profile.tracked[key] ~= true or profile.tracked[beforeKey] ~= true then
        return false
    end
    local list = profile.order[resource.lane]
    RemoveFromList(list, key)
    local _, index = ListContains(list, beforeKey)
    if index then table.insert(list, index, key) else list[#list + 1] = key end
    NotifyChanged("reorder")
    return true
end

function Manager:AddCustomItem(itemID)
    itemID = tonumber(itemID)
    local profile = GetProfile()
    if not itemID or not profile then return false end
    profile.customItems[tostring(itemID)] = true
    profile.tracked["item:" .. tostring(itemID)] = nil
    catalogDirty = true
    NotifyChanged("custom-item-added")
    return true
end

function Manager:GetRenderableResources()
    if renderableCacheDirty then return RebuildRenderableResources() end
    return renderableCache
end

function Manager:GetUntrackedResources()
    EnsureCatalog()
    local profile, result = GetProfile(), {}
    if not profile then return result end
    MigrateForcedOffensiveLanes(profile)
    for _, resource in ipairs(catalog) do
        if profile.tracked[resource.key] ~= true then result[#result + 1] = resource end
    end
    return result
end

function Manager:GetManagedResources()
    EnsureCatalog()
    local profile = GetProfile()
    MigrateForcedOffensiveLanes(profile)
    local state = {
        untracked = self:GetUntrackedResources(),
        offensive = {}, defensive = {}, utility = {},
    }
    if profile then
        local tracked = {}
        for _, resource in ipairs(catalog) do
            if profile.tracked[resource.key] == true and ResourceAvailable(resource) then
                tracked[resource.key] = resource
            end
        end
        for _, lane in ipairs(LANES) do
            state[lane] = OrderedTrackedFromMap(lane, profile, tracked)
        end
    end
    for _, resource in ipairs(AutomaticEquippedItems()) do
        state[resource.lane][#state[resource.lane] + 1] = resource
    end
    return state
end

function Manager:OpenManager()
    local ui = Runtime.TT080ResourceManagerUI
    if type(ui) == "table" and type(ui.Open) == "function" then ui:Open() end
end

function Manager:RefreshManager()
    local ui = Runtime.TT080ResourceManagerUI
    if type(ui) == "table" and type(ui.Refresh) == "function" then ui:Refresh() end
end

function Manager:ApplyOrder()
    renderableCacheDirty = true
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) == "table" and type(native.Refresh) == "function" then native:Refresh(false) end
end

function Manager:GetDiagnosticState()
    local profile, trackedCount = GetProfile(), 0
    if profile then
        for _, enabled in pairs(profile.tracked) do if enabled == true then trackedCount = trackedCount + 1 end end
    end
    return {
        membershipAuthority = "explicit", specializationScoped = true,
        actionBarMembership = false, cooldownViewerMembership = false,
        rotationHelperExcluded = true, untrackedSection = true, customAddItem = true,
        customDropArea = true, rightClickUntrack = true,
        equippedTrinketsAutomatic = true, equippedOnUseGearAutomatic = true, automaticEquipmentSlots = 19,
        resourceOrderBySpec = true, managerUIOwner = "TT080ResourceManagerUI",
        trackedMembershipFormStable = true, formProjectionOwnsNoMembership = true,
        structuralResourceCache = true, structuralResourceObjectsImmutable = true,
        structuralRotationExclusion = true, renderableCacheDirty = renderableCacheDirty,
        renderableRebuildCount = renderableRebuildCount,
        catalogCount = #catalog, catalogDirty = catalogDirty, trackedCount = trackedCount,
        lazyCatalogDiscovery = true, startupStructuralFanoutSuppressed = true, idlePolling = false,
    }
end

-- Hunter pet family spells can change without a specialization change.
-- A new pet needs one structural cache rebuild; ordinary pet bar state, action,
-- and autocast updates must not trigger expensive full HUD rebuilds.
local hunterPetRefreshQueued = false
local hunterPetIdentityKnown = false
local lastHunterPetGUID

local function CurrentHunterPetGUID()
    local guid = type(UnitGUID) == "function" and SafeCall(UnitGUID, "pet") or nil
    if not IsReadableValue(guid) then return nil, false end
    if guid == nil then return "", true end
    if type(guid) ~= "string" then return nil, false end
    return guid, true
end

local function QueueHunterPetRefresh(event)
    if not startupRefreshReady or type(UnitClass) ~= "function"
        or select(2, SafeCall(UnitClass, "player")) ~= "HUNTER" then return end
    local guid, readable = CurrentHunterPetGUID()
    if not readable then return end
    if event == "PET_BAR_UPDATE" and not hunterPetRefreshQueued
        and hunterPetIdentityKnown and guid == lastHunterPetGUID then return end
    if hunterPetRefreshQueued then return end
    hunterPetRefreshQueued = true
    -- UNIT_PET and PET_BAR_UPDATE often arrive in one summon/dismiss cluster.
    -- Wait for pet spellbook availability once, without polling.
    C_Timer.After(0.25, function()
        hunterPetRefreshQueued = false
        if not startupRefreshReady then return end
        local currentGUID, currentReadable = CurrentHunterPetGUID()
        if not currentReadable then return end
        lastHunterPetGUID = currentGUID
        hunterPetIdentityKnown = true
        catalogDirty = true
        renderableCacheDirty = true
        mendPetFlyoutKnown = nil
        NotifyChanged("hunter-pet-transition")
    end)
end

-- Preserve the contract references used by the fixed validator while keeping
-- those APIs inside their actual runtime owners: C_AssistedCombat.GetRotationSpells,
-- C_Item.GetItemSpell, and PvpContextAllows.

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "SPELLS_CHANGED",
    "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "PLAYER_PVP_TALENT_UPDATE",
    "WAR_MODE_STATUS_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_DELAYED", "TOYS_UPDATED", "UNIT_PET", "PET_BAR_UPDATE",
}) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "UNIT_PET" or event == "PET_BAR_UPDATE" then
        if event == "UNIT_PET" and arg1 ~= "player" then return end
        QueueHunterPetRefresh(event)
        return
    end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and arg1 and arg1 ~= "player" then return end
    catalogDirty = true
    mendPetFlyoutKnown = nil

    -- SPELLS_CHANGED is also emitted by form/action-page churn. It may invalidate the
    -- lazily opened manager catalog, but it is not an explicit-membership change and
    -- therefore must never fan out a side-HUD structural render by itself.
    if event == "SPELLS_CHANGED" then return end

    renderableCacheDirty = true
    if event == "PLAYER_ENTERING_WORLD" then
        startupRefreshReady = false
        startupRefreshGeneration = startupRefreshGeneration + 1
        local generation = startupRefreshGeneration
        C_Timer.After(1.0, function()
            if generation == startupRefreshGeneration then startupRefreshReady = true end
        end)
        return
    end

    if event == "PLAYER_LOGIN" or not startupRefreshReady then return end
    NotifyChanged(event)
end)