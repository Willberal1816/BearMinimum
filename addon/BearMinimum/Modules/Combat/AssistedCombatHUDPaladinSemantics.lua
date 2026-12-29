-- Paladin semantic corrections that depend on the currently active spell form.
--
-- Blessing of Sacrifice is Utility, so it must not occupy the Defensive lane before
-- automatic Utility spell population exists. Holy Armaments alternates between
-- Sacred Weapon (offensive) and Holy Bulwark (defensive); only the current form is
-- classified at a time so the HUD follows the live button instead of one base lane.

BearMinimum = BearMinimum or {}

local BLESSING_OF_SACRIFICE = 6940
local SACRED_WEAPON = 432472
local HOLY_BULWARK = 432459

local SafeCall = BM_SafeCall

local function GetData()
    local data = BearMinimum.AssistedCombatHUDData
    if type(data) ~= "table" then return nil end
    data.offensive = data.offensive or {}
    data.defensive = data.defensive or {}
    data.utility = data.utility or {}
    return data
end

local function IsHolyArmamentSpell(spellID)
    spellID = tonumber(spellID)
    return spellID == SACRED_WEAPON or spellID == HOLY_BULWARK
end

local function ResolveCurrentHolyArmament()
    local function ResolveFrom(spellID)
        if C_Spell and type(C_Spell.GetOverrideSpell) == "function" then
            local current = SafeCall(C_Spell.GetOverrideSpell, spellID, 0, true)
            if IsHolyArmamentSpell(current) then return tonumber(current) end
        end

        if C_SpellBook and type(C_SpellBook.FindSpellOverrideByID) == "function" then
            local current = SafeCall(C_SpellBook.FindSpellOverrideByID, spellID)
            if IsHolyArmamentSpell(current) then return tonumber(current) end
        end

        return nil
    end

    local holyResult = ResolveFrom(HOLY_BULWARK)
    if holyResult and holyResult ~= HOLY_BULWARK then return holyResult end

    local sacredResult = ResolveFrom(SACRED_WEAPON)
    if sacredResult and sacredResult ~= SACRED_WEAPON then return sacredResult end

    if holyResult then return holyResult end
    if sacredResult then return sacredResult end
    return nil
end

local function RefreshPaladinSemantics()
    local data = GetData()
    if not data then return end

    -- Blessing of Sacrifice is a utility/support action, not a personal defensive.
    data.defensive[BLESSING_OF_SACRIFICE] = nil
    data.offensive[BLESSING_OF_SACRIFICE] = nil
    data.utility[BLESSING_OF_SACRIFICE] = true

    -- Remove the stale permanent lane assignment before applying current-form truth.
    data.offensive[SACRED_WEAPON] = nil
    data.defensive[SACRED_WEAPON] = nil
    data.offensive[HOLY_BULWARK] = nil
    data.defensive[HOLY_BULWARK] = nil

    local current = ResolveCurrentHolyArmament()
    if current == SACRED_WEAPON then
        data.offensive[SACRED_WEAPON] = true
    elseif current == HOLY_BULWARK then
        data.defensive[HOLY_BULWARK] = true
    end

    data.semanticRevision = "2026-08-24-paladin-current-form"
end

-- Loaded before AssistedCombatHUD.lua so initial candidate construction sees the
-- corrected tables. Register first for the same structural events so subsequent
-- Cooldown Viewer override rebuilds see the current Holy Armaments form as well.
RefreshPaladinSemantics()

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
eventFrame:RegisterEvent("TRAIT_CONFIG_UPDATED")
eventFrame:RegisterEvent("COOLDOWN_VIEWER_DATA_LOADED")
eventFrame:RegisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED")
eventFrame:RegisterEvent("COOLDOWN_VIEWER_TABLE_HOTFIXED")

eventFrame:SetScript("OnEvent", function()
    RefreshPaladinSemantics()
end)
