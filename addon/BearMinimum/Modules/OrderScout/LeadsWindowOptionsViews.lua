-- BearMinimum OrderScout Communications Options view builders.
-- Split out of LeadsWindow.lua (Scanner, SpamGuard, BriskReply views).

function BearMinimum_LeadsWindow_BindOptionsViews(ctx)
    local COS_ChannelCheckSummary = ctx.ChannelCheckSummary
    local COS_CreateInputActionRow = ctx.CreateInputActionRow
    local COS_CreateInputOnlyRow = ctx.CreateInputOnlyRow
    local COS_CreateOptionsView = ctx.CreateOptionsView
    local COS_CreateOrderScoutIntroHeader = ctx.CreateOrderScoutIntroHeader
    local CreateCardRow = ctx.CreateCardRow
    local scannerRows = ctx.scannerRows
    local spamGuardRows = ctx.spamGuardRows
    local briskReplyRows = ctx.briskReplyRows
    local COS_EnsureScannerView, COS_EnsureSpamGuardView, COS_EnsureBriskReplyView

COS_EnsureScannerView = function()
    local view = COS_CreateOptionsView("scanner")
    if not view or view.built then return view end
    view.built = true

    local content = view.content
    local line = COS_CreateOrderScoutIntroHeader(content, view)

    local settingsRow = CreateFrame("Frame", nil, content)
    settingsRow:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -14)
    settingsRow:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    settingsRow:SetHeight(28)
    view.settingsRow = settingsRow

    local unrespondedOptions = {
        { label = "Never", seconds = 0 },
        { label = "30 seconds", seconds = 30 },
        { label = "1 minute", seconds = 60 },
        { label = "2 minutes", seconds = 2 * 60 },
        { label = "3 minutes", seconds = 3 * 60 },
        { label = "5 minutes", seconds = 5 * 60 },
    }
    local function FindOption(options, seconds, defaultSeconds)
        seconds = tonumber(seconds)
        if seconds == nil then seconds = defaultSeconds or 0 end
        for i, option in ipairs(options) do
            if option.seconds == seconds then return i end
        end
        for i, option in ipairs(options) do
            if option.seconds == defaultSeconds then return i end
        end
        return 1
    end
    local function OptionLabel(options, seconds, defaultSeconds)
        local option = options[FindOption(options, seconds, defaultSeconds)]
        return option and option.label or "Unknown"
    end
    local function InitExpirationDropdown(dropdown, options, defaultSeconds, getter, setter)
        if not dropdown or not UIDropDownMenu_Initialize then return end
        UIDropDownMenu_Initialize(dropdown, function(_, level)
            local currentIndex = FindOption(options, getter(), defaultSeconds)
            for i, option in ipairs(options) do
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                info.text = option.label
                info.checked = i == currentIndex
                info.func = function()
                    setter(option.seconds)
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    if view.Refresh then view.Refresh() end
                end
                if UIDropDownMenu_AddButton then
                    UIDropDownMenu_AddButton(info, level)
                end
            end
        end)
    end

    local unrespondedDropdown = CreateFrame("Frame", "BearMinimumOrderScoutLeadCleanupUnrespondedDropdown", settingsRow, "UIDropDownMenuTemplate")
    unrespondedDropdown:SetPoint("LEFT", settingsRow, "LEFT", -16, 0)
    if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(unrespondedDropdown, 182) end
    view.unrespondedDropdown = unrespondedDropdown

    InitExpirationDropdown(unrespondedDropdown, unrespondedOptions, 5 * 60, function()
        return COS_LeadsWindowDB().leadExpirationSeconds
    end, function(value)
        if COS_SetLeadExpirationSeconds then COS_SetLeadExpirationSeconds(value) else COS_LeadsWindowDB().leadExpirationSeconds = value end
    end)

    local soundDropdown = CreateFrame("Frame", "BearMinimumOrderScoutLeadSoundInlineDropdown", settingsRow, "UIDropDownMenuTemplate")
    soundDropdown:SetPoint("LEFT", unrespondedDropdown, "RIGHT", 24, 0)
    if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(soundDropdown, 158) end
    view.soundDropdown = soundDropdown

    if UIDropDownMenu_Initialize then
        UIDropDownMenu_Initialize(soundDropdown, function(_, level)
            local options = COS_GetLeadSoundOptions and COS_GetLeadSoundOptions() or {}
            local current = COS_GetLeadSoundKey and COS_GetLeadSoundKey() or "NONE"
            for _, option in ipairs(options) do
                local optionKey = option.key
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                info.text = option.label or optionKey
                info.checked = optionKey == current
                info.func = function()
                    if COS_SetLeadSoundKey then
                        COS_SetLeadSoundKey(optionKey)
                    else
                        COS_LeadsWindowDB().leadSoundKey = optionKey
                        COS_LeadsWindowDB().playLeadSound = optionKey ~= "NONE"
                    end
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    if view.Refresh then view.Refresh() end
                end
                if UIDropDownMenu_AddButton then
                    UIDropDownMenu_AddButton(info, level)
                end
            end
        end)
    end

    local previewButton = COS_CreateSmallButton(settingsRow, "Preview", 80, 24)
    previewButton:SetPoint("LEFT", soundDropdown, "RIGHT", 18, -1)
    previewButton:SetScript("OnClick", function()
        if COS_PreviewLeadSound and COS_GetLeadSoundKey then
            COS_PreviewLeadSound(COS_GetLeadSoundKey())
        end
    end)
    view.previewButton = previewButton


    local visualSuppression = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    visualSuppression:SetPoint("TOPLEFT", settingsRow, "BOTTOMLEFT", -4, -10)
    visualSuppression.Text:SetText("Hide BearMinimum-handled chat in Blizzard chat")
    visualSuppression:SetScript("OnClick", function(self)
        if COS_SetChatVisualSuppressionEnabled then
            COS_SetChatVisualSuppressionEnabled(self:GetChecked())
        else
            COS_LeadsWindowDB().visuallySuppressBearMinimumChat = self:GetChecked() and true or false
        end
        if view.Refresh then view.Refresh() end
    end)
    view.visualSuppression = visualSuppression

    local visualSuppressionNote = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    visualSuppressionNote:SetPoint("TOPLEFT", visualSuppression.Text, "BOTTOMLEFT", 0, -1)
    visualSuppressionNote:SetPoint("RIGHT", content, "RIGHT", -24, 0)
    visualSuppressionNote:SetHeight(28)
    visualSuppressionNote:SetJustifyH("LEFT")
    if visualSuppressionNote.SetJustifyV then visualSuppressionNote:SetJustifyV("TOP") end
    visualSuppressionNote:SetWordWrap(true)
    visualSuppressionNote:SetText("Keeps BearMinimum-handled messages out of Blizzard chat while still saving them in Social → Chats.")
    view.visualSuppressionNote = visualSuppressionNote

    local channelsTitle = content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    channelsTitle:SetPoint("TOPLEFT", visualSuppressionNote, "BOTTOMLEFT", 0, -14)
    channelsTitle:SetText("Scan Channels")
    view.channelChecks = {}

    local previousCheck
    for _, channelName in ipairs(COS_ChannelNames or { "Trade", "Services", "General", "LookingForGroup" }) do
        local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
        if previousCheck then
            cb:SetPoint("LEFT", previousCheck.Text, "RIGHT", 18, 0)
        else
            cb:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", -4, -4)
        end
        COS_SetChannelCheckLabel(cb, channelName)
        cb:SetScript("OnClick", function(self)
            if COS_SetChannelSelected then COS_SetChannelSelected(channelName, self:GetChecked()) else COS_LeadsWindowDB().channels[channelName] = self:GetChecked() and true or false end
        end)
        view.channelChecks[channelName] = cb
        previousCheck = cb
    end

    local keywordLabel = content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    keywordLabel:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", 0, -42)
    keywordLabel:SetText("Scan Keywords/Phrases")

    local inputRow, edit, add = COS_CreateInputActionRow(content, keywordLabel, 0, -8, "Keyword/Phrase", "Add", 80)
    view.keywordInputRow = inputRow
    view.keywordEdit = edit
    view.keywordAdd = add

    local errorText = content:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    errorText:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -2)
    errorText:SetText("")
    view.errorText = errorText

    local list = CreateFrame("Frame", nil, content)
    list:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -14)
    list:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    list:SetHeight(260)
    view.keywordList = list

    local function AddKeyword()
        local ok, reason
        if COS_AddKeyword then ok, reason = COS_AddKeyword(edit:GetText()) else ok = false end
        if ok then
            edit:SetText("")
            errorText:SetText("")
        elseif reason == "duplicate" then
            errorText:SetText("Keyword already exists")
        else
            errorText:SetText("Enter a keyword")
        end
        if view.Refresh then view.Refresh() end
    end
    edit:SetScript("OnEnterPressed", AddKeyword)
    add:SetScript("OnClick", AddKeyword)

    view.Refresh = function()
        local db = COS_LeadsWindowDB()
        if view.orderScoutStatusText then
            local scannerEnabled = COS_IsEnabled and COS_IsEnabled()
            view.orderScoutStatusText:SetText(scannerEnabled and "Currently On" or "Currently Off")
            view.orderScoutStatusText:SetTextColor(scannerEnabled and 0.1 or 1.0, scannerEnabled and 1.0 or 0.15, scannerEnabled and 0.1 or 0.15, 1)
        end
        if view.visualSuppression then
            if COS_IsChatVisualSuppressionEnabled then
                view.visualSuppression:SetChecked(COS_IsChatVisualSuppressionEnabled())
            else
                view.visualSuppression:SetChecked(db.visuallySuppressBearMinimumChat ~= false)
            end
        end
        if view.unrespondedDropdown and UIDropDownMenu_SetText then
            UIDropDownMenu_SetText(view.unrespondedDropdown, "Auto Cleanup Leads: " .. OptionLabel(unrespondedOptions, db.leadExpirationSeconds, 5 * 60))
        end
        if view.soundDropdown and UIDropDownMenu_SetText then
            UIDropDownMenu_SetText(view.soundDropdown, "Lead Sound: " .. (COS_GetLeadSoundLabel and COS_GetLeadSoundLabel(COS_GetLeadSoundKey and COS_GetLeadSoundKey() or "NONE") or "None"))
        end
        if previewButton and previewButton.SetEnabled and COS_GetLeadSoundKey then
            previewButton:SetEnabled(COS_GetLeadSoundKey() ~= "NONE")
        end
        for channelName, cb in pairs(view.channelChecks or {}) do
            cb:SetChecked(COS_IsChannelSelected and COS_IsChannelSelected(channelName) or (db.channels and db.channels[channelName]) or false)
        end
        COS_ClearGenericRows(scannerRows)
        local previousRow
        for _, keyword in ipairs(db.keywords or {}) do
            local row = CreateCardRow and CreateCardRow(view.keywordList, previousRow, 34) or CreateFrame("Frame", nil, view.keywordList)
            row:SetHeight(34)
            scannerRows[#scannerRows + 1] = row
            local text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            text:SetPoint("LEFT", row, "LEFT", 12, 0)
            text:SetPoint("RIGHT", row, "RIGHT", -100, 0)
            text:SetJustifyH("LEFT")
            text:SetText(keyword)
            local remove = COS_CreateSmallButton(row, "Remove", 80, 22)
            remove:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            remove:SetScript("OnClick", function()
                if COS_RemoveKeyword then COS_RemoveKeyword(keyword) end
                if view.Refresh then view.Refresh() end
            end)
            previousRow = row
        end
        view.keywordList:SetHeight(math.max(260, (#(db.keywords or {}) * 36) + 8))
        content:SetHeight(math.max(660, 290 + (#(db.keywords or {}) * 38)))
    end
    _G.COS_RefreshOrderScoutStatusHeader = function()
        if view and view.Refresh then
            view.Refresh()
        end
    end
    view.Refresh()
    return view
end

COS_EnsureSpamGuardView = function()
    local view = COS_CreateOptionsView("spamGuard")
    if not view or view.built then return view end
    view.built = true
    local content = view.content
    local enabled, _, line = COS_CreateOptionStatusHeader(content, "SpamGuard", "Filters selected chat channels using blocked keyword rules.", function(value)
        if CSG_SetEnabled then CSG_SetEnabled(value) else CSG_DB().enabled = value end
        if view.Refresh then view.Refresh() end
    end)
    view.enabled = enabled

    local channelTitle = content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    channelTitle:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 4, -14)
    channelTitle:SetText("Channels for new keyword")
    view.newChannels = {}
    local previousCheck
    for _, channelName in ipairs(CSG_ChannelNames or { "Trade", "Services", "General", "LookingForGroup" }) do
        local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
        if previousCheck then
            cb:SetPoint("LEFT", previousCheck.Text, "RIGHT", 18, 0)
        else
            cb:SetPoint("TOPLEFT", channelTitle, "BOTTOMLEFT", -4, -4)
        end
        COS_SetChannelCheckLabel(cb, channelName)
        cb:SetScript("OnClick", function(self)
            local db = CSG_DB and CSG_DB() or {}
            db.addChannels = db.addChannels or {}
            db.addChannels[channelName] = self:GetChecked() and true or false
        end)
        view.newChannels[channelName] = cb
        previousCheck = cb
    end

    local inputRow, edit, add = COS_CreateInputActionRow(content, channelTitle, 0, -42, "Keyword/Phrase", "Add", 80)
    view.keywordInputRow = inputRow
    view.keywordEdit = edit

    local errorText = content:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    errorText:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -2)
    errorText:SetText("")
    view.errorText = errorText

    local list = CreateFrame("Frame", nil, content)
    list:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -14)
    list:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    list:SetHeight(300)
    view.keywordList = list

    local function GetSpamGuardChannels()
        return CSG_ChannelNames or { "Trade", "Services", "General", "LookingForGroup" }
    end
    local function AnySelected(channels)
        for _, channelName in ipairs(GetSpamGuardChannels()) do
            if channels and channels[channelName] then return true end
        end
        return false
    end
    local function AddKeyword()
        local db = CSG_DB and CSG_DB() or {}
        db.addChannels = db.addChannels or {}
        local channels = {}
        for _, channelName in ipairs(GetSpamGuardChannels()) do channels[channelName] = db.addChannels[channelName] and true or false end
        local ok, reason = CSG_AddKeyword and CSG_AddKeyword(edit:GetText(), channels)
        if ok then
            edit:SetText("")
            errorText:SetText("")
        elseif reason == "duplicate" then
            errorText:SetText("Keyword already exists")
        elseif reason == "no_channels" or reason == "channels" or not AnySelected(channels) then
            errorText:SetText("Select at least one channel")
        else
            errorText:SetText("Enter a keyword")
        end
        if view.Refresh then view.Refresh() end
    end
    edit:SetScript("OnEnterPressed", AddKeyword)
    add:SetScript("OnClick", AddKeyword)

    view.Refresh = function()
        local db = CSG_DB and CSG_DB() or {}
        if enabled then COS_SetOptionStatusHeader(enabled, "SpamGuard", CSG_IsEnabled and CSG_IsEnabled() or false) end
        db.addChannels = db.addChannels or {}
        for channelName, cb in pairs(view.newChannels or {}) do cb:SetChecked(db.addChannels[channelName] and true or false) end
        COS_ClearGenericRows(spamGuardRows)
        local previousRow
        for _, item in ipairs(db.keywords or {}) do
            local keyword = CSG_GetKeywordText and CSG_GetKeywordText(item) or (item and item.text) or ""
            local row = CreateCardRow and CreateCardRow(view.keywordList, previousRow, 42) or CreateFrame("Frame", nil, view.keywordList)
            spamGuardRows[#spamGuardRows + 1] = row
            local text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            text:SetPoint("LEFT", row, "LEFT", 12, 7)
            text:SetPoint("RIGHT", row, "RIGHT", -100, 7)
            text:SetJustifyH("LEFT")
            text:SetText(keyword)
            local channelText = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            channelText:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -2)
            channelText:SetText(COS_ChannelCheckSummary(CSG_GetKeywordChannels and CSG_GetKeywordChannels(item) or (item and item.channels)))
            local remove = COS_CreateSmallButton(row, "Remove", 80, 22)
            remove:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            remove:SetScript("OnClick", function()
                if CSG_RemoveKeyword then CSG_RemoveKeyword(keyword) end
                if view.Refresh then view.Refresh() end
            end)
            previousRow = row
        end
        view.keywordList:SetHeight(math.max(300, (#(db.keywords or {}) * 44) + 8))
        content:SetHeight(math.max(620, 240 + (#(db.keywords or {}) * 46)))
    end
    view.Refresh()
    return view
end

COS_EnsureBriskReplyView = function()
    local view = COS_CreateOptionsView("briskReply")
    if not view or view.built then return view end
    view.built = true
    local content = view.content
    local enabled, _, line = COS_CreateOptionStatusHeader(content, "BriskReply", "Adds saved quick replies to customer Chat.", function(value)
        if CBR_SetEnabled then CBR_SetEnabled(value) else CBR_DB().enabled = value end
        if view.Refresh then view.Refresh() end
    end)
    view.enabled = enabled

    local headingRow, heading = COS_CreateInputOnlyRow(content, line, 4, -16, "Heading", 100)
    heading:SetMaxLetters(CBR_GetHeadingMaxLength and CBR_GetHeadingMaxLength() or 18)
    view.headingRow = headingRow
    view.heading = heading

    local bodyRow, body, add = COS_CreateInputActionRow(content, headingRow, 0, -8, "Text Body", "Save Reply", 100)
    body:SetMaxLetters(1000)
    view.bodyRow = bodyRow
    view.body = body

    local errorText = content:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    errorText:SetPoint("TOPLEFT", bodyRow, "BOTTOMLEFT", 0, -2)
    errorText:SetText("")
    view.errorText = errorText

    local smartRow = CreateFrame("Frame", nil, content)
    smartRow:SetHeight(214)
    smartRow:SetPoint("TOPLEFT", bodyRow, "BOTTOMLEFT", 0, -14)
    smartRow:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    view.smartCraftRow = smartRow

    local smartBg = smartRow:CreateTexture(nil, "BACKGROUND")
    smartBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    smartBg:SetPoint("TOPLEFT", smartRow, "TOPLEFT", 0, 0)
    smartBg:SetPoint("BOTTOMRIGHT", smartRow, "BOTTOMRIGHT", 0, 0)
    smartBg:SetColorTexture(COS_NATIVE_TABLE_LIST_R, COS_NATIVE_TABLE_LIST_G, COS_NATIVE_TABLE_LIST_B, 0.52)
    view.smartCraftBg = smartBg

    local smartTopLine = smartRow:CreateTexture(nil, "ARTWORK")
    smartTopLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    smartTopLine:SetPoint("TOPLEFT", smartRow, "TOPLEFT", 2, 0)
    smartTopLine:SetPoint("TOPRIGHT", smartRow, "TOPRIGHT", -2, 0)
    smartTopLine:SetHeight(1)
    smartTopLine:SetColorTexture(COS_NATIVE_TABLE_BORDER_R, COS_NATIVE_TABLE_BORDER_G, COS_NATIVE_TABLE_BORDER_B, 0.85)
    view.smartCraftTopLine = smartTopLine

    local smartBottomLine = smartRow:CreateTexture(nil, "ARTWORK")
    smartBottomLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    smartBottomLine:SetPoint("BOTTOMLEFT", smartRow, "BOTTOMLEFT", 2, 0)
    smartBottomLine:SetPoint("BOTTOMRIGHT", smartRow, "BOTTOMRIGHT", -2, 0)
    smartBottomLine:SetHeight(1)
    smartBottomLine:SetColorTexture(COS_NATIVE_TABLE_BORDER_R, COS_NATIVE_TABLE_BORDER_G, COS_NATIVE_TABLE_BORDER_B, 0.85)
    view.smartCraftBottomLine = smartBottomLine

    local smartEnabled = CreateFrame("CheckButton", nil, smartRow, "UICheckButtonTemplate")
    smartEnabled:SetPoint("TOPLEFT", smartRow, "TOPLEFT", -4, 4)
    smartEnabled.Text:SetText("")
    smartEnabled:SetScript("OnClick", function(self)
        if COS_SetSmartCraftAutoReplyEnabled then
            COS_SetSmartCraftAutoReplyEnabled(self:GetChecked() and true or false, true)
        end
        if view.Refresh then view.Refresh() end
    end)
    view.smartCraftEnabled = smartEnabled

    local smartTitle = smartRow:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    smartTitle:SetPoint("LEFT", smartEnabled, "RIGHT", 2, 0)
    smartTitle:SetJustifyH("LEFT")
    smartTitle:SetText("Smart Craft Reply Assist")
    view.smartCraftTitle = smartTitle

    local smartDefaultsButton = COS_CreateSmallButton(smartRow, "Create Defaults", 112, 22)
    smartDefaultsButton:SetPoint("TOPRIGHT", smartRow, "TOPRIGHT", -6, 2)
    smartDefaultsButton:SetScript("OnClick", function()
        if COS_CreateDefaultSmartCraftBriskReplies then
            COS_CreateDefaultSmartCraftBriskReplies()
        end
        if view.Refresh then view.Refresh() end
    end)
    view.smartCraftDefaultsButton = smartDefaultsButton
    local smartDesc = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartDesc:SetPoint("TOPLEFT", smartTitle, "BOTTOMLEFT", 0, -8)
    smartDesc:SetPoint("RIGHT", smartDefaultsButton, "LEFT", -12, 0)
    smartDesc:SetJustifyH("LEFT")
    smartDesc:SetText("|cff9cdcfeAvailable variables|r\n|cffffd200{items}|r  |cffffd200{customer}|r  |cffffd200{toons}|r  |cffffd200{professions}|r  |cffffd200{routing}|r  |cffffd200{craftreply}|r  |cffffd200{Bnet}|r")
    view.smartCraftDesc = smartDesc

    local smartFallbacks = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartFallbacks:SetPoint("TOPLEFT", smartDesc, "BOTTOMLEFT", 0, -8)
    smartFallbacks:SetPoint("RIGHT", smartRow, "CENTER", -18, 0)
    smartFallbacks:SetJustifyH("LEFT")
    smartFallbacks:SetSpacing(2)
    smartFallbacks:SetText("|cff9cdcfeCraft outcomes|r\n|cff70d67a• Crafter Found|r — tells the customer where to send the order.\n|cffffb347• No Crafter Found|r — no listed crafter matches.\n|cff9cdcfe• Need Item|r — asks which item they need crafted.")
    view.smartCraftFallbacks = smartFallbacks

    local smartAutomationDesc = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartAutomationDesc:SetPoint("TOPLEFT", smartRow, "TOP", 18, -48)
    smartAutomationDesc:SetPoint("RIGHT", smartRow, "RIGHT", -12, 0)
    smartAutomationDesc:SetJustifyH("LEFT")
    smartAutomationDesc:SetSpacing(2)
    smartAutomationDesc:SetText("|cff9cdcfeLead automations|r\n|cff9cdcfe• Follow-Up|r — latest lead follow-up only.\n|cffffd7a0• Send to Toon|r — repeats the correct destination.\n|cffffd7a0• Swap to Alt|r — when the customer says done or sent.\n|cffffd7a0• Thank You / Friend Thank You|r — completed order follow-up.\n|cffffd7a0• Close-Out|r — sends a final check-in and closes the lead.")
    view.smartCraftAutomationDesc = smartAutomationDesc

    local smartFreshStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartFreshStatus:SetPoint("BOTTOMLEFT", smartRow, "BOTTOMLEFT", 12, 64)
    smartFreshStatus:SetPoint("RIGHT", smartRow, "RIGHT", -12, 0)
    smartFreshStatus:SetJustifyH("LEFT")
    smartFreshStatus:SetSpacing(2)
    smartFreshStatus:SetText("|cff9cdcfeAssigned craft templates|r\n|cff70d67aCrafter Found:|r none\n|cffffb347No Crafter Found:|r none\n|cff9cdcfeNeed Item:|r none")
    view.smartCraftFreshStatus = smartFreshStatus

    local smartReturnStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartReturnStatus:SetPoint("TOPLEFT", smartFreshStatus, "BOTTOMLEFT", 0, -8)
    smartReturnStatus:SetPoint("RIGHT", smartRow, "RIGHT", -12, 0)
    smartReturnStatus:SetJustifyH("LEFT")
    smartReturnStatus:SetSpacing(2)
    smartReturnStatus:SetText("|cff9cdcfeAssigned lead templates|r\n|cff9cdcfeFollow-Up:|r none  |cff808080•|r  |cffffd7a0Send to Toon:|r none  |cff808080•|r  |cffffd7a0Swap to Alt:|r none\n|cffffd7a0Thank You:|r none  |cff808080•|r  |cffffd7a0Friend Thank You:|r none  |cff808080•|r  |cffffd7a0Close-Out:|r none")
    view.smartCraftReturnStatus = smartReturnStatus

    local smartCannotStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartCannotStatus:SetPoint("TOPLEFT", smartReturnStatus, "BOTTOMLEFT", 0, -3)
    smartCannotStatus:SetPoint("RIGHT", smartRow, "RIGHT", -8, 0)
    smartCannotStatus:SetJustifyH("LEFT")
    smartCannotStatus:SetText("")
    view.smartCraftCannotStatus = smartCannotStatus

    local smartNeedItemStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartNeedItemStatus:SetPoint("TOPLEFT", smartCannotStatus, "BOTTOMLEFT", 0, -3)
    smartNeedItemStatus:SetPoint("RIGHT", smartRow, "RIGHT", -8, 0)
    smartNeedItemStatus:SetJustifyH("LEFT")
    smartNeedItemStatus:SetText("|cff9cdcfeNeed Item|r=none")
    view.smartCraftNeedItemStatus = smartNeedItemStatus

    local smartFollowStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartFollowStatus:SetPoint("TOPLEFT", smartNeedItemStatus, "BOTTOMLEFT", 0, -3)
    smartFollowStatus:SetPoint("RIGHT", smartRow, "RIGHT", -8, 0)
    smartFollowStatus:SetJustifyH("LEFT")
    smartFollowStatus:SetText("|cff9cdcfeFollow-Up|r=none")
    view.smartCraftFollowStatus = smartFollowStatus

    local smartThankStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartThankStatus:SetPoint("TOPLEFT", smartFollowStatus, "BOTTOMLEFT", 0, -3)
    smartThankStatus:SetPoint("RIGHT", smartRow, "RIGHT", -8, 0)
    smartThankStatus:SetJustifyH("LEFT")
    smartThankStatus:SetText("|cffffd7a0Thank You|r=none")
    view.smartCraftThankStatus = smartThankStatus

    local smartCloseOutStatus = smartRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    smartCloseOutStatus:SetPoint("TOPLEFT", smartThankStatus, "BOTTOMLEFT", 0, -3)
    smartCloseOutStatus:SetPoint("RIGHT", smartRow, "RIGHT", -8, 0)
    smartCloseOutStatus:SetJustifyH("LEFT")
    smartCloseOutStatus:SetText("|cffffd7a0Close-Out Lead|r=none")
    view.smartCraftCloseOutStatus = smartCloseOutStatus

    local list = CreateFrame("Frame", nil, content)
    list:SetPoint("TOPLEFT", smartRow, "BOTTOMLEFT", 0, -8)
    list:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    list:SetHeight(300)
    view.replyList = list

    local function ClearReplyEditor()
        view.editingHeading = nil
        heading:SetText("")
        body:SetText("")
        errorText:SetText("")
        if add then add:SetText("Save Reply") end
    end

    local function ScrollReplyEditorIntoView()
        if not view.scroll or not view.scroll.SetVerticalScroll then return end
        view.scroll:SetVerticalScroll(0)
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if view and view.scroll and view.scroll.SetVerticalScroll then
                    view.scroll:SetVerticalScroll(0)
                end
            end)
        end
    end

    if heading and heading.SetScript then
        heading:SetScript("OnEditFocusGained", ScrollReplyEditorIntoView)
    end
    if body and body.SetScript then
        body:SetScript("OnEditFocusGained", ScrollReplyEditorIntoView)
    end

    local function AddReply()
        local newHeading = CBR_LimitHeading and CBR_LimitHeading(heading:GetText()) or CBR_Normalize(heading:GetText())
        local newBody = CBR_Normalize(body:GetText())

        if newHeading == "" then
            errorText:SetText("Enter a heading")
            return
        end

        if newBody == "" then
            errorText:SetText("Enter a text body")
            return
        end

        if view.editingHeading then
            local db = CBR_DB and CBR_DB() or {}
            local replies = db.replies or {}
            db.replies = replies
            local targetIndex

            for i, reply in ipairs(replies) do
                if reply.heading and reply.heading:lower() == view.editingHeading:lower() then
                    targetIndex = i
                    break
                end
            end

            for i, reply in ipairs(replies) do
                if i ~= targetIndex and reply.heading and reply.heading:lower() == newHeading:lower() then
                    errorText:SetText("Reply heading already exists")
                    return
                end
            end

            if targetIndex then
                local oldHeading = replies[targetIndex].heading
                replies[targetIndex].heading = newHeading
                replies[targetIndex].body = newBody
                if oldHeading and oldHeading:lower() ~= newHeading:lower() and COS_RenameSmartCraftReplyTemplateHeading then
                    COS_RenameSmartCraftReplyTemplateHeading(oldHeading, newHeading)
                end
            else
                table.insert(replies, { heading = newHeading, body = newBody })
            end

            table.sort(replies, function(a, b)
                return (a.heading or ""):lower() < (b.heading or ""):lower()
            end)

            ClearReplyEditor()
            if view.Refresh then view.Refresh() end
            return
        end

        local ok, reason = CBR_AddReply and CBR_AddReply(newHeading, newBody)
        if ok then
            ClearReplyEditor()
        elseif reason == "duplicate" then
            errorText:SetText("Reply heading already exists")
        elseif reason == "empty_body" then
            errorText:SetText("Enter a text body")
        else
            errorText:SetText("Enter a heading")
        end
        if view.Refresh then view.Refresh() end
    end
    heading:SetScript("OnEnterPressed", function(self) body:SetFocus() end)
    body:SetScript("OnEnterPressed", AddReply)
    add:SetScript("OnClick", AddReply)

    local function InitSmartRoleDropdown(dropdown, reply)
        if not dropdown then return end

        local function CurrentAssignment()
            if COS_GetSmartCraftReplyAssignmentForHeading then
                return COS_GetSmartCraftReplyAssignmentForHeading(reply and reply.heading or "")
            end
            return nil, nil
        end

        local function SetDropdownText()
            if not UIDropDownMenu_SetText then return end
            local _, roleLabel = CurrentAssignment()
            UIDropDownMenu_SetText(dropdown, roleLabel or "Quick Reply")
        end

        if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(dropdown, 172) end
        if UIDropDownMenu_Initialize then
            UIDropDownMenu_Initialize(dropdown, function(_, level)
                if level ~= 1 then return end

                local assignedRoleKey = CurrentAssignment()
                local blankInfo = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                blankInfo.text = "Quick Reply"
                blankInfo.checked = not assignedRoleKey
                blankInfo.func = function()
                    if COS_AssignSmartCraftReplyTemplateHeading then
                        COS_AssignSmartCraftReplyTemplateHeading("", reply and reply.heading or "")
                    elseif COS_ClearSmartCraftReplyTemplateAssignmentsForHeading then
                        COS_ClearSmartCraftReplyTemplateAssignmentsForHeading(reply and reply.heading or "")
                    end
                    if view.Refresh then view.Refresh() end
                end
                if UIDropDownMenu_AddButton then UIDropDownMenu_AddButton(blankInfo, level) end

                local roles = COS_GetSmartCraftReplyRoles and COS_GetSmartCraftReplyRoles() or {}
                for _, role in ipairs(roles) do
                    local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                    info.text = role.label
                    info.checked = assignedRoleKey == role.key
                    info.func = function()
                        if COS_AssignSmartCraftReplyTemplateHeading then
                            COS_AssignSmartCraftReplyTemplateHeading(role.key, reply and reply.heading or "")
                        elseif COS_SetSmartCraftReplyTemplateHeading then
                            COS_SetSmartCraftReplyTemplateHeading(role.key, reply and reply.heading or "")
                        end
                        if view.Refresh then view.Refresh() end
                    end
                    if UIDropDownMenu_AddButton then UIDropDownMenu_AddButton(info, level) end
                end
            end)
        end

        SetDropdownText()
    end

    view.Refresh = function()
        local db = CBR_DB and CBR_DB() or {}
        if enabled then COS_SetOptionStatusHeader(enabled, "BriskReply", CBR_IsEnabled and CBR_IsEnabled() or false) end
        if view.smartCraftEnabled then
            view.smartCraftEnabled:SetChecked((not COS_IsSmartCraftAutoReplyEnabled) or COS_IsSmartCraftAutoReplyEnabled())
        end
        COS_ClearGenericRows(briskReplyRows)

        local function SmartRoleSummary(roleKey)
            local heading, found = "", false
            if COS_GetSmartCraftReplyTemplateHeading then
                heading, found = COS_GetSmartCraftReplyTemplateHeading(roleKey)
            end
            if type(heading) ~= "string" then heading = "" end
            if heading ~= "" and found then
                return heading
            elseif heading ~= "" then
                return "missing " .. heading
            end
            return "none"
        end

        if view.smartCraftFreshStatus then
            view.smartCraftFreshStatus:SetText("|cff9cdcfeAssigned craft templates|r\n|cff70d67aCrafter Found:|r " .. SmartRoleSummary("craftFound") .. "\n|cffffb347No Crafter Found:|r " .. SmartRoleSummary("noCrafter") .. "\n|cff9cdcfeNeed Item:|r " .. SmartRoleSummary("noItem"))
        end
        if view.smartCraftReturnStatus then
            view.smartCraftReturnStatus:SetText("|cff9cdcfeAssigned lead templates|r\n|cff9cdcfeFollow-Up:|r " .. SmartRoleSummary("followUp") .. "  |cff808080•|r  |cffffd7a0Send to Toon:|r " .. SmartRoleSummary("correctToon") .. "  |cff808080•|r  |cffffd7a0Swap to Alt:|r " .. SmartRoleSummary("swapToAlt") .. "\n|cffffd7a0Thank You:|r " .. SmartRoleSummary("thankYou") .. "  |cff808080•|r  |cffffd7a0Friend Thank You:|r " .. SmartRoleSummary("thankYouFriend") .. "  |cff808080•|r  |cffffd7a0Close-Out:|r " .. SmartRoleSummary("closeOutLead"))
        end
        if view.smartCraftCannotStatus then view.smartCraftCannotStatus:SetText("") end
        if view.smartCraftNeedItemStatus then view.smartCraftNeedItemStatus:SetText("") end
        if view.smartCraftFollowStatus then view.smartCraftFollowStatus:SetText("") end
        if view.smartCraftThankStatus then view.smartCraftThankStatus:SetText("") end
        if view.smartCraftCloseOutStatus then view.smartCraftCloseOutStatus:SetText("") end

        local previousRow
        for index, reply in ipairs(db.replies or {}) do
            local row = CreateCardRow and CreateCardRow(view.replyList, previousRow, 72) or CreateFrame("Frame", nil, view.replyList)
            briskReplyRows[#briskReplyRows + 1] = row
            local h = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            h:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -8)
            h:SetPoint("RIGHT", row, "RIGHT", -330, 0)
            h:SetJustifyH("LEFT")
            h:SetText(CBR_DisplayHeading and CBR_DisplayHeading(reply.heading) or (reply.heading or ""))
            local b = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -4)
            b:SetPoint("RIGHT", row, "RIGHT", -330, 0)
            b:SetJustifyH("LEFT")
            b:SetText(reply.body or "")

            local remove = COS_CreateSmallButton(row, "Remove", 80, 22)
            remove:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -8)
            remove:SetScript("OnClick", function()
                if view.editingHeading and reply.heading and view.editingHeading:lower() == reply.heading:lower() then
                    ClearReplyEditor()
                end
                if COS_ClearSmartCraftReplyTemplateAssignmentsForHeading then
                    COS_ClearSmartCraftReplyTemplateAssignmentsForHeading(reply.heading or "")
                end
                if CBR_RemoveReply then CBR_RemoveReply(reply.heading) end
                if view.Refresh then view.Refresh() end
            end)

            local edit = COS_CreateSmallButton(row, "Edit", 80, 22)
            edit:SetPoint("TOPRIGHT", remove, "BOTTOMRIGHT", 0, -4)
            edit:SetScript("OnClick", function()
                view.editingHeading = reply.heading or ""
                heading:SetText(reply.heading or "")
                body:SetText(reply.body or "")
                errorText:SetText("")
                if add then add:SetText("Save Edit") end
                ScrollReplyEditorIntoView()
                heading:SetFocus()
            end)

            view.smartDropdownSeq = (view.smartDropdownSeq or 0) + 1
            local dropdownName = "BearMinimumBriskReplySmartRoleDropdown" .. tostring(view.smartDropdownSeq)
            local roleDropdown = CreateFrame("Frame", dropdownName, row, "UIDropDownMenuTemplate")
            roleDropdown:SetPoint("RIGHT", remove, "LEFT", 16, -14)
            InitSmartRoleDropdown(roleDropdown, reply)

            previousRow = row
        end
        view.replyList:SetHeight(math.max(300, (#(db.replies or {}) * 74) + 8))
        content:SetHeight(math.max(780, 450 + (#(db.replies or {}) * 76)))
    end
    view.Refresh()
    return view
end

    return COS_EnsureScannerView, COS_EnsureSpamGuardView, COS_EnsureBriskReplyView
end
