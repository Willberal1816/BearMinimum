-- BearMinimum BenchList.
-- Global social boundaries that stop short of Blizzard ignore unless requested.

BearMinimum = BearMinimum or {}
BearMinimum.BenchList = BearMinimum.BenchList or {}

local BenchList = BearMinimum.BenchList
local frame
local menuHooked
local lfgHooked
local chatFiltersInstalled
local revision = 0
local lastGroupAlerts = {}

local TRIM = BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local CHANNELS = {
    { key = "ALL", label = "All Chat" },
    { key = "TRADE", label = "Trade" },
    { key = "SERVICES", label = "Services" },
    { key = "GENERAL", label = "General" },
    { key = "SAY", label = "Say" },
    { key = "YELL", label = "Yell" },
    { key = "EMOTE", label = "Emote" },
    { key = "WHISPER", label = "Whispers" },
    { key = "BN_WHISPER", label = "Battle.net Whispers" },
    { key = "PARTY", label = "Party" },
    { key = "RAID", label = "Raid" },
    { key = "INSTANCE", label = "Instance" },
    { key = "GUILD", label = "Guild" },
    { key = "OFFICER", label = "Officer" },
    { key = "CUSTOM", label = "Other Channels" },
}

local DURATION_OPTIONS = {
    { key = "1h", label = "1 hour", seconds = 60 * 60 },
    { key = "1d", label = "1 day", seconds = 24 * 60 * 60 },
    { key = "3d", label = "3 days", seconds = 3 * 24 * 60 * 60 },
    { key = "7d", label = "7 days", seconds = 7 * 24 * 60 * 60 },
    { key = "30d", label = "30 days", seconds = 30 * 24 * 60 * 60 },
    { key = "indefinite", label = "Indefinite", seconds = 0 },
}

local SECTION_DEFS = {
    silence = { label = "Silence", rank = 1 },
    doNotGroup = { label = "Do Not Group With", rank = 2 },
    fullIgnore = { label = "Full Ignore", rank = 3 },
}

local PUBLIC_SILENCE = { TRADE = true, SERVICES = true, GENERAL = true, SAY = true, YELL = true, EMOTE = true, CUSTOM = true }
local GROUP_SILENCE = { PARTY = true, RAID = true, INSTANCE = true }
local WHISPER_SILENCE = { WHISPER = true, BN_WHISPER = true }
local ALL_SILENCE = { ALL = true }

local CHAT_EVENTS = {
    "CHAT_MSG_SAY",
    "CHAT_MSG_YELL",
    "CHAT_MSG_EMOTE",
    "CHAT_MSG_TEXT_EMOTE",
    "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER",
    "CHAT_MSG_BN_WHISPER_INFORM",
    "CHAT_MSG_GUILD",
    "CHAT_MSG_OFFICER",
    "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_CHANNEL",
}

local function CopyChannelSet(src)
    local dst = {}
    for key, value in pairs(src or ALL_SILENCE) do
        if value == true then dst[key] = true end
    end
    return dst
end

local function CleanName(name)
    name = TRIM(name)
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:gsub("^%s*Battle%.net:%s*", ""):gsub("^%s*BNet:%s*", "")
    name = name:gsub("%s+%-", "-"):gsub("%-%s+", "-")
    return TRIM(name)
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

local function DisplayNameFromUnit(unit)
    if not unit or unit == "" then return "" end
    local name, realm
    if UnitFullName then
        name, realm = UnitFullName(unit)
    end
    name = TRIM(name or "")
    realm = TRIM(realm or "")
    if name == "" then return "" end
    if realm ~= "" then return name .. "-" .. realm end
    return name
end

local function NowSeconds()
    return (time and time()) or 0
end

local function ClampDurationSeconds(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return 0 end
    return math.floor(seconds)
end

local function FormatCalendarDate(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return "" end
    if date then return date("%Y-%m-%d", seconds) end
    return tostring(seconds)
end

local function FormatDuration(seconds)
    seconds = ClampDurationSeconds(seconds)
    if seconds <= 0 then return "Indefinite" end
    if seconds < 24 * 60 * 60 then
        local hours = math.max(1, math.floor((seconds + 3599) / 3600))
        return tostring(hours) .. (hours == 1 and " hour" or " hours")
    end
    local days = math.max(1, math.floor((seconds + 86399) / 86400))
    return tostring(days) .. (days == 1 and " day" or " days")
end

local function ApplyEntryDuration(entry, seconds)
    if type(entry) ~= "table" then return end
    seconds = ClampDurationSeconds(seconds)
    entry.durationSeconds = seconds
    if seconds > 0 then
        local addedAt = tonumber(entry.addedAt) or NowSeconds()
        entry.expiresAt = addedAt + seconds
    else
        entry.expiresAt = 0
    end
end

local function NormalizeEntry(entry, fallbackName)
    if type(entry) ~= "table" then return nil end
    entry.name = CleanName(entry.name or fallbackName or "")
    entry.addedAt = tonumber(entry.addedAt) or NowSeconds()
    entry.updatedAt = tonumber(entry.updatedAt) or entry.addedAt
    entry.reason = tostring(entry.reason or "")
    entry.levels = type(entry.levels) == "table" and entry.levels or {}
    entry.silenceChannels = type(entry.silenceChannels) == "table" and entry.silenceChannels or {}
    if entry.durationSeconds == nil and entry.expiresAt and tonumber(entry.expiresAt) and tonumber(entry.expiresAt) > 0 then
        entry.durationSeconds = math.max(0, tonumber(entry.expiresAt) - entry.addedAt)
    end
    ApplyEntryDuration(entry, entry.durationSeconds or 0)
    return entry
end

local function RemoveBlizzardIgnoreByName(name)
    name = CleanName(name)
    if name == "" then return false end
    if C_FriendList and type(C_FriendList.DelIgnore) == "function" then
        local ok = pcall(C_FriendList.DelIgnore, name)
        return ok == true
    end
    if C_FriendList and type(C_FriendList.RemoveIgnore) == "function" then
        local ok = pcall(C_FriendList.RemoveIgnore, name)
        return ok == true
    end
    if type(DelIgnore) == "function" then
        local ok = pcall(DelIgnore, name)
        return ok == true
    end
    return false
end

local function EntryExpired(entry, now)
    if type(entry) ~= "table" then return false end
    local expiresAt = tonumber(entry.expiresAt) or 0
    return expiresAt > 0 and (tonumber(now) or NowSeconds()) >= expiresAt
end

local function CleanupExpiredEntries(db)
    if type(db) ~= "table" or type(db.entries) ~= "table" then return end
    local now = NowSeconds()
    local removed = false
    for key, entry in pairs(db.entries) do
        if type(entry) == "table" then
            NormalizeEntry(entry, key)
            if EntryExpired(entry, now) then
                if entry.levels and entry.levels.fullIgnore then
                    RemoveBlizzardIgnoreByName(entry.name or key)
                end
                db.entries[key] = nil
                removed = true
            end
        else
            db.entries[key] = nil
            removed = true
        end
    end
    if removed then revision = revision + 1 end
end

local function DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.BenchList = BearMinimumDB.craft.BenchList or {}
    local db = BearMinimumDB.craft.BenchList
    db.entries = db.entries or {}
    db.version = 2
    CleanupExpiredEntries(db)
    return db
end

local function BumpRevision()
    revision = revision + 1
    if BearMinimum_OrderScout_RefreshContactsView then
        BearMinimum_OrderScout_RefreshContactsView()
    end
end

local function FindEntry(name)
    local db = DB()
    local key = NormalizeKey(name)
    if key ~= "" and db.entries[key] then
        return db.entries[key], key
    end

    local short = ShortKey(name)
    if short == "" then return nil, key end
    for entryKey, entry in pairs(db.entries) do
        if entry and ShortKey(entry.name or entryKey) == short then
            return entry, entryKey
        end
    end
    return nil, key
end

local function EnsureEntry(name)
    local db = DB()
    name = CleanName(name)
    if name == "" then return nil end
    local entry, key = FindEntry(name)
    key = key ~= "" and key or NormalizeKey(name)
    if not entry then
        entry = { name = name, addedAt = NowSeconds(), updatedAt = NowSeconds(), levels = {}, silenceChannels = {}, durationSeconds = 0, expiresAt = 0, reason = "" }
        db.entries[key] = entry
    end
    NormalizeEntry(entry, name)
    entry.name = entry.name ~= "" and entry.name or name
    entry.updatedAt = NowSeconds()
    return entry, key
end

local function RemoveEntryIfEmpty(key, entry)
    if not key or key == "" or type(entry) ~= "table" then return end
    local levels = entry.levels or {}
    if not levels.silence and not levels.doNotGroup and not levels.fullIgnore then
        DB().entries[key] = nil
    end
end

local function Feedback(message, r, g, b)
    message = TRIM(message)
    if message == "" then return end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, r or 1, g or 0.82, b or 0)
    elseif BearMinimum and BearMinimum.Print then
        BearMinimum.Print(message)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum:|r " .. message)
    end
end

local function PurgeOrderScoutActiveLeadsForBenchListName(name)
    name = CleanName(name)
    if name == "" then
        return
    end

    if COS_RemoveMatchedMessagesForCustomer then
        COS_RemoveMatchedMessagesForCustomer(name, { source = "benchlist" })
    end
    if BearMinimum_UpdateMinimapUnreadAlert then
        BearMinimum_UpdateMinimapUnreadAlert()
    end
    if BearMinimum_OrderScout_RefreshContactsView then
        BearMinimum_OrderScout_RefreshContactsView()
    end
end

local function ChannelSetText(channels)
    channels = type(channels) == "table" and channels or ALL_SILENCE
    if channels.ALL then return "All Chat" end
    local labels = {}
    for _, def in ipairs(CHANNELS) do
        if def.key ~= "ALL" and channels[def.key] then
            labels[#labels + 1] = def.label
        end
    end
    if #labels == 0 then return "No channels" end
    return table.concat(labels, ", ")
end

local function GetPrimarySection(entry)
    local levels = entry and entry.levels or {}
    if levels.silence then return "silence" end
    if levels.doNotGroup then return "doNotGroup" end
    if levels.fullIgnore then return "fullIgnore" end
    return ""
end

local function GetSectionLabel(entry)
    local section = GetPrimarySection(entry)
    return (SECTION_DEFS[section] and SECTION_DEFS[section].label) or "BenchList"
end

local function GetSectionRank(entry)
    local section = GetPrimarySection(entry)
    return (SECTION_DEFS[section] and SECTION_DEFS[section].rank) or 99
end

local function SetPrimarySection(entry, section, channels)
    if type(entry) ~= "table" then return end
    entry.levels = {}
    if section == "silence" then
        entry.levels.silence = true
        entry.silenceChannels = CopyChannelSet(channels or ALL_SILENCE)
    elseif section == "doNotGroup" then
        entry.levels.doNotGroup = true
        entry.silenceChannels = {}
    elseif section == "fullIgnore" then
        entry.levels.fullIgnore = true
        entry.silenceChannels = {}
    end
    entry.updatedAt = NowSeconds()
end

local function EventChannelKey(event, channelName)
    if event == "CHAT_MSG_SAY" then return "SAY" end
    if event == "CHAT_MSG_YELL" then return "YELL" end
    if event == "CHAT_MSG_EMOTE" or event == "CHAT_MSG_TEXT_EMOTE" then return "EMOTE" end
    if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then return "WHISPER" end
    if event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" then return "BN_WHISPER" end
    if event == "CHAT_MSG_GUILD" then return "GUILD" end
    if event == "CHAT_MSG_OFFICER" then return "OFFICER" end
    if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_PARTY_LEADER" then return "PARTY" end
    if event == "CHAT_MSG_RAID" or event == "CHAT_MSG_RAID_LEADER" or event == "CHAT_MSG_RAID_WARNING" then return "RAID" end
    if event == "CHAT_MSG_INSTANCE_CHAT" or event == "CHAT_MSG_INSTANCE_CHAT_LEADER" then return "INSTANCE" end
    if event == "CHAT_MSG_CHANNEL" then
        local channel = tostring(channelName or ""):lower()
        if channel:find("trade", 1, true) then return "TRADE" end
        if channel:find("services", 1, true) then return "SERVICES" end
        if channel:find("general", 1, true) then return "GENERAL" end
        return "CUSTOM"
    end
    return "CUSTOM"
end

local function ChannelsAllow(channels, channelKey)
    channels = type(channels) == "table" and channels or ALL_SILENCE
    if channels.ALL then return true end
    if channelKey and channels[channelKey] then return true end
    return false
end

local function ChatFilter(chatFrame, event, message, author, ...)
    local entry = FindEntry(author)
    if not (entry and entry.levels and entry.levels.silence) then
        return false
    end
    local channelString = select(2, ...)
    local channelName = select(7, ...)
    local channelKey = EventChannelKey(event, channelName or channelString)
    if ChannelsAllow(entry.silenceChannels, channelKey) then
        return true
    end
    return false
end

local function InstallChatFilters()
    if chatFiltersInstalled or not ChatFrame_AddMessageEventFilter then return end
    chatFiltersInstalled = true
    for _, event in ipairs(CHAT_EVENTS) do
        ChatFrame_AddMessageEventFilter(event, ChatFilter)
    end
end

local function IsDoNotGroupName(name)
    local entry = FindEntry(name)
    return entry and entry.levels and entry.levels.doNotGroup == true
end

local function AlertDoNotGroup(name, sourceText)
    local entry, key = FindEntry(name)
    if not (entry and entry.levels and entry.levels.doNotGroup) then return end
    local now = GetTime and GetTime() or 0
    if now > 0 and lastGroupAlerts[key] and (now - lastGroupAlerts[key]) < 30 then return end
    lastGroupAlerts[key] = now

    local text = "BenchList: " .. (entry.name or name) .. " is marked Do Not Group With."
    Feedback(text, 1, 0.25, 0.2)

    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or nil)
    end

    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs.BEARMINIMUM_BENCHLIST_DNG_ALERT = StaticPopupDialogs.BEARMINIMUM_BENCHLIST_DNG_ALERT or {
            text = "%s",
            button1 = OKAY,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
        }
        StaticPopup_Show("BEARMINIMUM_BENCHLIST_DNG_ALERT", text .. (sourceText and ("\n" .. sourceText) or ""))
    end
end

local function CheckGroupRoster()
    local units = { "player" }
    if IsInRaid and IsInRaid() then
        for i = 1, 40 do units[#units + 1] = "raid" .. i end
    else
        for i = 1, 4 do units[#units + 1] = "party" .. i end
    end
    for _, unit in ipairs(units) do
        if UnitExists and UnitExists(unit) and not UnitIsUnit(unit, "player") then
            local name = DisplayNameFromUnit(unit)
            if name ~= "" then
                AlertDoNotGroup(name, "They are currently in your group.")
            end
        end
    end
end

local function ScanLFGEntry(entry)
    if not (entry and C_LFGList and C_LFGList.GetSearchResultInfo) then return end
    local resultID = entry.resultID or entry.searchResultID or entry.selectedResultID or entry.id
    if not resultID and entry.GetElementData then
        local ok, data = pcall(entry.GetElementData, entry)
        if ok and type(data) == "table" then
            resultID = data.resultID or data.searchResultID or data.selectedResultID or data.id
        end
    end
    resultID = tonumber(resultID)
    if not resultID then return end

    local ok, info = pcall(C_LFGList.GetSearchResultInfo, resultID)
    if not ok or type(info) ~= "table" then return end
    local leader = info.leaderName or info.leaderNameWithRealm or info.name
    if not IsDoNotGroupName(leader) then
        if entry.BearMinimumBenchListBadge then entry.BearMinimumBenchListBadge:Hide() end
        if entry.SetAlpha then entry:SetAlpha(1) end
        return
    end

    if not entry.BearMinimumBenchListBadge then
        local badge = entry:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        badge:SetPoint("TOPRIGHT", entry, "TOPRIGHT", -8, -4)
        badge:SetTextColor(1, 0.25, 0.2, 1)
        entry.BearMinimumBenchListBadge = badge
    end
    entry.BearMinimumBenchListBadge:SetText("BenchList")
    entry.BearMinimumBenchListBadge:Show()

    if entry.SetAlpha then entry:SetAlpha(0.55) end
end

local function ScanVisibleLFGEntries()
    local panel = LFGListFrame and LFGListFrame.SearchPanel
    if not panel then return end
    if panel.ScrollBox and panel.ScrollBox.ForEachFrame then
        panel.ScrollBox:ForEachFrame(ScanLFGEntry)
    end
    local scrollFrame = panel.ScrollFrame or panel.scrollFrame or panel.list or panel.resultsFrame
    local buttons = scrollFrame and (scrollFrame.buttons or scrollFrame.Buttons)
    if type(buttons) == "table" then
        for _, entry in ipairs(buttons) do ScanLFGEntry(entry) end
    end
end

local function HookLFG()
    if lfgHooked then return end
    lfgHooked = true
    if hooksecurefunc then
        if LFGListSearchEntry_Update then
            hooksecurefunc("LFGListSearchEntry_Update", ScanLFGEntry)
        end
        if LFGListSearchPanel_UpdateResultList then
            hooksecurefunc("LFGListSearchPanel_UpdateResultList", function()
                if C_Timer and C_Timer.After then C_Timer.After(0, ScanVisibleLFGEntries) else ScanVisibleLFGEntries() end
            end)
        end
    end
end

local function AddBenchMenuButtons(rootDescription, name)
    if not (rootDescription and rootDescription.CreateButton) then return end
    name = CleanName(name)
    if name == "" then return end

    local entry = FindEntry(name)
    if rootDescription.CreateDivider then rootDescription:CreateDivider() end
    if rootDescription.CreateTitle then rootDescription:CreateTitle("BearMinimum BenchList") end
    rootDescription:CreateButton("Silence Player", function() COS_BenchListSetSilence(name, true, ALL_SILENCE) end)
    rootDescription:CreateButton("Silence in Trade/Services", function() COS_BenchListSetSilenceChannels(name, { TRADE = true, SERVICES = true }) end)
    rootDescription:CreateButton("Do Not Group With", function() COS_BenchListSetDoNotGroup(name, true) end)
    rootDescription:CreateButton("Full Ignore", function() COS_BenchListFullIgnore(name) end)
    if entry then
        rootDescription:CreateButton("Set Reason...", function() COS_BenchListPromptReason(name) end)
        for _, option in ipairs(DURATION_OPTIONS) do
            rootDescription:CreateButton("Duration: " .. option.label, function() COS_BenchListSetDuration(name, option.seconds) end)
        end
        rootDescription:CreateButton("Remove from BenchList", function() COS_BenchListClear(name) end)
    end
end

local function ContextName(contextData)
    if type(contextData) ~= "table" then return "" end
    if contextData.name then return contextData.name end
    if contextData.unit then return DisplayNameFromUnit(contextData.unit) end
    if contextData.chatTarget then return contextData.chatTarget end
    if contextData.playerName then return contextData.playerName end
    if contextData.guid and GetPlayerInfoByGUID then
        local _, _, _, _, _, name = GetPlayerInfoByGUID(contextData.guid)
        if name then return name end
    end
    return ""
end

local function HookBlizzardPlayerMenus()
    if menuHooked then return end
    menuHooked = true
    -- Retail 12.1 protects sibling UnitPopup actions such as Copy Character Name.
    -- Do not register BearMinimum callbacks on Blizzard-owned player menus. BenchList
    -- remains available from BearMinimum-owned context menus via COS_BenchListApplyContextRows.
end

local function EnsureFrame()
    if frame then return frame end
    frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    frame:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED")
    frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            InstallChatFilters()
            HookBlizzardPlayerMenus()
            HookLFG()
            if C_Timer and C_Timer.After then C_Timer.After(1, CheckGroupRoster) else CheckGroupRoster() end
        elseif event == "GROUP_ROSTER_UPDATE" then
            CheckGroupRoster()
        elseif event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" or event == "LFG_LIST_SEARCH_RESULT_UPDATED" then
            if C_Timer and C_Timer.After then C_Timer.After(0, ScanVisibleLFGEntries) else ScanVisibleLFGEntries() end
        end
    end)
    return frame
end

function COS_GetBenchListRevision()
    return revision
end

function COS_GetBenchListChannels()
    return CHANNELS
end

function COS_BenchListHasEntry(name)
    return FindEntry(name) ~= nil
end

function COS_BenchListClear(name)
    local entry, key = FindEntry(name)
    if not entry then return false end
    if entry.levels and entry.levels.fullIgnore then
        RemoveBlizzardIgnoreByName(entry.name or name)
    end
    DB().entries[key] = nil
    BumpRevision()
    Feedback("BenchList removed: " .. (entry.name or name), 0.35, 1, 0.35)
    return true
end

function COS_BenchListSetSilence(name, enabled, channels)
    local entry, key = EnsureEntry(name)
    if not entry then return false end
    if enabled then
        SetPrimarySection(entry, "silence", channels or ALL_SILENCE)
    else
        entry.levels.silence = false
        entry.silenceChannels = {}
    end
    RemoveEntryIfEmpty(key, entry)
    InstallChatFilters()
    BumpRevision()
    if enabled then
        PurgeOrderScoutActiveLeadsForBenchListName(name)
    end
    Feedback((enabled and "Silenced: " or "Unsilenced: ") .. CleanName(name), enabled and 1 or 0.35, enabled and 0.82 or 1, enabled and 0 or 0.35)
    return true
end

function COS_BenchListToggleSilence(name, channels)
    local entry = FindEntry(name)
    local enabled = not (entry and entry.levels and entry.levels.silence)
    return COS_BenchListSetSilence(name, enabled, channels or ALL_SILENCE)
end

function COS_BenchListSetSilenceChannels(name, channels)
    local entry = EnsureEntry(name)
    if not entry then return false end
    SetPrimarySection(entry, "silence", channels or ALL_SILENCE)
    InstallChatFilters()
    BumpRevision()
    PurgeOrderScoutActiveLeadsForBenchListName(name)
    Feedback("Silence channels updated: " .. CleanName(name), 1, 0.82, 0)
    return true
end

function COS_BenchListSetDoNotGroup(name, enabled)
    local entry, key = EnsureEntry(name)
    if not entry then return false end
    if enabled then
        SetPrimarySection(entry, "doNotGroup")
    else
        entry.levels.doNotGroup = false
    end
    RemoveEntryIfEmpty(key, entry)
    BumpRevision()
    Feedback((enabled and "Do Not Group With: " or "Group warning cleared: ") .. CleanName(name), enabled and 1 or 0.35, enabled and 0.25 or 1, enabled and 0.2 or 0.35)
    if enabled then CheckGroupRoster() end
    return true
end

function COS_BenchListToggleDoNotGroup(name)
    local entry = FindEntry(name)
    local enabled = not (entry and entry.levels and entry.levels.doNotGroup)
    return COS_BenchListSetDoNotGroup(name, enabled)
end

function COS_BenchListFullIgnore(name)
    name = CleanName(name)
    if name == "" then return false end
    local ok = false
    if COS_AddBlizzardIgnoreByName then
        ok = COS_AddBlizzardIgnoreByName(name)
    elseif C_FriendList and type(C_FriendList.AddIgnore) == "function" then
        ok = pcall(C_FriendList.AddIgnore, name)
    elseif AddIgnore then
        ok = pcall(AddIgnore, name)
    end
    local entry = EnsureEntry(name)
    if entry then SetPrimarySection(entry, "fullIgnore") end
    BumpRevision()
    PurgeOrderScoutActiveLeadsForBenchListName(name)
    Feedback(ok and ("Blizzard ignored: " .. name) or ("Full Ignore requested: " .. name), ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
    return ok
end

function COS_BenchListGetStatusText(name)
    local entry = FindEntry(name)
    if not entry then return "" end
    local levels = entry.levels or {}
    local parts = {}
    if levels.silence then parts[#parts + 1] = "Silence: " .. ChannelSetText(entry.silenceChannels) end
    if levels.doNotGroup then parts[#parts + 1] = "Do Not Group With" end
    if levels.fullIgnore then parts[#parts + 1] = "Full Ignore" end
    return table.concat(parts, " • ")
end

function COS_BenchListGetEntry(name)
    local entry = FindEntry(name)
    return entry
end

function COS_BenchListIsDoNotGroup(name)
    return IsDoNotGroupName(name)
end

function COS_GetBenchListRecords()
    local db = DB()
    local list = {}
    for key, entry in pairs(db.entries or {}) do
        if type(entry) == "table" then
            NormalizeEntry(entry, key)
            local statusText = COS_BenchListGetStatusText(entry.name or key)
            local reason = tostring(entry.reason or "")
            list[#list + 1] = {
                uniqueKey = key,
                name = entry.name or key,
                lastMessage = reason ~= "" and reason or statusText,
                statusText = statusText,
                benchListEntry = entry,
                benchSection = GetPrimarySection(entry),
                benchSectionLabel = GetSectionLabel(entry),
                benchSectionRank = GetSectionRank(entry),
                addedAt = tonumber(entry.addedAt) or 0,
                addedText = FormatCalendarDate(entry.addedAt),
                durationSeconds = tonumber(entry.durationSeconds) or 0,
                durationText = FormatDuration(entry.durationSeconds),
                expiresAt = tonumber(entry.expiresAt) or 0,
                expiresText = (tonumber(entry.expiresAt) or 0) > 0 and FormatCalendarDate(entry.expiresAt) or "Never",
                reason = reason,
                friendActivityText = table.concat({ statusText, reason }, " "),
                lastContactTime = tonumber(entry.updatedAt or entry.addedAt) or 0,
            }
        end
    end
    table.sort(list, function(a, b)
        if (tonumber(a.benchSectionRank) or 99) ~= (tonumber(b.benchSectionRank) or 99) then
            return (tonumber(a.benchSectionRank) or 99) < (tonumber(b.benchSectionRank) or 99)
        end
        return tostring(a.name or ""):lower() < tostring(b.name or ""):lower()
    end)
    return list
end

function COS_BenchListGetFirstName()
    local list = COS_GetBenchListRecords()
    return list[1] and list[1].name or ""
end

function COS_BenchListGetDurationOptions()
    return DURATION_OPTIONS
end

function COS_BenchListSetDuration(name, seconds)
    local entry = EnsureEntry(name)
    if not entry then return false end
    ApplyEntryDuration(entry, seconds)
    entry.updatedAt = NowSeconds()
    BumpRevision()
    Feedback("BenchList duration updated: " .. CleanName(name) .. " - " .. FormatDuration(entry.durationSeconds), 1, 0.82, 0)
    return true
end

function COS_BenchListSetReason(name, reason)
    local entry = EnsureEntry(name)
    if not entry then return false end
    entry.reason = TRIM(reason or "")
    entry.updatedAt = NowSeconds()
    BumpRevision()
    Feedback("BenchList reason updated: " .. CleanName(name), 0.35, 1, 0.35)
    return true
end

function COS_BenchListPromptReason(name)
    name = CleanName(name)
    if name == "" or not (StaticPopupDialogs and StaticPopup_Show) then return false end
    StaticPopupDialogs.BEARMINIMUM_BENCHLIST_REASON = StaticPopupDialogs.BEARMINIMUM_BENCHLIST_REASON or {
        text = "BenchList reason for %s",
        button1 = ACCEPT,
        button2 = CANCEL,
        hasEditBox = true,
        maxLetters = 160,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function(self, data)
            local editBox = self and (self.editBox or self.EditBox)
            if data and editBox and COS_BenchListSetReason then
                COS_BenchListSetReason(data.name, editBox:GetText() or "")
            end
        end,
        OnShow = function(self, data)
            local editBox = self and (self.editBox or self.EditBox)
            if editBox then
                editBox:SetText((data and data.reason) or "")
                editBox:HighlightText()
                editBox:SetFocus()
            end
        end,
    }
    local entry = FindEntry(name)
    local data = { name = name, reason = entry and entry.reason or "" }
    local popup = StaticPopup_Show("BEARMINIMUM_BENCHLIST_REASON", name, nil, data)
    if popup then popup.data = data end
    return popup ~= nil
end

function COS_BenchListMoveToSection(name, section)
    if section == "silence" then
        return COS_BenchListSetSilence(name, true, ALL_SILENCE)
    elseif section == "doNotGroup" then
        return COS_BenchListSetDoNotGroup(name, true)
    elseif section == "fullIgnore" then
        return COS_BenchListFullIgnore(name)
    end
    return false
end

function COS_BenchListApplyContextRows(addRow, menu, name)
    if type(addRow) ~= "function" then return end
    name = CleanName(name)
    if name == "" then return end
    local entry = FindEntry(name)
    addRow(menu, "Silence Player", true, function() COS_BenchListSetSilence(name, true, ALL_SILENCE) end)
    addRow(menu, "Silence in Trade/Services", true, function() COS_BenchListSetSilenceChannels(name, { TRADE = true, SERVICES = true }) end)
    addRow(menu, "Silence in Public Channels", true, function() COS_BenchListSetSilenceChannels(name, PUBLIC_SILENCE) end)
    addRow(menu, "Silence in Group Channels", true, function() COS_BenchListSetSilenceChannels(name, GROUP_SILENCE) end)
    addRow(menu, "Silence Whispers", true, function() COS_BenchListSetSilenceChannels(name, WHISPER_SILENCE) end)
    addRow(menu, "Do Not Group With", true, function() COS_BenchListSetDoNotGroup(name, true) end)
    addRow(menu, "Full Ignore", true, function() COS_BenchListFullIgnore(name) end)
    if entry then
        addRow(menu, "Duration", false, nil)
        for _, option in ipairs(DURATION_OPTIONS) do
            local selected = (tonumber(entry.durationSeconds) or 0) == (tonumber(option.seconds) or 0)
            addRow(menu, (selected and "|TInterface\\Buttons\\UI-CheckBox-Check:12:12|t " or "") .. option.label, true, function() COS_BenchListSetDuration(name, option.seconds) end)
        end
        addRow(menu, "Set Reason...", true, function() COS_BenchListPromptReason(name) end)
        if TRIM(entry.reason or "") ~= "" then
            addRow(menu, "Clear Reason", true, function() COS_BenchListSetReason(name, "") end)
        end
        addRow(menu, "Remove from BenchList", true, function() COS_BenchListClear(name) end)
    end
end

EnsureFrame()
InstallChatFilters()
HookBlizzardPlayerMenus()
HookLFG()
