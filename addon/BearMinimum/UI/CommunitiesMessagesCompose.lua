-- BearMinimum Messages durable composer owner.
-- Owns the custom composer, draft state, read commit, and exact conversation-open core.
-- Public routing/policy names are installed by CommunitiesMessagesController.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local composeDrafts = {}

local Trim = BM_Trim

local function CleanName(name)
    name = tostring(name or "")
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    name = name:gsub("|H.-|h(.-)|h", "%1"):gsub("^%[", ""):gsub("%]$", "")
    return Trim(name)
end

local function DraftKey(name)
    return CleanName(name):lower()
end

local function GetShell()
    return _G[SHELL_NAME]
end

local function ResolveFriend(name, supplied)
    if type(supplied) == "table" and (supplied.source or supplied.name or supplied.activeToon) then return supplied end
    return COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(name) or nil
end

local function PrimeCustomerRecord(name, friend)
    if not COS_EnsureCustomerRecord then return name, nil end
    local extra = { openedFromChatLink = true }
    if friend then extra.senderClass = friend.classToken or friend.bnetClass end
    local record = COS_EnsureCustomerRecord(name, extra)
    if not record then return name, nil end

    if friend and friend.source == "bnet" then
        record.source = "bnet"
        record.conversationType = "bnet"
        record.replyTransport = "bnet"
        record.bnSenderID = friend.bnSenderID or friend.bnetAccountID or friend.bnetAccountId
            or friend.accountID or friend.accountId or record.bnSenderID
        record.bnetDisplayName = friend.bnetDisplayName or friend.displayName or record.bnetDisplayName
        record.bnetCharacterName = friend.bnetCharacterName or friend.activeToonShort or record.bnetCharacterName
        record.bnetRealmName = friend.bnetRealmName or friend.realmName or record.bnetRealmName
        record.bnetFullName = friend.bnetFullName or friend.activeToon or record.bnetFullName
        record.bnetGameAccountID = friend.bnetGameAccountID or friend.gameAccountID or record.bnetGameAccountID
        record.bnetClass = friend.bnetClass or friend.classToken or record.bnetClass
    end
    return Trim(record.name) ~= "" and record.name or name, record
end

local function ClearBlizzardChatFocus(exceptEditBox)
    local focused = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() or nil
    if focused and focused ~= exceptEditBox and focused.ClearFocus then focused:ClearFocus() end
    if ChatEdit_DeactivateChat and DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox then
        ChatEdit_DeactivateChat(DEFAULT_CHAT_FRAME.editBox)
    end
    for index = 1, NUM_CHAT_WINDOWS or 0 do
        local editBox = _G["ChatFrame" .. index .. "EditBox"]
        if editBox and editBox ~= exceptEditBox and editBox.ClearFocus then editBox:ClearFocus() end
    end
end

local function OwnNativeLinkFocus(editBox)
    if not editBox then return end
    ClearBlizzardChatFocus(editBox)
    _G.ACTIVE_CHAT_EDIT_BOX = editBox
    if ChatFrameUtil and type(ChatFrameUtil.SetChatFocusOverride) == "function" then
        ChatFrameUtil.SetChatFocusOverride(editBox)
    end
end

local function ReleaseNativeLinkFocus(editBox)
    if _G.ACTIVE_CHAT_EDIT_BOX == editBox then _G.ACTIVE_CHAT_EDIT_BOX = nil end
    if ChatFrameUtil and type(ChatFrameUtil.GetChatFocusOverride) == "function"
        and type(ChatFrameUtil.ClearChatFocusOverride) == "function"
        and ChatFrameUtil.GetChatFocusOverride() == editBox then
        ChatFrameUtil.ClearChatFocusOverride()
    end
end

local function SaveDraft(editBox)
    if not editBox then return end
    local target = editBox.GetAttribute and editBox:GetAttribute("customerName") or ""
    local key = DraftKey(target)
    if key ~= "" then composeDrafts[key] = editBox:GetText() or "" end
end

local function EnsureComposer(shell)
    local chatPane = shell and shell.BearMinimumChatPane
    if not chatPane then return nil end
    if chatPane.BearMinimumMessagesComposer then return chatPane.BearMinimumMessagesComposer end

    local bar = CreateFrame("Frame", nil, chatPane)
    bar:SetPoint("TOPLEFT", chatPane, "BOTTOMLEFT", -4, -3)
    bar:SetPoint("TOPRIGHT", chatPane, "BOTTOMRIGHT", 4, -3)
    bar:SetHeight(24)
    bar:SetFrameLevel((chatPane:GetFrameLevel() or 1) + 8)
    chatPane.BearMinimumMessagesComposer = bar

    local editBox = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
    editBox:SetAutoFocus(false)
    if editBox.SetMultiLine then editBox:SetMultiLine(false) end
    if editBox.SetTextInsets then editBox:SetTextInsets(7, 7, 0, 0) end
    if editBox.SetMaxLetters then editBox:SetMaxLetters(512) end
    editBox:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
    editBox:SetPoint("LEFT", bar, "LEFT", 4, 0)
    editBox:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
    editBox:SetHeight(22)

    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    editBox:SetScript("OnEditFocusGained", function(self) OwnNativeLinkFocus(self) end)
    editBox:SetScript("OnEditFocusLost", function(self) ReleaseNativeLinkFocus(self) end)
    editBox:SetScript("OnTextChanged", function(self)
        if self.BearMinimumSuppressDraftUpdate then return end
        local key = DraftKey(self.GetAttribute and self:GetAttribute("customerName") or "")
        if key ~= "" then composeDrafts[key] = self:GetText() or "" end
    end)

    editBox:SetScript("OnEnterPressed", function(self)
        local target = CleanName(self.GetAttribute and self:GetAttribute("customerName") or "")
        local text = self:GetText() or ""
        if target == "" or Trim(text) == "" then return end
        if type(COS_SendHistoryReply) ~= "function" then
            if BearMinimum and BearMinimum.Print then BearMinimum.Print("Whispers: message sender is unavailable; no whisper sent.") end
            return
        end
        if COS_SendHistoryReply(target, text) then
            composeDrafts[DraftKey(target)] = nil
            self.BearMinimumSuppressDraftUpdate = true; self:SetText(""); self.BearMinimumSuppressDraftUpdate = nil
            self:SetFocus(); OwnNativeLinkFocus(self)
            if BearMinimum_RefreshCommunitiesMessagesView then
                if C_Timer and C_Timer.After then C_Timer.After(0, BearMinimum_RefreshCommunitiesMessagesView)
                else BearMinimum_RefreshCommunitiesMessagesView() end
            end
        end
    end)

    bar.EditBox = editBox
    bar:Hide()
    return bar
end

function BearMinimum_MessagesCompose_Sync(shell, focus)
    shell = shell or GetShell()
    if not (shell and shell.BearMinimumActiveWhispersView == "messages") then return false end
    local bar = EnsureComposer(shell)
    local editBox = bar and bar.EditBox
    if not editBox then return false end

    local target = CleanName(shell.BearMinimumMessagesActiveCustomer or "")
    local priorTarget = editBox.GetAttribute and editBox:GetAttribute("customerName") or ""
    if DraftKey(priorTarget) ~= DraftKey(target) then
        SaveDraft(editBox)
        editBox.BearMinimumSuppressDraftUpdate = true
        editBox:SetText(composeDrafts[DraftKey(target)] or "")
        editBox.BearMinimumSuppressDraftUpdate = nil
    end
    if editBox.SetAttribute then editBox:SetAttribute("customerName", target) end

    if target == "" then
        bar:Hide(); editBox:ClearFocus(); ReleaseNativeLinkFocus(editBox); return false
    end
    bar:Show()
    if focus then
        ClearBlizzardChatFocus(editBox); editBox:SetFocus(); OwnNativeLinkFocus(editBox)
        if editBox.SetCursorPosition then editBox:SetCursorPosition(#(editBox:GetText() or "")) end
    end
    return true
end

function BearMinimum_MessagesCompose_Hide()
    local shell = GetShell()
    local bar = shell and shell.BearMinimumChatPane and shell.BearMinimumChatPane.BearMinimumMessagesComposer
    local editBox = bar and bar.EditBox
    if editBox then editBox:ClearFocus(); ReleaseNativeLinkFocus(editBox) end
    if bar then bar:Hide() end
end

local function ApplyInitialText(shell, target, initialText, focus)
    initialText = tostring(initialText or "")
    target = CleanName(target)
    if initialText == "" or target == "" then return end
    local bar = EnsureComposer(shell)
    local editBox = bar and bar.EditBox
    if not editBox then return end
    composeDrafts[DraftKey(target)] = initialText
    editBox.BearMinimumSuppressDraftUpdate = true; editBox:SetText(initialText); editBox.BearMinimumSuppressDraftUpdate = nil
    if focus then
        editBox:SetFocus(); OwnNativeLinkFocus(editBox)
        if editBox.SetCursorPosition then editBox:SetCursorPosition(#initialText) end
    end
end

local function MarkRead(name)
    if COS_MarkCustomerChatRead and COS_MarkCustomerChatRead(name) then
        if BearMinimum_OrderScout_RefreshChatBadges then BearMinimum_OrderScout_RefreshChatBadges() end
        if BearMinimum_RefreshMinimapUnreadAlertNow then BearMinimum_RefreshMinimapUnreadAlertNow() end
    end
end

function BearMinimum_MessagesCompose_OpenConversation(name, focus, suppliedRecord, initialText)
    name = CleanName(name)
    if name == "" then return false end
    local shell = GetShell()
    if (not shell or not shell.IsShown or not shell:IsShown()) and InCombatLockdown and InCombatLockdown() then return false end

    local friend = ResolveFriend(name, suppliedRecord)
    name = PrimeCustomerRecord(name, friend)
    name = CleanName(name)
    if name == "" then return false end
    initialText = tostring(initialText or "")
    if initialText ~= "" then composeDrafts[DraftKey(name)] = initialText end

    if BearMinimum_OpenCommunitiesChatView then BearMinimum_OpenCommunitiesChatView() end
    shell = GetShell()
    if not shell then return false end

    shell.BearMinimumActiveWhispersView = "messages"
    shell.BearMinimumMessagesActiveCustomer = name
    shell.BearMinimumMessagesExplicitTarget = true
    MarkRead(name)
    if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
    BearMinimum_MessagesCompose_Sync(shell, focus ~= false)
    ApplyInitialText(shell, name, initialText, focus ~= false)

    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            local live = GetShell()
            if not live then return end
            live.BearMinimumActiveWhispersView = "messages"
            live.BearMinimumMessagesActiveCustomer = name
            live.BearMinimumMessagesExplicitTarget = true
            if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
            BearMinimum_MessagesCompose_Sync(live, focus ~= false)
            ApplyInitialText(live, name, initialText, focus ~= false)
        end)
    end
    return true
end

function BearMinimum_MessagesCompose_SetDraft(name, text)
    local key = DraftKey(name)
    if key == "" then return false end
    composeDrafts[key] = tostring(text or "")
    return true
end

_G.BearMinimumMessagesComposeActive = true
