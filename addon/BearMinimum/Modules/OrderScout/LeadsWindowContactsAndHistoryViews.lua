-- BearMinimum OrderScout Contacts & Customer History view builders.
-- Split out of LeadsWindow.lua (COS_EnsureContactsView, COS_EnsureCustomerHistoryView).

function BearMinimum_LeadsWindow_BindContactsAndHistoryViews(ctx)
    local BearMinimum_OrderScout_RefreshContactsView = ctx.RefreshContactsView
    local COS_RefreshSocialStatusControls = ctx.RefreshSocialStatusControls
    local COS_SetChatListMode = ctx.SetChatListMode
    local COS_AddActiveCustomerAsFriend = ctx.AddActiveCustomerAsFriend
    local COS_CustomerReplyDraftKey = ctx.CustomerReplyDraftKey
    local COS_IsBearMinimumPlayerContextClick = ctx.IsBearMinimumPlayerContextClick
    local COS_PlayerContextMenuSentence = ctx.PlayerContextMenuSentence
    local COS_RefreshBadgeMenu = ctx.RefreshBadgeMenu
    local COS_SetCustomerIgnoredFromBearMinimum = ctx.SetCustomerIgnoredFromBearMinimum
    local COS_ShowCommunicationsWorkspace = ctx.ShowCommunicationsWorkspace
    local customerReplyDrafts = ctx.customerReplyDrafts
    local COS_EnsureContactsView, COS_EnsureCustomerHistoryView

COS_EnsureContactsView = function()
    local window = ctx.getWindow()
    if not window or window.contactsView then
        return
    end

    local view = CreateFrame("Frame", nil, window.BearMinimumContentPane or window)
    view:SetFrameStrata(window:GetFrameStrata())
    view:SetFrameLevel((window:GetFrameLevel() or 1) + 20)
    window.contactsView = view

    local title = view:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -14)
    title:SetText("")
    title:SetTextColor(1, 0.82, 0, 1)
    title:SetJustifyH("LEFT")
    view.title = title

    local searchBox = CreateFrame("EditBox", nil, view, "InputBoxTemplate")
    searchBox:SetAutoFocus(false)
    searchBox:SetHeight(22)
    searchBox:SetWidth(280)
    searchBox:SetPoint("BOTTOMRIGHT", view, "TOPRIGHT", -28, 6)
    searchBox:SetFrameStrata(window:GetFrameStrata())
    searchBox:SetFrameLevel((window:GetFrameLevel() or 1) + 95)
    searchBox:SetText(ctx.getContactsSearchText() or "")
    view.searchBox = searchBox

    local searchClearButton

    local chatsModeTab = CreateFrame("Button", nil, view, "PanelTopTabButtonTemplate")
    chatsModeTab:SetText("Chats")
    chatsModeTab:SetScript("OnClick", function()
        if COS_SetChatListMode then COS_SetChatListMode("chats") end
    end)
    view.chatsModeTab = chatsModeTab

    local friendsModeTab = CreateFrame("Button", nil, view, "PanelTopTabButtonTemplate")
    friendsModeTab:SetText("Friends")
    friendsModeTab:SetScript("OnClick", function()
        if COS_SetChatListMode then COS_SetChatListMode("friends") end
    end)
    view.friendsModeTab = friendsModeTab

    local benchListModeTab = CreateFrame("Button", nil, view, "PanelTopTabButtonTemplate")
    benchListModeTab:SetText("BenchList")
    benchListModeTab:SetScript("OnClick", function()
        if COS_SetChatListMode then COS_SetChatListMode("benchList") end
    end)
    view.benchListModeTab = benchListModeTab


    local socialStatusFrame = CreateFrame("Frame", "BearMinimumSocialStatusFrame", view)
    socialStatusFrame:SetSize(212, 46)
    view.socialStatusFrame = socialStatusFrame

    local socialStatusLabel = socialStatusFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    socialStatusLabel:SetPoint("TOPLEFT", socialStatusFrame, "TOPLEFT", 0, 0)
    socialStatusLabel:SetText("OrderScout")
    view.socialStatusLabel = socialStatusLabel

    local function SetSocialStatusButtonBackdrop(button, hover)
        if not button or not button.SetBackdropColor then
            return
        end

        if hover then
            button:SetBackdropColor(0.11, 0.10, 0.08, 0.92)
            button:SetBackdropBorderColor(0.95, 0.82, 0.32, 0.95)
        else
            button:SetBackdropColor(0.05, 0.045, 0.04, 0.86)
            button:SetBackdropBorderColor(0.42, 0.34, 0.18, 0.9)
        end
    end

    local function SetSocialStatusButtonText(button, label)
        if not button then
            return
        end

        label = label or "Available"
        if button.BearMinimumStatusText and type(button.BearMinimumStatusText.SetText) == "function" then
            button.BearMinimumStatusText:SetText(label)
        elseif type(button.SetText) == "function" then
            button:SetText(label)
        end

        local iconTexture = COS_GetSocialStatusIconTexture and COS_GetSocialStatusIconTexture() or nil
        if button.BearMinimumStatusIcon and iconTexture then
            button.BearMinimumStatusIcon:SetTexture(iconTexture)
            button.BearMinimumStatusIcon:Show()
        elseif button.BearMinimumStatusIcon then
            button.BearMinimumStatusIcon:Hide()
        end
    end

    local socialStatusButton = CreateFrame("Button", "BearMinimumSocialStatusButton", socialStatusFrame, "BackdropTemplate")
    socialStatusButton:SetSize(212, 23)
    socialStatusButton:SetPoint("TOPLEFT", socialStatusFrame, "TOPLEFT", 0, -17)
    if socialStatusButton.SetBackdrop then
        socialStatusButton:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 12,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        SetSocialStatusButtonBackdrop(socialStatusButton, false)
    end

    local socialStatusIcon = socialStatusButton:CreateTexture(nil, "OVERLAY")
    socialStatusIcon:SetSize(14, 14)
    socialStatusIcon:SetPoint("LEFT", socialStatusButton, "LEFT", 8, 0)
    socialStatusButton.BearMinimumStatusIcon = socialStatusIcon

    local socialStatusText = socialStatusButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    socialStatusText:SetPoint("LEFT", socialStatusIcon, "RIGHT", 5, 0)
    socialStatusText:SetPoint("RIGHT", socialStatusButton, "RIGHT", -27, 0)
    socialStatusText:SetJustifyH("LEFT")
    socialStatusText:SetWordWrap(false)
    socialStatusButton.BearMinimumStatusText = socialStatusText

    local socialStatusArrow = socialStatusButton:CreateTexture(nil, "OVERLAY")
    socialStatusArrow:SetSize(14, 14)
    socialStatusArrow:SetPoint("RIGHT", socialStatusButton, "RIGHT", -8, 0)
    socialStatusArrow:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
    socialStatusArrow:SetTexCoord(0.25, 0.75, 0.25, 0.75)
    socialStatusArrow:SetVertexColor(1, 0.82, 0, 0.95)
    socialStatusButton.BearMinimumDropDownArrow = socialStatusArrow

    local socialStatusHighlight = socialStatusButton:CreateTexture(nil, "HIGHLIGHT")
    socialStatusHighlight:SetTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
    socialStatusHighlight:SetBlendMode("ADD")
    socialStatusHighlight:SetAlpha(0.35)
    socialStatusHighlight:SetAllPoints(socialStatusButton)
    socialStatusButton.BearMinimumHighlight = socialStatusHighlight

    SetSocialStatusButtonText(socialStatusButton, COS_GetSocialStatusHeaderText and COS_GetSocialStatusHeaderText() or "Available")
    socialStatusButton:SetScript("OnClick", function(self)
        if COS_ToggleSocialStatusMenu then
            COS_ToggleSocialStatusMenu(self)
        end
    end)
    socialStatusButton:SetScript("OnEnter", function(self)
        SetSocialStatusButtonBackdrop(self, true)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local title, desc, broadcast = nil, nil, nil
            if COS_GetSocialStatusTooltipLines then
                title, desc, broadcast = COS_GetSocialStatusTooltipLines()
            end
            GameTooltip:SetText(title or (COS_GetSocialStatusTooltipText and COS_GetSocialStatusTooltipText()) or "OrderScout Status")
            if desc and desc ~= "" then GameTooltip:AddLine(desc, 0.75, 0.75, 0.75, true) end
            if broadcast and broadcast ~= "" then GameTooltip:AddLine("Broadcast: " .. broadcast, 1, 0.82, 0, true) end
            GameTooltip:AddLine("Click to change status.", 0.75, 0.75, 0.75, true)
            GameTooltip:Show()
        end
    end)
    socialStatusButton:SetScript("OnLeave", function(self)
        SetSocialStatusButtonBackdrop(self, false)
        if GameTooltip then GameTooltip:Hide() end
    end)
    socialStatusButton:SetScript("OnMouseDown", function(self)
        if self.BearMinimumStatusIcon then
            self.BearMinimumStatusIcon:ClearAllPoints()
            self.BearMinimumStatusIcon:SetPoint("LEFT", self, "LEFT", 9, -1)
        end
        if self.BearMinimumStatusText then
            self.BearMinimumStatusText:ClearAllPoints()
            self.BearMinimumStatusText:SetPoint("LEFT", self.BearMinimumStatusIcon, "RIGHT", 6, -1)
            self.BearMinimumStatusText:SetPoint("RIGHT", self, "RIGHT", -26, -1)
        end
        if self.BearMinimumDropDownArrow then
            self.BearMinimumDropDownArrow:ClearAllPoints()
            self.BearMinimumDropDownArrow:SetPoint("RIGHT", self, "RIGHT", -7, -1)
        end
    end)
    socialStatusButton:SetScript("OnMouseUp", function(self)
        if self.BearMinimumStatusIcon then
            self.BearMinimumStatusIcon:ClearAllPoints()
            self.BearMinimumStatusIcon:SetPoint("LEFT", self, "LEFT", 8, 0)
        end
        if self.BearMinimumStatusText then
            self.BearMinimumStatusText:ClearAllPoints()
            self.BearMinimumStatusText:SetPoint("LEFT", self.BearMinimumStatusIcon, "RIGHT", 5, 0)
            self.BearMinimumStatusText:SetPoint("RIGHT", self, "RIGHT", -27, 0)
        end
        if self.BearMinimumDropDownArrow then
            self.BearMinimumDropDownArrow:ClearAllPoints()
            self.BearMinimumDropDownArrow:SetPoint("RIGHT", self, "RIGHT", -8, 0)
        end
    end)
    view.socialStatusButton = socialStatusButton

    COS_RefreshSocialStatusControls = function()
        local contactsView = window and window.contactsView or nil
        if not contactsView or not contactsView.socialStatusButton then
            return
        end
        SetSocialStatusButtonText(contactsView.socialStatusButton, COS_GetSocialStatusHeaderText and COS_GetSocialStatusHeaderText() or "Available")
    end
    _G.COS_RefreshSocialStatusControls = COS_RefreshSocialStatusControls

    socialStatusFrame:SetScript("OnShow", function()
        if COS_RequestSocialStatusRefresh then
            COS_RequestSocialStatusRefresh()
        elseif COS_RefreshSocialStatusControls then
            COS_RefreshSocialStatusControls()
        end
    end)

    searchBox:SetScript("OnTextChanged", function(self)
        ctx.setContactsSearchText(string.lower(BearMinimum.Trim and BearMinimum.Trim(self:GetText() or "") or tostring(self:GetText() or "")))
        if BearMinimum_OrderScout_RefreshContactsView then
            BearMinimum_OrderScout_RefreshContactsView()
        end
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    searchClearButton = BearMinimum_ApplyTextEntryStyle(searchBox, "Search contacts", function()
        ctx.setContactsSearchText("")
        if BearMinimum_OrderScout_RefreshContactsView then
            BearMinimum_OrderScout_RefreshContactsView()
        end
    end)
    view.searchClearButton = searchClearButton

    local description = view:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    description:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -12)
    description:SetPoint("RIGHT", view, "RIGHT", -12, 0)
    description:SetJustifyH("LEFT")
    description:SetText("")
    view.description = description
    view.emptyText = description

    local line = view:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -18)
    line:SetPoint("RIGHT", view, "RIGHT", -12, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    view.line = line

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, 0)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 36
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)
    COS_StyleNativeScrollFrame(scroll, window.BearMinimumContentPane or window, 2, -2, 2)
    view.scroll = scroll

    local listContent = CreateFrame("Frame", nil, scroll)
    listContent:SetSize(COS_MAIN_WINDOW_WIDTH - 60, 520)
    COS_SetStableScrollChild(scroll, listContent, COS_MAIN_WINDOW_WIDTH - 60)
    view.listContent = listContent

end

COS_EnsureCustomerHistoryView = function()
    local window = ctx.getWindow()
    if not window or window.customerHistoryView then
        return
    end

    local view = CreateFrame("Frame", nil, window.BearMinimumContentPane or window)
    view:SetFrameStrata(window:GetFrameStrata())
    view:SetFrameLevel((window:GetFrameLevel() or 1) + 22)
    window.customerHistoryView = view

    local title = view:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -14)
    title:SetPoint("RIGHT", view, "RIGHT", -284, 0)
    title:SetJustifyH("LEFT")
    title:SetTextColor(1, 0.82, 0, 1)
    view.title = title

    local titleClickOverlay = CreateFrame("Button", nil, view)
    titleClickOverlay:SetFrameLevel((view:GetFrameLevel() or 1) + 80)
    titleClickOverlay:SetPoint("TOPLEFT", title, "TOPLEFT", 0, 2)
    titleClickOverlay:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT", 0, -2)
    titleClickOverlay:EnableMouse(true)
    if titleClickOverlay.RegisterForClicks then
        titleClickOverlay:RegisterForClicks("AnyUp")
    end
    titleClickOverlay:SetScript("OnEnter", function(self)
        if GameTooltip and window and window.activeCustomerName and window.activeCustomerName ~= "" then
            local record = COS_GetCustomerRecord and COS_GetCustomerRecord(window.activeCustomerName) or nil
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR_LEFT")
            GameTooltip:SetText("Player Actions")
            if COS_IsBNetHistoryRecord(record, nil, window.activeCustomerName) then
                local bnetFullName = COS_GetBNetGameFullName(record, nil)
                GameTooltip:AddLine("BNet friend: " .. COS_GetBNetDisplayName(record, nil, window.activeCustomerName), 0.75, 0.75, 0.75, true)
                if bnetFullName ~= "" then
                    GameTooltip:AddLine("Character: " .. bnetFullName, 0.75, 0.75, 0.75, true)
                else
                    GameTooltip:AddLine("Current WoW character is not available.", 0.85, 0.65, 0.35, true)
                end
            end
            GameTooltip:AddLine(COS_PlayerContextMenuSentence(), 0.75, 0.75, 0.75, true)
            GameTooltip:Show()
        end
    end)
    titleClickOverlay:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    titleClickOverlay:SetScript("OnMouseUp", function(self, button)
        local activeName = window and window.activeCustomerName or ""
        local record = COS_GetCustomerRecord and COS_GetCustomerRecord(activeName) or nil
        if COS_IsBearMinimumPlayerContextClick(button) and COS_OpenPlayerContextMenu then
            COS_OpenPlayerContextMenu(self, { name = activeName, record = record, source = "chat" })
        end
    end)
    view.titleClickOverlay = titleClickOverlay

    local backButton = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    backButton:SetSize(82, 22)
    backButton:SetPoint("TOPRIGHT", view, "TOPRIGHT", -12, -10)
    backButton:SetText("Back")
    backButton:SetScript("OnClick", function()
        COS_ShowCommunicationsWorkspace()
    end)
    view.backButton = backButton

    local ignoreButton = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    ignoreButton:SetSize(74, 22)
    ignoreButton:SetPoint("RIGHT", backButton, "LEFT", -8, 0)
    ignoreButton:SetText("Ignore")
    ignoreButton:SetScript("OnClick", function()
        local target = window and window.activeCustomerName or ""
        local ignored = COS_IsBearMinimumCustomerIgnored and COS_IsBearMinimumCustomerIgnored(target) or false
        if COS_SetCustomerIgnoredFromBearMinimum(target, not ignored) then
            if BearMinimum_OrderScout_RefreshCustomerHistoryView then
                BearMinimum_OrderScout_RefreshCustomerHistoryView(target)
            end
        end
    end)
    view.ignoreButton = ignoreButton
    ignoreButton:Hide()

    local addFriendButton = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    addFriendButton:SetSize(86, 22)
    addFriendButton:SetPoint("RIGHT", ignoreButton, "LEFT", -8, 0)
    addFriendButton:SetText("Add Friend")
    addFriendButton:SetScript("OnClick", COS_AddActiveCustomerAsFriend)
    view.addFriendButton = addFriendButton
    addFriendButton:Hide()

    local badgeButton = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    badgeButton:SetSize(74, 22)
    badgeButton:SetPoint("RIGHT", addFriendButton, "LEFT", -8, 0)
    badgeButton:SetText("Badges")
    view.badgeButton = badgeButton
    badgeButton:Hide()

    local badgeMenu = CreateFrame("Frame", nil, view, BackdropTemplateMixin and "BackdropTemplate" or nil)
    badgeMenu:SetPoint("TOPRIGHT", badgeButton, "BOTTOMRIGHT", 0, -4)
    badgeMenu:SetSize(128, 24)
    badgeMenu:SetFrameStrata(window:GetFrameStrata())
    badgeMenu:SetFrameLevel((window:GetFrameLevel() or 1) + 130)
    if badgeMenu.SetBackdrop then
        badgeMenu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        badgeMenu:SetBackdropColor(0.03, 0.03, 0.03, 0.95)
        badgeMenu:SetBackdropBorderColor(0.42, 0.36, 0.18, 0.95)
    end
    badgeMenu:Hide()
    view.badgeMenu = badgeMenu
    view.badgeMenuRows = {}
    badgeButton:SetScript("OnClick", function()
        if badgeMenu:IsShown() then
            badgeMenu:Hide()
            return
        end
        if COS_RefreshBadgeMenu then
            COS_RefreshBadgeMenu()
        end
        badgeMenu:Show()
    end)

    local briskReplyButton = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    briskReplyButton:SetSize(112, 22)
    briskReplyButton:SetPoint("RIGHT", backButton, "LEFT", -8, 0)
    briskReplyButton:SetText("BriskReplies")
    view.briskReplyButton = briskReplyButton

    local menu = CreateFrame("Frame", nil, view, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menu:SetPoint("TOPRIGHT", briskReplyButton, "BOTTOMRIGHT", 0, -4)
    menu:SetSize(184, 24)
    menu:SetFrameStrata(window:GetFrameStrata())
    menu:SetFrameLevel((window:GetFrameLevel() or 1) + 130)
    if menu.SetBackdrop then
        menu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        menu:SetBackdropColor(0.03, 0.03, 0.03, 0.95)
        menu:SetBackdropBorderColor(0.42, 0.36, 0.18, 0.95)
    end
    menu:Hide()
    view.briskReplyMenu = menu
    view.briskReplyMenuRows = {}

    local function ClearBriskReplyMenuRows()
        for _, row in ipairs(view.briskReplyMenuRows or {}) do
            row:Hide()
            row:SetParent(nil)
        end
        wipe(view.briskReplyMenuRows)
    end

    local function RefreshBriskReplyMenu()
        ClearBriskReplyMenuRows()

        local db = CBR_DB and CBR_DB() or nil
        local replies = db and db.replies or {}
        local previousRow
        local rowCount = 0

        for _, reply in ipairs(replies) do
            local hideFromQuickSend = false
            if reply and reply.heading and COS_IsSmartCraftReplyHeadingHiddenFromQuickSend then
                hideFromQuickSend = COS_IsSmartCraftReplyHeadingHiddenFromQuickSend(reply.heading) and true or false
            end

            if reply and reply.heading and reply.body and reply.body ~= "" and not hideFromQuickSend then
                rowCount = rowCount + 1
                local row = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
                row:SetSize(168, 22)
                if previousRow then
                    row:SetPoint("TOPLEFT", previousRow, "BOTTOMLEFT", 0, -2)
                else
                    row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8)
                end
                row:SetText(CBR_DisplayHeading and CBR_DisplayHeading(reply.heading) or (reply.heading or "Reply"))
                row:SetScript("OnClick", function()
                    local target = window and window.activeCustomerName or ""
                    if not COS_SendHistoryReply then
                        if BearMinimum and BearMinimum.Print then
                            BearMinimum.Print("OrderScout Chat: reply sender is unavailable; no whisper sent.")
                        end
                        return
                    end
                    if COS_SendHistoryReply(target, reply.body or "") then
                        if COS_HandleBriskReplySent then COS_HandleBriskReplySent(reply, target) end
                        menu:Hide()
                        if BearMinimum_OrderScout_RefreshCustomerHistoryView and C_Timer and C_Timer.After then
                            C_Timer.After(0.1, function()
                                BearMinimum_OrderScout_RefreshCustomerHistoryView(target)
                            end)
                        elseif BearMinimum_OrderScout_RefreshCustomerHistoryView then
                            BearMinimum_OrderScout_RefreshCustomerHistoryView(target)
                        end
                    end
                end)
                view.briskReplyMenuRows[#view.briskReplyMenuRows + 1] = row
                previousRow = row
            end
        end

        menu:SetHeight(math.max(24, (rowCount * 24) + 14))
    end

    briskReplyButton:SetScript("OnClick", function()
        if menu:IsShown() then
            menu:Hide()
            return
        end

        RefreshBriskReplyMenu()
        menu:Show()
    end)

    view:SetScript("OnHide", function()
        if view.briskReplyMenu then
            view.briskReplyMenu:Hide()
        end
        if view.badgeMenu then
            view.badgeMenu:Hide()
        end
    end)

    local summary = view:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    summary:SetPoint("RIGHT", view, "RIGHT", -12, 0)
    summary:SetJustifyH("LEFT")
    view.summary = summary

    local line = view:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -6)
    line:SetPoint("RIGHT", view, "RIGHT", -12, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    view.line = line

    local replyBar = CreateFrame("Frame", nil, view)
    replyBar:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", 12, 10)
    replyBar:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -12, 10)
    replyBar:SetHeight(30)
    view.replyBar = replyBar

    local replyBox = CreateFrame("EditBox", nil, replyBar, "InputBoxTemplate")
    replyBox:SetAutoFocus(false)
    if replyBox.SetMultiLine then
        replyBox:SetMultiLine(false)
    end
    if replyBox.SetTextInsets then
        replyBox:SetTextInsets(8, 8, 0, 0)
    end
    replyBox:SetFontObject("GameFontHighlightSmall")
    replyBox:SetPoint("LEFT", replyBar, "LEFT", 0, 0)
    replyBox:SetPoint("RIGHT", replyBar, "RIGHT", -92, 0)
    replyBox:SetHeight(22)
    replyBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    replyBox:SetScript("OnTextChanged", function(self)
        if self.bearMinimumSuppressDraftUpdate then
            return
        end

        local target = ""
        if self.GetAttribute then
            target = self:GetAttribute("customerName") or ""
        end
        if target == "" and window then
            target = window.activeCustomerName or ""
        end

        local key = COS_CustomerReplyDraftKey(target)
        if key ~= "" then
            customerReplyDrafts[key] = self:GetText() or ""
        end
    end)
    if COS_EnableCustomerReplyBoxItemLinks then
        COS_EnableCustomerReplyBoxItemLinks(replyBox)
    end
    view.replyBox = replyBox

    local sendButton = CreateFrame("Button", nil, replyBar, "UIPanelButtonTemplate")
    sendButton:SetSize(82, 22)
    sendButton:SetPoint("RIGHT", replyBar, "RIGHT", 0, 0)
    sendButton:SetText("Send")
    view.sendButton = sendButton

    local function SubmitReply()
        local target = ""
        if replyBox.GetAttribute then
            target = replyBox:GetAttribute("customerName") or ""
        end
        if target == "" and window then
            target = window.activeCustomerName or ""
        end

        local text = replyBox:GetText() or ""
        if not COS_SendHistoryReply then
            if BearMinimum and BearMinimum.Print then
                BearMinimum.Print("OrderScout Chat: reply sender is unavailable; no whisper sent.")
            end
            return
        end
        if COS_SendHistoryReply(target, text) then
            local key = COS_CustomerReplyDraftKey(target)
            if key ~= "" then
                customerReplyDrafts[key] = nil
            end
            replyBox.bearMinimumSuppressDraftUpdate = true
            replyBox:SetText("")
            replyBox.bearMinimumSuppressDraftUpdate = nil
            replyBox:ClearFocus()
        end
    end

    replyBox:SetScript("OnEnterPressed", SubmitReply)
    sendButton:SetScript("OnClick", SubmitReply)

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -6)
    scroll:SetPoint("BOTTOMRIGHT", replyBar, "TOPRIGHT", -6, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 36
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)
    view.scroll = scroll
    COS_StyleNativeScrollFrame(scroll, view, 2, -2, 2)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(COS_MAIN_WINDOW_WIDTH - 60, 360)
    COS_SetStableScrollChild(scroll, content, COS_MAIN_WINDOW_WIDTH - 60)
    view.listContent = content
end

    return COS_EnsureContactsView, COS_EnsureCustomerHistoryView
end
