BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = BearMinimum.PatronPal or {}

-- Durable Quest Buy generation cache. Expensive quest-item discovery is reused
-- until a meaningful quest-state transition occurs. Asynchronous item-info
-- settlement may invalidate at most twice within one quest-state generation.

local CPP = BearMinimum.PatronPal
local ITEM_INFO_RETRY_BUDGET = 2
local cacheGeneration = 0
local cache = nil
local itemInfoRetriesRemaining = ITEM_INFO_RETRY_BUDGET
local baseBuild = CPP.BuildQuestAuctionBuyEntries

local function Invalidate(resetItemInfoBudget)
    cacheGeneration = cacheGeneration + 1
    cache = nil
    if resetItemInfoBudget == true then
        itemInfoRetriesRemaining = ITEM_INFO_RETRY_BUDGET
    end
end

if type(baseBuild) == "function" then
    CPP.BuildQuestAuctionBuyEntries = function(...)
        if type(cache) == "table" and cache.generation == cacheGeneration then
            return cache.entries, cache.questCount
        end

        local entries, questCount = baseBuild(...)
        if type(entries) ~= "table" then entries = {} end
        cache = {
            generation = cacheGeneration,
            entries = entries,
            questCount = tonumber(questCount or 0) or 0,
        }
        return cache.entries, cache.questCount
    end
end

local function HandleEvent(eventName)
    if eventName == "QUEST_LOG_UPDATE"
        or eventName == "QUEST_ACCEPTED"
        or eventName == "QUEST_REMOVED"
        or eventName == "QUEST_WATCH_LIST_CHANGED"
        or eventName == "PLAYER_ENTERING_WORLD"
    then
        Invalidate(true)
        return
    end

    if eventName == "GET_ITEM_INFO_RECEIVED"
        and cache ~= nil
        and itemInfoRetriesRemaining > 0
    then
        itemInfoRetriesRemaining = itemInfoRetriesRemaining - 1
        Invalidate(false)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("QUEST_ACCEPTED")
frame:RegisterEvent("QUEST_REMOVED")
frame:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
frame:SetScript("OnEvent", function(_, eventName)
    HandleEvent(eventName)
end)

_G.BearMinimumQuestBuyGenerationCacheActive = true
