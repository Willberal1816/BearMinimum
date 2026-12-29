local window
local contactRows = {}
local contactRowCaches = {}
local activeContactRowCacheKey
local contactsSearchText = ""
local craftRows = {}
local historyRows = {}
local scannerRows = {}
local spamGuardRows = {}
local briskReplyRows = {}
local OpenCustomerHistory
local COS_FocusCustomerReplyBox
local CreateCardRow
local COS_ShowCommunicationsWorkspace
local COS_ShowChatWorkspace
local COS_ShowContactsWorkspace
local COS_ShowCraftsWorkspace
local BearMinimum_OrderScout_RefreshContactsView
local BearMinimum_OrderScout_RefreshCraftsView
local ClearContactRows
local ClearCraftRows
local COS_UpdateCraftSortHeaderState
local COS_ShowScannerWorkspace
local COS_ShowSpamGuardWorkspace
local COS_ShowBriskReplyWorkspace
local COS_ShowCraftCacheWorkspace
local COS_ShowCommunicationsTopTabs
local COS_HideCommunicationsOptionViews
local COS_UpdateChatTabLabel
local COS_PositionBottomTabs
local COS_SetChatListMode
local COS_SetEmptyChatWorkspacePlaceholder
local COS_ScheduleFriendsModeRosterRefresh
local COS_AddActiveCustomerAsFriend
local COS_RefreshBadgeMenu
local COS_RefreshSocialStatusControls
local RefreshCustomerHistoryView
local customerReplyDrafts = {}

local function COS_IsBearMinimumPlayerContextClick(button)
    if COS_IsPlayerContextMenuClick then
        return COS_IsPlayerContextMenuClick(button)
    end
    return button == "RightButton"
end

local function COS_PlayerContextMenuHintText()
    return (COS_GetPlayerContextMenuHint and COS_GetPlayerContextMenuHint()) or "Right Button for player actions"
end

local function COS_PlayerContextMenuSentence()
    local text = COS_PlayerContextMenuHintText()
    return text:sub(1, 1):upper() .. text:sub(2) .. "."
end


local function COS_CustomerReplyDraftKey(name)
    local key = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    return key:lower()
end

local craftSortKey = "timestamp"
local craftSortAscending = false

COS_UpdateChatTabLabel = function()
    if not window then
        return
    end

    local unread = COS_GetUnreadConversationCount and COS_GetUnreadConversationCount() or 0
    local socialLabel = (unread and unread > 0) and ("Social (" .. tostring(unread) .. ")") or "Social"
    local chatsLabel = (unread and unread > 0) and ("Chats (" .. tostring(unread) .. ")") or "Chats"
    if window.communicationTab then
        window.communicationTab:SetText(socialLabel)
    end
    if window.chatTopTab then
        window.chatTopTab:SetText(chatsLabel)
    end
    if window.friendsTopTab then
        window.friendsTopTab:SetText(COS_GetFriendContactTopTabLabel and COS_GetFriendContactTopTabLabel() or "Friends")
    end
    if window.contactsTab then
        window.contactsTab:SetText(socialLabel)
    end
end

function BearMinimum_OrderScout_RefreshChatBadges()
    if COS_UpdateChatTabLabel then
        COS_UpdateChatTabLabel()
    end
    if BearMinimum_UpdateMinimapUnreadAlert then
        BearMinimum_UpdateMinimapUnreadAlert()
    end
    if window and window:IsShown() and COS_PositionBottomTabs then
        COS_PositionBottomTabs()
    end
end

local function COS_RefreshChatBadgesAfterRead()
    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    if BearMinimum_RefreshMinimapUnreadAlertNow then
        BearMinimum_RefreshMinimapUnreadAlertNow()
    end
end

local function COS_RefreshGlobalGoldTracker()
    if not window or not window.BearMinimumGoldButton or not window.BearMinimumGoldText then return end
    if CCACHE_RecordCurrentCharacterGold then CCACHE_RecordCurrentCharacterGold() end
    local text = CCACHE_GetVisibleGoldText and CCACHE_GetVisibleGoldText() or (CCACHE_FormatMoney and CCACHE_FormatMoney(GetMoney and GetMoney() or 0)) or ""
    window.BearMinimumGoldText:SetText(text or "")
end

local function COS_EnsureGlobalGoldTracker()
    if not window then return nil end
    if window.BearMinimumGoldButton then return window.BearMinimumGoldButton end

    local button = CreateFrame("Button", nil, window)
    button:SetSize(188, 24)
    button:EnableMouse(true)
    button:SetFrameStrata(window:GetFrameStrata())
    button:SetFrameLevel((window:GetFrameLevel() or 1) + 85)
    button:SetScript("OnEnter", function(self)
        COS_RefreshGlobalGoldTracker()
        if CCACHE_ShowGoldTooltip then CCACHE_ShowGoldTooltip(self) end
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    window.BearMinimumGoldButton = button

    local text = button:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("RIGHT", button, "RIGHT", 0, 0)
    text:SetWidth(188)
    text:SetJustifyH("RIGHT")
    text:SetWordWrap(false)
    if text.SetFont then text:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE") end
    text:SetTextColor(1, 0.82, 0, 1)
    window.BearMinimumGoldText = text
    return button
end

function BearMinimum_OrderScout_RefreshGoldTracker()
    COS_RefreshGlobalGoldTracker()
end

local function COS_PositionGlobalGoldTracker()
    if not window then return end
    local button = COS_EnsureGlobalGoldTracker()
    if not button then return end
    local bottomAnchor = window.BearMinimumMainInset or window.BearMinimumContentPane or window
    button:ClearAllPoints()
    if bottomAnchor == window then
        button:SetPoint("TOPRIGHT", window, "BOTTOMRIGHT", -26, 3)
    else
        button:SetPoint("TOPRIGHT", bottomAnchor, "BOTTOMRIGHT", -26, 3)
    end
    button:SetFrameStrata(window:GetFrameStrata())
    button:SetFrameLevel((window:GetFrameLevel() or 1) + 85)
    COS_RefreshGlobalGoldTracker()
    button:Show()
end

COS_PositionBottomTabs = function()
    if not window or not window.communicationTab then
        return
    end

    COS_UpdateChatTabLabel()
    local activeWorkspace = window.activeWorkspace or "communications"
    local activeCommunicationSubtab = window.activeCommunicationSubtab or "chat"
    local previousTab
    local tabs = {
        { button = window.communicationTab, selected = (activeWorkspace == "communications" and activeCommunicationSubtab == "chat") or activeWorkspace == "history" or activeWorkspace == "contacts", minimumWidth = 108 },
    }
    if window.assistantsTab then
        table.insert(tabs, { button = window.assistantsTab, selected = activeWorkspace == "communications" and activeCommunicationSubtab ~= "chat", minimumWidth = 112 })
    end
    if window.contactsTab then
        window.contactsTab:Hide()
    end

    table.insert(tabs, { button = window.craftCacheTab, selected = activeWorkspace == "craftcache", minimumWidth = 106 })

    for _, tabInfo in ipairs(tabs) do
        local tab = tabInfo.button
        if tab then
            tab:ClearAllPoints()
            if previousTab then
                tab:SetPoint("TOPLEFT", previousTab, "TOPRIGHT", 2, 0)
            else
                local bottomAnchor = window.BearMinimumMainInset or window.BearMinimumContentPane or window
                tab:SetPoint("TOPLEFT", bottomAnchor, bottomAnchor == window and "BOTTOMLEFT" or "BOTTOMLEFT", 18, 2)
            end

            tab:SetWidth(COS_GetBottomTabWidth(tab, tabInfo.minimumWidth))
            tab:SetFrameStrata(window:GetFrameStrata())
            tab:SetFrameLevel((window:GetFrameLevel() or 1) + 80)
            if COS_StyleBottomNavTab then
                COS_StyleBottomNavTab(tab, tabInfo.selected)
            else
                COS_StyleMainNavTab(tab, tabInfo.selected)
            end
            if tab.Enable then
                tab:Enable()
            end
            tab:Show()
            previousTab = tab
        end
    end

    COS_PositionGlobalGoldTracker()
end


local function COS_PositionTopTabs(firstTab, secondTab, firstSelected, firstMinimumWidth, secondMinimumWidth)
    if not window or not window.BearMinimumContentPane or not firstTab then
        return
    end

    firstTab:ClearAllPoints()
    firstTab:SetPoint("BOTTOMLEFT", window.BearMinimumContentPane, "TOPLEFT", 14, 2)
    firstTab:SetWidth(COS_GetBottomTabWidth(firstTab, firstMinimumWidth or 118))
    firstTab:SetFrameStrata(window:GetFrameStrata())
    firstTab:SetFrameLevel((window:GetFrameLevel() or 1) + 90)
    COS_StyleMainNavTab(firstTab, firstSelected)
    firstTab:Show()

    if secondTab then
        secondTab:ClearAllPoints()
        secondTab:SetPoint("TOPLEFT", firstTab, "TOPRIGHT", 2, 0)
        secondTab:SetWidth(COS_GetBottomTabWidth(secondTab, secondMinimumWidth or 96))
        secondTab:SetFrameStrata(window:GetFrameStrata())
        secondTab:SetFrameLevel((window:GetFrameLevel() or 1) + 90)
        COS_StyleMainNavTab(secondTab, not firstSelected)
        secondTab:Show()
    end
end

local function COS_HideWorkspaceTopTabs()
    if not window then
        return
    end

    if window.chatTopTab then window.chatTopTab:Hide() end
    if window.friendsTopTab then window.friendsTopTab:Hide() end
    if window.benchListTopTab then window.benchListTopTab:Hide() end
    if window.conversationsTopTab then window.conversationsTopTab:Hide() end
    if window.contactsTopTab then window.contactsTopTab:Hide() end
    if window.craftsTopTab then window.craftsTopTab:Hide() end
    if window.customerCommunicationsTab then window.customerCommunicationsTab:Hide() end
    if window.customerCraftsTab then window.customerCraftsTab:Hide() end
    if window.chatTopTab then window.chatTopTab:Hide() end
    if window.friendsTopTab then window.friendsTopTab:Hide() end
    if window.benchListTopTab then window.benchListTopTab:Hide() end
    if window.orderScoutTopTab then window.orderScoutTopTab:Hide() end
    if window.spamGuardTopTab then window.spamGuardTopTab:Hide() end
    if window.briskReplyTopTab then window.briskReplyTopTab:Hide() end
end

local function COS_HideCommunicationsChrome()
    if not window then
        return
    end

    if window.chatTopTab then window.chatTopTab:Hide() end
    if window.friendsTopTab then window.friendsTopTab:Hide() end
    if window.benchListTopTab then window.benchListTopTab:Hide() end
    if window.orderScoutTopTab then window.orderScoutTopTab:Hide() end
    if window.spamGuardTopTab then window.spamGuardTopTab:Hide() end
    if window.briskReplyTopTab then window.briskReplyTopTab:Hide() end
    if COS_HideCommunicationsOptionViews then COS_HideCommunicationsOptionViews() end
    if CloseDropDownMenus then CloseDropDownMenus() end
end


local function COS_ShowCustomerTopTabs()
    COS_PositionTopTabs(window.customerCommunicationsTab, window.customerCraftsTab, (window.activeCustomerSubtab or "communications") ~= "crafts", 132, 96)
end

local function COS_GetVendorExecutor()
    return BearMinimum and BearMinimum.CraftCache and BearMinimum.CraftCache.Vendor
end

local function COS_HideCraftCacheVendorPanelOnly()
    local vendor = COS_GetVendorExecutor()
    if vendor and vendor.HideBearMinimumPanel then
        vendor:HideBearMinimumPanel()
    end
end

local function COS_HideCraftCachePanelOnly()
    if CCACHE_HideBearMinimumPanel then
        CCACHE_HideBearMinimumPanel()
    end
end

local function COS_HideItemRoutingPanels()
    COS_HideCraftCacheVendorPanelOnly()
    COS_HideCraftCachePanelOnly()
end

local COS_EnsureContactsView, COS_EnsureCustomerHistoryView


local function COS_CreateCraftHeaderButton(parent, label, sortKey, width, anchorTo, xOffset)
    local button = CreateFrame("Button", nil, parent)
    button:SetHeight(24)
    button:SetWidth(width)

    if anchorTo then
        button:SetPoint("LEFT", anchorTo, "RIGHT", xOffset or 10, 0)
    else
        button:SetPoint("LEFT", parent, "LEFT", 10, 0)
    end

    local text = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    text:SetPoint("LEFT", button, "LEFT", 0, 0)
    text:SetPoint("RIGHT", button, "RIGHT", -6, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    button.text = text
    button.baseLabel = label
    button.sortKey = sortKey

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Buttons\\WHITE8X8")
    highlight:SetAllPoints(button)
    highlight:SetColorTexture(1, 0.82, 0, 0.12)

    button:SetScript("OnClick", function(self)
        if craftSortKey == self.sortKey then
            craftSortAscending = not craftSortAscending
        else
            craftSortKey = self.sortKey
            craftSortAscending = self.sortKey ~= "timestamp"
        end

        if BearMinimum_OrderScout_RefreshCraftsView then
            BearMinimum_OrderScout_RefreshCraftsView(window and window.activeCustomerName or nil)
        end
    end)

    text:SetText(label)
    return button
end

COS_UpdateCraftSortHeaderState = function()
    if not window or not window.craftsView or not window.craftsView.headers then
        return
    end

    for _, header in ipairs(window.craftsView.headers) do
        local suffix = ""
        if header.sortKey == craftSortKey then
            suffix = craftSortAscending and " |cff00ff00(Asc)|r" or " |cff00ff00(Desc)|r"
        end
        if header.text then
            header.text:SetText((header.baseLabel or "") .. suffix)
        end
    end
end


local function COS_EnsureCraftsView()
    if not window or window.craftsView then
        return
    end

    local view = CreateFrame("Frame", nil, window.BearMinimumContentPane or window)
    view:SetFrameStrata(window:GetFrameStrata())
    view:SetFrameLevel((window:GetFrameLevel() or 1) + 20)
    window.craftsView = view

    local summary = view:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -16)
    summary:SetWidth(360)
    summary:SetJustifyH("LEFT")
    summary:SetText("0 crafts")
    view.summary = summary

    local commissionSummary = view:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    commissionSummary:SetPoint("TOPRIGHT", view, "TOPRIGHT", -30, -16)
    commissionSummary:SetWidth(340)
    commissionSummary:SetJustifyH("RIGHT")
    commissionSummary:SetWordWrap(false)
    commissionSummary:SetText("Total commissions: |cff808080—|r")
    view.commissionSummary = commissionSummary

    local header = CreateFrame("Frame", nil, view, BackdropTemplateMixin and "BackdropTemplate" or nil)
    header:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -12)
    header:SetPoint("RIGHT", view, "RIGHT", -12, 0)
    header:SetHeight(24)
    view.header = header

    local headerBg = header:CreateTexture(nil, "BACKGROUND")
    headerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    headerBg:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
    headerBg:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerBg:SetColorTexture(COS_NATIVE_TABLE_HEADER_R, COS_NATIVE_TABLE_HEADER_G, COS_NATIVE_TABLE_HEADER_B, 0.98)

    local headerLine = header:CreateTexture(nil, "ARTWORK")
    headerLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    headerLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(1)
    headerLine:SetColorTexture(COS_NATIVE_TABLE_BORDER_R, COS_NATIVE_TABLE_BORDER_G, COS_NATIVE_TABLE_BORDER_B, 0.95)

    local crafterHeader = COS_CreateCraftHeaderButton(header, "Crafter", "crafter", 110)
    local nameHeader = COS_CreateCraftHeaderButton(header, "Name", "customerName", 130, crafterHeader, 10)
    local itemHeader = COS_CreateCraftHeaderButton(header, "Gear/Item Crafted", "itemName", 220, nameHeader, 10)
    local timeHeader = COS_CreateCraftHeaderButton(header, "Date/Time Crafted", "timestamp", 130, itemHeader, 10)
    local priceHeader = COS_CreateCraftHeaderButton(header, "Price/Commission", "commission", 120, timeHeader, 10)
    priceHeader:SetPoint("RIGHT", header, "RIGHT", -10, 0)
    view.headers = { crafterHeader, nameHeader, itemHeader, timeHeader, priceHeader }
    COS_UpdateCraftSortHeaderState()

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -1)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -18, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 36
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)
    COS_StyleNativeScrollFrame(scroll, view, 2, -2, 2)
    view.scroll = scroll

    local listContent = CreateFrame("Frame", nil, scroll)
    listContent:SetSize(COS_MAIN_WINDOW_WIDTH - 60, 420)
    COS_SetStableScrollChild(scroll, listContent, COS_MAIN_WINDOW_WIDTH - 60)
    view.listContent = listContent
end



local function COS_IsCustomerHistoryReplyContext()
    if not window or not window:IsShown() then
        return false
    end
    local isSplitChatWorkspace = window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
    if window.activeWorkspace ~= "history" and not isSplitChatWorkspace then
        return false
    end
    if not window.activeCustomerName or window.activeCustomerName == "" then
        return false
    end
    local view = window.customerHistoryView
    if not view or not view:IsShown() then
        return false
    end
    if not view.replyBar or not view.replyBar:IsShown() or not view.replyBox then
        return false
    end
    return true
end

local function COS_ClearBlizzardChatEditFocus()
    local focused = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() or nil

    if focused and focused.ClearFocus and focused ~= (window and window.customerHistoryView and window.customerHistoryView.replyBox or nil) then
        focused:ClearFocus()
    end

    if ChatEdit_DeactivateChat and DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox then
        ChatEdit_DeactivateChat(DEFAULT_CHAT_FRAME.editBox)
    end

    for i = 1, NUM_CHAT_WINDOWS or 0 do
        local editBox = _G["ChatFrame" .. i .. "EditBox"]
        if editBox and editBox.ClearFocus then
            editBox:ClearFocus()
        end
    end
end

local function COS_PrimeCustomerReplyBox()
    if not COS_IsCustomerHistoryReplyContext() then
        return false
    end

    local replyBox = window.customerHistoryView.replyBox
    if not replyBox then
        return false
    end

    COS_ClearBlizzardChatEditFocus()

    if window.Raise then
        window:Raise()
    end

    if replyBox.Enable then
        replyBox:Enable()
    end

    if replyBox.Show then
        replyBox:Show()
    end

    replyBox:SetFocus()

    if replyBox.HighlightText then
        replyBox:HighlightText(0, 0)
    end

    if replyBox.SetCursorPosition then
        local text = replyBox:GetText() or ""
        replyBox:SetCursorPosition(#text)
    end

    return true
end

COS_FocusCustomerReplyBox = function()
    if not COS_PrimeCustomerReplyBox() then
        return false
    end

    -- Player-name clicks and Blizzard whisper actions can briefly give focus back
    -- to ChatFrame edit boxes after our handler returns. Reassert focus over the
    -- next few frames so the BearMinimum reply box is keyboard-ready, not just
    -- visually selected.
    if C_Timer and C_Timer.After then
        C_Timer.After(0, COS_PrimeCustomerReplyBox)
        C_Timer.After(0.03, COS_PrimeCustomerReplyBox)
        C_Timer.After(0.10, COS_PrimeCustomerReplyBox)
        C_Timer.After(0.25, COS_PrimeCustomerReplyBox)
    end

    return true
end

local function COS_FocusCustomerReplyBoxSoon()
    local focusedNow = false

    local function FocusNow()
        if COS_FocusCustomerReplyBox and COS_FocusCustomerReplyBox() then
            focusedNow = true
        end
    end

    FocusNow()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, FocusNow)
        C_Timer.After(0.03, FocusNow)
        C_Timer.After(0.10, FocusNow)
        C_Timer.After(0.25, FocusNow)
    end

    return focusedNow
end

function BearMinimum_OrderScout_FocusMessageInput()
    return COS_FocusCustomerReplyBoxSoon()
end

local function COS_FocusReplyBoxFromEnterKey()
    if not COS_IsCustomerHistoryReplyContext() then
        return false
    end

    local replyBox = window.customerHistoryView.replyBox
    if not replyBox then
        return false
    end

    if replyBox.HasFocus and replyBox:HasFocus() then
        return false
    end

    local focused = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() or nil
    if focused and focused ~= replyBox then
        return false
    end

    replyBox:SetFocus()
    return true
end

local function COS_HandleEnterFocusBinding()
    if COS_FocusReplyBoxFromEnterKey and COS_FocusReplyBoxFromEnterKey() then
        return
    end

    if ChatFrame_OpenChat then
        ChatFrame_OpenChat("")
    end
end

local function COS_SetEnterFocusOverride(owner, enabled)
    if not owner or InCombatLockdown and InCombatLockdown() then
        return
    end

    if enabled then
        if not owner.enterFocusButton and CreateFrame then
            owner.enterFocusButton = CreateFrame("Button", "BearMinimumOrderScoutEnterFocusButton", owner)
            owner.enterFocusButton:SetScript("OnClick", COS_HandleEnterFocusBinding)
            owner.enterFocusButton:Hide()
        end

        if SetOverrideBindingClick and owner.enterFocusButton then
            SetOverrideBindingClick(owner, true, "ENTER", "BearMinimumOrderScoutEnterFocusButton", "LeftButton")
            SetOverrideBindingClick(owner, true, "NUMPADENTER", "BearMinimumOrderScoutEnterFocusButton", "LeftButton")
        end
        return
    end

    if ClearOverrideBindings then
        ClearOverrideBindings(owner)
    end
end


local function COS_StripColorCodes(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    return text
end

local function COS_SetCustomerIgnoredFromBearMinimum(customerName, ignored)
    local record = COS_GetCustomerRecord and COS_GetCustomerRecord(customerName) or nil
    local extra = record and {
        name = record.name,
        bnSenderID = record.bnSenderID,
        bnetDisplayName = record.bnetDisplayName,
        bnetCharacterName = record.bnetCharacterName,
        bnetRealmName = record.bnetRealmName,
        bnetFullName = record.bnetFullName,
        senderGUID = record.lastSenderGUID,
        chatLineID = record.lastChatLineID,
    } or nil

    if not COS_SetBearMinimumCustomerIgnored or not COS_SetBearMinimumCustomerIgnored(customerName, ignored, extra) then
        return false
    end

    local actionName = COS_GetCustomerActionPlayerName(customerName, record, nil)
    if ignored then
        if COS_PruneIgnoredCustomerLeads then
            COS_PruneIgnoredCustomerLeads(customerName, extra)
        end
        COS_AddBlizzardIgnoreByName(actionName)
        if BearMinimum and BearMinimum.Print then
            BearMinimum.Print("Ignored in BearMinimum: " .. tostring(customerName or "customer"))
        end
    else
        COS_RemoveBlizzardIgnoreByName(actionName)
        if BearMinimum and BearMinimum.Print then
            BearMinimum.Print("Removed BearMinimum ignore: " .. tostring(customerName or "customer"))
        end
    end

    if BearMinimum_OrderScout_RefreshLeadsWindow then
        BearMinimum_OrderScout_RefreshLeadsWindow()
    end
    if BearMinimum_OrderScout_RefreshContactsView then
        BearMinimum_OrderScout_RefreshContactsView()
    end
    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    return true
end

-- COS_EnsureCustomerHistoryView moved to LeadsWindowContactsAndHistoryViews.lua

local function ClearHistoryRows()
    for _, row in ipairs(historyRows) do
        row:Hide()
        row:SetParent(nil)
    end

    wipe(historyRows)
end
local function COS_ScrollCustomerHistoryToBottom()
    if not window or not window.customerHistoryView or not window.customerHistoryView.scroll then
        return
    end

    local scroll = window.customerHistoryView.scroll
    local maxValue = scroll:GetVerticalScrollRange() or 0
    scroll:SetVerticalScroll(maxValue)
end

local function COS_ScheduleCustomerHistoryScrollToBottom()
    COS_ScrollCustomerHistoryToBottom()

    if C_Timer and C_Timer.After then
        C_Timer.After(0, COS_ScrollCustomerHistoryToBottom)
    end
end


local function GetCustomerCommunicationHistorySafe(name)
    if COS_GetCustomerCommunicationHistory then
        return COS_GetCustomerCommunicationHistory(name)
    end

    return {}
end

local function NormalizeHistoryIdentity(value)
    value = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
    return value:lower()
end

local function HistoryEventMatchesFriendRecord(event, friendRecord)
    if type(event) ~= "table" or type(friendRecord) ~= "table" then
        return true
    end

    local isBNetEvent = event.conversationType == "bnet" or event.replyTransport == "bnet" or tonumber(event.bnSenderID) ~= nil
    if friendRecord.source ~= "bnet" then
        return not isBNetEvent
    end

    if not isBNetEvent then
        return true
    end

    local accountID = tonumber(friendRecord.bnetAccountID)
    if accountID and tonumber(event.bnSenderID) == accountID then
        return true
    end

    local friendNames = {
        friendRecord.bnetDisplayName,
        friendRecord.bnetFullName,
        friendRecord.activeToon,
        friendRecord.name,
        friendRecord.displayName,
    }
    local eventNames = {
        event.bnetDisplayName,
        event.bnetFullName,
        event.bnetCharacterName,
    }
    if event.bnetCharacterName and event.bnetRealmName and COS_BuildPlayerFullName then
        eventNames[#eventNames + 1] = COS_BuildPlayerFullName(event.bnetCharacterName, event.bnetRealmName)
    end

    for _, eventName in ipairs(eventNames) do
        local eventKey = NormalizeHistoryIdentity(eventName)
        if eventKey ~= "" then
            for _, friendName in ipairs(friendNames) do
                if eventKey == NormalizeHistoryIdentity(friendName) then
                    return true
                end
            end
        end
    end

    return false
end

local function FilterHistoryForFriendRecord(history, friendRecord)
    if type(friendRecord) ~= "table" or type(history) ~= "table" or #history == 0 then
        return history
    end

    local filtered = {}
    local removed = false
    for _, event in ipairs(history) do
        if HistoryEventMatchesFriendRecord(event, friendRecord) then
            filtered[#filtered + 1] = event
        else
            removed = true
        end
    end

    return removed and filtered or history
end

local function GetCustomerHistoryRenderKey(name, history)
    local count = #history
    local last = history[count]
    local previous = history[count - 1]
    return table.concat({
        tostring(name or ""):lower(),
        tostring(count),
        tostring(last and last.id or ""),
        tostring(last and last.timestamp or ""),
        tostring(last and last.type or ""),
        tostring(last and last.message or ""),
        tostring(last and last.historyOrder or ""),
        tostring(previous and previous.id or ""),
        tostring(previous and previous.timestamp or ""),
    }, "\031")
end

local function FormatHistoryName(name, fallback, record, event)
    if COS_FormatHistoryListDisplayName then
        return COS_FormatHistoryListDisplayName(name or fallback, record, event)
    end
    return COS_FormatHistoryDisplayName(name or fallback, record, event)
end

local function GetHistoryTimePrefix(event)
    local timestamp = tonumber(event and event.timestamp) or 0
    if timestamp <= 0 or not COS_FormatTime then
        return ""
    end
    return "|cff808080[" .. COS_FormatTime(timestamp) .. "]|r "
end

local function GetHistoryChatLineParts(event, customerName, record)
    local messageText = tostring(event and event.message or "")
    local customerText = FormatHistoryName(customerName, nil, record, event)
    local timePrefix = GetHistoryTimePrefix(event)

    if event and event.type == "whisper_out" then
        return timePrefix .. "|cff40ff40To|r ", customerText, ": " .. messageText
    elseif event and event.type == "whisper_in" then
        return timePrefix .. "|cffb060ffFrom|r ", customerText, ": " .. messageText
    elseif event and event.type == "reply" then
        return timePrefix .. "|cff40ff40Reply to|r ", customerText, ": " .. messageText
    elseif event and event.type == "craft" then
        return timePrefix .. "|cffffd100Crafted for|r ", customerText, ": " .. messageText
    end

    return timePrefix .. "|cff9fd7ffLead from|r ", customerText, ": " .. messageText
end


local function SetHistoryNameTooltip(region, event, customerName, record)
    if not region then
        return
    end

    region:EnableMouse(true)
    region:SetScript("OnEnter", function(self)
        local row = self and self.GetParent and self:GetParent() or nil
        if row and row.background then
            if COS_SetSocialRowVisual then
                COS_SetSocialRowVisual(row, "hover")
            else
                COS_SetNativeTableListTexture(row.background, 0.98)
            end
        end
        if not GameTooltip then
            return
        end

        local sourceCharacter = tostring(event and event.sourceCharacter or "")
        local cleanCustomer = tostring(customerName or "Unknown")
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR_LEFT")
        GameTooltip:SetText("OrderScout Communication")
        GameTooltip:AddLine("Date/Time: " .. (COS_FormatTime(event and event.timestamp) or "-"), 1, 1, 1, true)

        if event and event.type == "whisper_out" then
            GameTooltip:AddLine("From: " .. (sourceCharacter ~= "" and sourceCharacter or "You"), 0.75, 0.75, 0.75, true)
            GameTooltip:AddLine("To: " .. cleanCustomer, 0.75, 0.75, 0.75, true)
        elseif event and event.type == "whisper_in" then
            GameTooltip:AddLine("From: " .. cleanCustomer, 0.75, 0.75, 0.75, true)
            GameTooltip:AddLine("To: " .. (sourceCharacter ~= "" and sourceCharacter or "You"), 0.75, 0.75, 0.75, true)
        elseif event and event.type == "reply" then
            GameTooltip:AddLine("Reply action for: " .. cleanCustomer, 0.75, 0.75, 0.75, true)
        else
            GameTooltip:AddLine("Lead from: " .. cleanCustomer, 0.75, 0.75, 0.75, true)
        end

        if event and event.channel then
            GameTooltip:AddLine("Channel: " .. COS_ChannelDisplayName(event.channel), 0.75, 0.75, 0.75, true)
        end
        if event and event.keyword and event.keyword ~= "" then
            GameTooltip:AddLine("Matched keyword: " .. tostring(event.keyword), 0.75, 0.75, 0.75, true)
        end

        if COS_IsBNetHistoryRecord(record, event, customerName) then
            local bnetFullName = COS_GetBNetGameFullName(record, event)
            local copyName = COS_GetHistoryCopyName(customerName, record, event)
            GameTooltip:AddLine("BNet friend: " .. COS_GetBNetDisplayName(record, event, customerName), 0.75, 0.75, 0.75, true)
            if bnetFullName ~= "" then
                GameTooltip:AddLine("Character: " .. bnetFullName, 0.75, 0.75, 0.75, true)
            elseif copyName ~= "" then
                GameTooltip:AddLine("BNet name: " .. copyName, 0.75, 0.75, 0.75, true)
            end
        end

        GameTooltip:AddLine(COS_PlayerContextMenuSentence(), 0.75, 0.75, 0.75, true)

        GameTooltip:Show()
    end)
    region:SetScript("OnLeave", function(self)
        local row = self and self.GetParent and self:GetParent() or nil
        if row and row.background then
            if COS_SetSocialRowVisual then
                COS_SetSocialRowVisual(row, nil)
            else
                COS_SetNativeTableListTexture(row.background, 0.72)
            end
        end
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
end

local function COS_ActionTrim(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function COS_ShowChatActionFeedback(message, r, g, b)
    message = COS_ActionTrim(message or "")
    if message == "" then
        return
    end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, r or 1, g or 0.82, b or 0)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum:|r " .. message)
    end
end


local function COS_GetActiveBadgeSubject(activeName)
    activeName = COS_ActionTrim(activeName or (window and window.activeCustomerName) or "")
    local socialRecord = COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(activeName) or nil
    local customerRecord = COS_GetCustomerRecord and COS_GetCustomerRecord(activeName) or nil
    return socialRecord or customerRecord or activeName, activeName
end

local function COS_ClearBadgeMenuRows(view)
    if not view or not view.badgeMenuRows then
        return
    end
    for _, row in ipairs(view.badgeMenuRows) do
        row:Hide()
        row:SetParent(nil)
    end
    wipe(view.badgeMenuRows)
end

local function COS_RefreshActiveProfileAfterBadgeChange(activeName)
    if window and window.contactsView then
        window.contactsView.contactsRenderKey = nil
    end
    if BearMinimum_OrderScout_RefreshContactsView then
        BearMinimum_OrderScout_RefreshContactsView()
    end
    if RefreshCustomerHistoryView then
        RefreshCustomerHistoryView(activeName)
    end
end

COS_RefreshBadgeMenu = function()
    local view = window and window.customerHistoryView or nil
    local menu = view and view.badgeMenu or nil
    if not view or not menu then
        return
    end

    COS_ClearBadgeMenuRows(view)

    local subject, activeName = COS_GetActiveBadgeSubject()
    local defs = COS_GetContactBadgeDefinitions and COS_GetContactBadgeDefinitions() or {}
    local previousRow
    local rowCount = 0

    for _, def in ipairs(defs) do
        rowCount = rowCount + 1
        local row = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
        row:SetSize(112, 22)
        if previousRow then
            row:SetPoint("TOPLEFT", previousRow, "BOTTOMLEFT", 0, -2)
        else
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8)
        end

        local active = COS_HasContactBadge and COS_HasContactBadge(subject, def.key) or false
        row:SetText((active and "[x] " or "[ ] ") .. tostring(def.label or def.key or "Badge"))
        row:SetScript("OnClick", function()
            if COS_SetContactBadge then
                COS_SetContactBadge(subject, def.key, not active)
            end
            menu:Hide()
            COS_RefreshActiveProfileAfterBadgeChange(activeName)
        end)
        view.badgeMenuRows[#view.badgeMenuRows + 1] = row
        previousRow = row
    end

    menu:SetHeight(math.max(24, (rowCount * 24) + 14))
end

local function COS_GetFriendAddTarget(customerName, record)
    customerName = COS_ActionTrim(customerName or "")
    local target = ""

    if record and COS_IsBNetHistoryRecord and COS_IsBNetHistoryRecord(record, nil, customerName) and COS_GetBNetGameFullName then
        target = COS_ActionTrim(COS_GetBNetGameFullName(record, nil) or "")
    end
    if target == "" and record then
        target = COS_ActionTrim(record.name or record.customerName or "")
    end
    if target == "" then
        target = customerName
    end

    if target:find("^BNet:") or target:find("#", 1, true) then
        return ""
    end
    return target
end

local function COS_RefreshFriendMigrationSoon()
    if COS_InvalidateFriendContactList then
        COS_InvalidateFriendContactList()
    end
    if COS_RequestFriendContactList then
        COS_RequestFriendContactList(true)
    end

    local function RefreshNow()
        if window and window.contactsView then
            window.contactsView.contactsRenderKey = nil
        end
        if BearMinimum_OrderScout_RefreshContactsView then
            BearMinimum_OrderScout_RefreshContactsView()
        end
        if window and window.activeCustomerName and RefreshCustomerHistoryView then
            RefreshCustomerHistoryView(window.activeCustomerName)
        end
    end

    RefreshNow()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.75, RefreshNow)
    end
end

COS_AddActiveCustomerAsFriend = function()
    if not window then
        return
    end

    local activeName = COS_ActionTrim(window.activeCustomerName or "")
    local record = COS_GetCustomerRecord and COS_GetCustomerRecord(activeName) or nil
    local target = COS_GetFriendAddTarget(record and record.name or activeName, record)
    if target == "" then
        COS_ShowChatActionFeedback("No active WoW character was available to add.", 1, 0.25, 0.2)
        return
    end
    if COS_IsFriendContactName and COS_IsFriendContactName(target) then
        COS_ShowChatActionFeedback(target .. " is already on your friends list.", 0.35, 1, 0.35)
        COS_RefreshFriendMigrationSoon()
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        COS_ShowChatActionFeedback("Add Friend is unavailable in combat.", 1, 0.25, 0.2)
        return
    end

    local ok = false
    if C_FriendList and type(C_FriendList.AddFriend) == "function" then
        ok = pcall(C_FriendList.AddFriend, target)
    elseif type(AddFriend) == "function" then
        ok = pcall(AddFriend, target)
    end

    if ok then
        COS_ShowChatActionFeedback("Add Friend requested: " .. target, 1, 0.82, 0)
        COS_RefreshFriendMigrationSoon()
    else
        COS_ShowChatActionFeedback("Could not add friend: " .. target, 1, 0.25, 0.2)
    end
end

RefreshCustomerHistoryView = function(name)
    if not window then
        return
    end

    local isSplitChatWorkspace = window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
    if window.activeWorkspace ~= "history" and not isSplitChatWorkspace then
        return
    end

    COS_EnsureCustomerHistoryView()

    local chatReadChanged = COS_MarkCustomerChatRead and COS_MarkCustomerChatRead(name)
    if chatReadChanged then
        COS_RefreshChatBadgesAfterRead()
    end

    local record = COS_GetCustomerRecord and COS_GetCustomerRecord(name) or nil
    local socialRecord = (COS_GetFriendContactRecordForCustomerRecord and COS_GetFriendContactRecordForCustomerRecord(record or name))
        or (COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(name))
        or nil
    local history = FilterHistoryForFriendRecord(GetCustomerCommunicationHistorySafe(record and record.name or name), socialRecord)
    local coloredName = socialRecord and COS_FormatFriendContactHeaderDisplayName and COS_FormatFriendContactHeaderDisplayName(socialRecord)
        or (record and COS_FormatHistoryHeaderDisplayName and COS_FormatHistoryHeaderDisplayName(record.name, record, nil))
        or (record and COS_FormatHistoryDisplayName(record.name, record, nil))
        or ("|cffffd100" .. tostring(name or "Unknown") .. "|r")
    local renderKey = GetCustomerHistoryRenderKey(record and record.name or name, history) .. "|" .. tostring(socialRecord and socialRecord.uniqueKey or "") .. "|" .. tostring(socialRecord and socialRecord.statusText or "") .. "|dn:" .. tostring(COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record or name) or "")
    local canReuseRows = window.customerHistoryView.historyRenderKey == renderKey and #historyRows > 0

    window.customerHistoryView.title:SetText(coloredName)
    local summaryText = COS_FormatChatProfileSummary and COS_FormatChatProfileSummary(record and record.name or name, record) or (record and COS_FormatCustomerStatus(record) or "No saved profile details yet.")
    local policySummary = COS_BenchListPolicyFormatSummary and COS_BenchListPolicyFormatSummary(record or name, { record = record, source = "customer_header" }) or ""
    if policySummary ~= "" then
        summaryText = summaryText ~= "" and (summaryText .. "  |cff808080•|r  " .. policySummary) or policySummary
    end
    window.customerHistoryView.summary:SetText(summaryText)
    local replyAllowed = not socialRecord or socialRecord.canWhisper == true or (record and (record.replyTransport == "bnet" or record.conversationType == "bnet"))
    if replyAllowed and COS_BenchListPolicyCanMessage then
        local policyChannelKey = (record and (record.replyTransport == "bnet" or record.conversationType == "bnet")) and "BN_WHISPER" or "WHISPER"
        replyAllowed = COS_BenchListPolicyCanMessage(record or name, { record = record, source = "customer_reply_box", channelKey = policyChannelKey }) and true or false
    end
    if window.customerHistoryView.replyBar then
        window.customerHistoryView.replyBar:SetShown(replyAllowed and true or false)
    end
    if window.customerHistoryView.replyBox then
        local replyBox = window.customerHistoryView.replyBox
        local targetName = record and record.name or name
        local previousTarget = ""
        if replyBox.GetAttribute then
            previousTarget = replyBox:GetAttribute("customerName") or ""
        end

        local currentDraft = replyBox:GetText() or ""
        local previousKey = COS_CustomerReplyDraftKey(previousTarget)
        if previousKey ~= "" and currentDraft ~= "" then
            customerReplyDrafts[previousKey] = currentDraft
        end

        if replyBox.SetAttribute then
            replyBox:SetAttribute("customerName", targetName)
        end

        local targetKey = COS_CustomerReplyDraftKey(targetName)
        local restoredDraft = targetKey ~= "" and customerReplyDrafts[targetKey] or ""
        if (replyBox:GetText() or "") ~= (restoredDraft or "") then
            replyBox.bearMinimumSuppressDraftUpdate = true
            replyBox:SetText(restoredDraft or "")
            replyBox.bearMinimumSuppressDraftUpdate = nil
        end
    end

    if window.customerHistoryView.briskReplyButton then
        local db = CBR_DB and CBR_DB() or nil
        local replies = db and db.replies or {}
        local enabled = replyAllowed and (not CBR_IsEnabled or CBR_IsEnabled()) and #replies > 0
        window.customerHistoryView.briskReplyButton:SetEnabled(enabled and true or false)
        window.customerHistoryView.briskReplyButton:SetAlpha(enabled and 1 or 0.55)
        if window.customerHistoryView.briskReplyMenu then
            window.customerHistoryView.briskReplyMenu:Hide()
        end
    end

    if window.customerHistoryView.ignoreButton then
        window.customerHistoryView.ignoreButton:Hide()
    end

    if window.customerHistoryView.addFriendButton then
        window.customerHistoryView.addFriendButton:Hide()
    end

    if window.customerHistoryView.badgeButton then
        window.customerHistoryView.badgeButton:Hide()
        if window.customerHistoryView.badgeMenu then
            window.customerHistoryView.badgeMenu:Hide()
        end
    end

    if canReuseRows then
        return
    end

    window.customerHistoryView.historyRenderKey = renderKey
    ClearHistoryRows()

    local previousRow
    local totalHistoryHeight = 0
    if #history == 0 then
        local row = CreateCardRow(window.customerHistoryView.listContent, nil, 54)
        historyRows[#historyRows + 1] = row
        local empty = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("LEFT", row, "LEFT", 12, 0)
        empty:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        empty:SetJustifyH("LEFT")
        empty:SetText("No saved communications for this customer yet.")
        totalHistoryHeight = totalHistoryHeight + 55
        previousRow = row
    else
        for _, event in ipairs(history) do
            local row = CreateCardRow(window.customerHistoryView.listContent, previousRow, 28)
            historyRows[#historyRows + 1] = row
            if row.bottomLine then
                row.bottomLine:Hide()
            end
            local prefixText, customerText, messageText = GetHistoryChatLineParts(event, record and record.name or name, record)

            local prefix = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            prefix:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
            prefix:SetJustifyH("LEFT")
            if prefix.SetJustifyV then prefix:SetJustifyV("TOP") end
            prefix:SetWordWrap(false)
            prefix:SetText(prefixText or "")
            prefix:SetWidth(math.ceil((prefix.GetStringWidth and prefix:GetStringWidth()) or 40) + 3)

            local customerNameText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            customerNameText:SetPoint("TOPLEFT", prefix, "TOPRIGHT", 0, 0)
            customerNameText:SetJustifyH("LEFT")
            if customerNameText.SetJustifyV then customerNameText:SetJustifyV("TOP") end
            customerNameText:SetWordWrap(false)
            customerNameText:SetText(customerText or "")
            customerNameText:SetWidth(math.ceil((customerNameText.GetStringWidth and customerNameText:GetStringWidth()) or 80) + 4)

            local nameOverlay = CreateHoverOverlay(row, customerNameText, customerNameText)
            if nameOverlay then
                SetHistoryNameTooltip(nameOverlay, event, record and record.name or name, record)
                nameOverlay:SetScript("OnMouseUp", function(self, button)
                    if COS_IsBearMinimumPlayerContextClick(button) and COS_OpenPlayerContextMenu then
                        COS_OpenPlayerContextMenu(self, { name = record and record.name or name, record = record, event = event, source = "chat" })
                    end
                end)
            end

            local rightInset = -12
            local eventRef = event
            local rowCustomerName = record and record.name or name
            if eventRef and TextHasCensoredMessageHyperlink(messageText) and (eventRef.type == "lead" or eventRef.type == "whisper_in") and COS_ReportContextHasLocationData({ chatLineID = eventRef.chatLineID, senderGUID = eventRef.senderGUID, bnSenderID = eventRef.bnSenderID }) then
                local reportRowButton = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                reportRowButton:SetSize(58, 18)
                reportRowButton:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -4)
                reportRowButton:SetText("Report")
                reportRowButton:SetScript("OnClick", function()
                    COS_ReportCensoredHistoryMessage(rowCustomerName, eventRef, messageText)
                end)
                reportRowButton:SetScript("OnEnter", function(self)
                    if GameTooltip then
                        GameTooltip:SetOwner(self, "ANCHOR_CURSOR_LEFT")
                        GameTooltip:SetText("Report Message")
                        GameTooltip:AddLine("Open Blizzard's report dialog if this live chat line remains available.", 1, 1, 1, true)
                        GameTooltip:Show()
                    end
                end)
                reportRowButton:SetScript("OnLeave", function()
                    if GameTooltip then GameTooltip:Hide() end
                end)
                rightInset = -76
            end

            local message = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            message:SetPoint("TOPLEFT", customerNameText, "TOPRIGHT", 0, 0)
            message:SetPoint("RIGHT", row, "RIGHT", rightInset, 0)
            message:SetJustifyH("LEFT")
            if message.SetJustifyV then message:SetJustifyV("TOP") end
            message:SetWordWrap(true)
            if message.SetNonSpaceWrap then
                message:SetNonSpaceWrap(true)
            end
            message:SetText(messageText or "")

            local messageHeight = math.ceil((message.GetStringHeight and message:GetStringHeight()) or 14)
            local rowHeight = math.max(28, messageHeight + 12)
            if TextHasCensoredMessageHyperlink(messageText) then
                message:Hide()
                CreateCensoredHistoryMessageFrame(row, customerNameText, row, messageText, rowHeight, rightInset)
            else
                CreateItemLinkOverlay(row, message, message, messageText)
            end

            row:SetHeight(rowHeight)
            totalHistoryHeight = totalHistoryHeight + rowHeight + 1

            previousRow = row
        end
    end

    window.customerHistoryView.listContent:SetHeight(math.max(360, totalHistoryHeight + 8))
    COS_ScheduleCustomerHistoryScrollToBottom()
end

BearMinimum_OrderScout_RefreshCustomerHistoryView = function(name)
    if not window then
        return
    end

    local isSplitChatWorkspace = window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
    if window.activeWorkspace ~= "history" and not isSplitChatWorkspace then
        return
    end

    if name and window.activeCustomerName and tostring(name):lower() ~= tostring(window.activeCustomerName):lower() then
        return
    end

    if (window.activeCustomerSubtab or "communications") == "crafts" then
        BearMinimum_OrderScout_RefreshCraftsView(window.activeCustomerName or name)
    else
        RefreshCustomerHistoryView(window.activeCustomerName or name)
    end
end

OpenCustomerHistory = function(name, focusMessageInput)
    if not window then
        return
    end

    if focusMessageInput == nil then
        focusMessageInput = true
    end

    if window:IsShown()
        and window.activeWorkspace == "history"
        and tostring(window.activeCustomerName or ""):lower() == tostring(name or ""):lower()
        and window.customerHistoryView
        and window.customerHistoryView:IsShown()
    then
        if focusMessageInput and COS_FocusCustomerReplyBox then
            COS_FocusCustomerReplyBox()
        end
        return
    end

    window.activeWorkspace = "history"
    window.activeCustomerName = name
    if focusMessageInput then
        window.activeCustomerSubtab = "communications"
    end
    local chatReadChanged = COS_MarkCustomerChatRead and COS_MarkCustomerChatRead(name)
    if chatReadChanged then
        COS_RefreshChatBadgesAfterRead()
    end
    COS_ApplyBlizzardWindowTemplate(window)
    COS_EnsureCustomerHistoryView()
    COS_HideWorkspaceTopTabs()
    COS_HideItemRoutingPanels()
    COS_HideCommunicationsChrome()

    if window.contactsTopTab then window.contactsTopTab:Hide() end
    if window.craftsTopTab then window.craftsTopTab:Hide() end
    if window.scroll then window.scroll:Hide() end
    if window.clearButton then window.clearButton:Hide() end
    if window.contactsView then window.contactsView:Hide() end
    if window.craftsView then window.craftsView:Hide() end

    if focusMessageInput then
        window.activeCustomerSubtab = "communications"
    else
        window.activeCustomerSubtab = window.activeCustomerSubtab or "communications"
    end
    window.customerHistoryView:SetParent(window.BearMinimumContentPane)
    window.customerHistoryView:ClearAllPoints()
    window.customerHistoryView:SetPoint("TOPLEFT", window.BearMinimumContentPane, "TOPLEFT", 0, 0)
    window.customerHistoryView:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "BOTTOMRIGHT", 0, 0)
    window.customerHistoryView:Show()
    if window.customerHistoryView.backButton then
        window.customerHistoryView.backButton:ClearAllPoints()
        window.customerHistoryView.backButton:SetSize(82, 22)
        window.customerHistoryView.backButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
        window.customerHistoryView.backButton:Show()
    end
    if window.customerHistoryView.ignoreButton then
        window.customerHistoryView.ignoreButton:Hide()
    end
    if window.customerHistoryView.addFriendButton then
        window.customerHistoryView.addFriendButton:Hide()
    end
    if window.customerHistoryView.badgeButton then
        window.customerHistoryView.badgeButton:Hide()
    end
    if window.customerHistoryView.briskReplyButton then
        window.customerHistoryView.briskReplyButton:ClearAllPoints()
        if window.customerHistoryView.backButton then
            window.customerHistoryView.briskReplyButton:SetPoint("RIGHT", window.customerHistoryView.backButton, "LEFT", -8, 0)
        else
            window.customerHistoryView.briskReplyButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
        end
    end
    if window.customerHistoryView.briskReplyMenu and window.customerHistoryView.briskReplyButton then
        window.customerHistoryView.briskReplyMenu:ClearAllPoints()
        window.customerHistoryView.briskReplyMenu:SetPoint("TOPRIGHT", window.customerHistoryView.briskReplyButton, "BOTTOMRIGHT", 0, -4)
    end
    if window.customerHistoryView.title then
        window.customerHistoryView.title:ClearAllPoints()
        window.customerHistoryView.title:SetPoint("TOPLEFT", window.customerHistoryView, "TOPLEFT", 12, -14)
        if window.customerHistoryView.briskReplyButton then
            window.customerHistoryView.title:SetPoint("RIGHT", window.customerHistoryView.briskReplyButton, "LEFT", -12, 0)
        else
            window.customerHistoryView.title:SetPoint("RIGHT", window.customerHistoryView, "RIGHT", -284, 0)
        end
    end
    if window.customerHistoryView.summary and window.customerHistoryView.title then
        window.customerHistoryView.summary:ClearAllPoints()
        window.customerHistoryView.summary:SetPoint("TOPLEFT", window.customerHistoryView.title, "BOTTOMLEFT", 0, -4)
        window.customerHistoryView.summary:SetPoint("RIGHT", window.customerHistoryView, "RIGHT", -12, 0)
    end

    if window.optionsButton and window.BearMinimumContentPane and window.topControlRow then
        window.optionsButton:ClearAllPoints()
        window.optionsButton:SetPoint("RIGHT", window.BearMinimumContentPane, "RIGHT", -18, 0)
        window.optionsButton:SetPoint("CENTER", window.topControlRow, "CENTER", 0, 0)
        window.optionsButton:SetFrameStrata(window:GetFrameStrata())
        window.optionsButton:SetFrameLevel((window:GetFrameLevel() or 1) + 120)
        window.optionsButton:Hide()
    end

    COS_PositionBottomTabs()
    COS_ShowCustomerTopTabs()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if window and window.activeWorkspace == "history" then
                COS_HideCommunicationsChrome()
                COS_ShowCustomerTopTabs()
            end
        end)
    end
    COS_EnsureWindowCloseButton(window, "BearMinimumOrderScoutLeadsWindowBearMinimumCloseButton", function()
        COS_HideBearMinimumWindow(window)
    end)
    COS_SetBearMinimumPortrait(window)
    if (window.activeCustomerSubtab or "communications") == "crafts" then
        if window.customerHistoryView then
            if window.customerHistoryView.replyBar then window.customerHistoryView.replyBar:Hide() end
            window.customerHistoryView:Hide()
        end
        COS_EnsureCraftsView()
        window.craftsView:SetParent(window.BearMinimumContentPane)
        window.craftsView:ClearAllPoints()
        window.craftsView:SetPoint("TOPLEFT", window.BearMinimumContentPane, "TOPLEFT", 0, 0)
        window.craftsView:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "BOTTOMRIGHT", 0, 0)
        window.craftsView:Show()
        BearMinimum_OrderScout_RefreshCraftsView(name)
    else
        if window.craftsView then window.craftsView:Hide() end
        if window.customerHistoryView and window.customerHistoryView.replyBar then window.customerHistoryView.replyBar:Show() end
        RefreshCustomerHistoryView(name)
        if focusMessageInput and COS_FocusCustomerReplyBoxSoon then
            COS_FocusCustomerReplyBoxSoon()
        end
    end
end

function BearMinimum_OrderScout_OpenCustomerHistory(name, focusMessageInput)
    CreateWindow()
    if not window then
        return
    end
    if focusMessageInput == nil then
        focusMessageInput = true
    end
    COS_ShowBearMinimumWindow(window)
    OpenCustomerHistory(name, focusMessageInput)
end

function BearMinimum_OrderScout_IsCustomerHistoryOpen(name)
    if not window or not window:IsShown() then
        return false
    end

    local activeWorkspace = window.activeWorkspace or ""
    local isSplitChatWorkspace = activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
    if activeWorkspace ~= "history" and not isSplitChatWorkspace then
        return false
    end

    local activeName = tostring(window.activeCustomerName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local targetName = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    return activeName ~= "" and targetName ~= "" and activeName:lower() == targetName:lower()
end

function BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper(name)
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then
        return
    end
    if COS_EnsureCustomerRecord then
        local record = COS_EnsureCustomerRecord(name, { openedFromChatLink = true })
        if record and record.name and record.name ~= "" then
            name = record.name
        end
    end
    CreateWindow()
    if not window then return end
    window.activeCustomerName = name
    window.activeCustomerSubtab = "communications"
    COS_ShowBearMinimumWindow(window)
    COS_ShowChatWorkspace()
    if COS_FocusCustomerReplyBoxSoon then
        COS_FocusCustomerReplyBoxSoon()
    end
end

local function SetCustomerReplyDraft(name, message, focusReplyBox)
    name = Trim(name)
    message = tostring(message or "")
    if name == "" then
        return false
    end

    local key = COS_CustomerReplyDraftKey(name)
    if key ~= "" then
        customerReplyDrafts[key] = message
    end

    local function ApplyDraftNow()
        if not window then
            return
        end
        local isSplitChatWorkspace = window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
        if (window.activeWorkspace or "") ~= "history" and not isSplitChatWorkspace then
            return
        end
        local activeName = Trim(window.activeCustomerName or "")
        if activeName ~= "" and activeName:lower() ~= name:lower() then
            return
        end
        local replyBox = window.customerHistoryView and window.customerHistoryView.replyBox or nil
        if not replyBox then
            return
        end
        replyBox.bearMinimumSuppressDraftUpdate = true
        replyBox:SetText(message)
        replyBox.bearMinimumSuppressDraftUpdate = nil
        if replyBox.SetCursorPosition then
            replyBox:SetCursorPosition(#message)
        end
        if focusReplyBox and COS_FocusCustomerReplyBox then
            COS_FocusCustomerReplyBox()
        elseif focusReplyBox then
            replyBox:SetFocus()
        end
    end

    ApplyDraftNow()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, ApplyDraftNow)
    end
    return true
end

function BearMinimum_OrderScout_OpenCustomerHistoryWithDraft(name, message)
    CreateWindow()
    if not window then return false end
    window.activeCustomerName = name
    window.activeCustomerSubtab = "communications"
    COS_ShowBearMinimumWindow(window)
    COS_ShowChatWorkspace()
    return SetCustomerReplyDraft(name, message, true)
end


local function COS_ChatTrim(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function COS_IsChatWorkspaceOpen()
    return window
        and window:IsShown()
        and window.activeWorkspace == "communications"
        and (window.activeCommunicationSubtab or "chat") == "chat"
end

local function COS_GetNewestConversationName()
    local conversations = COS_GetCustomerConversationList and COS_GetCustomerConversationList() or {}
    for _, record in ipairs(conversations or {}) do
        local name = type(record) == "table" and COS_ChatTrim(record.name) or ""
        local hidden = false
        if name ~= "" and COS_BenchListPolicyHidesFromOrderScout then
            hidden = COS_BenchListPolicyHidesFromOrderScout(record, { record = record, source = "default_chat" }) and true or false
        end
        if name ~= "" and not hidden then
            return name
        end
    end
    return ""
end

local function COS_GetNewestUnreadConversationName()
    local conversations = COS_GetCustomerConversationList and COS_GetCustomerConversationList() or {}
    for _, record in ipairs(conversations or {}) do
        local name = type(record) == "table" and COS_ChatTrim(record.name) or ""
        local unreadCount = type(record) == "table" and (tonumber(record.unreadWhisperCount) or 0) or 0
        local hidden = false
        if name ~= "" and COS_BenchListPolicyHidesFromOrderScout then
            hidden = COS_BenchListPolicyHidesFromOrderScout(record, { record = record, source = "unread_chat_target" }) and true or false
        end
        if name ~= "" and unreadCount > 0 and not hidden then
            return name
        end
    end
    return ""
end

function BearMinimum_OrderScout_GetUnreadChatTargetName()
    return COS_GetNewestUnreadConversationName()
end

local function COS_GetFirstFriendContactName()
    local friends = COS_GetFriendContactList and COS_GetFriendContactList() or {}
    local first = friends and friends[1]
    return type(first) == "table" and COS_ChatTrim(first.name) or ""
end

local function COS_IsActiveNameInFriendList(activeName)
    activeName = COS_ChatTrim(activeName or "")
    if activeName == "" then
        return false
    end
    if COS_IsFriendContactName then
        return COS_IsFriendContactName(activeName) and true or false
    end
    return COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(activeName) ~= nil or false
end

local function COS_SelectDefaultChatCustomer(preferNewest)
    if window and window.activeChatListMode == "friends" then
        local activeName = COS_ChatTrim(window.activeCustomerName or "")
        if COS_IsActiveNameInFriendList(activeName) then
            return activeName
        end

        local firstFriend = COS_GetFirstFriendContactName()
        window.activeCustomerName = firstFriend ~= "" and firstFriend or nil
        return firstFriend
    end

    if preferNewest then
        local newestName = COS_GetNewestConversationName()
        if newestName ~= "" then
            window.activeCustomerName = newestName
            return newestName
        end
    end

    local activeName = COS_ChatTrim(window and window.activeCustomerName or "")
    if activeName ~= "" then
        return activeName
    end

    local newestName = COS_GetNewestConversationName()
    if newestName ~= "" then
        window.activeCustomerName = newestName
        return newestName
    end

    window.activeCustomerName = nil
    return ""
end

local CHAT_WORKSPACE_REFRESH_DELAY_SECONDS = 0.03
local CHAT_HISTORY_REFRESH_DELAY_SECONDS = 0.05

local scheduledChatWorkspaceRefreshToken = 0
local scheduledCustomerHistoryRefreshToken = 0

local function COS_ScheduleCustomerHistoryRefresh(name)
    name = COS_ChatTrim(name)
    if name == "" then
        return
    end

    scheduledCustomerHistoryRefreshToken = scheduledCustomerHistoryRefreshToken + 1
    local token = scheduledCustomerHistoryRefreshToken

    local function RefreshNow()
        if token ~= scheduledCustomerHistoryRefreshToken then
            return
        end
        if not COS_IsChatWorkspaceOpen() then
            return
        end
        if COS_ChatTrim(window and window.activeCustomerName or "") ~= name then
            return
        end

        RefreshCustomerHistoryView(name)
        if window and window.customerHistoryView and window.customerHistoryView.replyBar then
            window.customerHistoryView.replyBar:Show()
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(CHAT_HISTORY_REFRESH_DELAY_SECONDS, RefreshNow)
    else
        RefreshNow()
    end
end

COS_SetEmptyChatWorkspacePlaceholder = function()
    ClearHistoryRows()
    if window.customerHistoryView then
        if window.customerHistoryView.title then window.customerHistoryView.title:SetText("Chat") end
        if window.customerHistoryView.summary then window.customerHistoryView.summary:SetText("Select a conversation from the left, or click a player name in Blizzard chat.") end
        if window.customerHistoryView.listContent then window.customerHistoryView.listContent:SetHeight(360) end
        if window.customerHistoryView.replyBar then window.customerHistoryView.replyBar:Hide() end
        if window.customerHistoryView.ignoreButton then window.customerHistoryView.ignoreButton:SetEnabled(false) end
        if window.customerHistoryView.addFriendButton then window.customerHistoryView.addFriendButton:SetText("Add Friend"); window.customerHistoryView.addFriendButton:SetEnabled(false); window.customerHistoryView.addFriendButton:SetAlpha(0.55) end
        if window.customerHistoryView.badgeButton then window.customerHistoryView.badgeButton:SetEnabled(false); window.customerHistoryView.badgeButton:SetAlpha(0.55) end
        if window.customerHistoryView.briskReplyButton then window.customerHistoryView.briskReplyButton:SetEnabled(false); window.customerHistoryView.briskReplyButton:SetAlpha(0.55) end
    end
end

local function COS_ApplyChatListModeState(mode)
    if not window then
        return "chats"
    end

    local nextMode = "chats"
    if mode == "friends" then
        nextMode = "friends"
    elseif mode == "benchList" then
        nextMode = "benchList"
    end
    window.activeChatListMode = nextMode
    contactsSearchText = ""
    if window.contactsView then
        if window.contactsView.searchBox then
            if window.contactsView.searchBox:GetText() ~= "" then
                window.contactsView.searchBox:SetText("")
            end
            window.contactsView.searchBox:ClearFocus()
        end
    end

    if nextMode == "friends" then
        window.activeCustomerName = COS_GetFirstFriendContactName()
    elseif nextMode == "benchList" then
        window.activeCustomerName = COS_BenchListGetFirstName and COS_BenchListGetFirstName() or ""
    else
        window.activeCustomerName = COS_GetNewestConversationName()
    end
    if window.activeCustomerName == "" then
        window.activeCustomerName = nil
    end

    return nextMode
end

COS_SetChatListMode = function(mode)
    if not window then
        return
    end

    if mode == "friends" and COS_RequestFriendContactList then
        COS_RequestFriendContactList(false)
    end
    local nextMode = COS_ApplyChatListModeState(mode)

    BearMinimum_OrderScout_RefreshContactsView()
    if window.activeCustomerName and window.activeCustomerName ~= "" then
        RefreshCustomerHistoryView(window.activeCustomerName)
    elseif COS_SetEmptyChatWorkspacePlaceholder then
        COS_SetEmptyChatWorkspacePlaceholder()
    end

    if nextMode == "friends" and COS_ScheduleFriendsModeRosterRefresh then
        COS_ScheduleFriendsModeRosterRefresh(0.20)
    end
end

local function COS_RefreshChatWorkspaceContent(preferNewest)
    if not COS_IsChatWorkspaceOpen() then
        return
    end

    local activeName = COS_SelectDefaultChatCustomer(preferNewest)
    BearMinimum_OrderScout_RefreshContactsView()
    if activeName ~= "" then
        COS_ScheduleCustomerHistoryRefresh(activeName)
    else
        COS_SetEmptyChatWorkspacePlaceholder()
    end
end

local function COS_ScheduleChatWorkspaceContentRefresh(preferNewest)
    if not window then
        return
    end

    scheduledChatWorkspaceRefreshToken = scheduledChatWorkspaceRefreshToken + 1
    local token = scheduledChatWorkspaceRefreshToken
    if C_Timer and C_Timer.After then
        C_Timer.After(CHAT_WORKSPACE_REFRESH_DELAY_SECONDS, function()
            if token == scheduledChatWorkspaceRefreshToken then
                COS_RefreshChatWorkspaceContent(preferNewest)
            end
        end)
    else
        COS_RefreshChatWorkspaceContent(preferNewest)
    end
end

COS_ShowChatWorkspace = function(customerName, preferNewest)
    if not window then
        return
    end

    customerName = COS_ChatTrim(customerName or "")
    if customerName ~= "" then
        window.activeChatListMode = "chats"
        window.activeCustomerName = customerName
    elseif preferNewest then
        local newestName = COS_GetNewestConversationName()
        window.activeCustomerName = newestName ~= "" and newestName or nil
        if newestName ~= "" and COS_IsActiveNameInFriendList(newestName) then
            window.activeChatListMode = "friends"
        else
            window.activeChatListMode = "chats"
        end
    end
    window.activeChatListMode = window.activeChatListMode or "chats"

    if COS_IsChatWorkspaceOpen() and window.contactsView and window.customerHistoryView then
        COS_ScheduleChatWorkspaceContentRefresh(preferNewest)
        return
    end

    window.activeWorkspace = "communications"
    window.activeCommunicationSubtab = "chat"
    window.activeHistorySubtab = "conversations"
    window.activeCustomerSubtab = "communications"

    COS_ApplyBlizzardWindowTemplate(window)
    COS_HideWorkspaceTopTabs()
    COS_HideItemRoutingPanels()
    COS_HideCommunicationsOptionViews()
    COS_ShowCommunicationsTopTabs()

    if window.scroll then window.scroll:Hide() end
    if window.clearButton then window.clearButton:Hide() end
    if window.craftsView then window.craftsView:Hide() end

    COS_EnsureContactsView()
    COS_EnsureCustomerHistoryView()

    if window.contactsView and window.BearMinimumContentPane then
        window.contactsView:SetParent(window.BearMinimumContentPane)
        window.contactsView:ClearAllPoints()
        window.contactsView:SetPoint("TOPLEFT", window.BearMinimumContentPane, "TOPLEFT", 0, 0)
        window.contactsView:SetPoint("BOTTOMLEFT", window.BearMinimumContentPane, "BOTTOMLEFT", 0, 0)
        window.contactsView:SetWidth(252)
        window.contactsView:Show()
        if COS_EnsureInsetPanel then
            COS_EnsureInsetPanel(window.contactsView, "BearMinimumChatListInset", 0, 0, 0, 0)
        end
        if window.contactsView.title then
            window.contactsView.title:SetText("")
        end
        if window.contactsView.chatsModeTab then
            window.contactsView.chatsModeTab:Hide()
        end
        if window.contactsView.friendsModeTab then
            window.contactsView.friendsModeTab:Hide()
        end
        if window.contactsView.benchListModeTab then
            window.contactsView.benchListModeTab:Hide()
        end
        if window.contactsView.socialStatusFrame then
            window.contactsView.socialStatusFrame:ClearAllPoints()
            window.contactsView.socialStatusFrame:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 10, -10)
            window.contactsView.socialStatusFrame:Show()
            if COS_RequestSocialStatusRefresh then
                COS_RequestSocialStatusRefresh()
            elseif COS_RefreshSocialStatusControls then
                COS_RefreshSocialStatusControls()
            end
        end
        if window.contactsView.searchBox then
            window.contactsView.searchBox:ClearAllPoints()
            window.contactsView.searchBox:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 10, -66)
            window.contactsView.searchBox:SetWidth(212)
        end
        if window.contactsView.scroll then
            window.contactsView.scroll:ClearAllPoints()
            window.contactsView.scroll:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 0, -94)
            window.contactsView.scroll:SetPoint("BOTTOMRIGHT", window.contactsView, "BOTTOMRIGHT", 0, 0)
            window.contactsView.scroll.BearMinimumStableScrollWidth = 1
            window.contactsView.scroll.BearMinimumStableScrollMinWidth = 230
        end
        if window.contactsView.listContent then
            window.contactsView.listContent:SetWidth(230)
        end
        if window.contactsView.scroll then
            COS_UpdateStableScrollChildWidth(window.contactsView.scroll)
        end
        if COS_EnsureChatSplitDivider then
            COS_EnsureChatSplitDivider(window.BearMinimumContentPane, window.contactsView)
        end
    end

    if window.customerHistoryView and window.BearMinimumContentPane then
        window.customerHistoryView:SetParent(window.BearMinimumContentPane)
        window.customerHistoryView:ClearAllPoints()
        if window.contactsView then
            window.customerHistoryView:SetPoint("TOPLEFT", window.contactsView, "TOPRIGHT", 8, 0)
        else
            window.customerHistoryView:SetPoint("TOPLEFT", window.BearMinimumContentPane, "TOPLEFT", 260, 0)
        end
        window.customerHistoryView:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "BOTTOMRIGHT", 0, 0)
        window.customerHistoryView:Show()
        if COS_EnsureInsetPanel then
            COS_EnsureInsetPanel(window.customerHistoryView, "BearMinimumChatDetailInset", 0, 0, 0, 0)
        end
        if window.customerHistoryView.backButton then
            window.customerHistoryView.backButton:Hide()
        end
        if window.customerHistoryView.briskReplyButton then
            window.customerHistoryView.briskReplyButton:ClearAllPoints()
            window.customerHistoryView.briskReplyButton:SetSize(112, 22)
            if window.BearMinimumContentPane then
                window.customerHistoryView.briskReplyButton:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "TOPRIGHT", -12, 3)
            else
                window.customerHistoryView.briskReplyButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
            end
        end
        if window.customerHistoryView.ignoreButton then
            window.customerHistoryView.ignoreButton:ClearAllPoints()
            window.customerHistoryView.ignoreButton:SetSize(74, 22)
            if window.customerHistoryView.briskReplyButton then
                window.customerHistoryView.ignoreButton:SetPoint("RIGHT", window.customerHistoryView.briskReplyButton, "LEFT", -8, 0)
            elseif window.BearMinimumContentPane then
                window.customerHistoryView.ignoreButton:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "TOPRIGHT", -12, 3)
            else
                window.customerHistoryView.ignoreButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
            end
        end
        if window.customerHistoryView.addFriendButton then
            window.customerHistoryView.addFriendButton:ClearAllPoints()
            window.customerHistoryView.addFriendButton:SetSize(86, 22)
            if window.customerHistoryView.ignoreButton then
                window.customerHistoryView.addFriendButton:SetPoint("RIGHT", window.customerHistoryView.ignoreButton, "LEFT", -8, 0)
            elseif window.customerHistoryView.briskReplyButton then
                window.customerHistoryView.addFriendButton:SetPoint("RIGHT", window.customerHistoryView.briskReplyButton, "LEFT", -8, 0)
            elseif window.BearMinimumContentPane then
                window.customerHistoryView.addFriendButton:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "TOPRIGHT", -12, 3)
            else
                window.customerHistoryView.addFriendButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
            end
        end
        if window.customerHistoryView.badgeButton then
            window.customerHistoryView.badgeButton:ClearAllPoints()
            window.customerHistoryView.badgeButton:SetSize(74, 22)
            if window.customerHistoryView.addFriendButton then
                window.customerHistoryView.badgeButton:SetPoint("RIGHT", window.customerHistoryView.addFriendButton, "LEFT", -8, 0)
            elseif window.customerHistoryView.ignoreButton then
                window.customerHistoryView.badgeButton:SetPoint("RIGHT", window.customerHistoryView.ignoreButton, "LEFT", -8, 0)
            elseif window.customerHistoryView.briskReplyButton then
                window.customerHistoryView.badgeButton:SetPoint("RIGHT", window.customerHistoryView.briskReplyButton, "LEFT", -8, 0)
            elseif window.BearMinimumContentPane then
                window.customerHistoryView.badgeButton:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "TOPRIGHT", -12, 3)
            else
                window.customerHistoryView.badgeButton:SetPoint("TOPRIGHT", window.customerHistoryView, "TOPRIGHT", -12, -10)
            end
        end
        if window.customerHistoryView.briskReplyMenu and window.customerHistoryView.briskReplyButton then
            window.customerHistoryView.briskReplyMenu:ClearAllPoints()
            window.customerHistoryView.briskReplyMenu:SetPoint("TOPRIGHT", window.customerHistoryView.briskReplyButton, "BOTTOMRIGHT", 0, -2)
        end
        if window.customerHistoryView.badgeMenu and window.customerHistoryView.badgeButton then
            window.customerHistoryView.badgeMenu:ClearAllPoints()
            window.customerHistoryView.badgeMenu:SetPoint("TOPRIGHT", window.customerHistoryView.badgeButton, "BOTTOMRIGHT", 0, -2)
        end
        if window.customerHistoryView.title then
            window.customerHistoryView.title:ClearAllPoints()
            window.customerHistoryView.title:SetPoint("TOPLEFT", window.customerHistoryView, "TOPLEFT", 12, -14)
            if window.customerHistoryView.briskReplyButton then
                window.customerHistoryView.title:SetPoint("RIGHT", window.customerHistoryView.briskReplyButton, "LEFT", -12, 0)
            else
                window.customerHistoryView.title:SetPoint("RIGHT", window.customerHistoryView, "RIGHT", -12, 0)
            end
        end
        if window.customerHistoryView.summary and window.customerHistoryView.title then
            window.customerHistoryView.summary:ClearAllPoints()
            window.customerHistoryView.summary:SetPoint("TOPLEFT", window.customerHistoryView.title, "BOTTOMLEFT", 0, -4)
            window.customerHistoryView.summary:SetPoint("RIGHT", window.customerHistoryView, "RIGHT", -12, 0)
            window.customerHistoryView.summary:SetJustifyH("LEFT")
        end
        if window.customerHistoryView.scroll then
            window.customerHistoryView.scroll.BearMinimumStableScrollWidth = 1
            window.customerHistoryView.scroll.BearMinimumStableScrollMinWidth = 460
            COS_UpdateStableScrollChildWidth(window.customerHistoryView.scroll)
        end
    end

    COS_ScheduleChatWorkspaceContentRefresh(preferNewest)

    COS_PositionBottomTabs()
    COS_EnsureWindowCloseButton(window, "BearMinimumOrderScoutLeadsWindowBearMinimumCloseButton", function()
        COS_HideBearMinimumWindow(window)
    end)
    COS_SetBearMinimumPortrait(window)
end

function BearMinimum_OrderScout_RefreshOpenChatWorkspace(customerName)
    if not window or not window:IsShown() then
        return false
    end

    local activeWorkspace = window.activeWorkspace or ""
    local isSplitChatWorkspace = activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat"
    local isCustomerHistory = activeWorkspace == "history"
    if not isSplitChatWorkspace and not isCustomerHistory then
        return false
    end

    local targetName = COS_ChatTrim(customerName or "")
    if isSplitChatWorkspace then
        if targetName ~= "" then
            window.activeCustomerName = targetName
        end
        COS_ScheduleChatWorkspaceContentRefresh(false)
        if BearMinimum_OrderScout_RefreshChatBadges then
            BearMinimum_OrderScout_RefreshChatBadges()
        end
        return true
    end

    local activeName = COS_ChatTrim(window.activeCustomerName or "")
    if activeName ~= "" then
        RefreshCustomerHistoryView(activeName)
    elseif targetName ~= "" then
        window.activeCustomerName = targetName
        RefreshCustomerHistoryView(targetName)
    end

    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    return true
end

COS_ShowCommunicationsWorkspace = COS_ShowChatWorkspace

COS_ShowContactsWorkspace = function()
    if COS_ShowChatWorkspace then
        COS_ShowChatWorkspace()
    end
end





local Trim = BM_Trim



local function GetSortedCrafts(crafts)
    local sorted = {}
    for _, craft in ipairs(crafts or {}) do
        table.insert(sorted, craft)
    end

    table.sort(sorted, function(a, b)
        local av = GetCraftSortValue(a, craftSortKey)
        local bv = GetCraftSortValue(b, craftSortKey)
        if av == bv then
            return (tonumber(a and a.timestamp) or 0) > (tonumber(b and b.timestamp) or 0)
        end
        if craftSortAscending then
            return av < bv
        end
        return av > bv
    end)

    return sorted
end

local function CreateCraftTableRow(parent, previousRow, craft)
    local row = CreateCardRow(parent, previousRow, 34)

    local crafter = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    crafter:SetPoint("LEFT", row, "LEFT", 10, 0)
    crafter:SetWidth(110)
    crafter:SetJustifyH("LEFT")
    crafter:SetWordWrap(false)
    crafter:SetText(FormatCraftPlayerName(craft and craft.crafter, craft and craft.crafterClass))

    local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    name:SetPoint("LEFT", crafter, "RIGHT", 10, 0)
    name:SetWidth(130)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    name:SetText(FormatCraftPlayerName(GetCraftCustomerName(craft), craft and craft.customerClass))

    local item = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    item:SetPoint("LEFT", name, "RIGHT", 10, 0)
    item:SetWidth(220)
    item:SetJustifyH("LEFT")
    item:SetWordWrap(false)
    local craftItemText = FormatCraftValue(GetCraftItemDisplayText(craft))
    item:SetText(craftItemText)
    CreateItemLinkOverlay(row, item, item, craftItemText)

    local craftedAt = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    craftedAt:SetPoint("LEFT", item, "RIGHT", 10, 0)
    craftedAt:SetWidth(130)
    craftedAt:SetJustifyH("LEFT")
    craftedAt:SetWordWrap(false)
    craftedAt:SetText(FormatCraftValue(craft and COS_FormatTime(craft.timestamp)))

    local commission = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    commission:SetPoint("LEFT", craftedAt, "RIGHT", 10, 0)
    commission:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    commission:SetJustifyH("LEFT")
    commission:SetWordWrap(false)
    commission:SetText(COS_FormatCraftCommissionValue and COS_FormatCraftCommissionValue(craft and craft.commission) or FormatCraftValue(craft and craft.commission))

    return row
end


local function SetCraftsScrollHeaderMode(view, showHeader)
    if not view or not view.scroll then
        return
    end

    view.scroll:ClearAllPoints()
    if showHeader and view.header then
        view.header:Show()
        view.scroll:SetPoint("TOPLEFT", view.header, "BOTTOMLEFT", 0, -1)
    else
        if view.header then
            view.header:Hide()
        end
        -- Summary mode uses its own table header as the first row.
        view.scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -12)
    end
    view.scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -18, 8)
end


local function BuildContactsRenderKey(records, subtab, query)
    local parts = {
        tostring(subtab or ""),
        tostring(query or ""),
        tostring(window and window.activeWorkspace or ""),
        tostring(window and window.activeCommunicationSubtab or ""),
        tostring(#(records or {})),
        tostring(COS_GetBenchListRevision and COS_GetBenchListRevision() or ""),
    }

    if subtab == "benchList" then
        parts[#parts + 1] = tostring(COS_GetBenchListRevision and COS_GetBenchListRevision() or "")
    elseif subtab == "friends" then
        parts[#parts + 1] = tostring(COS_GetFriendContactListRevision and COS_GetFriendContactListRevision() or "")
        parts[#parts + 1] = tostring(COS_GetContactBadgesRevision and COS_GetContactBadgesRevision() or "")
        parts[#parts + 1] = tostring(COS_GetContactDisplayNameRevision and COS_GetContactDisplayNameRevision() or "")
        parts[#parts + 1] = tostring(COS_GetSocialFriendRequestRevision and COS_GetSocialFriendRequestRevision() or "")
        parts[#parts + 1] = tostring(COS_GetSocialFriendRequestCount and COS_GetSocialFriendRequestCount() or 0)
        parts[#parts + 1] = tostring(COS_GetSocialQuickJoinRevision and COS_GetSocialQuickJoinRevision() or "")
        parts[#parts + 1] = tostring(COS_GetFriendGroupCollapseRevision and COS_GetFriendGroupCollapseRevision() or "")
    end

    for _, record in ipairs(records or {}) do
        if type(record) == "table" then
            local fields = {
                tostring(record.name or ""),
                tostring(tonumber(record.unreadWhisperCount) or 0),
                tostring(tonumber(record.lastCommunicationTime) or 0),
                tostring(tonumber(record.lastIncomingWhisperTime) or 0),
                tostring(tonumber(record.lastOutgoingWhisperTime) or 0),
                tostring(tonumber(record.lastContactTime) or 0),
                tostring(tonumber(record.historyRevision) or tonumber(record.nextHistoryOrder) or 0),
                tostring(record.lastMessage or ""),
                tostring(COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record) or ""),
            }
            if subtab == "friends" then
                fields[#fields + 1] = tostring(record.uniqueKey or "")
                fields[#fields + 1] = tostring(record.statusText or "")
                fields[#fields + 1] = tostring(record.displayName or "")
                fields[#fields + 1] = tostring(record.activeToon or "")
                fields[#fields + 1] = tostring(record.online or "")
                fields[#fields + 1] = tostring(record.blizzardNote or "")
                fields[#fields + 1] = tostring(record.friendActivityText or record.area or "")
                fields[#fields + 1] = tostring(record.mythicPlusScore or "")
                fields[#fields + 1] = tostring(record.joinable or "")
                fields[#fields + 1] = tostring(record.joinActivityText or "")
                fields[#fields + 1] = COS_GetFriendContactGroupLabel and COS_GetFriendContactGroupLabel(record) or ""
                fields[#fields + 1] = COS_GetContactBadgeList and table.concat(COS_GetContactBadgeList(record), ",") or ""
            elseif subtab == "benchList" then
                fields[#fields + 1] = tostring(record.uniqueKey or "")
                fields[#fields + 1] = tostring(record.benchSection or "")
                fields[#fields + 1] = tostring(record.benchSectionLabel or "")
                fields[#fields + 1] = tostring(record.addedText or "")
                fields[#fields + 1] = tostring(record.durationText or "")
                fields[#fields + 1] = tostring(record.expiresText or "")
                fields[#fields + 1] = tostring(record.reason or "")
            end
            parts[#parts + 1] = table.concat(fields, "~")
        end
    end

    return table.concat(parts, "|")
end

local function BuildContactsStateKey(subtab, query)
    local parts = {
        tostring(subtab or ""),
        tostring(query or ""),
        tostring(window and window.activeWorkspace or ""),
        tostring(window and window.activeCommunicationSubtab or ""),
        tostring(COS_GetCustomerListRevision and COS_GetCustomerListRevision() or 0),
        tostring(COS_GetBenchListRevision and COS_GetBenchListRevision() or 0),
    }

    if subtab == "friends" or subtab == "conversations" then
        parts[#parts + 1] = tostring(COS_GetFriendContactListRevision and COS_GetFriendContactListRevision() or 0)
    end
    if subtab == "friends" then
        parts[#parts + 1] = tostring(COS_GetContactBadgesRevision and COS_GetContactBadgesRevision() or 0)
        parts[#parts + 1] = tostring(COS_GetContactDisplayNameRevision and COS_GetContactDisplayNameRevision() or 0)
        parts[#parts + 1] = tostring(COS_GetSocialFriendRequestRevision and COS_GetSocialFriendRequestRevision() or 0)
        parts[#parts + 1] = tostring(COS_GetSocialQuickJoinRevision and COS_GetSocialQuickJoinRevision() or 0)
        parts[#parts + 1] = tostring(COS_GetFriendGroupCollapseRevision and COS_GetFriendGroupCollapseRevision() or 0)
    end

    return table.concat(parts, "|")
end

local function COS_UpdateChatModeTabs(subtab)
    if not window or not window.contactsView then
        return
    end
    local chatsSelected = subtab ~= "friends" and subtab ~= "benchList"
    local friendsSelected = subtab == "friends"
    local benchSelected = subtab == "benchList"
    if window.chatTopTab then
        COS_StyleMainNavTab(window.chatTopTab, chatsSelected)
    end
    if window.friendsTopTab then
        COS_StyleMainNavTab(window.friendsTopTab, friendsSelected)
    end
    if window.benchListTopTab then
        COS_StyleMainNavTab(window.benchListTopTab, benchSelected)
    end
    if window.contactsView.chatsModeTab then
        COS_StyleMainNavTab(window.contactsView.chatsModeTab, chatsSelected)
    end
    if window.contactsView.friendsModeTab then
        COS_StyleMainNavTab(window.contactsView.friendsModeTab, friendsSelected)
    end
    if window.contactsView.benchListModeTab then
        COS_StyleMainNavTab(window.contactsView.benchListModeTab, benchSelected)
    end
end

local function COS_GetConversationRecordsForChatList()
    local source = COS_GetCustomerConversationList and COS_GetCustomerConversationList() or {}
    local records = {}
    for _, record in ipairs(source or {}) do
        local name = record and record.name or ""
        local isFriend = (COS_IsCustomerRecordFriend and COS_IsCustomerRecordFriend(record))
            or (COS_IsFriendContactName and COS_IsFriendContactName(name))
        local hiddenByBenchList = false
        if COS_BenchListPolicyHidesFromOrderScout then
            hiddenByBenchList = COS_BenchListPolicyHidesFromOrderScout(record or name, { record = record, source = "conversation_list" }) and true or false
        end
        if not isFriend and not hiddenByBenchList then
            records[#records + 1] = record
        end
    end
    return records
end


local function FriendRequestMatchesSearch(request, query)
    query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then
        return true
    end
    local haystack = table.concat({
        tostring(request and request.displayName or ""),
        tostring(request and request.message or ""),
    }, " "):lower()
    return haystack:find(query, 1, true) ~= nil
end

local function CreateBenchListText(parent, label, width, previous, rightAnchor, fontObject)
    local text = parent:CreateFontString(nil, "ARTWORK", fontObject or "GameFontDisableSmall")
    if previous then
        text:SetPoint("LEFT", previous, "RIGHT", 10, 0)
    else
        text:SetPoint("LEFT", parent, "LEFT", 12, 0)
    end
    if width and width > 0 then
        text:SetWidth(width)
    elseif rightAnchor then
        text:SetPoint("RIGHT", rightAnchor, "RIGHT", -12, 0)
    else
        text:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
    end
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetText(label or "")
    return text
end

local function CreateBenchListHeaderRow(parent, previousRow)
    local row = CreateCardRow(parent, previousRow, 24)
    contactRows[#contactRows + 1] = row
    if row.background then
        COS_SetNativeTableListTexture(row.background, 0.52)
    end
    local name = CreateBenchListText(row, "Name", 160)
    local section = CreateBenchListText(row, "Status", 130, name)
    local added = CreateBenchListText(row, "Added", 92, section)
    local duration = CreateBenchListText(row, "Duration", 92, added)
    local expires = CreateBenchListText(row, "Expires", 92, duration)
    CreateBenchListText(row, "Reason", 0, expires, row)
    return row
end

local function CreateBenchListSectionRow(parent, previousRow, label)
    local row = CreateCardRow(parent, previousRow, 24)
    contactRows[#contactRows + 1] = row
    if row.background then
        COS_SetNativeTableListTexture(row.background, 0.64)
    end
    local text = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    text:SetPoint("LEFT", row, "LEFT", 12, 0)
    text:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    text:SetJustifyH("LEFT")
    text:SetText("|cffffd100" .. tostring(label or "BenchList") .. "|r")
    return row
end

local function CreateBenchListTableRow(parent, previousRow, record)
    local row = CreateCardRow(parent, previousRow, 36)
    contactRows[#contactRows + 1] = row
    row:EnableMouse(true)
    if row.background then
        COS_SetSocialRowVisual(row, nil)
    end
    row:SetScript("OnEnter", function(self)
        if self.background then
            if COS_SetSocialRowVisual then COS_SetSocialRowVisual(self, "hover") else COS_SetNativeTableListTexture(self.background, 0.98) end
        end
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR_LEFT")
            GameTooltip:SetText(tostring(record and record.name or "BenchList"))
            local statusText = tostring(record and record.statusText or "BenchList")
            if statusText ~= "" then GameTooltip:AddLine(statusText, 1, 0.82, 0, true) end
            local durationText = tostring(record and record.durationText or "Indefinite")
            local expiresText = tostring(record and record.expiresText or "Never")
            GameTooltip:AddLine("Duration: " .. durationText .. " • Expires: " .. expiresText, 0.75, 0.75, 0.75, true)
            local reason = tostring(record and record.reason or "")
            if reason ~= "" then GameTooltip:AddLine("Reason: " .. reason, 0.75, 0.75, 0.75, true) end
            GameTooltip:AddLine(COS_PlayerContextMenuSentence(), 0.75, 0.75, 0.75, true)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip then GameTooltip:Hide() end
        if self.background then
            if COS_SetSocialRowVisual then COS_SetSocialRowVisual(self, nil) else COS_SetNativeTableListTexture(self.background, 0.72) end
        end
    end)
    row:SetScript("OnMouseUp", function(self, button)
        if COS_IsBearMinimumPlayerContextClick(button) and COS_OpenPlayerContextMenu then
            COS_OpenPlayerContextMenu(self, { name = record and record.name or "", record = record, source = "benchList" })
        end
    end)

    local name = CreateBenchListText(row, "|cffffd100" .. tostring(record and record.name or "") .. "|r", 160, nil, nil, "GameFontNormalSmall")
    local section = CreateBenchListText(row, tostring(record and record.benchSectionLabel or "BenchList"), 130, name)
    local added = CreateBenchListText(row, tostring(record and record.addedText or ""), 92, section)
    local duration = CreateBenchListText(row, tostring(record and record.durationText or "Indefinite"), 92, added)
    local expires = CreateBenchListText(row, tostring(record and record.expiresText or "Never"), 92, duration)
    local reason = CreateBenchListText(row, tostring(record and record.reason or ""), 0, expires, row)
    reason:SetTextColor(0.72, 0.72, 0.72, 1)
    return row
end

local function COS_UpdateBenchListLayoutMode(subtab)
    if not (window and window.contactsView and window.BearMinimumContentPane) then return end
    local pane = window.BearMinimumContentPane
    if subtab == "benchList" then
        if COS_HideChatSplitDivider then COS_HideChatSplitDivider(pane) end
        window.contactsView:ClearAllPoints()
        window.contactsView:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
        window.contactsView:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
        window.contactsView:Show()
        if window.customerHistoryView then window.customerHistoryView:Hide() end
        local paneWidth = (pane.GetWidth and pane:GetWidth()) or 760
        if window.contactsView.searchBox then
            window.contactsView.searchBox:ClearAllPoints()
            window.contactsView.searchBox:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 10, -66)
            window.contactsView.searchBox:SetWidth(math.max(260, paneWidth - 36))
        end
        if window.contactsView.scroll then
            window.contactsView.scroll:ClearAllPoints()
            window.contactsView.scroll:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 0, -94)
            window.contactsView.scroll:SetPoint("BOTTOMRIGHT", window.contactsView, "BOTTOMRIGHT", 0, 0)
            window.contactsView.scroll.BearMinimumStableScrollWidth = 1
            window.contactsView.scroll.BearMinimumStableScrollMinWidth = math.max(680, paneWidth - 24)
        end
        if window.contactsView.listContent then
            window.contactsView.listContent:SetWidth(math.max(680, paneWidth - 24))
        end
        if window.contactsView.scroll and COS_UpdateStableScrollChildWidth then
            COS_UpdateStableScrollChildWidth(window.contactsView.scroll)
        end
        return
    end

    window.contactsView:ClearAllPoints()
    window.contactsView:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    window.contactsView:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 0)
    window.contactsView:SetWidth(252)
    window.contactsView:Show()
    if window.customerHistoryView then
        window.customerHistoryView:SetParent(pane)
        window.customerHistoryView:ClearAllPoints()
        window.customerHistoryView:SetPoint("TOPLEFT", window.contactsView, "TOPRIGHT", 8, 0)
        window.customerHistoryView:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
        window.customerHistoryView:Show()
    end
    if window.contactsView.searchBox then
        window.contactsView.searchBox:ClearAllPoints()
        window.contactsView.searchBox:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 10, -66)
        window.contactsView.searchBox:SetWidth(212)
    end
    if window.contactsView.scroll then
        window.contactsView.scroll:ClearAllPoints()
        window.contactsView.scroll:SetPoint("TOPLEFT", window.contactsView, "TOPLEFT", 0, -94)
        window.contactsView.scroll:SetPoint("BOTTOMRIGHT", window.contactsView, "BOTTOMRIGHT", 0, 0)
        window.contactsView.scroll.BearMinimumStableScrollWidth = 1
        window.contactsView.scroll.BearMinimumStableScrollMinWidth = 230
    end
    if window.contactsView.listContent then
        window.contactsView.listContent:SetWidth(230)
    end
    if window.contactsView.scroll and COS_UpdateStableScrollChildWidth then
        COS_UpdateStableScrollChildWidth(window.contactsView.scroll)
    end
    if COS_EnsureChatSplitDivider then COS_EnsureChatSplitDivider(pane, window.contactsView) end
end

local function CreateFriendRequestRows(parent, previousRow, requests)
    if not parent or not requests or #requests == 0 then
        return previousRow
    end

    local groupRow = CreateCardRow(parent, previousRow, 28)
    contactRows[#contactRows + 1] = groupRow
    if groupRow.background then
        COS_SetNativeTableListTexture(groupRow.background, 0.66)
    end
    local groupText = groupRow:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    groupText:SetPoint("LEFT", groupRow, "LEFT", 12, 0)
    groupText:SetPoint("RIGHT", groupRow, "RIGHT", -12, 0)
    groupText:SetJustifyH("LEFT")
    groupText:SetText("|cffffd100Friend Requests|r")
    previousRow = groupRow

    for _, request in ipairs(requests) do
        local row = CreateCardRow(parent, previousRow, 58)
        contactRows[#contactRows + 1] = row

        local accept = COS_CreateSmallButton(row, "Accept", 58, 21)
        accept:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -6)
        accept:SetScript("OnClick", function()
            if COS_AcceptSocialFriendRequest and COS_AcceptSocialFriendRequest(request) then
                if BearMinimum_OrderScout_RefreshContactsView then BearMinimum_OrderScout_RefreshContactsView() end
            end
        end)

        local decline = COS_CreateSmallButton(row, "Decline", 58, 21)
        decline:SetPoint("TOPRIGHT", accept, "BOTTOMRIGHT", 0, -4)
        decline:SetScript("OnClick", function()
            if COS_DeclineSocialFriendRequest and COS_DeclineSocialFriendRequest(request) then
                if BearMinimum_OrderScout_RefreshContactsView then BearMinimum_OrderScout_RefreshContactsView() end
            end
        end)

        local title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        title:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
        title:SetPoint("RIGHT", accept, "LEFT", -8, 0)
        title:SetJustifyH("LEFT")
        title:SetWordWrap(false)
        title:SetText("|cffffd100" .. tostring(request.displayName or "Battle.net Request") .. "|r")

        local message = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        message:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        message:SetPoint("RIGHT", accept, "LEFT", -8, 0)
        message:SetJustifyH("LEFT")
        message:SetWordWrap(false)
        local text = tostring(request.message or "")
        message:SetText(text ~= "" and text or "Pending Battle.net friend request")

        previousRow = row
    end

    return previousRow
end


local function COS_ContactRowCacheKey(subtab, query, isChatWorkspace)
    if not isChatWorkspace or query ~= "" then
        return nil
    end
    if subtab == "friends" or subtab == "conversations" then
        return subtab
    end
    return nil
end

local function COS_HideContactRowSet(rows)
    for _, row in ipairs(rows or {}) do
        row:Hide()
    end
end

local function COS_DiscardContactRowSet(rows)
    for _, row in ipairs(rows or {}) do
        row:Hide()
        row:SetParent(nil)
    end
    wipe(rows or {})
end

local function COS_SaveActiveContactRowScroll()
    if not activeContactRowCacheKey then
        return
    end
    local cache = contactRowCaches[activeContactRowCacheKey]
    if cache and window and window.contactsView and window.contactsView.scroll then
        cache.scrollOffset = window.contactsView.scroll:GetVerticalScroll() or 0
    end
end

local function COS_SetContactRowSelectionVisual(row)
    if not row or not row.background or not row.BearMinimumContactNameKey then
        return
    end
    local activeKey = tostring(window and window.activeCustomerName or ""):lower()
    local selected = activeKey ~= "" and activeKey == row.BearMinimumContactNameKey
    local baseVisual = row.BearMinimumContactBaseVisual
    if COS_SetSocialRowVisual then
        COS_SetSocialRowVisual(row, selected and "selected" or baseVisual)
    else
        COS_SetNativeTableListTexture(row.background, selected and 0.90 or (baseVisual == "unread" and 0.82 or 0.72))
    end
end

local function COS_RefreshContactRowSelection(rows)
    for _, row in ipairs(rows or {}) do
        COS_SetContactRowSelectionVisual(row)
    end
end

local function COS_ActivateContactRowCache(cacheKey, stateKey)
    local cache = cacheKey and contactRowCaches[cacheKey] or nil
    if not cache or not cache.rows or #cache.rows == 0 or cache.stateKey ~= stateKey then
        return false
    end

    if activeContactRowCacheKey ~= cacheKey then
        COS_SaveActiveContactRowScroll()
        if activeContactRowCacheKey then
  COS_HideContactRowSet(contactRows)
        else
  COS_DiscardContactRowSet(contactRows)
        end
        contactRows = cache.rows
        activeContactRowCacheKey = cacheKey
        for _, row in ipairs(contactRows) do
  row:Show()
        end
    end

    if window and window.contactsView then
        window.contactsView.contactsStateKey = cache.stateKey
        window.contactsView.contactsRenderKey = cache.renderKey
        if window.contactsView.listContent then
  window.contactsView.listContent:SetHeight(cache.contentHeight or 360)
        end
        if window.contactsView.scroll then
  window.contactsView.scroll:SetVerticalScroll(cache.scrollOffset or 0)
        end
    end
    COS_RefreshContactRowSelection(contactRows)
    return true
end

local function COS_PrepareContactRowBuild(cacheKey)
    COS_SaveActiveContactRowScroll()
    if activeContactRowCacheKey then
        COS_HideContactRowSet(contactRows)
    else
        COS_DiscardContactRowSet(contactRows)
    end

    if cacheKey then
        local stale = contactRowCaches[cacheKey]
        if stale and stale.rows then
  COS_DiscardContactRowSet(stale.rows)
        end
        contactRows = {}
        contactRowCaches[cacheKey] = { rows = contactRows }
        activeContactRowCacheKey = cacheKey
    else
        contactRows = {}
        activeContactRowCacheKey = nil
    end
end

BearMinimum_OrderScout_RefreshContactsView = function()
    if not window then
        return
    end

    local isChatWorkspace = (window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat")
    if window.activeWorkspace ~= "contacts" and not isChatWorkspace then
        return
    end

    local listMode = "chats"
    if window.activeChatListMode == "friends" then
        listMode = "friends"
    elseif window.activeChatListMode == "benchList" then
        listMode = "benchList"
    end
    local subtab = isChatWorkspace and (listMode == "friends" and "friends" or (listMode == "benchList" and "benchList" or "conversations")) or (window.activeHistorySubtab or "conversations")
    if subtab ~= "contacts" and subtab ~= "conversations" and subtab ~= "friends" and subtab ~= "benchList" then
        return
    end

    COS_EnsureContactsView()
    COS_UpdateChatModeTabs(subtab)
    COS_UpdateBenchListLayoutMode(subtab)
    if COS_RefreshSocialStatusControls then COS_RefreshSocialStatusControls() end

    local query = contactsSearchText or ""
    local stateKey = BuildContactsStateKey(subtab, query)
    local cacheKey = COS_ContactRowCacheKey(subtab, query, isChatWorkspace)
    if window.contactsView.contactsRenderKey ~= nil then
        if cacheKey and COS_ActivateContactRowCache(cacheKey, stateKey) then
  return
        end
        if not cacheKey and window.contactsView.contactsStateKey == stateKey and #contactRows > 0 then
  COS_RefreshContactRowSelection(contactRows)
  return
        end
    end

    local allCustomers
    local friendRequests = {}
    if subtab == "friends" then
        if COS_RequestSocialFriendRequests then COS_RequestSocialFriendRequests(false) end
        allCustomers = COS_GetFriendContactList and COS_GetFriendContactList() or {}
        local rawRequests = COS_GetSocialFriendRequestList and COS_GetSocialFriendRequestList(false) or {}
        for _, request in ipairs(rawRequests or {}) do
            if FriendRequestMatchesSearch(request, contactsSearchText or "") then
                friendRequests[#friendRequests + 1] = request
            end
        end
        if COS_UpdateChatTabLabel then COS_UpdateChatTabLabel() end
    elseif subtab == "benchList" then
        allCustomers = COS_GetBenchListRecords and COS_GetBenchListRecords() or {}
    elseif subtab == "conversations" and isChatWorkspace then
        allCustomers = COS_GetConversationRecordsForChatList()
    elseif subtab == "conversations" then
        allCustomers = COS_GetCustomerConversationList and COS_GetCustomerConversationList() or {}
    else
        allCustomers = GetCustomerHistoryListSafe()
    end

    local customers = {}
    for _, record in ipairs(allCustomers or {}) do
        if CustomerMatchesContactsSearch(record, query) then
            customers[#customers + 1] = record
        end
    end

    local renderKey = BuildContactsRenderKey(customers, subtab, query)
    if subtab == "friends" then
        local requestParts = { tostring(#friendRequests) }
        for _, request in ipairs(friendRequests) do
            requestParts[#requestParts + 1] = tostring(request.requestID or "") .. "~" .. tostring(request.displayName or "") .. "~" .. tostring(request.message or "")
        end
        renderKey = renderKey .. "|requests:" .. table.concat(requestParts, ",")
    end

    if window.contactsView.searchBox and window.contactsView.searchBox:GetText() ~= (contactsSearchText or "") then
        window.contactsView.searchBox:SetText(contactsSearchText or "")
    end
    if window.contactsView.searchBox and window.contactsView.searchBox.placeholder then
        local placeholderText = subtab == "friends" and "Search friends" or (subtab == "benchList" and "Search BenchList" or (subtab == "conversations" and "Search conversations" or "Search contacts"))
        window.contactsView.searchBox.placeholder:SetText(placeholderText)
        window.contactsView.searchBox.placeholder:SetShown((contactsSearchText or "") == "")
    end

    if window.contactsView.emptyText then
        window.contactsView.emptyText:Hide()
    end
    if window.contactsView.description then
        window.contactsView.description:Hide()
    end
    if window.contactsView.line then
        window.contactsView.line:Hide()
    end
    if not window.contactsView.listContent then
        return
    end

    if window.contactsView.contactsRenderKey == renderKey and #contactRows > 0 then
        window.contactsView.contactsStateKey = stateKey
        return
    end
    window.contactsView.contactsStateKey = stateKey
    window.contactsView.contactsRenderKey = renderKey
    COS_PrepareContactRowBuild(cacheKey)

    local previousRow
    if subtab == "friends" then
        previousRow = CreateFriendRequestRows(window.contactsView.listContent, previousRow, friendRequests)
    end

    if #allCustomers == 0 and #friendRequests == 0 then
        local row = CreateCardRow(window.contactsView.listContent, nil, 54)
        contactRows[#contactRows + 1] = row
        local empty = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("LEFT", row, "LEFT", 12, 0)
        empty:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        empty:SetJustifyH("LEFT")
        if subtab == "friends" then
            empty:SetText("No WoW or Battle.net friends loaded yet. Open Blizzard Friends with O once if the roster has not loaded.")
        elseif subtab == "benchList" then
            empty:SetText("No BenchList entries yet. Use the player context menu in BearMinimum or Blizzard UI to add Silence, Do Not Group With, or Full Ignore.")
        else
            empty:SetText(subtab == "conversations" and "No conversations yet. Whispers from non-friends will appear here." or "No customer history yet. Customers will appear here after you whisper a lead from Leads.")
        end
        previousRow = row
    elseif #customers == 0 and #friendRequests == 0 then
        local row = CreateCardRow(window.contactsView.listContent, nil, 54)
        contactRows[#contactRows + 1] = row
        local empty = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("LEFT", row, "LEFT", 12, 0)
        empty:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        empty:SetJustifyH("LEFT")
        empty:SetText(subtab == "friends" and "No friends match that search." or (subtab == "benchList" and "No BenchList entries match that search." or (subtab == "conversations" and "No conversations match that search." or "No contacts match that search.")))
        previousRow = row
    elseif #customers > 0 then
        if subtab == "benchList" then
            previousRow = CreateBenchListHeaderRow(window.contactsView.listContent, previousRow)
            local benchSectionCounts = {}
            for _, record in ipairs(customers) do
                local sectionLabel = tostring(record.benchSectionLabel or "BenchList")
                benchSectionCounts[sectionLabel] = (benchSectionCounts[sectionLabel] or 0) + 1
            end
            local previousBenchSection
            for _, record in ipairs(customers) do
                local sectionLabel = tostring(record.benchSectionLabel or "BenchList")
                if sectionLabel ~= previousBenchSection then
                    local count = benchSectionCounts[sectionLabel] or 0
                    previousRow = CreateBenchListSectionRow(window.contactsView.listContent, previousRow, sectionLabel .. " (" .. tostring(count) .. ")")
                    previousBenchSection = sectionLabel
                end
                previousRow = CreateBenchListTableRow(window.contactsView.listContent, previousRow, record)
            end
        else
        local friendGroupCounts
        if subtab == "friends" and COS_GetFriendContactGroupLabel then
            friendGroupCounts = {}
            for _, record in ipairs(customers) do
                local label = COS_GetFriendContactGroupLabel(record)
                if label ~= "" then
                    friendGroupCounts[label] = (friendGroupCounts[label] or 0) + 1
                end
            end
        end

        local previousFriendGroup
        local friendGroupCollapsed
        for _, record in ipairs(customers) do
            if subtab == "friends" and COS_GetFriendContactGroupLabel then
                local groupLabel = COS_GetFriendContactGroupLabel(record)
                if groupLabel ~= "" and groupLabel ~= previousFriendGroup then
                    friendGroupCollapsed = COS_IsFriendContactGroupCollapsed and COS_IsFriendContactGroupCollapsed(groupLabel) or false
                    local groupRow = CreateCardRow(window.contactsView.listContent, previousRow, 26)
                    contactRows[#contactRows + 1] = groupRow
                    if groupRow.background then
                        COS_SetNativeTableListTexture(groupRow.background, 0.62)
                    end
                    groupRow:EnableMouse(true)
                    groupRow:SetScript("OnMouseUp", function(_, button)
                        if button == "LeftButton" and COS_ToggleFriendContactGroupCollapsed then
                            COS_ToggleFriendContactGroupCollapsed(groupLabel)
                            if window and window.contactsView then
                                window.contactsView.contactsRenderKey = nil
                            end
                            BearMinimum_OrderScout_RefreshContactsView()
                        end
                    end)
                    local groupText = groupRow:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
                    groupText:SetPoint("LEFT", groupRow, "LEFT", 12, 0)
                    groupText:SetPoint("RIGHT", groupRow, "RIGHT", -12, 0)
                    groupText:SetJustifyH("LEFT")
                    local countText = friendGroupCounts and friendGroupCounts[groupLabel] and (" (" .. tostring(friendGroupCounts[groupLabel]) .. ")") or ""
                    groupText:SetText("|cffffd100" .. (friendGroupCollapsed and "+ " or "- ") .. groupLabel .. countText .. "|r")
                    previousRow = groupRow
                    previousFriendGroup = groupLabel
                end
            end

            if not (subtab == "friends" and friendGroupCollapsed) then
                local row = CreateCardRow(window.contactsView.listContent, previousRow, subtab == "friends" and (record.joinable == true and 50 or 44) or 54)
                contactRows[#contactRows + 1] = row

            row:EnableMouse(true)
            row:SetScript("OnEnter", function(self)
                if self.background then
                    if COS_SetSocialRowVisual then
                        COS_SetSocialRowVisual(self, "hover")
                    else
                        COS_SetNativeTableListTexture(self.background, 0.98)
                    end
                end
            end)
            row:SetScript("OnLeave", function(self)
                if GameTooltip then GameTooltip:Hide() end
                COS_SetContactRowSelectionVisual(self)
            end)
            row:SetScript("OnMouseUp", function(self, button)
                if COS_IsBearMinimumPlayerContextClick(button) and COS_OpenPlayerContextMenu then
                    COS_OpenPlayerContextMenu(self, { name = record.name or "", record = record, source = subtab == "friends" and "friend" or (subtab == "benchList" and "benchList" or "chat") })
                elseif button == "LeftButton" then
                    local selectedName = record.name or ""
                    if window and window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat" then
                        window.activeCustomerName = selectedName
                        window.activeCustomerSubtab = "communications"
                        local chatReadChanged = false
                        if subtab == "conversations" and COS_MarkCustomerChatRead then
                            chatReadChanged = COS_MarkCustomerChatRead(selectedName) and true or false
                        end
                        BearMinimum_OrderScout_RefreshContactsView()
                        if chatReadChanged then
                            COS_RefreshChatBadgesAfterRead()
                        elseif BearMinimum_RefreshMinimapUnreadAlertNow then
                            BearMinimum_RefreshMinimapUnreadAlertNow()
                        end
                        if RefreshCustomerHistoryView then
                            RefreshCustomerHistoryView(selectedName)
                        end
                        if subtab ~= "benchList" and (subtab ~= "friends" or record.canWhisper) and COS_FocusCustomerReplyBoxSoon then
                            COS_FocusCustomerReplyBoxSoon()
                        end
                    else
                        OpenCustomerHistory(selectedName)
                    end
                end
            end)

            local coloredName = subtab == "friends" and COS_FormatFriendContactDisplayName and COS_FormatFriendContactDisplayName(record) or ((COS_FormatHistoryListDisplayName and COS_FormatHistoryListDisplayName(record.name, record, nil)) or COS_FormatHistoryDisplayName(record.name, record, nil))
            if subtab == "benchList" then
                coloredName = "|cffffd100" .. tostring(record.name or "BenchList") .. "|r"
            elseif COS_BenchListPolicyGetBadgeText then
                local benchBadge = COS_BenchListPolicyGetBadgeText(record or record.name, { record = record, source = subtab })
                if benchBadge ~= "" then
                    coloredName = coloredName .. "  " .. benchBadge
                end
            end
            local unreadCount = tonumber(record.unreadWhisperCount) or 0
            local hasUnread = subtab == "conversations" and unreadCount > 0
            row.BearMinimumUnread = (hasUnread or subtab == "benchList") and true or false
            row.BearMinimumContactNameKey = tostring(record.name or ""):lower()
            row.BearMinimumContactBaseVisual = (subtab == "benchList" or hasUnread) and "unread" or nil
            COS_SetContactRowSelectionVisual(row)

            local titleLeft = 12
            if hasUnread then
                if not row.unreadStripe then
                    local stripe = row:CreateTexture(nil, "ARTWORK")
                    stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
                    stripe:SetPoint("TOPLEFT", row, "TOPLEFT", 3, -5)
                    stripe:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 3, 5)
                    stripe:SetWidth(3)
                    stripe:SetColorTexture(1, 0.82, 0, 0.85)
                    row.unreadStripe = stripe
                end
                row.unreadStripe:Show()
                local badge = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
                badge:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
                badge:SetWidth(38)
                badge:SetJustifyH("LEFT")
                badge:SetText("|cff00ff00NEW|r")
                row.unreadBadge = badge
                titleLeft = 50
            elseif row.unreadStripe then
                row.unreadStripe:Hide()
            end

            local rightAnchor, rightPoint, rightOffset = row, "RIGHT", -12
            if subtab == "friends" and record.joinable == true then
                local joinText = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
                joinText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -6)
                joinText:SetJustifyH("RIGHT")
                joinText:SetText("|cffffd100Quick Join|r")
                joinText:SetWidth(72)
                local joinIcon = row:CreateTexture(nil, "ARTWORK")
                joinIcon:SetSize(14, 14)
                joinIcon:SetPoint("RIGHT", joinText, "LEFT", -3, 0)
                local atlasSet = false
                if joinIcon.SetAtlas then atlasSet = pcall(joinIcon.SetAtlas, joinIcon, "groupfinder-eye-frame") end
                if not atlasSet then joinIcon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-ROLES") end
                local joinHit = CreateFrame("Frame", nil, row)
                joinHit:SetPoint("TOPLEFT", joinIcon, "TOPLEFT", -2, 2)
                joinHit:SetPoint("BOTTOMRIGHT", joinText, "BOTTOMRIGHT", 2, -2)
                joinHit:EnableMouse(true)
                joinHit:SetScript("OnEnter", function(self)
                    if COS_ShowSocialQuickJoinTooltip then
                        COS_ShowSocialQuickJoinTooltip(self, record)
                    elseif GameTooltip then
                        GameTooltip:SetOwner(self, "ANCHOR_CURSOR_LEFT")
                        GameTooltip:SetText("Quick Join available")
                        local activity = tostring(record.joinActivityText or "")
                        if activity ~= "" then
                            GameTooltip:AddLine(activity, 0.75, 0.75, 0.75, true)
                        end
                        GameTooltip:Show()
                    end
                end)
                joinHit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                joinHit:SetScript("OnMouseUp", function(self, button)
                    if COS_IsBearMinimumPlayerContextClick(button) and COS_OpenPlayerContextMenu then
                        COS_OpenPlayerContextMenu(self, { name = record.name or "", record = record, source = "friend" })
                    end
                end)
                rightAnchor, rightPoint, rightOffset = joinIcon, "LEFT", -6
            end

            local title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            title:SetPoint("TOPLEFT", row, "TOPLEFT", titleLeft, -5)
            title:SetPoint("RIGHT", rightAnchor, rightPoint, rightOffset, 0)
            title:SetJustifyH("LEFT")
            if subtab == "friends" and COS_FormatMythicPlusScore then
                local scoreText = COS_FormatMythicPlusScore(record.mythicPlusScore)
                if scoreText ~= "" then
                    coloredName = coloredName .. "  " .. scoreText
                end
            end
            title:SetText(coloredName)

            local status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            status:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -1)
            status:SetPoint("RIGHT", rightAnchor, rightPoint, rightOffset, 0)
            status:SetJustifyH("LEFT")
            if subtab == "friends" then
                local friendStatusText = COS_GetFriendContactActivityText and COS_GetFriendContactActivityText(record) or (record.statusText or "Friend")
                local policySummary = COS_BenchListPolicyFormatSummary and COS_BenchListPolicyFormatSummary(record, { record = record, source = "friend_row" }) or ""
                if policySummary ~= "" then
                    friendStatusText = friendStatusText ~= "" and (friendStatusText .. " • " .. policySummary:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or policySummary
                end
                status:SetText(friendStatusText)
                status:SetTextColor(0.62, 0.62, 0.62, 1)
            elseif subtab == "benchList" then
                status:SetText(COS_BenchListGetStatusText and COS_BenchListGetStatusText(record.name or "") or "BenchList")
                status:SetTextColor(1, 0.82, 0, 1)
            elseif subtab == "conversations" then
                local incoming = (tonumber(record.lastIncomingWhisperTime) or 0) >= (tonumber(record.lastOutgoingWhisperTime) or 0)
                local prefix = incoming and "From" or "To"
                local listName = COS_GetHistoryListDisplayName and COS_GetHistoryListDisplayName(record.name, record, nil) or COS_GetHistoryDisplayName(record.name, record, nil)
                status:SetText((unreadCount > 0 and (tostring(unreadCount) .. " unread • ") or "") .. prefix .. " " .. listName)
                if unreadCount > 0 then
                    status:SetTextColor(1, 0.82, 0, 1)
                end
            else
                status:SetText(COS_FormatCustomerStatus(record))
            end

            local last = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            last:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -1)
            last:SetPoint("RIGHT", rightAnchor, rightPoint, rightOffset, 0)
            last:SetJustifyH("LEFT")
            last:SetWordWrap(false)
            local lastMessageText = record.lastMessage or ""
            if subtab == "friends" then
                lastMessageText = ""
            elseif subtab == "benchList" then
                lastMessageText = COS_PlayerContextMenuSentence():gsub("player actions", "BenchList actions")
            end
            last:SetText(lastMessageText)
            CreateItemLinkOverlay(row, last, last, lastMessageText)

            previousRow = row
            end
        end
        end
    end

    local contentHeight = 8
    for _, row in ipairs(contactRows) do
        contentHeight = contentHeight + (row:GetHeight() or 54) + 2
    end
    local resolvedContentHeight = math.max(360, contentHeight)
    window.contactsView.listContent:SetHeight(resolvedContentHeight)
    if cacheKey then
        local cache = contactRowCaches[cacheKey]
        if cache then
  cache.stateKey = stateKey
  cache.renderKey = renderKey
  cache.contentHeight = resolvedContentHeight
  cache.scrollOffset = 0
        end
    end
    COS_RefreshContactRowSelection(contactRows)
    if BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
end


local function COS_IsFriendsModeVisible()
    return window
        and window:IsShown()
        and window.activeWorkspace == "communications"
        and (window.activeCommunicationSubtab or "chat") == "chat"
        and window.activeChatListMode == "friends"
end

local friendsModeRefreshToken = 0
local friendCacheWarmToken = 0

local function COS_ScheduleFriendContactCacheWarm(delaySeconds)
    friendCacheWarmToken = friendCacheWarmToken + 1
    local token = friendCacheWarmToken
    local function WarmNow()
        if token == friendCacheWarmToken and COS_GetFriendContactList then
            COS_GetFriendContactList(false)
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(tonumber(delaySeconds) or 0.20, WarmNow)
    else
        WarmNow()
    end
end

local function COS_RefreshFriendsModeAfterRosterUpdate()
    if COS_GetFriendContactList then
        COS_GetFriendContactList(false)
    end
    if not COS_IsFriendsModeVisible() then
        return
    end
    if window.contactsView then
        window.contactsView.contactsRenderKey = nil
    end

    local selectedName = COS_ChatTrim(window.activeCustomerName or "")
    if not COS_IsActiveNameInFriendList(selectedName) then
        selectedName = COS_GetFirstFriendContactName()
        window.activeCustomerName = selectedName ~= "" and selectedName or nil
    end

    BearMinimum_OrderScout_RefreshContactsView()
    if selectedName ~= "" then
        RefreshCustomerHistoryView(selectedName)
    elseif COS_SetEmptyChatWorkspacePlaceholder then
        COS_SetEmptyChatWorkspacePlaceholder()
    end
end

COS_ScheduleFriendsModeRosterRefresh = function(delaySeconds)
    friendsModeRefreshToken = friendsModeRefreshToken + 1
    local token = friendsModeRefreshToken
    local function RefreshNow()
        if token == friendsModeRefreshToken then
            COS_RefreshFriendsModeAfterRosterUpdate()
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(tonumber(delaySeconds) or 0.20, RefreshNow)
    else
        RefreshNow()
    end
end

local socialRosterFrame = CreateFrame and CreateFrame("Frame") or nil
if socialRosterFrame then
    local function RegisterSocialRosterEvent(eventName)
        pcall(socialRosterFrame.RegisterEvent, socialRosterFrame, eventName)
    end
    RegisterSocialRosterEvent("PLAYER_ENTERING_WORLD")
    RegisterSocialRosterEvent("FRIENDLIST_UPDATE")
    RegisterSocialRosterEvent("BN_CONNECTED")
    RegisterSocialRosterEvent("BN_FRIEND_LIST_SIZE_CHANGED")
    RegisterSocialRosterEvent("BN_FRIEND_INFO_CHANGED")
    RegisterSocialRosterEvent("BN_FRIEND_ACCOUNT_ONLINE")
    RegisterSocialRosterEvent("BN_FRIEND_ACCOUNT_OFFLINE")
    RegisterSocialRosterEvent("BN_FRIEND_TOON_ONLINE")
    RegisterSocialRosterEvent("BN_FRIEND_TOON_OFFLINE")
    RegisterSocialRosterEvent("BN_FRIEND_INVITE_LIST_INITIALIZED")
    RegisterSocialRosterEvent("BN_FRIEND_INVITE_ADDED")
    RegisterSocialRosterEvent("BN_FRIEND_INVITE_REMOVED")
    RegisterSocialRosterEvent("BN_FRIEND_INVITE_UPDATED")
    RegisterSocialRosterEvent("GUILD_ROSTER_UPDATE")
    RegisterSocialRosterEvent("PLAYER_GUILD_UPDATE")
    socialRosterFrame:SetScript("OnEvent", function(_, eventName)
        if COS_InvalidateFriendContactList then
            COS_InvalidateFriendContactList()
        end
        if eventName and tostring(eventName):find("BN_FRIEND_INVITE", 1, true) and COS_InvalidateSocialFriendRequests then
            COS_InvalidateSocialFriendRequests()
        end
        if COS_IsFriendsModeVisible() and COS_ScheduleFriendsModeRosterRefresh then
            COS_ScheduleFriendsModeRosterRefresh(0.20)
        else
            COS_ScheduleFriendContactCacheWarm(0.20)
        end
    end)
end

BearMinimum_OrderScout_RefreshCraftsView = function(customerName)
    if not window then
        return
    end

    local isCustomerCrafts = window.activeWorkspace == "history" and (window.activeCustomerSubtab or "communications") == "crafts"
    if not isCustomerCrafts then
        return
    end

    COS_EnsureCraftsView()
    ClearCraftRows()
    if not window.craftsView.listContent then
        return
    end

    local crafts = GetCompletedCraftListSafe(customerName or window.activeCustomerName)

    SetCraftsScrollHeaderMode(window.craftsView, true)
    crafts = GetSortedCrafts(crafts)
    if window.craftsView.summary then
        window.craftsView.summary:Show()
        window.craftsView.summary:SetText(#crafts .. (#crafts == 1 and " craft" or " crafts"))
    end
    if window.craftsView.commissionSummary then
        window.craftsView.commissionSummary:Show()
        window.craftsView.commissionSummary:SetText("Total commissions: " .. FormatCommissionTotal(crafts))
    end
    if COS_UpdateCraftSortHeaderState then
        COS_UpdateCraftSortHeaderState()
    end
    if window.craftsView.emptyText then
        window.craftsView.emptyText:SetShown(false)
    end
    if window.craftsView.description then
        window.craftsView.description:SetShown(false)
    end

    local previousRow
    for _, craft in ipairs(crafts) do
        local row = CreateCraftTableRow(window.craftsView.listContent, previousRow, craft)
        craftRows[#craftRows + 1] = row
        previousRow = row
    end

    window.craftsView.listContent:SetHeight(math.max(360, (#craftRows * 36) + 8))
end

local function UpdateWindowStatus()
    if window and window.statusCheck then window.statusCheck:Hide() end
    if window and window.statusText then window.statusText:Hide() end
end




ClearContactRows = function()
    for _, row in ipairs(contactRows) do
        row:Hide()
        row:SetParent(nil)
    end

    wipe(contactRows)
end

ClearCraftRows = function()
    for _, row in ipairs(craftRows) do
        row:Hide()
        row:SetParent(nil)
    end

    wipe(craftRows)
end

CreateCardRow = function(parent, previousRow, height)
    local row = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    row:SetHeight(height or 104)
    row:SetPoint("LEFT", parent, "LEFT", 0, 0)
    row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)

    if previousRow then
        row:SetPoint("TOP", previousRow, "BOTTOM", 0, -1)
    else
        row:SetPoint("TOP", parent, "TOP", 0, -1)
    end

    if not row.background then
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        bg:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
        row.background = bg

        local line = row:CreateTexture(nil, "ARTWORK")
        line:SetTexture("Interface\\Buttons\\WHITE8X8")
        line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, 0)
        line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 0)
        line:SetHeight(1)
        line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
        row.bottomLine = line
    end

    COS_SetNativeTableListTexture(row.background, 0.72)

    return row
end

local function COS_ChannelCheckSummary(channels)
    local parts = {}
    for _, channelName in ipairs(COS_ChannelNames or { "Trade", "Services", "General", "LookingForGroup" }) do
        if channels and channels[channelName] then
            table.insert(parts, COS_FormatChannelLabel(channelName))
        end
    end
    if #parts == 0 then
        return "No channels"
    end
    return table.concat(parts, ", ")
end

local function COS_CreateOptionsView(key)
    if not window or not window.BearMinimumContentPane then
        return nil
    end

    local field = key .. "View"
    if window[field] then
        return window[field]
    end

    local view = CreateFrame("Frame", nil, window.BearMinimumContentPane)
    view:SetFrameStrata(window:GetFrameStrata())
    view:SetFrameLevel((window:GetFrameLevel() or 1) + 22)
    view:SetPoint("TOPLEFT", window.BearMinimumContentPane, "TOPLEFT", 0, 0)
    view:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane, "BOTTOMRIGHT", 0, 0)
    view:Hide()

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, 0)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 40
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)
    COS_StyleNativeScrollFrame(scroll, window.BearMinimumContentPane, 2, -2, 2)
    view.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(COS_MAIN_WINDOW_WIDTH - 60, 620)
    COS_SetStableScrollChild(scroll, content, COS_MAIN_WINDOW_WIDTH - 60)
    view.content = content

    window[field] = view
    return view
end



local COS_OPTION_ROW_RIGHT_PAD = -18
local COS_OPTION_BUTTON_RIGHT_PAD = -8
local COS_OPTION_INPUT_BUTTON_GAP = 8

local function COS_CreateInputActionRow(parent, anchor, xOffset, yOffset, placeholder, buttonText, buttonWidth)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(28)
    row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", xOffset or 0, yOffset or -8)
    row:SetPoint("RIGHT", parent, "RIGHT", COS_OPTION_ROW_RIGHT_PAD, 0)

    local edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    edit:SetHeight(28)
    edit:SetPoint("LEFT", row, "LEFT", 0, 0)
    edit:SetAutoFocus(false)
    if BearMinimum_ApplyTextEntryStyle then
        BearMinimum_ApplyTextEntryStyle(edit, placeholder or "")
    elseif edit.SetTextInsets then
        edit:SetTextInsets(8, 8, 0, 0)
    end
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local button = COS_CreateSmallButton(row, buttonText or "Add", buttonWidth or 80, 24)
    button:SetPoint("RIGHT", row, "RIGHT", COS_OPTION_BUTTON_RIGHT_PAD, 0)
    edit:SetPoint("RIGHT", button, "LEFT", -COS_OPTION_INPUT_BUTTON_GAP, 0)

    return row, edit, button
end

local function COS_CreateInputOnlyRow(parent, anchor, xOffset, yOffset, placeholder, reservedButtonWidth)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(28)
    row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", xOffset or 0, yOffset or -8)
    row:SetPoint("RIGHT", parent, "RIGHT", COS_OPTION_ROW_RIGHT_PAD, 0)

    local edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    edit:SetHeight(28)
    edit:SetPoint("LEFT", row, "LEFT", 0, 0)
    edit:SetPoint("RIGHT", row, "RIGHT", -((reservedButtonWidth or 80) + 16), 0)
    edit:SetAutoFocus(false)
    if BearMinimum_ApplyTextEntryStyle then
        BearMinimum_ApplyTextEntryStyle(edit, placeholder or "")
    elseif edit.SetTextInsets then
        edit:SetTextInsets(8, 8, 0, 0)
    end
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    return row, edit
end

local function COS_CreateOrderScoutIntroHeader(parent, view)
    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -12)
    title:SetText("OrderScout")

    local statusText = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    statusText:SetPoint("LEFT", title, "RIGHT", 12, 0)
    statusText:SetText("")
    if view then
        view.orderScoutStatusText = statusText
    end

    local desc = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
    desc:SetJustifyH("LEFT")
    desc:SetText("How to turn OrderScout on and off")

    local statusRows = {
        { "Available - Crafting", "OrderScout on. Public leads and personal craft requests are accepted." },
        { "Available - Not Crafting", "OrderScout off. Personal craft requests are still accepted." },
        { "Busy - No Orders", "OrderScout off. BearMinimum ignores personal order handling." },
        { "DND", "OrderScout off. Maximum BearMinimum quiet mode where supported." },
    }

    local previous = desc
    for _, rowInfo in ipairs(statusRows) do
        local row = CreateFrame("Frame", nil, parent)
        row:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -5)
        row:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
        row:SetHeight(18)

        local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", row, "LEFT", 0, 0)
        label:SetWidth(150)
        label:SetJustifyH("LEFT")
        label:SetText("|cffffd100" .. rowInfo[1] .. "|r")

        local text = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        text:SetPoint("LEFT", label, "RIGHT", 10, 0)
        text:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(rowInfo[2])
        previous = row
    end

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -12)
    line:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    return line
end

local COS_EnsureScannerView, COS_EnsureSpamGuardView, COS_EnsureBriskReplyView = BearMinimum_LeadsWindow_BindOptionsViews({
    ChannelCheckSummary = COS_ChannelCheckSummary,
    CreateInputActionRow = COS_CreateInputActionRow,
    CreateInputOnlyRow = COS_CreateInputOnlyRow,
    CreateOptionsView = COS_CreateOptionsView,
    CreateOrderScoutIntroHeader = COS_CreateOrderScoutIntroHeader,
    CreateCardRow = CreateCardRow,
    scannerRows = scannerRows,
    spamGuardRows = spamGuardRows,
    briskReplyRows = briskReplyRows,
})

COS_EnsureContactsView, COS_EnsureCustomerHistoryView = BearMinimum_LeadsWindow_BindContactsAndHistoryViews({
    getWindow = function() return window end,
    getContactsSearchText = function() return contactsSearchText end,
    setContactsSearchText = function(val) contactsSearchText = val end,
    RefreshContactsView = function(...) return BearMinimum_OrderScout_RefreshContactsView(...) end,
    RefreshSocialStatusControls = function(...) return COS_RefreshSocialStatusControls(...) end,
    SetChatListMode = function(...) return COS_SetChatListMode(...) end,
    AddActiveCustomerAsFriend = function(...) return COS_AddActiveCustomerAsFriend(...) end,
    CustomerReplyDraftKey = function(...) return COS_CustomerReplyDraftKey(...) end,
    IsBearMinimumPlayerContextClick = function(...) return COS_IsBearMinimumPlayerContextClick(...) end,
    PlayerContextMenuSentence = function(...) return COS_PlayerContextMenuSentence(...) end,
    RefreshBadgeMenu = function(...) return COS_RefreshBadgeMenu(...) end,
    SetCustomerIgnoredFromBearMinimum = function(...) return COS_SetCustomerIgnoredFromBearMinimum(...) end,
    ShowCommunicationsWorkspace = function(...) return COS_ShowCommunicationsWorkspace(...) end,
    customerReplyDrafts = customerReplyDrafts,
})

COS_HideCommunicationsOptionViews = function()
    if not window then return end
    if COS_HideChatSplitDivider and window.BearMinimumContentPane then COS_HideChatSplitDivider(window.BearMinimumContentPane) end
    if window.scannerView then window.scannerView:Hide() end
    if window.spamGuardView then window.spamGuardView:Hide() end
    if window.briskReplyView then window.briskReplyView:Hide() end
end

COS_ShowCommunicationsTopTabs = function()
    if not window or not window.BearMinimumContentPane then return end
    COS_UpdateChatTabLabel()

    local active = window.activeCommunicationSubtab or "chat"
    local tabs
    if active == "chat" then
        local mode = "chats"
        if window.activeChatListMode == "friends" then
            mode = "friends"
        elseif window.activeChatListMode == "benchList" then
            mode = "benchList"
        end
        tabs = {
            { button = window.chatTopTab, key = "chats", selected = mode == "chats", minimumWidth = 96 },
            { button = window.friendsTopTab, key = "friends", selected = mode == "friends", minimumWidth = 104 },
            { button = window.benchListTopTab, key = "benchList", selected = mode == "benchList", minimumWidth = 116 },
        }
    else
        tabs = {
            { button = window.orderScoutTopTab, key = "scanner", selected = active == "scanner", minimumWidth = 104 },
            { button = window.spamGuardTopTab, key = "spamGuard", selected = active == "spamGuard", minimumWidth = 106 },
            { button = window.briskReplyTopTab, key = "briskReply", selected = active == "briskReply", minimumWidth = 106 },
        }
    end

    local previousTab
    for _, tabInfo in ipairs(tabs) do
        local tab = tabInfo.button
        if tab then
            tab:ClearAllPoints()
            if previousTab then
                tab:SetPoint("TOPLEFT", previousTab, "TOPRIGHT", 2, 0)
            else
                tab:SetPoint("BOTTOMLEFT", window.BearMinimumContentPane, "TOPLEFT", 14, 2)
            end
            tab:SetWidth(COS_GetBottomTabWidth(tab, tabInfo.minimumWidth))
            tab:SetFrameStrata(window:GetFrameStrata())
            tab:SetFrameLevel((window:GetFrameLevel() or 1) + 90)
            COS_StyleMainNavTab(tab, tabInfo.selected)
            tab:Show()
            previousTab = tab
        end
    end
end

COS_ShowScannerWorkspace = function()
    if not window then return end
    window.activeWorkspace = "communications"
    window.activeCommunicationSubtab = "scanner"
    COS_ApplyBlizzardWindowTemplate(window)
    COS_HideWorkspaceTopTabs()
    COS_HideItemRoutingPanels()
    COS_ShowCommunicationsTopTabs()
    COS_HideCommunicationsOptionViews()
    if window.scroll then window.scroll:Hide() end
    if window.contactsView then window.contactsView:Hide() end
    if window.craftsView then window.craftsView:Hide() end
    if window.customerHistoryView then window.customerHistoryView:Hide() end
    local view = COS_EnsureScannerView()
    if view then view:Show(); if view.Refresh then view.Refresh() end end
    COS_PositionBottomTabs()
end

COS_ShowSpamGuardWorkspace = function()
    if not window then return end
    window.activeWorkspace = "communications"
    window.activeCommunicationSubtab = "spamGuard"
    COS_ApplyBlizzardWindowTemplate(window)
    COS_HideWorkspaceTopTabs()
    COS_HideItemRoutingPanels()
    COS_ShowCommunicationsTopTabs()
    COS_HideCommunicationsOptionViews()
    if window.scroll then window.scroll:Hide() end
    if window.contactsView then window.contactsView:Hide() end
    if window.craftsView then window.craftsView:Hide() end
    if window.customerHistoryView then window.customerHistoryView:Hide() end
    local view = COS_EnsureSpamGuardView()
    if view then view:Show(); if view.Refresh then view.Refresh() end end
    COS_PositionBottomTabs()
end

COS_ShowBriskReplyWorkspace = function()
    if not window then return end
    window.activeWorkspace = "communications"
    window.activeCommunicationSubtab = "briskReply"
    COS_ApplyBlizzardWindowTemplate(window)
    COS_HideWorkspaceTopTabs()
    COS_HideItemRoutingPanels()
    COS_ShowCommunicationsTopTabs()
    COS_HideCommunicationsOptionViews()
    if window.scroll then window.scroll:Hide() end
    if window.contactsView then window.contactsView:Hide() end
    if window.craftsView then window.craftsView:Hide() end
    if window.customerHistoryView then window.customerHistoryView:Hide() end
    local view = COS_EnsureBriskReplyView()
    if view then view:Show(); if view.Refresh then view.Refresh() end end
    COS_PositionBottomTabs()
end

COS_ShowCraftCacheWorkspace = function(tabName)
    if not window then return end

    window.activeWorkspace = "craftcache"
    window.activeCraftCacheTab = tabName or window.activeCraftCacheTab or "Bags"

    COS_ApplyBlizzardWindowTemplate(window)
    COS_HideWorkspaceTopTabs()
    COS_HideCommunicationsChrome()
    COS_HideCraftCacheVendorPanelOnly()
    if window.scroll then window.scroll:Hide() end
    if window.contactsView then window.contactsView:Hide() end
    if window.craftsView then window.craftsView:Hide() end
    if window.customerHistoryView then window.customerHistoryView:Hide() end
    if window.clearButton then window.clearButton:Hide() end
    if window.optionsButton then window.optionsButton:Hide() end

    if CCACHE_ShowBearMinimumPanel and window.BearMinimumContentPane then
        CCACHE_ShowBearMinimumPanel(window.BearMinimumContentPane, window.activeCraftCacheTab)
    end

    COS_PositionBottomTabs()
    COS_EnsureWindowCloseButton(window, "BearMinimumOrderScoutLeadsWindowBearMinimumCloseButton", function()
        COS_HideBearMinimumWindow(window)
    end)
    COS_SetBearMinimumPortrait(window)
end

local pendingCombatWindowAction
local combatWindowActionFrame = CreateFrame("Frame")
combatWindowActionFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatWindowActionFrame:SetScript("OnEvent", function()
    local action = pendingCombatWindowAction
    pendingCombatWindowAction = nil
    if action then
        action()
    end
end)

local function COS_RunOrDeferWindowAction(action)
    if InCombatLockdown and InCombatLockdown() then
        pendingCombatWindowAction = action
        return false
    end
    action()
    return true
end

local function CreateWindow()
    if InCombatLockdown and InCombatLockdown() then
        return nil
    end
    if window then
        return window
    end

    -- The legacy frame now exists only as a hidden content provider for the
    -- current Communities shell. It must not claim Escape/UIPanel ownership.
    window = CreateFrame("Frame", COS_WINDOW_NAME, UIParent, "PortraitFrameTemplate")
    window:SetSize(COS_MAIN_WINDOW_WIDTH, COS_MAIN_WINDOW_HEIGHT)
    COS_PositionBearMinimumFallback(window)
    window:SetFrameStrata(COS_WINDOW_PANEL_STRATA)
    if window.SetToplevel then
        window:SetToplevel(true)
    end
    COS_ApplyBlizzardWindowTemplate(window)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    -- Do not make the main BearMinimum window a keyboard-capturing frame.
    -- Text boxes still receive input when clicked, but normal game controls
    -- continue working while BearMinimum is open.
    if window.EnableKeyboard then
        window:EnableKeyboard(false)
    end
    window:SetScript("OnKeyDown", nil)
    window:SetMovable(false)
    window:RegisterForDrag()
    window:SetScript("OnDragStart", nil)
    window:SetScript("OnDragStop", nil)
    window:Hide()

    local nativeTitle = window.TitleText or _G[window:GetName() .. "TitleText"]
    if nativeTitle then
        nativeTitle:ClearAllPoints()
        if window.TitleContainer then
            nativeTitle:SetPoint("CENTER", window.TitleContainer, "CENTER", 0, 0)
        else
            nativeTitle:SetPoint("TOP", window, "TOP", 0, -6)
        end
        nativeTitle:SetText("BearMinimum")
        nativeTitle:SetTextColor(1, 0.82, 0, 1)
        nativeTitle:SetShadowColor(0, 0, 0, 1)
        nativeTitle:SetShadowOffset(1, -1)
        nativeTitle:EnableMouse(false)
        window.title = nativeTitle
    end

    window.topControlRow = CreateFrame("Frame", nil, window)
    window.topControlRow:SetPoint("TOPLEFT", window, "TOPLEFT", 96, -32)
    window.topControlRow:SetPoint("TOPRIGHT", window, "TOPRIGHT", -60, -32)
    window.topControlRow:SetHeight(24)

    window.count = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    window.count:SetJustifyH("RIGHT")
    window.count:SetTextColor(1, 0.82, 0, 1)
    window.count:SetText("0 Leads")

    COS_EnsureWindowCloseButton(window, "BearMinimumOrderScoutLeadsWindowBearMinimumCloseButton", function()
        COS_HideBearMinimumWindow(window)
    end)
    window.close = window.BearMinimumCloseButton

    window.chatTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.chatTopTab:SetText("Chats")
    window.chatTopTab:SetScript("OnClick", function()
        COS_ShowChatWorkspace()
        if COS_SetChatListMode then COS_SetChatListMode("chats") end
    end)
    window.chatTopTab:Hide()

    window.friendsTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.friendsTopTab:SetText("Friends")
    window.friendsTopTab:SetScript("OnClick", function()
        COS_ShowChatWorkspace(nil, false)
        if COS_SetChatListMode then COS_SetChatListMode("friends") end
    end)
    window.friendsTopTab:Hide()

    window.benchListTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.benchListTopTab:SetText("BenchList")
    window.benchListTopTab:SetScript("OnClick", function()
        COS_ShowChatWorkspace(nil, false)
        if COS_SetChatListMode then COS_SetChatListMode("benchList") end
    end)
    window.benchListTopTab:Hide()

    window.orderScoutTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.orderScoutTopTab:SetText("OrderScout")
    window.orderScoutTopTab:SetScript("OnClick", function()
        COS_ShowScannerWorkspace()
    end)
    window.orderScoutTopTab:Hide()

    window.spamGuardTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.spamGuardTopTab:SetText("SpamGuard")
    window.spamGuardTopTab:SetScript("OnClick", function()
        COS_ShowSpamGuardWorkspace()
    end)
    window.spamGuardTopTab:Hide()

    window.briskReplyTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.briskReplyTopTab:SetText("BriskReply")
    window.briskReplyTopTab:SetScript("OnClick", function()
        COS_ShowBriskReplyWorkspace()
    end)
    window.briskReplyTopTab:Hide()


    window.communicationTab = CreateFrame("Button", nil, window, "PanelTabButtonTemplate")
    window.communicationTab:SetText("Social")
    window.communicationTab:SetScript("OnClick", function()
        COS_ShowChatWorkspace()
    end)

    window.assistantsTab = CreateFrame("Button", nil, window, "PanelTabButtonTemplate")
    window.assistantsTab:SetText("Assistants")
    window.assistantsTab:SetScript("OnClick", function()
        COS_ShowScannerWorkspace()
    end)

    window.contactsTab = CreateFrame("Button", nil, window, "PanelTabButtonTemplate")
    window.contactsTab:SetText("Social")
    window.contactsTab:SetScript("OnClick", function()
        COS_ShowChatWorkspace()
    end)
    window.contactsTab:Hide()

    window.craftCacheTab = CreateFrame("Button", nil, window, "PanelTabButtonTemplate")
    window.craftCacheTab:SetText("CraftCache")
    window.craftCacheTab:SetScript("OnClick", function()
        window.activeCraftCacheTab = "Bags"
        COS_ShowCraftCacheWorkspace("Bags")
    end)

    window.conversationsTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.conversationsTopTab:SetText("Conversations")
    window.conversationsTopTab:SetScript("OnClick", function()
        window.activeHistorySubtab = "conversations"
        COS_ShowContactsWorkspace()
    end)
    window.conversationsTopTab:Hide()

    window.contactsTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.contactsTopTab:SetText("Contacts")
    window.contactsTopTab:SetScript("OnClick", function()
        window.activeHistorySubtab = "contacts"
        COS_ShowContactsWorkspace()
    end)
    window.contactsTopTab:Hide()

    window.craftsTopTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.craftsTopTab:SetText("Analytics")
    window.craftsTopTab:SetScript("OnClick", function()
        COS_ShowCraftCacheWorkspace("Auction")
    end)
    window.craftsTopTab:Hide()

    window.customerCommunicationsTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.customerCommunicationsTab:SetText("Communications")
    window.customerCommunicationsTab:SetScript("OnClick", function()
        window.activeCustomerSubtab = "communications"
        OpenCustomerHistory(window.activeCustomerName)
    end)
    window.customerCommunicationsTab:Hide()

    window.customerCraftsTab = CreateFrame("Button", nil, window, "PanelTopTabButtonTemplate")
    window.customerCraftsTab:SetText("Crafts")
    window.customerCraftsTab:SetScript("OnClick", function()
        window.activeCustomerSubtab = "crafts"
        OpenCustomerHistory(window.activeCustomerName, false)
    end)
    window.customerCraftsTab:Hide()

    -- Top-right OrderScout shortcut removed; OrderScout settings live under the Chat workspace tabs.
    window.optionsButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    window.optionsButton:SetSize(96, 22)
    window.optionsButton:Hide()

    -- Active lead cleanup is automatic; no manual clear button is shown.
    window.clearButton = nil


    window.count:ClearAllPoints()
    window.count:SetPoint("RIGHT", window, "TOPRIGHT", -160, -30)
    window.count:Hide()


    window.scroll = CreateFrame("ScrollFrame", nil, window.BearMinimumContentPane or window, "UIPanelScrollFrameTemplate")
    window.scroll:SetPoint("TOPLEFT", window.BearMinimumContentPane or window, "TOPLEFT", 0, 0)
    window.scroll:SetPoint("BOTTOMRIGHT", window.BearMinimumContentPane or window, "BOTTOMRIGHT", 0, 0)
    window.scroll:EnableMouseWheel(true)
    window.scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 36
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)
    COS_StyleNativeScrollFrame(window.scroll, window.BearMinimumContentPane or window, 2, -2, 2)

    window.scrollContent = CreateFrame("Frame", nil, window.scroll)
    window.scrollContent:SetSize(COS_MAIN_WINDOW_WIDTH, COS_MAIN_SCROLL_CONTENT_HEIGHT)
    COS_SetStableScrollChild(window.scroll, window.scrollContent, 1)

    window:SetScript("OnShow", function()
        if InCombatLockdown and InCombatLockdown() then
            window.BearMinimumCombatVisibilityChanged = true
            return
        end
        local explicitRoutePending = window.BearMinimumExplicitWorkspaceRoutePending == true
        window.BearMinimumExplicitWorkspaceRoutePending = nil
        COS_SetEnterFocusOverride(window, true)
        COS_RaiseBearMinimumWindow(window)
        window.activeWorkspace = window.activeWorkspace or "communications"
        if not explicitRoutePending then
            if window.activeWorkspace == "contacts" then
                COS_ShowContactsWorkspace()
            elseif window.activeWorkspace == "history" and window.activeCustomerName then
                OpenCustomerHistory(window.activeCustomerName, (window.activeCustomerSubtab or "communications") ~= "crafts")
            elseif window.activeWorkspace == "craftcache" then
                COS_ShowCraftCacheWorkspace(window.activeCraftCacheTab or "Bags")
            else
                COS_ShowChatWorkspace(nil, true)
            end
        end
        COS_SetBearMinimumPortrait(window)
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                COS_SetBearMinimumPortrait(window)
            end)
        end
        COS_UpdateStableScrollChildWidth(window.scroll)
        UpdateWindowStatus()
        if not explicitRoutePending and window.activeWorkspace == "communications" then
            local subtab = window.activeCommunicationSubtab or "chat"
            if subtab == "scanner" then
                COS_ShowScannerWorkspace()
            elseif subtab == "spamGuard" then
                COS_ShowSpamGuardWorkspace()
            elseif subtab == "briskReply" then
                COS_ShowBriskReplyWorkspace()
            else
                COS_ShowCommunicationsWorkspace()
            end
        end
    end)

    window:SetScript("OnHide", function()
        if InCombatLockdown and InCombatLockdown() then
            window.BearMinimumCombatVisibilityChanged = true
            return
        end
        COS_SetEnterFocusOverride(window, false)
        if window.BearMinimumAuctionHouseLifecycleActive and CCACHE_CloseAuctionHouseInteractionFromBearMinimum then
            CCACHE_CloseAuctionHouseInteractionFromBearMinimum()
        end
        if COS_HidePlayerContextMenu then
            COS_HidePlayerContextMenu()
        end
        COS_HideItemRoutingPanels()
    end)


    COS_ShowChatWorkspace(nil, true)

    return window
end

function BearMinimum_OrderScout_RefreshLeadsWindow()
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    if window then
        UpdateWindowStatus()
    end

    local refreshed = false
    if window and window:IsShown() and window.activeWorkspace == "communications" and (window.activeCommunicationSubtab or "chat") == "chat" and BearMinimum_OrderScout_RefreshOpenChatWorkspace then
        refreshed = BearMinimum_OrderScout_RefreshOpenChatWorkspace(window.activeCustomerName) and true or false
    end

    if not refreshed and BearMinimum_OrderScout_RefreshChatBadges then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
end


function BearMinimum_OrderScout_OpenOrderScoutTab()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowScannerWorkspace()
    end)
end

function BearMinimum_OrderScout_OpenSpamGuardTab()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowSpamGuardWorkspace()
    end)
end

function BearMinimum_OrderScout_OpenBriskReplyTab()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowBriskReplyWorkspace()
    end)
end

function BearMinimum_OrderScout_PrepareCraftCacheBagsForCombat()
    if InCombatLockdown and InCombatLockdown() then return nil end
    CreateWindow()
    if not window then return nil end
    window.activeWorkspace = "craftcache"
    window.activeCraftCacheTab = "Bags"
    COS_ShowCraftCacheWorkspace("Bags")
    return window
end

function BearMinimum_OrderScout_GetBearMinimumWindow()
    return window
end

function BearMinimum_OrderScout_ReconcileCraftCacheCombatVisibility()
    if InCombatLockdown and InCombatLockdown() then return false end
    if not window then return false end
    local scriptName = window:IsShown() and "OnShow" or "OnHide"
    local handler = window:GetScript(scriptName)
    window.BearMinimumCombatVisibilityChanged = nil
    if type(handler) == "function" then handler(window) end
    if not window:IsShown() then
        BearMinimum_OrderScout_PrepareCraftCacheBagsForCombat()
    end
    return true
end

function BearMinimum_OrderScout_OpenCraftCacheTab(tabName)
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        local targetTab = tabName or "Bags"
        window.activeWorkspace = "craftcache"
        window.activeCraftCacheTab = targetTab
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowCraftCacheWorkspace(targetTab)
    end)
end

function BearMinimum_OrderScout_ToggleCraftCacheTab(tabName)
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if window:IsShown() and window.activeWorkspace == "craftcache" then
            COS_HideBearMinimumWindow(window)
            return
        end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowCraftCacheWorkspace(tabName or "Bags")
    end)
end

function BearMinimum_OrderScout_IsCraftCacheTabOpen()
    return window and window:IsShown() and window.activeWorkspace == "craftcache" or false
end

function BearMinimum_OrderScout_CloseCraftCacheTab()
    if InCombatLockdown and InCombatLockdown() then
        COS_RunOrDeferWindowAction(function() BearMinimum_OrderScout_CloseCraftCacheTab() end)
        return false
    end
    if window and window:IsShown() and window.activeWorkspace == "craftcache" then
        COS_HideBearMinimumWindow(window)
        return true
    end
    if CCACHE_HideBearMinimumPanel then CCACHE_HideBearMinimumPanel() end
    return false
end

function BearMinimum_OrderScout_OpenCraftCacheTabForAuctionHouse()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not window.BearMinimumAuctionHouseLifecycleActive then
            window.BearMinimumAuctionHouseLifecycleActive = true
            window.BearMinimumAuctionHouseAutoOpened = not window:IsShown()
            window.BearMinimumAuctionHousePreviousWorkspace = window.activeWorkspace
            window.BearMinimumAuctionHousePreviousCraftCacheTab = window.activeCraftCacheTab
        end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowCraftCacheWorkspace("Auction")
        if COS_PositionBearMinimumAuctionHouseFallbackSoon then
            COS_PositionBearMinimumAuctionHouseFallbackSoon(window)
        end
    end)
end

function BearMinimum_OrderScout_ReanchorAuctionHouseBearMinimumWindow()
    if InCombatLockdown and InCombatLockdown() then return false end
    if not (window and window.BearMinimumAuctionHouseLifecycleActive and window:IsShown()) then
        return false
    end
    if COS_PositionBearMinimumAuctionHouseFallbackSoon then
        COS_PositionBearMinimumAuctionHouseFallbackSoon(window)
        return true
    end
    return false
end

function BearMinimum_OrderScout_CloseCraftCacheTabForAuctionHouse()
    if InCombatLockdown and InCombatLockdown() then
        COS_RunOrDeferWindowAction(function() BearMinimum_OrderScout_CloseCraftCacheTabForAuctionHouse() end)
        return false
    end
    if not window or not window.BearMinimumAuctionHouseLifecycleActive then return false end
    local autoOpened = window.BearMinimumAuctionHouseAutoOpened == true
    local previousWorkspace = window.BearMinimumAuctionHousePreviousWorkspace
    local previousCraftCacheTab = window.BearMinimumAuctionHousePreviousCraftCacheTab
    window.BearMinimumAuctionHouseLifecycleActive = nil
    window.BearMinimumAuctionHouseAutoOpened = nil
    window.BearMinimumAuctionHousePreviousWorkspace = nil
    window.BearMinimumAuctionHousePreviousCraftCacheTab = nil
    if autoOpened and window:IsShown() and window.activeWorkspace == "craftcache" then
        COS_HideBearMinimumWindow(window)
        return true
    end
    if window:IsShown() and window.activeWorkspace == "craftcache" and previousWorkspace == "craftcache" then
        COS_ShowCraftCacheWorkspace(previousCraftCacheTab or "Bags")
    end
    return false
end

function BearMinimum_OrderScout_OpenSocialTab()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        local unreadName = COS_GetNewestUnreadConversationName()
        if not window:IsShown() then
            window.BearMinimumExplicitWorkspaceRoutePending = true
        end
        if not COS_ShowBearMinimumWindow(window) then
            window.BearMinimumExplicitWorkspaceRoutePending = nil
            return
        end
        window.BearMinimumExplicitWorkspaceRoutePending = nil
        COS_ShowChatWorkspace(unreadName ~= "" and unreadName or nil, unreadName == "")
    end)
end

function BearMinimum_OrderScout_OpenChatTab(customerName)
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not window:IsShown() then
            window.BearMinimumExplicitWorkspaceRoutePending = true
        end
        if not COS_ShowBearMinimumWindow(window) then
            window.BearMinimumExplicitWorkspaceRoutePending = nil
            return
        end
        window.BearMinimumExplicitWorkspaceRoutePending = nil
        COS_ShowChatWorkspace(customerName, COS_ChatTrim(customerName or "") == "")
    end)
end

function BearMinimum_OrderScout_ToggleChatTab()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if window:IsShown() and COS_IsChatWorkspaceOpen() then
            COS_HideBearMinimumWindow(window)
            return
        end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowChatWorkspace(nil, true)
    end)
end

function BearMinimum_OrderScout_IsChatTabOpen()
    return COS_IsChatWorkspaceOpen() and true or false
end

function BearMinimum_OrderScout_OpenLeadsWindow()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if not COS_ShowBearMinimumWindow(window) then return end
        COS_ShowChatWorkspace(nil, true)
    end)
end

function BearMinimum_OrderScout_ToggleLeadsWindow()
    COS_RunOrDeferWindowAction(function()
        CreateWindow()
        if not window then return end
        if window:IsShown() then
            COS_HideBearMinimumWindow(window)
        else
            if not COS_ShowBearMinimumWindow(window) then return end
            COS_ShowChatWorkspace(nil, true)
        end
    end)
end

