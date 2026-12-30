-- BearMinimum Messages social tooltip support.
-- Presents the verified Blizzard-style social identity and Blizzard-owned current
-- Mythic+ score for both Active Chats and Friends rows. No polling or refresh ownership.

local Trim = BM_Trim

local function StripRealm(name)
    name = Trim(name)
    return Trim((name:gsub("%-.*$", "")))
end

local function RealmFromName(name)
    return Trim(Trim(name):match("%-(.+)$") or "")
end

local function SafeText(value)
    if value == nil then return "" end
    local ok, text = pcall(tostring, value)
    return ok and Trim(text) or ""
end

local function IsSecret(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret == true
end

local function ParseNumber(value)
    if value == nil or IsSecret(value) then return nil end
    local ok, numberValue = pcall(tonumber, value)
    return ok and numberValue or nil
end

local function GetRecord(context)
    context = type(context) == "table" and context or {}
    if type(context.record) == "table" then return context.record end
    local name = Trim(context.name)
    if name ~= "" and COS_GetFriendContactRecordByName then
        local record = COS_GetFriendContactRecordByName(name)
        if record then return record end
    end
    return name ~= "" and COS_GetCustomerRecord and COS_GetCustomerRecord(name) or nil
end

local function GetBNetAccountInfo(record)
    if type(record) ~= "table" then return nil end
    local accountID = tonumber(record.bnetAccountID or record.bnSenderID or record.bnetIDAccount or record.presenceID)
    if not accountID or not (C_BattleNet and type(C_BattleNet.GetAccountInfoByID) == "function") then return nil end
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, accountID)
    return ok and type(info) == "table" and info or nil
end

local function GetWoWFriendInfo(record)
    if not (record and record.source == "wow" and C_FriendList and type(C_FriendList.GetFriendInfo) == "function") then return nil end
    local name = Trim(record.name or record.activeToon or record.displayName or "")
    if name ~= "" then
        local ok, info = pcall(C_FriendList.GetFriendInfo, name)
        if ok and type(info) == "table" then return info end
    end
    local short = StripRealm(name)
    if short ~= "" and short ~= name then
        local ok, info = pcall(C_FriendList.GetFriendInfo, short)
        if ok and type(info) == "table" then return info end
    end
    return nil
end

local function GetGuidInfo(record)
    if type(record) ~= "table" then return nil end
    local guid = Trim(record.playerGUID or record.guid or record.lastSenderGUID or record.activeToonGUID or "")
    if guid == "" or type(GetPlayerInfoByGUID) ~= "function" then return nil end
    local values = { pcall(GetPlayerInfoByGUID, guid) }
    if not values[1] then return nil end
    return {
        guid = guid,
        className = SafeText(values[2]), classToken = SafeText(values[3]), raceName = SafeText(values[4]),
        name = SafeText(values[7] or values[6]), realm = SafeText(values[8] or values[7]),
    }
end

local function BuildIdentity(context)
    context = type(context) == "table" and context or {}
    local record = GetRecord(context) or {}
    local accountInfo = record.source == "bnet" and GetBNetAccountInfo(record) or nil
    local gameInfo = accountInfo and type(accountInfo.gameAccountInfo) == "table" and accountInfo.gameAccountInfo or nil
    local wowInfo = record.source == "wow" and GetWoWFriendInfo(record) or nil
    local guidInfo = GetGuidInfo(record)

    local fullName = Trim(record.activeToon or record.bnetFullName or record.name or context.name or record.displayName or "")
    if fullName == "" and gameInfo then
        local characterName = SafeText(gameInfo.characterName)
        local realmName = SafeText(gameInfo.realmDisplayName or gameInfo.realmName)
        if characterName ~= "" then fullName = realmName ~= "" and (characterName .. "-" .. realmName:gsub("%s+", "")) or characterName end
    end
    if fullName == "" and guidInfo and guidInfo.name ~= "" then
        fullName = guidInfo.realm ~= "" and (guidInfo.name .. "-" .. guidInfo.realm:gsub("%s+", "")) or guidInfo.name
    end

    local title = StripRealm(fullName)
    if title == "" then title = StripRealm(context.name or record.displayName or record.bnetDisplayName or "Player") end
    local realm = SafeText((gameInfo and (gameInfo.realmDisplayName or gameInfo.realmName)) or (guidInfo and guidInfo.realm))
    if realm == "" then realm = RealmFromName(fullName) end
    local zone = SafeText((gameInfo and gameInfo.areaName) or (wowInfo and (wowInfo.area or wowInfo.areaName)) or record.area or record.friendActivityText)
    if zone == "Unknown" then zone = "" end
    local level = ParseNumber((gameInfo and gameInfo.characterLevel) or (wowInfo and wowInfo.level) or record.level)
    local race = SafeText((gameInfo and gameInfo.raceName) or (guidInfo and guidInfo.raceName) or record.raceName)
    local className = SafeText((gameInfo and gameInfo.className) or (wowInfo and wowInfo.className) or (guidInfo and guidInfo.className) or record.className)
    local classToken = SafeText((gameInfo and (gameInfo.classFilename or gameInfo.classFileName))
        or (wowInfo and (wowInfo.classFileName or wowInfo.classFilename))
        or (guidInfo and guidInfo.classToken) or record.classToken or record.lastSenderClass or record.bnetClass):upper():gsub("%s+", "")
    local bnetName = accountInfo and SafeText(accountInfo.battleTag or accountInfo.accountName) or Trim(record.battleTag or record.bnetDisplayName or record.bnetAccountName or "")
    local note = ""
    if record.source == "bnet" and accountInfo then note = SafeText(accountInfo.note)
    elseif record.source == "wow" and wowInfo then note = SafeText(wowInfo.notes or wowInfo.note)
    else note = SafeText(record.blizzardNote) end
    local playerGUID = Trim((gameInfo and (gameInfo.playerGuid or gameInfo.playerGUID))
        or (wowInfo and (wowInfo.guid or wowInfo.playerGUID))
        or (guidInfo and guidInfo.guid) or record.playerGUID or record.guid or record.lastSenderGUID or record.activeToonGUID or "")

    return {
        title = title, fullName = fullName, realm = realm, zone = zone, level = level, race = race,
        className = className, classToken = classToken, bnetName = bnetName, note = note, playerGUID = playerGUID,
    }
end

local function RatingForToken(token)
    token = Trim(token)
    if token == "" or not (C_PlayerInfo and type(C_PlayerInfo.GetPlayerMythicPlusRatingSummary) == "function") then return nil end
    local ok, summary = pcall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, token)
    return ok and type(summary) == "table" and ParseNumber(summary.currentSeasonScore) or nil
end

local function UnitMatchesGUID(token, guid)
    if guid == "" or type(UnitGUID) ~= "function" then return false end
    local ok, current = pcall(UnitGUID, token)
    return ok and Trim(current) ~= "" and Trim(current) == guid
end

local function GetRating(info)
    if not info then return nil end
    local tried = {}
    local function Try(token)
        token = Trim(token)
        local key = token:lower()
        if token == "" or tried[key] then return nil end
        tried[key] = true
        return RatingForToken(token)
    end

    local score = Try(info.fullName)
    if score ~= nil then return score end
    score = Try(StripRealm(info.fullName))
    if score ~= nil then return score end
    for _, token in ipairs({ "player", "target", "focus", "mouseover" }) do
        if UnitMatchesGUID(token, info.playerGUID) then score = Try(token); if score ~= nil then return score end end
    end
    for index = 1, 4 do
        local token = "party" .. index
        if UnitMatchesGUID(token, info.playerGUID) then score = Try(token); if score ~= nil then return score end end
    end
    for index = 1, 40 do
        local token = "raid" .. index
        if UnitMatchesGUID(token, info.playerGUID) then score = Try(token); if score ~= nil then return score end end
    end
    return nil
end

local function AppendRating(tooltip, info)
    local score = GetRating(info)
    if score == nil then return end
    local r, g, b = 1, 1, 1
    if C_ChallengeMode and type(C_ChallengeMode.GetDungeonScoreRarityColor) == "function" then
        local ok, color = pcall(C_ChallengeMode.GetDungeonScoreRarityColor, score)
        if ok and type(color) == "table" then
            if type(color.GetRGB) == "function" then
                local okRGB, cr, cg, cb = pcall(color.GetRGB, color)
                if okRGB then r, g, b = ParseNumber(cr) or r, ParseNumber(cg) or g, ParseNumber(cb) or b end
            end
            r, g, b = ParseNumber(color.r) or r, ParseNumber(color.g) or g, ParseNumber(color.b) or b
        end
    end
    local function Byte(value)
        return math.floor((math.max(0, math.min(1, ParseNumber(value) or 1)) * 255) + 0.5)
    end
    tooltip:AddLine(string.format("|cffffd100Mythic+ Rating:|r |cff%02x%02x%02x%d|r", Byte(r), Byte(g), Byte(b), math.floor(score + 0.5)), 1, 1, 1, false)
end

local function ShowTooltip(owner, context)
    if not (GameTooltip and owner and type(context) == "table") then return end
    local info = BuildIdentity(context)
    local r, g, b = 1, 0.82, 0
    local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local color = info.classToken ~= "" and colors and colors[info.classToken] or nil
    if color then r, g, b = color.r or r, color.g or g, color.b or b end
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_LEFT")
    GameTooltip:SetText(info.title ~= "" and info.title or "Player", r, g, b)
    local details = {}
    if info.level then details[#details + 1] = tostring(math.floor(info.level + 0.5)) end
    if info.race ~= "" then details[#details + 1] = info.race end
    if info.className ~= "" then details[#details + 1] = info.className end
    if #details > 0 then GameTooltip:AddLine((info.title ~= "" and info.title or "Player") .. ", " .. table.concat(details, " "), 1, 1, 1, true) end
    if info.zone ~= "" then GameTooltip:AddLine("|cffffd100Zone:|r " .. info.zone, 0.78, 0.78, 0.78, true) end
    if info.realm ~= "" then GameTooltip:AddLine("|cffffd100Realm:|r " .. info.realm, 0.78, 0.78, 0.78, true) end
    if info.bnetName ~= "" and info.bnetName ~= info.title then GameTooltip:AddLine("|cffffd100Battle.net:|r " .. info.bnetName, 0.78, 0.78, 0.78, true) end
    if info.note ~= "" then GameTooltip:AddLine(info.note, 1, 0.82, 0, true) end
    AppendRating(GameTooltip, info)
    GameTooltip:Show()
end

function BearMinimum_MessagesSocial_ConfigureRow(button, lane)
    if not button or button.BearMinimumMessagesSocialTooltipBound then return end
    button.BearMinimumMessagesSocialTooltipBound = true
    button:HookScript("OnEnter", function(self)
        if self.BearMinimumContext then ShowTooltip(self, self.BearMinimumContext) end
    end)
    button:HookScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

_G.BearMinimumMessagesSocialTooltipActive = true
