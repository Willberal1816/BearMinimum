-- BearMinimum OrderScout customer history identity and report helpers.
-- Split out of LeadsWindow.lua to reduce top-level local pressure.

function COS_CleanPlayerContextName(name)
    name = tostring(name or "")
    if StripChatMarkup then
        name = StripChatMarkup(name)
    else
        name = name:gsub("|c%x%x%x%x%x%x%x%x", "")
        name = name:gsub("|r", "")
        name = name:gsub("|H.-|h(.-)|h", "%1")
        name = name:gsub("|T.-|t", "")
        name = name:gsub("|A.-|a", "")
    end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

function COS_IsBNetHistoryRecord(record, event, customerName)
    local conversationType = tostring((event and event.conversationType) or (record and record.conversationType) or ""):lower()
    local replyTransport = tostring((event and event.replyTransport) or (record and record.replyTransport) or ""):lower()
    local channel = tostring(event and event.channel or ""):lower()
    local name = tostring(customerName or (record and record.name) or ""):lower()
    return conversationType == "bnet" or replyTransport == "bnet" or channel == "bnet whisper" or name:match("^%s*bnet:") ~= nil
end

function COS_CleanBNetDisplayName(name)
    name = COS_CleanPlayerContextName(name)
    name = name:gsub("^%s*Battle%.net:%s*", "")
    name = name:gsub("^%s*BNet:%s*", "")
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

function COS_StripRealmForSocialDisplay(name)
    name = COS_CleanPlayerContextName(name)
    if name == "" then
        return ""
    end
    return (name:gsub("%-.*$", "")):gsub("^%s+", ""):gsub("%s+$", "")
end

function COS_GetHistoryListDisplayName(customerName, record, event)
    local override = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record or customerName) or ""
    if override ~= "" then
        return override
    end

    if COS_IsBNetHistoryRecord(record, event, customerName) then
        local fullName = COS_GetBNetGameFullName(record, event)
        local shortName = COS_StripRealmForSocialDisplay(fullName)
        if shortName ~= "" then
            return shortName
        end
        return COS_GetBNetDisplayName(record, event, customerName)
    end

    return COS_StripRealmForSocialDisplay(customerName or (record and record.name) or "")
end

function COS_FormatHistoryListDisplayName(customerName, record, event)
    local displayName = COS_GetHistoryListDisplayName(customerName, record, event)
    if displayName == "" then
        displayName = "Unknown"
    end

    local classToken = COS_IsBNetHistoryRecord(record, event, customerName) and BearMinimum_OrderScout_GetBNetGameClassToken(record, event) or (record and record.lastSenderClass)
    if COS_FormatPlayerNameWithClassColor then
        return COS_FormatPlayerNameWithClassColor(displayName, classToken)
    end
    return "|cffffd100" .. displayName .. "|r"
end

function COS_GetHistoryHeaderDisplayName(customerName, record, event)
    if COS_IsBNetHistoryRecord(record, event, customerName) then
        local fullName = COS_GetBNetGameFullName(record, event)
        if fullName ~= "" then
            return fullName
        end
        return COS_GetBNetDisplayName(record, event, customerName)
    end

    local fullName = COS_CleanPlayerContextName(customerName or (record and record.name) or "")
    return fullName ~= "" and fullName or "Unknown"
end

function COS_FormatHistoryHeaderDisplayName(customerName, record, event)
    local displayName = COS_GetHistoryHeaderDisplayName(customerName, record, event)
    local classToken = COS_IsBNetHistoryRecord(record, event, customerName) and BearMinimum_OrderScout_GetBNetGameClassToken(record, event) or (record and record.lastSenderClass)
    if COS_FormatPlayerNameWithClassColor then
        return COS_FormatPlayerNameWithClassColor(displayName, classToken)
    end
    return "|cffffd100" .. displayName .. "|r"
end

function COS_GetBNetDisplayName(record, event, customerName)
    local displayName = (event and event.bnetDisplayName) or (record and record.bnetDisplayName) or customerName or (record and record.name) or ""
    displayName = COS_CleanBNetDisplayName(displayName)
    if displayName == "" then
        displayName = "Battle.net Friend"
    end
    return displayName
end

function COS_UpdateRecordBNetGameInfo(record, info)
    if type(record) ~= "table" or type(info) ~= "table" then
        return
    end

    if info.characterName and info.characterName ~= "" then record.bnetCharacterName = info.characterName end
    if info.realmName and info.realmName ~= "" then record.bnetRealmName = info.realmName end
    if info.fullName and info.fullName ~= "" then record.bnetFullName = info.fullName end
    if info.gameAccountID then record.bnetGameAccountID = info.gameAccountID end
    if info.classToken and info.classToken ~= "" then
        record.bnetClass = info.classToken
        record.lastSenderClass = info.classToken
        if COS_CachePlayerClass then
            if info.fullName and info.fullName ~= "" then
                COS_CachePlayerClass(info.fullName, info.classToken)
            end
            local fullName = COS_BuildPlayerFullName and COS_BuildPlayerFullName(info.characterName, info.realmName) or ""
            if fullName ~= "" then
                COS_CachePlayerClass(fullName, info.classToken)
            end
        end
    end
end

function BearMinimum_OrderScout_GetBNetGameClassToken(record, event)
    local classToken = (event and (event.bnetClass or event.bnetClassToken or event.senderClass or event.classToken))
        or (record and (record.bnetClass or record.lastSenderClass))
    if COS_NormalizePlayerClassToken then
        classToken = COS_NormalizePlayerClassToken(classToken)
    end
    if classToken then
        return classToken
    end

    local fullName = COS_GetBNetGameFullName and COS_GetBNetGameFullName(record, event) or ""
    if fullName ~= "" and COS_GetCachedPlayerClass then
        classToken = COS_GetCachedPlayerClass(fullName)
        if classToken then
            return classToken
        end
    end

    local bnetAccountID = tonumber((event and event.bnSenderID) or (record and record.bnSenderID))
    if bnetAccountID and COS_ResolveBNetGameCharacterInfo then
        local info = COS_ResolveBNetGameCharacterInfo(bnetAccountID)
        if info then
            COS_UpdateRecordBNetGameInfo(record, info)
            classToken = info.classToken
            if COS_NormalizePlayerClassToken then
                classToken = COS_NormalizePlayerClassToken(classToken)
            end
            if classToken then
                return classToken
            end
            if info.fullName and info.fullName ~= "" and COS_GetCachedPlayerClass then
                return COS_GetCachedPlayerClass(info.fullName)
            end
        end
    end

    return nil
end

function COS_GetBNetGameFullName(record, event)
    local fullName = COS_CleanPlayerContextName((event and event.bnetFullName) or (record and record.bnetFullName) or "")
    if fullName ~= "" then
        return fullName
    end

    local characterName = (event and event.bnetCharacterName) or (record and record.bnetCharacterName)
    local realmName = (event and event.bnetRealmName) or (record and record.bnetRealmName)
    if COS_BuildPlayerFullName then
        fullName = COS_BuildPlayerFullName(characterName, realmName)
        if fullName ~= "" then
            return fullName
        end
    end

    local bnetAccountID = tonumber((event and event.bnSenderID) or (record and record.bnSenderID))
    if bnetAccountID and COS_ResolveBNetGameCharacterInfo then
        local info = COS_ResolveBNetGameCharacterInfo(bnetAccountID)
        if info and info.fullName and info.fullName ~= "" then
            COS_UpdateRecordBNetGameInfo(record, info)
            return info.fullName
        end
    end

    return ""
end

function COS_GetHistoryCopyName(customerName, record, event)
    if COS_IsBNetHistoryRecord(record, event, customerName) then
        local bnetFullName = COS_GetBNetGameFullName(record, event)
        if bnetFullName ~= "" then
            return bnetFullName
        end
        return COS_GetBNetDisplayName(record, event, customerName)
    end

    return COS_CleanPlayerContextName(customerName or (record and record.name) or "")
end

function COS_GetHistoryDisplayName(customerName, record, event)
    local override = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record or customerName) or ""
    if override ~= "" then
        return override
    end

    if COS_IsBNetHistoryRecord(record, event, customerName) then
        return COS_GetBNetDisplayName(record, event, customerName)
    end

    return COS_CleanPlayerContextName(customerName or (record and record.name) or "")
end

function COS_FormatHistoryDisplayName(customerName, record, event)
    local override = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record or customerName) or ""
    if override ~= "" then
        local classToken = COS_IsBNetHistoryRecord(record, event, customerName) and BearMinimum_OrderScout_GetBNetGameClassToken(record, event) or (record and record.lastSenderClass)
        if COS_FormatPlayerNameWithClassColor then
            return COS_FormatPlayerNameWithClassColor(override, classToken)
        end
        return "|cffffd100" .. override .. "|r"
    end

    if COS_IsBNetHistoryRecord(record, event, customerName) then
        local bnetDisplayName = COS_GetBNetDisplayName(record, event, customerName)
        local classToken = BearMinimum_OrderScout_GetBNetGameClassToken(record, event)
        if COS_FormatPlayerNameWithClassColor then
            return COS_FormatPlayerNameWithClassColor(bnetDisplayName, classToken)
        end
        return "|cffffd100" .. bnetDisplayName .. "|r"
    end

    local displayName = COS_CleanPlayerContextName(customerName or (record and record.name) or "Unknown")
    if COS_FormatPlayerNameWithClassColor then
        return COS_FormatPlayerNameWithClassColor(displayName, record and record.lastSenderClass)
    end
    return "|cffffd100" .. displayName .. "|r"
end

function COS_CopyHistoryPlayerName(customerName, record, event)
    local name = COS_GetHistoryCopyName(customerName, record, event)
    if name == "" then
        return false
    end

    if GameTooltip then
        GameTooltip:Hide()
    end

    if COS_ShowCopyNamePopup then
        COS_ShowCopyNamePopup(name)
        return true
    end

    return false
end

function COS_GetCustomerActionPlayerName(customerName, record, event)
    record = record or (COS_GetCustomerRecord and COS_GetCustomerRecord(customerName) or nil)
    local name = ""

    if COS_IsBNetHistoryRecord(record, event, customerName) then
        name = COS_GetBNetGameFullName(record, event)
        if name == "" and record then
            name = COS_BuildPlayerFullName and COS_BuildPlayerFullName(record.bnetCharacterName, record.bnetRealmName) or ""
        end
    end

    if name == "" then
        name = COS_CleanPlayerContextName(customerName or (record and record.name) or "")
    end

    if name:match("^%s*BNet:%s*") or name:match("^%s*Battle%.net:%s*") then
        return ""
    end

    return name
end

function COS_AddBlizzardIgnoreByName(name)
    name = COS_CleanPlayerContextName(name)
    if name == "" then
        return false
    end

    if C_FriendList and type(C_FriendList.AddIgnore) == "function" then
        local ok = pcall(C_FriendList.AddIgnore, name)
        return ok
    end

    if type(AddIgnore) == "function" then
        local ok = pcall(AddIgnore, name)
        return ok
    end

    return false
end

function COS_RemoveBlizzardIgnoreByName(name)
    name = COS_CleanPlayerContextName(name)
    if name == "" then
        return false
    end

    if C_FriendList and type(C_FriendList.DelIgnore) == "function" then
        local ok = pcall(C_FriendList.DelIgnore, name)
        return ok
    end

    if type(DelIgnore) == "function" then
        local ok = pcall(DelIgnore, name)
        return ok
    end

    return false
end

function COS_GetSpamReportType()
    if _G and _G.PLAYER_REPORT_TYPE_SPAM then
        return _G.PLAYER_REPORT_TYPE_SPAM
    end
    if PLAYER_REPORT_TYPE and PLAYER_REPORT_TYPE.SPAM then
        return PLAYER_REPORT_TYPE.SPAM
    end
    return "spam"
end

function COS_GetLatestReportContext(record, preferredEvent)
    local context = {
        chatLineID = preferredEvent and preferredEvent.chatLineID or nil,
        senderGUID = preferredEvent and preferredEvent.senderGUID or nil,
        bnSenderID = preferredEvent and preferredEvent.bnSenderID or nil,
    }

    if type(record) == "table" then
        context.chatLineID = context.chatLineID or record.lastChatLineID
        context.senderGUID = context.senderGUID or record.lastSenderGUID
        context.bnSenderID = context.bnSenderID or record.bnSenderID

        if type(record.history) == "table" then
            for index = #record.history, 1, -1 do
                local event = record.history[index]
                if type(event) == "table" and (event.type == "lead" or event.type == "whisper_in") then
                    context.chatLineID = context.chatLineID or event.chatLineID
                    context.senderGUID = context.senderGUID or event.senderGUID
                    context.bnSenderID = context.bnSenderID or event.bnSenderID
                    if context.chatLineID or context.senderGUID or context.bnSenderID then
                        break
                    end
                end
            end
        end
    end

    return context
end

function COS_ReportContextHasLocationData(context)
    if type(context) ~= "table" then
        return false
    end
    return tonumber(context.chatLineID) ~= nil or tostring(context.senderGUID or "") ~= "" or tonumber(context.bnSenderID) ~= nil
end

function COS_CreateReportPlayerLocation(context)
    if not PlayerLocation or type(context) ~= "table" then
        return nil
    end

    local chatLineID = tonumber(context.chatLineID)
    if chatLineID and chatLineID > 0 and type(PlayerLocation.CreateFromChatLineID) == "function" then
        local ok, location = pcall(function()
            return PlayerLocation:CreateFromChatLineID(chatLineID)
        end)
        if ok and location then
            return location
        end
    end

    local senderGUID = tostring(context.senderGUID or "")
    if senderGUID ~= "" and type(PlayerLocation.CreateFromGUID) == "function" then
        local ok, location = pcall(function()
            return PlayerLocation:CreateFromGUID(senderGUID)
        end)
        if ok and location then
            return location
        end
    end

    local bnSenderID = tonumber(context.bnSenderID)
    if bnSenderID and type(PlayerLocation.CreateFromBattleNetID) == "function" then
        local ok, location = pcall(function()
            return PlayerLocation:CreateFromBattleNetID(bnSenderID)
        end)
        if ok and location then
            return location
        end
    end

    return nil
end

function COS_OpenBlizzardReportDialog(reportName, playerLocation)
    if not playerLocation then
        return false
    end
    if C_ReportSystem and type(C_ReportSystem.CanReportPlayer) == "function" then
        local ok, canReport = pcall(C_ReportSystem.CanReportPlayer, playerLocation)
        if ok and canReport == false then
            return false
        end
    end
    if not C_ReportSystem or type(C_ReportSystem.OpenReportPlayerDialog) ~= "function" then
        return false
    end

    local ok = pcall(C_ReportSystem.OpenReportPlayerDialog, COS_GetSpamReportType(), reportName, playerLocation)
    return ok and true or false
end

function COS_ReportCustomerFromBearMinimum(customerName, preferredEvent)
    local record = COS_GetCustomerRecord and COS_GetCustomerRecord(customerName) or nil
    local reportName = COS_GetCustomerActionPlayerName(customerName, record, preferredEvent)
    if reportName == "" then
        if BearMinimum and BearMinimum.Print then
            BearMinimum.Print("Report: no reportable character name is stored for this chat yet.")
        end
        return false
    end

    local context = COS_GetLatestReportContext(record, preferredEvent)
    local location = COS_CreateReportPlayerLocation(context)
    if COS_OpenBlizzardReportDialog(reportName, location) then
        return true
    end

    if BearMinimum and BearMinimum.Print then
        if not COS_ReportContextHasLocationData(context) then
            BearMinimum.Print("Report: this saved chat has no Blizzard report token yet. Report the next new inbound row from this sender, or use Ignore to block BearMinimum handling now.")
        else
            BearMinimum.Print("Report: Blizzard rejected the stored report token for " .. reportName .. ". Try the newest inbound row from that sender.")
        end
    end
    return false
end

-- CS-166: exact incoming line ownership, bounded to this UI session.
-- Never retain raw revealed text in saved history or reuse a stored token
-- after reload. The original history ID and line must match the live receipt.
local censoredSessionLines = {}
local censoredSessionOrder = {}
local CENSORED_SESSION_CAP = 256

local function Readable(value)
    return not (type(issecretvalue) == "function" and issecretvalue(value))
end

local function CensoredEventLine(event)
    if type(event) ~= "table" or (event.type ~= "lead" and event.type ~= "whisper_in")
        or not Readable(event.message) or type(event.message) ~= "string"
        or not Readable(event.id) or type(event.id) ~= "string" then return nil end
    local line = tonumber(event.message:match("|Hcensoredmessage:(%d+)|h"))
    if not line or line <= 0 then return nil end
    if not Readable(event.chatLineID) then return nil end
    local stored = tonumber(event.chatLineID)
    if stored and stored ~= line then return nil end
    return line
end

function COS_RememberLiveCensoredHistoryEvent(event)
    local line = CensoredEventLine(event)
    if not line then return end
    local old = censoredSessionLines[line]
    if old and old.id == event.id and old.message == event.message then return end
    if old then
        for i = #censoredSessionOrder, 1, -1 do
            if censoredSessionOrder[i] == line then table.remove(censoredSessionOrder, i) end
        end
    end
    censoredSessionLines[line] = { id = event.id, message = event.message, senderGUID = Readable(event.senderGUID) and event.senderGUID or nil }
    censoredSessionOrder[#censoredSessionOrder + 1] = line
    if #censoredSessionOrder > CENSORED_SESSION_CAP then
        censoredSessionLines[table.remove(censoredSessionOrder, 1)] = nil
    end
end

local function SessionEntry(event)
    local line = CensoredEventLine(event)
    local entry = line and censoredSessionLines[line]
    if not entry or entry.id ~= event.id or entry.message ~= event.message then return nil end
    return entry, line
end

function COS_GetRevealedCensoredHistoryMessage(event)
    local entry = SessionEntry(event)
    return entry and entry.revealed or nil
end

local function LiveCensoredLine(customerName, event)
    local entry, line = SessionEntry(event)
    if not entry or not C_ChatInfo
        or type(C_ChatInfo.IsValidChatLine) ~= "function"
        or type(C_ChatInfo.GetChatLineSenderName) ~= "function"
        or type(C_ChatInfo.GetChatLineSenderGUID) ~= "function" then return nil end
    local validOK, valid = pcall(C_ChatInfo.IsValidChatLine, line)
    if not validOK or not Readable(valid) or valid ~= true then return nil end
    local nameOK, liveName = pcall(C_ChatInfo.GetChatLineSenderName, line)
    local guidOK, liveGUID = pcall(C_ChatInfo.GetChatLineSenderGUID, line)
    if not nameOK or not Readable(liveName) or type(liveName) ~= "string" or liveName == ""
        or not guidOK or not Readable(liveGUID) or type(liveGUID) ~= "string" or liveGUID == "" then return nil end
    if type(entry.senderGUID) == "string" and entry.senderGUID ~= "" and entry.senderGUID ~= liveGUID then return nil end
    local expected = COS_CleanPlayerContextName(customerName):lower()
    local actual = COS_CleanPlayerContextName(liveName):lower()
    if expected == "" or (expected ~= actual and (actual:find("-", 1, true)
        or expected:match("^[^-]+") ~= actual)) then return nil end
    return line, entry
end

-- Reveal only following a deliberate click, and do not read the original
-- text until Blizzard confirms the exact live line is no longer censored.
function COS_RevealCensoredHistoryMessage(customerName, event)
    local line, entry = LiveCensoredLine(customerName, event)
    if line and type(C_ChatInfo.UncensorChatLine) == "function"
        and type(C_ChatInfo.IsChatLineCensored) == "function"
        and type(C_ChatInfo.GetChatLineText) == "function" then
        pcall(C_ChatInfo.UncensorChatLine, line)
        local stateOK, censored = pcall(C_ChatInfo.IsChatLineCensored, line)
        if stateOK and Readable(censored) and censored == false then
            local textOK, revealed = pcall(C_ChatInfo.GetChatLineText, line)
            if textOK and Readable(revealed) and type(revealed) == "string" and revealed ~= ""
                and not revealed:find("|Hcensoredmessage:", 1, true) then
                entry.revealed = revealed
                return revealed
            end
        end
    end
    if BearMinimum and type(BearMinimum.Print) == "function" then
        BearMinimum.Print("Show Message: Blizzard cannot reveal this chat line. Its live message may no longer be available.")
    end
    return nil
end

-- Open only the native chat report dialog for the exact live incoming line;
-- no generic GUID fallback and no automatic submission.
function COS_ReportCensoredHistoryMessage(customerName, event, messageText)
    local function unavailable()
        if BearMinimum and type(BearMinimum.Print) == "function" then
            BearMinimum.Print("Report: this chat message is no longer available for a Blizzard report. Try a newer incoming message.")
        end
        return false
    end
    local hyperlinkLine = LiveCensoredLine(customerName, event)
    if not hyperlinkLine or messageText ~= event.message then return unavailable() end
    if type(SetItemRef) ~= "function" or not LinkUtil
        or type(LinkUtil.IsLinkHandlerRegistered) ~= "function"
        or not LinkUtil.IsLinkHandlerRegistered("reportcensoredmessage") then
        return unavailable()
    end
    local ref = "reportcensoredmessage:" .. tostring(hyperlinkLine)
    local ok = pcall(SetItemRef, ref, "|H" .. ref .. "|h[Report]|h", "LeftButton", DEFAULT_CHAT_FRAME)
    if not ok or not ReportFrame or not ReportFrame.IsShown or not ReportFrame:IsShown() then return unavailable() end
    return true
end
