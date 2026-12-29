BearMinimumDB.tools = BearMinimumDB.tools or {}
-- BearMinimum feature storage: kept as BearMinimumDB.tools.Nameplates for saved-variable compatibility.
BearMinimumDB.tools.Nameplates = BearMinimumDB.tools.Nameplates or {}

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or BearMinimum
BearMinimum.Nameplates = BearMinimum.Nameplates or {}
local Nameplates = BearMinimum.Nameplates

local CURRENT_VERSION = 2
local FOCUS_STYLE_SOLID = "SOLID"
local VALID_FOCUS_STYLES = {
    SOLID = true,
    SLASH = true,
    DOUBLE_SLASH = true,
    CHEVRON = true,
    SEGMENTED = true,
}
local LEGACY_FOCUS_STYLES = {
    ["Interface\\Buttons\\WHITE8x8"] = "SOLID",
    ["Interface\\TargetingFrame\\UI-StatusBar"] = "SOLID",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarSlash.tga"] = "SLASH",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarDoubleSlash.tga"] = "DOUBLE_SLASH",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarChevron.tga"] = "CHEVRON",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarSegmented.tga"] = "SEGMENTED",
}

local defaults = {
    version = CURRENT_VERSION,
    enabled = true,
    nameplateMobColors = true,
    nameplateMobColorsInDungeons = true,
    nameplateMobColorsOutsideDungeons = true,
    nameplateSlugOutline = true,
    nameplateTextCustomFont = true,
    nameplateTextFont = "Fonts\\ARIALN.TTF",
    nameplateTextOutline = "THICKOUTLINE",
    nameplateTextSize = 13,
    nameplateFriendlyPlayerNamesOnly = true,
    nameplateFriendlyPlayerClassColorNames = true,
    nameplateEliteMarkers = true,
    nameplateEliteMarkerAnchor = "TOP",
    nameplateEliteMarkerSize = 18,
    nameplateQuestMarkers = true,
    nameplateQuestMarkerAnchor = "TOP",
    nameplateQuestMarkerSize = 38,
    nameplateTargetMarkers = true,
    nameplateTargetMarkerAtlas = "shop-header-arrow-hover",
    nameplateTargetMarkerSize = 18,
    nameplateFocusHealthbarTexture = FOCUS_STYLE_SOLID,
    nameplateMobColorBoss = { r = 188 / 255, g = 28 / 255, b = 0, a = 1 },
    nameplateMobColorMiniboss = { r = 144 / 255, g = 0, b = 188 / 255, a = 1 },
    nameplateMobColorCaster = { r = 0, g = 116 / 255, b = 188 / 255, a = 1 },
    nameplateMobColorMelee = { r = 252 / 255, g = 252 / 255, b = 252 / 255, a = 1 },
    nameplateMobColorNeutral = { r = 1, g = 1, b = 0, a = 1 },
    nameplateMobColorTankMode = { r = 0.15, g = 0.85, b = 1, a = 1 },
    nameplateMobColorThreatLost = { r = 1, g = 0.6, b = 0, a = 1 },
    nameplateMobColorThreatWarning = { r = 1, g = 1, b = 0, a = 1 },
    nameplateMobColorTrivial = { r = 178 / 255, g = 142 / 255, b = 85 / 255, a = 1 },
    nameplateMobTankMode = true,
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function MigrateToV2(db)
    local savedFont = db.nameplateTextFont
    if type(savedFont) == "string" and savedFont:match("^__.*GLOBAL_FONT__$") then
        db.nameplateTextFont = "Fonts\\ARIALN.TTF"
    end

    local savedOutline = db.nameplateTextOutline
    if type(savedOutline) == "string" and savedOutline:match("^__.*GLOBAL_FONT_STYLE__$") then
        db.nameplateTextOutline = "THICKOUTLINE"
    end

    local savedFocusStyle = db.nameplateFocusHealthbarTexture
    if LEGACY_FOCUS_STYLES[savedFocusStyle] then
        db.nameplateFocusHealthbarTexture = LEGACY_FOCUS_STYLES[savedFocusStyle]
    end

    -- retirement: purge the obsolete Aura Clickthrough state once.
    db.nameplateAuraClickthrough = nil
end

function Nameplates.GetDB()
    BearMinimumDB.tools = BearMinimumDB.tools or {}
    BearMinimumDB.tools.Nameplates = BearMinimumDB.tools.Nameplates or {}
    return BearMinimumDB.tools.Nameplates
end

function Nameplates.InitDB()
    BearMinimumDB.tools = BearMinimumDB.tools or {}
    BearMinimumDB.tools.Nameplates = BearMinimumDB.tools.Nameplates or {}

    local db = BearMinimumDB.tools.Nameplates
    local previousVersion = tonumber(db.version) or 0
    if previousVersion < CURRENT_VERSION then
        MigrateToV2(db)
    end

    CopyDefaults(defaults, db)
    if db.enabled == nil then db.enabled = true end

    -- BearMinimum baseline: these Nameplates behaviors are fixed product defaults rather than adjustable feature choices.
    db.nameplateFriendlyPlayerNamesOnly = true
    db.nameplateFriendlyPlayerClassColorNames = true
    db.nameplateSlugOutline = true
    db.nameplateTextCustomFont = true
    db.nameplateTextFont = "Fonts\\ARIALN.TTF"
    db.nameplateTextOutline = "THICKOUTLINE"
    db.nameplateTextSize = 13
    db.nameplateMobColors = true
    db.nameplateMobColorsInDungeons = true
    db.nameplateMobColorsOutsideDungeons = true
    db.nameplateMobTankMode = true
    db.nameplateEliteMarkers = true
    db.nameplateEliteMarkerAnchor = "TOP"
    db.nameplateEliteMarkerSize = 18
    db.nameplateQuestMarkers = true
    db.nameplateQuestMarkerAnchor = "TOP"
    db.nameplateQuestMarkerSize = 38
    db.nameplateTargetMarkers = true
    db.nameplateTargetMarkerAtlas = "shop-header-arrow-hover"
    db.nameplateTargetMarkerSize = 18

    local focusStyle = db.nameplateFocusHealthbarTexture
    if not VALID_FOCUS_STYLES[focusStyle] then
        db.nameplateFocusHealthbarTexture = FOCUS_STYLE_SOLID
    end

    db.version = CURRENT_VERSION
end
