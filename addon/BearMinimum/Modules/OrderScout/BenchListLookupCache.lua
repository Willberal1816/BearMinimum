-- BearMinimum BenchList lookup cache.
-- Keeps the public COS_BenchListGetEntry API while avoiding repeated full-table
-- expiration and short-name scans during one LeadsWindow render frame.

local OriginalBenchListGetEntry = COS_BenchListGetEntry
if type(OriginalBenchListGetEntry) ~= "function" then
    return
end

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local snapshotFrameTime
local snapshotEntries
local exactEntries = {}
local shortEntries = {}

local function CleanName(name)
    name = Trim(name)
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:gsub("^%s*Battle%.net:%s*", ""):gsub("^%s*BNet:%s*", "")
    name = name:gsub("%s+%-", "-"):gsub("%-%s+", "-")
    return Trim(name)
end

local function NormalizeKey(name)
    name = CleanName(name)
    if name == "" then return "" end
    return name:lower()
end

local function ShortKey(name)
    name = CleanName(name)
    if name == "" then return "" end
    return (name:gsub("%-.*$", "")):lower()
end

local function EntryExpired(entry, now)
    if type(entry) ~= "table" then return true end
    local expiresAt = tonumber(entry.expiresAt) or 0
    return expiresAt > 0 and now >= expiresAt
end

local function CurrentFrameTime()
    if type(GetTime) == "function" then
        return GetTime()
    end
    return nil
end

local function RebuildSnapshot(entries, frameTime)
    exactEntries = {}
    shortEntries = {}

    local now = (type(time) == "function" and time()) or 0
    for entryKey, entry in pairs(entries) do
        if type(entry) == "table" and not EntryExpired(entry, now) then
            local exactKey = NormalizeKey(entryKey)
            if exactKey ~= "" then
                exactEntries[exactKey] = entry
            end

            local shortKey = ShortKey(entry.name or entryKey)
            if shortKey ~= "" and shortEntries[shortKey] == nil then
                -- BenchList's existing fallback returns the first pairs() match.
                shortEntries[shortKey] = entry
            end
        end
    end

    snapshotEntries = entries
    snapshotFrameTime = frameTime
end

local function GetSnapshotEntry(name)
    local db = BearMinimumDB.craft and BearMinimumDB.craft.BenchList
    local entries = type(db) == "table" and db.entries or nil
    if type(entries) ~= "table" then
        return nil, false
    end

    local frameTime = CurrentFrameTime()
    if snapshotEntries ~= entries or snapshotFrameTime ~= frameTime then
        RebuildSnapshot(entries, frameTime)
    end

    local exactKey = NormalizeKey(name)
    if exactKey ~= "" and exactEntries[exactKey] then
        return exactEntries[exactKey], true
    end

    local shortKey = ShortKey(name)
    if shortKey ~= "" then
        return shortEntries[shortKey], true
    end

    return nil, true
end

function COS_BenchListGetEntry(name)
    local entry, snapshotAvailable = GetSnapshotEntry(name)
    if snapshotAvailable then
        return entry
    end
    return OriginalBenchListGetEntry(name)
end
