local compiledKeywordCache
local cacheDirty = true

local function EscapePattern(text)
    return (text or ""):gsub("([^%w])", "%%%1")
end

local function BuildWordTokens(text)
    local tokens = {}

    for token in tostring(text or ""):lower():gmatch("%w+") do
        table.insert(tokens, token)
    end

    return tokens
end

local function GetFuzzyTokenLimit(token)
    local length = #(token or "")

    if length < 5 then
        return 0
    end
    if length < 8 then
        return 1
    end

    return 2
end

local function GetEditDistanceWithin(left, right, maxDistance)
    if left == right then
        return 0
    end

    local leftLength = #left
    local rightLength = #right
    maxDistance = tonumber(maxDistance) or 0

    if maxDistance <= 0 or math.abs(leftLength - rightLength) > maxDistance then
        return nil
    end

    local previous = {}
    local current = {}

    for j = 0, rightLength do
        previous[j] = j
    end

    for i = 1, leftLength do
        current[0] = i
        local rowBest = current[0]
        local leftChar = left:sub(i, i)

        for j = 1, rightLength do
            local cost = leftChar == right:sub(j, j) and 0 or 1
            local deleteCost = previous[j] + 1
            local insertCost = current[j - 1] + 1
            local replaceCost = previous[j - 1] + cost
            local value = math.min(deleteCost, insertCost, replaceCost)

            current[j] = value
            if value < rowBest then
                rowBest = value
            end
        end

        if rowBest > maxDistance then
            return nil
        end

        previous, current = current, previous
    end

    local distance = previous[rightLength]
    if distance <= maxDistance then
        return distance
    end

    return nil
end

local function GetFuzzyTokenDistance(keywordToken, messageToken)
    if keywordToken == messageToken then
        return 0
    end

    local maxDistance = GetFuzzyTokenLimit(keywordToken)
    if maxDistance <= 0 then
        return nil
    end

    -- Keep typo matching conservative so short trade-channel terms do not
    -- collide with unrelated words.
    if keywordToken:sub(1, 1) ~= messageToken:sub(1, 1) then
        return nil
    end

    return GetEditDistanceWithin(keywordToken, messageToken, maxDistance)
end

local function FuzzyTokensMatch(prepared, message)
    local keywordTokens = prepared and prepared.fuzzyTokens
    if type(keywordTokens) ~= "table" or #keywordTokens == 0 then
        return false
    end

    local messageTokens = BuildWordTokens(message)
    local keywordCount = #keywordTokens
    local messageCount = #messageTokens
    if messageCount < keywordCount then
        return false
    end

    local maxTotalDistance = keywordCount == 1 and GetFuzzyTokenLimit(keywordTokens[1]) or math.min(2, keywordCount)
    if maxTotalDistance <= 0 then
        return false
    end

    for startIndex = 1, messageCount - keywordCount + 1 do
        local totalDistance = 0
        local matched = true

        for keywordIndex = 1, keywordCount do
            local distance = GetFuzzyTokenDistance(keywordTokens[keywordIndex], messageTokens[startIndex + keywordIndex - 1])
            if not distance then
                matched = false
                break
            end

            totalDistance = totalDistance + distance
            if totalDistance > maxTotalDistance then
                matched = false
                break
            end
        end

        if matched and totalDistance > 0 then
            return true
        end
    end

    return false
end

local function PrepareKeywordMatcher(keywordText)
    local keyword = (keywordText or ""):lower()

    if keyword == "" then
        return nil
    end

    if keyword:find("%s") then
        return {
            keyword = keywordText,
            text = keyword,
            plain = true,
            fuzzyTokens = BuildWordTokens(keyword),
        }
    end

    return {
        keyword = keywordText,
        text = "%f[%w]" .. EscapePattern(keyword) .. "%f[%W]",
        plain = false,
        fuzzyTokens = BuildWordTokens(keyword),
    }
end

function COS_MarkKeywordCacheDirty()
    cacheDirty = true
end

local function BuildCompiledKeywordCache()
    compiledKeywordCache = {}
    cacheDirty = false

    local profile = COS_ProfileDB and COS_ProfileDB()
    if not profile then
        return
    end

    for _, keyword in ipairs(profile.keywords or {}) do
        local matcher = PrepareKeywordMatcher(keyword)
        if matcher then
            table.insert(compiledKeywordCache, matcher)
        end
    end
end

function COS_GetCompiledKeywordCache()
    if cacheDirty or not compiledKeywordCache then
        BuildCompiledKeywordCache()
    end

    return compiledKeywordCache or {}
end

local CRAFTING_BYPASS_TERMS = {
    "craft", "recraft", "commission", "patron", "spark", "enchant",
    "socket", "gem", "alchemy", "flask", "potion", "blacksmith",
    "leatherwork", "tailor", "inscript", "jewelcraft", "engineer",
    "lfc", "rank 5", "rank5", "ilvl",
}

local NON_CRAFTING_SPAM_PATTERNS = {
    "%f[%w]eu%s+gold%f[%W]",
    "%f[%w]us%s+gold%f[%W]",
    "%f[%w]na%s+gold%f[%W]",
    "%f[%w]oce?%s+gold%f[%W]",
    "gold%s+on%s+eu%f[%W]",
    "gold%s+on%s+us%f[%W]",
    "%f[%d]%d%d%s*-%s*%d%d%f[%D]",
    "%f[%d]%d%d%s+to%s+%d%d%f[%D]",
    "power%s*level",
    "lvl%s*boost",
    "level%s*boost",
    "%f[%w]carry%f[%W]",
    "%f[%w]boost%f[%W]",
    "%f[%w]pilot%f[%W]",
    "vip%s*run",
}

local function IsNonCraftingBoostOrRmtSpam(rawMessage, lowerMessage)
    if type(rawMessage) == "string" and (rawMessage:find("|Hitem:", 1, true) or rawMessage:find("|Hrecipe:", 1, true) or rawMessage:find("|Htrade:", 1, true) or rawMessage:find("|Henchant:", 1, true)) then
        return false
    end
    if lowerMessage:find("%f[%w][rq]5%f[%W]") then
        return false
    end
    for i = 1, #CRAFTING_BYPASS_TERMS do
        if lowerMessage:find(CRAFTING_BYPASS_TERMS[i], 1, true) then
            return false
        end
    end
    for i = 1, #NON_CRAFTING_SPAM_PATTERNS do
        if lowerMessage:find(NON_CRAFTING_SPAM_PATTERNS[i]) then
            return true
        end
    end
    return false
end

function COS_KeywordMatcherMatches(prepared, messageText)
    if not prepared or not prepared.text then
        return false
    end

    local message = (messageText or ""):lower()
    if message == "" then
        return false
    end

    local matched = message:find(prepared.text, 1, prepared.plain) ~= nil or FuzzyTokensMatch(prepared, message)
    if not matched then
        return false
    end

    return not IsNonCraftingBoostOrRmtSpam(messageText, message)
end
