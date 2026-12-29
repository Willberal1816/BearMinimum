-- BearMinimum-owned options layout helpers, ported from the authorized embedded BearMinimum presentation.

local function BearMinimum_DefaultModuleStatusText(enabled)
    return enabled and "Status: Enabled" or "Status: Disabled"
end

function BearMinimum_AttachModuleStatusToggle(panel, options)
    if not panel or not options then
        return nil
    end

    if panel.BearMinimumModuleStatusCheck then
        return panel.BearMinimumModuleStatusCheck, panel.BearMinimumModuleStatusText
    end

    local line = panel.BearMinimumHeaderLine
    if not line then
        return nil
    end

    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetPoint("BOTTOMLEFT", line, "TOPLEFT", -4, 0)
    check.Text:SetText("")
    panel.BearMinimumModuleStatusCheck = check

    local status = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    status:SetPoint("LEFT", check, "RIGHT", 2, 0)
    panel.BearMinimumModuleStatusText = status

    local function IsEnabled()
        if type(options.isEnabled) == "function" then
            return options.isEnabled() == true
        end
        return options.enabled == true
    end

    local function Update()
        local enabled = IsEnabled()
        check:SetChecked(enabled)
        status:SetText((type(options.getText) == "function" and options.getText(enabled)) or BearMinimum_DefaultModuleStatusText(enabled))
        if enabled then
            status:SetTextColor(0.1, 1, 0.1, 1)
        else
            status:SetTextColor(1, 0.1, 0.1, 1)
        end
    end

    check:SetScript("OnClick", function(self)
        local enabled = self:GetChecked() == true
        if type(options.setEnabled) == "function" then
            options.setEnabled(enabled)
        end
        Update()
        if type(options.onChanged) == "function" then
            options.onChanged(enabled)
        end
    end)

    check:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Module Status", 1, 0.82, 0)
        GameTooltip:AddLine("Enable or disable BearMinimum.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    check:SetScript("OnLeave", function() GameTooltip:Hide() end)

    panel.BearMinimumUpdateModuleStatus = Update
    Update()

    return check, status
end

function BearMinimum_ApplyTextEntryStyle(editBox, placeholderText, onClear)
    if not editBox then
        return nil
    end

    if editBox.SetTextInsets then
        editBox:SetTextInsets(8, 22, 0, 0)
    end

    if not editBox.BearMinimumPlaceholder then
        local placeholder = editBox:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        placeholder:SetPoint("LEFT", editBox, "LEFT", 8, 0)
        placeholder:SetPoint("RIGHT", editBox, "RIGHT", -22, 0)
        placeholder:SetJustifyH("LEFT")
        placeholder:SetWordWrap(false)
        editBox.BearMinimumPlaceholder = placeholder
    end
    editBox.BearMinimumPlaceholder:SetText(placeholderText or "")

    if not editBox.BearMinimumClearButton then
        local clearButton = CreateFrame("Button", nil, editBox)
        clearButton:SetSize(16, 16)
        clearButton:SetPoint("RIGHT", editBox, "RIGHT", -4, 0)
        clearButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
        clearButton:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
        clearButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
        clearButton:SetScript("OnClick", function()
            editBox:SetText("")
            editBox:ClearFocus()
            if type(editBox.BearMinimumOnClear) == "function" then
                editBox.BearMinimumOnClear(editBox)
            end
        end)
        editBox.BearMinimumClearButton = clearButton
    end

    editBox.BearMinimumOnClear = onClear

    local function UpdateTextEntryStyle(self)
        local hasText = ((self:GetText() or "") ~= "")
        if self.BearMinimumPlaceholder then
            self.BearMinimumPlaceholder:SetShown(not hasText)
        end
        if self.BearMinimumClearButton then
            self.BearMinimumClearButton:SetShown(hasText)
        end
    end

    if not editBox.BearMinimumTextEntryStyleHooked then
        editBox.BearMinimumTextEntryStyleHooked = true
        editBox:HookScript("OnTextChanged", UpdateTextEntryStyle)
        editBox:HookScript("OnShow", UpdateTextEntryStyle)
    end

    UpdateTextEntryStyle(editBox)
    return editBox.BearMinimumClearButton, editBox.BearMinimumPlaceholder
end

local COMMUNITY_URL = "https://discord.gg/xVmydh94SB"
local discordCopyFrame

local function BearMinimum_ShowDiscordCopyBox()
    if not discordCopyFrame then
        local frame = CreateFrame("Frame", "BearMinimumDiscordCopyFrame", UIParent, "BasicFrameTemplateWithInset")
        frame:SetSize(460, 125)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:Hide()

        if frame.TitleText then
            frame.TitleText:SetText("Willbearal's Workshop Discord")
        else
            local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            title:SetPoint("TOP", frame, "TOP", 0, -8)
            title:SetText("Willbearal's Workshop Discord")
        end

        local instruction = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        instruction:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -38)
        instruction:SetPoint("RIGHT", frame, "RIGHT", -18, 0)
        instruction:SetJustifyH("LEFT")
        instruction:SetText("Copy this address and paste it into your browser or Discord:")

        local editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        editBox:SetHeight(24)
        editBox:SetPoint("TOPLEFT", instruction, "BOTTOMLEFT", 4, -10)
        editBox:SetPoint("RIGHT", frame, "RIGHT", -22, 0)
        editBox:SetAutoFocus(false)
        editBox:SetText(COMMUNITY_URL)
        editBox:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            frame:Hide()
        end)
        editBox:SetScript("OnEnterPressed", function(self)
            self:HighlightText()
        end)
        frame.BearMinimumDiscordEditBox = editBox
        discordCopyFrame = frame
    end

    local editBox = discordCopyFrame.BearMinimumDiscordEditBox
    discordCopyFrame:Show()
    if editBox then
        editBox:SetText(COMMUNITY_URL)
        editBox:SetFocus()
        editBox:HighlightText()
    end
end

local function BearMinimum_AttachFamilyInfoHeader(panel)
    if not panel or panel.name ~= "BearMinimum" or panel.BearMinimumFamilyInfoBuilt then
        return
    end

    local line = panel.BearMinimumHeaderLine
    if not line then
        return
    end

    panel.BearMinimumFamilyInfoBuilt = true

    local family = CreateFrame("Frame", nil, panel)
    family:SetSize(300, 44)
    family:SetPoint("TOPRIGHT", line, "TOPRIGHT", -2, 52)
    panel.BearMinimumFamilyInfo = family

    local byline = family:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    byline:SetPoint("TOPLEFT", family, "TOPLEFT", 0, 0)
    byline:SetPoint("TOPRIGHT", family, "TOPRIGHT", 0, 0)
    byline:SetJustifyH("RIGHT")
    byline:SetWordWrap(false)
    byline:SetText("Created by Willbearal-Area52")
    byline:SetTextColor(1, 0.82, 0, 1)

    local community = family:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    community:SetPoint("TOPLEFT", byline, "BOTTOMLEFT", 0, -2)
    community:SetPoint("TOPRIGHT", byline, "BOTTOMRIGHT", 0, -2)
    community:SetJustifyH("RIGHT")
    community:SetWordWrap(false)
    community:SetText("Community: Willbearal's Workshop")

    local discord = CreateFrame("Button", nil, family)
    discord:SetHeight(14)
    discord:SetPoint("TOPLEFT", community, "BOTTOMLEFT", 0, -1)
    discord:SetPoint("TOPRIGHT", community, "BOTTOMRIGHT", 0, -1)

    local discordText = discord:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    discordText:SetAllPoints(discord)
    discordText:SetJustifyH("RIGHT")
    discordText:SetWordWrap(false)
    discordText:SetText("Discord: " .. COMMUNITY_URL)
    discordText:SetTextColor(0.25, 0.65, 1.0, 1)

    discord:SetScript("OnClick", BearMinimum_ShowDiscordCopyBox)
    discord:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Willbearal's Workshop", 1, 0.82, 0)
        GameTooltip:AddLine("Click to open a copy-ready Discord address.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    discord:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function BearMinimum_CreateModuleOptionsHeader(panel, titleText, taglineText, iconPath, statusOptions)
    if not panel then
        return nil
    end

    if panel.BearMinimumHeaderBuilt then
        return panel.BearMinimumContentAnchor
    end

    panel.BearMinimumHeaderBuilt = true

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("TOP", panel, "TOP", 0, -24)
    title:SetText(titleText or "")
    title:SetTextColor(1, 0.82, 0, 1)
    if title.SetFont then
        title:SetFont(STANDARD_TEXT_FONT, 28, "OUTLINE")
    end
    panel.BearMinimumHeaderTitle = title

    if iconPath and iconPath ~= "" and panel.name ~= "BearMinimum" then
        local leftIcon = panel:CreateTexture(nil, "ARTWORK")
        leftIcon:SetSize(38, 38)
        leftIcon:SetTexture(iconPath)
        leftIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        leftIcon:SetPoint("RIGHT", title, "LEFT", -12, 0)
        panel.BearMinimumHeaderLeftIcon = leftIcon

        local rightIcon = panel:CreateTexture(nil, "ARTWORK")
        rightIcon:SetSize(38, 38)
        rightIcon:SetTexture(iconPath)
        rightIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        rightIcon:SetPoint("LEFT", title, "RIGHT", 12, 0)
        panel.BearMinimumHeaderRightIcon = rightIcon
    end

    local tagline = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    tagline:SetPoint("TOP", title, "BOTTOM", 0, -5)
    tagline:SetText("")
    tagline:Hide()
    panel.BearMinimumHeaderTagline = tagline
    panel.BearMinimumHeaderTooltipText = taglineText or ""

    local function ShowBearMinimumHeaderTooltip(owner)
        local text = panel.BearMinimumHeaderTooltipText
        if not text or text == "" then
            return
        end

        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:AddLine(titleText or panel.name or "BearMinimum", 1, 0.82, 0)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end

    local function HideBearMinimumHeaderTooltip()
        GameTooltip:Hide()
    end

    title:EnableMouse(true)
    title:SetScript("OnEnter", ShowBearMinimumHeaderTooltip)
    title:SetScript("OnLeave", HideBearMinimumHeaderTooltip)

    if panel.BearMinimumHeaderLeftIcon then
        panel.BearMinimumHeaderLeftIcon:EnableMouse(true)
        panel.BearMinimumHeaderLeftIcon:SetScript("OnEnter", ShowBearMinimumHeaderTooltip)
        panel.BearMinimumHeaderLeftIcon:SetScript("OnLeave", HideBearMinimumHeaderTooltip)
    end

    if panel.BearMinimumHeaderRightIcon then
        panel.BearMinimumHeaderRightIcon:EnableMouse(true)
        panel.BearMinimumHeaderRightIcon:SetScript("OnEnter", ShowBearMinimumHeaderTooltip)
        panel.BearMinimumHeaderRightIcon:SetScript("OnLeave", HideBearMinimumHeaderTooltip)
    end

    local line = panel:CreateTexture(nil, "ARTWORK")
    line:SetHeight(2)
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetColorTexture(0.78, 0.58, 0.18, 0.85)
    line:SetPoint("TOPLEFT", panel, "TOPLEFT", 24, -68)
    line:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -24, -68)
    panel.BearMinimumHeaderLine = line

    if statusOptions then
        BearMinimum_AttachModuleStatusToggle(panel, statusOptions)
    end

    BearMinimum_AttachFamilyInfoHeader(panel)

    local leftRail = CreateFrame("Frame", nil, panel)
    leftRail:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, 0)
    leftRail:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 24, 24)
    leftRail:SetSize(1, 1)
    panel.BearMinimumLeftRail = leftRail
    panel.LeftRail = leftRail

    local rightRail = CreateFrame("Frame", nil, panel)
    rightRail:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT", 0, 0)
    rightRail:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 24)
    rightRail:SetSize(1, 1)
    panel.BearMinimumRightRail = rightRail
    panel.RightRail = rightRail

    local anchor = CreateFrame("Frame", nil, panel)
    anchor:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -14)
    anchor:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 24)
    panel.BearMinimumContentAnchor = anchor

    return anchor
end

local BEARMINIMUM_MODULE_SCROLLBAR_GAP = 4

function BearMinimum_AnchorModuleScrollbar(scroll)
    if not scroll then
        return
    end

    local bar = scroll.ScrollBar or scroll.Scrollbar or _G[scroll:GetName() and (scroll:GetName() .. "ScrollBar") or ""]
    if not bar then
        return
    end

    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", BEARMINIMUM_MODULE_SCROLLBAR_GAP, 0)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", BEARMINIMUM_MODULE_SCROLLBAR_GAP, 0)
end
