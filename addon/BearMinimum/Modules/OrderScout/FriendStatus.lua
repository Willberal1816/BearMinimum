-- OrderScout friend/social detection helpers.
-- Split out of CraftResolver to keep the main resolver below Lua local limits.

local Trim = BearMinimum.Trim
local StripOutgoingChatEscapes = COS_StripOutgoingChatEscapes

local FRIEND_ROSTER_REFRESH_INTERVAL_SECONDS = 5
local lastFriendRosterRefreshAt = 0
local cachedPlayerRealmToken

local function StripRealmFromPlayerName(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    return Trim((name:gsub("%-.*$", "")))
end

local function NormalizeRealmToken(realm)
    realm = Trim(realm)
    realm = realm:gsub("%s+", "")
    realm = realm:gsub("'", "")
    return realm:lower()
end

local function GetPlayerRealmToken()
    if cachedPlayerRealmToken ~= nil then
        return cachedPlayerRealmToken
    end

    local realm = ""
    if type(GetNormalizedRealmName) == "function" then
        local ok, value = pcall(GetNormalizedRealmName)
        realm = ok and Trim(value) or ""
    end
    if realm == "" and type(GetRealmName) == "function" then
        local ok, value = pcall(GetRealmName)
        realm = ok and Trim(value) or ""
    end

    cachedPlayerRealmToken = NormalizeRealmToken(realm)
    return cachedPlayerRealmToken
end

local function NormalizeCharacterFriendName(name)
    name = StripOutgoingChatEscapes(name)
    name = name:gsub("^%s*Battle%.net:%s*", "")
    name = name:gsub("^%s*BNet:%s*", "")
    name = Trim(name)
    if name == "" or name:lower() == "battle.net friend" then
        return "", "", false, ""
    end

    local realm = Trim(name:match("%-(.+)$") or "")
    return name:lower(), StripRealmFromPlayerName(name):lower(), name:find("-", 1, true) ~= nil, NormalizeRealmToken(realm)
end

local function RequestFriendRosterRefresh()
    local now = GetTime and GetTime() or 0
    if now > 0 and lastFriendRosterRefreshAt > 0 and (now - lastFriendRosterRefreshAt) < FRIEND_ROSTER_REFRESH_INTERVAL_SECONDS then
        return
    end

    lastFriendRosterRefreshAt = now

    if C_FriendList and type(C_FriendList.ShowFriends) == "function" then
        pcall(C_FriendList.ShowFriends)
    elseif type(ShowFriends) == "function" then
        pcall(ShowFriends)
    end
end

local function FriendInfoName(info)
    if type(info) == "table" then
        return Trim(info.name or info.accountName or info.characterName)
    end

    return Trim(info)
end

local function FriendInfoGUID(info)
    if type(info) ~= "table" then
        return Trim(info)
    end

    local direct = Trim(info.guid or info.GUID or info.playerGUID or info.playerGuid)
    if direct ~= "" then
        return direct
    end

    local gameAccountGUID = FriendInfoGUID(info.gameAccountInfo)
    if gameAccountGUID ~= "" then
        return gameAccountGUID
    end

    local characterGUID = FriendInfoGUID(info.characterInfo)
    if characterGUID ~= "" then
        return characterGUID
    end

    return ""
end

local function CharacterFriendNamesMatch(wantedFull, wantedShort, wantedHasRealm, wantedRealm, friendFull, friendShort, friendHasRealm, friendRealm)
    if friendFull == "" then
        return false
    end
    if friendFull == wantedFull then
        return true
    end

    if friendShort == "" or friendShort ~= wantedShort then
        return false
    end

    if wantedHasRealm and friendHasRealm then
        return wantedRealm ~= "" and wantedRealm == friendRealm
    end

    if wantedHasRealm or friendHasRealm then
        local playerRealm = GetPlayerRealmToken()
        if wantedHasRealm then
            return wantedRealm ~= "" and wantedRealm == playerRealm
        end
        return friendRealm ~= "" and friendRealm == playerRealm
    end

    return true
end

local function ExtractGUIDFromFriendInfoResults(...)
    for index = 1, select("#", ...) do
        local value = select(index, ...)
        if type(value) == "string" and value:find("^Player%-") then
            return value
        end
    end

    return ""
end

local function ResultsContainNumber(target, ...)
    target = tonumber(target)
    if not target then
        return false
    end

    for index = 1, select("#", ...) do
        if tonumber(select(index, ...)) == target then
            return true
        end
    end

    return false
end

local function IsCharacterFriendByName(name, senderGUID)
    local wantedFull, wantedShort, wantedHasRealm, wantedRealm = NormalizeCharacterFriendName(name)
    if wantedFull == "" then
        return false
    end

    local wantedGUID = Trim(senderGUID)
    local hasWantedGUID = wantedGUID ~= ""

    -- Use only the actual friend roster for this check. The direct IsFriend APIs can
    -- return true in broader social contexts on some clients, which caused the
    -- Friend Thank You template to be selected for non-friends. When the chat event
    -- gives us a player GUID, require an exact friend-roster GUID match.
    RequestFriendRosterRefresh()

    if C_FriendList and type(C_FriendList.GetNumFriends) == "function" and type(C_FriendList.GetFriendInfoByIndex) == "function" then
        local okCount, numFriends = pcall(C_FriendList.GetNumFriends)
        numFriends = okCount and tonumber(numFriends) or 0
        for index = 1, numFriends do
            local okInfo, info = pcall(C_FriendList.GetFriendInfoByIndex, index)
            if okInfo then
                if hasWantedGUID then
                    if FriendInfoGUID(info) == wantedGUID then
                        return true
                    end
                else
                    local friendFull, friendShort, friendHasRealm, friendRealm = NormalizeCharacterFriendName(FriendInfoName(info))
                    if CharacterFriendNamesMatch(wantedFull, wantedShort, wantedHasRealm, wantedRealm, friendFull, friendShort, friendHasRealm, friendRealm) then
                        return true
                    end
                end
            end
        end
    end

    if type(GetNumFriends) == "function" and type(GetFriendInfo) == "function" then
        local okCount, numFriends = pcall(GetNumFriends)
        numFriends = okCount and tonumber(numFriends) or 0
        for index = 1, numFriends do
            local okInfo, name, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12 = pcall(GetFriendInfo, index)
            if okInfo then
                if hasWantedGUID then
                    if ExtractGUIDFromFriendInfoResults(name, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12) == wantedGUID then
                        return true
                    end
                else
                    local friendFull, friendShort, friendHasRealm, friendRealm = NormalizeCharacterFriendName(name or "")
                    if CharacterFriendNamesMatch(wantedFull, wantedShort, wantedHasRealm, wantedRealm, friendFull, friendShort, friendHasRealm, friendRealm) then
                        return true
                    end
                end
            end
        end
    end

    return false
end

local function ExtractBNetAccountID(info)
    if type(info) ~= "table" then
        return nil
    end

    local direct = tonumber(info.bnetAccountID or info.accountID or info.accountId or info.presenceID or info.presenceId)
    if direct then
        return direct
    end

    local accountInfoID = ExtractBNetAccountID(info.accountInfo)
    if accountInfoID then
        return accountInfoID
    end

    local battleNetAccountInfoID = ExtractBNetAccountID(info.battleNetAccountInfo)
    if battleNetAccountInfoID then
        return battleNetAccountInfoID
    end

    local bnetAccountInfoID = ExtractBNetAccountID(info.bnetAccountInfo)
    if bnetAccountInfoID then
        return bnetAccountInfoID
    end

    return nil
end

local function GetBNetFriendCount()
    if C_BattleNet and type(C_BattleNet.GetNumFriends) == "function" then
        local ok, count = pcall(C_BattleNet.GetNumFriends)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end

    if type(BNGetNumFriends) == "function" then
        local ok, count = pcall(BNGetNumFriends)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end

    return 0
end

local function IsBNetFriendByAccountID(accountID)
    accountID = tonumber(accountID)
    if not accountID then
        return false
    end

    if type(BNGetFriendIndex) == "function" then
        local ok, index = pcall(BNGetFriendIndex, accountID)
        if ok and tonumber(index) and tonumber(index) > 0 then
            return true
        end
    end

    -- Do not use BNGetFriendInfoByID as a friend test here; depending on the
    -- client and account relationship, it may return information for a recent
    -- Battle.net chat participant. Only indexed Battle.net friends count.

    local friendCount = GetBNetFriendCount()
    if friendCount <= 0 then
        return false
    end

    for index = 1, friendCount do
        if C_BattleNet and type(C_BattleNet.GetFriendAccountInfo) == "function" then
            local ok, info = pcall(C_BattleNet.GetFriendAccountInfo, index)
            local friendID = ok and ExtractBNetAccountID(info) or nil
            if friendID and friendID == accountID then
                return true
            end
        end

        if type(BNGetFriendInfo) == "function" then
            local okInfo, value2, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12 = pcall(BNGetFriendInfo, index)
            if okInfo and ResultsContainNumber(accountID, value2, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12) then
                return true
            end
        end
    end

    return false
end

local function NormalizeBNetNameAliases(value)
    value = StripOutgoingChatEscapes(value)
    value = value:gsub("^%s*Battle%.net:%s*", "")
    value = value:gsub("^%s*BNet:%s*", "")
    value = Trim(value)
    if value == "" then
        return "", ""
    end

    local lowered = value:lower()
    local withoutTag = Trim((value:gsub("#%d+$", "")))
    if withoutTag ~= "" then
        withoutTag = withoutTag:lower()
    end

    return lowered, withoutTag
end

local function BNetNameValueMatchesWanted(value, wantedLowered, wantedWithoutTag)
    local lowered, withoutTag = NormalizeBNetNameAliases(value)
    if lowered == "" then
        return false
    end

    if lowered == wantedLowered or (wantedWithoutTag ~= "" and lowered == wantedWithoutTag) then
        return true
    end

    return withoutTag ~= ""
        and (withoutTag == wantedLowered or (wantedWithoutTag ~= "" and withoutTag == wantedWithoutTag))
end

local function ResultsContainBNetNameAlias(wantedLowered, wantedWithoutTag, ...)
    for index = 1, select("#", ...) do
        local value = select(index, ...)
        if type(value) == "string" and BNetNameValueMatchesWanted(value, wantedLowered, wantedWithoutTag) then
            return true
        end
    end

    return false
end

local function BNetInfoMatchesAliases(info, wantedLowered, wantedWithoutTag)
    if type(info) ~= "table" then
        return false
    end

    return BNetNameValueMatchesWanted(info.accountName, wantedLowered, wantedWithoutTag)
        or BNetNameValueMatchesWanted(info.battleTag, wantedLowered, wantedWithoutTag)
end

local function IsBNetFriendByDisplayName(name)
    local wantedLowered, wantedWithoutTag = NormalizeBNetNameAliases(name)
    if wantedLowered == "" then
        return false
    end
    if wantedLowered == "battle.net friend" or wantedWithoutTag == "battle.net friend" then
        return false
    end

    local friendCount = GetBNetFriendCount()
    if friendCount <= 0 then
        return false
    end

    for index = 1, friendCount do
        if C_BattleNet and type(C_BattleNet.GetFriendAccountInfo) == "function" then
            local ok, info = pcall(C_BattleNet.GetFriendAccountInfo, index)
            if ok and BNetInfoMatchesAliases(info, wantedLowered, wantedWithoutTag) then
                return true
            end
        end

        if type(BNGetFriendInfo) == "function" then
            local okInfo, value2, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12 = pcall(BNGetFriendInfo, index)
            if okInfo and ResultsContainBNetNameAlias(wantedLowered, wantedWithoutTag, value2, value3, value4, value5, value6, value7, value8, value9, value10, value11, value12) then
                return true
            end
        end
    end

    return false
end

local function IsLeadBNetCustomerFriend(lead, record)
    if type(lead) ~= "table" and type(record) ~= "table" then
        return false
    end

    local bnetAccountID = tonumber((lead and lead.bnSenderID) or (record and record.bnSenderID))
    if bnetAccountID and IsBNetFriendByAccountID(bnetAccountID) then
        return true
    end

    local leadDisplayName = lead and (lead.bnetDisplayName or lead.sender) or nil
    if IsBNetFriendByDisplayName(leadDisplayName) then
        return true
    end

    local recordDisplayName = record and (record.bnetDisplayName or record.name) or nil
    if recordDisplayName == leadDisplayName then
        return false
    end

    return IsBNetFriendByDisplayName(recordDisplayName)
end

local function IsLeadCustomerFriend(lead)
    if type(lead) ~= "table" then
        return false
    end

    local record = nil
    if COS_FindCustomerByName then
        record = COS_FindCustomerByName(lead.sender)
    end
    if type(record) ~= "table" and tonumber(lead.bnSenderID) and COS_FindCustomerByBNetAccountID then
        record = COS_FindCustomerByBNetAccountID(lead.bnSenderID)
    end

    if Trim(lead.replyTransport) == "bnet" or Trim(lead.conversationType) == "bnet" or tonumber(lead.bnSenderID) then
        return IsLeadBNetCustomerFriend(lead, record)
    end

    if IsCharacterFriendByName(lead.sender, lead.senderGUID) then
        return true
    end

    if type(record) == "table" then
        if IsCharacterFriendByName(record.name, record.lastSenderGUID) or IsCharacterFriendByName(record.bnetFullName, record.lastSenderGUID) then
            return true
        end
        if tonumber(record.bnSenderID) or Trim(record.replyTransport) == "bnet" or Trim(record.conversationType) == "bnet" then
            return IsLeadBNetCustomerFriend(lead, record)
        end
    end

    return false
end


COS_IsLeadCustomerFriend = IsLeadCustomerFriend
