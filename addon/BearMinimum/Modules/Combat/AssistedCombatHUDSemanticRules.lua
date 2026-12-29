-- BearMinimum Assisted Combat HUD semantic placement and Utility ordering.
-- Explicit resource tracking owns membership; this module only supplies semantic
-- lanes/groups and keeps the current Utility row grouped for rapid scanning.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Data = Runtime.AssistedCombatHUDData
local Native = Runtime.AssistedCombatHUDNativeControl
if type(Data) ~= "table" then return end

Data.offensive = type(Data.offensive) == "table" and Data.offensive or {}
Data.defensive = type(Data.defensive) == "table" and Data.defensive or {}
Data.utility = type(Data.utility) == "table" and Data.utility or {}
Data.utilityGroups = type(Data.utilityGroups) == "table" and Data.utilityGroups or {}
Data.utilityExcluded = type(Data.utilityExcluded) == "table" and Data.utilityExcluded or {}

Data.utilityGroupOrder = {
    "interrupt",
    "stun",
    "control",
    "support",
    "cleanse",
    "mobility",
    "buff",
    "resource",
    "misc",
}

Data.utilityGroupLabels = {
    interrupt = "Interrupts",
    stun = "Stuns",
    control = "CC",
    support = "Support",
    cleanse = "Cleanse",
    mobility = "Movement",
    buff = "Buffs",
    resource = "Resources",
    misc = "Misc",
}

for _, group in ipairs(Data.utilityGroupOrder) do
    Data.utilityGroups[group] = type(Data.utilityGroups[group]) == "table" and Data.utilityGroups[group] or {}
end

local function RemoveEverywhere(spellID)
    spellID = tonumber(spellID)
    if not spellID then return end
    Data.offensive[spellID] = nil
    Data.defensive[spellID] = nil
    Data.utility[spellID] = nil
    Data.utilityExcluded[spellID] = nil
    for _, group in pairs(Data.utilityGroups) do
        if type(group) == "table" then group[spellID] = nil end
    end
end

local function Place(lane, group, ids)
    for _, rawID in ipairs(ids) do
        local spellID = tonumber(rawID)
        if spellID then
            RemoveEverywhere(spellID)
            if lane == "offensive" then
                Data.offensive[spellID] = true
            elseif lane == "defensive" then
                Data.defensive[spellID] = true
            elseif lane == "utility" then
                Data.utility[spellID] = true
                local bucket = Data.utilityGroups[group] or Data.utilityGroups.misc
                bucket[spellID] = true
            end
        end
    end
end

-- Tank / DPS / healer personal survival and true external defensives.
Place("defensive", nil, {
    22842, -- Frenzied Regeneration
    19236, -- Desperate Prayer
    47536, -- Rapture: absorb-focused healer cooldown
    102342, -- Ironbark
    33206, -- Pain Suppression
    62618, -- Power Word: Barrier
    47788, -- Guardian Spirit (Holy Priest external defensive)
    17,    -- Power Word: Shield
    139,   -- Renew
    2061,  -- Flash Heal
    2060,  -- Heal
    596,   -- Prayer of Healing
    194509, -- Power Word: Radiance
    33076, -- Prayer of Mending
    2050,  -- Holy Word: Serenity
    34861, -- Holy Word: Sanctify
    116849, -- Life Cocoon
    115151, -- Renewing Mist
    124682, -- Enveloping Mist
    116670, -- Vivify
    115175, -- Soothing Mist
    399491, -- Sheilun's Gift
    109304, -- Exhilaration (Hunter)
    272679, -- Fortitude of the Bear (Hunter)
    49998,  -- Death Strike (Death Knight)
    49039,  -- Lichborne (Death Knight)
})

-- Primary throughput cooldowns. For healer specs, healing throughput belongs here too.
Place("offensive", nil, {
    1253799, 1253982, -- Sundering Roar spell variants
    740,              -- Tranquility
    33891,            -- Incarnation: Tree of Life (Restoration throughput)
    115310,           -- Revival
    64843,            -- Divine Hymn
    200183,           -- Apotheosis (Holy throughput)
    265202,           -- Holy Word: Salvation (Holy throughput)
    372835,           -- Lightwell (Holy throughput)
    47540,            -- Penance (Discipline throughput)
    246287,           -- Evangelism (Discipline throughput)
    472433,           -- Evangelism (Midnight cast ID)
    421453,           -- Ultimate Penitence (Discipline throughput)
    428924,           -- Premonition (Oracle throughput)
    108280,           -- Healing Tide Totem
    363534,           -- Rewind
    370553,           -- Tip the Scales
    359816,           -- Dream Flight
    370537,           -- Stasis
    370960,           -- Emerald Communion
    404977,           -- Time Skip
    409311,           -- Prescience
    362969,           -- Azure Strike
    356995,           -- Disintegrate
    31884,            -- Avenging Wrath
    375576, 375609,   -- Divine Toll variants
    114052,           -- Restoration Ascendance
    322118,           -- Invoke Yu'lon, the Jade Serpent
    331645,           -- Invoke Chi-Ji, the Red Crane
    325197,           -- Invoke Chi-Ji, the Red Crane (cast ID)
    116680,           -- Thunder Focus Tea (Master of Harmony throughput)
    443028,           -- Celestial Conduit (hybrid healing/damage throughput)
    1249625,           -- Zenith
    392983,            -- Strike of the Windlord
    152175,            -- Whirling Dragon Punch
    272678, 264667,   -- Primal Rage (cast and associated spell IDs)
})

-- Clear utility: support usable beyond healer-only throughput.
Place("utility", "support", {
    633,    -- Lay on Hands
    6940,   -- Blessing of Sacrifice
    108968, -- Void Shift
})

-- Group / ally throughput buffs are Utility, not personal Offensive cooldowns.
Place("utility", "buff", {
    -- 10060 (Power Infusion) intentionally left in Offensive / Cooldowns lane across all Priest specs
    2825,   -- Bloodlust
    32182,  -- Heroism
    80353,  -- Time Warp
    390386, 431286, -- Fury of the Aspects variants
})

-- Mana/resource support gets its own Utility subsection.
Place("utility", "resource", {
    29166, -- Innervate
    16191, -- Mana Tide Totem
    64901, -- Symbol of Hope
    115294, -- Mana Tea
})

-- Stuns are intentionally distinct from other crowd control.
Place("utility", "stun", {
    221562, -- Asphyxiate
    179057, -- Chaos Nova
    5211,   -- Mighty Bash
    19577,  -- Intimidation
    119381, -- Leg Sweep
    853,    -- Hammer of Justice
    64044,  -- Psychic Horror
    408,    -- Kidney Shot
    1833,   -- Cheap Shot
    192058, -- Capacitor Totem
    30283,  -- Shadowfury
    89766,  -- Axe Toss
    107570, -- Storm Bolt
    46968,  -- Shockwave
    20549,  -- War Stomp
})

Data.semanticRevision = "2026-12-25-priest-healer-lanes"

local GROUP_RANK = {
    interrupt = 1,
    stun = 2,
    control = 3,
    support = 4,
    cleanse = 5,
    mobility = 6,
    buff = 7,
    resource = 8,
    misc = 9,
}

local function GetUtilityWrap()
    local root = BM_DB and BM_DB()
    local db = root and root.assistedCombatViewer
    local value = tonumber(db and db.utilityWrapCount) or 12
    value = math.floor(value + 0.5)
    if value < 1 then value = 1 elseif value > 40 then value = 40 end
    return value, db
end

local function ApplyUtilitySemanticOrder()
    local viewer = _G.BearMinimumAssistedCombatViewer
    if not viewer or type(viewer.GetChildren) ~= "function" then return end
    local wrap, db = GetUtilityWrap()
    if db and db.showUtility == false then return end

    local buttons = {}
    for _, child in ipairs({ viewer:GetChildren() }) do
        local resource = child and child.resource
        if child and type(resource) == "table" and resource.lane == "utility"
            and child.bearMinimumNativeSelection == true then
            buttons[#buttons + 1] = child
        end
    end

    table.sort(buttons, function(a, b)
        local ar = GROUP_RANK[(a.resource and a.resource.group) or "misc"] or GROUP_RANK.misc
        local br = GROUP_RANK[(b.resource and b.resource.group) or "misc"] or GROUP_RANK.misc
        if ar ~= br then return ar < br end
        local ares, bres = a.resource or {}, b.resource or {}
        local ao = tonumber(ares.itemID) or tonumber(ares.spellID) or 0
        local bo = tonumber(bres.itemID) or tonumber(bres.spellID) or 0
        if ao ~= bo then return ao < bo end
        return tostring(ares.key or "") < tostring(bres.key or "")
    end)

    local count = #buttons
    for index, button in ipairs(buttons) do
        local zero = index - 1
        local row, column = math.floor(zero / wrap), zero % wrap
        local rowStart = row * wrap + 1
        local rowCount = math.min(wrap, count - rowStart + 1)
        local startX = -(rowCount * 48) / 2
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", viewer, "BOTTOM", startX + (column * 48), -(row * 48))
        button:Show()
    end
end

local wrapped = false
local function InstallNativeWrapper()
    if wrapped or type(Native) ~= "table" or type(Native.Refresh) ~= "function" then return end
    wrapped = true
    local originalRefresh = Native.Refresh
    Native.Refresh = function(self, ...)
        local result = originalRefresh(self, ...)
        ApplyUtilitySemanticOrder()
        return result
    end
end


InstallNativeWrapper()
