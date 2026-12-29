-- native Mythic+ party score / keystone presentation.
-- Blizzard owns the center weekly chest, rating, and season-best presentation.
-- BearMinimum adds only bounded left/right party lists inside WeeklyInfo.Child.

BearMinimum = BearMinimum or {}

local Panel = BearMinimum.MythicPlusPartyPanel or {}
BearMinimum.MythicPlusPartyPanel = Panel

local FEATURE_KEY = "lfg"
local PREFIX = "CS_TT_KEY"
local MAX_PARTY_MEMBERS = 5
local REFRESH_SECONDS = 5

-- The native WeeklyInfo child is 550 px wide. Blizzard's centered rating block is
-- 200 px wide, so reserve x=175..375 entirely for Blizzard and keep BearMinimum
-- inside the two side zones. Headers sit directly above their side-zone rows.
local LEFT_INSET = 10
local LEFT_WIDTH = 160
local RIGHT_INSET = 10
local RIGHT_WIDTH = 160
local HEADER_Y = -150
local FIRST_ROW_Y = -176
local ROW_HEIGHT = 20
local LEFT_NAME_WIDTH = 100
local RIGHT_NAME_WIDTH = 56

local eventFrame = CreateFrame("Frame")
local refreshTicker
local panelRoot
local scoreHeader
local keyHeader
local scoreRows = {}
local keyRows = {}
local receivedKeystones = {}
local libKeystoneRegistered = false
local libKeystoneListener = {}
local lastCompatRequestAt = 0
local challengesHooked = false
local challengesUpdateHooked = false
local refreshPending = false
local lastBroadcastPayload
local lastBroadcastGroupSignature

local function IsOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local SafeCall = BM_SafeCall

local function NormalizeName(name)
    if type(name) ~= "string" or name == "" then return nil end
    return string.lower(name)
end

local function UnitIdentity(unit)
    local name, realm
    if UnitFullName then name, realm = UnitFullName(unit) end
    if not name and UnitName then name = UnitName(unit) end
    if not name then return nil, nil end

    local fullName = name
    if realm and realm ~= "" then fullName = name .. "-" .. realm end
    local displayName = Ambiguate and Ambiguate(fullName, "short") or name
    return displayName or name, fullName
end

local function AddAlias(aliases, name)
    local normalized = NormalizeName(name)
    if normalized then aliases[normalized] = true end
end

local function BuildMember(unit)
    if not UnitExists or not UnitExists(unit) then return nil end
    local displayName, fullName = UnitIdentity(unit)
    if not displayName then return nil end

    local _, classFile = UnitClass(unit)
    local aliases = {}
    AddAlias(aliases, displayName)
    AddAlias(aliases, fullName)
    if fullName and Ambiguate then AddAlias(aliases, Ambiguate(fullName, "short")) end

    local score
    local scoreKnown = false
    if C_PlayerInfo and type(C_PlayerInfo.GetPlayerMythicPlusRatingSummary) == "function" then
        local summary = SafeCall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, unit)
        if type(summary) == "table" and summary.currentSeasonScore ~= nil then
            score = tonumber(summary.currentSeasonScore)
            scoreKnown = score ~= nil
        end
    end

    return {
        unit = unit,
        name = displayName,
        fullName = fullName,
        classFile = classFile,
        aliases = aliases,
        score = score,
        scoreKnown = scoreKnown,
    }
end

local function BuildPartyMembers()
    local members = {}
    local player = BuildMember("player")
    if player then members[#members + 1] = player end
    for index = 1, 4 do
        local member = BuildMember("party" .. index)
        if member then members[#members + 1] = member end
    end

    table.sort(members, function(a, b)
        if a.scoreKnown ~= b.scoreKnown then return a.scoreKnown end
        if a.scoreKnown and b.scoreKnown and a.score ~= b.score then return a.score > b.score end
        return (a.name or "") < (b.name or "")
    end)
    return members
end

local function ClassColorText(classFile, text)
    local color = RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile]
    if color and type(color.colorStr) == "string" and color.colorStr ~= "" then
        return "|c" .. color.colorStr .. tostring(text or "") .. "|r"
    end
    return tostring(text or "")
end

local function DungeonScoreColorText(score)
    local value = math.floor((tonumber(score) or 0) + 0.5)
    if C_ChallengeMode and type(C_ChallengeMode.GetDungeonScoreRarityColor) == "function" then
        local color = SafeCall(C_ChallengeMode.GetDungeonScoreRarityColor, value)
        if color and type(color.WrapTextInColorCode) == "function" then
            return color:WrapTextInColorCode(tostring(value))
        end
    end
    return tostring(value)
end

local function GetOwnKeystone()
    if not C_MythicPlus then return nil end
    local level = C_MythicPlus.GetOwnedKeystoneLevel and SafeCall(C_MythicPlus.GetOwnedKeystoneLevel)
    local mapID = C_MythicPlus.GetOwnedKeystoneChallengeMapID and SafeCall(C_MythicPlus.GetOwnedKeystoneChallengeMapID)
    if not mapID and C_MythicPlus.GetOwnedKeystoneMapID then mapID = SafeCall(C_MythicPlus.GetOwnedKeystoneMapID) end
    mapID, level = tonumber(mapID), tonumber(level)
    if mapID and mapID > 0 and level and level > 0 then
        return { mapID = mapID, level = level, known = true }
    end
    return { known = true }
end

local function ReadOpenRaidKeystones()
    local lib = LibStub and LibStub("LibOpenKeystone-1.0", true)
    if not lib or type(lib.GetAllKeystonesInfo) ~= "function" then return nil end
    local ok, data = pcall(lib.GetAllKeystonesInfo)
    if ok and type(data) == "table" then return data end
    return nil
end

local function ParseKeystoneData(data)
    if type(data) ~= "table" then return nil end
    local source = type(data.keystone) == "table" and data.keystone or data
    local mapID = tonumber(source.challengeMapID or source.mapID or source.mapId)
    local level = tonumber(source.level or source.keystoneLevel)
    if mapID and mapID > 0 and level and level > 0 then
        return { mapID = mapID, level = level, known = true }
    end
    return nil
end

local function MemberMatchesName(member, name)
    local normalized = NormalizeName(name)
    return normalized and member and member.aliases and member.aliases[normalized] == true
end

local function FindOpenRaidKeystone(member, openRaid)
    if type(openRaid) ~= "table" then return nil end
    for name, data in pairs(openRaid) do
        if MemberMatchesName(member, name) then
            local key = ParseKeystoneData(data)
            if key then return key end
        end
    end
    return nil
end

local function FindReceivedKeystone(member)
    if not member or type(member.aliases) ~= "table" then return nil end
    for alias in pairs(member.aliases) do
        local data = receivedKeystones[alias]
        if data then return data end
    end
    return nil
end

local function GetMemberKeystone(member, openRaid)
    if not member then return nil end
    if member.unit == "player" then return GetOwnKeystone() end
    return FindOpenRaidKeystone(member, openRaid) or FindReceivedKeystone(member)
end

local function GetMapName(mapID)
    mapID = tonumber(mapID)
    if not mapID or not C_ChallengeMode or type(C_ChallengeMode.GetMapUIInfo) ~= "function" then return nil end
    local ok, name = pcall(C_ChallengeMode.GetMapUIInfo, mapID)
    if ok and type(name) == "string" and name ~= "" then return name end
    return nil
end

local function IsSpellKnown(spellID)
    spellID = tonumber(spellID)
    if not spellID or not C_SpellBook then return false end
    if type(C_SpellBook.IsSpellInSpellBook) == "function" then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
        if bank then
            local ok, known = pcall(C_SpellBook.IsSpellInSpellBook, spellID, bank, false)
            if ok then return known == true end
        end
        local ok, known = pcall(C_SpellBook.IsSpellInSpellBook, spellID)
        if ok then return known == true end
    end
    if type(C_SpellBook.IsSpellKnown) == "function" then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok then return known == true end
    end
    return false
end

local function ChallengeMapMatches(data, challengeMapID)
    if type(data) ~= "table" then return false end
    local cID = data.cId
    if type(cID) == "number" then return tonumber(cID) == challengeMapID end
    if type(cID) == "table" then return cID[challengeMapID] == true or cID[challengeMapID] == challengeMapID end
    return false
end

local function GetKnownDungeonTeleportSpell(challengeMapID)
    challengeMapID = tonumber(challengeMapID)
    local teleports = BearMinimum.Teleports
    local compendium = teleports and teleports.portalCompendium
    if not challengeMapID or type(compendium) ~= "table" then return nil end

    local bestSpellID
    for _, section in pairs(compendium) do
        for rawSpellID, data in pairs(type(section) == "table" and section.spells or {}) do
            local spellID = tonumber(rawSpellID)
            if spellID and ChallengeMapMatches(data, challengeMapID) and IsSpellKnown(spellID) then
                if not bestSpellID or spellID < bestSpellID then bestSpellID = spellID end
            end
        end
    end
    return bestSpellID
end

-- Keep the 1.7.209 portal contract exactly: it is runtime-proven working.
local function ClearTeleportAction(button)
    button:SetAttribute("type1", nil)
    button:SetAttribute("spell1", nil)
    button:SetAttribute("unit", nil)
    button:SetAttribute("checkselfcast", nil)
end

local function ApplyTeleportAction(button)
    ClearTeleportAction(button)
    local spellID = tonumber(button and button.teleportSpellID)
    if not spellID then return end
    button:SetAttribute("type1", "spell")
    button:SetAttribute("spell1", spellID)
    button:SetAttribute("unit", "player")
    button:SetAttribute("checkselfcast", true)
end

local function PrepareForTeleportAction()
    if type(IsFlying) == "function" and IsFlying() then
        if UIErrorsFrame and UIErrorsFrame.AddMessage then
            UIErrorsFrame:AddMessage("Land before using this teleport.", 1, 0.1, 0.1)
        end
        return false
    end
    if type(CancelShapeshiftForm) == "function" and type(GetShapeshiftForm) == "function" then
        local form = tonumber(GetShapeshiftForm() or 0) or 0
        if form > 0 then pcall(CancelShapeshiftForm) end
    end
    if type(IsMounted) == "function" and type(Dismount) == "function" and IsMounted() then
        pcall(Dismount)
    end
    return true
end

local function CreateScoreRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(LEFT_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", LEFT_INSET, FIRST_ROW_Y - ((index - 1) * ROW_HEIGHT))

    row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.nameText:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.nameText:SetSize(LEFT_NAME_WIDTH, ROW_HEIGHT)
    row.nameText:SetJustifyH("LEFT")
    row.nameText:SetJustifyV("MIDDLE")
    row.nameText:SetWordWrap(false)

    row.scoreText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.scoreText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.scoreText:SetSize(LEFT_WIDTH - LEFT_NAME_WIDTH - 4, ROW_HEIGHT)
    row.scoreText:SetJustifyH("RIGHT")
    row.scoreText:SetJustifyV("MIDDLE")
    row.scoreText:SetWordWrap(false)

    row:Hide()
    return row
end

local function CreateKeyRow(parent, index)
    local row = CreateFrame("Button", nil, parent, "InsecureActionButtonTemplate")
    row:SetSize(RIGHT_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -RIGHT_INSET, FIRST_ROW_Y - ((index - 1) * ROW_HEIGHT))
    row:RegisterForClicks("AnyDown", "AnyUp")

    row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.nameText:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.nameText:SetSize(RIGHT_NAME_WIDTH, ROW_HEIGHT)
    row.nameText:SetJustifyH("LEFT")
    row.nameText:SetJustifyV("MIDDLE")
    row.nameText:SetWordWrap(false)

    row.keyText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.keyText:SetPoint("LEFT", row.nameText, "RIGHT", 3, 0)
    row.keyText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.keyText:SetJustifyH("LEFT")
    row.keyText:SetJustifyV("MIDDLE")
    row.keyText:SetWordWrap(false)

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(row)
    if highlight.SetAtlas then
        highlight:SetAtlas("Options_List_Active", true)
    else
        highlight:SetColorTexture(1, 1, 1, 0.08)
    end
    row:SetHighlightTexture(highlight)

    row:SetScript("PreClick", function(self, mouseButton)
        ClearTeleportAction(self)
        if mouseButton and mouseButton ~= "LeftButton" then return end
        if not self.teleportSpellID or (InCombatLockdown and InCombatLockdown()) then return end
        if not PrepareForTeleportAction() then return end
        ApplyTeleportAction(self)
    end)
    row:SetScript("OnEnter", function(self)
        if not self.teleportDungeonName then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.teleportDungeonName, 1, 1, 1)
        if self.teleportSpellID then
            GameTooltip:AddLine("Click anywhere on this row to use your dungeon teleport.", 0.82, 0.82, 0.82, true)
        else
            GameTooltip:AddLine("Dungeon teleport not learned.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:Hide()
    return row
end

local function EnsurePanel()
    local child = ChallengesFrame and ChallengesFrame.WeeklyInfo and ChallengesFrame.WeeklyInfo.Child
    if not child then return nil end
    if panelRoot and panelRoot:GetParent() == child then return panelRoot end

    panelRoot = CreateFrame("Frame", "BearMinimumMythicPlusPartyPanel", child)
    panelRoot:SetAllPoints(child)
    panelRoot:SetFrameLevel((child.GetFrameLevel and child:GetFrameLevel() or 1) + 8)

    scoreHeader = panelRoot:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    scoreHeader:SetSize(LEFT_WIDTH, 20)
    scoreHeader:SetPoint("TOPLEFT", panelRoot, "TOPLEFT", LEFT_INSET, HEADER_Y)
    scoreHeader:SetJustifyH("LEFT")
    scoreHeader:SetText("Mythic Plus Score")

    keyHeader = panelRoot:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    keyHeader:SetSize(RIGHT_WIDTH, 20)
    keyHeader:SetPoint("TOPRIGHT", panelRoot, "TOPRIGHT", -RIGHT_INSET, HEADER_Y)
    keyHeader:SetJustifyH("LEFT")
    keyHeader:SetText("Party Keystones")

    for index = 1, MAX_PARTY_MEMBERS do
        scoreRows[index] = CreateScoreRow(panelRoot, index)
        keyRows[index] = CreateKeyRow(panelRoot, index)
    end

    panelRoot:Hide()
    return panelRoot
end

local function HidePanel()
    if panelRoot then panelRoot:Hide() end
end

local function GroupSignature(members)
    local names = {}
    for _, member in ipairs(members or {}) do names[#names + 1] = member.fullName or member.name or "" end
    table.sort(names)
    return table.concat(names, "|")
end

local function PruneReceivedKeystones(members)
    local allowed = {}
    for _, member in ipairs(members or {}) do
        for alias in pairs(member.aliases or {}) do allowed[alias] = true end
    end
    for alias in pairs(receivedKeystones) do
        if not allowed[alias] then receivedKeystones[alias] = nil end
    end
end

local function ReceiveLibKeystone(level, mapID, rating, playerName, channel)
    if (channel ~= "PARTY" and channel ~= "INSTANCE_CHAT") or type(playerName) ~= "string" then return end
    local keyLevel, challengeMapID = tonumber(level), tonumber(mapID)
    if not keyLevel or not challengeMapID then return end
    local members = BuildPartyMembers()
    for _, member in ipairs(members) do
        if member.unit ~= "player" and MemberMatchesName(member, playerName) then
            local data = { known = true }
            if keyLevel > 0 and challengeMapID > 0 then
                data.level, data.mapID = keyLevel, challengeMapID
            end
            for alias in pairs(member.aliases) do receivedKeystones[alias] = data end
            Panel:Refresh()
            return
        end
    end
end

local function ConnectLibKeystone(request)
    local lib = LibStub and LibStub("LibKeystone", true)
    if not lib then
        -- Receive the public LibKS wire format without redistributing third-party source.
        if request and IsInGroup and IsInGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
            local now = GetTime and GetTime() or 0
            if now - lastCompatRequestAt >= 4 then
                lastCompatRequestAt = now
                local ksChannel = (IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)) and "INSTANCE_CHAT" or ((IsInRaid and IsInRaid()) and "RAID" or "PARTY"); pcall(C_ChatInfo.SendAddonMessage, "LibKS", "R", ksChannel)
            end
        end
        return
    end
    if not libKeystoneRegistered and type(lib.Register) == "function" then
        local ok = pcall(lib.Register, libKeystoneListener, ReceiveLibKeystone)
        if ok then libKeystoneRegistered = true end
    end
    if request and type(lib.Request) == "function" and IsInGroup and IsInGroup() then
        local ksChannel = (IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)) and "INSTANCE_CHAT" or ((IsInRaid and IsInRaid()) and "RAID" or "PARTY"); pcall(lib.Request, ksChannel)
    end
end

local function GetBroadcastChannel()
    if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

local function BroadcastOwnKeystone(force)
    if not IsOn() or not C_ChatInfo or type(C_ChatInfo.SendAddonMessage) ~= "function" then return end
    local channel = GetBroadcastChannel()
    if not channel then return end

    local own = GetOwnKeystone()
    local mapID = own and tonumber(own.mapID) or 0
    local level = own and tonumber(own.level) or 0
    local payload = tostring(mapID or 0) .. ":" .. tostring(level or 0)
    local members = BuildPartyMembers()
    local signature = GroupSignature(members)
    if not force and payload == lastBroadcastPayload and signature == lastBroadcastGroupSignature then return end

    local ok = pcall(C_ChatInfo.SendAddonMessage, PREFIX, payload, channel)
    if ok then
        lastBroadcastPayload = payload
        lastBroadcastGroupSignature = signature
    end
end

local function IsPlayerSender(sender)
    local normalized = NormalizeName(sender)
    if not normalized then return false end
    local displayName, fullName = UnitIdentity("player")
    return normalized == NormalizeName(displayName) or normalized == NormalizeName(fullName)
end

local function RememberReceivedKeystone(sender, message)
    if type(sender) ~= "string" or type(message) ~= "string" or IsPlayerSender(sender) then return false end
    local mapID, level = message:match("^(%d+):(%d+)$")
    if not mapID or not level then return false end
    mapID, level = tonumber(mapID), tonumber(level)
    local data = { known = true }
    if mapID and mapID > 0 and level and level > 0 then
        data.mapID = mapID
        data.level = level
    end
    local fullAlias = NormalizeName(sender)
    local shortAlias = Ambiguate and NormalizeName(Ambiguate(sender, "short")) or nil
    if fullAlias then receivedKeystones[fullAlias] = data end
    if shortAlias then receivedKeystones[shortAlias] = data end
    return true
end

local function SetScoreRow(row, member)
    if not row or not member then return end
    row.nameText:SetText(ClassColorText(member.classFile, member.name))
    if member.scoreKnown then
        row.scoreText:SetText(DungeonScoreColorText(member.score))
    else
        row.scoreText:SetText("—")
    end
    row:Show()
end

local function SetKeyRow(row, member, keyData)
    if not row or not member then return end
    ClearTeleportAction(row)
    row.teleportSpellID = nil
    row.teleportDungeonName = nil
    row.nameText:SetText(ClassColorText(member.classFile, member.name))

    local dungeonName = keyData and keyData.mapID and GetMapName(keyData.mapID) or nil
    if dungeonName and keyData and keyData.level then
        row.keyText:SetText(ClassColorText(member.classFile, string.format("%s +%d", dungeonName, keyData.level)))
        row.teleportDungeonName = dungeonName
        row.teleportSpellID = GetKnownDungeonTeleportSpell(keyData.mapID)
        ApplyTeleportAction(row)
    else
        row.keyText:SetText("")
    end
    row:Show()
end

function Panel:Refresh()
    if InCombatLockdown and InCombatLockdown() then
        refreshPending = true
        return
    end
    refreshPending = false

    if not IsOn() or not ChallengesFrame or not ChallengesFrame:IsShown()
        or not ChallengesFrame.WeeklyInfo or not ChallengesFrame.WeeklyInfo:IsShown() then
        HidePanel()
        return
    end

    local root = EnsurePanel()
    if not root then return end
    local members = BuildPartyMembers()
    PruneReceivedKeystones(members)
    local openRaid = ReadOpenRaidKeystones()

    for index = 1, MAX_PARTY_MEMBERS do
        local member = members[index]
        local scoreRow = scoreRows[index]
        local keyRow = keyRows[index]
        if member then
            SetScoreRow(scoreRow, member)
            SetKeyRow(keyRow, member, GetMemberKeystone(member, openRaid))
        else
            scoreRow.nameText:SetText("")
            scoreRow.scoreText:SetText("")
            scoreRow:Hide()
            ClearTeleportAction(keyRow)
            keyRow.teleportSpellID = nil
            keyRow.teleportDungeonName = nil
            keyRow.nameText:SetText("")
            keyRow.keyText:SetText("")
            keyRow:Hide()
        end
    end

    root:Show()
end

local function HookChallengesFrame()
    if challengesHooked or not ChallengesFrame or not ChallengesFrame.WeeklyInfo or not ChallengesFrame.WeeklyInfo.Child then return end
    challengesHooked = true

    ChallengesFrame:HookScript("OnShow", function()
        if C_MythicPlus and type(C_MythicPlus.RequestMapInfo) == "function" then pcall(C_MythicPlus.RequestMapInfo) end
        BroadcastOwnKeystone(true)
        ConnectLibKeystone(true)
        if refreshTicker then refreshTicker:Cancel() end
        refreshTicker = C_Timer.NewTicker(REFRESH_SECONDS, function()
            if ChallengesFrame and ChallengesFrame:IsShown() then Panel:Refresh() end
        end)
        Panel:Refresh()
    end)
    ChallengesFrame:HookScript("OnHide", function()
        if refreshTicker then refreshTicker:Cancel(); refreshTicker = nil end
        HidePanel()
    end)

    if not challengesUpdateHooked and hooksecurefunc and type(ChallengesFrame_Update) == "function" then
        challengesUpdateHooked = true
        hooksecurefunc("ChallengesFrame_Update", function(target)
            if target == ChallengesFrame then Panel:Refresh() end
        end)
    end

    Panel:Refresh()
end

local function Initialize()
    if C_ChatInfo and type(C_ChatInfo.RegisterAddonMessagePrefix) == "function" then
        C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
        C_ChatInfo.RegisterAddonMessagePrefix("LibKS")
    end
    HookChallengesFrame()
    BroadcastOwnKeystone(true)
    ConnectLibKeystone(true)
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
eventFrame:RegisterEvent("CHAT_MSG_ADDON")
eventFrame:RegisterEvent("CHALLENGE_MODE_MAPS_UPDATE")
eventFrame:RegisterEvent("CHALLENGE_MODE_MEMBER_INFO_UPDATED")
eventFrame:RegisterEvent("CHALLENGE_MODE_COMPLETED")
eventFrame:RegisterEvent("CHALLENGE_MODE_RESET")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "ADDON_LOADED" then
        if arg1 == "Blizzard_ChallengesUI" then HookChallengesFrame() end
        return
    end

    if event == "PLAYER_LOGIN" then
        Initialize()
        return
    end

    if event == "CHAT_MSG_ADDON" then
        local prefix, message, channel, sender = arg1, arg2, arg3, arg4
        if prefix == "LibKS" and (channel == "PARTY" or channel == "INSTANCE_CHAT") and not libKeystoneRegistered then
            if message == "R" and not IsPlayerSender(sender) and IsOn() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
                local own = GetOwnKeystone()
                local level = own and own.level or 0
                local mapID = own and own.mapID or 0
                local rating = 0
                local summary = C_PlayerInfo and SafeCall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, "player")
                if type(summary) == "table" then rating = tonumber(summary.currentSeasonScore) or 0 end
                pcall(C_ChatInfo.SendAddonMessage, "LibKS", string.format("%d,%d,%d", level, mapID, rating), channel)
            else
                local level, mapID = type(message) == "string" and message:match("^(%d+),(%d+),%d+$")
                if level and mapID then ReceiveLibKeystone(tonumber(level), tonumber(mapID), nil, sender, channel) end
            end
            return
        end
        if prefix == PREFIX and RememberReceivedKeystone(sender, message) then Panel:Refresh() end
        return
    end

    if event == "GROUP_ROSTER_UPDATE" then
        local members = BuildPartyMembers()
        PruneReceivedKeystones(members)
        BroadcastOwnKeystone(true)
        ConnectLibKeystone(true)
        Panel:Refresh()
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        if refreshPending then Panel:Refresh() end
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        HookChallengesFrame()
        BroadcastOwnKeystone(true)
    elseif event == "CHALLENGE_MODE_MAPS_UPDATE" or event == "CHALLENGE_MODE_COMPLETED" or event == "CHALLENGE_MODE_RESET" then
        BroadcastOwnKeystone(false)
    end

    Panel:Refresh()
end)

HookChallengesFrame()
