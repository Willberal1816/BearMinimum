BearMinimumDB.craft = BearMinimumDB.craft or {}
BearMinimumDB.craft.OrderScout = BearMinimumDB.craft.OrderScout or {}

COS_ChannelNames = {
    "Trade",
    "Services",
    "General",
    "LookingForGroup",
}

local DEFAULT_PROFILE_NAME = "Default"
local MAX_MATCHED_MESSAGES = 50
local MAX_SCANNED_CRAFTS = 0
local DEFAULT_DUPLICATE_WINDOW_SECONDS = 60
local DEFAULT_SENDER_COOLDOWN_SECONDS = 15
local DEFAULT_LEAD_EXPIRATION_SECONDS = 5 * 60
local CUSTOMER_HISTORY_EVENT_CAP = 15
local CUSTOMER_HISTORY_PRUNE_VERSION = 2

local profileDefaults = {
    enabled = false,
    channels = {
        Trade = true,
        Services = true,
        General = false,
        LookingForGroup = false,
    },
    keywords = {
        "LF",
        "LFC",
        "looking for crafter",
        "need crafter",
        "crafting order",
        "can anyone craft",
    },
    matchedMessages = {},
    classCache = {},
    customerHistory = {},
    completedCrafts = {},
    receivedCraftOrders = {},
    scannedCrafts = {},
    craftRequestStats = {},
    readyCraftAlerts = {},
    maxMatchedMessages = MAX_MATCHED_MESSAGES,
    maxScannedCrafts = MAX_SCANNED_CRAFTS,
    duplicateWindowSeconds = DEFAULT_DUPLICATE_WINDOW_SECONDS,
    senderCooldownSeconds = DEFAULT_SENDER_COOLDOWN_SECONDS,
    leadExpirationSeconds = DEFAULT_LEAD_EXPIRATION_SECONDS,
    showLeadBanner = false,
    playLeadSound = false,
    leadSoundKey = "PVP",
    leadBannerThrottleSeconds = 5,
    leadSoundThrottleSeconds = 5,
    leadBannerDurationSeconds = 15,
    visuallySuppressBearMinimumChat = true,
    socialStatusMode = "available_crafting",
    ignoredPlayers = {},
}

local defaults = {
    version = 1,
    activeProfile = DEFAULT_PROFILE_NAME,
    profiles = {},
    characters = {},
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = dst[k] or {}
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end


local function CopyList(src)
    local dst = {}
    for i, value in ipairs(src or {}) do
        dst[i] = value
    end
    return dst
end

local Trim = BearMinimum.Trim

local customerListCache = {
    revision = 0,
    historyListRevision = -1,
    conversationListRevision = -1,
    unreadCountRevision = -1,
    historyList = nil,
    conversationList = nil,
    unreadCount = 0,
}

local customerLookupCache = {
    revision = -1,
    baseNameToName = {},
    bnetRecordByExactKey = {},
    bnetRecordByBaseKey = {},
}

local completedCraftLookupCache = {
    token = nil,
    sorted = nil,
    byExactKey = {},
    byBaseKey = {},
}

local function InvalidateCustomerLookupCaches()
    customerLookupCache.revision = -1
    customerLookupCache.baseNameToName = {}
    customerLookupCache.bnetRecordByExactKey = {}
    customerLookupCache.bnetRecordByBaseKey = {}
end

local function COS_MarkCustomerListCacheDirty()
    customerListCache.revision = (tonumber(customerListCache.revision) or 0) + 1
    InvalidateCustomerLookupCaches()
end

function COS_GetCustomerListRevision()
    return tonumber(customerListCache.revision) or 0
end

local function GetCharacterKey()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Unknown"

    name = Trim(name)
    realm = Trim(realm)

    if name == "" then name = "Unknown" end
    if realm == "" then realm = "Unknown" end

    return realm .. " - " .. name
end

local function GetCurrentCharacterName()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Unknown"

    name = Trim(name)
    realm = Trim(realm)

    if name == "" then name = "Unknown" end
    if realm == "" then realm = "Unknown" end

    return name .. "-" .. realm
end


local function COS_StripSimpleChatMarkup(text)
    if issecretvalue and issecretvalue(text) then
        return ""
    end
    text = tostring(text or "")
    if issecretvalue and issecretvalue(text) then
        return ""
    end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    return Trim(text)
end

local function COS_NormalizeRealmForPlayerName(realm)
    realm = COS_StripSimpleChatMarkup(realm)
    realm = realm:gsub("%s+", "")
    return Trim(realm)
end

function COS_BuildPlayerFullName(characterName, realmName)
    characterName = COS_StripSimpleChatMarkup(characterName)
    realmName = COS_NormalizeRealmForPlayerName(realmName)
    if characterName == "" then
        return ""
    end
    if characterName:find("%-") or realmName == "" then
        return characterName
    end
    return characterName .. "-" .. realmName
end

local COS_BNET_CLASS_ALIASES = {
    ["DEATHKNIGHT"] = "DEATHKNIGHT",
    ["DEATH KNIGHT"] = "DEATHKNIGHT",
    ["DEMONHUNTER"] = "DEMONHUNTER",
    ["DEMON HUNTER"] = "DEMONHUNTER",
    DRUID = "DRUID",
    EVOKER = "EVOKER",
    HUNTER = "HUNTER",
    MAGE = "MAGE",
    MONK = "MONK",
    PALADIN = "PALADIN",
    PRIEST = "PRIEST",
    ROGUE = "ROGUE",
    SHAMAN = "SHAMAN",
    WARLOCK = "WARLOCK",
    WARRIOR = "WARRIOR",
}

local COS_KNOWN_CLASS_TOKENS = {
    DEATHKNIGHT = true,
    DEMONHUNTER = true,
    DRUID = true,
    EVOKER = true,
    HUNTER = true,
    MAGE = true,
    MONK = true,
    PALADIN = true,
    PRIEST = true,
    ROGUE = true,
    SHAMAN = true,
    WARLOCK = true,
    WARRIOR = true,
}

local function COS_NormalizeBNetClassToken(classToken)
    classToken = COS_StripSimpleChatMarkup(classToken):upper():gsub("%s+", " ")
    classToken = Trim(classToken)
    if classToken == "" then
        return nil
    end

    local normalized = COS_BNET_CLASS_ALIASES[classToken] or COS_BNET_CLASS_ALIASES[classToken:gsub("%s+", "")] or classToken:gsub("%s+", "")
    if COS_KNOWN_CLASS_TOKENS[normalized] then
        return normalized
    end

    return nil
end

local function COS_ExtractBNetGameClassToken(gameInfo)
    if type(gameInfo) ~= "table" then
        return nil
    end

    return COS_NormalizeBNetClassToken(gameInfo.classFilename
        or gameInfo.classFileName
        or gameInfo.classFile
        or gameInfo.className
        or gameInfo.localizedClassName
        or gameInfo.class
        or gameInfo.playerClass)
end

local function COS_TableLooksLikeWoWGameInfo(info)
    if type(info) ~= "table" then
        return false
    end

    local characterName = info.characterName or info.character or info.name or info.playerName
    local realmName = info.realmName or info.realm or info.realmDisplayName or info.normalizedRealmName
    if Trim(characterName) == "" then
        return false
    end

    local clientProgram = tostring(info.clientProgram or info.client or info.program or "")
    if clientProgram ~= "" then
        clientProgram = clientProgram:lower()
        if clientProgram ~= "wow" and clientProgram ~= "world of warcraft" then
            return false
        end
    end

    -- Realm data is normally present for active WoW game accounts. If it is
    -- missing, still accept the character so the copy helper can use at least
    -- the toon name instead of only the Battle.net display name.
    return true
end

local function COS_FindWoWGameInfo(accountInfo, depth, visited)
    if type(accountInfo) ~= "table" then
        return nil
    end
    depth = tonumber(depth) or 0
    if depth > 4 then
        return nil
    end
    visited = visited or {}
    if visited[accountInfo] then
        return nil
    end
    visited[accountInfo] = true

    if COS_TableLooksLikeWoWGameInfo(accountInfo) then
        return accountInfo
    end

    local preferredKeys = {
        "gameAccountInfo",
        "gameAccount",
        "selectedGameAccount",
        "activeGameAccount",
        "wowGameAccountInfo",
    }
    for _, key in ipairs(preferredKeys) do
        local value = accountInfo[key]
        if type(value) == "table" then
            local found = COS_FindWoWGameInfo(value, depth + 1, visited)
            if found then
                return found
            end
        end
    end

    for _, value in pairs(accountInfo) do
        if type(value) == "table" then
            local found = COS_FindWoWGameInfo(value, depth + 1, visited)
            if found then
                return found
            end
        end
    end

    return nil
end

local function COS_ReadLegacyBNetGameInfo(bnetAccountID, preferredGameAccountID, preferredCharacterName, preferredRealmName)
    if type(BNGetNumFriendGameAccounts) ~= "function" or type(BNGetFriendGameAccountInfo) ~= "function" then
        return nil
    end

    local okCount, count = pcall(BNGetNumFriendGameAccounts, bnetAccountID)
    count = okCount and tonumber(count) or 0
    if count <= 0 then
        return nil
    end

    local function NormalizeLegacyToonKey(name)
        return COS_StripSimpleChatMarkup(name):lower():gsub("%s+", "")
    end

    preferredGameAccountID = preferredGameAccountID and tostring(preferredGameAccountID) or ""
    preferredCharacterName = NormalizeLegacyToonKey(preferredCharacterName or "")
    preferredRealmName = COS_NormalizeRealmForPlayerName(preferredRealmName or ""):lower()

    local fallback
    for index = 1, count do
        local values = { pcall(BNGetFriendGameAccountInfo, bnetAccountID, index) }
        if values[1] then
            local gameAccountID = values[2]
            local clientProgram = values[3]
            local client = tostring(clientProgram or ""):lower()
            if client == "" or client == "wow" or client == "world of warcraft" then
                local characterName = Trim(values[5])
                local realmName = Trim(values[6])
                local classToken = COS_NormalizeBNetClassToken(values[10])
                    or COS_NormalizeBNetClassToken(values[9])
                    or COS_NormalizeBNetClassToken(values[11])

                if characterName == "" and Trim(values[4]) ~= "" and Trim(values[5]) ~= "" then
                    characterName = Trim(values[4])
                    realmName = Trim(values[5])
                    classToken = COS_NormalizeBNetClassToken(values[9])
                        or COS_NormalizeBNetClassToken(values[8])
                        or classToken
                end

                if characterName ~= "" then
                    local candidate = {
                        gameAccountID = gameAccountID,
                        clientProgram = clientProgram,
                        characterName = characterName,
                        realmName = realmName,
                        classToken = classToken,
                    }

                    local gameAccountMatches = preferredGameAccountID ~= "" and tostring(gameAccountID or "") == preferredGameAccountID
                    local characterMatches = preferredCharacterName == "" or NormalizeLegacyToonKey(characterName) == preferredCharacterName
                    local realmMatches = preferredRealmName == "" or COS_NormalizeRealmForPlayerName(realmName):lower() == preferredRealmName
                    if gameAccountMatches or (characterMatches and realmMatches) then
                        return candidate
                    end

                    fallback = fallback or candidate
                end
            end
        end
    end

    return fallback
end

function COS_ResolveBNetGameCharacterInfo(bnetAccountID)
    bnetAccountID = tonumber(bnetAccountID)
    if not bnetAccountID then
        return nil
    end

    local accountInfo
    if C_BattleNet and type(C_BattleNet.GetAccountInfoByID) == "function" then
        local ok, info = pcall(C_BattleNet.GetAccountInfoByID, bnetAccountID)
        if ok and type(info) == "table" then
            accountInfo = info
        end
    end

    if not accountInfo and C_BattleNet and type(C_BattleNet.GetFriendAccountInfo) == "function" then
        local ok, info = pcall(C_BattleNet.GetFriendAccountInfo, bnetAccountID)
        if ok and type(info) == "table" then
            local returnedID = tonumber(info.bnetAccountID or info.accountID or info.accountId)
            if returnedID == bnetAccountID then
                accountInfo = info
            end
        end
    end

    local gameInfo = COS_FindWoWGameInfo(accountInfo)

    if type(gameInfo) ~= "table" then
        gameInfo = COS_ReadLegacyBNetGameInfo(bnetAccountID)
    end

    if type(gameInfo) ~= "table" then
        return nil
    end

    local characterName = COS_StripSimpleChatMarkup(gameInfo.characterName or gameInfo.character or gameInfo.name or gameInfo.playerName or "")
    local realmName = COS_StripSimpleChatMarkup(gameInfo.realmName or gameInfo.realm or gameInfo.realmDisplayName or gameInfo.normalizedRealmName or "")
    local fullName = COS_BuildPlayerFullName(characterName, realmName)
    if fullName == "" then
        return nil
    end

    local gameAccountID = gameInfo.gameAccountID or gameInfo.gameAccountId or gameInfo.clientPresenceID
    local classToken = COS_ExtractBNetGameClassToken(gameInfo) or COS_NormalizeBNetClassToken(gameInfo.classToken)

    if not classToken then
        local legacyInfo = COS_ReadLegacyBNetGameInfo(bnetAccountID, gameAccountID, characterName, realmName)
        if legacyInfo then
            classToken = COS_NormalizeBNetClassToken(legacyInfo.classToken)
            if not gameAccountID then
                gameAccountID = legacyInfo.gameAccountID
            end
        end
    end

    local activityText = Trim(gameInfo.areaName
        or gameInfo.area
        or gameInfo.zoneName
        or gameInfo.zone
        or gameInfo.richPresence
        or gameInfo.richPresenceText
        or gameInfo.gameText
        or "")

    return {
        characterName = characterName,
        realmName = realmName,
        fullName = fullName,
        gameAccountID = gameAccountID,
        clientProgram = gameInfo.clientProgram or gameInfo.client,
        classToken = classToken,
        activityText = activityText,
        areaName = activityText,
    }
end

local function GetCurrentClassToken()
    if UnitClass then
        local _, classToken = UnitClass("player")
        classToken = Trim(classToken):upper():gsub("%s+", "")
        if classToken ~= "" then
            return classToken
        end
    end

    return nil
end

function COS_CleanCraftedItemName(itemName)
    local name = tostring(itemName or "")
    name = name:gsub("|c%x%x%x%x%x%x%x%x", "")
    name = name:gsub("|r", "")
    name = name:gsub("|T.-|t", "")
    name = name:gsub("|A.-|a", "")
    name = name:gsub("|H[^|]+|h(.-)|h", "%1")
    name = Trim(name)
    name = name:gsub("^%[(.-)%]$", "%1")
    name = Trim(name)
    name = name:gsub("%s*[◆◇★☆✦✧♦◊❖✪✹✸]+%s*$", "")
    return Trim(name)
end

local function ExtractItemLinkFromText(text)
    text = tostring(text or "")

    local fullLink = text:match("(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r)")
    if fullLink then
        return fullLink
    end

    local linkData, label = text:match("|H(item:[^|]+)|h(%[[^%]]+%])|h")
    if linkData and label then
        return "|cffffffff|H" .. linkData .. "|h" .. label .. "|h|r"
    end

    return nil
end

local function ResolveItemLinkFromCraftDatabase(itemName)
    itemName = COS_CleanCraftedItemName(itemName)
    if itemName == "" or not BearMinimum or type(BearMinimum.CraftDatabase) ~= "table" then
        return nil
    end

    local craftDB = BearMinimum.CraftDatabase

    if type(craftDB.FindItemIndexes) == "function" then
        local ok, itemEntries = pcall(craftDB.FindItemIndexes, itemName)
        if ok and type(itemEntries) == "table" then
            for _, itemEntry in pairs(itemEntries) do
                local link = itemEntry and itemEntry.itemLink
                if type(link) == "string" and link ~= "" then
                    return link
                end
            end
        end
    end

    if type(craftDB.FindCraftersForItem) == "function" then
        local ok, results = pcall(craftDB.FindCraftersForItem, itemName)
        if ok and type(results) == "table" then
            for _, result in ipairs(results) do
                local link = result and result.itemLink
                if type(link) == "string" and link ~= "" then
                    return link
                end
            end
        end
    end

    return nil
end

local function ResolveItemLinkFromGameAPI(itemName)
    itemName = COS_CleanCraftedItemName(itemName)
    if itemName == "" then
        return nil
    end

    local ok, _, itemLink = pcall(C_Item.GetItemInfo, itemName)
    if ok and itemLink then
        return itemLink
    end

    local ok, _, itemLink = pcall(GetItemInfo, itemName)
    if ok and itemLink then
        return itemLink
    end

    local ok, itemID = pcall(C_Item.GetItemInfoInstant, itemName)
    if ok and itemID then
        if C_Item and type(C_Item.GetItemInfo) == "function" then
            local linkOk, _, itemLink = pcall(C_Item.GetItemInfo, itemID)
            if linkOk and itemLink then
                return itemLink
            end
        end

        if type(GetItemInfo) == "function" then
            local linkOk, _, itemLink = pcall(GetItemInfo, itemID)
            if linkOk and itemLink then
                return itemLink
            end
        end
    end

    return nil
end

function COS_ResolveItemLinkFromName(itemName)
    local rawText = tostring(itemName or "")
    local directLink = ExtractItemLinkFromText(rawText)
    if directLink then
        return directLink
    end

    local candidates = {}
    local function AddCandidate(value)
        value = COS_CleanCraftedItemName(value)
        if value ~= "" then
            candidates[#candidates + 1] = value
        end
    end

    AddCandidate(rawText)
    AddCandidate(itemName)

    local seen = {}
    for _, candidate in ipairs(candidates) do
        if not seen[candidate] then
            seen[candidate] = true

            local itemLink = ResolveItemLinkFromCraftDatabase(candidate) or ResolveItemLinkFromGameAPI(candidate)
            if itemLink then
                return itemLink
            end
        end
    end

    return nil
end

local function NormalizeChannels(channels)
    channels = channels or {}

    for _, channelName in ipairs(COS_ChannelNames) do
        if channels[channelName] == nil then
            channels[channelName] = false
        end
    end

    return channels
end

local function NormalizeKeywords(keywords)
    local normalized = {}
    local seen = {}

    for _, keyword in ipairs(keywords or {}) do
        keyword = Trim(keyword)
        local key = keyword:lower()

        if keyword ~= "" and not seen[key] then
            table.insert(normalized, keyword)
            seen[key] = true
        end
    end

    table.sort(normalized, function(a, b)
        return a:lower() < b:lower()
    end)

    return normalized
end


local function SortHistoryEventsForPrune(a, b)
    local at = tonumber(a and a.event and a.event.timestamp) or 0
    local bt = tonumber(b and b.event and b.event.timestamp) or 0
    if at ~= bt then
        return at < bt
    end

    local ao = tonumber(a and a.event and a.event.historyOrder) or tonumber(a and a.index) or 0
    local bo = tonumber(b and b.event and b.event.historyOrder) or tonumber(b and b.index) or 0
    if ao ~= bo then
        return ao < bo
    end

    return (tonumber(a and a.index) or 0) < (tonumber(b and b.index) or 0)
end

local function PruneCustomerHistoryRecord(record, cap)
    if type(record) ~= "table" or type(record.history) ~= "table" then
        return 0
    end

    cap = tonumber(cap) or CUSTOMER_HISTORY_EVENT_CAP
    if cap < 10 then
        cap = CUSTOMER_HISTORY_EVENT_CAP
    end

    local history = record.history
    local count = #history
    if count <= cap then
        return 0
    end

    local indexed = {}
    local maxOrder = tonumber(record.nextHistoryOrder) or 0
    for index, event in ipairs(history) do
        if type(event) == "table" then
            local order = tonumber(event.historyOrder)
            if not order or order <= 0 then
                order = index
                event.historyOrder = order
            end
            if order > maxOrder then
                maxOrder = order
            end
            indexed[#indexed + 1] = { event = event, index = index }
        end
    end

    if #indexed <= cap then
        return 0
    end

    table.sort(indexed, SortHistoryEventsForPrune)

    local removed = #indexed - cap
    for i = #history, 1, -1 do
        history[i] = nil
    end

    local startIndex = removed + 1
    for index = startIndex, #indexed do
        history[#history + 1] = indexed[index].event
    end

    record.nextHistoryOrder = math.max(maxOrder + 1, tonumber(record.nextHistoryOrder) or 0, #history + 1)
    record.historyRevision = (tonumber(record.historyRevision) or 0) + 1
    COS_MarkCustomerListCacheDirty()
    return removed
end

local function PruneCustomerHistoryProfile(profile, force)
    if type(profile) ~= "table" or type(profile.customerHistory) ~= "table" then
        return 0
    end

    if not force and tonumber(profile.customerHistoryPruneVersion) == CUSTOMER_HISTORY_PRUNE_VERSION then
        return 0
    end

    local removed = 0
    for _, record in pairs(profile.customerHistory) do
        removed = removed + PruneCustomerHistoryRecord(record, CUSTOMER_HISTORY_EVENT_CAP)
    end

    profile.customerHistoryPruneVersion = CUSTOMER_HISTORY_PRUNE_VERSION
    profile.customerHistoryEventCap = CUSTOMER_HISTORY_EVENT_CAP
    return removed
end

function COS_DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.OrderScout = BearMinimumDB.craft.OrderScout or {}
    return BearMinimumDB.craft.OrderScout
end

function COS_PruneCustomerHistoryStorage(force)
    local db = COS_DB()
    db.profiles = db.profiles or {}

    local removed = 0
    for _, profile in pairs(db.profiles) do
        removed = removed + PruneCustomerHistoryProfile(profile, force)
    end

    return removed
end

function COS_ProfileDB()
    local db = COS_DB()
    db.activeProfile = Trim(db.activeProfile)
    if db.activeProfile == "" then
        db.activeProfile = DEFAULT_PROFILE_NAME
    end

    db.profiles = db.profiles or {}
    db.profiles[db.activeProfile] = db.profiles[db.activeProfile] or {}

    local profile = db.profiles[db.activeProfile]
    if profile.enabled == nil then
        profile.enabled = profileDefaults.enabled
    end
    if profile.channels == nil then
        profile.channels = {}
        CopyDefaults(profileDefaults.channels, profile.channels)
    end
    if profile.keywords == nil then
        profile.keywords = CopyList(profileDefaults.keywords)
    end
    if profile.matchedMessages == nil then
        profile.matchedMessages = {}
    end
    if profile.classCache == nil then
        profile.classCache = {}
    end
    if profile.customerHistory == nil then
        profile.customerHistory = {}
    end
    if profile.completedCrafts == nil then
        profile.completedCrafts = {}
    end
    if profile.receivedCraftOrders == nil then
        profile.receivedCraftOrders = {}
    end
    if profile.pendingCraftOrderActivators == nil then
        profile.pendingCraftOrderActivators = {}
    end
    if profile.scannedCrafts == nil then
        profile.scannedCrafts = {}
    end
    if profile.craftRequestStats == nil then
        profile.craftRequestStats = {}
    end
    if profile.readyCraftAlerts == nil then
        profile.readyCraftAlerts = {}
    end
    if profile.maxMatchedMessages == nil then
        profile.maxMatchedMessages = MAX_MATCHED_MESSAGES
    end
    if profile.maxScannedCrafts == nil then
        profile.maxScannedCrafts = MAX_SCANNED_CRAFTS
    end
    if profile.duplicateWindowSeconds == nil then
        profile.duplicateWindowSeconds = DEFAULT_DUPLICATE_WINDOW_SECONDS
    end
    if profile.senderCooldownSeconds == nil then
        profile.senderCooldownSeconds = DEFAULT_SENDER_COOLDOWN_SECONDS
    end
    if profile.leadExpirationSeconds == nil then
        profile.leadExpirationSeconds = DEFAULT_LEAD_EXPIRATION_SECONDS
    end
    if profile.showLeadBanner == nil then
        profile.showLeadBanner = profileDefaults.showLeadBanner
    end
    if profile.leadBannerThrottleSeconds == nil then
        profile.leadBannerThrottleSeconds = profileDefaults.leadBannerThrottleSeconds
    end
    if profile.playLeadSound == nil then
        profile.playLeadSound = profileDefaults.playLeadSound
    end
    if profile.leadSoundKey == nil or profile.leadSoundKey == "" then
        profile.leadSoundKey = profileDefaults.leadSoundKey
    end
    if profile.leadSoundKey == "NONE" then
        profile.playLeadSound = false
    end
    if profile.leadSoundThrottleSeconds == nil then
        profile.leadSoundThrottleSeconds = profileDefaults.leadSoundThrottleSeconds
    end
    if profile.leadBannerDurationSeconds == nil then
        profile.leadBannerDurationSeconds = profileDefaults.leadBannerDurationSeconds
    end
    if profile.visuallySuppressBearMinimumChat == nil then
        profile.visuallySuppressBearMinimumChat = profileDefaults.visuallySuppressBearMinimumChat
    end
    if profile.socialStatusMode == nil or profile.socialStatusMode == "" then
        profile.socialStatusMode = profileDefaults.socialStatusMode
    end

    profile.channels = NormalizeChannels(profile.channels or {})
    profile.keywords = NormalizeKeywords(profile.keywords or {})

    return profile
end

function COS_CharacterDB()
    local db = COS_DB()
    db.characters = db.characters or {}

    local key = GetCharacterKey()
    db.characters[key] = db.characters[key] or {
        profile = db.activeProfile or DEFAULT_PROFILE_NAME,
    }

    return db.characters[key]
end

function COS_InitDB()
    CopyDefaults(defaults, COS_DB())
    local db = COS_DB()
    db.version = 1
    db.profiles = db.profiles or {}
    db.profiles[DEFAULT_PROFILE_NAME] = db.profiles[DEFAULT_PROFILE_NAME] or {}

    local profile = COS_ProfileDB()
    if BearMinimum_OrderScout_PruneCraftScanArchive then
        BearMinimum_OrderScout_PruneCraftScanArchive(profile)
    end
    COS_CharacterDB()
    COS_PruneCustomerHistoryStorage(false)

    if COS_CacheCurrentPlayerClassAliases then
        COS_CacheCurrentPlayerClassAliases()
    end

    if COS_MarkKeywordCacheDirty then
        COS_MarkKeywordCacheDirty()
    end
end

function COS_NormalizeKeyword(keyword)
    return Trim(keyword)
end

local function NormalizePlayerKey(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    return name:lower()
end

local function NormalizePlayerRealmKey(realm)
    realm = Trim(realm):lower():gsub("%s+", "")
    return realm
end

local function NormalizePlayerToonKey(toon)
    toon = Trim(toon):lower()
    return toon
end

local function AddUniquePlayerClassAlias(aliases, seen, value)
    value = Trim(value):lower()
    if value == "" or seen[value] then
        return
    end

    seen[value] = true
    aliases[#aliases + 1] = value
end

local function BuildPlayerClassCacheAliases(name)
    local aliases = {}
    local seen = {}
    local raw = Trim(name)
    if raw == "" then
        return aliases
    end

    AddUniquePlayerClassAlias(aliases, seen, raw)

    local realmFirst, toonFromCharacterKey = raw:match("^(.+)%s+%-%s+(.+)$")
    if realmFirst and toonFromCharacterKey then
        local realmKey = NormalizePlayerRealmKey(realmFirst)
        local toonKey = NormalizePlayerToonKey(toonFromCharacterKey)
        AddUniquePlayerClassAlias(aliases, seen, toonKey)
        if toonKey ~= "" and realmKey ~= "" then
            AddUniquePlayerClassAlias(aliases, seen, toonKey .. "-" .. realmKey)
            AddUniquePlayerClassAlias(aliases, seen, realmKey .. " - " .. toonKey)
        end
        return aliases
    end

    local toonFirst, realmFromFullName = raw:match("^([^%-]+)%-(.+)$")
    if toonFirst and realmFromFullName then
        local toonKey = NormalizePlayerToonKey(toonFirst)
        local realmKey = NormalizePlayerRealmKey(realmFromFullName)
        AddUniquePlayerClassAlias(aliases, seen, toonKey)
        if toonKey ~= "" and realmKey ~= "" then
            AddUniquePlayerClassAlias(aliases, seen, toonKey .. "-" .. realmKey)
            AddUniquePlayerClassAlias(aliases, seen, realmKey .. " - " .. toonKey)
        end
    end

    return aliases
end

local function GetPlayerClassCacheBaseName(name)
    local raw = Trim(name)
    if raw == "" then
        return ""
    end

    local _, toonFromCharacterKey = raw:match("^(.+)%s+%-%s+(.+)$")
    if toonFromCharacterKey then
        return NormalizePlayerToonKey(toonFromCharacterKey)
    end

    local toonFirst = raw:match("^([^%-]+)%-.+$")
    if toonFirst then
        return NormalizePlayerToonKey(toonFirst)
    end

    return NormalizePlayerToonKey(raw)
end

local function NormalizeClassToken(classToken)
    classToken = Trim(classToken):upper():gsub("%s+", "")
    if classToken == "" then
        return nil
    end

    if COS_KNOWN_CLASS_TOKENS[classToken] then
        return classToken
    end

    return nil
end

function COS_NormalizePlayerClassToken(classToken)
    return NormalizeClassToken(classToken)
end

local playerClassBaseIndexByCache = setmetatable({}, { __mode = "k" })

local function InvalidatePlayerClassBaseIndex(cache)
    if type(cache) == "table" then
        playerClassBaseIndexByCache[cache] = nil
    end
end

local function GetPlayerClassBaseIndex(cache)
    local index = playerClassBaseIndexByCache[cache]
    if index then
        return index
    end

    index = {}
    for cachedName, cachedClass in pairs(cache) do
        local baseName = GetPlayerClassCacheBaseName(cachedName)
        local normalizedClass = NormalizeClassToken(cachedClass)
        if baseName ~= "" and normalizedClass then
            local existing = index[baseName]
            if existing == nil then
                index[baseName] = normalizedClass
            elseif existing ~= normalizedClass then
                index[baseName] = false
            end
        end
    end

    playerClassBaseIndexByCache[cache] = index
    return index
end

local function ResolveClassFromCacheByAlias(cache, name)
    if type(cache) ~= "table" then
        return nil
    end

    for _, alias in ipairs(BuildPlayerClassCacheAliases(name)) do
        local classToken = NormalizeClassToken(cache[alias])
        if classToken then
            return classToken
        end
    end

    local baseName = GetPlayerClassCacheBaseName(name)
    if baseName == "" then
        return nil
    end

    local matchedClass = GetPlayerClassBaseIndex(cache)[baseName]
    if matchedClass == false then
        return nil
    end
    return matchedClass
end

local function CacheClassAlias(cache, alias, classToken, force)
    alias = Trim(alias):lower()
    classToken = NormalizeClassToken(classToken)
    if type(cache) ~= "table" or alias == "" or not classToken then
        return
    end

    local existing = NormalizeClassToken(cache[alias])
    if force or not existing or existing == classToken then
        if existing ~= classToken then
            cache[alias] = classToken
            InvalidatePlayerClassBaseIndex(cache)
        end
    end
end

local function GetClassColorString(classToken)
    classToken = NormalizeClassToken(classToken)
    if not classToken then
        return nil
    end

    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
    if color and color.colorStr then
        return color.colorStr
    end

    if color and color.r and color.g and color.b then
        return string.format("ff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)
    end

    if CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classToken] and CUSTOM_CLASS_COLORS[classToken].colorStr then
        return CUSTOM_CLASS_COLORS[classToken].colorStr
    end

    return nil
end

function COS_CachePlayerClass(name, classToken)
    local profile = COS_ProfileDB()
    profile.classCache = profile.classCache or {}

    local key = NormalizePlayerKey(name)
    classToken = NormalizeClassToken(classToken)
    if key == "" or not classToken then
        return nil
    end

    CacheClassAlias(profile.classCache, key, classToken, true)
    for _, alias in ipairs(BuildPlayerClassCacheAliases(name)) do
        CacheClassAlias(profile.classCache, alias, classToken, alias == key)
    end

    return classToken
end

function COS_CacheCurrentPlayerClassAliases()
    local classToken = GetCurrentClassToken()
    if not classToken then
        return nil
    end

    local name = UnitName and UnitName("player") or ""
    local realm = GetRealmName and GetRealmName() or ""
    name = Trim(name)
    realm = Trim(realm)
    if name == "" then
        return nil
    end

    COS_CachePlayerClass(name, classToken)
    COS_CachePlayerClass(COS_BuildPlayerFullName(name, realm), classToken)
    COS_CachePlayerClass(GetCharacterKey(), classToken)

    return classToken
end

function COS_GetCachedPlayerClass(name)
    local db = BearMinimumDB.craft and BearMinimumDB.craft.OrderScout
    if not db then
        return nil
    end

    local activeProfile = db.activeProfile or DEFAULT_PROFILE_NAME
    local profile = db.profiles and db.profiles[activeProfile]
    local cache = profile and profile.classCache
    if not cache then
        return nil
    end

    return ResolveClassFromCacheByAlias(cache, name)
end

function COS_FormatPlayerNameWithClassColor(name, classToken)
    name = Trim(name)
    if name == "" then
        name = "Unknown"
    end

    classToken = NormalizeClassToken(classToken) or COS_GetCachedPlayerClass(name)
    local colorString = GetClassColorString(classToken)
    if colorString then
        return "|c" .. colorString .. name .. "|r"
    end

    return "|cffffd100" .. name .. "|r"
end


local COS_RecordCustomerHistoryEvent

local function NormalizeCustomerKey(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    return name:lower()
end

local function NormalizeBaseCustomerKey(name)
    local key = NormalizeCustomerKey(name)
    if key == "" then
        return ""
    end

    return key:match("^([^%-]+)") or key
end

local function EnsureCustomerLookupCache(profile)
    profile = type(profile) == "table" and profile or COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    if customerLookupCache.revision == customerListCache.revision then
        return
    end

    local baseNameToName = {}
    local bnetRecordByExactKey = {}
    local bnetRecordByBaseKey = {}

    local function IndexBNetAlias(value, record)
        local exactKey = NormalizeCustomerKey(value)
        if exactKey ~= "" and not bnetRecordByExactKey[exactKey] then
            bnetRecordByExactKey[exactKey] = record
        end

        local baseKey = NormalizeBaseCustomerKey(value)
        if baseKey ~= "" and not bnetRecordByBaseKey[baseKey] then
            bnetRecordByBaseKey[baseKey] = record
        end
    end

    for _, record in pairs(profile.customerHistory) do
        if type(record) == "table" then
            local recordName = Trim(record.name or "")
            local baseKey = NormalizeBaseCustomerKey(recordName)
            if baseKey ~= "" and recordName ~= "" and not baseNameToName[baseKey] then
                baseNameToName[baseKey] = recordName
            end

            IndexBNetAlias(record.bnetFullName, record)
            IndexBNetAlias(record.bnetDisplayName, record)

            local characterName = Trim(record.bnetCharacterName or "")
            if characterName ~= "" then
                local builtName = COS_BuildPlayerFullName and COS_BuildPlayerFullName(characterName, record.bnetRealmName) or characterName
                IndexBNetAlias(builtName, record)
            end
        end
    end

    customerLookupCache.revision = customerListCache.revision
    customerLookupCache.baseNameToName = baseNameToName
    customerLookupCache.bnetRecordByExactKey = bnetRecordByExactKey
    customerLookupCache.bnetRecordByBaseKey = bnetRecordByBaseKey
end

local function ResolveStoredCustomerName(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local exactKey = NormalizeCustomerKey(name)
    local exactRecord = profile.customerHistory[exactKey]
    if exactRecord and exactRecord.name and exactRecord.name ~= "" then
        return exactRecord.name
    end

    local baseKey = NormalizeBaseCustomerKey(name)
    if baseKey ~= "" then
        EnsureCustomerLookupCache(profile)
        return customerLookupCache.baseNameToName[baseKey] or name
    end

    return name
end

function COS_ResolveCustomerName(name)
    return ResolveStoredCustomerName(name)
end

function BearMinimum_OrderScout_StripSimpleChatMarkup(text)
    return COS_StripSimpleChatMarkup(text)
end

function BearMinimum_OrderScout_NormalizeCustomerKey(name)
    return NormalizeCustomerKey(name)
end

function BearMinimum_OrderScout_NormalizeBaseCustomerKey(name)
    return NormalizeBaseCustomerKey(name)
end

function BearMinimum_OrderScout_ResolveStoredCustomerName(name)
    return ResolveStoredCustomerName(name)
end

function BearMinimum_OrderScout_MarkCustomerListCacheDirty()
    COS_MarkCustomerListCacheDirty()
end


local function CustomerNamesMatch(leftName, rightName)
    local leftKey = NormalizeCustomerKey(leftName)
    local rightKey = NormalizeCustomerKey(rightName)
    if leftKey == "" or rightKey == "" then
        return false
    end

    if leftKey == rightKey then
        return true
    end

    local leftBase = NormalizeBaseCustomerKey(leftName)
    local rightBase = NormalizeBaseCustomerKey(rightName)
    return leftBase ~= "" and rightBase ~= "" and leftBase == rightBase
end

local function FindBNetCustomerRecordByFullName(fullName)
    fullName = Trim(fullName)
    if fullName == "" then
        return nil
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}
    EnsureCustomerLookupCache(profile)

    local exactKey = NormalizeCustomerKey(fullName)
    if exactKey ~= "" and customerLookupCache.bnetRecordByExactKey[exactKey] then
        return customerLookupCache.bnetRecordByExactKey[exactKey]
    end

    local baseKey = NormalizeBaseCustomerKey(fullName)
    if baseKey ~= "" then
        return customerLookupCache.bnetRecordByBaseKey[baseKey]
    end

    return nil
end

function COS_FindCustomerByBNetFullName(fullName)
    return FindBNetCustomerRecordByFullName(fullName)
end

local function BuildBearMinimumRecordListToken(list)
    list = type(list) == "table" and list or {}
    local first = list[1]
    local last = list[#list]
    return table.concat({
        tostring(#list),
        Trim(first and first.id),
        tostring(tonumber(first and first.timestamp) or 0),
        Trim(last and last.id),
        tostring(tonumber(last and last.timestamp) or 0),
    }, "|")
end

function COS_GetCompletedCraftListToken()
    local profile = COS_ProfileDB()
    profile.completedCrafts = profile.completedCrafts or {}
    return BuildBearMinimumRecordListToken(profile.completedCrafts)
end

local function EnsureCompletedCraftLookupCache(profile)
    profile = type(profile) == "table" and profile or COS_ProfileDB()
    profile.completedCrafts = profile.completedCrafts or {}

    local token = BuildBearMinimumRecordListToken(profile.completedCrafts)
    if completedCraftLookupCache.token == token and completedCraftLookupCache.sorted then
        return
    end

    local sorted = {}
    for _, craft in ipairs(profile.completedCrafts) do
        if craft then
            table.insert(sorted, craft)
        end
    end

    table.sort(sorted, function(a, b)
        return (tonumber(a.timestamp) or 0) > (tonumber(b.timestamp) or 0)
    end)

    local byExactKey = {}
    local byBaseKey = {}
    local function AddIndexedCraft(index, key, craft)
        if key == "" then
            return
        end
        local list = index[key]
        if not list then
            list = {}
            index[key] = list
        end
        table.insert(list, craft)
    end

    for _, craft in ipairs(sorted) do
        local indexedKeys = {}
        local function IndexName(value)
            local exactKey = NormalizeCustomerKey(value)
            if exactKey ~= "" and not indexedKeys["e:" .. exactKey] then
                indexedKeys["e:" .. exactKey] = true
                AddIndexedCraft(byExactKey, exactKey, craft)
            end

            local baseKey = NormalizeBaseCustomerKey(value)
            if baseKey ~= "" and not indexedKeys["b:" .. baseKey] then
                indexedKeys["b:" .. baseKey] = true
                AddIndexedCraft(byBaseKey, baseKey, craft)
            end
        end

        IndexName(craft.customerName or craft.name)
        IndexName(craft.customerRecordName)
        IndexName(craft.bnetFullName)
    end

    completedCraftLookupCache.token = token
    completedCraftLookupCache.sorted = sorted
    completedCraftLookupCache.byExactKey = byExactKey
    completedCraftLookupCache.byBaseKey = byBaseKey
end

function COS_GetCompletedCraftList()
    local profile = COS_ProfileDB()
    EnsureCompletedCraftLookupCache(profile)
    return CopyList(completedCraftLookupCache.sorted)
end

function COS_GetCompletedCraftsForCustomer(customerName)
    local requestedCustomerName = Trim(customerName)
    customerName = NormalizeCustomerKey(requestedCustomerName)
    if customerName == "" then
        return {}
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}
    EnsureCompletedCraftLookupCache(profile)

    local requestedRecord = profile.customerHistory[customerName]
    if not requestedRecord then
        requestedRecord = FindBNetCustomerRecordByFullName(requestedCustomerName)
    end

    local aliases = {}
    local function AddAlias(value)
        value = Trim(value)
        if value ~= "" then
            aliases[value] = true
        end
    end

    AddAlias(requestedCustomerName)
    if type(requestedRecord) == "table" then
        AddAlias(requestedRecord.name)
        AddAlias(requestedRecord.bnetFullName)
        AddAlias(requestedRecord.bnetDisplayName)
        if Trim(requestedRecord.bnetCharacterName) ~= "" then
            AddAlias(COS_BuildPlayerFullName and COS_BuildPlayerFullName(requestedRecord.bnetCharacterName, requestedRecord.bnetRealmName) or requestedRecord.bnetCharacterName)
        end
    end

    local list = {}
    local seen = {}
    local function AddIndexedList(indexedList)
        for _, craft in ipairs(indexedList or {}) do
            if not seen[craft] then
                seen[craft] = true
                table.insert(list, craft)
            end
        end
    end

    for alias in pairs(aliases) do
        AddIndexedList(completedCraftLookupCache.byExactKey[NormalizeCustomerKey(alias)])
        AddIndexedList(completedCraftLookupCache.byBaseKey[NormalizeBaseCustomerKey(alias)])
    end

    table.sort(list, function(a, b)
        return (tonumber(a.timestamp) or 0) > (tonumber(b.timestamp) or 0)
    end)

    return list
end


local ORDER_SENT_ACTIVATOR_RETENTION_SECONDS = 48 * 60 * 60
local ORDER_SENT_ACTIVATOR_CONSUMED_RETENTION_SECONDS = 7 * 24 * 60 * 60
local ORDER_SENT_ACTIVATOR_MAX = 200
local ORDER_SENT_ACTIVATOR_BACKFILL_VERSION = 1

local function NormalizeCraftOrderItemKey(value)
    local cleaned = COS_CleanCraftedItemName(value)
    if cleaned == "" then
        cleaned = Trim(value)
    end
    if BearMinimum_OrderScout_NormalizeAnalyticsKey then
        return BearMinimum_OrderScout_NormalizeAnalyticsKey(cleaned)
    end
    return cleaned:lower():gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
end

local function CraftOrderItemsMatch(leftOrder, rightOrder)
    local leftKey = NormalizeCraftOrderItemKey((leftOrder and (leftOrder.itemName or leftOrder.itemLink or leftOrder.item)) or "")
    local rightKey = NormalizeCraftOrderItemKey((rightOrder and (rightOrder.itemName or rightOrder.itemLink or rightOrder.item)) or "")
    if leftKey == "" or rightKey == "" then
        return true
    end
    return leftKey == rightKey
end

local function CraftOrderCustomersMatch(order, craft)
    if type(order) ~= "table" or type(craft) ~= "table" then
        return false
    end

    local orderName = order.customerName or order.name
    return CustomerNamesMatch(orderName, craft.customerName)
        or CustomerNamesMatch(orderName, craft.customerRecordName)
        or CustomerNamesMatch(orderName, craft.bnetFullName)
        or CustomerNamesMatch(orderName, craft.bnetDisplayName)
end

local function PrunePendingCraftOrderActivators(profile, now)
    profile.pendingCraftOrderActivators = profile.pendingCraftOrderActivators or {}
    now = tonumber(now) or (time and time() or 0)

    for index = #profile.pendingCraftOrderActivators, 1, -1 do
        local activator = profile.pendingCraftOrderActivators[index]
        local timestampValue = tonumber(activator and activator.timestamp) or 0
        local age = timestampValue > 0 and (now - timestampValue) or 0
        local retention = activator and activator.consumed and ORDER_SENT_ACTIVATOR_CONSUMED_RETENTION_SECONDS or ORDER_SENT_ACTIVATOR_RETENTION_SECONDS
        if type(activator) ~= "table" or (age > retention) then
            table.remove(profile.pendingCraftOrderActivators, index)
        end
    end

    while #profile.pendingCraftOrderActivators > ORDER_SENT_ACTIVATOR_MAX do
        table.remove(profile.pendingCraftOrderActivators)
    end
end

local function FindReceivedCraftOrderByID(profile, id)
    id = Trim(id)
    if id == "" then
        return nil
    end

    for _, order in ipairs(profile.receivedCraftOrders or {}) do
        if type(order) == "table" and Trim(order.id) == id then
            return order
        end
    end
    return nil
end

local function FindReceivedCraftOrderForActivator(profile, activator, craft)
    if type(profile) ~= "table" or type(activator) ~= "table" then
        return nil
    end

    local activatorID = Trim(activator.id)
    local craftID = Trim(craft and craft.id)
    for _, order in ipairs(profile.receivedCraftOrders or {}) do
        if type(order) == "table" then
            if activatorID ~= "" and Trim(order.sentActivatorID) == activatorID then
                return order
            end
            if craftID ~= "" and Trim(order.completedCraftID) == craftID then
                return order
            end
        end
    end
    return nil
end

local function FindPendingCraftOrderActivatorForCraft(profile, craft)
    if type(profile) ~= "table" or type(craft) ~= "table" then
        return nil
    end

    profile.pendingCraftOrderActivators = profile.pendingCraftOrderActivators or {}
    local craftTime = tonumber(craft.timestamp) or (time and time() or 0)
    for _, activator in ipairs(profile.pendingCraftOrderActivators) do
        if type(activator) == "table" and not activator.consumed then
            local activatorTime = tonumber(activator.timestamp) or 0
            if activatorTime > 0 and craftTime >= activatorTime and (craftTime - activatorTime) <= ORDER_SENT_ACTIVATOR_RETENTION_SECONDS then
                if CraftOrderCustomersMatch(activator, craft) and CraftOrderItemsMatch(activator, craft) then
                    return activator
                end
            end
        end
    end
    return nil
end

local function CompletePendingCraftOrderForCraft(profile, craft)
    local activator = FindPendingCraftOrderActivatorForCraft(profile, craft)
    if not activator then
        return nil
    end

    activator.consumed = true
    activator.completedAt = tonumber(craft.timestamp) or (time and time() or 0)
    activator.completedCraftID = craft.id

    local existingOrder = FindReceivedCraftOrderForActivator(profile, activator, craft)
    if existingOrder then
        activator.orderID = existingOrder.id
        craft.orderTakenBy = existingOrder.crafter
        craft.orderTakenAt = existingOrder.timestamp
        craft.linkedOrderID = existingOrder.id
        return existingOrder
    end

    local order = COS_RecordReceivedCraftOrder({
        id = "sentorder:" .. tostring(craft.id or activator.id or activator.completedAt),
        customerName = craft.customerRecordName or craft.customerName or activator.customerName,
        itemName = craft.itemName ~= "" and craft.itemName or activator.itemName,
        itemLink = craft.itemLink or activator.itemLink,
        timestamp = tonumber(activator.timestamp) or activator.completedAt,
        crafter = activator.crafter,
        crafterClass = activator.crafterClass,
        source = "sent_activator_completed_craft",
        sentActivatorID = activator.id,
        completedCraftID = craft.id,
        completedAt = activator.completedAt,
        readyText = activator.readyText,
        leadID = activator.leadID,
    })

    if order then
        activator.orderID = order.id
        craft.orderTakenBy = order.crafter
        craft.orderTakenAt = order.timestamp
        craft.linkedOrderID = order.id
    end

    return order
end

local function BackfillSentActivatorCompletedCraftOrders(profile)
    if type(profile) ~= "table" or (tonumber(profile.sentActivatorOrderBackfillVersion) or 0) >= ORDER_SENT_ACTIVATOR_BACKFILL_VERSION then
        return
    end

    profile.sentActivatorOrderBackfillVersion = ORDER_SENT_ACTIVATOR_BACKFILL_VERSION
    profile.completedCrafts = profile.completedCrafts or {}
    profile.customerHistory = profile.customerHistory or {}

    local words = { done = true, listed = true, sent = true, submitted = true }
    local blockers = { cancel = true, cancelled = true, cant = true, cannot = true, dont = true, later = true, ["no"] = true, ["not"] = true, wait = true }
    local activatorsByCustomer = {}

    local function IsActivatorMessage(message)
        local text = tostring(message or ""):lower():gsub("[’`´]", "'")
        local found = false
        for word in text:gmatch("[%a']+") do
            local compact = word:gsub("'", "")
            if blockers[compact] then
                return false
            end
            found = found or words[compact] == true
        end
        return found
    end

    local function AddActivatorKey(key, activator)
        key = NormalizeCustomerKey(key)
        if key == "" then
            return
        end
        activatorsByCustomer[key] = activatorsByCustomer[key] or {}
        table.insert(activatorsByCustomer[key], activator)
    end

    for _, record in pairs(profile.customerHistory) do
        if type(record) == "table" and type(record.history) == "table" then
            for _, event in ipairs(record.history) do
                if type(event) == "table" and event.type == "whisper_in" and IsActivatorMessage(event.message) then
                    local timestampValue = tonumber(event.timestamp) or 0
                    local sourceCharacter = Trim(event.sourceCharacter)
                    if timestampValue > 0 and sourceCharacter ~= "" then
                        local activator = {
                            id = event.id or ("historysent:" .. tostring(timestampValue) .. ":" .. tostring(record.name)),
                            customerName = record.name,
                            timestamp = timestampValue,
                            crafter = sourceCharacter,
                            crafterClass = COS_GetCachedPlayerClass and COS_GetCachedPlayerClass(sourceCharacter) or nil,
                            readyText = event.message,
                        }
                        AddActivatorKey(record.name, activator)
                        AddActivatorKey(record.bnetFullName, activator)
                        AddActivatorKey(record.bnetDisplayName, activator)
                        AddActivatorKey(NormalizeBaseCustomerKey(record.name), activator)
                    end
                end
            end
        end
    end

    for _, list in pairs(activatorsByCustomer) do
        table.sort(list, function(a, b)
            return (tonumber(a.timestamp) or 0) > (tonumber(b.timestamp) or 0)
        end)
    end

    local function FindActivatorForCraft(craft)
        local craftTime = tonumber(craft and craft.timestamp) or 0
        if craftTime <= 0 then
            return nil
        end

        local keys = {
            NormalizeCustomerKey(craft.customerName),
            NormalizeCustomerKey(craft.customerRecordName),
            NormalizeBaseCustomerKey(craft.customerName),
            NormalizeBaseCustomerKey(craft.customerRecordName),
        }
        for _, key in ipairs(keys) do
            for _, activator in ipairs(activatorsByCustomer[key] or {}) do
                local activatorTime = tonumber(activator.timestamp) or 0
                if not activator.used and activatorTime <= craftTime and (craftTime - activatorTime) <= ORDER_SENT_ACTIVATOR_RETENTION_SECONDS then
                    return activator
                end
            end
        end
        return nil
    end

    for _, craft in ipairs(profile.completedCrafts) do
        if type(craft) == "table" and not FindReceivedCraftOrderForActivator(profile, { id = "" }, craft) then
            local activator = FindActivatorForCraft(craft)
            if activator then
                activator.used = true
                local order = COS_RecordReceivedCraftOrder({
                    id = "sentorder:backfill:" .. tostring(craft.id or activator.id),
                    customerName = craft.customerRecordName or craft.customerName or activator.customerName,
                    itemName = craft.itemName,
                    itemLink = craft.itemLink,
                    timestamp = activator.timestamp,
                    crafter = activator.crafter,
                    crafterClass = activator.crafterClass,
                    source = "sent_activator_completed_craft",
                    sentActivatorID = activator.id,
                    completedCraftID = craft.id,
                    completedAt = craft.timestamp,
                    readyText = activator.readyText,
                })
                if order then
                    craft.linkedOrderID = order.id
                end
            end
        end
    end
end

function COS_RecordReceivedCraftOrder(orderData)
    orderData = orderData or {}
    local profile = COS_ProfileDB()
    profile.receivedCraftOrders = profile.receivedCraftOrders or {}

    local requestedID = Trim(orderData.id)
    local existing = FindReceivedCraftOrderByID(profile, requestedID)
    if existing then
        return existing
    end

    if Trim(orderData.sentActivatorID) ~= "" then
        for _, order in ipairs(profile.receivedCraftOrders) do
            if type(order) == "table" and Trim(order.sentActivatorID) == Trim(orderData.sentActivatorID) then
                return order
            end
        end
    end

    local timestampValue = tonumber(orderData.timestamp) or (time and time() or 0)
    local rawCustomerName = orderData.customerName or orderData.name
    local customerName = ResolveStoredCustomerName(rawCustomerName)
    local itemSource = orderData.itemName or orderData.item or orderData.link or orderData.itemLink
    local itemName = COS_CleanCraftedItemName(itemSource)
    local itemLink = COS_ResolveItemLinkFromName(orderData.itemLink or orderData.link or itemSource or itemName)
    itemLink = itemLink or COS_ResolveItemLinkFromName(itemName)

    local order = {
        id = orderData.id or ("received:" .. tostring(timestampValue) .. ":" .. tostring(#profile.receivedCraftOrders + 1)),
        customerName = customerName,
        itemName = itemName,
        itemLink = itemLink,
        timestamp = timestampValue,
        crafter = orderData.crafter or GetCurrentCharacterName(),
        crafterClass = orderData.crafterClass or GetCurrentClassToken(),
        source = orderData.source or "personal_crafting_order_received",
        sentActivatorID = orderData.sentActivatorID,
        completedCraftID = orderData.completedCraftID,
        completedAt = tonumber(orderData.completedAt),
        readyText = orderData.readyText,
        leadID = orderData.leadID,
    }

    table.insert(profile.receivedCraftOrders, 1, order)
    while #profile.receivedCraftOrders > 500 do
        table.remove(profile.receivedCraftOrders)
    end

    return order
end

function COS_RecordCustomerOrderSentActivator(orderData)
    orderData = orderData or {}
    local profile = COS_ProfileDB()
    profile.pendingCraftOrderActivators = profile.pendingCraftOrderActivators or {}

    local timestampValue = tonumber(orderData.timestamp) or (time and time() or 0)
    local customerName = ResolveStoredCustomerName(orderData.customerName or orderData.name)
    local itemSource = orderData.itemName or orderData.item or orderData.itemLink or orderData.link
    local itemName = COS_CleanCraftedItemName(itemSource)
    local itemLink = COS_ResolveItemLinkFromName(orderData.itemLink or orderData.link or itemSource or itemName)
    itemLink = itemLink or COS_ResolveItemLinkFromName(itemName)

    if customerName == "" then
        return nil
    end

    local currentCrafter = orderData.crafter or GetCurrentCharacterName()
    local candidate = {
        customerName = customerName,
        itemName = itemName,
        itemLink = itemLink,
        crafter = currentCrafter,
    }

    PrunePendingCraftOrderActivators(profile, timestampValue)
    for _, activator in ipairs(profile.pendingCraftOrderActivators) do
        if type(activator) == "table" and not activator.consumed then
            local age = timestampValue - (tonumber(activator.timestamp) or 0)
            if age >= 0 and age <= 90 and CraftOrderCustomersMatch(activator, candidate) and CraftOrderItemsMatch(activator, candidate) and Trim(activator.crafter) == Trim(currentCrafter) then
                activator.timestamp = timestampValue
                activator.readyText = Trim(orderData.readyText or orderData.message or activator.readyText)
                activator.leadID = orderData.leadID or activator.leadID
                return activator
            end
        end
    end

    local activator = {
        id = orderData.id or ("sentactivator:" .. tostring(timestampValue) .. ":" .. tostring(#profile.pendingCraftOrderActivators + 1)),
        customerName = customerName,
        itemName = itemName,
        itemLink = itemLink,
        timestamp = timestampValue,
        crafter = currentCrafter,
        crafterClass = orderData.crafterClass or GetCurrentClassToken(),
        profession = orderData.profession,
        routeToon = orderData.routeToon,
        source = orderData.source or "customer_sent_activator",
        readyText = Trim(orderData.readyText or orderData.message),
        leadID = orderData.leadID,
        conversationType = orderData.conversationType,
        replyTransport = orderData.replyTransport,
        bnSenderID = orderData.bnSenderID,
        bnetDisplayName = orderData.bnetDisplayName,
        bnetFullName = orderData.bnetFullName,
    }

    table.insert(profile.pendingCraftOrderActivators, 1, activator)
    PrunePendingCraftOrderActivators(profile, timestampValue)
    return activator
end

function COS_GetReceivedCraftOrderListToken()
    local profile = COS_ProfileDB()
    profile.receivedCraftOrders = profile.receivedCraftOrders or {}
    BackfillSentActivatorCompletedCraftOrders(profile)
    return BuildBearMinimumRecordListToken(profile.receivedCraftOrders)
end

function COS_GetReceivedCraftOrderList()
    local profile = COS_ProfileDB()
    profile.receivedCraftOrders = profile.receivedCraftOrders or {}
    BackfillSentActivatorCompletedCraftOrders(profile)

    local rows = {}
    for _, order in ipairs(profile.receivedCraftOrders) do
        rows[#rows + 1] = order
    end
    return rows
end

function COS_RecordCompletedCraft(craftData)
    craftData = craftData or {}
    local profile = COS_ProfileDB()
    profile.completedCrafts = profile.completedCrafts or {}

    local timestampValue = tonumber(craftData.timestamp) or (time and time() or 0)
    local rawCustomerName = craftData.customerName or craftData.name
    local customerName = ResolveStoredCustomerName(rawCustomerName)
    local linkedBNetRecord = FindBNetCustomerRecordByFullName(customerName) or FindBNetCustomerRecordByFullName(rawCustomerName)
    local historyCustomerName = linkedBNetRecord and linkedBNetRecord.name or customerName
    local itemSource = craftData.itemName or craftData.item or craftData.link or craftData.itemLink
    local itemName = COS_CleanCraftedItemName(itemSource)
    local itemLink = COS_ResolveItemLinkFromName(craftData.itemLink or craftData.link or itemSource or itemName)
    itemLink = itemLink or COS_ResolveItemLinkFromName(itemName)

    if customerName == "" and itemName == "" then
        return nil
    end

    local craft = {
        id = craftData.id or ("craft:" .. tostring(timestampValue) .. ":" .. tostring(#profile.completedCrafts + 1)),
        customerName = customerName,
        customerRecordName = historyCustomerName ~= customerName and historyCustomerName or nil,
        customerClass = craftData.customerClass or COS_GetCachedPlayerClass(customerName),
        itemName = itemName,
        itemLink = itemLink,
        timestamp = timestampValue,
        commission = craftData.commission or craftData.price or "",
        crafter = craftData.crafter or GetCurrentCharacterName(),
        crafterClass = craftData.crafterClass or GetCurrentClassToken(),
        profession = craftData.profession,
        source = craftData.source,
        conversationType = linkedBNetRecord and "bnet" or craftData.conversationType,
        replyTransport = linkedBNetRecord and "bnet" or craftData.replyTransport,
        bnSenderID = linkedBNetRecord and linkedBNetRecord.bnSenderID or craftData.bnSenderID,
        bnetDisplayName = linkedBNetRecord and linkedBNetRecord.bnetDisplayName or craftData.bnetDisplayName,
        bnetFullName = linkedBNetRecord and linkedBNetRecord.bnetFullName or craftData.bnetFullName,
    }

    if craft.crafter and craft.crafterClass and COS_CachePlayerClass then
        COS_CachePlayerClass(craft.crafter, craft.crafterClass)
    end

    table.insert(profile.completedCrafts, 1, craft)

    while #profile.completedCrafts > 500 do
        table.remove(profile.completedCrafts)
    end

    local linkedOrder = CompletePendingCraftOrderForCraft(profile, craft)
    if linkedOrder then
        craft.linkedOrderID = linkedOrder.id
    end

    if historyCustomerName ~= "" then
        profile.customerHistory = profile.customerHistory or {}
        local customerKey = NormalizeCustomerKey(historyCustomerName)
        local record = profile.customerHistory[customerKey] or linkedBNetRecord or {
            name = historyCustomerName,
            firstSeenTime = timestampValue,
            contacted = false,
            customerReplied = false,
            contactCount = 0,
            leadCount = 0,
        }

        record.name = record.name or historyCustomerName
        record.lastSeenTime = math.max(tonumber(record.lastSeenTime) or 0, timestampValue)
        record.lastCraftTime = timestampValue
        record.craftCount = (tonumber(record.craftCount) or 0) + 1
        record.lastCraftItemName = itemName
        record.lastCraftCustomerName = customerName
        record.lastCraftCommission = craft.commission
        if linkedBNetRecord then
            record.conversationType = record.conversationType or "bnet"
            record.replyTransport = record.replyTransport or "bnet"
            record.bnSenderID = record.bnSenderID or linkedBNetRecord.bnSenderID
            record.bnetDisplayName = record.bnetDisplayName or linkedBNetRecord.bnetDisplayName
            record.bnetFullName = record.bnetFullName or linkedBNetRecord.bnetFullName
            record.bnetCharacterName = record.bnetCharacterName or linkedBNetRecord.bnetCharacterName
            record.bnetRealmName = record.bnetRealmName or linkedBNetRecord.bnetRealmName
        end
        if craft.customerClass then
            record.lastSenderClass = craft.customerClass
        end

        if COS_RecordCustomerHistoryEvent then
            COS_RecordCustomerHistoryEvent(record, "craft", timestampValue, itemName ~= "" and itemName or "Completed crafting order", "Crafting", nil, "craft:" .. tostring(craft.id), {
                itemName = itemName,
                itemLink = craft.itemLink,
                commission = craft.commission,
                crafter = craft.crafter,
                crafterClass = craft.crafterClass,
                customerClass = craft.customerClass,
                customerRecordName = craft.customerRecordName,
                conversationType = craft.conversationType,
                replyTransport = craft.replyTransport,
                bnSenderID = craft.bnSenderID,
                bnetDisplayName = craft.bnetDisplayName,
                bnetFullName = craft.bnetFullName,
            })
        end

        profile.customerHistory[customerKey] = record
        COS_MarkCustomerListCacheDirty()
    end

    return craft
end

function COS_GetCustomerRecord(name)
    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local key = NormalizeCustomerKey(name)
    if key == "" then
        return nil
    end

    local record = profile.customerHistory[key]
    if record then
        return record
    end

    local resolvedName = ResolveStoredCustomerName(name)
    local resolvedKey = NormalizeCustomerKey(resolvedName)
    if resolvedKey ~= "" and resolvedKey ~= key then
        return profile.customerHistory[resolvedKey]
    end

    return nil
end

function COS_EnsureCustomerRecord(name, extra)
    name = ResolveStoredCustomerName(name)
    if name == "" then
        return nil
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local key = NormalizeCustomerKey(name)
    if key == "" then
        return nil
    end

    local now = time and time() or 0
    local record = profile.customerHistory[key] or {
        name = name,
        firstSeenTime = now,
        contacted = false,
        customerReplied = false,
        contactCount = 0,
        leadCount = 0,
    }

    record.name = record.name or name
    record.lastSeenTime = math.max(tonumber(record.lastSeenTime) or 0, now)

    extra = type(extra) == "table" and extra or {}
    if extra.openedFromChatLink then
        record.openedFromChatLink = true
        record.lastOpenedFromChatLinkTime = now
    end
    if extra.senderGUID then
        record.lastSenderGUID = extra.senderGUID
    end
    if extra.senderClass then
        record.lastSenderClass = NormalizeClassToken(extra.senderClass) or record.lastSenderClass
    end
    if extra.chatLineID then
        record.lastChatLineID = extra.chatLineID
    end

    profile.customerHistory[key] = record
    COS_MarkCustomerListCacheDirty()
    return record
end

function COS_ShouldRouteWhisperToBearMinimum(name)
    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}
    profile.matchedMessages = profile.matchedMessages or {}

    local resolvedName = ResolveStoredCustomerName(name)
    local key = NormalizeCustomerKey(resolvedName)
    local baseKey = NormalizeBaseCustomerKey(resolvedName)

    if key == "" then
        return false
    end

    if profile.customerHistory[key] then
        return true
    end

    if baseKey ~= "" then
        for _, record in pairs(profile.customerHistory) do
            if record and record.name and NormalizeBaseCustomerKey(record.name) == baseKey then
                return true
            end
        end
    end

    for _, lead in ipairs(profile.matchedMessages) do
        local sender = lead and lead.sender or ""
        local senderKey = NormalizeCustomerKey(sender)
        local senderBaseKey = NormalizeBaseCustomerKey(sender)

        if senderKey == key or (baseKey ~= "" and senderBaseKey == baseKey) then
            return true
        end
    end

    return false
end

function COS_IsPreviousCustomer(name)
    local record = COS_GetCustomerRecord(name)
    if not record then
        return false
    end

    -- A customer becomes a previous/return customer only after they have
    -- actually replied back to us. Our own outgoing whispers should not
    -- convert a fresh lead into a previous customer.
    if record.customerReplied or (tonumber(record.whisperInCount) or 0) > 0 then
        return true
    end

    if type(record.history) == "table" then
        for _, event in ipairs(record.history) do
            if event and event.type == "whisper_in" then
                return true
            end
        end
    end

    return false
end

function COS_HasCustomerReceivedMessage(leadOrName)
    local customerName = ""

    if type(leadOrName) == "table" then
        customerName = leadOrName.sender or leadOrName.customer or leadOrName.name or ""
        if leadOrName.lastCommunicationDirection == "in" and (tonumber(leadOrName.lastCommunicationTime) or 0) > 0 then
            return true
        end
    else
        customerName = tostring(leadOrName or "")
    end

    local record = COS_GetCustomerRecord(customerName)
    if not record then
        return false
    end

    if record.customerReplied or (tonumber(record.whisperInCount) or 0) > 0 or (tonumber(record.lastIncomingWhisperTime) or 0) > 0 then
        return true
    end

    if type(record.history) == "table" then
        for _, event in ipairs(record.history) do
            if event and event.type == "whisper_in" then
                return true
            end
        end
    end

    return false
end

function COS_HasCustomerRepliedAfterLead(leadOrName, leadTime, respondedTime)
    local customerName = ""
    local threshold = 0

    if type(leadOrName) == "table" then
        customerName = leadOrName.sender or leadOrName.customer or leadOrName.name or ""
        threshold = tonumber(leadOrName.respondedTime) or tonumber(leadOrName.time) or 0
    else
        customerName = tostring(leadOrName or "")
        threshold = tonumber(respondedTime) or tonumber(leadTime) or 0
    end

    local record = COS_GetCustomerRecord(customerName)
    if not record then
        return false
    end

    if threshold <= 0 then
        return COS_IsPreviousCustomer(customerName)
    end

    if (tonumber(record.lastIncomingWhisperTime) or 0) > threshold then
        return true
    end

    if type(record.history) == "table" then
        for _, event in ipairs(record.history) do
            if event and event.type == "whisper_in" and (tonumber(event.timestamp) or 0) > threshold then
                return true
            end
        end
    end

    return false
end

local COS_SortCustomerHistory
local customerHistorySortCache = {}

local function COS_GetCustomerHistorySortSignature(record, history)
    local count = #history
    local last = history[count]
    local previous = history[count - 1]
    return table.concat({
        tostring(count),
        tostring(record and record.nextHistoryOrder or ""),
        tostring(last and last.id or ""),
        tostring(last and last.timestamp or ""),
        tostring(last and last.historyOrder or ""),
        tostring(previous and previous.id or ""),
        tostring(previous and previous.timestamp or ""),
    }, "\031")
end

local RETIRED_REPLY_HISTORY_MESSAGES = {
    ["whisper opened from active lead data."] = true,
    ["whisper opened from recent leads."] = true,
}

local PRIVATE_LEAD_HISTORY_CHANNELS = {
    ["whisper"] = true,
    ["bnet whisper"] = true,
}

local function GetHistoryDedupeMessageKey(message)
    return Trim(message):lower():gsub("%s+", " ")
end

local function IsRetiredReplyHistoryEvent(event)
    if type(event) ~= "table" or event.type ~= "reply" then
        return false
    end

    return RETIRED_REPLY_HISTORY_MESSAGES[GetHistoryDedupeMessageKey(event.message)] == true
end

local function IsPrivateLeadHistoryEvent(event)
    if type(event) ~= "table" or event.type ~= "lead" then
        return false
    end

    local channelKey = GetHistoryDedupeMessageKey(event.channel)
    if PRIVATE_LEAD_HISTORY_CHANNELS[channelKey] then
        return true
    end

    return event.conversationType == "character" or event.conversationType == "bnet" or event.replyTransport == "character" or event.replyTransport == "bnet"
end

local function HasMatchingWhisperInHistoryEvent(history, message, timestampValue)
    local messageKey = GetHistoryDedupeMessageKey(message)
    if messageKey == "" then
        return false
    end

    local eventTime = tonumber(timestampValue) or 0
    for _, event in ipairs(history or {}) do
        if type(event) == "table" and event.type == "whisper_in" and GetHistoryDedupeMessageKey(event.message) == messageKey then
            local whisperTime = tonumber(event.timestamp) or 0
            if eventTime <= 0 or whisperTime <= 0 or math.abs(whisperTime - eventTime) <= 60 then
                return true
            end
        end
    end

    return false
end

local function CompactCustomerCommunicationHistory(record)
    local history = type(record) == "table" and record.history or nil
    if type(history) ~= "table" or #history == 0 then
        return false
    end

    local changed = false
    local kept = {}
    for _, event in ipairs(history) do
        local remove = IsRetiredReplyHistoryEvent(event)
        if not remove and IsPrivateLeadHistoryEvent(event) then
            remove = HasMatchingWhisperInHistoryEvent(history, event.message, event.timestamp)
        end

        if remove then
            changed = true
        else
            kept[#kept + 1] = event
        end
    end

    if not changed then
        return false
    end

    for i = #history, 1, -1 do
        history[i] = nil
    end
    for i, event in ipairs(kept) do
        history[i] = event
    end

    record.historyRevision = (tonumber(record.historyRevision) or 0) + 1
    customerHistorySortCache[record] = nil
    COS_MarkCustomerListCacheDirty()
    return true
end

function COS_GetCustomerCommunicationHistory(name)
    local record = COS_GetCustomerRecord(name)
    if not record then
        return {}
    end

    record.history = record.history or {}
    CompactCustomerCommunicationHistory(record)
    PruneCustomerHistoryRecord(record, CUSTOMER_HISTORY_EVENT_CAP)
    return COS_SortCustomerHistory(record)
end

COS_SortCustomerHistory = function(record)
    if not record or type(record.history) ~= "table" then
        return {}
    end

    local history = record.history
    local signature = COS_GetCustomerHistorySortSignature(record, history)
    if customerHistorySortCache[record] == signature then
        return history
    end

    local originalIndex = {}
    for index, event in ipairs(history) do
        originalIndex[event] = index
    end

    table.sort(history, function(a, b)
        local at = tonumber(a and a.timestamp) or 0
        local bt = tonumber(b and b.timestamp) or 0
        if at ~= bt then
            return at < bt
        end

        local ao = tonumber(a and a.historyOrder) or 0
        local bo = tonumber(b and b.historyOrder) or 0
        if ao ~= bo then
            return ao < bo
        end

        return (originalIndex[a] or 0) < (originalIndex[b] or 0)
    end)

    customerHistorySortCache[record] = signature
    return history
end

COS_RecordCustomerHistoryEvent = function(record, eventType, timestampValue, message, channel, keyword, eventID, extra)
    if not record then
        return
    end

    record.history = record.history or {}
    if eventID then
        for _, event in ipairs(record.history) do
            if event and event.id == eventID then
                return
            end
        end
    end

    local historyOrder = tonumber(record.nextHistoryOrder) or (#record.history + 1)
    record.nextHistoryOrder = historyOrder + 1

    local event = {
        id = eventID,
        type = eventType,
        timestamp = timestampValue or (time and time() or 0),
        historyOrder = historyOrder,
        message = message or "",
        channel = channel,
        keyword = keyword,
    }

    if type(extra) == "table" then
        for key, value in pairs(extra) do
            event[key] = value
        end
    end

    table.insert(record.history, event)
    if COS_RememberLiveCensoredHistoryEvent then COS_RememberLiveCensoredHistoryEvent(event) end

    while #record.history > CUSTOMER_HISTORY_EVENT_CAP do
        table.remove(record.history, 1)
    end

    record.historyRevision = (tonumber(record.historyRevision) or 0) + 1
    COS_MarkCustomerListCacheDirty()
end

function COS_GetCustomerHistoryList()
    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    if customerListCache.historyList and customerListCache.historyListRevision == customerListCache.revision then
        return customerListCache.historyList
    end

    local list = {}
    for _, record in pairs(profile.customerHistory) do
        if record and record.name and record.name ~= "" then
            table.insert(list, record)
        end
    end

    table.sort(list, function(a, b)
        return (tonumber(a.lastContactTime) or tonumber(a.lastCommunicationTime) or tonumber(a.lastCraftTime) or tonumber(a.lastSeenTime) or 0) > (tonumber(b.lastContactTime) or tonumber(b.lastCommunicationTime) or tonumber(b.lastCraftTime) or tonumber(b.lastSeenTime) or 0)
    end)

    customerListCache.historyList = list
    customerListCache.historyListRevision = customerListCache.revision
    return list
end

local function CustomerRecordHasWhisperHistory(record)
    if not record then
        return false
    end

    if (tonumber(record.lastIncomingWhisperTime) or 0) > 0 or (tonumber(record.lastOutgoingWhisperTime) or 0) > 0 then
        return true
    end

    if type(record.history) == "table" then
        for _, event in ipairs(record.history) do
            if event and (event.type == "whisper_in" or event.type == "whisper_out") then
                return true
            end
        end
    end

    return false
end

function COS_GetCustomerConversationList()
    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    if customerListCache.conversationList and customerListCache.conversationListRevision == customerListCache.revision then
        return customerListCache.conversationList
    end

    local list = {}
    for _, record in pairs(profile.customerHistory) do
        if record and record.name and record.name ~= "" and CustomerRecordHasWhisperHistory(record) then
            table.insert(list, record)
        end
    end

    table.sort(list, function(a, b)
        return (tonumber(a.lastCommunicationTime) or tonumber(a.lastIncomingWhisperTime) or tonumber(a.lastOutgoingWhisperTime) or tonumber(a.lastSeenTime) or 0) > (tonumber(b.lastCommunicationTime) or tonumber(b.lastIncomingWhisperTime) or tonumber(b.lastOutgoingWhisperTime) or tonumber(b.lastSeenTime) or 0)
    end)

    customerListCache.conversationList = list
    customerListCache.conversationListRevision = customerListCache.revision
    return list
end

function COS_GetUnreadConversationCount()
    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local benchRevision = COS_GetBenchListRevision and COS_GetBenchListRevision() or 0
    if customerListCache.unreadCountRevision == customerListCache.revision and customerListCache.unreadBenchRevision == benchRevision then
        return tonumber(customerListCache.unreadCount) or 0
    end

    local count = 0
    for _, record in pairs(profile.customerHistory) do
        local hiddenByBenchList = false
        if COS_BenchListPolicyHidesFromOrderScout then
            hiddenByBenchList = COS_BenchListPolicyHidesFromOrderScout(record, { record = record, source = "unread_count" }) and true or false
        end
        local unreadCount = tonumber(record and record.unreadWhisperCount) or 0
        if unreadCount > 0 and not hiddenByBenchList and CustomerRecordHasWhisperHistory(record) then
            count = count + unreadCount
        end
    end

    customerListCache.unreadCount = count
    customerListCache.unreadCountRevision = customerListCache.revision
    customerListCache.unreadBenchRevision = benchRevision
    return count
end

function COS_MarkCustomerChatRead(name)
    local record = COS_GetCustomerRecord(name)
    if not record then
        return false
    end

    if (tonumber(record.unreadWhisperCount) or 0) <= 0 then
        return false
    end

    record.unreadWhisperCount = 0
    record.lastReadTime = time and time() or 0
    COS_MarkCustomerListCacheDirty()
    return true
end

function COS_RecordCustomerLead(lead)
    if not lead or not lead.sender or lead.sender == "" then
        return nil
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local key = NormalizeCustomerKey(lead.sender)
    if key == "" then
        return nil
    end

    local now = time and time() or 0
    local record = profile.customerHistory[key] or {
        name = lead.sender,
        firstSeenTime = lead.time or now,
        contacted = false,
        customerReplied = false,
        contactCount = 0,
        leadCount = 0,
    }

    record.name = lead.sender or record.name
    record.lastSeenTime = lead.time or now
    record.lastChannel = lead.channel
    record.lastKeyword = lead.keyword
    record.lastMessage = lead.message
    record.lastSenderClass = lead.senderClass or record.lastSenderClass
    record.lastSenderGUID = lead.senderGUID or record.lastSenderGUID
    record.lastChatLineID = lead.chatLineID or record.lastChatLineID

    record.seenLeadIDs = record.seenLeadIDs or {}
    local leadKey = lead.id and tostring(lead.id) or nil
    local isNewLead = true
    if leadKey then
        isNewLead = record.seenLeadIDs[leadKey] ~= true
        record.seenLeadIDs[leadKey] = true
    end
    if isNewLead then
        record.leadCount = (tonumber(record.leadCount) or 0) + 1
    end

    local shouldRecordLeadHistory = true
    if IsPrivateLeadHistoryEvent({
        type = "lead",
        channel = lead.channel,
        conversationType = lead.conversationType,
        replyTransport = lead.replyTransport,
    }) then
        shouldRecordLeadHistory = not HasMatchingWhisperInHistoryEvent(record.history, lead.message, lead.time or now)
    end

    if shouldRecordLeadHistory then
        COS_RecordCustomerHistoryEvent(record, "lead", lead.time or now, lead.message, lead.channel, lead.keyword, lead.id and ("lead:" .. tostring(lead.id)) or nil, {
            senderGUID = lead.senderGUID,
            senderClass = lead.senderClass,
            chatLineID = lead.chatLineID,
            conversationType = lead.conversationType,
            replyTransport = lead.replyTransport,
            bnSenderID = lead.bnSenderID,
        })
    end

    profile.customerHistory[key] = record
    COS_MarkCustomerListCacheDirty()
    return record
end

function COS_RecordCustomerContact(lead)
    if not lead or not lead.sender or lead.sender == "" then
        return nil
    end

    local record = COS_RecordCustomerLead(lead)
    if not record then
        return nil
    end

    local now = time and time() or 0
    record.contacted = true
    record.lastContactTime = now
    record.contactCount = (tonumber(record.contactCount) or 0) + 1
    record.lastReplyLeadID = lead.id
    record.lastReplyKeyword = lead.keyword
    record.lastReplyMessage = lead.message

    -- Reply/contact actions update the customer record and lead state, but no
    -- longer add synthetic Chat rows. Actual outgoing whispers are recorded by
    -- COS_RecordCustomerWhisper, keeping the Chat view IM-like and readable.
    COS_MarkCustomerListCacheDirty()
    return record
end

local function COS_UpdateMatchedMessagesForCustomerCommunication(customerName, message, direction, timestampValue)
    local customerKey = NormalizeCustomerKey(customerName)
    local customerBaseKey = NormalizeBaseCustomerKey(customerName)
    if customerKey == "" then
        return 0
    end

    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    local now = timestampValue or (time and time() or 0)
    local updated = 0
    for _, lead in ipairs(profile.matchedMessages) do
        local sender = lead and lead.sender or ""
        local senderKey = NormalizeCustomerKey(sender)
        local senderBaseKey = NormalizeBaseCustomerKey(sender)

        if senderKey == customerKey or (customerBaseKey ~= "" and senderBaseKey == customerBaseKey) then
            local leadTime = tonumber(lead.time) or 0
            if leadTime <= 0 or now >= leadTime then
                lead.lastCommunicationTime = now
                lead.lastCommunicationDirection = direction == "out" and "out" or "in"
                lead.lastCommunicationMessage = tostring(message or "")
                lead.lastActivityTime = now

                if direction == "out" then
                    lead.responded = true
                    lead.respondedTime = now
                else
                    lead.customerRepliedAfterLead = true
                    lead.lastCustomerReplyTime = now
                end

                updated = updated + 1
            end
        end
    end

    return updated
end

function COS_FindCustomerByBNetAccountID(bnetAccountID)
    bnetAccountID = tonumber(bnetAccountID)
    if not bnetAccountID then
        return nil
    end

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    for _, record in pairs(profile.customerHistory) do
        if type(record) == "table" and tonumber(record.bnSenderID) == bnetAccountID then
            return record
        end
    end

    return nil
end

function COS_RecordCustomerWhisper(customerName, message, direction, timestampValue, extra)
    customerName = ResolveStoredCustomerName(customerName)
    if customerName == "" then
        return nil
    end

    message = tostring(message or "")
    direction = direction == "out" and "out" or "in"
    extra = type(extra) == "table" and extra or {}

    local profile = COS_ProfileDB()
    profile.customerHistory = profile.customerHistory or {}

    local key = NormalizeCustomerKey(customerName)
    if key == "" then
        return nil
    end

    local now = timestampValue or (time and time() or 0)
    local record = profile.customerHistory[key] or {
        name = customerName,
        firstSeenTime = now,
        contacted = false,
        customerReplied = false,
        contactCount = 0,
        leadCount = 0,
    }

    local historyType = direction == "out" and "whisper_out" or "whisper_in"
    local duplicateEvent = false
    if record.history then
        for _, event in ipairs(record.history) do
            if event
                and event.type == historyType
                and tostring(event.message or "") == message
                and math.abs((tonumber(event.timestamp) or 0) - now) <= 5 then
                duplicateEvent = true
                break
            end
        end
    end

    record.name = customerName
    record.lastCommunicationTime = now
    record.lastSeenTime = now
    record.lastMessage = message

    if extra.conversationType then
        record.conversationType = extra.conversationType
    end
    if extra.replyTransport then
        record.replyTransport = extra.replyTransport
    end
    if extra.bnSenderID then
        record.bnSenderID = extra.bnSenderID
    end
    if extra.bnetDisplayName then
        record.bnetDisplayName = extra.bnetDisplayName
    end
    if extra.bnetCharacterName then
        record.bnetCharacterName = extra.bnetCharacterName
    end
    if extra.bnetRealmName then
        record.bnetRealmName = extra.bnetRealmName
    end
    if extra.bnetFullName then
        record.bnetFullName = extra.bnetFullName
    end
    if extra.bnetGameAccountID then
        record.bnetGameAccountID = extra.bnetGameAccountID
    end

    local extraClassToken = NormalizeClassToken(extra.bnetClass or extra.bnetClassToken or extra.senderClass or extra.classToken)
    if extraClassToken then
        if extra.conversationType == "bnet" or extra.replyTransport == "bnet" then
            record.bnetClass = extraClassToken
        end
        record.lastSenderClass = extraClassToken

        local bnetFullName = COS_BuildPlayerFullName(record.bnetCharacterName, record.bnetRealmName)
        if bnetFullName ~= "" then
            COS_CachePlayerClass(bnetFullName, extraClassToken)
        end
        if record.bnetFullName and record.bnetFullName ~= "" then
            COS_CachePlayerClass(record.bnetFullName, extraClassToken)
        end
    end

    if extra.senderGUID then
        record.lastSenderGUID = extra.senderGUID
    end
    if extra.chatLineID then
        record.lastChatLineID = extra.chatLineID
    end

    if direction == "out" then
        record.contacted = true
        record.lastContactTime = now
        record.lastOutgoingWhisperTime = now
        if not duplicateEvent then
            record.whisperOutCount = (tonumber(record.whisperOutCount) or 0) + 1
        end
    else
        record.customerReplied = true
        record.lastCustomerReplyTime = now
        record.lastIncomingWhisperTime = now
        if not duplicateEvent then
            record.whisperInCount = (tonumber(record.whisperInCount) or 0) + 1
            record.unreadWhisperCount = (tonumber(record.unreadWhisperCount) or 0) + 1
        end
    end

    local sourceCharacter = GetCurrentCharacterName()
    if not duplicateEvent then
        local eventID = "whisper:" .. direction .. ":" .. tostring(now) .. ":" .. key .. ":" .. tostring(message)
        COS_RecordCustomerHistoryEvent(record, historyType, now, message, extra.conversationType == "bnet" and "BNet Whisper" or "Whisper", nil, eventID, {
            direction = direction,
            sourceCharacter = sourceCharacter,
            conversationType = extra.conversationType,
            replyTransport = extra.replyTransport,
            bnSenderID = extra.bnSenderID,
            bnetDisplayName = extra.bnetDisplayName,
            bnetCharacterName = extra.bnetCharacterName,
            bnetRealmName = extra.bnetRealmName,
            bnetFullName = extra.bnetFullName,
            bnetGameAccountID = extra.bnetGameAccountID,
            bnetClass = extraClassToken,
            senderGUID = extra.senderGUID,
            chatLineID = extra.chatLineID,
        })
    end

    COS_UpdateMatchedMessagesForCustomerCommunication(customerName, message, direction, now)

    profile.customerHistory[key] = record
    COS_MarkCustomerListCacheDirty()
    return record
end

function COS_ResolvePlayerClassFromGUID(guid, name)
    guid = Trim(guid)
    if guid == "" then
        return COS_GetCachedPlayerClass(name)
    end

    local classToken

    if GetPlayerInfoByGUID then
        local ok, localizedClass, englishClass = pcall(GetPlayerInfoByGUID, guid)
        if ok then
            classToken = englishClass or localizedClass
        end
    end

    if not classToken and C_PlayerInfo and C_PlayerInfo.GetPlayerInfoByGUID then
        local ok, info = pcall(C_PlayerInfo.GetPlayerInfoByGUID, guid)
        if ok and type(info) == "table" then
            classToken = info.classFilename or info.className or info.localizedClassName
        end
    end

    classToken = NormalizeClassToken(classToken)
    if classToken and name and name ~= "" then
        COS_CachePlayerClass(name, classToken)
    end

    return classToken or COS_GetCachedPlayerClass(name)
end

function COS_AddKeyword(keyword)
    local profile = COS_ProfileDB()
    keyword = COS_NormalizeKeyword(keyword)

    if keyword == "" then
        return false, "empty"
    end

    for _, existing in ipairs(profile.keywords or {}) do
        if existing:lower() == keyword:lower() then
            return false, "duplicate"
        end
    end

    table.insert(profile.keywords, keyword)
    profile.keywords = NormalizeKeywords(profile.keywords)

    if COS_MarkKeywordCacheDirty then
        COS_MarkKeywordCacheDirty()
    end

    return true
end

function COS_RemoveKeyword(keyword)
    local profile = COS_ProfileDB()
    keyword = COS_NormalizeKeyword(keyword)

    for i = #profile.keywords, 1, -1 do
        if profile.keywords[i]:lower() == keyword:lower() then
            table.remove(profile.keywords, i)
            if COS_MarkKeywordCacheDirty then
                COS_MarkKeywordCacheDirty()
            end
            return true
        end
    end

    return false
end

function COS_SetChannelSelected(channelName, selected)
    local profile = COS_ProfileDB()

    if not profile.channels or profile.channels[channelName] == nil then
        return false
    end

    profile.channels[channelName] = selected and true or false
    return true
end

function COS_IsChannelSelected(channelName)
    local db = BearMinimumDB.craft and BearMinimumDB.craft.OrderScout
    if not db then
        return false
    end

    local activeProfile = db.activeProfile or DEFAULT_PROFILE_NAME
    local profile = db.profiles and db.profiles[activeProfile]
    return profile and profile.channels and profile.channels[channelName] and true or false
end

function COS_SetChatVisualSuppressionEnabled(enabled)
    COS_ProfileDB().visuallySuppressBearMinimumChat = enabled and true or false
end

function COS_IsChatVisualSuppressionEnabled()
    local db = BearMinimumDB.craft and BearMinimumDB.craft.OrderScout
    if not db then
        return true
    end

    local activeProfile = db.activeProfile or DEFAULT_PROFILE_NAME
    local profile = db.profiles and db.profiles[activeProfile]
    if not profile then
        return true
    end

    return profile.visuallySuppressBearMinimumChat ~= false
end

function COS_SetLeadBannerEnabled(enabled)
    COS_ProfileDB().showLeadBanner = enabled and true or false
end

function COS_IsLeadBannerEnabled()
    local profile = COS_ProfileDB()
    return profile and profile.showLeadBanner and true or false
end

function COS_SetLeadSoundKey(soundKey)
    local profile = COS_ProfileDB()
    soundKey = Trim(soundKey)

    if soundKey == "" then
        soundKey = "NONE"
    end

    profile.leadSoundKey = soundKey
    profile.playLeadSound = soundKey ~= "NONE"
end

function COS_GetLeadSoundKey()
    local profile = COS_ProfileDB()
    return profile and profile.leadSoundKey or profileDefaults.leadSoundKey
end

function COS_IsEnabled()
    local db = BearMinimumDB.craft and BearMinimumDB.craft.OrderScout
    if not db then
        return false
    end

    local activeProfile = db.activeProfile or DEFAULT_PROFILE_NAME
    local profile = db.profiles and db.profiles[activeProfile]
    return profile and profile.enabled and true or false
end

local CUSTOMER_HISTORY_RETENTION_SECONDS = 30 * 24 * 60 * 60
local function COS_PruneStaleCustomerHistoryForSave()
    local db = BearMinimumDB.craft
    local profiles = db and db.OrderScout and db.OrderScout.profiles
    if type(profiles) ~= "table" then return end
    local now = time and time() or 0
    if now <= 0 then return end
    local cutoff = now - CUSTOMER_HISTORY_RETENTION_SECONDS
    for _, profile in pairs(profiles) do
        if type(profile) == "table" and type(profile.customerHistory) == "table" then
            local badges = type(profile.contactBadges) == "table" and profile.contactBadges or nil
            local roles = type(profile.contactRoles) == "table" and profile.contactRoles or nil
            local overrides = type(profile.contactDisplayNameOverrides) == "table" and profile.contactDisplayNameOverrides or nil
            for key, record in pairs(profile.customerHistory) do
                if type(record) == "table" then
                    local protected = (badges and badges[key] ~= nil) or (roles and roles[key] ~= nil) or (overrides and overrides[key] ~= nil)
                    local lastTs = math.max(tonumber(record.lastSeenTime) or 0, tonumber(record.lastCommunicationTime) or 0, tonumber(record.lastOutgoingWhisperTime) or 0)
                    if not protected and lastTs > 0 and lastTs < cutoff then
                        profile.customerHistory[key] = nil
                    elseif type(record.history) == "table" and #record.history > CUSTOMER_HISTORY_EVENT_CAP then
                        PruneCustomerHistoryRecord(record, CUSTOMER_HISTORY_EVENT_CAP)
                    end
                end
            end
            profile.customerHistoryPruneVersion = CUSTOMER_HISTORY_PRUNE_VERSION
        end
    end
end
local cosPruneFrame = CreateFrame and CreateFrame("Frame")
if cosPruneFrame and cosPruneFrame.RegisterEvent then
    cosPruneFrame:RegisterEvent("PLAYER_LOGOUT")
    cosPruneFrame:SetScript("OnEvent", COS_PruneStaleCustomerHistoryForSave)
end
