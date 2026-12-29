-- BearMinimum OrderScout analytics scan storage and aggregate stats.
-- Keeps historical request-scan bookkeeping out of Database.lua.

local MAX_SCANNED_CRAFTS = 0
local SCANNED_CRAFT_ARCHIVE_PURGE_VERSION = 1

local scanSequence = 0

local Trim = BM_Trim

local function StripSimpleChatMarkup(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    return Trim(text)
end

local function NewScanID(timestamp)
    scanSequence = scanSequence + 1
    return "scan:" .. tostring(timestamp or 0) .. ":" .. tostring(scanSequence)
end

local function NormalizeAnalyticsKey(text)
    text = StripSimpleChatMarkup(text):lower():gsub("%s+", " ")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

function BearMinimum_OrderScout_NormalizeAnalyticsKey(text)
    return NormalizeAnalyticsKey(text)
end

local function ClampScannedCraftLimit(limit)
    limit = tonumber(limit) or MAX_SCANNED_CRAFTS
    if limit <= 0 then
        return 0
    end
    if limit > 10000 then
        return 10000
    end
    return math.floor(limit)
end

local function BuildScanSnapshot(scanData)
    scanData = type(scanData) == "table" and scanData or {}
    local analysis = scanData.craftAnalysis
    if type(analysis) ~= "table" and type(scanData.lead) == "table" then
        analysis = scanData.lead.craftAnalysis
    end
    if type(analysis) ~= "table" and COS_BuildCraftabilityLeadSnapshot then
        analysis = COS_BuildCraftabilityLeadSnapshot(scanData.message or (scanData.lead and scanData.lead.message) or "")
    end
    analysis = type(analysis) == "table" and analysis or {}

    local itemName = Trim(analysis.itemName or analysis.query or analysis.recipeName or scanData.itemName or "")
    local recipeName = Trim(analysis.recipeName or scanData.recipeName or "")
    local professionName = Trim(analysis.professionName or scanData.professionName or "")
    local crafterName = Trim(analysis.characterName or scanData.crafterName or "")
    local bestMatchType = Trim(analysis.bestMatchType or "")
    local hasKnownCrafter = analysis.hasMatches == true
    local currentCharacterCount = tonumber(analysis.currentCharacterCount) or 0
    local altCount = tonumber(analysis.altCount) or 0

    return {
        analysisStatus = analysis.status or "unknown",
        itemCandidateCount = tonumber(analysis.itemCandidateCount) or 0,
        itemName = itemName,
        itemLink = analysis.itemLink,
        itemID = analysis.itemID,
        recipeName = recipeName,
        recipeLink = analysis.recipeLink,
        recipeID = analysis.recipeID,
        professionName = professionName,
        professionKey = analysis.professionKey,
        crafterName = crafterName,
        characterKey = analysis.characterKey,
        bestMatchType = bestMatchType,
        hasKnownCrafter = hasKnownCrafter,
        currentCharacterCanCraft = currentCharacterCount > 0,
        altCanCraft = altCount > 0,
        knownCrafterCount = tonumber(analysis.crafterCount) or 0,
        currentCharacterCount = currentCharacterCount,
        altCount = altCount,
        itemMatches = tonumber(analysis.itemMatches) or 0,
        recipeNameMatches = tonumber(analysis.recipeNameMatches) or 0,
        craftable = analysis.craftable ~= false,
        learned = analysis.learned ~= false,
        learnedKnown = analysis.learnedKnown == true,
        matchedByRecipeName = analysis.matchedByRecipeName == true,
    }
end

local function IncrementCounter(container, key, amount)
    key = Trim(key)
    if key == "" then
        key = "unknown"
    end
    container[key] = (tonumber(container[key]) or 0) + (tonumber(amount) or 1)
end

local function GetScanRequestKind(scan)
    if type(scan) ~= "table" then
        return "unidentified"
    end

    if Trim(scan.itemName) ~= "" or Trim(scan.recipeName) ~= "" or tonumber(scan.itemID) or tonumber(scan.recipeID) then
        return "item"
    end

    if Trim(scan.professionName) ~= "" or Trim(scan.professionKey) ~= "" then
        return "profession"
    end

    return "unidentified"
end

local function GetScanCraftabilityBucket(scan)
    if type(scan) ~= "table" then
        return "unidentified"
    end

    if scan.currentCharacterCanCraft == true then
        return "current_character"
    end

    if scan.altCanCraft == true then
        return "alt_crafter"
    end

    if scan.hasKnownCrafter == true then
        return "known_crafter"
    end

    if (tonumber(scan.itemCandidateCount) or 0) > 0 then
        return "no_known_crafter"
    end

    if GetScanRequestKind(scan) == "profession" then
        return "profession_only"
    end

    return "unidentified"
end

local function EnsureAnalyticsBuckets(record)
    record.craftabilityBucketCounts = record.craftabilityBucketCounts or {}
    record.outcomeCounts = record.outcomeCounts or {}
    return record.craftabilityBucketCounts, record.outcomeCounts
end

local function AddAnalyticsBucketCounts(record, scan)
    local craftabilityBucketCounts, outcomeCounts = EnsureAnalyticsBuckets(record)
    IncrementCounter(craftabilityBucketCounts, scan.craftabilityBucket, 1)
    IncrementCounter(outcomeCounts, scan.outcome or "scanned", 1)
end

local function AddAnalyticsCraftabilityTotals(record, scan)
    if scan.hasKnownCrafter then
        record.knownCrafterCount = (tonumber(record.knownCrafterCount) or 0) + 1
    elseif (tonumber(scan.itemCandidateCount) or 0) > 0 then
        record.noKnownCrafterCount = (tonumber(record.noKnownCrafterCount) or 0) + 1
    else
        record.unidentifiedRequestCount = (tonumber(record.unidentifiedRequestCount) or 0) + 1
    end

    if scan.currentCharacterCanCraft then
        record.currentCharacterCount = (tonumber(record.currentCharacterCount) or 0) + 1
    elseif scan.altCanCraft then
        record.altCount = (tonumber(record.altCount) or 0) + 1
    end
end

local function UpdateCraftRequestStats(profile, scan)
    profile.craftRequestStats = profile.craftRequestStats or {}
    local stats = profile.craftRequestStats
    local now = tonumber(scan.time) or (time and time() or 0)

    stats.totalScans = (tonumber(stats.totalScans) or 0) + 1
    stats.firstScanTime = tonumber(stats.firstScanTime) or now
    stats.lastScanTime = now
    scan.requestKind = scan.requestKind or GetScanRequestKind(scan)
    scan.craftabilityBucket = scan.craftabilityBucket or GetScanCraftabilityBucket(scan)

    stats.sourceCounts = stats.sourceCounts or {}
    stats.requestKindCounts = stats.requestKindCounts or {}
    EnsureAnalyticsBuckets(stats)
    IncrementCounter(stats.sourceCounts, scan.source or scan.channel or "unknown", 1)
    IncrementCounter(stats.requestKindCounts, scan.requestKind, 1)
    AddAnalyticsBucketCounts(stats, scan)
    AddAnalyticsCraftabilityTotals(stats, scan)

    stats.itemRequests = stats.itemRequests or {}
    local itemKey = NormalizeAnalyticsKey(scan.itemName ~= "" and scan.itemName or scan.recipeName)
    if itemKey == "" then
        itemKey = "unidentified craft request"
    end
    local itemStats = stats.itemRequests[itemKey] or {
        itemName = scan.itemName ~= "" and scan.itemName or scan.recipeName,
        firstSeenTime = now,
        count = 0,
    }
    itemStats.count = (tonumber(itemStats.count) or 0) + 1
    itemStats.lastSeenTime = now
    itemStats.itemName = scan.itemName ~= "" and scan.itemName or itemStats.itemName or scan.recipeName
    itemStats.itemLink = scan.itemLink or itemStats.itemLink
    itemStats.itemID = scan.itemID or itemStats.itemID
    itemStats.recipeName = scan.recipeName ~= "" and scan.recipeName or itemStats.recipeName
    itemStats.recipeLink = scan.recipeLink or itemStats.recipeLink
    itemStats.recipeID = scan.recipeID or itemStats.recipeID
    itemStats.professionName = scan.professionName ~= "" and scan.professionName or itemStats.professionName
    itemStats.professionKey = scan.professionKey or itemStats.professionKey
    itemStats.lastOutcome = scan.outcome
    itemStats.lastSource = scan.source
    itemStats.requestKind = scan.requestKind
    itemStats.lastCraftabilityBucket = scan.craftabilityBucket
    AddAnalyticsBucketCounts(itemStats, scan)
    AddAnalyticsCraftabilityTotals(itemStats, scan)
    if scan.outcome and tostring(scan.outcome):find("suppressed", 1, true) then
        itemStats.suppressedCount = (tonumber(itemStats.suppressedCount) or 0) + 1
    else
        itemStats.leadCount = (tonumber(itemStats.leadCount) or 0) + 1
    end
    stats.itemRequests[itemKey] = itemStats

    local professionKey = NormalizeAnalyticsKey(scan.professionName)
    if professionKey ~= "" then
        stats.professionRequests = stats.professionRequests or {}
        local professionStats = stats.professionRequests[professionKey] or {
            professionName = scan.professionName,
            firstSeenTime = now,
            count = 0,
        }
        professionStats.count = (tonumber(professionStats.count) or 0) + 1
        professionStats.lastSeenTime = now
        professionStats.lastItemName = scan.itemName
        professionStats.lastItemLink = scan.itemLink
        professionStats.lastCraftabilityBucket = scan.craftabilityBucket
        AddAnalyticsBucketCounts(professionStats, scan)
        AddAnalyticsCraftabilityTotals(professionStats, scan)
        stats.professionRequests[professionKey] = professionStats
    end
end

function COS_RecordScannedCraft(scanData)
    scanData = type(scanData) == "table" and scanData or {}
    local profile = COS_ProfileDB()
    profile.scannedCrafts = profile.scannedCrafts or {}
    profile.maxScannedCrafts = ClampScannedCraftLimit(profile.maxScannedCrafts)

    local lead = type(scanData.lead) == "table" and scanData.lead or nil
    local now = tonumber(scanData.time) or tonumber(lead and lead.time) or (time and time() or 0)
    local snapshot = BuildScanSnapshot(scanData)

    local scan = {
        id = scanData.id or NewScanID(now),
        time = now,
        event = scanData.event or (lead and lead.event),
        source = scanData.source or (lead and lead.privateWhisperAutoReply and "private_whisper" or "watched_channel"),
        channel = scanData.channel or (lead and lead.channel),
        sender = scanData.sender or (lead and lead.sender) or "",
        senderGUID = scanData.senderGUID or (lead and lead.senderGUID),
        senderClass = scanData.senderClass or (lead and lead.senderClass),
        chatLineID = scanData.chatLineID or (lead and lead.chatLineID),
        keyword = scanData.keyword or (lead and lead.keyword) or "",
        message = scanData.message or (lead and lead.message) or "",
        conversationType = scanData.conversationType or (lead and lead.conversationType),
        replyTransport = scanData.replyTransport or (lead and lead.replyTransport),
        bnSenderID = scanData.bnSenderID or (lead and lead.bnSenderID),
        previousCustomer = scanData.previousCustomer ~= nil and (scanData.previousCustomer and true or false) or (lead and lead.previousCustomer == true),
        outcome = scanData.outcome or "scanned",
        suppressionReason = scanData.suppressionReason,
        leadID = scanData.leadID or (lead and lead.id),
        analysisStatus = snapshot.analysisStatus,
        itemCandidateCount = snapshot.itemCandidateCount,
        itemName = snapshot.itemName,
        itemLink = snapshot.itemLink,
        itemID = snapshot.itemID,
        recipeName = snapshot.recipeName,
        recipeLink = snapshot.recipeLink,
        recipeID = snapshot.recipeID,
        professionName = snapshot.professionName,
        professionKey = snapshot.professionKey,
        crafterName = snapshot.crafterName,
        characterKey = snapshot.characterKey,
        bestMatchType = snapshot.bestMatchType,
        hasKnownCrafter = snapshot.hasKnownCrafter,
        currentCharacterCanCraft = snapshot.currentCharacterCanCraft,
        altCanCraft = snapshot.altCanCraft,
        knownCrafterCount = snapshot.knownCrafterCount,
        currentCharacterCount = snapshot.currentCharacterCount,
        altCount = snapshot.altCount,
        itemMatches = snapshot.itemMatches,
        recipeNameMatches = snapshot.recipeNameMatches,
        craftable = snapshot.craftable,
        learned = snapshot.learned,
        learnedKnown = snapshot.learnedKnown,
        matchedByRecipeName = snapshot.matchedByRecipeName,
    }
    scan.requestKind = GetScanRequestKind(scan)
    scan.craftabilityBucket = GetScanCraftabilityBucket(scan)

    if profile.keepScannedCraftArchive == true and profile.maxScannedCrafts > 0 then
        table.insert(profile.scannedCrafts, 1, scan)
        while #profile.scannedCrafts > profile.maxScannedCrafts do
            table.remove(profile.scannedCrafts)
        end
    end

    UpdateCraftRequestStats(profile, scan)
    return scan
end


function BearMinimum_OrderScout_RebuildCraftRequestStats(profile)
    if type(profile) ~= "table" then
        return
    end

    profile.craftRequestStats = {}
    local scans = type(profile.scannedCrafts) == "table" and profile.scannedCrafts or {}

    -- Rebuild oldest-to-newest so first/last timestamps stay correct.
    for index = #scans, 1, -1 do
        local scan = scans[index]
        if type(scan) == "table" then
            scan.requestKind = GetScanRequestKind(scan)
            scan.craftabilityBucket = GetScanCraftabilityBucket(scan)
            UpdateCraftRequestStats(profile, scan)
        end
    end
end

function BearMinimum_OrderScout_PruneCraftScanArchive(profile)
    if type(profile) ~= "table" then
        return
    end
    if tonumber(profile.scannedCraftArchivePurgeVersion) == SCANNED_CRAFT_ARCHIVE_PURGE_VERSION then
        return
    end

    local scans = type(profile.scannedCrafts) == "table" and profile.scannedCrafts or {}
    local stats = type(profile.craftRequestStats) == "table" and profile.craftRequestStats or nil
    if #scans > 0 and (not stats or (tonumber(stats.totalScans) or 0) <= 0) then
        BearMinimum_OrderScout_RebuildCraftRequestStats(profile)
    end

    profile.scannedCrafts = {}
    profile.maxScannedCrafts = 0
    profile.scannedCraftArchivePurgeVersion = SCANNED_CRAFT_ARCHIVE_PURGE_VERSION
end

function COS_GetScannedCraftList()
    local profile = COS_ProfileDB()
    profile.scannedCrafts = profile.scannedCrafts or {}

    local list = {}
    for _, scan in ipairs(profile.scannedCrafts) do
        if type(scan) == "table" then
            table.insert(list, scan)
        end
    end

    table.sort(list, function(a, b)
        return (tonumber(a.time) or 0) > (tonumber(b.time) or 0)
    end)

    return list
end

function COS_GetCraftRequestStats()
    local profile = COS_ProfileDB()
    profile.craftRequestStats = profile.craftRequestStats or {}
    return profile.craftRequestStats
end

