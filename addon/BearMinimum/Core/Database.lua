BearMinimumDB.tools = BearMinimumDB.tools or {}
BearMinimumDB.tools.BearMinimum = BearMinimumDB.tools.BearMinimum or {}

local CURRENT_VERSION = 5
local initialized = false

local defaults = {
    version = CURRENT_VERSION,
    enabled = true,
    features = {},
}

local TOOLTIP_ID_DEFAULTS = {
    showItemID = false,
    showSpellID = false,
    showQuestID = false,
    showCurrencyID = false,
    showNPCID = false,
    showAchievementID = false,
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

local function MigrateToV5(db)
    db.features = db.features or {}

    -- Retired product state: remove once when crossing the v5 boundary.
    db.features.rareTracking = nil
    db.rareTracking = nil
    db.features.worldMapPersonalNotes = nil
    db.worldMapPersonalNotes = nil
    db.features.minimalPlayerFrame = nil
    db.features.cooldownManagerEssentialCenteredGrowth = nil
    db.features.cooldownManagerAttachUtilityToEssential = nil
    db.features.cooldownManagerCenterViewersHorizontally = nil
    db.features.cooldownManagerKeybindLabels = nil
    db.cooldownManagerItemTracker = nil

    db.visibility = db.visibility or {}
    if db.visibility.mouseoverStanceBarOptimized == nil then
        db.visibility.mouseoverStanceBarOptimized = db.visibility.mouseoverStanceBar == true
    end
    db.visibility.mouseoverStanceBar = nil
    db.visibility.mouseoverActionBars = nil
    db.visibility.mouseoverActionBarsOptimized = nil
    db.visibility.mouseoverBagsBar = nil
    db.visibility.mouseoverMicroMenu = nil
    db.visibility.hideActionBars = nil
    db.visibility.hideBagsBar = nil
    db.visibility.hideMicroMenu = nil
    db.visibility.hideStanceBar = nil
    db.visibility.hidePlayerFrame = nil
    db.visibility.hideTargetFrame = nil
    db.visibility.hideFocusFrame = nil
    db.visibility.hidePetFrame = nil
    db.visibility.hideTalkingHead = nil
    db.visibility.hideRaidTools = nil
    db.visibility.skipCinematics = nil
    db.visibility.dungeonEyePoint = nil
    db.visibility.dungeonEyeRelativePoint = nil
    db.visibility.dungeonEyeX = nil
    db.visibility.dungeonEyeY = nil
    db.features.actionBarMouseoverPerformance = nil
    db._cs063MAB = nil

    -- Legacy Action Bar selection becomes the current hiddenBars model once.
    db.actionBars = db.actionBars or {}
    local actionBars = db.actionBars
    if type(actionBars.hiddenBars) ~= "table" then
        actionBars.hiddenBars = {}
        if type(actionBars.visibilityByBar) == "table" then
            for number = 1, 8 do
                actionBars.hiddenBars[number] = actionBars.visibilityByBar[number] == "hidden"
            end
        end
        if actionBars.hideActionBarOne == true then actionBars.hiddenBars[1] = true end
    end
    actionBars.visibilityByBar = nil
    actionBars.hideActionBarOne = nil

    -- Legacy diagnostic tooltip preferences become the owned tooltipIDs model once.
    db.tooltipIDs = db.tooltipIDs or {}
    local legacyDiagnostics = type(db.diagnostics) == "table" and db.diagnostics or nil
    for key, defaultValue in pairs(TOOLTIP_ID_DEFAULTS) do
        if db.tooltipIDs[key] == nil then
            if legacyDiagnostics and type(legacyDiagnostics[key]) == "boolean" then
                db.tooltipIDs[key] = legacyDiagnostics[key]
            else
                db.tooltipIDs[key] = defaultValue
            end
        end
    end
    db.diagnostics = nil
end

function BM_DB()
    BearMinimumDB.tools = BearMinimumDB.tools or {}
    BearMinimumDB.tools.BearMinimum = BearMinimumDB.tools.BearMinimum or {}
    return BearMinimumDB.tools.BearMinimum
end

function BM_InitDB()
    local db = BM_DB()
    if initialized and tonumber(db.version) == CURRENT_VERSION then return db end

    local previousVersion = tonumber(db.version) or 0
    CopyDefaults(defaults, db)

    if previousVersion < CURRENT_VERSION then
        MigrateToV5(db)
    end

    -- Current product state. These are active contracts, not migration cleanup.
    db.enabled = true
    db.features = db.features or {}
    db.visibility = db.visibility or {}

    db.features.healthMacro = db.features.healthMacro or {}
    db.features.healthMacro.enabled = true
    db.features.visibility = db.features.visibility or {}
    db.features.visibility.enabled = true

    db.visibility.gearInfo = db.visibility.gearInfo or {}
    db.visibility.gearInfo.itemLevel = true
    db.visibility.gearInfo.equipStatus = true
    db.visibility.gearInfo.enchants = true
    db.visibility.gearInfo.durability = true
    db.visibility.gearInfo.gems = true

    db.actionBars = db.actionBars or {}
    db.actionBars.hiddenBars = type(db.actionBars.hiddenBars) == "table" and db.actionBars.hiddenBars or {}
    for number = 1, 8 do
        db.actionBars.hiddenBars[number] = db.actionBars.hiddenBars[number] == true
    end

    db.tooltipIDs = db.tooltipIDs or {}
    for key, defaultValue in pairs(TOOLTIP_ID_DEFAULTS) do
        if db.tooltipIDs[key] == nil then db.tooltipIDs[key] = defaultValue end
    end

    db.version = CURRENT_VERSION
    initialized = true
    return db
end
