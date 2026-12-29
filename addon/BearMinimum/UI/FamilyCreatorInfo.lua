local COMMUNITY_TEXT = "Community: Willbearal's Workshop"
local DISCORD_LABEL = "Discord: "
local DISCORD_URL = "https://discord.gg/xVmydh94SB"
local BEARMINIMUM_MAIN_WINDOW_NAME = "BearMinimumOrderScoutLeadsWindow"
local COPY_DISCORD_POPUP = "BEARMINIMUM_COPY_DISCORD_URL"

local function GetPopupEditBox(popup)
    if not popup then
        return nil
    end
    if popup.editBox then
        return popup.editBox
    end
    if popup.EditBox then
        return popup.EditBox
    end
    local popupName = popup.GetName and popup:GetName() or nil
    if popupName then
        return _G[popupName .. "EditBox"]
    end
    return nil
end

local function SetCopyDiscordPopupText(popup)
    local editBox = GetPopupEditBox(popup)
    if not editBox then
        return
    end
    editBox:SetText(DISCORD_URL)
    editBox:SetFocus()
    editBox:HighlightText()
end

local function ShowCopyDiscordPopup()
    if StaticPopupDialogs and not StaticPopupDialogs[COPY_DISCORD_POPUP] then
        StaticPopupDialogs[COPY_DISCORD_POPUP] = {
            text = "Copy Discord link\nPress Ctrl+C to copy the highlighted address.",
            button1 = OKAY,
            hasEditBox = 1,
            editBoxWidth = 320,
            timeout = 0,
            whileDead = 1,
            hideOnEscape = 1,
            preferredIndex = 3,
            OnShow = function(self)
                SetCopyDiscordPopupText(self)
            end,
            EditBoxOnEscapePressed = function(self)
                self:GetParent():Hide()
            end,
            EditBoxOnEnterPressed = function(self)
                self:GetParent():Hide()
            end,
        }
    end

    if StaticPopup_Show then
        local popup = StaticPopup_Show(COPY_DISCORD_POPUP)
        SetCopyDiscordPopupText(popup)
    end
end

local function ApplyFamilyCreatorInfo(frameObject)
    if not frameObject or not frameObject.GetName or frameObject:GetName() ~= BEARMINIMUM_MAIN_WINDOW_NAME then
        return
    end
    if frameObject.BearMinimumFamilyCreatorInfo then
        return
    end

    local title = frameObject.title or frameObject.TitleText
    if title then
        local titleParent = title.GetParent and title:GetParent() or frameObject.TitleContainer or frameObject
        if titleParent and titleParent.CreateFontString then
            local topCredit = titleParent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            if topCredit.SetDrawLayer then
                topCredit:SetDrawLayer("OVERLAY", 7)
            end
            topCredit:SetPoint("LEFT", title, "RIGHT", 8, 0)
            topCredit:SetWidth(180)
            topCredit:SetJustifyH("LEFT")
            topCredit:SetWordWrap(false)
            topCredit:SetText("Created by Willbearal-Area52")
            topCredit:SetTextColor(0.58, 0.58, 0.58, 1)
            topCredit:Show()
            frameObject.BearMinimumCreatorTopCredit = topCredit
        end
    end

    local block = CreateFrame("Frame", nil, frameObject)
    block:SetSize(330, 29)
    block:SetPoint("BOTTOM", frameObject, "BOTTOM", 80, 2)

    local community = block:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    community:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 0)
    community:SetText(COMMUNITY_TEXT)
    community:SetTextColor(0.58, 0.58, 0.58, 1)
    local discordLabel = block:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    discordLabel:SetPoint("TOPLEFT", community, "BOTTOMLEFT", 0, -1)
    discordLabel:SetText(DISCORD_LABEL)
    discordLabel:SetTextColor(0.58, 0.58, 0.58, 1)

    local linkButton = CreateFrame("Button", nil, block)
    linkButton:SetFrameStrata(frameObject:GetFrameStrata())
    linkButton:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 90)
    linkButton:RegisterForClicks("LeftButtonUp")

    local linkText = linkButton:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    linkText:SetPoint("CENTER")
    linkText:SetText(DISCORD_URL)
    linkText:SetTextColor(0.30, 0.65, 1.00, 1)

    local linkWidth = math.ceil(linkText:GetStringWidth()) + 2
    linkButton:SetSize(linkWidth, 14)
    linkButton:SetPoint("LEFT", discordLabel, "RIGHT", 0, 0)
    linkButton:SetScript("OnClick", ShowCopyDiscordPopup)
    linkButton:SetScript("OnEnter", function()
        linkText:SetTextColor(0.55, 0.80, 1.00, 1)
    end)
    linkButton:SetScript("OnLeave", function()
        linkText:SetTextColor(0.30, 0.65, 1.00, 1)
    end)

    frameObject.BearMinimumFamilyCreatorInfo = block
    frameObject.BearMinimumFamilyCreatorDiscordLink = linkButton
end

if type(COS_ShowBearMinimumWindow) == "function" and type(hooksecurefunc) == "function" then
    hooksecurefunc("COS_ShowBearMinimumWindow", ApplyFamilyCreatorInfo)
end

if type(BearMinimum_OrderScout_GetBearMinimumWindow) == "function" then
    ApplyFamilyCreatorInfo(BearMinimum_OrderScout_GetBearMinimumWindow())
end
