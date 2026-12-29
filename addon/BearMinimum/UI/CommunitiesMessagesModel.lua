-- BearMinimum Messages durable model owner.
-- Owns Messages-only conversation de-duplication/history merging and friend grouping.
-- This file is intentionally independent from UI refresh ownership.

local SHELL_NAME = "BearMinimumCommunitiesFrame"

local BaseConversationList = COS_GetCustomerConversationList
local BaseCommunicationHistory = COS_GetCustomerCommunicationHistory
local BaseHistoryDisplayName = COS_GetHistoryListDisplayName
local BaseActionPlayerName = COS_GetCustomerActionPlayerName
local BaseFriendList = COS_GetFriendContactList
local BaseGroupLabel = COS_GetFriendContactGroupLabel

local activeFriendKey
local groupSnapshot = setmetatable({}, { __mode = "k" })
local guildLookup

local GROUP_RANK = {
    ["Joinable"] = 0,
    ["Favorites"] = 1,
    ["Guild Members"] = 2,
    ["Online Guild Members"] = 2,
    ["Online"] = 3,
    ["Online - Not in WoW"] = 3,
    ["Offline"] = 4,
}

local Trim = BM_Trim

local function CleanName(name)
    name = tostring(name or "")
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    name = name:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
    name = name:gsub("^%[", ""):gsub("%]$", "")
    return Trim(name)
end

local function IsMessagesActive()
    local shell = _G[SHELL_NAME]
    return shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages"
end

local function NormalizedRealm()
    local realm = GetNormalizedRealmName and GetNormalizedRealmName() or nil
    if not realm or realm == "" then realm = GetRealmName and GetRealmName() or "" end
    return Trim(realm):gsub("%s+", "")
end

local function CollapseDuplicatedRealm(name)
    name = CleanName(name)
    if name == "" then return "" end
    local toon, realm, repeated = name:match("^([^%-]+)%-([^%-]+)%-(.+)$")
    if toon and realm and repeated and repeated:lower() == realm:lower() then
        return toon .. "-" .. realm
    end
    return name
end

local function FullNameFromGUID(guid)
    guid = Trim(guid)
    if guid == "" or type(GetPlayerInfoByGUID) ~= "function" then return "" end
    local ok, _, _, _, _, _, name, realm = pcall(GetPlayerInfoByGUID, guid)
    if not ok then return "" end
    name = CleanName(name)
    realm = Trim(realm):gsub("%s+", "")
    if name == "" then return "" end
    if realm == "" then realm = NormalizedRealm() end
    return realm ~= "" and (name .. "-" .. realm) or name
end

local function ResolveActualConversationName(name, record)
    if type(record) == "table" then
        local byGuid = FullNameFromGUID(record.lastSenderGUID or record.senderGUID or record.guid)
        if byGuid ~= "" then return byGuid end
    end
    for _, candidate in ipairs({
        name,
        record and record.fullName,
        record and record.name,
        record and record.activeToon,
        record and record.bnetFullName,
    }) do
        candidate = CollapseDuplicatedRealm(candidate)
        if candidate ~= "" and candidate:find("-", 1, true) then return candidate end
    end
    local shortName = CollapseDuplicatedRealm(name)
    if shortName == "" and type(record) == "table" then
        shortName = CollapseDuplicatedRealm(record.name or record.activeToon)
    end
    if shortName == "" then return "" end
    local realm = NormalizedRealm()
    return realm ~= "" and (shortName .. "-" .. realm) or shortName
end

local function IsRealFriend(record)
    return type(record) == "table" and (record.source == "wow" or record.source == "bnet")
end

local function ResolveFriend(name, record)
    if type(COS_GetFriendContactRecordForCustomerRecord) == "function" then
        local ok, friend = pcall(COS_GetFriendContactRecordForCustomerRecord, record or name)
        if ok and IsRealFriend(friend) then return friend end
    end
    if type(COS_GetFriendContactRecordByName) == "function" then
        local ok, friend = pcall(COS_GetFriendContactRecordByName, name)
        if ok and IsRealFriend(friend) then return friend end
    end
    return nil
end

local function FriendKey(record)
    if not IsRealFriend(record) then return "" end
    if record.source == "bnet" then
        local accountID = tonumber(record.bnetAccountID or record.bnSenderID or record.accountID or record.accountId)
        if accountID then return "bnet:" .. tostring(accountID) end
    end
    local uniqueKey = CleanName(record.uniqueKey)
    if uniqueKey ~= "" then return tostring(record.source) .. ":" .. uniqueKey:lower() end
    local name = CleanName(record.name or record.activeToon or record.bnetDisplayName or record.displayName)
    return name ~= "" and (tostring(record.source) .. ":" .. name:lower()) or ""
end

function BearMinimum_MessagesModel_SetActiveFriend(name, suppliedRecord)
    local friend = IsRealFriend(suppliedRecord) and suppliedRecord or ResolveFriend(name, suppliedRecord)
    local key = FriendKey(friend)
    activeFriendKey = key ~= "" and key or nil
    return friend
end

local function CopyEvent(event, sourceName, order)
    local copy = {}
    for key, value in pairs(event or {}) do copy[key] = value end
    copy.BearMinimumFriendSourceName = sourceName
    copy.BearMinimumFriendMergeOrder = order
    return copy
end

local function BuildFriendHistory(friendKey)
    local merged, sequence = {}, 0
    if friendKey == "" or type(BaseConversationList) ~= "function" or type(BaseCommunicationHistory) ~= "function" then
        return merged
    end
    for _, sourceRecord in ipairs(BaseConversationList() or {}) do
        local sourceName = CleanName(sourceRecord and sourceRecord.name)
        local customerRecord = type(COS_GetCustomerRecord) == "function" and COS_GetCustomerRecord(sourceName) or sourceRecord
        local friend = ResolveFriend(sourceName, customerRecord)
        if friend and FriendKey(friend) == friendKey then
            local displayName = ResolveActualConversationName(sourceName, customerRecord)
            for _, event in ipairs(BaseCommunicationHistory(sourceName) or {}) do
                sequence = sequence + 1
                merged[#merged + 1] = CopyEvent(event, displayName ~= "" and displayName or sourceName, sequence)
            end
        end
    end
    table.sort(merged, function(a, b)
        local at, bt = tonumber(a and a.timestamp) or 0, tonumber(b and b.timestamp) or 0
        if at ~= bt then return at < bt end
        local ao, bo = tonumber(a and a.historyOrder) or 0, tonumber(b and b.historyOrder) or 0
        if ao ~= bo then return ao < bo end
        return (tonumber(a and a.BearMinimumFriendMergeOrder) or 0) < (tonumber(b and b.BearMinimumFriendMergeOrder) or 0)
    end)
    return merged
end

if type(BaseConversationList) == "function" then
    function COS_GetCustomerConversationList(...)
        local source = BaseConversationList(...)
        if not IsMessagesActive() then return source end
        local filtered = {}
        for _, sourceRecord in ipairs(source or {}) do
            local name = CleanName(sourceRecord and sourceRecord.name)
            local record = type(COS_GetCustomerRecord) == "function" and COS_GetCustomerRecord(name) or sourceRecord
            if not ResolveFriend(name, record) then filtered[#filtered + 1] = sourceRecord end
        end
        return filtered
    end
end

if type(BaseHistoryDisplayName) == "function" then
    function COS_GetHistoryListDisplayName(name, record, event)
        if IsMessagesActive() and event and event.type == "whisper_in" then
            local sourceName = CollapseDuplicatedRealm(event.BearMinimumFriendSourceName)
            if sourceName ~= "" then return sourceName end
        end
        if IsMessagesActive() and event == nil and not ResolveFriend(name, record) then
            local actualName = ResolveActualConversationName(name, record)
            if actualName ~= "" then return actualName end
        end
        return BaseHistoryDisplayName(name, record, event)
    end
end

if type(BaseActionPlayerName) == "function" then
    function COS_GetCustomerActionPlayerName(name, record, event)
        if IsMessagesActive() and event and event.type == "whisper_in" then
            local sourceName = CollapseDuplicatedRealm(event.BearMinimumFriendSourceName)
            if sourceName ~= "" then return sourceName end
        end
        return BaseActionPlayerName(name, record, event)
    end
end

if type(BaseCommunicationHistory) == "function" then
    function COS_GetCustomerCommunicationHistory(name)
        local shell = _G[SHELL_NAME]
        local activeName = shell and CleanName(shell.BearMinimumMessagesActiveCustomer) or ""
        local requestedName = CleanName(name)
        if IsMessagesActive() and activeFriendKey and activeName ~= "" and requestedName ~= ""
            and activeName:lower() == requestedName:lower() then
            return BuildFriendHistory(activeFriendKey)
        end
        return BaseCommunicationHistory(name)
    end
end

local function NormalizeShortName(name)
    return CleanName(name):gsub("%-.*$", ""):lower()
end

local function BuildGuildLookup()
    local lookup = {}
    if not (IsInGuild and IsInGuild()) then return lookup end
    if GuildRoster then pcall(GuildRoster)
    elseif C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
    local count = 0
    if GetNumGuildMembers then
        local ok, value = pcall(GetNumGuildMembers); count = ok and tonumber(value) or 0
    elseif C_GuildInfo and C_GuildInfo.GetNumGuildMembers then
        local ok, value = pcall(C_GuildInfo.GetNumGuildMembers); count = ok and tonumber(value) or 0
    end
    for index = 1, count do
        local name
        if GetGuildRosterInfo then
            local ok, value = pcall(GetGuildRosterInfo, index); if ok then name = value end
        elseif C_GuildInfo and C_GuildInfo.GetGuildRosterInfo then
            local ok, info = pcall(C_GuildInfo.GetGuildRosterInfo, index); if ok and type(info) == "table" then name = info.name end
        end
        local key = NormalizeShortName(name)
        if key ~= "" then lookup[key] = true end
    end
    return lookup
end

local function IsPlayingWoW(record)
    if not record or record.online ~= true then return false end
    if record.source == "wow" or record.source == "guild" then return true end
    return Trim(record.activeToon or record.bnetFullName or "") ~= ""
end

local function IsGuildMember(record)
    if not record then return false end
    if record.source == "guild" then return true end
    local lookup = guildLookup or BuildGuildLookup()
    guildLookup = lookup
    for _, name in ipairs({ record.activeToon, record.activeToonShort, record.name, record.displayName, record.bnetFullName }) do
        local key = NormalizeShortName(name)
        if key ~= "" and lookup[key] then return true end
    end
    return false
end

local function IsBNetFavorite(record)
    if not (record and record.source == "bnet") then return false end
    if record.BearMinimum160FavoriteState ~= nil then return record.BearMinimum160FavoriteState == true end
    if record.isFavorite ~= nil then return record.isFavorite == true end
    local accountID = tonumber(record.bnetAccountID or record.bnSenderID or record.bnetIDAccount or record.presenceID)
    if accountID and C_BattleNet and type(C_BattleNet.GetAccountInfoByID) == "function" then
        local ok, info = pcall(C_BattleNet.GetAccountInfoByID, accountID)
        if ok and type(info) == "table" and info.isFavorite ~= nil then return info.isFavorite == true end
    end
    return false
end

local function MessagesGroup(record)
    if not record or record.online ~= true then return "Offline" end
    if record.joinable == true then return "Joinable" end
    local inWoW = IsPlayingWoW(record)
    if inWoW and IsBNetFavorite(record) then return "Favorites" end
    if inWoW and IsGuildMember(record) then return "Guild Members" end
    return "Online"
end

local function SortName(record)
    return Trim(record and (record.sortName or record.displayName or record.activeToon or record.name or record.bnetDisplayName) or ""):lower()
end

if type(BaseFriendList) == "function" then
    function COS_GetFriendContactList(force)
        local source = BaseFriendList(force)
        if not IsMessagesActive() then return source end
        guildLookup = BuildGuildLookup()
        groupSnapshot = setmetatable({}, { __mode = "k" })
        local sorted = {}
        for _, record in ipairs(source or {}) do
            sorted[#sorted + 1] = record
            groupSnapshot[record] = MessagesGroup(record)
        end
        table.sort(sorted, function(a, b)
            local aLabel, bLabel = groupSnapshot[a] or "", groupSnapshot[b] or ""
            local aRank, bRank = GROUP_RANK[aLabel] or 99, GROUP_RANK[bLabel] or 99
            if aRank ~= bRank then return aRank < bRank end
            if aLabel ~= bLabel then return aLabel < bLabel end
            return SortName(a) < SortName(b)
        end)
        return sorted
    end
end

if type(BaseGroupLabel) == "function" then
    function COS_GetFriendContactGroupLabel(record)
        if IsMessagesActive() then
            local label = groupSnapshot[record]
            if label and label ~= "" then return label end
            return MessagesGroup(record)
        end
        return BaseGroupLabel(record)
    end
end

function COS_IsFriendContactName(name)
    if type(COS_GetFriendContactRecordByName) ~= "function" then return false end
    local record = COS_GetFriendContactRecordByName(name)
    return IsRealFriend(record)
end

_G.BearMinimumMessagesModelActive = true
