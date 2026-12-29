-- BearMinimum OrderScout Analytics data helpers.
-- Kept lightweight: Analytics reads aggregated craftRequestStats.

local Trim = BM_Trim

local function CountMap(map)
    local count = 0
    if type(map) == "table" then
        for _ in pairs(map) do
            count = count + 1
        end
    end
    return count
end

local function RecordRecentCount(record, now, seconds)
    local lastSeen = tonumber(record and record.lastSeenTime) or 0
    if lastSeen <= 0 or lastSeen < (now - seconds) then
        return 0
    end
    return tonumber(record and record.count) or 0
end

local function BuildRow(key, record, rowType)
    record = type(record) == "table" and record or {}
    local itemName = Trim(record.itemName or record.recipeName or key)
    local professionName = Trim(record.professionName or key)
    local label = rowType == "profession" and professionName or itemName
    if label == "" then
        label = Trim(key)
    end

    local row = {
        key = key,
        type = rowType,
        displayName = label,
        itemName = itemName,
        itemLink = record.itemLink,
        itemID = record.itemID,
        recipeName = record.recipeName,
        recipeLink = record.recipeLink,
        recipeID = record.recipeID,
        professionName = professionName,
        professionKey = record.professionKey,
        count = tonumber(record.count) or 0,
        firstSeenTime = tonumber(record.firstSeenTime) or 0,
        lastSeenTime = tonumber(record.lastSeenTime) or 0,
        currentCharacterCount = tonumber(record.currentCharacterCount) or 0,
        altCrafterCount = tonumber(record.altCrafterCount or record.altCount) or 0,
        altCount = tonumber(record.altCount or record.altCrafterCount) or 0,
        knownCrafterCount = tonumber(record.knownCrafterCount) or 0,
        noKnownCrafterCount = tonumber(record.noKnownCrafterCount) or 0,
        unidentifiedCount = tonumber(record.unidentifiedRequestCount or record.unidentifiedCount) or 0,
        professionOnlyCount = tonumber(record.professionOnlyCount) or 0,
        lastCraftabilityBucket = record.lastCraftabilityBucket,
        focusReason = record.lastCraftabilityBucket,
    }

    return row
end

local function SortRows(rows)
    table.sort(rows, function(a, b)
        local ac = tonumber(a and a.count) or 0
        local bc = tonumber(b and b.count) or 0
        if ac ~= bc then
            return ac > bc
        end
        local at = tonumber(a and a.lastSeenTime) or 0
        local bt = tonumber(b and b.lastSeenTime) or 0
        if at ~= bt then
            return at > bt
        end
        return tostring(a and a.displayName or "") < tostring(b and b.displayName or "")
    end)
end

local function BuildRows(map, rowType, limit)
    local rows = {}
    for key, record in pairs(type(map) == "table" and map or {}) do
        rows[#rows + 1] = BuildRow(key, record, rowType)
    end
    SortRows(rows)

    limit = tonumber(limit) or #rows
    while #rows > limit do
        table.remove(rows)
    end
    for index, row in ipairs(rows) do
        row.rank = index
    end
    return rows
end

local function BuildSummary(stats, itemRows, professionRows)
    stats = type(stats) == "table" and stats or {}
    local now = time and time() or 0
    local recent24 = 0
    local recent7 = 0
    for _, record in pairs(type(stats.itemRequests) == "table" and stats.itemRequests or {}) do
        recent24 = recent24 + RecordRecentCount(record, now, 24 * 60 * 60)
        recent7 = recent7 + RecordRecentCount(record, now, 7 * 24 * 60 * 60)
    end

    local topItem = itemRows and itemRows[1]
    local topProfession = professionRows and professionRows[1]
    local topAction = "Collect more OrderScout data"
    if topItem and Trim(topItem.displayName) ~= "" then
        topAction = "Watch demand for " .. Trim(topItem.displayName)
    elseif topProfession and Trim(topProfession.displayName) ~= "" then
        topAction = "Watch demand for " .. Trim(topProfession.displayName)
    end

    return {
        dataStatus = (tonumber(stats.totalScans) or 0) > 0 and "Ready" or "Collecting signal",
        dataStatusDetail = "Using aggregated request stats.",
        topAction = topAction,
        focusRecommendation = topAction,
        totalScans = tonumber(stats.totalScans) or 0,
        trackedItemCount = CountMap(stats.itemRequests),
        trackedProfessionCount = CountMap(stats.professionRequests),
        currentCharacterCount = tonumber(stats.currentCharacterCount) or 0,
        altCrafterCount = tonumber(stats.altCount or stats.altCrafterCount) or 0,
        knownCrafterCount = tonumber(stats.knownCrafterCount) or 0,
        noKnownCrafterCount = tonumber(stats.noKnownCrafterCount) or 0,
        unidentifiedCount = tonumber(stats.unidentifiedRequestCount or stats.unidentifiedCount) or 0,
        professionOnlyCount = tonumber(stats.professionOnlyCount) or 0,
        recent24HourCount = recent24,
        recent7DayCount = recent7,
        firstScanTime = tonumber(stats.firstScanTime) or 0,
        lastScanTime = tonumber(stats.lastScanTime) or 0,
    }
end

function COS_GetCraftRequestAnalytics()
    return COS_GetCraftRequestStats and COS_GetCraftRequestStats() or {}
end

function COS_GetAnalyticsData(limit)
    local stats = COS_GetCraftRequestAnalytics()
    local itemRows = BuildRows(stats.itemRequests, "item", limit)
    local professionRows = BuildRows(stats.professionRequests, "profession", limit)
    local summary = BuildSummary(stats, itemRows, professionRows)

    return {
        generatedAt = time and time() or 0,
        summary = summary,
        sourceCounts = stats.sourceCounts,
        outcomeCounts = stats.outcomeCounts,
        itemRows = itemRows,
        professionRows = professionRows,
        recentItemRows = itemRows,
        actionPlanRows = {},
        opportunityRows = itemRows,
        professionOpportunityRows = professionRows,
        coverageGapRows = {},
        demandPulseRows = {},
    }
end

function COS_PrintAnalyticsData(limit)
    if not BearMinimum or not BearMinimum.Print then
        return
    end

    local analytics = COS_GetAnalyticsData(limit or 5) or {}
    local summary = type(analytics.summary) == "table" and analytics.summary or {}
    BearMinimum.Print("BearMinimum Analytics: " .. Trim(summary.dataStatus or "Collecting signal") .. " - " .. tostring(tonumber(summary.totalScans) or 0) .. " request scan(s).")

    local itemRows = type(analytics.itemRows) == "table" and analytics.itemRows or {}
    if #itemRows == 0 then
        BearMinimum.Print("Top requested items: no data yet.")
        return
    end

    local parts = {}
    for index, row in ipairs(itemRows) do
        if index > (tonumber(limit) or 5) then
            break
        end
        parts[#parts + 1] = tostring(index) .. ". " .. Trim(row.displayName) .. " (" .. tostring(tonumber(row.count) or 0) .. ")"
    end
    BearMinimum.Print("Top requested items: " .. table.concat(parts, " | "))
end
