-- BearMinimum Guild & Communities-style social shell.
-- Owns construction and final shell presentation only. Current navigation and
-- lifecycle routing are owned by CommunitiesNavigationController.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local REAL_FRAME_NAME = "CommunitiesFrame"
local NORMAL_WIDTH = 814
local NORMAL_HEIGHT = 426
local MINIMIZED_WIDTH = 322
local MINIMIZED_HEIGHT = 406
local HEADER_PRODUCT = "BearMinimum -"
local ICON_TEXTURE = "Interface\\AddOns\\BearMinimum\\Media\\BearMinimumIcon.png"
local DISCORD_URL = "https://discord.gg/xVmydh94SB"
local DISCORD_SHORT = "discord.gg/xVmydh94SB"
local COPY_DISCORD_POPUP = "BEARMINIMUM_COPY_DISCORD_URL"
local CONTROL_GAP = 6
local MIN_COMPACT_LEFT = 18

local MODULE_TABS = {
    { key = "messages", label = "Messages", icon = "Interface\\ChatFrame\\UI-ChatConversationIcon" },
    { key = "orderscout", label = "OrderScout", icon = "Interface\\Icons\\INV_Misc_Spyglass_03" },
    { key = "spamguard", label = "SpamGuard", icon = "Interface\\Icons\\Ability_Warrior_ShieldWall" },
    { key = "briskreply", label = "BriskReply", icon = "Interface\\Icons\\INV_Letter_15" },
    { key = "benchlist", label = "BenchList", icon = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend" },
    { key = "analytics", label = "Analytics", icon = "Interface\\Icons\\INV_Misc_Book_11" },
    { key = "help", label = "Settings", icon = "Interface\\Icons\\Trade_Engineering" },
}

local shellFrame
local guildTabsOverlay
local guildToggleHookInstalled = false
local guildPanelHideHookInstalled = false
local OpenGuildView
local OpenChatView
local ApplyBranding

local function Defer(callback)
    if type(callback) ~= "function" then return end
    C_Timer.After(0, callback)
end

local function SetTabSelected(tab, selected)
    if not tab then return end
    if selected and PanelTemplates_SelectTab then PanelTemplates_SelectTab(tab)
    elseif not selected and PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(tab)
    elseif tab.SetEnabled then tab:SetEnabled(not selected) end
end

local function CreateTabButton(parent, name, text, id)
    local tab = CreateFrame("Button", name, parent, "PanelTabButtonTemplate")
    tab:SetText(text)
    tab:SetID(id)
    if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0, 72, 110) else tab:SetWidth(84) end
    return tab
end

local function CreateShellViewTabs(frameObject)
    if not frameObject or frameObject.BearMinimumGuildChatTabs then
        return frameObject and frameObject.BearMinimumGuildChatTabs
    end

    local guildTab = CreateTabButton(frameObject, "BearMinimumCommunitiesGuildTab", "Guild", 1)
    guildTab:SetPoint("TOPLEFT", frameObject, "BOTTOMLEFT", 18, 2)
    guildTab:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 20)
    guildTab:SetScript("OnClick", function() if OpenGuildView then OpenGuildView() end end)

    local chatTab = CreateTabButton(frameObject, "BearMinimumCommunitiesChatTab", "Whispers", 2)
    chatTab:SetPoint("TOPLEFT", guildTab, "TOPRIGHT", 2, 0)
    chatTab:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 20)
    chatTab:SetScript("OnClick", function() if OpenChatView then OpenChatView() end end)

    frameObject.BearMinimumGuildChatTabs = { Guild = guildTab, Chat = chatTab }
    return frameObject.BearMinimumGuildChatTabs
end

local function CreateGuildTabsOverlay(realFrame)
    if guildTabsOverlay or not realFrame then return guildTabsOverlay end

    local overlay = CreateFrame("Frame", "BearMinimumCommunitiesBlizzardTabOverlay", UIParent)
    overlay:SetSize(190, 36)
    overlay:SetPoint("TOPLEFT", realFrame, "BOTTOMLEFT", 18, 2)
    if realFrame.GetFrameStrata then overlay:SetFrameStrata(realFrame:GetFrameStrata()) end
    if realFrame.GetFrameLevel then overlay:SetFrameLevel((realFrame:GetFrameLevel() or 1) + 20) end

    local guildTab = CreateTabButton(overlay, "BearMinimumCommunitiesBlizzardGuildTab", "Guild", 1)
    guildTab:SetPoint("TOPLEFT", overlay, "TOPLEFT", 0, 0)
    guildTab:SetScript("OnClick", function() if OpenGuildView then OpenGuildView() end end)

    local chatTab = CreateTabButton(overlay, "BearMinimumCommunitiesBlizzardChatTab", "Whispers", 2)
    chatTab:SetPoint("TOPLEFT", guildTab, "TOPRIGHT", 2, 0)
    chatTab:SetScript("OnClick", function() if OpenChatView then OpenChatView() end end)

    overlay.Guild = guildTab
    overlay.Chat = chatTab
    overlay:Hide()
    guildTabsOverlay = overlay
    return overlay
end

local function UpdateViewTabs(activeView)
    if guildTabsOverlay then
        SetTabSelected(guildTabsOverlay.Guild, activeView == "guild")
        SetTabSelected(guildTabsOverlay.Chat, activeView == "chat")
    end
    if shellFrame and shellFrame.BearMinimumGuildChatTabs then
        SetTabSelected(shellFrame.BearMinimumGuildChatTabs.Guild, activeView == "guild")
        SetTabSelected(shellFrame.BearMinimumGuildChatTabs.Chat, activeView == "chat")
    end
end

local function CopyFrameGeometry(source, target)
    if not source or not target then return end
    if source.GetScale and target.SetScale then
        local scale = source:GetScale()
        if scale and scale > 0 then target:SetScale(scale) end
    end
    if source.GetWidth and source.GetHeight and target.SetSize then
        local width, height = source:GetWidth(), source:GetHeight()
        if width and width > 0 and height and height > 0 then target:SetSize(width, height) end
    end
    if not (source.GetNumPoints and source.GetPoint and target.ClearAllPoints and target.SetPoint) then return end

    local points = {}
    for index = 1, source:GetNumPoints() or 0 do
        local point, relativeTo, relativePoint, xOffset, yOffset = source:GetPoint(index)
        points[#points + 1] = {
            point = point,
            relativeTo = relativeTo,
            relativePoint = relativePoint,
            xOffset = xOffset or 0,
            yOffset = yOffset or 0,
        }
    end
    if #points == 0 then return end
    target:ClearAllPoints()
    for _, info in ipairs(points) do
        local relativeTo = info.relativeTo == source and UIParent or info.relativeTo
        target:SetPoint(info.point, relativeTo or UIParent, info.relativePoint or info.point, info.xOffset, info.yOffset)
    end
end

local function CreatePortraitOverlay(frameObject)
    local overlay = CreateFrame("Frame", nil, frameObject)
    overlay:SetAllPoints(frameObject)
    overlay:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 300)
    frameObject.BearMinimumPortraitOverlay = overlay

    local portrait = overlay:CreateTexture(nil, "BACKGROUND", nil, 1)
    portrait:SetSize(60, 60)
    portrait:SetPoint("TOPLEFT", overlay, "TOPLEFT", -5, 8)
    overlay.Portrait = portrait

    if overlay.CreateMaskTexture and portrait.AddMaskTexture then
        local mask = overlay:CreateMaskTexture(nil, "BACKGROUND")
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(portrait)
        portrait:AddMaskTexture(mask)
        overlay.CircleMask = mask
    end

    local tabardBackground = overlay:CreateTexture(nil, "BACKGROUND", nil, 1)
    tabardBackground:SetSize(60, 60)
    tabardBackground:SetPoint("TOPLEFT", overlay, "TOPLEFT", -5, 8)
    tabardBackground:Hide()
    overlay.TabardBackground = tabardBackground

    local tabardEmblem = overlay:CreateTexture(nil, "BACKGROUND", nil, 2)
    tabardEmblem:SetSize(56, 64)
    tabardEmblem:SetPoint("CENTER", overlay, "TOPLEFT", 25, -23)
    tabardEmblem:Hide()
    overlay.TabardEmblem = tabardEmblem

    local tabardBorder = overlay:CreateTexture(nil, "BACKGROUND", nil, 3)
    tabardBorder:SetSize(60, 59)
    tabardBorder:SetPoint("TOPLEFT", overlay, "TOPLEFT", -5, 7)
    tabardBorder:Hide()
    overlay.TabardBorder = tabardBorder
end

local function CreateMinimalScrollBar(parent, name)
    return CreateFrame("Frame", name, parent, "MinimalScrollBar")
end

local function CreateArchitecturePlaceholders(frameObject)
    local leftPane = CreateFrame("Frame", nil, frameObject, "InsetFrameTemplate")
    leftPane:SetPoint("TOPLEFT", frameObject, "TOPLEFT", -1, -63)
    leftPane:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMLEFT", 170, 29)
    frameObject.BearMinimumCommunitiesListPane = leftPane

    local leftScrollBar = CreateMinimalScrollBar(frameObject, "BearMinimumCommunitiesListScrollBar")
    leftScrollBar:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 4, -3)
    leftScrollBar:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMRIGHT", 4, 2)
    frameObject.BearMinimumCommunitiesListScrollBar = leftScrollBar

    local rightPane = CreateFrame("Frame", nil, frameObject, "InsetFrameTemplate")
    rightPane:SetPoint("TOPLEFT", frameObject, "TOPRIGHT", -168, -63)
    rightPane:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMRIGHT", -26, 28)
    frameObject.BearMinimumMemberListPane = rightPane

    local rightScrollBar = CreateMinimalScrollBar(frameObject, "BearMinimumCommunitiesMemberScrollBar")
    rightScrollBar:SetPoint("TOPLEFT", rightPane, "TOPRIGHT", 4, -3)
    rightScrollBar:SetPoint("BOTTOMLEFT", rightPane, "BOTTOMRIGHT", 4, 2)
    frameObject.BearMinimumMemberListScrollBar = rightScrollBar

    local chatPane = CreateFrame("Frame", nil, frameObject)
    frameObject.BearMinimumChatPane = chatPane

    local messageFrame = CreateFrame("ScrollingMessageFrame", nil, chatPane)
    messageFrame:SetPoint("TOPLEFT")
    messageFrame:SetPoint("BOTTOMRIGHT")
    messageFrame:SetFading(false)
    if ChatFontNormal then messageFrame:SetFontObject(ChatFontNormal) end
    messageFrame:SetJustifyH("LEFT")
    messageFrame:SetHyperlinksEnabled(true)
    if messageFrame.SetTextCopyable then messageFrame:SetTextCopyable(true) end
    if messageFrame.SetIndentedWordWrap then messageFrame:SetIndentedWordWrap(true) end
    chatPane.MessageFrame = messageFrame

    local chatScrollBar = CreateMinimalScrollBar(chatPane, "BearMinimumCommunitiesChatScrollBar")
    chatScrollBar:SetFrameStrata("HIGH")
    chatScrollBar:SetPoint("TOPLEFT", chatPane, "TOPRIGHT", 4, -3)
    chatScrollBar:SetPoint("BOTTOMLEFT", chatPane, "BOTTOMRIGHT", 4, 2)
    chatPane.ScrollBar = chatScrollBar
    if ScrollUtil and ScrollUtil.InitScrollingMessageFrameWithScrollBar then
        ScrollUtil.InitScrollingMessageFrameWithScrollBar(messageFrame, chatScrollBar)
    end

    local chatInset = CreateFrame("Frame", nil, chatPane, "InsetFrameTemplate")
    chatInset:SetPoint("TOPLEFT", chatPane, "TOPLEFT", -10, 7)
    chatInset:SetPoint("BOTTOMRIGHT", chatPane, "BOTTOMRIGHT", 0, -28)
    if chatInset.Bg then chatInset.Bg:Hide() end
    chatPane.InsetFrame = chatInset
    frameObject.BearMinimumRightPaneGeometryAligned = true
end

local function ShowModuleTooltip(button)
    if not (button and button.BearMinimumTooltip and GameTooltip) then return end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(button.BearMinimumTooltip)
    GameTooltip:Show()
end

local function HideModuleTooltip()
    if GameTooltip then GameTooltip:Hide() end
end

local function CreateModuleTab(parent, def)
    local button = CreateFrame("CheckButton", "BearMinimumWhispers" .. def.label .. "Tab", parent)
    button:SetSize(32, 32)
    button:SetFrameLevel(510)
    button.BearMinimumViewKey = def.key
    button.BearMinimumTooltip = def.label

    local border = button:CreateTexture(nil, "BORDER")
    border:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    border:SetSize(64, 64)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", -3, 11)
    button.BearMinimumBorder = border

    local icon = button:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetSize(30, 30)
    icon:SetPoint("CENTER")
    icon:SetTexture(def.icon)
    icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
    button.Icon = icon

    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight", "ADD")
    button:SetScript("OnEnter", ShowModuleTooltip)
    button:SetScript("OnLeave", HideModuleTooltip)
    return button
end

local function EnsureModuleTabs(frameObject)
    frameObject = frameObject or shellFrame
    if not frameObject then return nil end
    if frameObject.BearMinimumWhispersModuleTabs then return frameObject.BearMinimumWhispersModuleTabs end

    local tabs = {}
    local previous
    for index, def in ipairs(MODULE_TABS) do
        local button = CreateModuleTab(frameObject, def)
        if index == 1 then button:SetPoint("TOPLEFT", frameObject, "TOPRIGHT", 0, -36)
        else button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -20) end
        button:SetChecked(def.key == "messages")
        tabs[def.key] = button
        previous = button
    end
    frameObject.BearMinimumWhispersModuleTabs = tabs
    frameObject.BearMinimumActiveWhispersView = frameObject.BearMinimumActiveWhispersView or "messages"
    return tabs
end

local function GetPopupEditBox(popup)
    if not popup then return nil end
    if popup.editBox then return popup.editBox end
    if popup.EditBox then return popup.EditBox end
    local name = popup.GetName and popup:GetName() or nil
    return name and _G[name .. "EditBox"] or nil
end

local function SetCopyDiscordPopupText(popup)
    local editBox = GetPopupEditBox(popup)
    if not editBox then return end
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
            OnShow = function(self) SetCopyDiscordPopupText(self) end,
            EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
            EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
        }
    end
    if StaticPopup_Show then
        local popup = StaticPopup_Show(COPY_DISCORD_POPUP)
        SetCopyDiscordPopupText(popup)
    end
end

local function ResolveNativeTitle(frameObject)
    local title = frameObject and frameObject.TitleContainer and frameObject.TitleContainer.TitleText or frameObject and frameObject.TitleText
    if frameObject and title then frameObject.TitleText = title end
    return title
end

local function EnsureDiscordTitleLink(frameObject)
    if not frameObject then return nil end
    if frameObject.BearMinimumDiscordTitleLink121 then return frameObject.BearMinimumDiscordTitleLink121 end

    local title = ResolveNativeTitle(frameObject)
    local parent = frameObject.TitleContainer or (title and title.GetParent and title:GetParent()) or frameObject
    local button = CreateFrame("Button", nil, parent)
    button:RegisterForClicks("LeftButtonUp")
    button:SetFrameLevel((parent.GetFrameLevel and parent:GetFrameLevel() or frameObject:GetFrameLevel() or 1) + 20)

    local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("CENTER")
    text:SetWordWrap(false)
    text:SetText(DISCORD_SHORT)
    text:SetTextColor(0.30, 0.65, 1.00, 1)
    button.Text = text

    button:SetScript("OnClick", ShowCopyDiscordPopup)
    button:SetScript("OnEnter", function()
        text:SetTextColor(0.55, 0.80, 1.00, 1)
        if GameTooltip then
            GameTooltip:SetOwner(button, "ANCHOR_BOTTOM")
            GameTooltip:SetText("Willbearal's Workshop Discord", 1, 0.82, 0)
            GameTooltip:AddLine("Click to copy the permanent Discord link.", 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function()
        text:SetTextColor(0.30, 0.65, 1.00, 1)
        if GameTooltip then GameTooltip:Hide() end
    end)

    frameObject.BearMinimumDiscordTitleLink121 = button
    return button
end

local function ApplyCompactTitleClearance(frameObject)
    if not (frameObject and frameObject.BearMinimumCommunitiesMinimized == true) then return end
    local title = ResolveNativeTitle(frameObject)
    local linkButton = frameObject.BearMinimumDiscordTitleLink121
    local controls = frameObject.MaximizeMinimizeFrame
    if not (title and linkButton and controls and title.GetPoint and linkButton.GetRight and controls.GetLeft) then return end
    local linkRight, controlsLeft = linkButton:GetRight(), controls:GetLeft()
    if not (linkRight and controlsLeft) then return end
    local excess = (linkRight + CONTROL_GAP) - controlsLeft
    if excess <= 0 then return end
    local point, relativeTo, relativePoint, xOffset, yOffset = title:GetPoint(1)
    if point ~= "TOPLEFT" or relativeTo ~= frameObject or relativePoint ~= "TOPLEFT" then return end
    local nextX = math.max(MIN_COMPACT_LEFT, (xOffset or 0) - math.ceil(excess))
    if nextX >= (xOffset or 0) then return end
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", frameObject, "TOPLEFT", nextX, yOffset or -4)
end

ApplyBranding = function(frameObject)
    frameObject = frameObject or shellFrame
    if not frameObject then return false end
    if frameObject.SetTitle then frameObject:SetTitle(HEADER_PRODUCT) end
    local title = ResolveNativeTitle(frameObject)
    if title then
        title:SetText(HEADER_PRODUCT)
        title:SetJustifyH("LEFT")
        title:SetWordWrap(false)
        title:Show()
    end
    if frameObject.BearMinimumCreatorByline then
        frameObject.BearMinimumCreatorByline:SetText("")
        frameObject.BearMinimumCreatorByline:Hide()
    end
    if frameObject.Portrait and frameObject.Portrait.SetTexture then
        frameObject.Portrait:SetTexture(ICON_TEXTURE)
        frameObject.Portrait:Show()
    end
    local overlayPortrait = frameObject.BearMinimumPortraitOverlay and frameObject.BearMinimumPortraitOverlay.Portrait
    if overlayPortrait and overlayPortrait.SetTexture then overlayPortrait:SetTexture(ICON_TEXTURE); overlayPortrait:Show() end

    local linkButton = EnsureDiscordTitleLink(frameObject)
    if title and linkButton and linkButton.Text then
        local fontObject = title.GetFontObject and title:GetFontObject() or nil
        if fontObject and linkButton.Text.SetFontObject then linkButton.Text:SetFontObject(fontObject) end
        linkButton.Text:SetText(DISCORD_SHORT)
        local productWidth = math.ceil((title.GetStringWidth and title:GetStringWidth()) or 62)
        local linkWidth = math.ceil((linkButton.Text.GetStringWidth and linkButton.Text:GetStringWidth()) or 128)
        local totalWidth = productWidth + 4 + linkWidth
        local shellWidth = math.max(220, tonumber(frameObject.GetWidth and frameObject:GetWidth()) or 322)
        local left = math.floor((shellWidth - totalWidth) / 2)
        local minimumLeft = frameObject.BearMinimumCommunitiesMinimized == true and 56 or 78
        local rightLimit = shellWidth - 46
        left = math.max(minimumLeft, left)
        if left + totalWidth > rightLimit then left = math.max(minimumLeft, rightLimit - totalWidth) end

        title:ClearAllPoints()
        title:SetPoint("TOPLEFT", frameObject, "TOPLEFT", left, -4)
        title:SetWidth(productWidth + 1)
        title:SetHeight(18)
        linkButton:ClearAllPoints()
        linkButton:SetPoint("LEFT", title, "RIGHT", 4, 0)
        linkButton:SetSize(linkWidth + 4, 18)
        if linkButton.SetAlpha then linkButton:SetAlpha(1) end
        if linkButton.Text.SetDrawLayer then linkButton.Text:SetDrawLayer("OVERLAY", 7) end
        linkButton:Show()
    end

    if frameObject.HookScript and not frameObject.BearMinimumBrandingSizeHook121 then
        frameObject.BearMinimumBrandingSizeHook121 = true
        frameObject:HookScript("OnSizeChanged", function() Defer(function() ApplyBranding(frameObject) end) end)
    end
    Defer(function() ApplyCompactTitleClearance(frameObject) end)
    return true
end

local function SetMaximizeMinimizeButtonState(frameObject, minimized)
    local controls = frameObject and frameObject.MaximizeMinimizeFrame
    if not controls then return end
    if controls.MinimizeButton then controls.MinimizeButton:SetShown(not minimized) end
    if controls.MaximizeButton then controls.MaximizeButton:SetShown(minimized) end
end

local function ApplyShellDisplayMode(frameObject, minimized)
    if not frameObject then return end
    frameObject.BearMinimumCommunitiesMinimized = minimized and true or false
    local leftPane = frameObject.BearMinimumCommunitiesListPane
    local rightPane = frameObject.BearMinimumMemberListPane
    local chatPane = frameObject.BearMinimumChatPane
    local leftScrollBar = frameObject.BearMinimumCommunitiesListScrollBar
    local rightScrollBar = frameObject.BearMinimumMemberListScrollBar

    if minimized then
        frameObject:SetSize(MINIMIZED_WIDTH, MINIMIZED_HEIGHT)
        if leftPane then leftPane:Hide() end
        if rightPane then rightPane:Hide() end
        if leftScrollBar then leftScrollBar:Hide() end
        if rightScrollBar then rightScrollBar:Hide() end
        if chatPane then
            chatPane:ClearAllPoints()
            chatPane:SetPoint("TOPLEFT", frameObject, "TOPLEFT", 13, -67)
            chatPane:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMRIGHT", -35, 36)
            chatPane:Show()
        end
        if ButtonFrameTemplateMinimizable_HidePortrait then ButtonFrameTemplateMinimizable_HidePortrait(frameObject) end
        if frameObject.BearMinimumPortraitOverlay then frameObject.BearMinimumPortraitOverlay:Hide() end
    else
        frameObject:SetSize(NORMAL_WIDTH, NORMAL_HEIGHT)
        if leftPane then
            leftPane:ClearAllPoints()
            leftPane:SetPoint("TOPLEFT", frameObject, "TOPLEFT", -1, -63)
            leftPane:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMLEFT", 170, 29)
            leftPane:Show()
        end
        if rightPane then
            rightPane:ClearAllPoints()
            rightPane:SetPoint("TOPLEFT", frameObject, "TOPRIGHT", -168, -63)
            rightPane:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMRIGHT", -26, 28)
            rightPane:Show()
        end
        if leftScrollBar and leftPane then
            leftScrollBar:ClearAllPoints()
            leftScrollBar:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 4, -3)
            leftScrollBar:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMRIGHT", 4, 2)
            leftScrollBar:Show()
        end
        if rightScrollBar then rightScrollBar:Show() end
        if chatPane and leftPane and rightPane then
            chatPane:ClearAllPoints()
            chatPane:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 31, -6)
            chatPane:SetPoint("BOTTOMRIGHT", rightPane, "BOTTOMLEFT", -19, 28)
            chatPane:Show()
        end
        if ButtonFrameTemplateMinimizable_ShowPortrait then ButtonFrameTemplateMinimizable_ShowPortrait(frameObject) end
        if frameObject.BearMinimumPortraitOverlay then frameObject.BearMinimumPortraitOverlay:Show() end
    end
    SetMaximizeMinimizeButtonState(frameObject, minimized)
    if ApplyBranding then ApplyBranding(frameObject) end
end

function BearMinimum_ApplyCommunitiesDisplayMode(frameObject, minimized)
    frameObject = frameObject or shellFrame
    if not frameObject then return false end
    ApplyShellDisplayMode(frameObject, minimized == true)
    return true
end

local function ConfigureMaximizeMinimizeControls(frameObject)
    local controls = frameObject.MaximizeMinimizeFrame
    if not controls then
        controls = CreateFrame("Frame", nil, frameObject, "MaximizeMinimizeButtonFrameTemplate")
        if frameObject.CloseButton then controls:SetPoint("RIGHT", frameObject.CloseButton, "LEFT", 0, 0) end
        frameObject.MaximizeMinimizeFrame = controls
    end
    if controls.SetOnMaximizedCallback then controls:SetOnMaximizedCallback(function() ApplyShellDisplayMode(frameObject, false) end) end
    if controls.SetOnMinimizedCallback then controls:SetOnMinimizedCallback(function() ApplyShellDisplayMode(frameObject, true) end) end
    SetMaximizeMinimizeButtonState(frameObject, false)
end

local function IsGuildFrameMinimized(realFrame)
    if not realFrame then return false end
    if realFrame.GetDisplayMode and COMMUNITIES_FRAME_DISPLAY_MODES then
        local ok, displayMode = pcall(realFrame.GetDisplayMode, realFrame)
        if ok and displayMode == COMMUNITIES_FRAME_DISPLAY_MODES.MINIMIZED then return true end
    end
    return realFrame.GetWidth and (realFrame:GetWidth() or NORMAL_WIDTH) < 500 or false
end

local function CreateShellFrame()
    if shellFrame then return shellFrame end
    shellFrame = CreateFrame("Frame", SHELL_NAME, UIParent, "ButtonFrameTemplateMinimizable")
    shellFrame:SetSize(NORMAL_WIDTH, NORMAL_HEIGHT)
    shellFrame:SetPoint("CENTER")
    shellFrame:SetClampedToScreen(true)
    shellFrame:SetToplevel(true)

    CreatePortraitOverlay(shellFrame)
    CreateArchitecturePlaceholders(shellFrame)
    ConfigureMaximizeMinimizeControls(shellFrame)
    CreateShellViewTabs(shellFrame)
    EnsureModuleTabs(shellFrame)
    ApplyShellDisplayMode(shellFrame, false)
    ApplyBranding(shellFrame)

    if UISpecialFrames then
        local found = false
        for _, frameName in ipairs(UISpecialFrames) do if frameName == SHELL_NAME then found = true; break end end
        if not found then table.insert(UISpecialFrames, SHELL_NAME) end
    end

    shellFrame:SetScript("OnShow", function()
        UpdateViewTabs("chat")
        ApplyBranding(shellFrame)
    end)
    shellFrame:Hide()
    return shellFrame
end

local function RefreshGuildTabs()
    local realFrame = _G[REAL_FRAME_NAME]
    if not realFrame then
        if guildTabsOverlay then guildTabsOverlay:Hide() end
        return
    end
    local overlay = CreateGuildTabsOverlay(realFrame)
    if not overlay then return end
    overlay:ClearAllPoints()
    overlay:SetPoint("TOPLEFT", realFrame, "BOTTOMLEFT", 18, 2)
    if realFrame.GetFrameStrata then overlay:SetFrameStrata(realFrame:GetFrameStrata()) end
    if realFrame.GetFrameLevel then overlay:SetFrameLevel((realFrame:GetFrameLevel() or 1) + 20) end
    if realFrame:IsShown() and not (shellFrame and shellFrame:IsShown()) then overlay:Show(); UpdateViewTabs("guild")
    else overlay:Hide() end
end

local function QueueGuildTabsRefresh()
    Defer(RefreshGuildTabs)
end

local function InstallGuildToggleHook()
    if guildToggleHookInstalled or not hooksecurefunc or not ToggleGuildFrame then return end
    hooksecurefunc("ToggleGuildFrame", QueueGuildTabsRefresh)
    guildToggleHookInstalled = true
end

local function InstallNativePanelHideHook()
    if guildPanelHideHookInstalled or type(hooksecurefunc) ~= "function" or type(HideUIPanel) ~= "function" then return end
    hooksecurefunc("HideUIPanel", function(frame)
        if frame and frame == _G[REAL_FRAME_NAME] and guildTabsOverlay then guildTabsOverlay:Hide() end
    end)
    guildPanelHideHookInstalled = true
end

OpenGuildView = function()
    local realFrame = _G[REAL_FRAME_NAME]
    if realFrame and realFrame.IsShown and realFrame:IsShown() then UpdateViewTabs("guild"); return true end
    if shellFrame and shellFrame:IsShown() then shellFrame:Hide() end
    if guildTabsOverlay then guildTabsOverlay:Hide() end
    if ToggleGuildFrame then ToggleGuildFrame(); return true end
    return false
end

OpenChatView = function()
    local realFrame = _G[REAL_FRAME_NAME]
    local shell = CreateShellFrame()
    if realFrame and realFrame.IsShown and realFrame:IsShown() then
        CopyFrameGeometry(realFrame, shell)
        ApplyShellDisplayMode(shell, IsGuildFrameMinimized(realFrame))
        if ToggleGuildFrame then ToggleGuildFrame() else realFrame:Hide() end
    end
    if guildTabsOverlay then guildTabsOverlay:Hide() end
    shell:Show()
    UpdateViewTabs("chat")
    return true
end

function BearMinimum_EnsureCommunitiesShell()
    return CreateShellFrame()
end

function BearMinimum_EnsureWhispersModuleTabs(frameObject)
    return EnsureModuleTabs(frameObject or CreateShellFrame())
end

function BearMinimum_ApplyCommunitiesBranding(frameObject)
    return ApplyBranding(frameObject or CreateShellFrame())
end

function BearMinimum_RefreshCommunitiesGuildTabs()
    RefreshGuildTabs()
end

function BearMinimum_OpenCommunitiesGuildView()
    return OpenGuildView()
end

function BearMinimum_OpenCommunitiesChatView()
    return OpenChatView()
end

function BearMinimum_ToggleCommunitiesChatView()
    local shell = CreateShellFrame()
    if shell:IsShown() then shell:Hide(); return true end
    return OpenChatView()
end

local function RetargetBearMinimumChatShortcut()
    local buttonName = COS_CHAT_SHORTCUT_BUTTON_NAME or "BearMinimumOpenChatsShortcutButton"
    local shortcutButton = _G[buttonName]
    if not shortcutButton then return false end
    shortcutButton:SetScript("OnClick", function() BearMinimum_ToggleCommunitiesChatView() end)
    return true
end

InstallGuildToggleHook()
InstallNativePanelHideHook()
RetargetBearMinimumChatShortcut()
_G.BearMinimumCommunitiesShellBuilderActive = true
