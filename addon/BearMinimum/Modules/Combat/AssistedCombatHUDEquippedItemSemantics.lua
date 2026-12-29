-- generic semantic coverage for equipped actionable items.
--
-- Blizzard Cooldown Viewer remains the runtime truth for whether equipped gear is
-- actionable. This module supplies semantic lanes for equipped item IDs so tactical
-- on-use gear is not omitted just because it was not pre-listed in item data.
-- Long-cooldown setup/training/maintenance activations are treated as reminders,
-- not combat cooldowns: they appear only while ready and disappear once activated.
-- Curated item semantics remain authoritative when present.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Data = Runtime.AssistedCombatHUDItemData
if type(Data) ~= "table" then return end

Data.equippedItems = type(Data.equippedItems) == "table" and Data.equippedItems or {}
Data.trinkets = type(Data.trinkets) == "table" and Data.trinkets or {}

local runtimeAssigned = {}
local curatedEquipped = {}
local maintenanceItemIDs = {}
for itemID, lane in pairs(Data.equippedItems) do curatedEquipped[itemID] = lane end

local TRINKET_SLOT_1 = 13
local TRINKET_SLOT_2 = 14
local ON_USE_LINE_TYPE = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemSpellTriggerOnUse or 44
local MAINTENANCE_COOLDOWN_SECONDS = 60 * 60

local SafeCall = BM_SafeCall

local function NormalizeText(text)
    if type(text) ~= "string" then return "" end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|T.-|t", " ")
    text = text:gsub("|A.-|a", " ")
    text = text:gsub("%s+", " ")
    return text:lower()
end

local function ContainsAny(text, terms)
    if text == "" then return false end
    for _, term in ipairs(terms) do
        if term ~= "" and text:find(term, 1, true) then return true end
    end
    return false
end

local offensiveTerms = {
    "damage", "damaging", "attack power", "spell power", "primary stat",
    "strength", "agility", "intellect", "critical strike", "haste", "mastery",
    "versatility", "increases healing", "healing done", "healing increased",
    "restores mana", "mana regeneration", "resource generation",
}

local defensiveTerms = {
    "absorb", "shield", "damage taken", "reduces damage", "reduce damage",
    "health", "heal", "healing you", "armor", "dodge", "parry", "block",
    "immune", "immunity", "barrier", "protect", "survival",
}

local function AddLocalizedTerm(target, globalName)
    local value = _G[globalName]
    if type(value) ~= "string" or value == "" then return end
    value = NormalizeText(value:gsub("%%[%d%$%.%-]*[sdif]", ""))
    if #value >= 3 then target[#target + 1] = value end
end

for _, globalName in ipairs({
    "STAT_STRENGTH", "STAT_AGILITY", "STAT_INTELLECT", "STAT_CRITICAL_STRIKE",
    "STAT_HASTE", "STAT_MASTERY", "STAT_VERSATILITY", "ITEM_MOD_STRENGTH_SHORT",
    "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_CRIT_RATING_SHORT",
    "ITEM_MOD_HASTE_RATING_SHORT", "ITEM_MOD_MASTERY_RATING_SHORT",
    "ITEM_MOD_VERSATILITY", "DAMAGE",
}) do AddLocalizedTerm(offensiveTerms, globalName) end

for _, globalName in ipairs({ "HEALTH", "ARMOR", "DODGE", "PARRY", "BLOCK" }) do
    AddLocalizedTerm(defensiveTerms, globalName)
end

local function GetTooltipText(equipSlot)
    if not C_TooltipInfo or type(C_TooltipInfo.GetInventoryItem) ~= "function" then return "", "" end
    local data = SafeCall(C_TooltipInfo.GetInventoryItem, "player", equipSlot, false)
    if type(data) ~= "table" or type(data.lines) ~= "table" then return "", "" end

    local onUseParts = {}
    local allParts = {}
    for _, line in ipairs(data.lines) do
        if type(line) == "table" then
            if type(line.leftText) == "string" then
                allParts[#allParts + 1] = line.leftText
                if tonumber(line.type) == tonumber(ON_USE_LINE_TYPE) then onUseParts[#onUseParts + 1] = line.leftText end
            end
            if type(line.rightText) == "string" then
                allParts[#allParts + 1] = line.rightText
                if tonumber(line.type) == tonumber(ON_USE_LINE_TYPE) then onUseParts[#onUseParts + 1] = line.rightText end
            end
        end
    end
    return NormalizeText(table.concat(onUseParts, " ")), NormalizeText(table.concat(allParts, " "))
end

local function GetOnUseText(equipSlot)
    local onUseText = GetTooltipText(equipSlot)
    return onUseText
end

local function ParseLongCooldownFromTooltip(text)
    if type(text) ~= "string" or text == "" then return nil end

    local days = tonumber(text:match("(%d+)%s*days?%s+cooldown"))
    if days then return days * 86400 end

    local hours = tonumber(text:match("(%d+)%s*hrs?%s+cooldown"))
        or tonumber(text:match("(%d+)%s*hours?%s+cooldown"))
    if hours then return hours * 3600 end

    return nil
end

local function GetMaintenanceCooldownSeconds(itemID, equipSlot)
    local _, spellID
    if C_Item and type(C_Item.GetItemSpell) == "function" then
        _, spellID = SafeCall(C_Item.GetItemSpell, itemID)
    end

    if type(spellID) == "number" and type(GetSpellBaseCooldown) == "function" then
        local cooldownMS = SafeCall(GetSpellBaseCooldown, spellID)
        if type(cooldownMS) == "number" and cooldownMS > 0 then
            return cooldownMS / 1000
        end
    end

    if type(GetInventoryItemCooldown) == "function" then
        local _, duration = SafeCall(GetInventoryItemCooldown, "player", equipSlot)
        if type(duration) == "number" and duration >= MAINTENANCE_COOLDOWN_SECONDS then
            return duration
        end
    end

    local _, fullText = GetTooltipText(equipSlot)
    return ParseLongCooldownFromTooltip(fullText)
end

local function GetMaintenanceState(itemID, equipSlot)
    local cooldownSeconds = GetMaintenanceCooldownSeconds(itemID, equipSlot)
    if type(cooldownSeconds) == "number" and cooldownSeconds >= MAINTENANCE_COOLDOWN_SECONDS then
        maintenanceItemIDs[itemID] = true
    end

    if not maintenanceItemIDs[itemID] then return false, false end

    local coolingDown = false
    if type(GetInventoryItemCooldown) == "function" then
        local startTime, duration, enabled = SafeCall(GetInventoryItemCooldown, "player", equipSlot)
        coolingDown = enabled == 1
            and type(startTime) == "number" and startTime > 0
            and type(duration) == "number" and duration > 0
    end

    return true, not coolingDown
end

local function ClassifyEquippedItem(equipSlot)
    local itemID = type(GetInventoryItemID) == "function" and tonumber(SafeCall(GetInventoryItemID, "player", equipSlot)) or nil
    if itemID then
        local isMaintenance, isReady = GetMaintenanceState(itemID, equipSlot)
        if isMaintenance then
            if isReady then return "utility", "maintenance-ready" end
            return nil, "maintenance-cooling"
        end
    end

    local text = GetOnUseText(equipSlot)
    local isTrinket = equipSlot == TRINKET_SLOT_1 or equipSlot == TRINKET_SLOT_2

    -- User rule: tactical trinkets are Offensive for damage/stat/throughput effects;
    -- otherwise Defensive. Maintenance reminders are handled above and are not
    -- combat-lane classifications.
    if isTrinket then
        if ContainsAny(text, offensiveTerms) then return "offensive", "combat" end
        return "defensive", "combat"
    end

    -- Other tactical equipped on-use gear: damage/throughput -> Offensive,
    -- survival/mitigation/healing -> Defensive, everything else -> Utility.
    if ContainsAny(text, offensiveTerms) then return "offensive", "combat" end
    if ContainsAny(text, defensiveTerms) then return "defensive", "combat" end
    return "utility", "combat"
end

local function NotifyResourceManager()
    local manager = Runtime.AssistedCombatHUDResourceVisibility
    if type(manager) == "table" and type(manager.MarkStructuralDirty) == "function" then
        C_Timer.After(0, function() manager:MarkStructuralDirty("equipped-item-semantics") end)
    end
end

local function RefreshSemantics()
    if type(GetInventoryItemID) ~= "function" then return false end
    local seen = {}
    local changed = false

    for equipSlot = 1, 19 do
        local itemID = tonumber(SafeCall(GetInventoryItemID, "player", equipSlot))
        if itemID then
            seen[itemID] = true
            if Data.trinkets[itemID] == nil and curatedEquipped[itemID] == nil then
                local lane = ClassifyEquippedItem(equipSlot)
                if Data.equippedItems[itemID] ~= lane then
                    Data.equippedItems[itemID] = lane
                    changed = true
                end
                runtimeAssigned[itemID] = true
            end
        end
    end

    for itemID in pairs(runtimeAssigned) do
        if not seen[itemID] then
            if curatedEquipped[itemID] == nil then Data.equippedItems[itemID] = nil end
            runtimeAssigned[itemID] = nil
            maintenanceItemIDs[itemID] = nil
            changed = true
        end
    end

    if changed then NotifyResourceManager() end
    return changed
end

Runtime.AssistedCombatHUDEquippedItemSemantics = {
    Refresh = RefreshSemantics,
    ClassifyEquippedSlot = ClassifyEquippedItem,
    maintenanceCooldownSeconds = MAINTENANCE_COOLDOWN_SECONDS,
    semanticRevision = "2026-08-27-equipped-item-primary-purpose-v2",
}

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_COOLDOWN",
}) do eventFrame:RegisterEvent(event) end

eventFrame:SetScript("OnEvent", function()
    RefreshSemantics()
end)

RefreshSemantics()
