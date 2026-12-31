-- CS-169 durable BearMinimum Messages controller.
-- Sole public owner for Messages refresh, customer/conversation routing, outgoing-open
-- suppression, and native Blizzard whisper-entry redirection.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local OUTGOING_OPEN_SUPPRESSION_SECONDS = 3
local BaseOpenChatTab = BearMinimum_OrderScout_OpenChatTab
local BaseRecordCustomerWhisper = COS_RecordCustomerWhisper
local outgoingOpenSuppression = {}
local snapshotValid = false
local last = {}
local redirectQueued = false
local pendingRedirect

local Pack = table.pack or function(...) return { n = select("#", ...), ... } end
local Unpack = table.unpack or unpack

local Trim = BM_Trim

local function IsSecretValue(value)
    return type(issecretvalue) == "function" and issecretvalue(value) or false
end

local function CleanName(name)
    if IsSecretValue(name) then return "" end
    name = tostring(name or "")
    if IsSecretValue(name) then return "" end
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    name = name:gsub("|H.-|h(.-)|h", "%1"):gsub("^%[", ""):gsub("%]$", "")
    return Trim(name)
end

local function NameKey(name)
    return CleanName(name):lower()
end

local function Now()
    return GetTime and (tonumber(GetTime()) or 0) or 0
end

local function MarkOutgoing(name)
    local key = NameKey(name)
    if key ~= "" then outgoingOpenSuppression[key] = Now() + OUTGOING_OPEN_SUPPRESSION_SECONDS end
end

local function ClearOutgoing(name)
    local key = NameKey(name)
    if key ~= "" then outgoingOpenSuppression[key] = nil end
end

local function IsOutgoingSuppressed(name)
    local key = NameKey(name)
    if key == "" then return false end
    local expiresAt = tonumber(outgoingOpenSuppression[key]) or 0
    if expiresAt <= 0 then return false end
    if Now() <= expiresAt then return true end
    outgoingOpenSuppression[key] = nil
    return false
end

if type(BaseRecordCustomerWhisper) == "function" then
    COS_RecordCustomerWhisper = function(customerName, message, direction, ...)
        if direction == "out" then MarkOutgoing(customerName)
        elseif direction == "in" then ClearOutgoing(customerName) end
        return BaseRecordCustomerWhisper(customerName, message, direction, ...)
    end
end

local function Revision(getter)
    if type(getter) ~= "function" then return 0 end
    local ok, value = pcall(getter)
    return ok and (tonumber(value) or 0) or 0
end

local function FrameSize(frame)
    if not frame then return 0, 0 end
    local width = frame.GetWidth and frame:GetWidth() or 0
    local height = frame.GetHeight and frame:GetHeight() or 0
    return math.floor((tonumber(width) or 0) + 0.5), math.floor((tonumber(height) or 0) + 0.5)
end

local function ChatFontState()
    local frame = DEFAULT_CHAT_FRAME
    if not (frame and frame.GetFont) then return "", 0, "" end
    local ok, font, size, flags = pcall(frame.GetFont, frame)
    if not ok then return "", 0, "" end
    return tostring(font or ""), tonumber(size) or 0, tostring(flags or "")
end

local function ReadState(shell)
    local pane = shell and shell.BearMinimumChatPane
    local shellWidth, shellHeight = FrameSize(shell)
    local paneWidth, paneHeight = FrameSize(pane)
    local font, fontSize, fontFlags = ChatFontState()
    return Revision(COS_GetCustomerListRevision), Revision(COS_GetFriendContactListRevision),
        Revision(COS_GetSocialFriendRequestRevision), Revision(COS_GetFriendGroupCollapseRevision),
        Revision(COS_GetContactBadgesRevision), Revision(COS_GetContactDisplayNameRevision),
        tostring(shell and shell.BearMinimumMessagesActiveCustomer or ""),
        shell and shell.BearMinimumMessagesExplicitTarget == true or false,
        shell and shell.BearMinimumCommunitiesMinimized == true or false,
        shellWidth, shellHeight, paneWidth, paneHeight, font, fontSize, fontFlags
end

local function StateMatches(customerRevision, friendRevision, requestRevision, collapseRevision,
    badgeRevision, displayRevision, activeCustomer, explicitTarget, minimized,
    shellWidth, shellHeight, paneWidth, paneHeight, font, fontSize, fontFlags)
    return snapshotValid
        and last.customerRevision == customerRevision and last.friendRevision == friendRevision
        and last.requestRevision == requestRevision and last.collapseRevision == collapseRevision
        and last.badgeRevision == badgeRevision and last.displayRevision == displayRevision
        and last.activeCustomer == activeCustomer and last.explicitTarget == explicitTarget
        and last.minimized == minimized and last.shellWidth == shellWidth and last.shellHeight == shellHeight
        and last.paneWidth == paneWidth and last.paneHeight == paneHeight
        and last.font == font and last.fontSize == fontSize and last.fontFlags == fontFlags
end

local function StoreState(customerRevision, friendRevision, requestRevision, collapseRevision,
    badgeRevision, displayRevision, activeCustomer, explicitTarget, minimized,
    shellWidth, shellHeight, paneWidth, paneHeight, font, fontSize, fontFlags)
    last.customerRevision, last.friendRevision = customerRevision, friendRevision
    last.requestRevision, last.collapseRevision = requestRevision, collapseRevision
    last.badgeRevision, last.displayRevision = badgeRevision, displayRevision
    last.activeCustomer, last.explicitTarget, last.minimized = activeCustomer, explicitTarget, minimized
    last.shellWidth, last.shellHeight, last.paneWidth, last.paneHeight = shellWidth, shellHeight, paneWidth, paneHeight
    last.font, last.fontSize, last.fontFlags = font, fontSize, fontFlags
    snapshotValid = true
end

local function DeactivateMessages()
    if BearMinimum_MessagesTranscript_Hide then BearMinimum_MessagesTranscript_Hide() end
    if BearMinimum_MessagesCompose_Hide then BearMinimum_MessagesCompose_Hide() end
    if BearMinimum_MessagesSocial_HideMenus then BearMinimum_MessagesSocial_HideMenus() end
end

function BearMinimum_RefreshCommunitiesMessagesView(...)
    local shell = _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown()) then return false end
    if shell.BearMinimumActiveWhispersView ~= "messages" then
        snapshotValid = false
        DeactivateMessages()
        return false
    end

    local state = Pack(ReadState(shell))
    if StateMatches(Unpack(state, 1, state.n)) then return false end

    if not (BearMinimum_MessagesView_RefreshCore and BearMinimum_MessagesView_RefreshCore()) then return false end
    if BearMinimum_MessagesCompose_Sync then BearMinimum_MessagesCompose_Sync(shell, false) end
    if BearMinimum_MessagesPresentation_Apply then BearMinimum_MessagesPresentation_Apply(shell) end
    if BearMinimum_MessagesTranscript_Render then BearMinimum_MessagesTranscript_Render() end
    -- The transcript is created lazily. Reapply presentation once so its scrollbar
    -- receives the same verified full/compact anchors without rerendering content.
    if BearMinimum_MessagesPresentation_Apply then BearMinimum_MessagesPresentation_Apply(shell) end
    if BearMinimum_MessagesSocial_Apply then BearMinimum_MessagesSocial_Apply(shell) end

    StoreState(ReadState(shell))
    return true
end

function BearMinimum_OpenCommunitiesWhisperConversation(name, focus, friendRecord, initialText)
    name = CleanName(name)
    if name == "" or IsOutgoingSuppressed(name) then return false end
    if BearMinimum_MessagesModel_SetActiveFriend then BearMinimum_MessagesModel_SetActiveFriend(name, friendRecord) end
    if not BearMinimum_MessagesCompose_OpenConversation then return false end
    return BearMinimum_MessagesCompose_OpenConversation(name, focus, friendRecord, initialText) == true
end

local function OpenViaNavigation(customerName)
    local target = CleanName(customerName)
    if target == "" then return false end
    if BearMinimum_MessagesModel_SetActiveFriend then BearMinimum_MessagesModel_SetActiveFriend(target, nil) end
    return type(BaseOpenChatTab) == "function" and BaseOpenChatTab(target) or false
end

function BearMinimum_OrderScout_OpenChatTab(customerName)
    local target = CleanName(customerName)
    if target == "" then
        if BearMinimum_UpdateMinimapUnreadAlert then BearMinimum_UpdateMinimapUnreadAlert() end
        return false
    end
    if IsOutgoingSuppressed(target) then return false end
    return OpenViaNavigation(target)
end

function BearMinimum_OrderScout_OpenChatTabExplicitUser(customerName)
    local target = CleanName(customerName)
    if target == "" then return false end
    ClearOutgoing(target)
    return OpenViaNavigation(target)
end

function BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper(name)
    return BearMinimum_OpenCommunitiesWhisperConversation(name, true, nil, nil)
end

function BearMinimum_OrderScout_OpenCustomerHistory(name, focusMessageInput)
    return BearMinimum_OpenCommunitiesWhisperConversation(name, focusMessageInput ~= false, nil, nil)
end

function BearMinimum_OrderScout_OpenCustomerHistoryWithDraft(name, message)
    return BearMinimum_OpenCommunitiesWhisperConversation(name, true, nil, tostring(message or ""))
end

function BearMinimum_OrderScout_IsCustomerHistoryOpen(name)
    local shell = _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return false end
    local active, target = CleanName(shell.BearMinimumMessagesActiveCustomer), CleanName(name)
    return active ~= "" and target ~= "" and active:lower() == target:lower()
end

function BearMinimum_OrderScout_FocusMessageInput()
    local shell = _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return false end
    BearMinimum_RefreshCommunitiesMessagesView()
    return BearMinimum_MessagesCompose_Sync and BearMinimum_MessagesCompose_Sync(shell, true) or false
end

function COS_OpenPrivateChatInBearMinimum(customerName, focus, record, initialText)
    local target = CleanName(customerName)
    if target == "" then return false end
    return BearMinimum_OpenCommunitiesWhisperConversation(target, focus == true, record, initialText)
end

function BearMinimum_OrderScout_RefreshOpenChatWorkspace(customerName)
    local target = CleanName(customerName)
    if target ~= "" then
        return BearMinimum_OpenCommunitiesWhisperConversation(target, false, nil, nil)
    end
    local shell = _G[SHELL_NAME]
    if shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages" then
        return BearMinimum_RefreshCommunitiesMessagesView()
    end
    return false
end

local function StripWhisperCommandDraft(text)
    text = tostring(text or "")
    local command, _, body = text:match("^/(%S+)%s+(%S+)%s*(.*)$")
    command = tostring(command or ""):lower()
    if command == "w" or command == "whisper" or command == "t" or command == "tell" or command == "dm" then return body or "" end
    return text
end

local function ParseWhisperCommand(text)
    local command, target, body = tostring(text or ""):match("^/(%S+)%s+(%S+)%s*(.*)$")
    command = tostring(command or ""):lower()
    if command == "w" or command == "whisper" or command == "t" or command == "tell" or command == "dm" then
        return CleanName(target), body or ""
    end
    return "", ""
end

local function ExtractWhisperTarget(editBox)
    if not editBox then return "" end
    local rawChatType = editBox.GetChatType and editBox:GetChatType() or nil
    if IsSecretValue(rawChatType) then return "" end
    local chatType = tostring(rawChatType or "")
    if chatType == "" and editBox.GetAttribute then
        local attrType = editBox:GetAttribute("chatType")
        if IsSecretValue(attrType) then return "" end
        chatType = tostring(attrType or "")
    end
    if chatType ~= "WHISPER" and chatType ~= "BN_WHISPER" and chatType ~= "SMART_WHISPER" then return "" end
    local rawTarget = editBox.GetTellTarget and editBox:GetTellTarget() or nil
    if IsSecretValue(rawTarget) then return "" end
    local target = CleanName(rawTarget)
    if target == "" and editBox.GetAttribute then
        local attrTarget = editBox:GetAttribute("tellTarget") or editBox:GetAttribute("whisperTarget") or editBox:GetAttribute("channelTarget")
        if IsSecretValue(attrTarget) then return "" end
        target = CleanName(attrTarget)
    end
    return target
end

local function CurrentBlizzardEditBox()
    if ChatFrameUtil and type(ChatFrameUtil.GetActiveWindow) == "function" then return ChatFrameUtil.GetActiveWindow() end
    if type(GetCurrentKeyBoardFocus) == "function" then
        local focus = GetCurrentKeyBoardFocus()
        if focus and focus.GetChatType then return focus end
    end
    return DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox or nil
end

local function DeactivateBlizzardEditBox(editBox)
    if not editBox then return end
    if ChatFrameUtil and type(ChatFrameUtil.DeactivateChat) == "function" then ChatFrameUtil.DeactivateChat(editBox)
    elseif type(ChatEdit_DeactivateChat) == "function" then ChatEdit_DeactivateChat(editBox)
    elseif editBox.ClearFocus then editBox:ClearFocus() end
end

local function ExecutePendingRedirect()
    redirectQueued = false
    local request = pendingRedirect
    pendingRedirect = nil
    if not request then return end
    local target = CleanName(request.target)
    if target ~= "" then BearMinimum_OpenCommunitiesWhisperConversation(target, true, nil, StripWhisperCommandDraft(request.draft or "")) end
end

local function ScheduleRedirect(target, draft, editBox)
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return end
    editBox = editBox or CurrentBlizzardEditBox()
    local resolvedTarget = CleanName(target)
    if resolvedTarget == "" then resolvedTarget = ExtractWhisperTarget(editBox) end
    if resolvedTarget == "" then return end
    local resolvedDraft = draft
    if resolvedDraft == nil and editBox and editBox.GetText then resolvedDraft = editBox:GetText() end
    pendingRedirect = { target = resolvedTarget, draft = StripWhisperCommandDraft(resolvedDraft or "") }
    if editBox and editBox.SetTellTarget then editBox:SetTellTarget("") end
    DeactivateBlizzardEditBox(editBox)
    if redirectQueued then return end
    redirectQueued = true
    if C_Timer and C_Timer.After then C_Timer.After(0, ExecutePendingRedirect) else ExecutePendingRedirect() end
end

local function HookChatFrameUtil(name, callback)
    if type(hooksecurefunc) == "function" and ChatFrameUtil and type(ChatFrameUtil[name]) == "function" then hooksecurefunc(ChatFrameUtil, name, callback) end
end

HookChatFrameUtil("SendTellWithMessage", function(name, text) ScheduleRedirect(name, text, CurrentBlizzardEditBox()) end)
for _, name in ipairs({ "SendBNetTell", "ReplyTell", "ReplyTell2" }) do
    HookChatFrameUtil(name, function() ScheduleRedirect("", nil, CurrentBlizzardEditBox()) end)
end
HookChatFrameUtil("OpenChat", function(text)
    local target, body = ParseWhisperCommand(text)
    if target ~= "" then ScheduleRedirect(target, body, CurrentBlizzardEditBox()) end
end)

if type(hooksecurefunc) == "function" and type(ChatFrameEditBoxMixin) == "table" and type(ChatFrameEditBoxMixin.UpdateHeader) == "function" then
    hooksecurefunc(ChatFrameEditBoxMixin, "UpdateHeader", function(editBox)
        if ExtractWhisperTarget(editBox) ~= "" then ScheduleRedirect("", nil, editBox) end
    end)
end
if type(hooksecurefunc) == "function" and type(ChatEdit_ActivateChat) == "function" then
    hooksecurefunc("ChatEdit_ActivateChat", function(editBox) if ExtractWhisperTarget(editBox) ~= "" then ScheduleRedirect("", nil, editBox) end end)
end
if type(hooksecurefunc) == "function" and type(ChatEdit_UpdateHeader) == "function" then
    hooksecurefunc("ChatEdit_UpdateHeader", function(editBox) if ExtractWhisperTarget(editBox) ~= "" then ScheduleRedirect("", nil, editBox) end end)
end
if type(hooksecurefunc) == "function" and type(ChatFrame_OpenChat) == "function" then
    hooksecurefunc("ChatFrame_OpenChat", function(text)
        local target, body = ParseWhisperCommand(text)
        if target ~= "" then ScheduleRedirect(target, body, CurrentBlizzardEditBox()) end
    end)
end

_G.BearMinimumMessagesControllerActive = true
if BearMinimum_MessagesView_ScheduleRefresh then BearMinimum_MessagesView_ScheduleRefresh() end
