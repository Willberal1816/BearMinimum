-- BearMinimum OrderScout friend contact helpers.
-- Reads Blizzard's WoW/Battle.net friend roster for the Chat workspace Friends lane.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local friendCache = {
    revision = 0,
    builtAt = 0,
    records = nil,
    byKey = nil,
}

-- The Blizzard roster event owner invalidates this cache. Keeping valid
-- records until an event or explicit mutation avoids rebuilding the complete
-- WoW/Battle.net/guild roster during every minimap route.
local lastRosterRequestAt = 0
local ROSTER_REQUEST_THROTTLE_SECONDS = 5

local friendRequestCache = {
    revision = 0,
    builtAt = 0,
    records = nil,
}
local FRIEND_REQUEST_CACHE_SECONDS = 2

local function NormalizeKey(value)
    return Trim(value):lower()
end


local CONTACT_BADGE_DEFS = {
    { key = "Favorite", label = "Favorites" },
    { key = "Mythic+", label = "Mythic+" },
    { key = "Raid", label = "Raid" },
    { key = "Customer", label = "Customers" },
}

local FRIEND_GROUP_SORT_RANKS = {
    ["Joinable"] = 0,
    ["Favorites"] = 1,
    ["Online Guild Members"] = 2,
    ["Mythic+"] = 3,
    ["Raid"] = 4,
    ["Customers"] = 5,
    ["Online"] = 6,
    ["Online - Not in WoW"] = 7,
    ["Offline"] = 8,
}

local DEFAULT_COLLAPSED_FRIEND_GROUPS = {
    ["Online"] = true,
    ["Online - Not in WoW"] = true,
    ["Offline"] = true,
}

local friendGroupSessionCollapsed = {}

local CONTACT_ROLE_DEFS = {
    { key = "TANK", label = "Tank", icon = "|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:14:14:0:0:64:64:0:19:22:41|t" },
    { key = "HEALER", label = "Healer", icon = "|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:14:14:0:0:64:64:20:39:1:20|t" },
    { key = "DAMAGER", label = "DPS", icon = "|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:14:14:0:0:64:64:20:39:22:41|t" },
}

local contactBadgeRevision = 0
local friendGroupCollapseRevision = 0

local function NormalizeBadgeKey(value)
    value = Trim(value)
    local lowered = value:lower()
    for _, def in ipairs(CONTACT_BADGE_DEFS) do
        if lowered == def.key:lower() or lowered == def.label:lower() then
            return def.key
        end
    end
    return ""
end

local function GetBadgeStorageKey(subject)
    if type(subject) == "table" then
        local uniqueKey = Trim(subject.uniqueKey)
        if uniqueKey ~= "" then
            return uniqueKey:lower()
        end
        subject = subject.name or subject.displayName or subject.activeToon or subject.bnetDisplayName
    end
    return NormalizeKey(subject)
end

local function GetBadgeStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if not profile then
        return nil
    end
    profile.contactBadges = profile.contactBadges or {}
    return profile.contactBadges
end

local function GetBadgeMap(subject)
    local store = GetBadgeStore()
    local key = GetBadgeStorageKey(subject)
    if not store or key == "" then
        return nil, key, store
    end
    local map = store[key]
    if type(map) ~= "table" then
        return nil, key, store
    end
    return map, key, store
end

local function CompactBadgeMap(map)
    if type(map) ~= "table" then
        return nil
    end
    for _, enabled in pairs(map) do
        if enabled then
            return map
        end
    end
    return nil
end

local function GetBadgeImportStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if not profile then
        return nil
    end
    profile.contactBadgeNoteImports = profile.contactBadgeNoteImports or {}
    return profile.contactBadgeNoteImports
end

local contactDisplayNameRevision = 0

local function GetDisplayNameOverrideStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if not profile then
        return nil
    end
    profile.contactDisplayNameOverrides = profile.contactDisplayNameOverrides or {}
    return profile.contactDisplayNameOverrides
end

function COS_GetContactDisplayNameRevision()
    return contactDisplayNameRevision
end

function COS_GetContactDisplayNameOverride(subject)
    local store = GetDisplayNameOverrideStore()
    local key = GetBadgeStorageKey(subject)
    if not store or key == "" then
        return ""
    end
    return Trim(store[key] or "")
end

function COS_SetContactDisplayNameOverride(subject, displayName)
    local store = GetDisplayNameOverrideStore()
    local key = GetBadgeStorageKey(subject)
    if not store or key == "" then
        return false
    end

    displayName = Trim(displayName)
    local current = Trim(store[key] or "")
    if current == displayName then
        return true
    end

    store[key] = displayName ~= "" and displayName or nil
    contactDisplayNameRevision = contactDisplayNameRevision + 1
    if COS_InvalidateFriendContactList then
        COS_InvalidateFriendContactList()
    end
    return true
end

local function GetBadgeKeysFromNote(noteText)
    noteText = Trim(noteText)
    local keys, seen = {}, {}
    if noteText == "" then
        return keys
    end

    local function addKey(value)
        local key = NormalizeBadgeKey(value)
        if key ~= "" and not seen[key] then
            keys[#keys + 1] = key
            seen[key] = true
        end
    end

    addKey(noteText)
    for fragment in noteText:gmatch("[^,;/|]+") do
        addKey(fragment)
    end

    local lowered = noteText:lower()
    for _, def in ipairs(CONTACT_BADGE_DEFS) do
        if not seen[def.key] then
            local keyText = tostring(def.key or ""):lower()
            local labelText = tostring(def.label or ""):lower()
            if (keyText ~= "" and lowered:find(keyText, 1, true)) or (labelText ~= "" and lowered:find(labelText, 1, true)) then
                addKey(def.key)
            end
        end
    end

    return keys
end

local function GetFriendRecordForBadgeSubject(subject)
    if type(subject) == "table" and (subject.source == "wow" or subject.source == "bnet") then
        return subject
    end
    if COS_GetFriendContactRecordByName then
        return COS_GetFriendContactRecordByName(subject)
    end
    return nil
end

local function GetBadgeNoteText(subject)
    local labels = COS_GetContactBadgeList and COS_GetContactBadgeList(subject) or {}
    if #labels == 0 then
        return ""
    end
    return table.concat(labels, ", ")
end

local function SetWoWFriendNote(record, noteText)
    local fullName = Trim(record and record.name or "")
    local shortName = Trim((fullName:gsub("%-.*$", "")))
    local targets = { fullName, shortName }

    if C_FriendList and type(C_FriendList.SetFriendNotes) == "function" then
        for _, target in ipairs(targets) do
            if target ~= "" then
                local ok = pcall(C_FriendList.SetFriendNotes, target, noteText)
                if ok then return true end
            end
        end
    end

    if type(SetFriendNotes) == "function" then
        for _, target in ipairs(targets) do
            if target ~= "" then
                local ok = pcall(SetFriendNotes, target, noteText)
                if ok then return true end
            end
        end
    end

    return false
end

local function SetBNetFriendNote(record, noteText)
    local accountID = tonumber(record and record.bnetAccountID)
    if not accountID then
        return false
    end

    if C_BattleNet and type(C_BattleNet.SetFriendNote) == "function" then
        local ok = pcall(C_BattleNet.SetFriendNote, accountID, noteText)
        if ok then return true end
    end
    if C_BattleNet and type(C_BattleNet.SetFriendNotes) == "function" then
        local ok = pcall(C_BattleNet.SetFriendNotes, accountID, noteText)
        if ok then return true end
    end
    if type(BNSetFriendNote) == "function" then
        local ok = pcall(BNSetFriendNote, accountID, noteText)
        if ok then return true end
    end

    return false
end

local function SyncBadgeNoteToBlizzardFriend(subject)
    local record = GetFriendRecordForBadgeSubject(subject)
    if not record then
        return false
    end

    local noteText = GetBadgeNoteText(record)
    if record.source == "wow" then
        return SetWoWFriendNote(record, noteText)
    elseif record.source == "bnet" then
        return SetBNetFriendNote(record, noteText)
    end

    return false
end

local function ImportBadgeFromBlizzardNote(record)
    local noteText = Trim(record and record.blizzardNote or "")
    if noteText == "" then
        return
    end

    local storageKey = GetBadgeStorageKey(record)
    local store = GetBadgeStore()
    local imports = GetBadgeImportStore()
    if not store or not imports or storageKey == "" or imports[storageKey] then
        return
    end

    local keys = GetBadgeKeysFromNote(noteText)
    imports[storageKey] = noteText
    if #keys == 0 or store[storageKey] then
        return
    end

    local map = {}
    for _, key in ipairs(keys) do
        map[key] = true
    end
    store[storageKey] = map
    contactBadgeRevision = contactBadgeRevision + 1
end

function COS_GetContactBadgeDefinitions()
    return CONTACT_BADGE_DEFS
end

function COS_GetContactBadgesRevision()
    return contactBadgeRevision
end

function COS_HasContactBadge(subject, badgeKey)
    local map = GetBadgeMap(subject)
    local key = NormalizeBadgeKey(badgeKey)
    return key ~= "" and map and map[key] == true or false
end

function COS_GetContactBadgeList(subject)
    local map = GetBadgeMap(subject)
    local list = {}
    if not map then
        return list
    end
    for _, def in ipairs(CONTACT_BADGE_DEFS) do
        if map[def.key] == true then
            list[#list + 1] = def.label
        end
    end
    return list
end

function COS_SetContactBadge(subject, badgeKey, enabled)
    local store = GetBadgeStore()
    local storageKey = GetBadgeStorageKey(subject)
    local key = NormalizeBadgeKey(badgeKey)
    if not store or storageKey == "" or key == "" then
        return false
    end

    local map = store[storageKey]
    if type(map) ~= "table" then
        map = {}
        store[storageKey] = map
    end

    local nextValue = enabled == true
    if map[key] == nextValue then
        return true
    end

    map[key] = nextValue or nil
    if not CompactBadgeMap(map) then
        store[storageKey] = nil
    end

    contactBadgeRevision = contactBadgeRevision + 1
    SyncBadgeNoteToBlizzardFriend(subject)
    if COS_InvalidateFriendContactList then
        COS_InvalidateFriendContactList()
    end
    return true
end

local function NormalizeContactRole(value)
    value = Trim(value):upper()
    if value == "DPS" or value == "DAMAGE" or value == "DAMAGER" then
        return "DAMAGER"
    end
    for _, def in ipairs(CONTACT_ROLE_DEFS) do
        if value == def.key or value == def.label:upper() then
            return def.key
        end
    end
    return ""
end

local function GetRoleStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if not profile then
        return nil
    end
    profile.contactRoles = profile.contactRoles or {}
    return profile.contactRoles
end

function COS_GetContactRoleDefinitions()
    return CONTACT_ROLE_DEFS
end

function COS_GetContactRole(subject)
    local store = GetRoleStore()
    local key = GetBadgeStorageKey(subject)
    if not store or key == "" then
        return ""
    end
    return NormalizeContactRole(store[key])
end

function COS_SetContactRole(subject, roleKey)
    local store = GetRoleStore()
    local key = GetBadgeStorageKey(subject)
    if not store or key == "" then
        return false
    end
    local role = NormalizeContactRole(roleKey)
    local current = NormalizeContactRole(store[key])
    if current == role then
        return true
    end
    if role == "" then
        store[key] = nil
    else
        store[key] = role
    end
    contactBadgeRevision = contactBadgeRevision + 1
    if COS_InvalidateFriendContactList then
        COS_InvalidateFriendContactList()
    end
    return true
end

local function ContactHasRoleBadge(subject)
    return (COS_HasContactBadge and COS_HasContactBadge(subject, "Mythic+"))
        or (COS_HasContactBadge and COS_HasContactBadge(subject, "Raid"))
end

function COS_GetContactRoleIcon(subject)
    if not ContactHasRoleBadge(subject) then
        return ""
    end
    local role = COS_GetContactRole(subject)
    if role == "" then
        return ""
    end
    for _, def in ipairs(CONTACT_ROLE_DEFS) do
        if def.key == role then
            return def.icon or ""
        end
    end
    return ""
end

function COS_GetContactRoleLabel(subject)
    local role = COS_GetContactRole(subject)
    for _, def in ipairs(CONTACT_ROLE_DEFS) do
        if def.key == role then
            return def.label or ""
        end
    end
    return ""
end

local function IsFriendPlayingWoW(record)
    if not record or record.online ~= true then
        return false
    end
    if record.source == "wow" then
        return true
    end
    return Trim(record.activeToon or record.bnetFullName or "") ~= ""
end

local function IsFriendOnlineOutsideWoW(record)
    return record and record.online == true and not IsFriendPlayingWoW(record)
end

local function GetPrimaryBadgeGroupLabel(record)
    for _, def in ipairs(CONTACT_BADGE_DEFS) do
        if COS_HasContactBadge(record, def.key) then
            return def.label
        end
    end
    return "Online"
end

local function GetFriendContactGroupSortRank(record)
    local label = COS_GetFriendContactGroupLabel(record)
    return FRIEND_GROUP_SORT_RANKS[label] or 99
end

function COS_GetFriendContactGroupLabel(record)
    if not record or record.online ~= true then
        return "Offline"
    end

    if record.joinable == true then
        return "Joinable"
    end

    if record.source == "guild" then
        return "Online Guild Members"
    end

    if IsFriendOnlineOutsideWoW(record) then
        return "Online - Not in WoW"
    end

    return GetPrimaryBadgeGroupLabel(record)
end


local function GetFriendGroupCollapseStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if not profile then
        return nil
    end
    profile.friendGroupCollapsed = profile.friendGroupCollapsed or {}
    return profile.friendGroupCollapsed
end

function COS_IsFriendContactGroupCollapsed(groupLabel)
    groupLabel = Trim(groupLabel)
    if friendGroupSessionCollapsed[groupLabel] ~= nil then
        return friendGroupSessionCollapsed[groupLabel] == true
    end
    local store = GetFriendGroupCollapseStore()
    if store and store[groupLabel] ~= nil then
        return store[groupLabel] == true
    end
    return DEFAULT_COLLAPSED_FRIEND_GROUPS[groupLabel] == true
end

function COS_SetFriendContactGroupCollapsed(groupLabel, collapsed)
    groupLabel = Trim(groupLabel)
    if groupLabel == "" then
        return
    end
    local value = collapsed == true
    if DEFAULT_COLLAPSED_FRIEND_GROUPS[groupLabel] then
        if friendGroupSessionCollapsed[groupLabel] == value then
            return
        end
        friendGroupSessionCollapsed[groupLabel] = value
        friendGroupCollapseRevision = friendGroupCollapseRevision + 1
        return
    end
    local store = GetFriendGroupCollapseStore()
    if not store then
        return
    end
    if store[groupLabel] == value then
        return
    end
    store[groupLabel] = value or nil
    friendGroupCollapseRevision = friendGroupCollapseRevision + 1
end

function COS_ToggleFriendContactGroupCollapsed(groupLabel)
    COS_SetFriendContactGroupCollapsed(groupLabel, not COS_IsFriendContactGroupCollapsed(groupLabel))
end

function COS_GetFriendGroupCollapseRevision()
    return friendGroupCollapseRevision
end

local function FormatContactBadgeSummary(subject)
    local badges = COS_GetContactBadgeList(subject)
    if #badges == 0 then
        return ""
    end
    return "Badges: |cffffd100" .. table.concat(badges, "|r, |cffffd100") .. "|r"
end

local function GetContactCraftSummary(name, friendRecord)
    local crafts = COS_GetCompletedCraftsForCustomer and COS_GetCompletedCraftsForCustomer(name) or {}
    if #crafts == 0 and friendRecord and Trim(friendRecord.activeToon or "") ~= "" then
        crafts = COS_GetCompletedCraftsForCustomer(friendRecord.activeToon) or {}
    end
    if #crafts == 0 and friendRecord and Trim(friendRecord.name or "") ~= Trim(name) then
        crafts = COS_GetCompletedCraftsForCustomer(friendRecord.name) or {}
    end
    if #crafts == 0 and friendRecord and Trim(friendRecord.bnetDisplayName or "") ~= "" then
        crafts = COS_GetCompletedCraftsForCustomer(friendRecord.bnetDisplayName) or {}
    end

    local total = 0
    for _, craft in ipairs(crafts or {}) do
        if GetCraftCommissionNumber then
            total = total + (tonumber(GetCraftCommissionNumber(craft)) or 0)
        end
    end

    local money = BearMinimum and BearMinimum.FormatMoney and BearMinimum.FormatMoney(total, true) or tostring(math.floor(total + 0.5))
    local count = #(crafts or {})
    return tostring(count) .. (count == 1 and " Craft " or " Crafts ") .. money
end

local function StripRealm(name)
    name = Trim(name)
    return Trim((name:gsub("%-.*$", "")))
end

local function GetPlayerRealmName()
    if type(GetRealmName) == "function" then
        local ok, realm = pcall(GetRealmName)
        if ok then
            return Trim(realm)
        end
    end
    return ""
end

local function BuildFullCharacterName(name, realm)
    name = Trim(name)
    realm = Trim(realm)
    if name == "" then
        return ""
    end
    if name:find("-", 1, true) or realm == "" then
        return name
    end
    if COS_BuildPlayerFullName then
        return COS_BuildPlayerFullName(name, realm)
    end
    return name .. "-" .. realm
end

local function AddLookup(byKey, record, value)
    local key = NormalizeKey(value)
    if key ~= "" and not byKey[key] then
        byKey[key] = record
    end
end

local function AddRecord(records, byKey, seen, record)
    if type(record) ~= "table" then
        return
    end

    local name = Trim(record.name)
    local displayName = Trim(record.displayName or name)
    if name == "" and displayName == "" then
        return
    end
    if name == "" then
        name = displayName
    end
    if displayName == "" then
        displayName = name
    end

    record.name = name
    record.displayName = displayName
    record.sortName = Trim(record.sortName or displayName):lower()

    local uniqueKey = Trim(record.uniqueKey)
    if uniqueKey == "" then
        uniqueKey = (record.source or "friend") .. ":" .. name:lower()
    end
    record.uniqueKey = uniqueKey
    -- BearMinimumBNetDedup: prefer BNet friend when both BNet and character friend exist
    if not record.isBNet and record.source == "wow" and type(byKey) == "table" then
        local _shortLow = name:gsub("%-.*", ""):lower()
        local _existing = byKey[_shortLow] or byKey[name:lower()]
        if _existing and _existing.isBNet == true then
            ImportBadgeFromBlizzardNote(record)
            return
        end
    end
    if seen[uniqueKey] then
        ImportBadgeFromBlizzardNote(record)
        return
    end
    seen[uniqueKey] = true

    ImportBadgeFromBlizzardNote(record)

    records[#records + 1] = record
    AddLookup(byKey, record, record.name)
    AddLookup(byKey, record, record.displayName)
    AddLookup(byKey, record, record.activeToon)
    AddLookup(byKey, record, record.activeToonShort)
    AddLookup(byKey, record, record.bnetDisplayName)
    AddLookup(byKey, record, record.guid)
    AddLookup(byKey, record, record.playerGUID)
    AddLookup(byKey, record, record.characterGUID)
end

local function FriendInfoName(info)
    if type(info) == "table" then
        return Trim(info.name or info.accountName or info.characterName)
    end
    return Trim(info)
end

local function FriendInfoConnected(info)
    if type(info) == "table" then
        if info.connected ~= nil then return info.connected == true end
        if info.isOnline ~= nil then return info.isOnline == true end
        if info.online ~= nil then return info.online == true end
    end
    return false
end

local function FriendInfoArea(info)
    if type(info) == "table" then
        return Trim(info.area or info.areaName or info.zoneName)
    end
    return ""
end

local function FriendInfoNote(info)
    if type(info) == "table" then
        return Trim(info.notes or info.note or info.friendNote or info.comment)
    end
    return ""
end

local function FriendInfoClassToken(info)
    if type(info) ~= "table" then
        return nil
    end
    local classToken = Trim(info.classFileName or info.classFilename or info.classToken or info.class)
    return classToken ~= "" and classToken or nil
end

local function ExtractMythicPlusScore(info)
    if type(info) ~= "table" then
        return nil
    end

    local keys = {
        "mythicPlusScore",
        "mythicPlusRating",
        "mplusScore",
        "mplusRating",
        "currentSeasonScore",
        "rating",
    }
    for _, key in ipairs(keys) do
        local score = tonumber(info[key])
        if score and score > 0 then
            return math.floor(score + 0.5)
        end
    end

    local nested = info.mythicPlusSummary or info.mythicPlus or info.mythicKeystone or info.ratingSummary
    if type(nested) == "table" and nested ~= info then
        return ExtractMythicPlusScore(nested)
    end
    return nil
end

local function IsPlayerInGuild()
    if type(IsInGuild) ~= "function" then
        return false
    end
    local ok, inGuild = pcall(IsInGuild)
    return ok and inGuild == true
end

local function RequestGuildRoster()
    if not IsPlayerInGuild() then
        return false
    end

    if type(GuildRoster) == "function" then
        pcall(GuildRoster)
        return true
    end
    if C_GuildInfo and type(C_GuildInfo.GuildRoster) == "function" then
        pcall(C_GuildInfo.GuildRoster)
        return true
    end
    return false
end

local function GetGuildMemberCount()
    if type(GetNumGuildMembers) == "function" then
        local ok, count = pcall(GetNumGuildMembers)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end
    if C_GuildInfo and type(C_GuildInfo.GetNumGuildMembers) == "function" then
        local ok, count = pcall(C_GuildInfo.GetNumGuildMembers)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end
    return 0
end

local function ReadGuildMemberInfo(index)
    if type(GetGuildRosterInfo) == "function" then
        local values = { pcall(GetGuildRosterInfo, index) }
        if values[1] then
            return values
        end
    end
    if C_GuildInfo and type(C_GuildInfo.GetGuildRosterInfo) == "function" then
        local ok, info = pcall(C_GuildInfo.GetGuildRosterInfo, index)
        if ok and type(info) == "table" then
            return { true, info.name, info.rankName or info.rank, info.rankIndex, info.level, info.className or info.class, info.zoneName or info.zone, info.note or info.publicNote, info.officerNote, info.isOnline or info.online, info.status, info.classFileName or info.classToken, info.achievementPoints, info.achievementRank, info.isMobile, info.canSoR, info.reputationStanding, info.guid or info.playerGUID }
        end
    end
    return nil
end

local function IsCurrentPlayerName(fullName)
    fullName = Trim(fullName)
    if fullName == "" or type(UnitName) ~= "function" then
        return false
    end
    local okName, playerName, playerRealm = pcall(UnitName, "player")
    if not okName or Trim(playerName) == "" then
        return false
    end
    local fullPlayer = BuildFullCharacterName(playerName, playerRealm ~= nil and playerRealm or GetPlayerRealmName())
    return NormalizeKey(fullName) == NormalizeKey(fullPlayer) or NormalizeKey(StripRealm(fullName)) == NormalizeKey(playerName)
end

local function AddGuildMembers(records, byKey, seen)
    if not IsPlayerInGuild() then
        return
    end

    local count = GetGuildMemberCount()
    if count <= 0 then
        return
    end

    local playerRealm = GetPlayerRealmName()
    for index = 1, count do
        local values = ReadGuildMemberInfo(index)
        if values then
            local name = Trim(values[2])
            local online = values[10] == true
            if online and name ~= "" then
                local fullName = BuildFullCharacterName(name, playerRealm)
                if not IsCurrentPlayerName(fullName) and not byKey[NormalizeKey(fullName)] and not byKey[NormalizeKey(StripRealm(fullName))] then
                    local zone = Trim(values[7])
                    local guid = Trim(values[18])
                    local classToken = Trim(values[12])
                    AddRecord(records, byKey, seen, {
                        uniqueKey = "guild:" .. fullName:lower(),
                        source = "guild",
                        sourceLabel = "Guild member",
                        name = fullName,
                        displayName = StripRealm(fullName),
                        activeToon = fullName,
                        activeToonShort = StripRealm(fullName),
                        guid = guid,
                        playerGUID = guid,
                        characterGUID = guid,
                        online = true,
                        area = zone,
                        classToken = classToken ~= "" and classToken or nil,
                        blizzardNote = Trim(values[8]),
                        canWhisper = true,
                        friendActivityText = zone ~= "" and zone or "Online guild member",
                        statusText = "Online Guild Member",
                        sortName = StripRealm(fullName):lower(),
                    })
                end
            end
        end
    end
end

local function AddModernWoWFriends(records, byKey, seen)
    if not (C_FriendList and type(C_FriendList.GetNumFriends) == "function" and type(C_FriendList.GetFriendInfoByIndex) == "function") then
        return
    end

    local okCount, count = pcall(C_FriendList.GetNumFriends)
    count = okCount and tonumber(count) or 0
    local playerRealm = GetPlayerRealmName()
    for index = 1, count do
        local okInfo, info = pcall(C_FriendList.GetFriendInfoByIndex, index)
        if okInfo then
            local name = FriendInfoName(info)
            if name ~= "" then
                local fullName = BuildFullCharacterName(name, playerRealm)
                local online = FriendInfoConnected(info)
                local area = FriendInfoArea(info)
                AddRecord(records, byKey, seen, {
                    uniqueKey = "wow:" .. fullName:lower(),
                    source = "wow",
                    sourceLabel = "WoW friend",
                    name = fullName,
                    displayName = StripRealm(fullName),
                    online = online,
                    area = area,
                    classToken = FriendInfoClassToken(info),
                    mythicPlusScore = ExtractMythicPlusScore(info),
                    blizzardNote = FriendInfoNote(info),
                    canWhisper = true,
                    friendActivityText = area,
                    statusText = online and "Online" or "Offline",
                })
            end
        end
    end
end

local function AddLegacyWoWFriends(records, byKey, seen)
    if type(GetNumFriends) ~= "function" or type(GetFriendInfo) ~= "function" then
        return
    end

    local okCount, count = pcall(GetNumFriends)
    count = okCount and tonumber(count) or 0
    local playerRealm = GetPlayerRealmName()
    for index = 1, count do
        local values = { pcall(GetFriendInfo, index) }
        if values[1] then
            local name = Trim(values[2])
            if name ~= "" then
                local fullName = BuildFullCharacterName(name, playerRealm)
                local online = values[6] == true
                local area = Trim(values[5])
                AddRecord(records, byKey, seen, {
                    uniqueKey = "wow:" .. fullName:lower(),
                    source = "wow",
                    sourceLabel = "WoW friend",
                    name = fullName,
                    displayName = StripRealm(fullName),
                    online = online,
                    area = area,
                    blizzardNote = Trim(values[8]),
                    canWhisper = true,
                    friendActivityText = area,
                    statusText = online and "Online" or "Offline",
                })
            end
        end
    end
end

local function ExtractBNetAccountID(info)
    if type(info) ~= "table" then
        return nil
    end
    return tonumber(info.bnetAccountID or info.accountID or info.accountId or info.presenceID or info.presenceId)
end

local function ExtractBNetDisplayName(info)
    if type(info) == "table" then
        return Trim(info.accountName or info.battleTag or info.name)
    end
    return ""
end

local function ExtractBNetNote(info)
    if type(info) == "table" then
        return Trim(info.note or info.notes or info.friendNote or info.comment)
    end
    return ""
end

local function ExtractBNetOnline(info)
    if type(info) == "table" then
        if info.isOnline ~= nil then return info.isOnline == true end
        if info.online ~= nil then return info.online == true end
        if info.connected ~= nil then return info.connected == true end

        local gameInfo = info.gameAccountInfo or info.gameAccount or info.selectedGameAccount or info.activeGameAccount
        if type(gameInfo) == "table" then
            if gameInfo.isOnline ~= nil then return gameInfo.isOnline == true end
            if gameInfo.online ~= nil then return gameInfo.online == true end
            if gameInfo.connected ~= nil then return gameInfo.connected == true end
        end
    end
    return false
end

local function GetBNetFriendCount()
    if type(BNGetNumFriends) == "function" then
        local values = { pcall(BNGetNumFriends) }
        if values[1] and tonumber(values[2]) then
            return tonumber(values[2])
        end
    end

    if C_BattleNet and type(C_BattleNet.GetNumFriends) == "function" then
        local ok, count = pcall(C_BattleNet.GetNumFriends)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end

    return 0
end

local function AddBNetRecord(records, byKey, seen, accountID, displayName, online, noteText)
    displayName = Trim(displayName)
    if displayName == "" then
        displayName = "Battle.net Friend"
    end

    local gameInfo = accountID and COS_ResolveBNetGameCharacterInfo and COS_ResolveBNetGameCharacterInfo(accountID) or nil
    local activeToon = gameInfo and Trim(gameInfo.fullName) or ""
    local activeShort = StripRealm(activeToon)
    local activityText = gameInfo and Trim(gameInfo.activityText or gameInfo.areaName or "") or ""
    local displayForList = activeShort ~= "" and activeShort or displayName

    AddRecord(records, byKey, seen, {
        uniqueKey = "bnet:" .. tostring(accountID or displayName:lower()),
        source = "bnet",
        sourceLabel = "BNet friend",
        name = activeToon ~= "" and activeToon or displayName,
        displayName = displayForList,
        bnetDisplayName = displayName,
        bnetAccountName = displayName,
        battleTag = displayName,
        bnetFullName = activeToon,
        bnetAccountID = accountID,
        activeToon = activeToon,
        activeToonShort = activeShort,
        classToken = gameInfo and gameInfo.classToken or nil,
        mythicPlusScore = ExtractMythicPlusScore(gameInfo),
        blizzardNote = Trim(noteText),
        online = online,
        isBNet = true,
        canWhisper = activeToon ~= "",
        friendActivityText = activityText,
        statusText = online and (activeToon ~= "" and "Online" or "Online - Not in WoW") or "Offline",
        sortName = (activeShort ~= "" and activeShort or displayName):lower(),
    })
end

local function AddModernBNetFriends(records, byKey, seen)
    if not (C_BattleNet and type(C_BattleNet.GetFriendAccountInfo) == "function") then
        return
    end

    local count = GetBNetFriendCount()
    for index = 1, count do
        local okInfo, info = pcall(C_BattleNet.GetFriendAccountInfo, index)
        if okInfo and type(info) == "table" then
            AddBNetRecord(records, byKey, seen, ExtractBNetAccountID(info), ExtractBNetDisplayName(info), ExtractBNetOnline(info), ExtractBNetNote(info))
        end
    end
end

local function AddLegacyBNetFriends(records, byKey, seen)
    if type(BNGetNumFriends) ~= "function" or type(BNGetFriendInfo) ~= "function" then
        return
    end

    local values = { pcall(BNGetNumFriends) }
    local count = values[1] and tonumber(values[2]) or 0
    for index = 1, count do
        local info = { pcall(BNGetFriendInfo, index) }
        if info[1] then
            local accountID = tonumber(info[2])
            local displayName = Trim(info[3] or info[4])
            local online = info[8] == true or info[9] == true
            local noteText = type(info[13]) == "string" and info[13] or ""
            AddBNetRecord(records, byKey, seen, accountID, displayName, online, noteText)
        end
    end
end

local function BuildFriendList()
    local records, byKey, seen = {}, {}, {}
    AddModernWoWFriends(records, byKey, seen)
    AddLegacyWoWFriends(records, byKey, seen)
    AddModernBNetFriends(records, byKey, seen)
    AddLegacyBNetFriends(records, byKey, seen)
    AddGuildMembers(records, byKey, seen)

    if COS_ApplySocialQuickJoinToFriends then
        COS_ApplySocialQuickJoinToFriends(records)
    end

    table.sort(records, function(a, b)
        local ar = GetFriendContactGroupSortRank(a)
        local br = GetFriendContactGroupSortRank(b)
        if ar ~= br then
            return ar < br
        end
        return (a.sortName or "") < (b.sortName or "")
    end)

    return records, byKey
end

function COS_InvalidateFriendContactList()
    friendCache.records = nil
    friendCache.byKey = nil
    friendCache.builtAt = 0
    friendCache.revision = (tonumber(friendCache.revision) or 0) + 1
end

function COS_RequestFriendContactList(force)
    local now = time and time() or 0
    if not force and now > 0 and (now - lastRosterRequestAt) < ROSTER_REQUEST_THROTTLE_SECONDS then
        return
    end
    lastRosterRequestAt = now

    if C_FriendList and type(C_FriendList.ShowFriends) == "function" then
        pcall(C_FriendList.ShowFriends)
    elseif type(ShowFriends) == "function" then
        pcall(ShowFriends)
    end

    if type(BNRequestRoster) == "function" then
        pcall(BNRequestRoster)
    end
    RequestGuildRoster()
end

local function RefreshFriendCache(force)
    if not force and friendCache.records then
        return friendCache.records, friendCache.byKey
    end

    local records, byKey = BuildFriendList()
    friendCache.records = records
    friendCache.byKey = byKey
    friendCache.builtAt = (GetTime and GetTime()) or (time and time()) or 0
    friendCache.revision = (tonumber(friendCache.revision) or 0) + 1
    return records, byKey
end

function COS_GetFriendContactList(force)
    local records = RefreshFriendCache(force == true)
    return records or {}
end

function COS_GetFriendContactRecordByName(name)
    local _, byKey = RefreshFriendCache(false)
    return byKey and byKey[NormalizeKey(name)] or nil
end

function COS_GetFriendContactRecordForCustomerRecord(record)
    local records, byKey = RefreshFriendCache(false)
    if type(record) ~= "table" then
        return byKey and byKey[NormalizeKey(record)] or nil
    end

    local accountID = tonumber(record.bnSenderID or record.bnetAccountID)
    if accountID and records then
        for _, friend in ipairs(records) do
            if tonumber(friend and friend.bnetAccountID) == accountID then
                return friend
            end
        end
    end

    local aliases = {
        record.name,
        record.displayName,
        record.bnetDisplayName,
        record.bnetFullName,
        record.activeToon,
        record.activeToonShort,
    }

    if Trim(record.bnetCharacterName or "") ~= "" then
        local fullName = COS_BuildPlayerFullName and COS_BuildPlayerFullName(record.bnetCharacterName, record.bnetRealmName) or record.bnetCharacterName
        aliases[#aliases + 1] = fullName
        aliases[#aliases + 1] = record.bnetCharacterName
    end

    if byKey then
        for _, alias in ipairs(aliases) do
            local match = byKey[NormalizeKey(alias)]
            if match then
                return match
            end
        end
    end

    return nil
end

function COS_IsCustomerRecordFriend(record)
    return COS_GetFriendContactRecordForCustomerRecord(record) ~= nil
end

function COS_IsFriendContactName(name)
    return COS_GetFriendContactRecordByName(name) ~= nil
end

function COS_GetFriendContactListRevision()
    return tonumber(friendCache.revision) or 0
end

function COS_GetFriendContactCounts()
    local records = COS_GetFriendContactList and COS_GetFriendContactList(false) or {}
    local online, wow, bnet = 0, 0, 0

    for _, record in ipairs(records or {}) do
        if record and record.online == true then
            online = online + 1
        end
        if record and record.source == "bnet" then
            bnet = bnet + 1
        elseif record and record.source == "wow" then
            wow = wow + 1
        end
    end

    return online, #(records or {}), wow, bnet
end

function COS_GetFriendContactTopTabLabel()
    local online, total = COS_GetFriendContactCounts()
    if total and total > 0 then
        return "Friends (" .. tostring(online or 0) .. "/" .. tostring(total) .. ")"
    end
    return "Friends"
end



local function AddFriendRequestRecord(records, seen, requestID, displayName, messageText)
    displayName = Trim(displayName)
    requestID = requestID or displayName
    local key = tostring(requestID or displayName or "")
    if displayName == "" or key == "" or seen[key] then
        return
    end
    seen[key] = true
    records[#records + 1] = {
        requestID = requestID,
        displayName = displayName,
        name = displayName,
        message = Trim(messageText),
        sortName = displayName:lower(),
    }
end

local function GetModernFriendRequestCount()
    if C_BattleNet and type(C_BattleNet.GetFriendNumRequests) == "function" then
        local ok, count = pcall(C_BattleNet.GetFriendNumRequests)
        if ok and tonumber(count) then return tonumber(count) end
    end
    if C_BattleNet and type(C_BattleNet.GetNumFriendRequests) == "function" then
        local ok, count = pcall(C_BattleNet.GetNumFriendRequests)
        if ok and tonumber(count) then return tonumber(count) end
    end
    if C_BattleNet and type(C_BattleNet.GetNumFriendInvites) == "function" then
        local ok, count = pcall(C_BattleNet.GetNumFriendInvites)
        if ok and tonumber(count) then return tonumber(count) end
    end
    return 0
end

local function AddModernFriendRequests(records, seen)
    if not (C_BattleNet and type(C_BattleNet.GetFriendRequestInfo) == "function") then
        return
    end

    for index = 1, GetModernFriendRequestCount() do
        local ok, info = pcall(C_BattleNet.GetFriendRequestInfo, index)
        if ok and type(info) == "table" then
            local requestID = info.requestID or info.inviteID or info.bnetAccountID or info.accountID or info.accountId or info.presenceID or index
            local displayName = info.accountName or info.battleTag or info.name or info.displayName
            local messageText = info.message or info.note or info.inviteNote or info.customMessage
            AddFriendRequestRecord(records, seen, requestID, displayName, messageText)
        end
    end
end

local function AddLegacyFriendRequests(records, seen)
    if type(BNGetNumFriendInvites) ~= "function" or type(BNGetFriendInviteInfo) ~= "function" then
        return
    end

    local countValues = { pcall(BNGetNumFriendInvites) }
    local count = countValues[1] and tonumber(countValues[2]) or 0
    for index = 1, count do
        local values = { pcall(BNGetFriendInviteInfo, index) }
        if values[1] then
            local requestID = values[2]
            local displayName = Trim(values[3] or values[4] or values[2])
            local messageText = Trim(values[5] or values[6])
            AddFriendRequestRecord(records, seen, requestID, displayName, messageText)
        end
    end
end

local function RequestFriendRequestRoster()
    if C_BattleNet and type(C_BattleNet.RequestFriendRequests) == "function" then
        pcall(C_BattleNet.RequestFriendRequests)
    end
    if C_BattleNet and type(C_BattleNet.RequestFriendInvites) == "function" then
        pcall(C_BattleNet.RequestFriendInvites)
    end
    if type(BNRequestFriendInvites) == "function" then
        pcall(BNRequestFriendInvites)
    end
end

local function BuildFriendRequestList()
    local records, seen = {}, {}
    AddModernFriendRequests(records, seen)
    AddLegacyFriendRequests(records, seen)
    table.sort(records, function(a, b)
        return tostring(a and a.sortName or "") < tostring(b and b.sortName or "")
    end)
    return records
end

function COS_InvalidateSocialFriendRequests()
    friendRequestCache.records = nil
    friendRequestCache.builtAt = 0
    friendRequestCache.revision = (tonumber(friendRequestCache.revision) or 0) + 1
end

function COS_RequestSocialFriendRequests(force)
    if force then
        COS_InvalidateSocialFriendRequests()
    end
    RequestFriendRequestRoster()
end

function COS_GetSocialFriendRequestList(force)
    local now = time and time() or 0
    if not force and friendRequestCache.records and now > 0 and (now - (friendRequestCache.builtAt or 0)) < FRIEND_REQUEST_CACHE_SECONDS then
        return friendRequestCache.records
    end
    friendRequestCache.records = BuildFriendRequestList()
    friendRequestCache.builtAt = now
    friendRequestCache.revision = (tonumber(friendRequestCache.revision) or 0) + 1
    return friendRequestCache.records
end

function COS_GetSocialFriendRequestRevision()
    return tonumber(friendRequestCache.revision) or 0
end

function COS_GetSocialFriendRequestCount()
    local requests = COS_GetSocialFriendRequestList and COS_GetSocialFriendRequestList(false) or {}
    return #(requests or {})
end

local function TrySocialFriendRequestAction(actionName, requestID)
    if requestID == nil or requestID == "" then
        return false
    end

    local modernNames = actionName == "accept"
        and { "AcceptFriendRequest", "AcceptFriendInvite" }
        or { "DeclineFriendRequest", "DeclineFriendInvite", "CancelFriendRequest" }
    for _, methodName in ipairs(modernNames) do
        if C_BattleNet and type(C_BattleNet[methodName]) == "function" then
            local ok = pcall(C_BattleNet[methodName], requestID)
            if ok then return true end
        end
    end

    local legacyName = actionName == "accept" and "BNAcceptFriendInvite" or "BNDeclineFriendInvite"
    if type(_G[legacyName]) == "function" then
        local ok = pcall(_G[legacyName], requestID)
        if ok then return true end
    end

    return false
end

function COS_AcceptSocialFriendRequest(request)
    local ok = TrySocialFriendRequestAction("accept", type(request) == "table" and request.requestID or request)
    if ok then
        COS_InvalidateSocialFriendRequests()
        if COS_InvalidateFriendContactList then COS_InvalidateFriendContactList() end
        if COS_RequestFriendContactList then COS_RequestFriendContactList(true) end
    end
    return ok
end

function COS_DeclineSocialFriendRequest(request)
    local ok = TrySocialFriendRequestAction("decline", type(request) == "table" and request.requestID or request)
    if ok then
        COS_InvalidateSocialFriendRequests()
    end
    return ok
end

function COS_FormatMythicPlusScore(score)
    score = tonumber(score)
    if not score or score <= 0 then
        return ""
    end

    local color
    if C_ChallengeMode and type(C_ChallengeMode.GetDungeonScoreRarityColor) == "function" then
        local ok, result = pcall(C_ChallengeMode.GetDungeonScoreRarityColor, score)
        if ok and result then
            color = result
        end
    end

    if color and color.GenerateHexColorMarkup then
        return color:GenerateHexColorMarkup() .. tostring(score) .. "|r"
    end
    if color and color.GetRGB then
        local r, g, b = color:GetRGB()
        if CreateColor then
            return CreateColor(r or 1, g or 0.82, b or 0):GenerateHexColorMarkup() .. tostring(score) .. "|r"
        end
    end

    return "|cffffd100" .. tostring(score) .. "|r"
end

function COS_GetFriendContactListName(record)
    if not record then
        return "Unknown"
    end
    local override = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record) or ""
    if override ~= "" then
        return override
    end
    local activeToon = StripRealm(record.activeToon or record.bnetFullName or "")
    if activeToon ~= "" then
        return activeToon
    end
    return Trim(record.displayName or record.name or "Unknown")
end

function COS_GetFriendContactHeaderName(record)
    if not record then
        return "Unknown"
    end
    local activeToon = Trim(record.activeToon or record.bnetFullName or "")
    if activeToon ~= "" then
        return activeToon
    end
    local fullName = Trim(record.name or "")
    if fullName ~= "" then
        return fullName
    end
    return Trim(record.displayName or record.bnetDisplayName or "Unknown")
end

function COS_FormatFriendContactHeaderDisplayName(record)
    local displayName = COS_GetFriendContactHeaderName(record)
    local icon = COS_GetContactRoleIcon and COS_GetContactRoleIcon(record) or ""
    local coloredName
    if COS_FormatPlayerNameWithClassColor then
        coloredName = COS_FormatPlayerNameWithClassColor(displayName, record and record.classToken)
    else
        coloredName = "|cffffd100" .. tostring(displayName) .. "|r"
    end
    if icon ~= "" then
        coloredName = coloredName .. " " .. icon
    end
    return coloredName
end

local function COS_ColorBNetDisplayName(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    if BATTLENET_FONT_COLOR and BATTLENET_FONT_COLOR.GenerateHexColorMarkup then
        return BATTLENET_FONT_COLOR:GenerateHexColorMarkup() .. name .. "|r"
    end
    return "|cff00a2ff" .. name .. "|r"
end

function COS_FormatFriendContactDisplayName(record)
    if not record then
        return "|cffffd100Unknown|r"
    end

    local displayName = COS_GetFriendContactListName(record)
    local bnetName = Trim(record.bnetDisplayName or "")
    local displayKey = displayName:lower()
    local bnetSuffix = ""
    if record.source == "bnet" and bnetName ~= "" and bnetName:lower() ~= displayKey then
        bnetSuffix = " (" .. COS_ColorBNetDisplayName(bnetName) .. ")"
    end

    local icon = COS_GetContactRoleIcon and COS_GetContactRoleIcon(record) or ""
    local coloredName
    if COS_FormatPlayerNameWithClassColor then
        coloredName = COS_FormatPlayerNameWithClassColor(displayName, record.classToken)
    else
        coloredName = "|cffffd100" .. tostring(displayName) .. "|r"
    end

    if icon ~= "" then
        coloredName = coloredName .. " " .. icon
    end
    if bnetSuffix ~= "" then
        coloredName = coloredName .. bnetSuffix
    end

    return coloredName
end

function COS_GetFriendContactListStatus(record)
    if not record then
        return "Friend"
    end
    if record.joinable == true then
        return "Joinable"
    end
    return record.statusText or (record.online and "Online" or "Offline")
end

function COS_GetFriendContactActivityText(record)
    if not record then
        return ""
    end
    local joinText = Trim(record.joinActivityText or "")
    if record.joinable == true and joinText ~= "" then
        return joinText
    end
    local activity = Trim(record.friendActivityText or record.area or "")
    if activity ~= "" then
        return activity
    end
    if record.online == true then
        return IsFriendOnlineOutsideWoW(record) and "Online outside World of Warcraft" or "Online"
    end
    return "Offline"
end

local function AddPart(parts, value)
    value = Trim(value)
    if value ~= "" then
        parts[#parts + 1] = value
    end
end

function COS_FormatChatProfileSummary(name, customerRecord)
    local friendRecord = COS_GetFriendContactRecordByName(name)
    local parts = {}
    local badgeSubject = friendRecord or customerRecord or name

    AddPart(parts, FormatContactBadgeSummary(badgeSubject))
    AddPart(parts, GetContactCraftSummary(name, friendRecord))

    if #parts == 0 then
        return ""
    end
    return table.concat(parts, "  |cff808080•|r  ")
end
