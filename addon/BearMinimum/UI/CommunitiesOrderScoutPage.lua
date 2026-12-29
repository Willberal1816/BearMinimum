-- BearMinimum durable OrderScout page builder.
-- Owns page construction and refresh only; navigation and shell lifecycle are
-- owned by CommunitiesNavigationController.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local keywordRows = {}
local orderScoutView

local function GetDB()
    if type(COS_LeadsWindowDB) == "function" then return COS_LeadsWindowDB() or {} end
    return {}
end

local function ClearKeywordRows()
    for _, row in ipairs(keywordRows) do
        row:Hide()
        row:SetParent(nil)
    end
    wipe(keywordRows)
end

local function CreateSmallButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 80, height or 22)
    button:SetText(text or "")
    return button
end

local function CreateCardRow(parent, previousRow, height)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(height or 34)
    row:SetPoint("LEFT", parent, "LEFT", 0, 0)
    row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
    if previousRow then row:SetPoint("TOP", previousRow, "BOTTOM", 0, -1)
    else row:SetPoint("TOP", parent, "TOP", 0, -1) end

    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.06, 0.055, 0.045, 0.72)

    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, 0)
    line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    return row
end

local function CreateInputActionRow(parent, anchor, placeholder, buttonText)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(28)
    row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
    row:SetPoint("RIGHT", parent, "RIGHT", -18, 0)

    local edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    edit:SetHeight(28)
    edit:SetPoint("LEFT", row, "LEFT", 0, 0)
    edit:SetAutoFocus(false)
    if BearMinimum_ApplyTextEntryStyle then BearMinimum_ApplyTextEntryStyle(edit, placeholder or "")
    elseif edit.SetTextInsets then edit:SetTextInsets(8, 8, 0, 0) end
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local button = CreateSmallButton(row, buttonText or "Add", 80, 24)
    button:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    edit:SetPoint("RIGHT", button, "LEFT", -8, 0)
    return row, edit, button
end

local function CreateOrderScoutHeader(parent, view)
    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -12)
    title:SetText("OrderScout")

    local statusText = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    statusText:SetPoint("LEFT", title, "RIGHT", 12, 0)
    statusText:SetText("")
    view.orderScoutStatusText = statusText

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

local function EnsureOrderScoutView()
    local shell = _G[SHELL_NAME]
    if not shell then return nil end
    if orderScoutView then return orderScoutView end

    local view = CreateFrame("Frame", "BearMinimumCommunitiesOrderScoutView", shell, "InsetFrameTemplate")
    view.BearMinimumWhispersViewKey133 = "orderscout"
    view:SetPoint("TOPLEFT", shell, "TOPLEFT", 13, -67)
    view:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -35, 36)
    view:SetFrameLevel((shell:GetFrameLevel() or 1) + 20)
    view:Hide()

    local scroll = CreateFrame("ScrollFrame", "BearMinimumCommunitiesOrderScoutScrollFrame", view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 10, -8)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -28, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local nextValue = self:GetVerticalScroll() - (delta * 40)
        local maxValue = self:GetVerticalScrollRange() or 0
        if nextValue < 0 then nextValue = 0 end
        if nextValue > maxValue then nextValue = maxValue end
        self:SetVerticalScroll(nextValue)
    end)
    view.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(680, 660)
    scroll:SetScrollChild(content)
    view.content = content

    view:SetScript("OnSizeChanged", function(self)
        content:SetWidth(math.max(420, (self:GetWidth() or 700) - 54))
    end)

    local line = CreateOrderScoutHeader(content, view)
    local settingsRow = CreateFrame("Frame", nil, content)
    settingsRow:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -14)
    settingsRow:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    settingsRow:SetHeight(28)

    local cleanupOptions = {
        { label = "Never", seconds = 0 },
        { label = "30 seconds", seconds = 30 },
        { label = "1 minute", seconds = 60 },
        { label = "2 minutes", seconds = 120 },
        { label = "3 minutes", seconds = 180 },
        { label = "5 minutes", seconds = 300 },
    }

    local function FindCleanupOption(seconds)
        seconds = tonumber(seconds)
        if seconds == nil then seconds = 300 end
        for index, option in ipairs(cleanupOptions) do
            if option.seconds == seconds then return index end
        end
        return 6
    end

    local cleanupDropdown = CreateFrame("Frame", "BearMinimumCommunitiesOrderScoutCleanupDropdown", settingsRow, "UIDropDownMenuTemplate")
    cleanupDropdown:SetPoint("LEFT", settingsRow, "LEFT", -16, 0)
    if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(cleanupDropdown, 182) end
    view.cleanupDropdown = cleanupDropdown

    if UIDropDownMenu_Initialize then
        UIDropDownMenu_Initialize(cleanupDropdown, function(_, level)
            local currentIndex = FindCleanupOption(GetDB().leadExpirationSeconds)
            for index, option in ipairs(cleanupOptions) do
                local optionSeconds = option.seconds
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                info.text = option.label
                info.checked = index == currentIndex
                info.func = function()
                    if COS_SetLeadExpirationSeconds then COS_SetLeadExpirationSeconds(optionSeconds)
                    else GetDB().leadExpirationSeconds = optionSeconds end
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    if view.Refresh then view.Refresh() end
                end
                if UIDropDownMenu_AddButton then UIDropDownMenu_AddButton(info, level) end
            end
        end)
    end

    local soundDropdown = CreateFrame("Frame", "BearMinimumCommunitiesOrderScoutSoundDropdown", settingsRow, "UIDropDownMenuTemplate")
    soundDropdown:SetPoint("LEFT", cleanupDropdown, "RIGHT", 24, 0)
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
                    if COS_SetLeadSoundKey then COS_SetLeadSoundKey(optionKey)
                    else
                        local db = GetDB()
                        db.leadSoundKey = optionKey
                        db.playLeadSound = optionKey ~= "NONE"
                    end
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    if view.Refresh then view.Refresh() end
                end
                if UIDropDownMenu_AddButton then UIDropDownMenu_AddButton(info, level) end
            end
        end)
    end

    local previewButton = CreateSmallButton(settingsRow, "Preview", 80, 24)
    previewButton:SetPoint("LEFT", soundDropdown, "RIGHT", 18, -1)
    previewButton:SetScript("OnClick", function()
        if COS_PreviewLeadSound and COS_GetLeadSoundKey then COS_PreviewLeadSound(COS_GetLeadSoundKey()) end
    end)
    view.previewButton = previewButton

    local visualSuppression = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    visualSuppression:SetPoint("TOPLEFT", settingsRow, "BOTTOMLEFT", -4, -10)
    visualSuppression.Text:SetText("Hide BearMinimum-handled chat in Blizzard chat")
    visualSuppression:SetScript("OnClick", function(self)
        if COS_SetChatVisualSuppressionEnabled then COS_SetChatVisualSuppressionEnabled(self:GetChecked())
        else GetDB().visuallySuppressBearMinimumChat = self:GetChecked() and true or false end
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
    visualSuppressionNote:SetText("Keeps BearMinimum-handled messages out of Blizzard chat while still saving them in Whispers → Messages.")

    local channelsTitle = content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    channelsTitle:SetPoint("TOPLEFT", visualSuppressionNote, "BOTTOMLEFT", 0, -14)
    channelsTitle:SetText("Scan Channels")
    view.channelChecks = {}

    local previousCheck
    for _, channelName in ipairs(COS_ChannelNames or { "Trade", "Services", "General", "LookingForGroup" }) do
        local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
        if previousCheck then cb:SetPoint("LEFT", previousCheck.Text, "RIGHT", 18, 0)
        else cb:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", -4, -4) end
        if COS_SetChannelCheckLabel then COS_SetChannelCheckLabel(cb, channelName)
        elseif cb.Text then cb.Text:SetText(channelName) end
        cb:SetScript("OnClick", function(self)
            if COS_SetChannelSelected then COS_SetChannelSelected(channelName, self:GetChecked())
            else
                local db = GetDB()
                db.channels = db.channels or {}
                db.channels[channelName] = self:GetChecked() and true or false
            end
        end)
        view.channelChecks[channelName] = cb
        previousCheck = cb
    end

    local keywordLabel = content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    keywordLabel:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", 0, -42)
    keywordLabel:SetText("Scan Keywords/Phrases")

    local inputRow, keywordEdit, keywordAdd = CreateInputActionRow(content, keywordLabel, "Keyword/Phrase", "Add")
    view.keywordEdit = keywordEdit

    local errorText = content:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    errorText:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -2)
    errorText:SetText("")
    view.errorText = errorText

    local keywordList = CreateFrame("Frame", nil, content)
    keywordList:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -14)
    keywordList:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    keywordList:SetHeight(260)
    view.keywordList = keywordList

    local function AddKeyword()
        local ok, reason
        if COS_AddKeyword then ok, reason = COS_AddKeyword(keywordEdit:GetText()) else ok = false end
        if ok then keywordEdit:SetText(""); errorText:SetText("")
        elseif reason == "duplicate" then errorText:SetText("Keyword already exists")
        else errorText:SetText("Enter a keyword") end
        if view.Refresh then view.Refresh() end
    end

    keywordEdit:SetScript("OnEnterPressed", AddKeyword)
    keywordAdd:SetScript("OnClick", AddKeyword)

    view.Refresh = function()
        local db = GetDB()
        local scannerEnabled = COS_IsEnabled and COS_IsEnabled() or false
        if view.orderScoutStatusText then
            view.orderScoutStatusText:SetText(scannerEnabled and "Currently On" or "Currently Off")
            view.orderScoutStatusText:SetTextColor(scannerEnabled and 0.1 or 1.0, scannerEnabled and 1.0 or 0.15, scannerEnabled and 0.1 or 0.15, 1)
        end

        if view.visualSuppression then
            if COS_IsChatVisualSuppressionEnabled then view.visualSuppression:SetChecked(COS_IsChatVisualSuppressionEnabled())
            else view.visualSuppression:SetChecked(db.visuallySuppressBearMinimumChat ~= false) end
        end

        if view.cleanupDropdown and UIDropDownMenu_SetText then
            local option = cleanupOptions[FindCleanupOption(db.leadExpirationSeconds)]
            UIDropDownMenu_SetText(view.cleanupDropdown, "Auto Cleanup Leads: " .. tostring(option and option.label or "5 minutes"))
        end
        if view.soundDropdown and UIDropDownMenu_SetText then
            local soundKey = COS_GetLeadSoundKey and COS_GetLeadSoundKey() or "NONE"
            local soundLabel = COS_GetLeadSoundLabel and COS_GetLeadSoundLabel(soundKey) or "None"
            UIDropDownMenu_SetText(view.soundDropdown, "Lead Sound: " .. tostring(soundLabel or "None"))
        end
        if view.previewButton and view.previewButton.SetEnabled and COS_GetLeadSoundKey then
            view.previewButton:SetEnabled(COS_GetLeadSoundKey() ~= "NONE")
        end

        for channelName, cb in pairs(view.channelChecks or {}) do
            local selected = COS_IsChannelSelected and COS_IsChannelSelected(channelName)
            if selected == nil then selected = db.channels and db.channels[channelName] or false end
            cb:SetChecked(selected and true or false)
        end

        ClearKeywordRows()
        local previousRow
        for _, keyword in ipairs(db.keywords or {}) do
            local row = CreateCardRow(keywordList, previousRow, 34)
            keywordRows[#keywordRows + 1] = row
            local text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            text:SetPoint("LEFT", row, "LEFT", 12, 0)
            text:SetPoint("RIGHT", row, "RIGHT", -100, 0)
            text:SetJustifyH("LEFT")
            text:SetText(keyword)
            local remove = CreateSmallButton(row, "Remove", 80, 22)
            remove:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            remove:SetScript("OnClick", function()
                if COS_RemoveKeyword then COS_RemoveKeyword(keyword) end
                if view.Refresh then view.Refresh() end
            end)
            previousRow = row
        end
        keywordList:SetHeight(math.max(260, (#(db.keywords or {}) * 36) + 8))
        content:SetHeight(math.max(660, 290 + (#(db.keywords or {}) * 38)))
    end

    orderScoutView = view
    shell.BearMinimumOrderScoutView = view
    view.Refresh()
    return view
end

function BearMinimum_EnsureOrderScoutPage()
    return EnsureOrderScoutView()
end

function BearMinimum_GetOrderScoutPage()
    return orderScoutView or (_G[SHELL_NAME] and _G[SHELL_NAME].BearMinimumOrderScoutView) or nil
end

if type(hooksecurefunc) == "function" and type(COS_RefreshOrderScoutStatusHeader) == "function" then
    hooksecurefunc("COS_RefreshOrderScoutStatusHeader", function()
        local view = BearMinimum_GetOrderScoutPage()
        if view and view.IsShown and view:IsShown() and type(view.Refresh) == "function" then view.Refresh() end
    end)
end

_G.BearMinimumOrderScoutPageBuilderActive = true
