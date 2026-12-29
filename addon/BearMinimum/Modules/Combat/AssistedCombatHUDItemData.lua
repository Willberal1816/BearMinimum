-- current actionable item classification for the Assisted Combat HUD.
--
-- This table is intentionally small and explicit. Runtime eligibility is always
-- cross-checked against Blizzard Cooldown Viewer equip-slot data and the player's
-- actual equipped item identity. Unknown or ambiguous items fail closed.

BearMinimum = BearMinimum or {}

local Data = BearMinimum.AssistedCombatHUDItemData or {}
BearMinimum.AssistedCombatHUDItemData = Data

Data.semanticRevision = "2026-08-24-midnight-s2-bark-guardian-tree"

-- Midnight Season 2 raid/dungeon on-use trinkets.
-- offensive = damage / throughput / offensive-stat resource
-- defensive = tank / healing / survival resource
Data.trinkets = {
    -- Offensive / DPS
    [270170] = "offensive", -- Vexhul's Everflowing Gland
    [270169] = "offensive", -- Hex Lord's Dooming Idol
    [270168] = "offensive", -- Font of Venomous Rage
    [270175] = "offensive", -- Voracious Heart of Ula'tek
    [273795] = "offensive", -- Coiled Fangstone
    [273796] = "offensive", -- Vile Vial of Volatile Venom
    [273797] = "offensive", -- Tattered Amani War Banner
    [250215] = "offensive", -- Freightrunner's Flask
    [250238] = "offensive", -- Seed of the Devouring Wild
    [250225] = "offensive", -- Void Execution Mandate
    [159617] = "offensive", -- Lustrous Golden Plumage
    [273649] = "offensive", -- Stormbound Emblem of Dazar
    [193762] = "offensive", -- Blazebinder's Hoof
    [158367] = "offensive", -- Merektha's Fang
    [158368] = "offensive", -- Sethraliss' Defiled Relic

    -- Defensive / healing / tank
    [270162] = "defensive", -- Soulcoiler Ritual Vessel
    [270160] = "defensive", -- First Mate's Shellward
    [250255] = "defensive", -- Unstable Felheart Crystal
    [250254] = "defensive", -- Seed of Radiant Hope
    [250243] = "defensive", -- Manaheart's Binding Flame
    [159618] = "defensive", -- Mchimba's Ritual Bandages
    [259896] = "defensive", -- Bark of the Guardian Tree
}