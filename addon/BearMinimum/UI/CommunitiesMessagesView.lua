-- BearMinimum Messages durable list/view owner.
-- Owns Active Chats/Friends list construction only. Transcript, compose, social,
-- presentation, routing, and refresh gating are separate durable Messages owners.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local ROW_HEIGHT = 20
local HEADER_TOP = -8
local LIST_TOP = -27
local ACTIVE_CHAT_CONTENT_LEFT = 20
local ACTIVE_CHAT_BODY_LEFT = 3
local ACTIVE_CHAT_ROW_LEFT = ACTIVE_CHAT_CONTENT_LEFT - ACTIVE_CHAT_BODY_LEFT
local refreshScheduled = false

local Trim = BM_Trim

local function StripRealm(name)
    name = Trim(name)
    return Trim((name:gsub("%-.*$", "")))
end

local function SocialActionFeedback(message)
    message = Trim(message)
    if message == "" then return end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, 1, 0.25, 0.2)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum:|r " .. message)
    end
end

local function CreateListHeader(parent, text, leftInset)
    leftInset = tonumber(leftInset) or 8
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", leftInset, HEADER_TOP)
    label:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, HEADER_TOP)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(text)
    return label
end

local function EnsureListRow(button)
    if button.BearMinimumMessagesInitialized then return end
    button.BearMinimumMessagesInitialized = true
    button:RegisterForClicks("AnyUp")

    local selected = button:CreateTexture(nil, "BACKGROUND")
    selected:SetAllPoints()
    selected:SetColorTexture(0.18, 0.14, 0.06, 0.55)
    selected:Hide()
    button.BearMinimumSelectedTexture = selected

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)
    button:SetHighlightTexture(highlight)

    local text = button:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("LEFT", button, "LEFT", 5, 0)
    text:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    button.Text = text
end

local function ResetListRow(button)
    if not button then return end
    if button.Text then
        button.Text:ClearAllPoints()
        button.Text:SetPoint("LEFT", button, "LEFT", 5, 0)
        button.Text:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    end
    if button.BearMinimumMessagesJoinEye then button.BearMinimumMessagesJoinEye:Hide() end
    if button.BearMinimumRequestAccept then button.BearMinimumRequestAccept:Hide() end
    if button.BearMinimumRequestDecline then button.BearMinimumRequestDecline:Hide() end
    button.BearMinimumCustomerName = nil
    button.BearMinimumContext = nil
end

local function EnsureFriendRequestControls(button)
    if button.BearMinimumRequestAccept and button.BearMinimumRequestDecline then
        return button.BearMinimumRequestAccept, button.BearMinimumRequestDecline
    end
    local decline = CreateFrame("Button", nil, button)
    decline:SetSize(43, 18)
    decline:SetPoint("RIGHT", button, "RIGHT", -2, 0)
    decline:RegisterForClicks("LeftButtonUp")
    decline.Text = decline:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    decline.Text:SetAllPoints()
    decline.Text:SetJustifyH("CENTER")
    decline.Text:SetText("|cffff6060Decline|r")
    local declineHighlight = decline:CreateTexture(nil, "HIGHLIGHT")
    declineHighlight:SetAllPoints()
    declineHighlight:SetColorTexture(1, 1, 1, 0.10)
    decline:SetHighlightTexture(declineHighlight)

    local accept = CreateFrame("Button", nil, button)
    accept:SetSize(42, 18)
    accept:SetPoint("RIGHT", decline, "LEFT", -2, 0)
    accept:RegisterForClicks("LeftButtonUp")
    accept.Text = accept:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    accept.Text:SetAllPoints()
    accept.Text:SetJustifyH("CENTER")
    accept.Text:SetText("|cff40ff40Accept|r")
    local acceptHighlight = accept:CreateTexture(nil, "HIGHLIGHT")
    acceptHighlight:SetAllPoints()
    acceptHighlight:SetColorTexture(1, 1, 1, 0.10)
    accept:SetHighlightTexture(acceptHighlight)

    button.BearMinimumRequestAccept = accept
    button.BearMinimumRequestDecline = decline
    return accept, decline
end

local function EnsureJoinEye(button)
    if button.BearMinimumMessagesJoinEye then return button.BearMinimumMessagesJoinEye end
    local eye = button:CreateTexture(nil, "ARTWORK")
    eye:SetSize(14, 14)
    eye:SetPoint("LEFT", button, "LEFT", 4, 0)
    local atlasSet = eye.SetAtlas and pcall(eye.SetAtlas, eye, "groupfinder-eye-frame")
    if not atlasSet then eye:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-ROLES") end
    eye:Hide()
    button.BearMinimumMessagesJoinEye = eye
    return eye
end

local function CreateMessagesScrollBox(pane, scrollBar, initializer, contained)
    if pane.BearMinimumMessagesScrollBox then return pane.BearMinimumMessagesScrollBox end
    if not (CreateScrollBoxListLinearView and ScrollUtil and ScrollUtil.InitScrollBoxListWithScrollBar) then return nil end

    local parent = pane
    if contained then
        local body = CreateFrame("Frame", nil, pane)
        body:SetPoint("TOPLEFT", pane, "TOPLEFT", ACTIVE_CHAT_BODY_LEFT, LIST_TOP)
        body:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -3, 5)
        body:SetFrameLevel((pane:GetFrameLevel() or 1) + 1)
        if body.SetClipsChildren then body:SetClipsChildren(true) end
        pane.BearMinimumMessagesBody = body
        parent = body
    end

    local scrollBox = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    scrollBox:SetFrameLevel((parent:GetFrameLevel() or 1) + 1)
    if contained then scrollBox:SetAllPoints(parent)
    else
        scrollBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, LIST_TOP)
        scrollBox:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -4, 4)
    end
    if scrollBox.SetClipsChildren then scrollBox:SetClipsChildren(true) end

    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_HEIGHT)
    view:SetElementInitializer("Button", initializer)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    pane.BearMinimumMessagesScrollBox = scrollBox
    return scrollBox
end

local function NormalizeClassToken(token)
    if COS_NormalizePlayerClassToken then return COS_NormalizePlayerClassToken(token) end
    token = Trim(token):upper():gsub("%s+", "")
    return token ~= "" and token or nil
end

local function ResolveClassToken(name, record)
    if type(record) == "table" then
        local token = NormalizeClassToken(record.classToken or record.lastSenderClass or record.bnetClass)
        if token then return token end
        if record.source == "bnet" and BearMinimum_OrderScout_GetBNetGameClassToken then
            token = NormalizeClassToken(BearMinimum_OrderScout_GetBNetGameClassToken(record, nil))
            if token then return token end
        end
    end
    if COS_GetCachedPlayerClass then return NormalizeClassToken(COS_GetCachedPlayerClass(name)) end
    return nil
end

local function ClassColoredName(name, token)
    name = Trim(name)
    if name == "" then return "" end
    token = NormalizeClassToken(token)
    if COS_FormatPlayerNameWithClassColor then return COS_FormatPlayerNameWithClassColor(name, token) end
    local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local color = token and colors and colors[token]
    if not color then return "|cffffd100" .. name .. "|r" end
    return string.format("|cff%02x%02x%02x%s|r",
        math.floor(((color.r or 1) * 255) + 0.5),
        math.floor(((color.g or 1) * 255) + 0.5),
        math.floor(((color.b or 1) * 255) + 0.5), name)
end

local function ResolveFriend(name, customerRecord)
    if customerRecord and COS_GetFriendContactRecordForCustomerRecord then
        local record = COS_GetFriendContactRecordForCustomerRecord(customerRecord)
        if record then return record end
    end
    return COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(name) or nil
end

local function GetConversationRecords()
    local source = COS_GetCustomerConversationList and COS_GetCustomerConversationList() or {}
    local records = {}
    for _, sourceRecord in ipairs(source or {}) do
        local target = Trim(sourceRecord and sourceRecord.name)
        if target ~= "" then
            local customer = COS_GetCustomerRecord and COS_GetCustomerRecord(target) or sourceRecord
            local friend = ResolveFriend(target, customer)
            local label = COS_GetHistoryListDisplayName and Trim(COS_GetHistoryListDisplayName(target, customer, nil)) or ""
            if label == "" then label = target end
            label = StripRealm(label)
            records[#records + 1] = {
                kind = "conversation",
                targetName = target,
                displayName = label,
                displayText = ClassColoredName(label, ResolveClassToken(target, friend or customer)),
                record = customer,
            }
        end
    end
    return records
end

local function GetBattleNetMarkup(record)
    if not record or not (record.source == "bnet" or record.isBNet == true) then return "" end
    if BNet_GetClientEmbeddedAtlas then
        local ok, markup = pcall(BNet_GetClientEmbeddedAtlas, "App", 11, 11, 1, 0)
        if ok and Trim(markup) ~= "" then return " " .. markup end
    end
    if CreateAtlasMarkup and C_Texture and C_Texture.GetAtlasInfo then
        local ok, info = pcall(C_Texture.GetAtlasInfo, "UI-ChatIcon-App")
        if ok and info then return " " .. CreateAtlasMarkup("UI-ChatIcon-App", 11, 11, 1, 0) end
    end
    return ""
end

local function GetFriendRecords()
    if COS_RequestFriendContactList then COS_RequestFriendContactList(false) end
    if COS_RequestSocialFriendRequests then COS_RequestSocialFriendRequests(false) end
    local source = COS_GetFriendContactList and COS_GetFriendContactList(false) or {}
    local requests = COS_GetSocialFriendRequestList and COS_GetSocialFriendRequestList(false) or {}
    local records, counts, currentGroup = {}, {}, nil

    if #requests > 0 then
        records[#records + 1] = { kind = "request_group", groupLabel = "Friend Requests", count = #requests }
        for _, request in ipairs(requests) do
            local display = Trim(request and (request.displayName or request.name))
            records[#records + 1] = {
                kind = "request", request = request,
                displayName = display ~= "" and display or "Battle.net Friend Request",
                displayText = "|cff82c5ff" .. (display ~= "" and display or "Battle.net Friend Request") .. "|r",
            }
        end
    end

    for _, record in ipairs(source or {}) do
        local label = COS_GetFriendContactGroupLabel and Trim(COS_GetFriendContactGroupLabel(record)) or "Friends"
        if label == "" then label = "Friends" end
        counts[label] = (counts[label] or 0) + 1
    end

    for _, record in ipairs(source or {}) do
        local group = COS_GetFriendContactGroupLabel and Trim(COS_GetFriendContactGroupLabel(record)) or "Friends"
        if group == "" then group = "Friends" end
        if group ~= currentGroup then
            currentGroup = group
            records[#records + 1] = {
                kind = "group", groupLabel = group,
                collapsed = COS_IsFriendContactGroupCollapsed and COS_IsFriendContactGroupCollapsed(group) or false,
                count = counts[group] or 0,
            }
        end
        local collapsed = COS_IsFriendContactGroupCollapsed and COS_IsFriendContactGroupCollapsed(group) or false
        if not collapsed then
            local display = COS_GetFriendContactListName and Trim(COS_GetFriendContactListName(record)) or ""
            if display == "" then display = Trim(record and (record.displayName or record.activeToon or record.name or record.bnetDisplayName)) end
            local target = Trim(record and (record.activeToon or record.name or record.displayName or record.bnetDisplayName) or display)
            if display ~= "" or target ~= "" then
                records[#records + 1] = {
                    kind = "friend", groupLabel = group, targetName = target,
                    displayName = display ~= "" and display or target,
                    displayText = ClassColoredName(display ~= "" and display or target, ResolveClassToken(target, record)) .. GetBattleNetMarkup(record),
                    record = record,
                }
            end
        end
    end
    return records
end

local function DataProvider(records)
    local provider = CreateDataProvider()
    for _, record in ipairs(records or {}) do provider:Insert(record) end
    return provider
end

local function SetRecords(scrollBox, records)
    if not scrollBox then return end
    local retain = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition or nil
    scrollBox:SetDataProvider(DataProvider(records), retain)
    scrollBox:Show()
end

local function OpenConversation(button, mouseButton)
    if mouseButton == "MiddleButton" then return end
    if mouseButton == "RightButton" then
        if type(BearMinimum_OpenWhispersPlayerMenuDirect) == "function" then
            BearMinimum_OpenWhispersPlayerMenuDirect(button, button.BearMinimumContext)
        end
        return
    end
    if mouseButton ~= "LeftButton" then return end
    if type(BearMinimum_OpenCommunitiesWhisperConversation) == "function" then
        BearMinimum_OpenCommunitiesWhisperConversation(
            button.BearMinimumCustomerName,
            false,
            button.BearMinimumContext and button.BearMinimumContext.record
        )
    end
end

local function ConfigureConversationRow(button, data, shell)
    EnsureListRow(button); ResetListRow(button)
    button.Text:ClearAllPoints()
    button.Text:SetPoint("LEFT", button, "LEFT", ACTIVE_CHAT_ROW_LEFT, 0)
    button.Text:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    button.Text:SetFontObject(GameFontHighlightSmall)
    button.Text:SetText(data.displayText or data.displayName or "")
    button.BearMinimumCustomerName = data.targetName
    button.BearMinimumContext = { name = data.targetName, record = data.record }
    local active = Trim(shell.BearMinimumMessagesActiveCustomer)
    button.BearMinimumSelectedTexture:SetShown(Trim(data.targetName) ~= "" and Trim(data.targetName):lower() == active:lower())
    button:SetScript("OnClick", OpenConversation)
    if BearMinimum_MessagesSocial_ConfigureRow then BearMinimum_MessagesSocial_ConfigureRow(button, "active") end
end

local function RefreshAfterFriendRequest()
    if COS_RequestSocialFriendRequests then COS_RequestSocialFriendRequests(true) end
    if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
end

local function ConfigureFriendRow(button, data)
    EnsureListRow(button); ResetListRow(button)
    button.BearMinimumSelectedTexture:Hide()

    if data.kind == "request_group" then
        button.Text:SetFontObject(GameFontNormalSmall)
        button.Text:SetText("|cffffd100- Friend Requests (" .. tostring(tonumber(data.count) or 0) .. ")|r")
        button:SetScript("OnClick", nil)
        return
    end

    if data.kind == "request" then
        local accept, decline = EnsureFriendRequestControls(button)
        button.Text:SetFontObject(GameFontHighlightSmall)
        button.Text:SetText(data.displayText or data.displayName or "Battle.net Friend Request")
        button.Text:ClearAllPoints(); button.Text:SetPoint("LEFT", button, "LEFT", 5, 0); button.Text:SetPoint("RIGHT", accept, "LEFT", -3, 0)
        button:SetScript("OnClick", nil)
        accept:SetScript("OnClick", function()
            if not (data.request and COS_AcceptSocialFriendRequest and COS_AcceptSocialFriendRequest(data.request)) then
                SocialActionFeedback("Could not accept the Battle.net friend request."); return
            end
            RefreshAfterFriendRequest()
        end)
        decline:SetScript("OnClick", function()
            if not (data.request and COS_DeclineSocialFriendRequest and COS_DeclineSocialFriendRequest(data.request)) then
                SocialActionFeedback("Could not decline the Battle.net friend request."); return
            end
            RefreshAfterFriendRequest()
        end)
        accept:Show(); decline:Show()
        return
    end

    if data.kind == "group" then
        button.Text:SetFontObject(GameFontNormalSmall)
        local count = tonumber(data.count) and (" (" .. tostring(data.count) .. ")") or ""
        button.Text:SetText("|cffffd100" .. (data.collapsed and "+ " or "- ") .. tostring(data.groupLabel or "Friends") .. count .. "|r")
        button:SetScript("OnClick", function(_, mouseButton)
            if mouseButton == "LeftButton" and COS_ToggleFriendContactGroupCollapsed then
                COS_ToggleFriendContactGroupCollapsed(data.groupLabel)
                if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
            end
        end)
        return
    end

    button.Text:SetFontObject(GameFontHighlightSmall)
    button.Text:SetText(data.displayText or data.displayName or "")
    button.BearMinimumCustomerName = data.targetName
    button.BearMinimumContext = { name = data.targetName, record = data.record }
    local eye = EnsureJoinEye(button)
    local joinable = data.record and data.record.joinable == true
    eye:SetShown(joinable)
    button.Text:ClearAllPoints(); button.Text:SetPoint("LEFT", button, "LEFT", joinable and 22 or 5, 0); button.Text:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    button:SetScript("OnClick", OpenConversation)
    if BearMinimum_MessagesSocial_ConfigureRow then BearMinimum_MessagesSocial_ConfigureRow(button, "friend") end
end

local function EnsureView(shell)
    if not shell then return false end
    local leftPane, rightPane = shell.BearMinimumCommunitiesListPane, shell.BearMinimumMemberListPane
    local leftBar, rightBar = shell.BearMinimumCommunitiesListScrollBar, shell.BearMinimumMemberListScrollBar
    if not (leftPane and rightPane and shell.BearMinimumChatPane and leftBar and rightBar) then return false end

    if not leftPane.BearMinimumMessagesHeader then
        leftPane.BearMinimumMessagesHeader = CreateListHeader(leftPane, "Active Chats", ACTIVE_CHAT_CONTENT_LEFT)
        local empty = leftPane:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("TOPLEFT", leftPane, "TOPLEFT", ACTIVE_CHAT_CONTENT_LEFT, -36); empty:SetPoint("TOPRIGHT", leftPane, "TOPRIGHT", -10, -36)
        empty:SetJustifyH("LEFT"); empty:SetText("No active chats"); empty:Hide(); leftPane.BearMinimumEmptyText = empty
        CreateMessagesScrollBox(leftPane, leftBar, function(button, data) ConfigureConversationRow(button, data, shell) end, true)
    end

    if not rightPane.BearMinimumMessagesHeader then
        rightPane.BearMinimumMessagesHeader = CreateListHeader(rightPane, "Friends")
        local empty = rightPane:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 10, -36); empty:SetPoint("TOPRIGHT", rightPane, "TOPRIGHT", -10, -36)
        empty:SetJustifyH("LEFT"); empty:SetText("No friends found"); empty:Hide(); rightPane.BearMinimumEmptyText = empty
        CreateMessagesScrollBox(rightPane, rightBar, ConfigureFriendRow, false)
    end

    shell.BearMinimumMessagesViewInitialized = true
    return true
end

function BearMinimum_MessagesView_RefreshCore()
    local shell = _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return false end
    if not EnsureView(shell) then return false end

    local conversations = GetConversationRecords()
    if Trim(shell.BearMinimumMessagesActiveCustomer) == "" and not shell.BearMinimumMessagesExplicitTarget and conversations[1] then
        shell.BearMinimumMessagesActiveCustomer = Trim(conversations[1].targetName)
    end
    SetRecords(shell.BearMinimumCommunitiesListPane.BearMinimumMessagesScrollBox, conversations)
    if shell.BearMinimumCommunitiesListPane.BearMinimumEmptyText then
        shell.BearMinimumCommunitiesListPane.BearMinimumEmptyText:SetShown(#conversations == 0)
    end

    local friends = GetFriendRecords()
    SetRecords(shell.BearMinimumMemberListPane.BearMinimumMessagesScrollBox, friends)
    if shell.BearMinimumMemberListPane.BearMinimumEmptyText then
        shell.BearMinimumMemberListPane.BearMinimumEmptyText:SetShown(#friends == 0)
    end
    return true
end

function BearMinimum_MessagesView_ScheduleRefresh()
    if refreshScheduled then return end
    refreshScheduled = true
    local function Run()
        refreshScheduled = false
        if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
end

local eventFrame = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_ENTERING_WORLD", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "FRIENDLIST_UPDATE",
    "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE",
    "BN_FRIEND_INVITE_LIST_INITIALIZED", "BN_FRIEND_INVITE_ADDED", "BN_FRIEND_INVITE_REMOVED",
}) do eventFrame:RegisterEvent(eventName) end
eventFrame:SetScript("OnEvent", function(_, eventName)
    if tostring(eventName or ""):find("BN_FRIEND_INVITE", 1, true) and COS_InvalidateSocialFriendRequests then
        COS_InvalidateSocialFriendRequests()
    end
    BearMinimum_MessagesView_ScheduleRefresh()
end)

_G.BearMinimumMessagesViewActive = true
