-- BearMinimum Messages durable social owner.
-- Owns the Whispers player menu and Messages BriskReplies flyout layering.
-- Row tooltip rendering is supplied by CommunitiesMessagesSocialTooltip.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local menuFrame
local menuCatcher
local flyoutFrame
local menuRows = {}
local flyoutRows = {}

local Trim = BM_Trim

local function CleanName(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
    text = text:gsub("^%[", ""):gsub("%]$", "")
    return Trim(text)
end

local function StripRealm(name)
    name = CleanName(name)
    return Trim((name:gsub("%-.*$", "")))
end

local function Feedback(message, r, g, b)
    message = Trim(message)
    if message == "" then return end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, r or 1, g or 0.82, b or 0)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum:|r " .. message)
    end
end

local function GetRecord(context)
    context = type(context) == "table" and context or {}
    if type(context.record) == "table" then return context.record end
    local name = Trim(context.name)
    if name ~= "" and type(COS_GetFriendContactRecordByName) == "function" then
        local record = COS_GetFriendContactRecordByName(name)
        if record then return record end
    end
    return name ~= "" and type(COS_GetCustomerRecord) == "function" and COS_GetCustomerRecord(name) or nil
end

local function GetActionName(context)
    context = type(context) == "table" and context or {}
    local record = GetRecord(context)
    if context.event and type(COS_GetCustomerActionPlayerName) == "function" then
        local name = Trim(COS_GetCustomerActionPlayerName(context.name, record, context.event))
        if name ~= "" then return name end
    end
    if record and record.source == "bnet" then
        local name = Trim(record.activeToon or record.bnetFullName or "")
        if name ~= "" then return name end
    end
    if record and Trim(record.name) ~= "" then return CleanName(record.name) end
    return CleanName(context.name)
end

local function GetCopyName(context)
    context = type(context) == "table" and context or {}
    local record = GetRecord(context)
    if type(COS_GetHistoryCopyName) == "function" and (context.event or (record and record.source ~= "wow")) then
        local name = Trim(COS_GetHistoryCopyName(context.name, record, context.event))
        if name ~= "" then return name end
    end
    return GetActionName(context)
end

local function IsFriend(context)
    local record = GetRecord(context)
    if record and (record.source == "wow" or record.source == "bnet") then return true end
    local name = GetActionName(context)
    return name ~= "" and type(COS_IsFriendContactName) == "function" and COS_IsFriendContactName(name) or false
end

local function RefreshSocialUI()
    if COS_InvalidateFriendContactList then COS_InvalidateFriendContactList() end
    if COS_RequestFriendContactList then COS_RequestFriendContactList(true) end
    if BearMinimum_OrderScout_RefreshContactsView then BearMinimum_OrderScout_RefreshContactsView() end
    if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
end

local function AddFriend(context)
    local name = GetActionName(context)
    if name == "" then Feedback("No friendable character name is available.", 1, 0.25, 0.2); return end
    if InCombatLockdown and InCombatLockdown() then Feedback("Add Friend is unavailable in combat.", 1, 0.25, 0.2); return end
    local ok = false
    if C_FriendList and type(C_FriendList.AddFriend) == "function" then ok = pcall(C_FriendList.AddFriend, name)
    elseif type(_G.AddFriend) == "function" then ok = pcall(_G.AddFriend, name) end
    if not ok then Feedback("Could not add friend: " .. name, 1, 0.25, 0.2) end
    RefreshSocialUI()
end

local function GetBNetAccountID(record)
    if type(record) ~= "table" then return nil end
    return tonumber(record.bnetAccountID or record.bnSenderID or record.bnetIDAccount or record.presenceID)
end

local function GetBNetAccountInfo(record)
    local accountID = GetBNetAccountID(record)
    if not accountID or not (C_BattleNet and type(C_BattleNet.GetAccountInfoByID) == "function") then return nil end
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, accountID)
    return ok and type(info) == "table" and info or nil
end

local function GetWoWFriendInfo(record)
    if not (record and record.source == "wow" and C_FriendList and type(C_FriendList.GetFriendInfo) == "function") then return nil end
    local name = Trim(record.name or record.displayName or "")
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

local function RemoveFriend(context)
    local record, name = GetRecord(context), GetActionName(context)
    local ok = false
    if record and record.source == "bnet" then
        local accountID = GetBNetAccountID(record)
        if accountID and type(BNRemoveFriend) == "function" then ok = pcall(BNRemoveFriend, accountID) end
    elseif name ~= "" then
        if C_FriendList and type(C_FriendList.RemoveFriend) == "function" then ok = pcall(C_FriendList.RemoveFriend, name)
        elseif type(_G.RemoveFriend) == "function" then ok = pcall(_G.RemoveFriend, name) end
    end
    if not ok then Feedback("Could not remove friend" .. (name ~= "" and (": " .. name) or "."), 1, 0.25, 0.2) end
    RefreshSocialUI()
end

local function IsBlizzardFriend(record)
    return type(record) == "table" and (record.source == "wow" or record.source == "bnet")
end

local function CanSetNote(record)
    if not IsBlizzardFriend(record) then return false end
    if record.source == "bnet" then
        return GetBNetAccountID(record) ~= nil and (type(BNSetFriendNote) == "function" or (C_BattleNet and type(C_BattleNet.SetFriendNote) == "function"))
    end
    return C_FriendList and type(C_FriendList.SetFriendNotes) == "function"
end

local function ReadNote(record)
    if not IsBlizzardFriend(record) then return "" end
    if record.source == "bnet" then
        local info = GetBNetAccountInfo(record)
        local note = info and Trim(info.note or "") or ""
        return note ~= "" and note or Trim(record.blizzardNote or "")
    end
    local info = GetWoWFriendInfo(record)
    local note = info and Trim(info.notes or info.note or "") or ""
    return note ~= "" and note or Trim(record.blizzardNote or "")
end

local function WriteNote(record, noteText)
    if not IsBlizzardFriend(record) then return false end
    noteText = Trim(noteText)
    if record.source == "bnet" then
        local accountID = GetBNetAccountID(record)
        if not accountID then return false end
        local ok = false
        if type(BNSetFriendNote) == "function" then ok = pcall(BNSetFriendNote, accountID, noteText)
        elseif C_BattleNet and type(C_BattleNet.SetFriendNote) == "function" then ok = pcall(C_BattleNet.SetFriendNote, accountID, noteText) end
        if ok then record.blizzardNote = noteText; return true end
        return false
    end
    local name = Trim(record.name or record.displayName or "")
    if name == "" or not (C_FriendList and type(C_FriendList.SetFriendNotes) == "function") then return false end
    local ok, found = pcall(C_FriendList.SetFriendNotes, name, noteText)
    if (not ok or found == false) and StripRealm(name) ~= name then ok, found = pcall(C_FriendList.SetFriendNotes, StripRealm(name), noteText) end
    if ok and found ~= false then record.blizzardNote = noteText; return true end
    return false
end

local function EditNote(context)
    local record = GetRecord(context)
    if not (StaticPopupDialogs and StaticPopup_Show and CanSetNote(record)) then return end
    StaticPopupDialogs.BEARMINIMUM_SET_BLIZZARD_FRIEND_NOTE = StaticPopupDialogs.BEARMINIMUM_SET_BLIZZARD_FRIEND_NOTE or {
        text = "Friend note for %s", button1 = ACCEPT, button2 = CANCEL, hasEditBox = true,
        maxLetters = 127, timeout = 0, whileDead = true, hideOnEscape = true,
        OnAccept = function(self, data)
            local box = self and (self.editBox or self.EditBox)
            if not (data and data.record and WriteNote(data.record, box and box:GetText() or "")) then
                Feedback("Could not update the Blizzard friend note.", 1, 0.25, 0.2); return
            end
            RefreshSocialUI()
        end,
        OnShow = function(self, data)
            local box = self and (self.editBox or self.EditBox)
            if not box then return end
            if box.SetMaxLetters then box:SetMaxLetters(data and data.record and data.record.source == "wow" and 48 or 127) end
            box:SetText(data and data.current or ""); box:HighlightText(); box:SetFocus()
        end,
    }
    local name = Trim(record.activeToon or record.name or record.displayName or record.bnetDisplayName or "Friend")
    local data = { record = record, current = ReadNote(record) }
    local popup = StaticPopup_Show("BEARMINIMUM_SET_BLIZZARD_FRIEND_NOTE", StripRealm(name), nil, data)
    if popup then popup.data = data end
end

local function CanFavorite(record)
    return record and record.source == "bnet" and GetBNetAccountID(record) ~= nil and type(BNSetFriendFavoriteFlag) == "function"
end

local function IsFavorite(record)
    if not (record and record.source == "bnet") then return false end
    local info = GetBNetAccountInfo(record)
    if info and info.isFavorite ~= nil then return info.isFavorite == true end
    if record.BearMinimum160FavoriteState ~= nil then return record.BearMinimum160FavoriteState == true end
    return record.isFavorite == true
end

local function ToggleFavorite(context)
    local record = GetRecord(context)
    if not CanFavorite(record) then return end
    local nextValue = not IsFavorite(record)
    if not pcall(BNSetFriendFavoriteFlag, GetBNetAccountID(record), nextValue) then
        Feedback("Could not update the Blizzard favorite state.", 1, 0.25, 0.2); return
    end
    record.BearMinimum160FavoriteState = nextValue; record.isFavorite = nextValue; RefreshSocialUI()
end

local function GroupAllowed(context, source)
    local record, name = GetRecord(context), GetActionName(context)
    if name == "" then return false end
    if type(COS_BenchListPolicyCanGroup) == "function" then
        local allowed = COS_BenchListPolicyCanGroup(record or name, { record = record, source = source or "context_menu" })
        return allowed and true or false
    end
    return true
end

local function Invite(context)
    local name = GetActionName(context)
    if name == "" or not GroupAllowed(context, "invite_group") then return end
    local ok = false
    if C_PartyInfo and type(C_PartyInfo.InviteUnit) == "function" then ok = pcall(C_PartyInfo.InviteUnit, name)
    elseif type(InviteUnit) == "function" then ok = pcall(InviteUnit, name) end
    if not ok then Feedback("Could not invite: " .. name, 1, 0.25, 0.2) end
end

local function RequestJoin(context)
    local record = GetRecord(context)
    if not (record and record.joinable == true and type(COS_RequestSocialQuickJoin) == "function" and GroupAllowed(context, "quick_join")) then return end
    if not COS_RequestSocialQuickJoin(record) then Feedback("Could not request Quick Join.", 1, 0.25, 0.2) end
end

local function CopyName(context)
    local name = GetCopyName(context)
    if name ~= "" and type(COS_ShowCopyNamePopup) == "function" then COS_ShowCopyNamePopup(name) end
end

local function CanReport(context)
    local event = context and context.event
    if event and (event.type == "whisper_in" or event.type == "lead")
        and TextHasCensoredMessageHyperlink and TextHasCensoredMessageHyperlink(event.message) then
        return type(COS_ReportCensoredHistoryMessage) == "function"
    end
    if not (type(COS_GetLatestReportContext) == "function" and type(COS_ReportContextHasLocationData) == "function") then return false end
    return COS_ReportContextHasLocationData(COS_GetLatestReportContext(GetRecord(context), context and context.event)) and true or false
end

local function Report(context)
    local record = GetRecord(context)
    local name = Trim(context and context.name or "")
    if name == "" and record then name = Trim(record.name) end
    local event = context and context.event
    if event and (event.type == "whisper_in" or event.type == "lead")
        and TextHasCensoredMessageHyperlink and TextHasCensoredMessageHyperlink(event.message) then
        if type(COS_ReportCensoredHistoryMessage) == "function" then COS_ReportCensoredHistoryMessage(name, event, event.message) end
        return
    end
    if type(COS_ReportCustomerFromBearMinimum) == "function" then COS_ReportCustomerFromBearMinimum(name, event) end
end

local function SetSilence(context, channels)
    local name = GetActionName(context)
    if name == "" then return end
    if type(COS_BenchListSetSilenceChannels) == "function" then COS_BenchListSetSilenceChannels(name, channels)
    elseif type(COS_BenchListSetSilence) == "function" then COS_BenchListSetSilence(name, true, channels) end
end

local function SetNoGroup(context)
    local name = GetActionName(context)
    if name ~= "" and type(COS_BenchListSetDoNotGroup) == "function" then COS_BenchListSetDoNotGroup(name, true) end
end

local function SetFullIgnore(context)
    local name = GetActionName(context)
    if name == "" then return end
    if type(COS_BenchListFullIgnore) == "function" then COS_BenchListFullIgnore(name)
    elseif type(COS_AddBlizzardIgnoreByName) == "function" then COS_AddBlizzardIgnoreByName(name) end
end

local function ApplyBackdrop(frame)
    if not (frame and frame.SetBackdrop) then return end
    frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    frame:SetBackdropColor(0.01, 0.01, 0.01, 0.99); frame:SetBackdropBorderColor(0.55, 0.55, 0.55, 1)
end

local function HideFlyout() if flyoutFrame then flyoutFrame:Hide() end end
local function HideMenu()
    HideFlyout()
    if menuFrame then menuFrame:Hide() end
    if menuCatcher then menuCatcher:Hide() end
end

local function EnsureFrames()
    if menuFrame then return end
    menuCatcher = CreateFrame("Button", "BearMinimumWhispersPlayerMenuCatcher", UIParent)
    menuCatcher:SetAllPoints(UIParent); menuCatcher:SetFrameStrata("TOOLTIP"); menuCatcher:SetFrameLevel(9198); menuCatcher:EnableMouse(true); menuCatcher:SetScript("OnMouseDown", HideMenu); menuCatcher:Hide()
    menuFrame = CreateFrame("Frame", "BearMinimumWhispersPlayerMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menuFrame:SetWidth(224); menuFrame:SetFrameStrata("TOOLTIP"); menuFrame:SetFrameLevel(9200); menuFrame:SetClampedToScreen(true); menuFrame:EnableMouse(true); ApplyBackdrop(menuFrame)
    for _, item in ipairs({ {"Title", "GameFontNormal"}, {"InteractHeader", "GameFontNormalSmall"}, {"BenchHeader", "GameFontNormalSmall"} }) do
        local label = menuFrame:CreateFontString(nil, "ARTWORK", item[2]); label:SetJustifyH("LEFT"); label:SetTextColor(1, 0.82, 0, 1); menuFrame[item[1]] = label
    end
    menuFrame.InteractHeader:SetText("Interact"); menuFrame.BenchHeader:SetText("BenchList")
    menuFrame.TopLine = menuFrame:CreateTexture(nil, "ARTWORK"); menuFrame.TopLine:SetColorTexture(0.30, 0.30, 0.30, 0.95); menuFrame.TopLine:SetHeight(1)
    menuFrame.MiddleLine = menuFrame:CreateTexture(nil, "ARTWORK"); menuFrame.MiddleLine:SetColorTexture(0.30, 0.30, 0.30, 0.95); menuFrame.MiddleLine:SetHeight(1)
    flyoutFrame = CreateFrame("Frame", "BearMinimumWhispersSilenceFlyout", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    flyoutFrame:SetWidth(205); flyoutFrame:SetFrameStrata("TOOLTIP"); flyoutFrame:SetFrameLevel(9202); flyoutFrame:SetClampedToScreen(true); flyoutFrame:EnableMouse(true); ApplyBackdrop(flyoutFrame); flyoutFrame:Hide(); menuFrame:Hide()
end

local function AcquireRow(pool, parent, index, width, arrow)
    local row = pool[index]
    if row then row:Show(); return row end
    row = CreateFrame("Button", nil, parent); row:SetSize(width, 21); row:EnableMouse(true)
    row.Text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); row.Text:SetPoint("LEFT", row, "LEFT", 5, 0); row.Text:SetPoint("RIGHT", row, "RIGHT", arrow and -22 or -5, 0); row.Text:SetJustifyH("LEFT")
    if arrow then row.Arrow = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); row.Arrow:SetPoint("RIGHT", row, "RIGHT", -5, 0); row.Arrow:SetText(">"); row.Arrow:Hide() end
    local highlight = row:CreateTexture(nil, "HIGHLIGHT"); highlight:SetAllPoints(); highlight:SetColorTexture(1, 1, 1, 0.08); row:SetHighlightTexture(highlight)
    pool[index] = row; return row
end

local function HideUnused(pool, used) for index = used + 1, #pool do pool[index]:Hide() end end

local function ShowSilence(anchor, context)
    EnsureFrames()
    local defs = {
        { "Silence in Group", { PARTY = true, RAID = true, INSTANCE = true } },
        { "Silence in Public", { TRADE = true, SERVICES = true, GENERAL = true, SAY = true, YELL = true, EMOTE = true, CUSTOM = true } },
        { "Silence Whispers", { WHISPER = true, BN_WHISPER = true } },
        { "Silence in Trade/Services", { TRADE = true, SERVICES = true } },
    }
    for index, def in ipairs(defs) do
        local row = AcquireRow(flyoutRows, flyoutFrame, index, 185, false)
        row:ClearAllPoints(); row:SetPoint("TOPLEFT", flyoutFrame, "TOPLEFT", 10, -8 - ((index - 1) * 21)); row.Text:SetText(def[1]); row:SetScript("OnClick", function() HideMenu(); SetSilence(context, def[2]) end)
    end
    HideUnused(flyoutRows, #defs); flyoutFrame:SetHeight((#defs * 21) + 16); flyoutFrame:ClearAllPoints(); flyoutFrame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 2, 5); flyoutFrame:Show()
end

local function ConfigureRow(index, y, label, enabled, action, context, hasFlyout)
    local row = AcquireRow(menuRows, menuFrame, index, 204, true)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 10, y); row.Text:SetText(label); row.Arrow:SetShown(hasFlyout and true or false); row:SetAlpha(enabled and 1 or 0.5); row:EnableMouse(enabled and true or false)
    row:SetScript("OnEnter", function(self) if hasFlyout and enabled then ShowSilence(self, context) else HideFlyout() end end)
    row:SetScript("OnClick", function(self) if not enabled then return end; if hasFlyout then ShowSilence(self, context); return end; HideMenu(); if action then action(context) end end)
    return y - 21
end

function BearMinimum_OpenWhispersPlayerMenuDirect(anchor, context)
    if not CreateFrame then return false end
    context = type(context) == "table" and context or {}; EnsureFrames(); HideFlyout()
    local actionName, record = GetActionName(context), GetRecord(context)
    local alreadyFriend, copyName = IsFriend(context), GetCopyName(context)
    local canInvite = actionName ~= "" and GroupAllowed(context, "context_menu")
    local canJoin = record and record.joinable == true and type(COS_RequestSocialQuickJoin) == "function" and GroupAllowed(context, "quick_join")
    local menuTitle = StripRealm(actionName ~= "" and actionName or copyName)
    if menuTitle == "" then menuTitle = "Player" end
    local y, rowIndex = -10, 0
    menuFrame.Title:ClearAllPoints(); menuFrame.Title:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 12, y); menuFrame.Title:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -12, y); menuFrame.Title:SetText(menuTitle); y = y - 22
    menuFrame.TopLine:ClearAllPoints(); menuFrame.TopLine:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 10, y); menuFrame.TopLine:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -10, y); y = y - 12
    menuFrame.InteractHeader:ClearAllPoints(); menuFrame.InteractHeader:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 12, y); y = y - 20
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, alreadyFriend and "Remove Friend" or "Add Friend", actionName ~= "", alreadyFriend and RemoveFriend or AddFriend, context, false)
    if CanSetNote(record) then rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Set Note", true, EditNote, context, false) end
    if CanFavorite(record) then rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, IsFavorite(record) and "Remove From Favorites" or "Add to Favorites", true, ToggleFavorite, context, false) end
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Copy Character Name", copyName ~= "" and type(COS_ShowCopyNamePopup) == "function", CopyName, context, false)
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Invite to Group", canInvite, Invite, context, false)
    if record and record.joinable == true then rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Request to Join Group", canJoin, RequestJoin, context, false) end
    y = y - 3; menuFrame.MiddleLine:ClearAllPoints(); menuFrame.MiddleLine:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 10, y); menuFrame.MiddleLine:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -10, y); y = y - 12
    menuFrame.BenchHeader:ClearAllPoints(); menuFrame.BenchHeader:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 12, y); y = y - 20
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Report", CanReport(context), Report, context, false)
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Silence", actionName ~= "" and type(COS_BenchListSetSilenceChannels) == "function", nil, context, true)
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Don't Group With", actionName ~= "" and type(COS_BenchListSetDoNotGroup) == "function", SetNoGroup, context, false)
    rowIndex = rowIndex + 1; y = ConfigureRow(rowIndex, y, "Full Ignore", actionName ~= "" and (type(COS_BenchListFullIgnore) == "function" or type(COS_AddBlizzardIgnoreByName) == "function"), SetFullIgnore, context, false)
    HideUnused(menuRows, rowIndex); menuFrame:SetHeight(math.max(110, -y + 10)); menuFrame:ClearAllPoints()
    if GetCursorPosition and UIParent and UIParent.GetEffectiveScale then local x, cursorY = GetCursorPosition(); local scale = UIParent:GetEffectiveScale() or 1; menuFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x / scale) + 3, (cursorY / scale) - 3)
    elseif anchor and anchor.GetCenter then menuFrame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 8, -2) else menuFrame:SetPoint("CENTER", UIParent, "CENTER") end
    menuCatcher:Show(); menuFrame:Show(); if menuFrame.Raise then menuFrame:Raise() end; return true
end

local function PresentBriskReplyMenu()
    local menu = _G.BearMinimumCommunitiesBriskReplyMenu
    if not (menu and menu.IsShown and menu:IsShown()) then return end
    menu:SetFrameStrata("TOOLTIP"); local level = tonumber(menu:GetFrameLevel()) or 1
    if menu.SetToplevel then menu:SetToplevel(true) end
    for _, child in ipairs({ menu:GetChildren() }) do if child.SetFrameStrata then child:SetFrameStrata("TOOLTIP") end; if child.SetFrameLevel then child:SetFrameLevel(level + 1) end; if child.Raise then child:Raise() end end
    if menu.Raise then menu:Raise() end
end

function BearMinimum_MessagesSocial_Apply(shell)
    shell = shell or _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return false end
    local footer, button = shell.BearMinimumWhispersFooterControls, nil
    button = footer and footer.briskReply
    if button and not button.BearMinimumMessagesBriskReplyLayerBound then button.BearMinimumMessagesBriskReplyLayerBound = true; button:HookScript("OnClick", PresentBriskReplyMenu) end
    return true
end

function BearMinimum_MessagesSocial_HideMenus()
    HideMenu()
    local brisk = _G.BearMinimumCommunitiesBriskReplyMenu
    if brisk and brisk.Hide then brisk:Hide() end
end

_G.BearMinimumMessagesSocialActive = true
