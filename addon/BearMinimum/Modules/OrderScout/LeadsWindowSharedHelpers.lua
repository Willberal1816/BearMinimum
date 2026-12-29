-- BearMinimum OrderScout shared leads-window helpers.
-- Split out of LeadsWindow.lua to keep the main window file comfortably below Lua local limits.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local CHANNEL_COLORS = {
    Trade = "ffff7f3f",
    Services = "ff40ff40",
    General = "ffffff00",
    LookingForGroup = "ff8080ff",
    Whisper = "ffb060ff",
    ["BNet Whisper"] = "ffb060ff",
}

function COS_LeadsWindowDB()
    if COS_ProfileDB then return COS_ProfileDB() end
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.OrderScout = BearMinimumDB.craft.OrderScout or { profiles = { Default = {} }, activeProfile = "Default" }
    BearMinimumDB.craft.OrderScout.profiles.Default = BearMinimumDB.craft.OrderScout.profiles.Default or { matchedMessages = {} }
    return BearMinimumDB.craft.OrderScout.profiles.Default
end

function COS_ChannelDisplayName(name)
    if name == "LookingForGroup" then
        return "LFG"
    end
    if name == "BNet Whisper" then
        return "BNet"
    end

    return name or ""
end

function COS_FormatChannelLabel(name)
    local color = CHANNEL_COLORS[name] or "ffffffff"
    return "|c" .. color .. "[" .. COS_ChannelDisplayName(name) .. "]|r"
end

function COS_SetChannelCheckLabel(check, channelName)
    if not check or not check.Text then return end
    local color = CHANNEL_COLORS[channelName] or "ffffffff"
    local r = (tonumber(color:sub(3, 4), 16) or 255) / 255
    local g = (tonumber(color:sub(5, 6), 16) or 255) / 255
    local b = (tonumber(color:sub(7, 8), 16) or 255) / 255
    check.Text:SetText("[" .. COS_ChannelDisplayName(channelName) .. "]")
    check.Text:SetTextColor(r, g, b, 1)
end

function COS_FormatTime(timestamp)
    if not timestamp or timestamp == 0 or not date then
        return ""
    end

    return date("%m/%d/%y %H:%M", timestamp)
end

function COS_FormatCustomerStatus(record)
    local now = time and time() or 0
    local parts = {}

    if record and record.lastContactTime and record.lastContactTime > 0 and now > 0 then
        table.insert(parts, "Last contacted " .. COS_FormatTime(record.lastContactTime) .. " (" .. FormatDuration(now - record.lastContactTime) .. " ago)")
    elseif record and record.lastSeenTime and record.lastSeenTime > 0 and now > 0 then
        table.insert(parts, "Last seen " .. COS_FormatTime(record.lastSeenTime) .. " (" .. FormatDuration(now - record.lastSeenTime) .. " ago)")
    end

    local leadCount = tonumber(record and record.leadCount) or 0
    local contactCount = tonumber(record and record.contactCount) or 0
    local whisperInCount = tonumber(record and record.whisperInCount) or 0
    local whisperOutCount = tonumber(record and record.whisperOutCount) or 0
    if leadCount > 0 then
        table.insert(parts, leadCount .. (leadCount == 1 and " lead" or " leads"))
    end
    if contactCount > 0 then
        table.insert(parts, contactCount .. (contactCount == 1 and " reply action" or " reply actions"))
    end
    if (whisperInCount + whisperOutCount) > 0 then
        table.insert(parts, (whisperInCount + whisperOutCount) .. (whisperInCount + whisperOutCount == 1 and " whisper" or " whispers"))
    end

    if #parts == 0 then
        return "No customer activity yet."
    end

    return table.concat(parts, "  |cff808080•|r  ")
end

function COS_IsOrderScoutScannerEnabled()
    local db = COS_LeadsWindowDB()
    return db and db.enabled == true
end

function COS_SetOrderScoutScannerEnabled(enabled)
    local db = COS_LeadsWindowDB()
    db.enabled = enabled == true
end

local function SetCopyNamePopupText(popup, name)
    if not popup then
        return
    end

    local editBox = popup.editBox or popup.EditBox
    if not editBox then
        return
    end

    editBox:SetText(name or "")
    editBox:SetFocus()
    editBox:HighlightText()
end

function COS_ShowCopyNamePopup(name)
    name = name or ""

    if StaticPopupDialogs and not StaticPopupDialogs["COS_COPY_NAME"] then
        StaticPopupDialogs["COS_COPY_NAME"] = {
            text = "Copy player name\nPress Ctrl+C to copy the highlighted name.",
            button1 = OKAY,
            hasEditBox = 1,
            editBoxWidth = 260,
            timeout = 0,
            whileDead = 1,
            hideOnEscape = 1,
            preferredIndex = 3,
            OnShow = function(self)
                SetCopyNamePopupText(self, self.data)
            end,
            EditBoxOnEscapePressed = function(self)
                self:GetParent():Hide()
            end,
            EditBoxOnEnterPressed = function(self)
                self:GetParent():Hide()
            end,
        }
    end

    if StaticPopup_Show then
        local popup = StaticPopup_Show("COS_COPY_NAME", nil, nil, name)
        SetCopyNamePopupText(popup, name)
    end
end

local function PrintChatReplyBlocked(reason)
    if BearMinimum and BearMinimum.Print then
        BearMinimum.Print("OrderScout Chat: " .. tostring(reason or "no whisper sent."))
    end
end

local function GetOutgoingMessageChunks(message)
    if COS_SanitizeOutgoingChatText then
        message = COS_SanitizeOutgoingChatText(message)
    end
    if COS_SplitOutgoingWhisperText then
        return COS_SplitOutgoingWhisperText(message)
    end
    message = Trim(message)
    if message == "" then
        return {}
    end
    return { message }
end

local function ScheduleOutgoingChunk(index, chunk, sendChunk)
    if index <= 1 or not C_Timer or not C_Timer.After then
        sendChunk(chunk)
        return
    end

    local delaySeconds = COS_GetOutgoingWhisperChunkDelaySeconds and COS_GetOutgoingWhisperChunkDelaySeconds() or 1.15
    C_Timer.After((index - 1) * delaySeconds, function()
        sendChunk(chunk)
    end)
end

local function SendBNetHistoryReply(record, name, message)
    local bnetAccountID = tonumber(record and record.bnSenderID)
    if not bnetAccountID then
        PrintChatReplyBlocked("no Battle.net target is stored for " .. tostring(name or "this conversation") .. "; no whisper sent.")
        return false
    end

    local function SendBNetChunk(chunk)
        local sent = false
        if C_BattleNet and type(C_BattleNet.SendWhisper) == "function" then
            local ok, success = pcall(C_BattleNet.SendWhisper, bnetAccountID, chunk)
            if ok and success ~= false then
                sent = true
            end
        end

        if not sent and type(BNSendWhisper) == "function" then
            local ok, err = pcall(BNSendWhisper, bnetAccountID, chunk)
            if ok then
                sent = true
            else
                PrintChatReplyBlocked("Battle.net whisper failed - " .. tostring(err or "unknown error"))
            end
        end

        if not sent then
            PrintChatReplyBlocked("Battle.net whisper API is not available; no whisper sent.")
            return false
        end
        return true
    end

    local chunks = GetOutgoingMessageChunks(message)
    if #chunks == 0 then
        return false
    end

    if not SendBNetChunk(chunks[1]) then
        return false
    end

    for index = 2, #chunks do
        ScheduleOutgoingChunk(index, chunks[index], SendBNetChunk)
    end

    if COS_RecordCustomerWhisper then
        local now = time and time() or 0
        for index, chunk in ipairs(chunks) do
            COS_RecordCustomerWhisper(name, chunk, "out", now + ((index - 1) * 0.01), {
                conversationType = "bnet",
                replyTransport = "bnet",
                bnSenderID = bnetAccountID,
                bnetDisplayName = record and record.bnetDisplayName or nil,
                bnetCharacterName = record and record.bnetCharacterName or nil,
                bnetRealmName = record and record.bnetRealmName or nil,
                bnetFullName = record and record.bnetFullName or nil,
                bnetGameAccountID = record and record.bnetGameAccountID or nil,
                bnetClass = record and (record.bnetClass or record.lastSenderClass) or nil,
            })
        end
    end

    if #chunks > 1 then
        BearMinimum.Print("OrderScout Chat: long whisper split into " .. tostring(#chunks) .. " messages.")
    end

    return true
end

local function GetLatestInboundHistoryMessage(record)
    if type(record) ~= "table" or type(record.history) ~= "table" then
        return ""
    end

    local latestInbound = ""
    local checked = 0
    local customerName = Trim(record.name)

    for index = #record.history, 1, -1 do
        local event = record.history[index]
        if type(event) == "table" and (event.type == "lead" or event.type == "whisper_in") then
            local text = Trim(event.message)
            if text ~= "" then
                if latestInbound == "" then
                    latestInbound = text
                end

                if COS_BuildSuggestedReplyForMessage and checked < 12 then
                    checked = checked + 1
                    local _, snapshot = COS_BuildSuggestedReplyForMessage(text, customerName)
                    if type(snapshot) == "table" and tonumber(snapshot.itemCandidateCount or 0) > 0 then
                        return text
                    end
                end
            end
        end
    end

    return latestInbound
end

local function RenderHistoryReplyTemplate(name, message, record)
    message = tostring(message or "")
    if not message:find("{", 1, true) then
        return message
    end

    if not COS_RenderSmartCraftReplyTemplateForCustomer then
        if COS_HasUnresolvedSmartCraftReplyToken and COS_HasUnresolvedSmartCraftReplyToken(message) then
            return ""
        end
        return message
    end

    local rendered = COS_RenderSmartCraftReplyTemplateForCustomer(message, name, GetLatestInboundHistoryMessage(record))
    rendered = Trim(rendered)
    if rendered ~= "" and not (COS_HasUnresolvedSmartCraftReplyToken and COS_HasUnresolvedSmartCraftReplyToken(rendered)) then
        return rendered
    end

    if COS_HasUnresolvedSmartCraftReplyToken and COS_HasUnresolvedSmartCraftReplyToken(message) then
        if BearMinimum and BearMinimum.Print then
            BearMinimum.Print("OrderScout Chat: reply template could not be resolved, so no whisper was sent.")
        end
        return ""
    end

    return message
end

function COS_SendHistoryReply(name, message)
    name = Trim(name)
    if name == "" then
        PrintChatReplyBlocked("no selected player; no whisper sent.")
        return false
    end

    local record = COS_GetCustomerRecord and COS_GetCustomerRecord(name) or nil
    local rawMessage = Trim(message)
    if rawMessage == "" then
        PrintChatReplyBlocked("message box is empty; no whisper sent.")
        return false
    end

    message = Trim(RenderHistoryReplyTemplate(name, rawMessage, record))
    if message == "" then
        PrintChatReplyBlocked("reply text could not be prepared; no whisper sent.")
        return false
    end

    local transport = Trim(record and record.replyTransport or "")
    local conversationType = Trim(record and record.conversationType or "")
    if COS_BenchListPolicyCanMessage then
        local policyChannelKey = (transport == "bnet" or conversationType == "bnet") and "BN_WHISPER" or "WHISPER"
        local allowed, reason = COS_BenchListPolicyCanMessage(name, { record = record, source = "history_reply", channelKey = policyChannelKey })
        if not allowed then
            PrintChatReplyBlocked((reason ~= "" and reason or "BenchList policy blocks messaging") .. "; no whisper sent.")
            return false
        end
    end
    if transport == "bnet" or conversationType == "bnet" then
        local sent = SendBNetHistoryReply(record, name, message)
        if sent then
            if BearMinimum_OrderScout_RefreshChatBadges then BearMinimum_OrderScout_RefreshChatBadges() end
            if BearMinimum_OrderScout_RefreshCustomerHistoryView then BearMinimum_OrderScout_RefreshCustomerHistoryView(name) end
        end
        return sent
    end

    if SendChatMessage then
        local chunks = GetOutgoingMessageChunks(message)
        if #chunks == 0 then
            PrintChatReplyBlocked("message box is empty after cleanup; no whisper sent.")
            return false
        end

        local function SendCharacterChunk(chunk)
            local ok, err = pcall(SendChatMessage, chunk, "WHISPER", nil, name)
            if not ok then
                PrintChatReplyBlocked("whisper failed - " .. tostring(err or "unknown error"))
                return false
            end
            return true
        end

        if not SendCharacterChunk(chunks[1]) then
            return false
        end
        for index = 2, #chunks do
            ScheduleOutgoingChunk(index, chunks[index], SendCharacterChunk)
        end

        if #chunks > 1 then
            BearMinimum.Print("OrderScout Chat: long whisper split into " .. tostring(#chunks) .. " messages.")
        end
        return true
    end

    PrintChatReplyBlocked("whisper API is not available; no whisper sent.")
    return false
end
