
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
        GameTooltip:AddLine("Enable or disable this BearMinimum module.", 1, 1, 1, true)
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

    if iconPath and iconPath ~= "" then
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

    if titleText and titleText ~= "BearMinimum" then
        local crumbLink = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        crumbLink:SetPoint("BOTTOMRIGHT", line, "TOPRIGHT", 0, 4)
        crumbLink:SetText("BearMinimum")
        crumbLink:SetTextColor(1, 0.82, 0, 1)
        crumbLink:EnableMouse(true)

        local crumbGlow = panel:CreateTexture(nil, "BACKGROUND")
        crumbGlow:SetTexture("Interface\\Buttons\\WHITE8X8")
        crumbGlow:SetColorTexture(1, 0.82, 0, 0.18)
        crumbGlow:SetPoint("TOPLEFT", crumbLink, "TOPLEFT", -5, 3)
        crumbGlow:SetPoint("BOTTOMRIGHT", crumbLink, "BOTTOMRIGHT", 5, -3)
        crumbGlow:Hide()
        panel.BearMinimumHeaderCrumbGlow = crumbGlow

        local crumbPrefix = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        crumbPrefix:SetPoint("RIGHT", crumbLink, "LEFT", 0, 0)
        crumbPrefix:SetText("...a module of ")
        crumbPrefix:SetTextColor(0.72, 0.72, 0.72, 1)
        panel.BearMinimumHeaderCrumbPrefix = crumbPrefix

        crumbLink:SetScript("OnEnter", function(self)
            self:SetTextColor(1, 1, 1, 1)
            if panel.BearMinimumHeaderCrumbGlow then
                panel.BearMinimumHeaderCrumbGlow:Show()
            end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("BearMinimum", 1, 0.82, 0)
            GameTooltip:AddLine(panel.BearMinimumHeaderCrumbTooltipText or "Return to the BearMinimum module menu.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        crumbLink:SetScript("OnLeave", function(self)
            self:SetTextColor(1, 0.82, 0, 1)
            if panel.BearMinimumHeaderCrumbGlow then
                panel.BearMinimumHeaderCrumbGlow:Hide()
            end
            GameTooltip:Hide()
        end)
        crumbLink:SetScript("OnMouseUp", function()
            if type(panel.BearMinimumHeaderCrumbOnClick) == "function" then
                panel.BearMinimumHeaderCrumbOnClick()
            end
        end)
        panel.BearMinimumHeaderCrumbLink = crumbLink
    end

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
