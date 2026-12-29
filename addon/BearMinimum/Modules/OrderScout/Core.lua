local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function()
    if COS_InitDB then
        COS_InitDB()
    end

    if COS_InitScanner then
        COS_InitScanner()
    end

    BearMinimum = BearMinimum or {}
    BearMinimum.OrderScout = BearMinimum.OrderScout or {}

    BearMinimum.OrderScout.name = "OrderScout"
    BearMinimum.OrderScout.title = "OrderScout"
    BearMinimum.OrderScout.description = "Find crafting customers, respond faster, and manage customer relationships."
    BearMinimum.OrderScout.icon = "Interface\\Icons\\INV_Misc_Spyglass_03"
    BearMinimum.OrderScout.build = function()
        if BearMinimum_OrderScout_OpenOrderScoutTab then
            BearMinimum_OrderScout_OpenOrderScoutTab()
        end
    end

    if BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("OrderScout", BearMinimum.OrderScout)
    end
end)

-- CS-133 / BearMinimum 2.0.110
-- Preserve verified Whispers/menu/focus behavior while making OrderScout
-- outbound identity durable for new generated replies, improving bounded legacy
-- recognition, and keeping true empty-conversation rows free of stale senders.
local CS133_SHELL_NAME = "BearMinimumCommunitiesFrame"
local cs133PriorRefresh = BearMinimum_RefreshCommunitiesMessagesView
local cs133PriorHistoryDisplay = COS_GetHistoryListDisplayName
local cs133PriorRecordWhisper = COS_RecordCustomerWhisper

local function CS133_Trim(text)
    if BearMinimum and BearMinimum.Trim then
        return BearMinimum.Trim(text)
    end
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function CS133_NormalizeName(name)
    name = CS133_Trim(name):lower()
    return name:match("^([^%-]+)") or name
end

local function CS133_MessageMatches(sentText, messageText)
    sentText = CS133_Trim(sentText)
    messageText = CS133_Trim(messageText)
    if sentText == "" or messageText == "" then
        return false
    end
    if sentText == messageText then
        return true
    end
    return #messageText >= 8 and sentText:find(messageText, 1, true) ~= nil
end

local function CS133_TimeMatches(sentAt, eventTime, tolerance)
    sentAt = tonumber(sentAt) or 0
    eventTime = tonumber(eventTime) or 0
    if sentAt <= 0 or eventTime <= 0 then
        return true
    end
    return math.abs(sentAt - eventTime) <= (tonumber(tolerance) or 15)
end

local function CS133_GetAutoReplyCooldownStore()
    if type(COS_GetCraftDatabaseStore) ~= "function" then return nil end
    local db = COS_GetCraftDatabaseStore()
    local scanner = type(db) == "table" and db.scanner or nil
    local briskReply = type(scanner) == "table" and scanner.briskReply or nil
    local store = type(briskReply) == "table" and briskReply.smartAutoReplyCooldowns or nil
    return type(store) == "table" and store or nil
end

local function CS133_MatchesRecordedAutoReply(customerName, message, timestamp)
    local store = CS133_GetAutoReplyCooldownStore()
    if not store then return false end

    local customerKey = CS133_NormalizeName(customerName)
    if customerKey == "" or CS133_Trim(message) == "" then return false end

    for _, entry in pairs(store) do
        if type(entry) == "table" then
            local targetKey = CS133_NormalizeName(entry.target)
            if targetKey ~= "" and customerKey == targetKey
                and CS133_MessageMatches(entry.text, message)
                and CS133_TimeMatches(entry.sentAt, timestamp, 15) then
                return true
            end
        end
    end

    return false
end

local function CS133_MatchesRecordedLeadAutomation(customerName, message, timestamp)
    if type(COS_ProfileDB) ~= "function" then return false end
    local profile = COS_ProfileDB()
    local leads = type(profile) == "table" and profile.matchedMessages or nil
    if type(leads) ~= "table" then return false end

    local customerKey = CS133_NormalizeName(customerName)
    if customerKey == "" or CS133_Trim(message) == "" then return false end

    local function Matches(target, text, sentAt)
        local targetKey = CS133_NormalizeName(target)
        return targetKey ~= ""
            and targetKey == customerKey
            and CS133_MessageMatches(text, message)
            and CS133_TimeMatches(sentAt, timestamp, 30)
    end

    for _, lead in ipairs(leads) do
        if type(lead) == "table" then
            local sender = lead.sender
            if Matches(lead.craftAutoReplyTarget or sender, lead.craftAutoReplyText, lead.craftAutoReplySentAt)
                or Matches(sender, lead.followUpText, lead.followUpSentAt)
                or Matches(sender, lead.thankYouText, lead.thankYouSentAt) then
                return true
            end
        end
    end

    return false
end

local function CS133_MatchesCurrentAssignedTemplate(message)
    message = CS133_Trim(message)
    if message == "" or type(COS_GetSmartCraftReplyRoles) ~= "function"
        or type(COS_GetSmartCraftReplyTemplateHeading) ~= "function"
        or type(CBR_DB) ~= "function" then
        return false
    end

    local db = CBR_DB()
    local replies = type(db) == "table" and db.replies or nil
    if type(replies) ~= "table" then return false end

    local function FindBody(heading)
        heading = CS133_Trim(heading):lower()
        if heading == "" then return nil end
        for _, reply in ipairs(replies) do
            if type(reply) == "table" and CS133_Trim(reply.heading):lower() == heading then
                return tostring(reply.body or "")
            end
        end
        return nil
    end

    local function StaticBodyMatches(body)
        body = CS133_Trim(body)
        if body == "" then return false end
        if not body:find("{", 1, true) then
            return body == message
        end

        local tokenOnly = body:gsub("{[Bb]net}", "")
        if not tokenOnly:find("{", 1, true) then
            local prefix, suffix = body:match("^(.-){[Bb]net}(.-)$")
            prefix = prefix or ""
            suffix = suffix or ""
            return message:sub(1, #prefix) == prefix
                and (#suffix == 0 or message:sub(-#suffix) == suffix)
        end
        return false
    end

    for _, role in ipairs(COS_GetSmartCraftReplyRoles() or {}) do
        local heading, found = COS_GetSmartCraftReplyTemplateHeading(role.key)
        if found then
            local body = FindBody(heading)
            if StaticBodyMatches(body) then
                return true
            end
        end
    end

    return false
end

local function CS133_IsLegacyAutomatedMessage(message)
    message = CS133_Trim(message)
    if message == "" then return false end

    local exact = {
        ["I may be able to help, can you please link the item(s) that you need?"] = true,
        ["I may be able to help, but I need to know which item you need crafted."] = true,
        ["Sorry, I am unable to craft that item!"] = true,
        ["Got it, swapping toons now."] = true,
        ["Got it, swapping now."] = true,
        ["Hi there, just checking, do you still need help crafting?"] = true,
        ["Thanks again friend, hmu anytime!"] = true,
        ["I can craft those! Send to:"] = true,
    }
    if exact[message] then return true end

    if message:match("^Thanks again, hmu anytime! Bnet:")
        or message:match("^NP! Just wanted to make sure you were helped! Here in the future if you need me,")
        or (message:match("^I can craft that! Send to ") and message:match("%. Let me know if you do%.$"))
        or (message:match("^I can craft those! Send to ") and message:match("%. Let me know if you do%.$"))
        or (message:match("^I can craft that for you on ") and message:match("Let me know if you send please!$")) then
        return true
    end

    return CS133_MatchesCurrentAssignedTemplate(message)
end

local function CS133_IsAutomatedEvent(event, customerName)
    if type(event) ~= "table" or event.type ~= "whisper_out" then
        return false
    end

    if event.orderscoutAutomated == true then
        return true
    end

    if CS133_MatchesRecordedAutoReply(customerName, event.message, event.timestamp)
        or CS133_MatchesRecordedLeadAutomation(customerName, event.message, event.timestamp)
        or CS133_IsLegacyAutomatedMessage(event.message) then
        event.orderscoutAutomated = true
        return true
    end

    return false
end

local function CS133_MarkLatestAutomatedHistoryEvent(record, message, timestamp)
    if type(record) ~= "table" or type(record.history) ~= "table" then return false end
    message = tostring(message or "")
    timestamp = tonumber(timestamp) or 0

    for index = #record.history, 1, -1 do
        local event = record.history[index]
        if type(event) == "table"
            and event.type == "whisper_out"
            and tostring(event.message or "") == message
            and (timestamp <= 0 or math.abs((tonumber(event.timestamp) or 0) - timestamp) <= 30) then
            event.orderscoutAutomated = true
            return true
        end
    end
    return false
end

local function CS133_MarkPreviewAutomatedHistory(preview)
    if type(preview) ~= "table" then return end
    local target = CS133_Trim(preview.target)
    if target == "" or type(COS_GetCustomerRecord) ~= "function" then return end

    local record = COS_GetCustomerRecord(target)
    if type(record) ~= "table" then return end

    local messages = type(preview.renderedMessages) == "table" and preview.renderedMessages or nil
    if not messages or #messages == 0 then
        messages = { tostring(preview.renderedText or "") }
    end

    local now = time and time() or 0
    for _, message in ipairs(messages) do
        if CS133_Trim(message) ~= "" then
            CS133_MarkLatestAutomatedHistoryEvent(record, tostring(message), now)
        end
    end
end

if type(cs133PriorRecordWhisper) == "function" then
    function COS_RecordCustomerWhisper(name, message, direction, timestamp, extra)
        local record = cs133PriorRecordWhisper(name, message, direction, timestamp, extra)
        local explicit = type(extra) == "table" and extra.orderscoutAutomated == true
        if direction == "out" and (explicit
            or CS133_MatchesRecordedAutoReply(name, message, timestamp)
            or CS133_MatchesRecordedLeadAutomation(name, message, timestamp)
            or CS133_IsLegacyAutomatedMessage(message)) then
            CS133_MarkLatestAutomatedHistoryEvent(record, message, timestamp)
        end
        return record
    end
end

local function CS133_WrapAutomatedPreviewSender(globalName)
    local prior = _G[globalName]
    if type(prior) ~= "function" then return end

    _G[globalName] = function(...)
        local results = { prior(...) }
        if type(results[1]) == "table" then
            CS133_MarkPreviewAutomatedHistory(results[1])
        end
        return unpack(results)
    end
end

CS133_WrapAutomatedPreviewSender("COS_SendSmartCraftAutoReplyForLead")
CS133_WrapAutomatedPreviewSender("COS_SendLeadFollowUp")
CS133_WrapAutomatedPreviewSender("COS_SendLeadThankYou")
CS133_WrapAutomatedPreviewSender("COS_SendCompletedCraftThankYouForExactLead")
CS133_WrapAutomatedPreviewSender("COS_OrderScout_RecordOutgoingWhisperPreview")

if type(cs133PriorHistoryDisplay) == "function" then
    function COS_GetHistoryListDisplayName(name, record, event)
        if CS133_IsAutomatedEvent(event, record and record.name or name) then
            return "Automated"
        end
        return cs133PriorHistoryDisplay(name, record, event)
    end
end

local function CS133_FocusSelectedConversation(target)
    target = CS133_Trim(target)
    if target == "" then return end

    local shell = _G[CS133_SHELL_NAME]
    if not (shell and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then
        return
    end

    local active = CS133_Trim(shell.BearMinimumMessagesActiveCustomer or "")
    if active == "" or active:lower() ~= target:lower() then
        return
    end

    if type(BearMinimum_OrderScout_FocusMessageInput) == "function" then
        BearMinimum_OrderScout_FocusMessageInput()
    end
end

local function CS133_BindFocusHook(button)
    if not (button and button.HookScript and button.BearMinimumCustomerName) then return end
    if button.BearMinimumMessages305FocusHooked then return end
    button.BearMinimumMessages305FocusHooked = true

    button:HookScript("OnMouseUp", function(self, mouseButton)
        if mouseButton ~= "LeftButton" then return end
        local target = CS133_Trim(self.BearMinimumCustomerName or "")
        if target == "" then return end

        local focus = function()
            CS133_FocusSelectedConversation(target)
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0, focus)
        else
            focus()
        end
    end)
end

local function CS133_ForEachVisibleRow(scrollBox, callback)
    if not (scrollBox and callback) then return end
    if scrollBox.ForEachFrame then
        scrollBox:ForEachFrame(callback)
    elseif ScrollUtil and ScrollUtil.ForEachFrame then
        ScrollUtil.ForEachFrame(scrollBox, callback)
    end
end

local function CS133_GetTranscriptRows(content)
    if not (content and content.GetChildren) then return {} end
    local rows = {}
    for _, child in ipairs({ content:GetChildren() }) do
        if child and child.IsShown and child:IsShown()
            and child.NameButton and child.NameButton.Text and child.Message and child.Time then
            rows[#rows + 1] = child
        end
    end

    table.sort(rows, function(left, right)
        local leftTop = left.GetTop and left:GetTop() or nil
        local rightTop = right.GetTop and right:GetTop() or nil
        if leftTop and rightTop and leftTop ~= rightTop then
            return leftTop > rightTop
        end
        return tostring(left) < tostring(right)
    end)
    return rows
end

local function CS133_GetVisibleHistoryEvents(customerName)
    if type(COS_GetCustomerCommunicationHistory) ~= "function" then return {} end
    local events = {}
    for _, event in ipairs(COS_GetCustomerCommunicationHistory(customerName) or {}) do
        if type(event) == "table"
            and (event.type == "whisper_in" or event.type == "whisper_out")
            and tostring(event.message or "") ~= "" then
            events[#events + 1] = event
        end
    end
    return events
end

local function CS133_ApplyTranscriptPresentation(shell)
    if not (shell and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return end

    local customerName = CS133_Trim(shell.BearMinimumMessagesActiveCustomer or "")
    if customerName == "" then return end

    local chatPane = shell.BearMinimumChatPane
    local transcript = chatPane and chatPane.BearMinimumWhispersTranscript or _G.BearMinimumWhispersTranscript
    local content = transcript and transcript.Content
    if not content then return end

    local rows = CS133_GetTranscriptRows(content)
    local events = CS133_GetVisibleHistoryEvents(customerName)

    for index, row in ipairs(rows) do
        local event = events[index]
        if not event then
            if row.NameButton then
                row.NameButton:Hide()
                if row.NameButton.Text then row.NameButton.Text:SetText("") end
            end
            row.Message:SetTextColor(1, 1, 1, 1)
        else
            if row.NameButton and row.NameButton.Show then
                row.NameButton:Show()
            end
            if CS133_IsAutomatedEvent(event, customerName) then
                row.NameButton.Text:SetText("[Automated]")
                row.NameButton.Text:SetTextColor(0.45, 0.80, 1, 1)
                row.Message:SetTextColor(1, 1, 1, 1)
            else
                row.Message:SetTextColor(0, 1, 0, 1)
            end
        end
    end
end

local function CS133_ApplyInteractionCorrection()
    local shell = _G[CS133_SHELL_NAME]
    if not shell then return end

    local leftScroll = shell.BearMinimumCommunitiesListPane
        and shell.BearMinimumCommunitiesListPane.BearMinimumMessagesScrollBox
    local rightScroll = shell.BearMinimumMemberListPane
        and shell.BearMinimumMemberListPane.BearMinimumMessagesScrollBox

    CS133_ForEachVisibleRow(leftScroll, CS133_BindFocusHook)
    CS133_ForEachVisibleRow(rightScroll, CS133_BindFocusHook)
    CS133_ApplyTranscriptPresentation(shell)
end

if type(cs133PriorRefresh) == "function" then
    function BearMinimum_RefreshCommunitiesMessagesView(...)
        local results = { cs133PriorRefresh(...) }
        CS133_ApplyInteractionCorrection()
        return unpack(results)
    end
end

CS133_ApplyInteractionCorrection()
if type(BearMinimum_RefreshCommunitiesMessagesView) == "function" then
    BearMinimum_RefreshCommunitiesMessagesView()
end
