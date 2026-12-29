-- semantic cooldown classification for the Assisted Combat HUD.
--
-- This file contains only BearMinimum-owned factual spell-ID classifications.
-- Runtime eligibility is always cross-checked against Blizzard's current
-- Cooldown Viewer known/visible data and talent/override state. It is not a
-- rotation engine and creates no dependency on another addon.

BearMinimum = BearMinimum or {}

local Data = BearMinimum.AssistedCombatHUDData or {}
BearMinimum.AssistedCombatHUDData = Data

Data.semanticRevision = "2026-08-24"

Data.offensive = {
    -- DEATHKNIGHT
    [47568] = true,
    [51271] = true,
    [207289] = true,
    [49206] = true,
    [275699] = true,
    [63560] = true,
    [42650] = true,
    [439843] = true,
    [1249658] = true,
    [194844] = true,
    [46585] = true,
    -- DEMONHUNTER
    [191427] = true,
    [370965] = true,
    [390163] = true,
    [207407] = true,
    [212084] = true,
    [198013] = true,
    [258925] = true,
    [342817] = true,
    [258860] = true,
    [320341] = true,
    -- DRUID
    [391528] = true,
    [106951] = true,
    [102543] = true,
    [274837] = true,
    [5217] = true,
    [319454] = true,
    [102560] = true,
    [194223] = true,
    [88747] = true,
    [202770] = true,
    [274281] = true,
    [202425] = true,
    [50334] = true,
    [102558] = true,
    -- EVOKER
    [357210] = true,
    [403631] = true,
    [370452] = true,
    [359073] = true,
    [368847] = true,
    [375087] = true,
    [395152] = true,
    [443328] = true,
    [362969] = true, -- Azure Strike
    [356995] = true, -- Disintegrate
    -- HUNTER
    [269751] = true,
    [203415] = true,
    [360952] = true,
    [360966] = true,
    [257044] = true,
    [288613] = true,
    [260243] = true,
    [212431] = true,
    [321530] = true,
    [19574] = true,
    [359844] = true,
    -- MAGE
    [382440] = true,
    [153561] = true,
    [205025] = true,
    [205021] = true,
    [12472] = true,
    [84714] = true,
    [44614] = true,
    [153595] = true,
    [190319] = true,
    [365350] = true,
    [321507] = true,
    [153626] = true,
    -- MONK
    [322109] = true,
    [388193] = true,
    [124081] = true,
    [113656] = true,
    [137639] = true,
    [1249625] = true, -- Zenith
    [123904] = true,
    [152175] = true,
    [392983] = true,
    [388686] = true,
    [123986] = true,
    [387184] = true,
    [325153] = true,
    -- PALADIN
    [389539] = true,
    [375576] = true,
    [255937] = true,
    [231895] = true,
    [343527] = true,
    [343721] = true,
    [388007] = true,
    [31884] = true,
    [198034] = true,
    -- PRIEST
    [211522] = true,
    [375901] = true,
    [205385] = true,
    [372616] = true,
    [263165] = true,
    [391109] = true,
    [228260] = true,
    [10060] = true,
    [451235] = true,
    [34433] = true,
    [123040] = true,
    [200174] = true,
    -- ROGUE
    [315341] = true,
    [212283] = true,
    [271877] = true,
    [381989] = true,
    [315508] = true,
    [13750] = true,
    [51690] = true,
    [13877] = true,
    [196937] = true,
    [185313] = true,
    [280719] = true,
    [277925] = true,
    [384631] = true,
    [121471] = true,
    [5938] = true,
    [382245] = true,
    [360194] = true,
    [385627] = true,
    [426591] = true,
    -- SHAMAN
    [384352] = true,
    [375982] = true,
    [51533] = true,
    [198067] = true,
    [192249] = true,
    [191634] = true,
    [114050] = true,
    [114051] = true,
    [192222] = true,
    [444995] = true,
    -- WARLOCK
    [417537] = true,
    [212459] = true,
    [353753] = true,
    [89751] = true,
    [386951] = true,
    [328774] = true,
    [387976] = true,
    [152108] = true,
    [6353] = true,
    [1122] = true,
    [264130] = true,
    [111898] = true,
    [264119] = true,
    [455465] = true,
    [455476] = true,
    [267171] = true,
    [267211] = true,
    [104316] = true,
    [265187] = true,
    [205180] = true,
    [278350] = true,
    [205179] = true,
    [386997] = true,
    [196447] = true,
    [442726] = true,
    [410598] = true,
    -- WARRIOR
    [260708] = true,
    [260643] = true,
    [262161] = true,
    [167105] = true,
    [384110] = true,
    [384318] = true,
    [107574] = true,
    [376079] = true,
    [228920] = true,
    [1719] = true,
    [385059] = true,
    [227847] = true,
    [436358] = true,
}

Data.defensive = {
    -- DEATHKNIGHT
    [51052] = true,
    [48707] = true,
    [48743] = true,
    [48792] = true,
    [49028] = true,
    [219809] = true,
    [194679] = true,
    [55233] = true,
    [327574] = true,
    [49998] = true,  -- Death Strike
    -- DEMONHUNTER
    [198589] = true,
    [203720] = true,
    [187827] = true,
    [196555] = true,
    [204021] = true,
    [263648] = true,
    [196718] = true,
    -- DRUID
    [22812] = true,
    [740] = true,
    -- Core healing/survival spells belong with Defensives, not generic Utility.
    [8936] = true,   -- Regrowth
    [774] = true,    -- Rejuvenation
    [33763] = true,  -- Lifebloom
    [18562] = true,  -- Swiftmend
    [48438] = true,  -- Wild Growth
    [102351] = true, -- Cenarion Ward
    [108238] = true, -- Renewal
    [22842] = true,  -- Frenzied Regeneration
    [132158] = true, -- Nature's Swiftness
    [102693] = true, -- Grove Guardians
    [197721] = true, -- Flourish
    [102342] = true,
    [61336] = true,
    [200851] = true,
    [80313] = true,
    [124974] = true,
    -- EVOKER
    [368412] = true,
    [363534] = true,
    [357170] = true,
    [374348] = true,
    [374227] = true,
    [363916] = true,
    [360827] = true,
    [360995] = true, -- Verdant Embrace
    [355913] = true, -- Emerald Blossom
    [355936] = true, -- Dream Breath
    [367226] = true, -- Spiritbloom
    [366155] = true, -- Reversion
    [364343] = true, -- Echo
    [370960] = true, -- Emerald Communion
    [370537] = true, -- Stasis
    -- HUNTER
    [136] = true, -- Mend Pet: pet healing defensive
    [186265] = true,
    [53480] = true,
    [264735] = true,
    [472707] = true,
    [109304] = true, -- Exhilaration
    -- MAGE
    [110959] = true,
    [342245] = true,
    [11426] = true,
    [235313] = true,
    [235450] = true,
    [45438] = true,
    [55342] = true,
    [414660] = true,
    [235219] = true,
    [414658] = true,
    -- MONK
    [202162] = true,
    [388615] = true,
    [115310] = true,
    [116849] = true,
    [122470] = true,
    [322507] = true,
    [1241059] = true,
    [115203] = true,
    [122783] = true,
    [122278] = true,
    [115176] = true,
    [132578] = true,
    [119582] = true,
    -- Mistweaver core healing/CDs
    [115175] = true, -- Soothing Mist
    [116670] = true, -- Vivify
    [124682] = true, -- Enveloping Mist
    [115151] = true, -- Renewing Mist
    [191837] = true, -- Essence Font
    [116680] = true, -- Thunder Focus Tea
    [399491] = true, -- Sheilun's Gift
    [325197] = true, -- Invoke Chi-Ji, the Red Crane
    [322118] = true, -- Invoke Yu'lon, the Jade Serpent
    [115313] = true, -- Summon Jade Serpent Statue
    -- PALADIN
    [228049] = true,
    [642] = true,
    [403876] = true,
    [498] = true,
    [31850] = true,
    [86659] = true,
    [387174] = true,
    [327193] = true,
    [184662] = true,
    [148039] = true,
    [31821] = true,
    [6940] = true,
    [204018] = true,
    [432472] = true,
    -- Holy core healing/CDs
    [85673] = true,  -- Word of Glory
    [19750] = true,  -- Flash of Light
    [82326] = true,  -- Holy Light
    [20473] = true,  -- Holy Shock
    [85222] = true,  -- Light of Dawn
    [114165] = true, -- Holy Prism
    [200025] = true, -- Beacon of Virtue
    [216331] = true, -- Avenging Crusader
    -- PRIEST
    [215982] = true,
    [328530] = true,
    [197268] = true,
    [62618] = true,
    [33206] = true,
    [64843] = true,
    [47788] = true,
    [47585] = true,
    [108968] = true,
    [15286] = true,
    [271466] = true,
    -- Holy/Disc core healing/CDs
    [19236] = true,  -- Desperate Prayer
    [2061] = true,   -- Flash Heal
    [2060] = true,   -- Heal
    [17] = true,     -- Power Word: Shield
    [139] = true,    -- Renew
    [596] = true,    -- Prayer of Healing
    [33076] = true,  -- Prayer of Mending
    [2050] = true,   -- Holy Word: Serenity
    [34861] = true,  -- Holy Word: Sanctify
    [200183] = true, -- Apotheosis
    [265202] = true, -- Holy Word: Salvation
    [194509] = true, -- Power Word: Radiance
    [47536] = true,  -- Rapture
    [421453] = true, -- Ultimate Penitence
    [120644] = true, -- Halo
    [110744] = true, -- Divine Star
    [372835] = true, -- Lightwell
    -- ROGUE
    [1856] = true,
    [1966] = true,
    [31224] = true,
    [5277] = true,
    [185311] = true, -- Crimson Vial
    -- SHAMAN
    [409293] = true,
    [204331] = true,
    [108271] = true,
    [108270] = true,
    [108280] = true,
    [98008] = true,
    [198838] = true,
    [207399] = true,
    -- Resto core healing/CDs & Earth Elemental
    [198103] = true, -- Earth Elemental
    [974] = true,    -- Earth Shield
    [61295] = true,  -- Riptide
    [77472] = true,  -- Healing Wave
    [8004] = true,   -- Healing Surge
    [1064] = true,   -- Chain Heal
    [73920] = true,  -- Healing Rain
    [73685] = true,  -- Unleash Life
    [5394] = true,   -- Healing Stream Totem
    [157153] = true, -- Cloudburst Totem
    [378081] = true, -- Nature's Swiftness
    [108281] = true, -- Ancestral Guidance
    [16191] = true,  -- Mana Tide Totem
    [114052] = true, -- Ascendance (Restoration)
    -- WARLOCK
    [104773] = true,
    [108416] = true,
    -- WARRIOR
    [2565] = true,
    [236273] = true,
    [213871] = true,
    [118038] = true,
    [12975] = true,
    [1160] = true,
    [871] = true,
    [23920] = true,
    [184364] = true,
    [97462] = true,
    [202168] = true, -- Impending Victory
    [34428] = true,  -- Victory Rush
}
