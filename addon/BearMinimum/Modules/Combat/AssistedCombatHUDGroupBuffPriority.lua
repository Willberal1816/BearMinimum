-- integrity-first, event-driven raid-wide group-buff priority.
--
-- Blizzard's Assisted Combat recommendation remains authoritative. This module only
-- supplies a CENTER-priority spell when a supported group buff is safely proven
-- missing outside aura-restricted gameplay, then immediately yields back to Blizzard
-- when covered. AssistedCombatViewer owns Rotation Helper rendering and keybind text.
-- Generic raid-buff priority is based on known-spell ownership plus missing aura
-- coverage, not transient form-specific usability, so shapeshifting cannot make a
-- still-missing raid buff disappear and reappear in the Rotation Helper.
--
-- Paladin auras are handled separately from ordinary raid buffs. Auras of the
-- Resolute provides Devotion, Concentration, and Crusader Aura, but Crusader is
-- travel utility rather than required combat coverage. With one Paladin, any active
-- aura satisfies coverage. With multiple Paladins, BearMinimum only recommends a
-- missing Devotion/Concentration aura when the player's switch is objectively safe;
-- ambiguous duplicate/source state fails closed instead of guessing.
--
-- No recurring polling, casting, protected-action driving, or Blizzard state writes.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Priority = Runtime.AssistedCombatHUDGroupBuffPriority or {}
Runtime.AssistedCombatHUDGroupBuffPriority = Priority

local STATE_UNKNOWN = -1
local STATE_MISSING = 0
local STATE_PRESENT = 1

local DEVOTION_AURA = 465
local CRUSADER_AURA = 32223
local CONCENTRATION_AURA = 317920

local PALADIN_AURAS = {
    [DEVOTION_AURA] = true,
    [CRUSADER_AURA] = true,
    [CONCENTRATION_AURA] = true,
}

local BUFFS_BY_CLASS = {
    DRUID = { castSpellID = 1126, auraSpellID = 1126 }, -- Mark of the Wild
    MAGE = { castSpellID = 1459, auraSpellID = 1459 }, -- Arcane Intellect
    WARRIOR = { castSpellID = 6673, auraSpellID = 6673 }, -- Battle Shout
    PRIEST = { castSpellID = 21562, auraSpellID = 21562 }, -- Power Word: Fortitude
    SHAMAN = { castSpellID = 462854, auraSpellID = 462854 }, -- Skyfury
    EVOKER = {
        castSpellID = 364342, -- Blessing of the Bronze
        auraByClass = {
            DEATHKNIGHT = 381732,
            DEMONHUNTER = 381741,
            DRUID = 381746,
            EVOKER = 381748,
            HUNTER = 381749,
            MAGE = 381750,
            MONK = 381751,
            PALADIN = 381752,
            PRIEST = 381753,
            ROGUE = 381754,
            SHAMAN = 381756,
            WARLOCK = 381757,
            WARRIOR = 381758,
        },
    },
    PALADIN = { mode = "paladinAuras" },
}

local initialized = false
local playerClass
local definition
local prioritySpellID
local priorityReason = "none"
local currentUnits = {}
local rosterUnits = {}
local unitStates = {}
local trackedUnitCount = 0
local refreshQueued = false
local rebuildAll = false
local dirtyUnits = {}
local lastInspectionSafe = true
local lastPaladinCount = 0
local lastOwnPaladinAura = 0
local lastDevotionCovered = false
local lastConcentrationCovered = false

local SafeCall = BM_SafeCall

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

local function IsReadableTable(value)
    if not IsReadableValue(value) then return false end
    if type(value) ~= "table" then return true end
    if type(canaccesstable) == "function" then
        local ok, accessible = pcall(canaccesstable, value)
        if ok and accessible == false then return false end
    end
    return true
end

local function SafeNumber(value)
    if not IsReadableValue(value) then return nil end
    local ok, number = pcall(tonumber, value)
    if not ok then return nil end
    return number
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatHUDGroupBuffPriority", action, fields)
    end
end

local function IsAuraInspectionSafe()
    if type(InCombatLockdown) == "function" and SafeCall(InCombatLockdown) == true then
        return false
    end
    if type(IsEncounterInProgress) == "function" and SafeCall(IsEncounterInProgress) == true then
        return false
    end
    if C_ChallengeMode and type(C_ChallengeMode.GetActiveChallengeMapID) == "function" then
        local mapID = SafeNumber(SafeCall(C_ChallengeMode.GetActiveChallengeMapID))
        if mapID and mapID > 0 then return false end
    end
    if type(GetInstanceInfo) == "function" then
        local _, instanceType = SafeCall(GetInstanceInfo)
        if IsReadableValue(instanceType) and (instanceType == "arena" or instanceType == "pvp") then
            return false
        end
    end
    return true
end

local function ReadClassToken(unit)
    local _, classToken = SafeCall(UnitClass, unit)
    if not IsReadableValue(classToken) or type(classToken) ~= "string" or classToken == "" then
        return nil
    end
    return classToken
end

local function ResolvePlayerDefinition()
    playerClass = ReadClassToken("player")
    definition = playerClass and BUFFS_BY_CLASS[playerClass] or nil
    return definition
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

local function IsSpellUsableNow(spellID)
    spellID = tonumber(spellID)
    if not spellID then return false end
    if C_Spell and type(C_Spell.IsSpellUsable) == "function" then
        local usable = SafeCall(C_Spell.IsSpellUsable, spellID)
        if IsReadableValue(usable) and usable ~= nil then return usable == true end
    end
    if type(IsUsableSpell) == "function" then
        local usable = SafeCall(IsUsableSpell, spellID)
        if IsReadableValue(usable) and usable ~= nil then return usable == true end
    end
    return false
end

local function EligibleSpell(spellID)
    return IsSpellKnown(spellID) and IsSpellUsableNow(spellID)
end

local function ReadAuraStateForSpell(unit, auraSpellID)
    if not IsAuraInspectionSafe() then return STATE_UNKNOWN end
    if type(unit) ~= "string" or unit == "" then return STATE_UNKNOWN end
    if type(UnitExists) == "function" and SafeCall(UnitExists, unit) ~= true then return STATE_UNKNOWN end
    auraSpellID = tonumber(auraSpellID)
    if not auraSpellID then return STATE_UNKNOWN end
    if not C_UnitAuras or type(C_UnitAuras.GetUnitAuraBySpellID) ~= "function" then return STATE_UNKNOWN end

    local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, unit, auraSpellID)
    if not ok or not IsReadableTable(aura) then return STATE_UNKNOWN end
    return aura ~= nil and STATE_PRESENT or STATE_MISSING
end

local function GetAuraSpellIDForUnit(unit)
    local def = definition
    if type(def) ~= "table" then return nil end
    if tonumber(def.auraSpellID) then return tonumber(def.auraSpellID) end
    if type(def.auraByClass) == "table" then
        local classToken = ReadClassToken(unit)
        if not classToken then return nil end
        return tonumber(def.auraByClass[classToken])
    end
    return nil
end

local function ReadGenericAuraState(unit)
    local auraSpellID = GetAuraSpellIDForUnit(unit)
    if not auraSpellID then return STATE_UNKNOWN end
    return ReadAuraStateForSpell(unit, auraSpellID)
end

local function AddRosterUnit(unit)
    if type(unit) ~= "string" or currentUnits[unit] then return end
    if type(UnitExists) == "function" and SafeCall(UnitExists, unit) ~= true then return end

    -- Story Mode and Delve companions can occupy party-style unit tokens even though
    -- they are Blizzard-controlled NPCs. Group-buff coverage is a player-roster
    -- requirement, so do not keep an otherwise-covered buff recommended solely
    -- because one of those companion units cannot carry the player raid buff.
    if unit ~= "player" and type(UnitIsPlayer) == "function" then
        local isPlayer = SafeCall(UnitIsPlayer, unit)
        if IsReadableValue(isPlayer) and isPlayer == false then return end
    end

    currentUnits[unit] = true
    rosterUnits[#rosterUnits + 1] = unit
    trackedUnitCount = trackedUnitCount + 1
end

local function RebuildRosterAndAuras()
    wipe(currentUnits)
    wipe(rosterUnits)
    wipe(unitStates)
    trackedUnitCount = 0
    ResolvePlayerDefinition()

    if type(IsInRaid) == "function" and SafeCall(IsInRaid) == true then
        local count = SafeNumber(SafeCall(GetNumGroupMembers)) or 0
        for index = 1, count do AddRosterUnit("raid" .. index) end
    else
        AddRosterUnit("player")
        if type(IsInGroup) == "function" and SafeCall(IsInGroup) == true then
            local count
            if type(GetNumSubgroupMembers) == "function" then
                count = SafeNumber(SafeCall(GetNumSubgroupMembers)) or 0
            else
                count = math.max(0, (SafeNumber(SafeCall(GetNumGroupMembers)) or 1) - 1)
            end
            for index = 1, count do AddRosterUnit("party" .. index) end
        end
    end

    if type(definition) == "table" and definition.mode ~= "paladinAuras" and IsAuraInspectionSafe() then
        for _, unit in ipairs(rosterUnits) do unitStates[unit] = ReadGenericAuraState(unit) end
    end
end

local function EvaluateGenericPriority(def)
    if not IsAuraInspectionSafe() then return nil, "restricted" end
    -- Generic raid buffs remain a missing-coverage priority across temporary form
    -- restrictions. Current-form usability is not ownership truth and must not make
    -- Mark of the Wild (or another known raid buff) flicker out during shapeshifts.
    if not tonumber(def.castSpellID) or not IsSpellKnown(def.castSpellID) then
        return nil, "generic_ineligible"
    end

    local missing = false
    for _, unit in ipairs(rosterUnits) do
        local state = unitStates[unit]
        if state == nil then
            state = ReadGenericAuraState(unit)
            unitStates[unit] = state
        end
        if state == STATE_UNKNOWN then return nil, "generic_unknown" end
        if state == STATE_MISSING then missing = true end
    end

    if missing then return tonumber(def.castSpellID), "generic_missing" end
    return nil, "generic_covered"
end

local function ReadFilteredPlayerAuras(filter)
    if not IsAuraInspectionSafe() then return nil end
    if not C_UnitAuras or type(C_UnitAuras.GetUnitAuras) ~= "function" then return nil end
    local ok, auras = pcall(C_UnitAuras.GetUnitAuras, "player", filter)
    if not ok or not IsReadableTable(auras) or type(auras) ~= "table" then return nil end
    return auras
end

local function ScanPaladinAuraSources()
    local ownAuras = ReadFilteredPlayerAuras("HELPFUL|PLAYER")
    local otherAuras = ReadFilteredPlayerAuras("HELPFUL|!PLAYER")
    if not ownAuras or not otherAuras then return nil end

    local ownAura
    local other = {}

    for _, aura in ipairs(ownAuras) do
        if not IsReadableTable(aura) then return nil end
        local spellID = SafeNumber(aura.spellId)
        if spellID and PALADIN_AURAS[spellID] then ownAura = spellID end
    end

    for _, aura in ipairs(otherAuras) do
        if not IsReadableTable(aura) then return nil end
        local spellID = SafeNumber(aura.spellId)
        if spellID and PALADIN_AURAS[spellID] then other[spellID] = true end
    end

    return ownAura, other
end

local function CountPaladins()
    local count = 0
    for _, unit in ipairs(rosterUnits) do
        local classToken = ReadClassToken(unit)
        if not classToken then return nil end
        if classToken == "PALADIN" then count = count + 1 end
    end
    return count
end

local function ChooseEligible(...)
    for index = 1, select("#", ...) do
        local spellID = select(index, ...)
        if EligibleSpell(spellID) then return spellID end
    end
    return nil
end

local function EvaluatePaladinPriority()
    if not IsAuraInspectionSafe() then return nil, "restricted" end

    local paladinCount = CountPaladins()
    if not paladinCount or paladinCount < 1 then return nil, "paladin_roster_unknown" end

    local devotionState = ReadAuraStateForSpell("player", DEVOTION_AURA)
    local concentrationState = ReadAuraStateForSpell("player", CONCENTRATION_AURA)
    local crusaderState = ReadAuraStateForSpell("player", CRUSADER_AURA)
    if devotionState == STATE_UNKNOWN or concentrationState == STATE_UNKNOWN or crusaderState == STATE_UNKNOWN then
        return nil, "paladin_coverage_unknown"
    end

    local ownAura, other = ScanPaladinAuraSources()
    if other == nil then return nil, "paladin_source_unknown" end

    local devotionCovered = devotionState == STATE_PRESENT
    local concentrationCovered = concentrationState == STATE_PRESENT
    local crusaderCovered = crusaderState == STATE_PRESENT

    lastPaladinCount = paladinCount
    lastOwnPaladinAura = ownAura or 0
    lastDevotionCovered = devotionCovered
    lastConcentrationCovered = concentrationCovered

    -- One Paladin: any active aura satisfies the user's coverage intent. If none is
    -- active, Devotion is the safest broad default; otherwise fail closed.
    if paladinCount == 1 then
        if devotionCovered or concentrationCovered or crusaderCovered then
            return nil, "paladin_single_covered"
        end
        local spellID = ChooseEligible(DEVOTION_AURA, CONCENTRATION_AURA)
        return spellID, spellID and "paladin_single_none" or "paladin_single_ineligible"
    end

    -- Two or more Paladins: Devotion + Concentration are the useful combat pair.
    -- Crusader is never required as the third combat aura.
    if devotionCovered and concentrationCovered then return nil, "paladin_combat_pair_covered" end

    -- Preserve Crusader while mounted; travel context is intentionally not treated
    -- as a missing-combat-buff problem.
    if ownAura == CRUSADER_AURA and type(IsMounted) == "function" and SafeCall(IsMounted) == true then
        return nil, "paladin_travel_context"
    end

    if ownAura == DEVOTION_AURA then
        -- Switching away is safe only when another source is also providing Devotion.
        if not concentrationCovered and other[DEVOTION_AURA] == true and EligibleSpell(CONCENTRATION_AURA) then
            return CONCENTRATION_AURA, "paladin_safe_diversify_concentration"
        end
        return nil, "paladin_keep_devotion"
    end

    if ownAura == CONCENTRATION_AURA then
        -- Switching away is safe only when another source is also providing Concentration.
        if not devotionCovered and other[CONCENTRATION_AURA] == true and EligibleSpell(DEVOTION_AURA) then
            return DEVOTION_AURA, "paladin_safe_diversify_devotion"
        end
        return nil, "paladin_keep_concentration"
    end

    -- If this Paladin is on Crusader or has no aura, filling a missing useful aura
    -- does not remove existing Devotion/Concentration coverage from this player.
    if not devotionCovered and EligibleSpell(DEVOTION_AURA) then
        return DEVOTION_AURA, "paladin_fill_devotion"
    end
    if not concentrationCovered and EligibleSpell(CONCENTRATION_AURA) then
        return CONCENTRATION_AURA, "paladin_fill_concentration"
    end

    return nil, "paladin_no_safe_change"
end

local function NotifyViewer()
    local viewer = Runtime.AssistedCombatViewer
    if type(viewer) == "table" and type(viewer.Refresh) == "function" then viewer:Refresh(true) end
end

local function SetPriority(nextSpellID, reason)
    nextSpellID = tonumber(nextSpellID)
    reason = reason or "none"
    if nextSpellID == prioritySpellID and reason == priorityReason then return end

    local changedSpell = nextSpellID ~= prioritySpellID
    prioritySpellID = nextSpellID
    priorityReason = reason

    if changedSpell then
        DiagnosticEvent("PRIORITY_CHANGED", {
            active = prioritySpellID ~= nil,
            spellID = prioritySpellID or 0,
            class = playerClass or "none",
            reason = priorityReason,
            trackedUnits = trackedUnitCount,
        })
        NotifyViewer()
    end
end

local function EvaluatePriority()
    local safe = IsAuraInspectionSafe()
    lastInspectionSafe = safe
    local def = definition or ResolvePlayerDefinition()
    if not safe or type(def) ~= "table" then
        SetPriority(nil, safe and "unsupported_class" or "restricted")
        return
    end

    local spellID, reason
    if def.mode == "paladinAuras" then
        spellID, reason = EvaluatePaladinPriority()
    else
        spellID, reason = EvaluateGenericPriority(def)
    end
    SetPriority(spellID, reason)
end

local function FlushRefresh()
    refreshQueued = false
    if rebuildAll or not initialized then
        rebuildAll = false
        wipe(dirtyUnits)
        RebuildRosterAndAuras()
        initialized = true
        EvaluatePriority()
        return
    end

    if type(definition) == "table" and definition.mode ~= "paladinAuras" and IsAuraInspectionSafe() then
        for unit in pairs(dirtyUnits) do
            if currentUnits[unit] then unitStates[unit] = ReadGenericAuraState(unit) end
        end
    end
    wipe(dirtyUnits)
    EvaluatePriority()
end

local function QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, FlushRefresh)
end

local function QueueFullRefresh()
    rebuildAll = true
    QueueRefresh()
end

local function QueueUnitRefresh(unit)
    if type(definition) == "table" and definition.mode == "paladinAuras" then
        if unit == "player" then QueueRefresh() end
        return
    end
    if currentUnits[unit] then
        dirtyUnits[unit] = true
        QueueRefresh()
    end
end

function Priority:GetCurrentPrioritySpell()
    return prioritySpellID
end

function Priority:GetPrioritySpell()
    if not initialized then
        RebuildRosterAndAuras()
        initialized = true
        EvaluatePriority()
    end
    return prioritySpellID
end

function Priority:Refresh()
    QueueFullRefresh()
end

function Priority:GetDiagnosticState()
    return {
        class = playerClass or "none",
        supportedClass = type(definition) == "table",
        prioritySpellID = prioritySpellID or 0,
        priorityReason = priorityReason,
        active = prioritySpellID ~= nil,
        trackedUnits = trackedUnitCount,
        initialized = initialized,
        auraInspectionSafe = lastInspectionSafe,
        paladinCount = lastPaladinCount,
        ownPaladinAura = lastOwnPaladinAura,
        devotionCovered = lastDevotionCovered,
        concentrationCovered = lastConcentrationCovered,
        paladinCrusaderRequiredForCombat = false,
        eventDriven = true,
        addedPolling = false,
    }
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
eventFrame:RegisterEvent("UNIT_AURA")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
eventFrame:RegisterEvent("TRAIT_CONFIG_UPDATED")
eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
eventFrame:RegisterEvent("SPELL_UPDATE_USABLE")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "UNIT_AURA" then
        QueueUnitRefresh(arg1)
    elseif event == "SPELL_UPDATE_USABLE" or event == "UPDATE_SHAPESHIFT_FORM" then
        QueueRefresh()
    else
        QueueFullRefresh()
    end
end)

C_Timer.After(0, QueueFullRefresh)