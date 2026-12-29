local compiledKeywordCache
local cacheDirty = true

local function ChannelMatches(keywordChannels, ...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)

        if type(value) == "string" then
            local channelText = value:lower()

            if keywordChannels.Trade and channelText:find("trade", 1, true) then return true end
            if keywordChannels.Services and channelText:find("service", 1, true) then return true end
            if keywordChannels.General and channelText:find("general", 1, true) then return true end
            if keywordChannels.LookingForGroup and channelText:find("lookingforgroup", 1, true) then return true end
        end
    end

    return false
end

function CSG_MarkKeywordCacheDirty()
    cacheDirty = true
end

local function BuildCompiledKeywordCache(db)
    compiledKeywordCache = {}
    cacheDirty = false

    for _, item in ipairs(db.keywords or {}) do
        local text = CSG_GetKeywordText(item)
        local matcher = CSG_PrepareKeywordMatcher and CSG_PrepareKeywordMatcher(text)

        if matcher then
            compiledKeywordCache[#compiledKeywordCache + 1] = {
                matcher = matcher,
                channels = CSG_GetKeywordChannels(item),
            }
        end
    end
end

function BearMinimum_SpamGuard_Filter(self, event, msg, ...)
    local db = CSG_DB()
    local sender = select(1, ...)

    if COS_IsBearMinimumCustomerIgnored and COS_IsBearMinimumCustomerIgnored(sender) then
        return true
    end

    if not db or not db.enabled then
        return false
    end

    if cacheDirty or not compiledKeywordCache then
        BuildCompiledKeywordCache(db)
    end

    for _, item in ipairs(compiledKeywordCache or {}) do
        if ChannelMatches(item.channels or {}, ...) and CSG_KeywordMatcherMatches(item.matcher, msg) then
            return true
        end
    end

    return false
end
