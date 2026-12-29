-- CS-133 / BearMinimum 2.0.158
-- Canonical presentation owner for every BearMinimum Whispers tab except Messages.
--
-- The Ryan-approved SpamGuard presentation is the reference: one shared header
-- band, one viewport geometry, one content-width rule, and the same Blizzard
-- MinimalScrollBar construction/placement. Each tab keeps only its own content.

local SHELL_NAME = "BearMinimumCommunitiesFrame"

local SPAM_DESCRIPTION = "Filters selected chat channels using blocked keyword rules."
local SPAM_CONTENT_TITLE = "Channels for new keyword"
local BRISK_DESCRIPTION = "Saved replies and Smart Craft Reply Assist settings."
local BRISK_OLD_DESCRIPTION = "Adds saved quick replies to customer Chat."

local NON_MESSAGES = {
    orderscout = true,
    spamguard = true,
    briskreply = true,
    benchlist = true,
    analytics = true,
    help = true,
}

local HEADER_COPY = {
    orderscout = { "OrderScout", "Lead scanning and matching controls." },
    briskreply = { "BriskReply", BRISK_DESCRIPTION },
    benchlist = { "BenchList", "Manage social boundaries, durations, reasons, ignore, and removal actions." },
    analytics = { "Analytics", "OrderScout demand and crafting-request signal." },
    help = { "Settings", "" },
}

local function GetShell()
    return _G[SHELL_NAME]
end

local function ActiveKey(shell)
    return shell and shell.BearMinimumActiveWhispersView or "messages"
end

local function FindExactText(frameObject, exactText, depth)
    if not (frameObject and exactText) then return nil end
    depth = depth or 0
    if depth > 6 then return nil end

    if frameObject.GetRegions then
        for _, region in ipairs({ frameObject:GetRegions() }) do
            if region and region.GetText and region:GetText() == exactText then
                return region
            end
        end
    end

    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            local found = FindExactText(child, exactText, depth + 1)
            if found then return found end
        end
    end
    return nil
end

local function FindTextContaining(frameObject, needle, depth)
    if not (frameObject and needle) then return nil end
    depth = depth or 0
    if depth > 6 then return nil end

    if frameObject.GetRegions then
        for _, region in ipairs({ frameObject:GetRegions() }) do
            if region and region.GetText then
                local text = region:GetText()
                if type(text) == "string" and text:find(needle, 1, true) then
                    return region
                end
            end
        end
    end

    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            local found = FindTextContaining(child, needle, depth + 1)
            if found then return found end
        end
    end
    return nil
end

local function FindButtonByText(frameObject, exactText, depth)
    if not (frameObject and exactText) then return nil end
    depth = depth or 0
    if depth > 6 then return nil end

    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            if child then
                local text = child.GetText and child:GetText() or nil
                if not text and child.Text and child.Text.GetText then
                    text = child.Text:GetText()
                end
                if text == exactText and child.SetPoint then
                    return child
                end
                local found = FindButtonByText(child, exactText, depth + 1)
                if found then return found end
            end
        end
    end
    return nil
end

local function GetView(shell, key)
    if not shell then return nil end
    if key == "orderscout" then
        return shell.BearMinimumOrderScoutView
    end

    if key == "spamguard" then
        return shell.BearMinimumSpamGuardView200
    elseif key == "briskreply" then
        return shell.BearMinimumBriskReplyView200
    end

    if (key == "benchlist" or key == "analytics" or key == "help") and shell.GetChildren then
        for _, child in ipairs({ shell:GetChildren() }) do
            if child and child.BearMinimumWhispersViewKey133 == key then
                return child
            end
        end
    end
    return nil
end

local function GetScroll(view)
    return view and (view.scroll or view.Scroll or view.BearMinimumReferenceScroll138) or nil
end

local function GetContent(view)
    return view and (view.content or view.Content or view.BearMinimumReferenceContent138) or nil
end

local function HideHeaderSeparator(content, oldDescription)
    if not (content and oldDescription and content.GetRegions) then return end
    for _, region in ipairs({ content:GetRegions() }) do
        if region and region.GetPoint then
            local _, relativeTo = region:GetPoint(1)
            if relativeTo == oldDescription then
                region:Hide()
            end
        end
    end
end

local function EnsureReferenceHeader(shell)
    local header = shell.BearMinimumNonMessagesHeader138 or shell.BearMinimumSpamGuardHeader129
    if not header then
        header = CreateFrame("Frame", nil, shell)
        header:SetFrameLevel((shell:GetFrameLevel() or 1) + 35)
        header:EnableMouse(false)
    end

    shell.BearMinimumNonMessagesHeader138 = header
    shell.BearMinimumSpamGuardHeader129 = header

    if not header.BearMinimumReferenceTitle138 then
        local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetJustifyH("LEFT")
        title:SetWordWrap(false)
        header.BearMinimumReferenceTitle138 = title
    end

    if not header.description then
        local description = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        description:SetJustifyH("LEFT")
        description:SetWordWrap(false)
        header.description = description
    end

    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", shell, "TOPLEFT", 0, -23)
    header:SetPoint("TOPRIGHT", shell, "TOPRIGHT", 0, -23)
    header:SetHeight(51)
    if header.SetFrameLevel then
        header:SetFrameLevel((shell:GetFrameLevel() or 1) + 35)
    end
    return header
end

local function EnsureHelpSponsorBlock(header)
    if not header then return nil end
    if header.BearMinimumHelpSponsor138 then return header.BearMinimumHelpSponsor138 end

    local block = CreateFrame("Frame", nil, header)
    block:SetSize(218, 43)
    block:SetFrameLevel((header:GetFrameLevel() or 1) + 1)

    local brought = block:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    brought:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 0)
    brought:SetText("Addon brought to you by:")
    brought:SetTextColor(0.65, 0.65, 0.65, 1)

    local workshop = block:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    workshop:SetPoint("TOPLEFT", brought, "BOTTOMLEFT", 0, -1)
    workshop:SetText("Willbearal's Workshop")

    local creator = block:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    creator:SetPoint("TOPLEFT", workshop, "BOTTOMLEFT", 0, -1)
    creator:SetText("Created by Willbearal-Area52")
    creator:SetTextColor(0.65, 0.65, 0.65, 1)

    block:Hide()
    header.BearMinimumHelpSponsor138 = block
    return block
end

local function PlaceHeaderStatusControl(header, control)
    if not (header and control) then return end
    if control.GetParent and control:GetParent() ~= header and control.SetParent then
        control:SetParent(header)
    end
    control:ClearAllPoints()
    control:SetPoint("LEFT", header, "LEFT", 83, 0)
    if control.SetFrameLevel then
        control:SetFrameLevel((header:GetFrameLevel() or 1) + 1)
    end
    control:Show()
end

local function AnchorHeaderDescription(header, description, control, text)
    if not (header and description) then return end
    description:SetText(text or "")
    description:ClearAllPoints()
    if control and control.Text then
        description:SetPoint("LEFT", control.Text, "RIGHT", 18, 0)
    elseif control then
        description:SetPoint("LEFT", control, "RIGHT", 18, 0)
    else
        description:SetPoint("LEFT", header, "LEFT", 83, 0)
    end
    description:SetPoint("RIGHT", header, "RIGHT", -30, 0)
    description:Show()
end

local function ApplyReferenceHeader(shell, key, view)
    local header = EnsureReferenceHeader(shell)
    local title = header.BearMinimumReferenceTitle138
    local description = header.description
    local helpSponsor = EnsureHelpSponsorBlock(header)
    if helpSponsor then helpSponsor:SetShown(key == "help") end

    local spamView = shell.BearMinimumSpamGuardView200
    local spamEnabled = spamView and spamView.enabled or nil
    local briskView = shell.BearMinimumBriskReplyView200
    local briskEnabled = briskView and briskView.enabled or nil

    if key == "spamguard" then
        if title then title:Hide() end
        if briskEnabled then briskEnabled:Hide() end
        PlaceHeaderStatusControl(header, spamEnabled)
        AnchorHeaderDescription(header, description, spamEnabled, SPAM_DESCRIPTION)
    elseif key == "briskreply" then
        if title then title:Hide() end
        if spamEnabled then spamEnabled:Hide() end
        PlaceHeaderStatusControl(header, briskEnabled)
        AnchorHeaderDescription(header, description, briskEnabled, BRISK_DESCRIPTION)
    elseif key == "help" then
        if spamEnabled then spamEnabled:Hide() end
        if briskEnabled then briskEnabled:Hide() end
        local copy = HEADER_COPY.help
        if helpSponsor then
            helpSponsor:ClearAllPoints()
            helpSponsor:SetPoint("TOPRIGHT", header, "TOPRIGHT", -34, -4)
        end
        if title then
            title:SetText(copy[1])
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT", header, "TOPLEFT", 83, -8)
            title:Show()
        end
        if description then
            description:SetText(copy[2])
            description:ClearAllPoints()
            if title then
                description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
            else
                description:SetPoint("TOPLEFT", header, "TOPLEFT", 83, -25)
            end
            if helpSponsor then
                description:SetPoint("RIGHT", helpSponsor, "LEFT", -16, 0)
            else
                description:SetPoint("RIGHT", header, "RIGHT", -30, 0)
            end
            description:SetJustifyH("LEFT")
            description:Show()
        end
    else
        if spamEnabled then spamEnabled:Hide() end
        if briskEnabled then briskEnabled:Hide() end
        local copy = HEADER_COPY[key]
        if title and copy then
            title:SetText(copy[1])
            title:ClearAllPoints()
            title:SetPoint("LEFT", header, "LEFT", 83, 0)
            title:Show()
        end
        if description and copy then
            description:SetText(copy[2])
            description:ClearAllPoints()
            if title then
                description:SetPoint("LEFT", title, "RIGHT", 18, 0)
            else
                description:SetPoint("LEFT", header, "LEFT", 83, 0)
            end
            description:SetPoint("RIGHT", header, "RIGHT", -30, 0)
            description:Show()
        end
    end

    if shell.BearMinimumSpamGuardHeader124 then
        shell.BearMinimumSpamGuardHeader124:Hide()
    end
    header:Show()
    return header
end

local function EnsureReferenceScrollBar(shell, view, scroll)
    if not (shell and view and scroll) then return nil end

    local minimal = scroll.BearMinimumReferenceMinimalScrollBar138
        or scroll.BearMinimumSpamGuardMinimalScrollBar129
        or scroll.BearMinimumSpamGuardMinimalScrollBar127

    if not minimal then
        local oldBar
        if type(COS_GetNativeScrollBar) == "function" then
            oldBar = COS_GetNativeScrollBar(scroll)
        else
            oldBar = scroll.ScrollBar or scroll.Scrollbar or scroll.scrollBar
        end

        minimal = CreateFrame("EventFrame", nil, view, "MinimalScrollBar")
        if minimal.SetHideIfUnscrollable then minimal:SetHideIfUnscrollable(true) end
        if minimal.SetHideTrackIfThumbExceedsTrack then minimal:SetHideTrackIfThumbExceedsTrack(true) end
        if ScrollUtil and type(ScrollUtil.InitScrollFrameWithScrollBar) == "function" then
            ScrollUtil.InitScrollFrameWithScrollBar(scroll, minimal)
        end

        scroll.BearMinimumReferenceLegacyScrollBar138 = oldBar
        if oldBar and oldBar ~= minimal then
            oldBar:Hide()
            if oldBar.SetAlpha then oldBar:SetAlpha(0) end
            if oldBar.EnableMouse then oldBar:EnableMouse(false) end
        end
    end

    scroll.BearMinimumReferenceMinimalScrollBar138 = minimal
    scroll.BearMinimumSpamGuardMinimalScrollBar129 = minimal
    scroll.ScrollBar = minimal

    minimal:ClearAllPoints()
    minimal:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 2, -2)
    minimal:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 2, 2)
    minimal:SetWidth(8)
    if minimal.SetFrameStrata then minimal:SetFrameStrata(shell:GetFrameStrata()) end
    if minimal.SetFrameLevel then minimal:SetFrameLevel((shell:GetFrameLevel() or 1) + 24) end
    minimal:Show()
    return minimal
end

local function AnchorReferenceBody(shell, view)
    if not (shell and view) then return end
    if view.GetParent and view:GetParent() ~= shell and view.SetParent then
        view:SetParent(shell)
    end

    view:ClearAllPoints()
    view:SetPoint("TOPLEFT", shell, "TOPLEFT", 7, -70)
    view:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -26, 30)
    if view.SetFrameStrata then view:SetFrameStrata(shell:GetFrameStrata()) end
    if view.SetFrameLevel then view:SetFrameLevel((shell:GetFrameLevel() or 1) + 20) end
end

local function AnchorReferenceScroll(shell, view, scroll)
    if not (shell and view and scroll) then return end
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 8, 0)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -4, 0)
    EnsureReferenceScrollBar(shell, view, scroll)
end

local function ReferenceContentWidth(shell)
    local shellWidth = shell and shell.GetWidth and shell:GetWidth() or nil
    if not shellWidth or shellWidth <= 0 then return nil end
    return math.max(400, shellWidth - 53)
end

local function ApplyContentWidth(shell, content)
    local width = ReferenceContentWidth(shell)
    if width and content and content.SetWidth then
        content:SetWidth(width)
    end
    return width
end

local function EnsureHelpScroll(view)
    if not view then return nil, nil end
    if view.BearMinimumReferenceScroll138 and view.BearMinimumReferenceContent138 then
        return view.BearMinimumReferenceScroll138, view.BearMinimumReferenceContent138
    end

    local oldBody = FindTextContaining(view, "|cffffd100BearMinimum|r") or FindTextContaining(view, "|cffffd100Messages|r")
    local bodyText = oldBody and oldBody.GetText and oldBody:GetText() or ""

    local scroll = CreateFrame("ScrollFrame", nil, view)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local nextValue = self:GetVerticalScroll() - (delta * 40)
        local maxValue = self:GetVerticalScrollRange() or 0
        if nextValue < 0 then nextValue = 0 end
        if nextValue > maxValue then nextValue = maxValue end
        self:SetVerticalScroll(nextValue)
    end)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(400, 300)
    scroll:SetScrollChild(content)

    if view.BearMinimumSettingsContainer then
        local sc = view.BearMinimumSettingsContainer
        sc:SetParent(content)
        sc:ClearAllPoints()
        sc:SetPoint("TOPLEFT", content, "TOPLEFT", 12, -8)
        sc:SetPoint("RIGHT", content, "RIGHT", -12, 0)
        sc:Show()
    else
        local body = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        body:SetPoint("TOPLEFT", content, "TOPLEFT", 14, -12)
        body:SetPoint("RIGHT", content, "RIGHT", -18, 0)
        body:SetJustifyH("LEFT")
        body:SetJustifyV("TOP")
        body:SetWordWrap(true)
        body:SetText(bodyText)
        end

    if oldBody then oldBody:Hide() end

    view.BearMinimumReferenceScroll138 = scroll
    view.BearMinimumReferenceContent138 = content
    view.BearMinimumReferenceHelpBody138 = body
    view.Scroll = scroll
    view.Content = content
    return scroll, content
end

local function SyncHelpContent(view, scroll, content)
    if not (view and scroll and content) then return end
    local sc = view.BearMinimumSettingsContainer
    local settingsHeight = tonumber(view.BearMinimumSettingsHeight) or (sc and sc.GetHeight and sc:GetHeight()) or 0
    local body = view.BearMinimumReferenceHelpBody138
    local bodyHeight = body and body.GetStringHeight and math.ceil(body:GetStringHeight() or 0) or 0
    local targetHeight = math.max(settingsHeight, bodyHeight)
    local viewportHeight = scroll.GetHeight and scroll:GetHeight() or 0
    content:SetHeight(math.max(300, viewportHeight, targetHeight + 24))
end

local function SyncBenchWrapper(shell, view)
    local wrapper = view and view.BearMinimumReferenceBenchWrapper138
    local content = view and view.BearMinimumReferenceBenchContent138
    local scroll = view and GetScroll(view)
    if not (wrapper and content and scroll) then return end

    local width = ReferenceContentWidth(shell)
    if width then
        wrapper:SetWidth(width)
        content:SetWidth(width)
    end

    local contentHeight = content.GetHeight and content:GetHeight() or 0
    local viewportHeight = scroll.GetHeight and scroll:GetHeight() or 0
    wrapper:SetHeight(math.max(viewportHeight, contentHeight + 72, 372))
end

local function EnsureBenchScrollStructure(shell, view, scroll, content)
    if not (shell and view and scroll and content) then return content end

    if view.BearMinimumReferenceBenchWrapper138 then
        SyncBenchWrapper(shell, view)
        return view.BearMinimumReferenceBenchWrapper138
    end

    local _, tableHeader = scroll:GetPoint(1)
    local search = view.Search
    local refresh = FindButtonByText(view, "Refresh")

    local wrapper = CreateFrame("Frame", nil, scroll)
    wrapper:SetSize(400, 372)
    scroll:SetScrollChild(wrapper)

    content:SetParent(wrapper)
    content:ClearAllPoints()
    content:SetPoint("TOPLEFT", wrapper, "TOPLEFT", 0, -72)
    content:SetPoint("RIGHT", wrapper, "RIGHT", 0, 0)

    if search then
        search:SetParent(wrapper)
        search:ClearAllPoints()
        search:SetSize(250, 24)
        search:SetPoint("TOPLEFT", wrapper, "TOPLEFT", 12, -8)
    end

    if refresh then
        refresh:SetParent(wrapper)
        refresh:ClearAllPoints()
        if search then
            refresh:SetPoint("LEFT", search, "RIGHT", 10, 0)
        else
            refresh:SetPoint("TOPLEFT", wrapper, "TOPLEFT", 12, -8)
        end
    end

    if tableHeader and tableHeader ~= view and tableHeader ~= scroll and tableHeader.SetParent then
        tableHeader:SetParent(wrapper)
        tableHeader:ClearAllPoints()
        tableHeader:SetPoint("TOPLEFT", wrapper, "TOPLEFT", 0, -42)
        tableHeader:SetPoint("RIGHT", wrapper, "RIGHT", 0, 0)
    end

    view.BearMinimumReferenceBenchWrapper138 = wrapper
    view.BearMinimumReferenceBenchContent138 = content
    view.BearMinimumReferenceBenchHeader138 = tableHeader
    view.BearMinimumReferenceBenchRefresh138 = refresh

    if type(view.Refresh) == "function" and not view.BearMinimumReferenceBenchRefreshWrapped138 then
        local originalRefresh = view.Refresh
        view.Refresh = function(...)
            local results = { originalRefresh(...) }
            SyncBenchWrapper(GetShell(), view)
            return unpack(results)
        end
        view.BearMinimumReferenceBenchRefreshWrapped138 = true
    end

    SyncBenchWrapper(shell, view)
    return wrapper
end

local function ApplySpamGuardContent(shell, view)
    local content = view and view.content
    if not content then return end

    local oldTitle = FindExactText(view, "SpamGuard")
    if oldTitle then oldTitle:Hide() end

    ApplyContentWidth(shell, content)

    local oldDescription = FindExactText(content, SPAM_DESCRIPTION)
    if oldDescription then
        oldDescription:Hide()
        HideHeaderSeparator(content, oldDescription)
    end

    local contentTitle = FindExactText(content, SPAM_CONTENT_TITLE)
    if contentTitle then
        contentTitle:ClearAllPoints()
        contentTitle:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -12)
    end

    if contentTitle and view.keywordInputRow then
        view.keywordInputRow:ClearAllPoints()
        view.keywordInputRow:SetPoint("TOPLEFT", contentTitle, "BOTTOMLEFT", 0, -42)
        view.keywordInputRow:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end
    if view.keywordInputRow and view.keywordList then
        view.keywordList:ClearAllPoints()
        view.keywordList:SetPoint("TOPLEFT", view.keywordInputRow, "BOTTOMLEFT", 0, -14)
        view.keywordList:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end
end

local function ApplyBriskReplyContent(shell, view, content)
    if not (view and content) then return end

    ApplyContentWidth(shell, content)

    local oldDescription = FindExactText(content, BRISK_OLD_DESCRIPTION)
    if oldDescription then
        oldDescription:Hide()
        HideHeaderSeparator(content, oldDescription)
    end

    if view.headingRow then
        view.headingRow:ClearAllPoints()
        view.headingRow:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -12)
        view.headingRow:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end
end

local function ApplyBenchListContent(shell, view, scroll, content)
    local title = FindExactText(view, "BenchList")
    if title then title:Hide() end

    local description = FindExactText(
        view,
        "Manage social boundaries here. Right-click an entry for section, duration, reason, ignore, and removal actions."
    )
    if description then description:Hide() end

    EnsureBenchScrollStructure(shell, view, scroll, content)
    SyncBenchWrapper(shell, view)
end

local function ApplyAnalyticsContent(shell, view, content)
    local title = FindExactText(view, "Analytics")
    if title then title:Hide() end
    local subtitle = FindExactText(view, "OrderScout demand and crafting-request signal")
    if subtitle then subtitle:Hide() end

    -- Analytics refreshes through its normal page lifecycle. The prior manual
    -- Refresh button is not part of the approved interface and must never enter
    -- the reused shared header.
    local refresh = view.BearMinimumReferenceAnalyticsRefresh138 or FindButtonByText(view, "Refresh")
    if refresh then
        view.BearMinimumReferenceAnalyticsRefresh138 = refresh
        refresh:Hide()
        if refresh.EnableMouse then refresh:EnableMouse(false) end
    end

    ApplyContentWidth(shell, content)
end

local function ApplyStandardContent(shell, view, key, content)
    local copy = HEADER_COPY[key]
    local title = copy and FindExactText(view, copy[1]) or nil
    if title then title:Hide() end
    ApplyContentWidth(shell, content)
end

local function ApplyReferencePresentation(shell, refreshContent)
    shell = shell or GetShell()
    if not shell then return false end

    local key = ActiveKey(shell)
    if not NON_MESSAGES[key] then
        local header = shell.BearMinimumNonMessagesHeader138 or shell.BearMinimumSpamGuardHeader129
        if header then header:Hide() end
        return false
    end

    local view = GetView(shell, key)
    if not view then return false end

    if refreshContent and key ~= "spamguard" and type(view.Refresh) == "function" then
        view.Refresh()
    end

    local header = ApplyReferenceHeader(shell, key, view)
    AnchorReferenceBody(shell, view)

    local scroll
    local content
    if key == "help" then
        scroll, content = EnsureHelpScroll(view)
    else
        scroll = GetScroll(view)
        content = GetContent(view)
    end

    if scroll then
        AnchorReferenceScroll(shell, view, scroll)
    end

    if key == "spamguard" then
        ApplySpamGuardContent(shell, view)
    elseif key == "briskreply" then
        ApplyBriskReplyContent(shell, view, content)
    elseif key == "benchlist" then
        ApplyBenchListContent(shell, view, scroll, content)
    elseif key == "analytics" then
        ApplyAnalyticsContent(shell, view, content)
    elseif key == "help" then
        ApplyContentWidth(shell, content)
        SyncHelpContent(view, scroll, content)
    else
        ApplyStandardContent(shell, view, key, content)
    end

    local tabs = shell.BearMinimumWhispersModuleTabs
    local button = tabs and tabs[key]
    if button and button.SetChecked then button:SetChecked(true) end

    view:Show()
    return true
end

_G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation = ApplyReferencePresentation

local function Attach()
    local shell = GetShell()
    if not shell then return end

    if shell.HookScript and not shell.BearMinimumNonMessagesReferenceShow138 then
        shell:HookScript("OnShow", function()
            ApplyReferencePresentation(shell, false)
        end)
        shell.BearMinimumNonMessagesReferenceShow138 = true
    end

    ApplyReferencePresentation(shell, false)
end

if type(hooksecurefunc) == "function" and type(BearMinimum_RefreshCommunitiesSplitStatusControls) == "function" then
    hooksecurefunc("BearMinimum_RefreshCommunitiesSplitStatusControls", function()
        ApplyReferencePresentation(GetShell(), false)
    end)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", Attach)

Attach()
