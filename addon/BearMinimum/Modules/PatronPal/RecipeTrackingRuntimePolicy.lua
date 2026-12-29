BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = BearMinimum.PatronPal or {}

-- Durable recipe-tracking runtime policy.
-- Read-only presentation queries must not advance SavedVariables timestamps, and
-- repeated empty tracker churn must not schedule work after the cleanup pass has
-- already completed.

local trackerLastHadActiveRecipes = nil

local function CurrentRecipeTrackingTableReadOnly()
    local root = BearMinimumDB.craft
        and BearMinimumDB.craft.PatronPal
        and BearMinimumDB.craft.PatronPal.recipeTracking
    local characters = type(root) == "table" and root.characters or nil
    if type(characters) ~= "table" then return nil end

    local key
    if type(UnitGUID) == "function" then
        local ok, guid = pcall(UnitGUID, "player")
        if ok and type(guid) == "string" and guid ~= "" then key = guid end
    end
    if not key then
        local name = type(UnitName) == "function" and UnitName("player") or "Unknown"
        local realm = type(GetRealmName) == "function" and GetRealmName() or "Unknown"
        key = tostring(realm or "Unknown") .. ":" .. tostring(name or "Unknown")
    end

    local character = characters[key]
    return type(character) == "table" and character.recipes or nil
end

local function HasActiveTrackedRecipesReadOnly()
    local recipes = CurrentRecipeTrackingTableReadOnly()
    if type(recipes) ~= "table" then return false end
    for _, entry in pairs(recipes) do
        if type(entry) == "table" and (tonumber(entry.quantity or 0) or 0) > 0 then
            return true
        end
    end
    return false
end

local patronPal = BearMinimum.PatronPal
local baseSchedule = patronPal.ScheduleRecipeTrackerQuantityRefresh
if type(patronPal.GetAllRecipeTrackingMetadata) == "function" then
    patronPal.GetAllRecipeTrackingMetadata = function()
        return CurrentRecipeTrackingTableReadOnly() or {}
    end
end

if type(baseSchedule) == "function" then
    patronPal.ScheduleRecipeTrackerQuantityRefresh = function(...)
        local hasActiveRecipes = HasActiveTrackedRecipesReadOnly()
        local previousState = trackerLastHadActiveRecipes
        trackerLastHadActiveRecipes = hasActiveRecipes

        -- Preserve the first empty pass and tracked -> empty transition so the
        -- BearMinimum-owned tracker presentation is restored exactly once.
        if hasActiveRecipes == false and previousState == false then
            return false
        end
        return baseSchedule(...)
    end
end

_G.BearMinimumRecipeTrackingRuntimePolicyActive = true
