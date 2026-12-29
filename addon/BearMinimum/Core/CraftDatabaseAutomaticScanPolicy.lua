BearMinimum = BearMinimum or {}
BearMinimum.CraftDatabase = BearMinimum.CraftDatabase or {}

-- Durable CraftDatabase runtime policy.
-- 1. Full profession scans are reserved for the actual crafting recipe view.
-- 2. Persisted indexes are reused across normal login/world transitions while
--    still receiving one bounded repair when the CraftDatabase schema changes.

local scheduleToken = 0

local function Now()
    return time and time() or 0
end

local function CraftDatabaseDB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.CraftDatabase = BearMinimumDB.craft.CraftDatabase or {}
    return BearMinimumDB.craft.CraftDatabase
end

local function IndexTablesExist(db)
    return type(db) == "table"
        and type(db.recipeIndex) == "table"
        and type(db.itemIndex) == "table"
        and type(db.itemNameIndex) == "table"
end

local function EnsurePersistedIndexSchema()
    local db = CraftDatabaseDB()
    local currentSchema = tonumber(db.version or 0) or 0
    if currentSchema <= 0 then return false end

    local storedSchema = tonumber(db.persistedIndexSchemaVersion or 0) or 0
    if storedSchema == currentSchema and IndexTablesExist(db) then
        return true
    end

    -- Adopt already-persisted indexes without forcing another account-wide
    -- rebuild merely because the marker itself was introduced later.
    if storedSchema <= 0 and IndexTablesExist(db) then
        db.persistedIndexSchemaVersion = currentSchema
        db.persistedIndexSchemaUpdatedAt = Now()
        db.persistedIndexSchemaReason = "initial persisted-index adoption"
        return true
    end

    local rebuild = BearMinimum.CraftDatabase and BearMinimum.CraftDatabase.RebuildIndexes
    if type(rebuild) ~= "function" then return false end
    local ok = pcall(rebuild)
    if not ok then return false end

    db.persistedIndexSchemaVersion = currentSchema
    db.persistedIndexSchemaUpdatedAt = Now()
    db.persistedIndexSchemaReason = "CraftDatabase schema changed"
    return true
end

local function SuppressRedundantAutomaticIndexRebuild(reason)
    if not EnsurePersistedIndexSchema() then return end
    local db = CraftDatabaseDB()
    -- CraftDatabase's bounded delayed callback checks this timestamp before
    -- rebuilding. Updating it only at the events that schedule that callback
    -- prevents redundant account-wide work without polling or another timer.
    db.lastAutomaticIndexRebuild = Now()
    db.lastAutomaticIndexRebuildReason = "persisted index current: " .. tostring(reason or "event")
end

local function IsCraftingRecipeViewVisible()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    if not page or type(page.IsShown) ~= "function" then
        return false
    end

    local ok, shown = pcall(page.IsShown, page)
    return ok and shown == true
end

function CSCD_ScheduleOpenProfessionScan(reason)
    -- Patron Orders and other profession subviews already operate on bounded
    -- row/order data and must not trigger a full profession recipe walk.
    if not IsCraftingRecipeViewVisible() then
        return
    end

    scheduleToken = scheduleToken + 1
    local token = scheduleToken
    local completed = false
    local delays = { 0.35, 1.75 }

    local function runScheduledScanOnce()
        if completed or token ~= scheduleToken then
            return
        end

        if not IsCraftingRecipeViewVisible() then
            return
        end

        local scan = CSCD_ScanOpenProfessionRecipes
        if type(scan) ~= "function" then
            return
        end

        local ok, count = pcall(scan)
        if not ok or count == nil then
            -- The later callback is readiness fallback only.
            return
        end

        completed = true
        BearMinimum.CraftDatabase.lastAutomaticOpenProfessionScan = {
            time = Now(),
            reason = tostring(reason or "automatic"),
            count = tonumber(count) or 0,
            singleSuccessfulScan = true,
            craftingViewOnly = true,
        }
    end

    if not C_Timer or type(C_Timer.After) ~= "function" then
        runScheduledScanOnce()
        return
    end

    for _, delay in ipairs(delays) do
        C_Timer.After(delay, runScheduledScanOnce)
    end
end

local lifecycleFrame = CreateFrame("Frame")
lifecycleFrame:RegisterEvent("PLAYER_LOGIN")
lifecycleFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
lifecycleFrame:SetScript("OnEvent", function(_, eventName)
    SuppressRedundantAutomaticIndexRebuild(eventName)
end)

_G.BearMinimumCraftDatabaseRuntimePolicyActive = true
