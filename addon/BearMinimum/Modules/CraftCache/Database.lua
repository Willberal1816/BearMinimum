BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}
BearMinimumDB.craft = BearMinimumDB.craft or {}

local MIGRATION_VERSION = 1

local DEFAULTS = {
    schema = 1,
    enabled = true,
    selectedTab = "Bags",
    rules = {
        protected = {},
        actions = {},
        keepQuantity = {},
    },
    auction = {
        buy = {
            lastCapture = 0,
            orderCount = 0,
            entries = {},
        },
        sell = {
            lastPrices = {},
            skipped = {},
        },
        undercut = {
            owned = {},
            repostQueue = {},
            cancelled = {},
        },
        prices = {
            byItemID = {},
            byName = {},
        },
        scan = {
            queue = {},
            lastQueued = 0,
            lastCapture = 0,
            captured = 0,
        },
    },
    gold = {
        characters = {},
        banks = {},
    },
    ledger = {},
    disenchant = {
        weeklyKnowledge = {},
    },
}

local function CopyDefaults(src, dst)
    if type(src) ~= "table" or type(dst) ~= "table" then return end
    for key, value in pairs(src) do
        if type(value) == "table" then
            if type(dst[key]) ~= "table" then dst[key] = {} end
            CopyDefaults(value, dst[key])
        elseif dst[key] == nil then
            dst[key] = value
        end
    end
end

local initializedDB

function CCACHE_DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.CraftCache = BearMinimumDB.craft.CraftCache or {}
    return BearMinimumDB.craft.CraftCache
end

local function EnsureRuntimeShape(db)
    db.rules = db.rules or {}
    db.rules.protected = db.rules.protected or {}
    db.rules.actions = db.rules.actions or {}
    db.rules.keepQuantity = db.rules.keepQuantity or {}
    db.auction = db.auction or {}
    db.auction.buy = db.auction.buy or {}
    db.auction.buy.entries = db.auction.buy.entries or {}
    db.auction.buy.lastCapture = db.auction.buy.lastCapture or 0
    db.auction.buy.orderCount = db.auction.buy.orderCount or 0
    db.auction.sell = db.auction.sell or {}
    db.auction.sell.lastPrices = db.auction.sell.lastPrices or {}
    db.auction.sell.skipped = db.auction.sell.skipped or {}
    db.auction.undercut = db.auction.undercut or {}
    db.auction.undercut.owned = db.auction.undercut.owned or {}
    db.auction.undercut.repostQueue = db.auction.undercut.repostQueue or {}
    db.auction.undercut.cancelled = db.auction.undercut.cancelled or {}
    db.auction.prices = db.auction.prices or {}
    db.auction.prices.byItemID = db.auction.prices.byItemID or {}
    db.auction.prices.byName = db.auction.prices.byName or {}
    db.auction.scan = db.auction.scan or {}
    db.auction.scan.queue = db.auction.scan.queue or {}
    db.auction.scan.lastQueued = db.auction.scan.lastQueued or 0
    db.auction.scan.lastCapture = db.auction.scan.lastCapture or 0
    db.auction.scan.captured = db.auction.scan.captured or 0
    db.gold = db.gold or {}
    db.gold.characters = db.gold.characters or {}
    db.gold.banks = db.gold.banks or {}
    db.ledger = db.ledger or {}
    db.disenchant = db.disenchant or {}
    db.disenchant.weeklyKnowledge = db.disenchant.weeklyKnowledge or {}
    if db.schema == nil then db.schema = 1 end
end

local function RunMigrations(db)
    local version = tonumber(db.migrationVersion) or 0
    if version < 1 then
        CopyDefaults(DEFAULTS, db)
        EnsureRuntimeShape(db)
        db.schema = 1
        db.migrationVersion = 1
        version = 1
    end
    return version
end

function CCACHE_InitDB()
    local db = CCACHE_DB()
    -- Persisted structural migration runs once per migration version. The runtime
    -- shape pass is separate and runs only once for each live SavedVariables table,
    -- even though hot CraftCache APIs may call CCACHE_InitDB() repeatedly.
    if initializedDB ~= db then
        RunMigrations(db)
        EnsureRuntimeShape(db)
        initializedDB = db
    end
    return db
end

function CCACHE_IsEnabled()
    return CCACHE_DB().enabled ~= false
end

function CCACHE_SetEnabled(enabled)
    CCACHE_DB().enabled = enabled == true
    if CCACHE_RefreshOpenPanel then CCACHE_RefreshOpenPanel() end
    if CCACHE_RefreshBagReplacementBinding then CCACHE_RefreshBagReplacementBinding() end
end

function CCACHE_Print(message)
    if BearMinimum and BearMinimum.Print then
        BearMinimum.Print(message, "|cff33ff99CraftCache:|r ")
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99CraftCache:|r " .. tostring(message))
    end
end
