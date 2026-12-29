-- grouped Utility semantics plus active racial classification.
--
-- Utility ordering is intentionally stable and eye-scannable:
-- interrupts -> crowd control -> support/saves -> cleanse/dispel -> movement -> misc.
-- Blizzard current known/visible/passive truth still decides whether a spell is eligible.
-- This file only supplies semantic placement; it does not cast or drive protected actions.

BearMinimum = BearMinimum or {}

local Data = BearMinimum.AssistedCombatHUDData
if type(Data) ~= "table" then return end

Data.offensive = Data.offensive or {}
Data.defensive = Data.defensive or {}
Data.utility = Data.utility or {}
Data.utilityGroups = Data.utilityGroups or {}
Data.utilityExcluded = Data.utilityExcluded or {}

Data.utilityGroupOrder = {
    "interrupt",
    "control",
    "support",
    "cleanse",
    "mobility",
    "misc",
}

Data.utilityGroupLabels = {
    interrupt = "Interrupts",
    control = "CC",
    support = "Support",
    cleanse = "Cleanse",
    mobility = "Movement",
    misc = "Misc",
}

for _, group in ipairs(Data.utilityGroupOrder) do
    Data.utilityGroups[group] = Data.utilityGroups[group] or {}
end

local function AddSet(target, ids)
    for _, spellID in ipairs(ids) do
        target[spellID] = true
    end
end

local function AddUtility(group, ids)
    local bucket = Data.utilityGroups[group] or Data.utilityGroups.misc
    for _, spellID in ipairs(ids) do
        Data.utility[spellID] = true
        bucket[spellID] = true
    end
end

-- Active racials whose primary combat purpose is throughput.
AddSet(Data.offensive, {
    20572, 33697, 33702, -- Blood Fury variants
    26297,               -- Berserking
    255647,              -- Light's Judgment
    265221,              -- Fireblood
    274738,              -- Ancestral Call
    69041,               -- Rocket Barrage
})

-- Active racials whose primary combat purpose is personal survival.
AddSet(Data.defensive, {
    20594,  -- Stoneform
    291944, -- Regeneratin'
})

-- Active racials and class abilities grouped for the Utility row.
AddUtility("interrupt", {
    47528,  -- Mind Freeze
    183752, -- Disrupt
    106839, -- Skull Bash
    78675,  -- Solar Beam
    351338, -- Quell
    147362, -- Counter Shot
    187707, -- Muzzle
    2139,   -- Counterspell
    116705, -- Spear Hand Strike
    96231,  -- Rebuke
    15487,  -- Silence
    1766,   -- Kick
    57994,  -- Wind Shear
    19647,  -- Spell Lock
    6552,   -- Pummel
})

AddUtility("control", {
    -- Class control.
    221562, 207167, 49576,       -- DK
    179057, 217832, 207684, 202137, -- DH
    5211, 99, 102359, 132469, 102793, -- Druid
    368970, 357214, 358385, 360806, -- Evoker / Dracthyr forms
    19577, 109248, 187650, 213691, -- Hunter
    31661, 113724, 157981, 122,  -- Mage
    119381, 115078, 116844,      -- Monk
    853, 115750, 20066, 10326,  -- Paladin
    8122, 64044, 88625,          -- Priest (incl. Holy Word: Chastise)
    408, 1833, 2094, 1776, 6770, -- Rogue
    192058, 51514, 51490,        -- Shaman
    30283, 6789, 5782, 710, 5484, 89766, -- Warlock
    107570, 46968, 5246, 12323,  -- Warrior

    -- Racial control.
    20549,  -- War Stomp
    107079, -- Quaking Palm
    260364, -- Arcane Pulse
    255654, -- Bull Rush
    287712, -- Haymaker
})

AddUtility("support", {
    -- External saves / ally support.
    1022,   -- Blessing of Protection
    633,    -- Lay on Hands
    6940,   -- Blessing of Sacrifice
    1044,   -- Blessing of Freedom
    73325,  -- Leap of Faith
    34477,  -- Misdirection
    57934,  -- Tricks of the Trade
    370665, -- Rescue
    3411,   -- Intervene
    20484,  -- Rebirth
    61999,  -- Raise Ally
    20707,  -- Soulstone (Warlock battle res)
    391054, -- Intercession (Paladin battle res)
    64901,  -- Symbol of Hope (Priest)

    -- Gift of the Naaru variants.
    59542, 59543, 59544, 59545, 59547, 59548, 121093, 416250,

    -- Haranir combat racial: hybrid group damage/healing.
    1237885, -- Thorn Bloom
})

AddUtility("cleanse", {
    -- Class cleanse / dispel / purge.
    4987, 213644,       -- Paladin
    527, 528, 32375, 213634, -- Priest (incl. Purify Disease)
    77130, 51886, 370, 8143, -- Shaman
    88423, 2782, 2908,  -- Druid
    115450,             -- Monk Detox
    475,                -- Mage Remove Curse
    374251, 365585, 360823, -- Evoker
    19801,              -- Hunter Tranquilizing Shot
    89808,              -- Warlock Singe Magic

    -- Racial breaks / purges.
    59752, -- Will to Survive
    20589, -- Escape Artist
    7744,  -- Will of the Forsaken

    -- Arcane Torrent variants.
    25046, 28730, 50613, 69179, 80483, 129597, 155145, 202719, 232633,
})

AddUtility("mobility", {
    48265, 212552,              -- DK
    195072, 198793, 189110,    -- DH
    1850, 106898, 102401, 252216, -- Druid
    358267,                     -- Evoker Hover
    781, 186257,               -- Hunter
    1953, 212653,              -- Mage
    109132, 115008, 116841, 119996, -- Monk
    190784,                     -- Paladin Divine Steed
    121536,                     -- Priest Angelic Feather
    2983, 36554, 195457,       -- Rogue
    58875, 192063, 192077, 79206, -- Shaman (incl. Spiritwalker's Grace)
    48020, 111771,             -- Warlock
    6544, 100,                 -- Warrior

    -- Racial movement.
    68992,  -- Darkflight
    256948, 257040, -- Spatial Rift forms
    69070,  -- Rocket Jump
})

AddUtility("misc", {
    58984,  -- Shadowmeld
    312411, -- Bag of Tricks
    312924, -- Hyper Organic Light Originator
    436344, -- Azerite Surge
})

-- Travel/profession/non-combat racials must never become combat HUD resources even
-- if Blizzard exposes them through a broad Utility/General category.
AddSet(Data.utilityExcluded, {
    265225,  -- Mole Machine
    312370,  -- Make Camp
    312372,  -- Return to Camp
    1238686, -- Rootwalking
    1238695, -- Rootwalking: Return
})

Data.semanticRevision = "2026-12-29-all-classes-healers-v1"