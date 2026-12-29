-- BearMinimum: reconcile persisted tracked-recipe Auction buy rows with live tracking state.
-- Only recipe-owned rows are eligible for cleanup. Quest Buy and other queue sources are
-- never cleared by this module.

local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local reconcilePending = false

local RECIPE_QUEUE_SOURCES = {
    ["Tracked Recipes"] = true,
    ["Profession Recipes"] = true,
}

local function PositiveInteger(value)
    local ok, number = pcall(tonumber, value)
    if not ok or not number or number <= 0 then return nil end
    return math.floor(number)
end

local function RecipeOwnedQueue()
    if type(CCACHE_PeekAuctionBuyEntries) ~= "function" then return false, {} end
    local ok, entries = pcall(CCACHE_PeekAuctionBuyEntries)
    if not ok or type(entries) ~= "table" or #entries <= 0 then return false, {} end

    for _, entry in ipairs(entries) do
        if type(entry) ~= "table" or RECIPE_QUEUE_SOURCES[tostring(entry.source or "")] ~= true then
            return false, entries
        end
    end
    return true, entries
end

local function TrackingSources()
    local recipes = type(CPP.GetAllRecipeTrackingMetadata) == "function"
        and CPP.GetAllRecipeTrackingMetadata()
        or nil
    local sources = {}
    if type(recipes) ~= "table" then return sources end

    for key, entry in pairs(recipes) do
        if type(entry) == "table" and type(entry.sources) == "table" then
            local recipeID = PositiveInteger(entry.recipeID or key)
            if recipeID then
                for sourceKey, source in pairs(entry.sources) do
                    if type(source) == "table" and PositiveInteger(source.quantity) then
                        sources[#sources + 1] = {
                            recipeID = recipeID,
                            sourceKey = sourceKey,
                            isRecraft = source.isRecraft == true,
                        }
                    end
                end
            end
        end
    end
    return sources
end

local function RefreshAuctionPanel()
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
end

local function StageCurrentTrackedRecipes()
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true)
        RefreshAuctionPanel()
        return true
    end
    return false
end

local function ClearRecipeQueue()
    if type(CCACHE_StageAuctionBuyEntries) ~= "function" then return false end
    CCACHE_StageAuctionBuyEntries({}, 0, "Tracked Recipes", true)
    RefreshAuctionPanel()
    return true
end

local function ClearIfMetadataAlreadyEmpty()
    local recipeOwned = RecipeOwnedQueue()
    if not recipeOwned then return false end
    if #TrackingSources() > 0 then return false end
    return ClearRecipeQueue()
end

local function LiveTracked(recipeID, isRecraft)
    if not C_TradeSkillUI or type(C_TradeSkillUI.IsRecipeTracked) ~= "function" then return nil end
    local ok, tracked = pcall(C_TradeSkillUI.IsRecipeTracked, recipeID, isRecraft == true)
    if ok and type(tracked) == "boolean" then return tracked end
    return nil
end

local function ReconcileRecipeQueueWithLiveTracking()
    local recipeOwned = RecipeOwnedQueue()
    if not recipeOwned then return false end

    local sources = TrackingSources()
    if #sources <= 0 then return ClearRecipeQueue() end

    local stale = {}
    for _, source in ipairs(sources) do
        local tracked = LiveTracked(source.recipeID, source.isRecraft)
        -- Fail closed on an unavailable/indeterminate tracking read. A queue is
        -- removed only when Blizzard returned an explicit boolean for every source.
        if tracked == nil then return false end
        if tracked == false then stale[#stale + 1] = source end
    end

    if #stale <= 0 then return false end
    if type(CPP.RemoveRecipeTrackingSource) ~= "function" then return false end

    for _, source in ipairs(stale) do
        CPP.RemoveRecipeTrackingSource(source.recipeID, source.sourceKey)
    end

    local remaining = TrackingSources()
    if #remaining <= 0 then return ClearRecipeQueue() end
    return StageCurrentTrackedRecipes()
end

local function ScheduleReconcile(delay, liveTracking)
    if reconcilePending then return end
    reconcilePending = true
    local function run()
        reconcilePending = false
        if liveTracking then
            ReconcileRecipeQueueWithLiveTracking()
        else
            ClearIfMetadataAlreadyEmpty()
        end
    end
    C_Timer.After(tonumber(delay or 0) or 0, run)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
eventFrame:SetScript("OnEvent", function(_, eventName)
    if eventName == "AUCTION_HOUSE_SHOW" then
        ScheduleReconcile(0.15, true)
    else
        -- Startup cleanup is intentionally narrower: only clear persisted recipe rows
        -- when BearMinimum already has no recipe-tracking metadata at all.
        ScheduleReconcile(1.0, false)
    end
end)
