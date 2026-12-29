-- CS-133 / BearMinimum 2.0.182
-- BenchList pinned-control correction.
--
-- CommunitiesPrimaryRetire121 originally created the BenchList search row and
-- column header outside the ScrollFrame. CommunitiesSpamGuardReference138 later
-- wrapped those controls into the scroll child while normalizing non-Messages
-- pages. Restore the intended ownership boundary: search + header are fixed UI;
-- only the BenchList data content belongs to the scrolling region.

local SHELL_NAME = "BearMinimumCommunitiesFrame"

local function GetShell()
    return _G[SHELL_NAME]
end

local function IsBenchListActive(shell)
    return shell
        and shell:IsShown()
        and shell.BearMinimumActiveWhispersView == "benchlist"
end

local function GetBenchListView(shell)
    shell = shell or GetShell()
    if not (shell and shell.GetChildren) then return nil end
    for _, child in ipairs({ shell:GetChildren() }) do
        if child and child.BearMinimumWhispersViewKey133 == "benchlist" then
            return child
        end
    end
    return nil
end

local function GetDirectRegionTexts(frameObject)
    local texts = {}
    if not (frameObject and frameObject.GetRegions) then return texts end
    for _, region in ipairs({ frameObject:GetRegions() }) do
        if region and region.GetText then
            local text = region:GetText()
            if type(text) == "string" and text ~= "" then
                texts[text] = true
            end
        end
    end
    return texts
end

local function IsBenchHeader(frameObject)
    local texts = GetDirectRegionTexts(frameObject)
    return texts.Name == true
        and texts.Status == true
        and texts.Added == true
        and texts.Duration == true
        and texts.Expires == true
        and texts.Reason == true
end

local function FindBenchHeader(frameObject, depth)
    if not frameObject then return nil end
    depth = depth or 0
    if depth > 8 then return nil end
    if IsBenchHeader(frameObject) then return frameObject end
    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            local found = FindBenchHeader(child, depth + 1)
            if found then return found end
        end
    end
    return nil
end

local function FindButtonByText(frameObject, exactText, depth)
    if not (frameObject and exactText) then return nil end
    depth = depth or 0
    if depth > 8 then return nil end
    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            if child then
                local text = child.GetText and child:GetText() or nil
                if not text and child.Text and child.Text.GetText then
                    text = child.Text:GetText()
                end
                if text == exactText and child.SetPoint then return child end
                local found = FindButtonByText(child, exactText, depth + 1)
                if found then return found end
            end
        end
    end
    return nil
end

local function ReferenceContentWidth(shell)
    local shellWidth = shell and shell.GetWidth and shell:GetWidth() or 0
    if shellWidth <= 0 then return nil end
    return math.max(400, shellWidth - 53)
end

local function ReanchorMinimalScrollBar(shell, scroll)
    if not (shell and scroll) then return end
    local bar = scroll.BearMinimumReferenceMinimalScrollBar138
        or scroll.BearMinimumSpamGuardMinimalScrollBar129
        or scroll.ScrollBar
    if not bar then return end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 2, -2)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 2, 2)
    if bar.SetWidth then bar:SetWidth(8) end
    if bar.SetFrameStrata then bar:SetFrameStrata(shell:GetFrameStrata()) end
    if bar.SetFrameLevel then bar:SetFrameLevel((shell:GetFrameLevel() or 1) + 24) end
    bar:Show()
end

local ApplyPinnedBenchList

local function WrapRefresh(view)
    if not (view and type(view.Refresh) == "function") then return end
    if view.BearMinimumPinnedBenchRefreshWrapped182 then return end
    local priorRefresh = view.Refresh
    view.Refresh = function(...)
        local results = { priorRefresh(...) }
        ApplyPinnedBenchList(GetShell(), view)
        return unpack(results)
    end
    view.BearMinimumPinnedBenchRefreshWrapped182 = true
end

ApplyPinnedBenchList = function(shell, view)
    shell = shell or GetShell()
    view = view or GetBenchListView(shell)
    if not (shell and view) then return false end

    local scroll = view.Scroll or view.scroll
    local content = view.Content or view.content
    local search = view.Search
    if not (scroll and content and search) then return false end

    local header = view.BearMinimumPinnedBenchHeader182 or FindBenchHeader(view)
    if not header then return false end
    view.BearMinimumPinnedBenchHeader182 = header

    local refresh = view.BearMinimumPinnedBenchRefresh182 or FindButtonByText(view, "Refresh")
    view.BearMinimumPinnedBenchRefresh182 = refresh

    -- Reference138 may already have created its historical wrapper before this
    -- correction runs. Keep the wrapper object so Reference138 will not recreate
    -- it later, but remove every live control from it and stop using it as the
    -- ScrollFrame child.
    local wrapper = view.BearMinimumReferenceBenchWrapper138

    if search.GetParent and search:GetParent() ~= view then search:SetParent(view) end
    search:ClearAllPoints()
    search:SetSize(250, 24)
    search:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -8)
    if search.SetFrameLevel then search:SetFrameLevel((view:GetFrameLevel() or 1) + 3) end
    search:Show()

    if refresh then
        if refresh.GetParent and refresh:GetParent() ~= view then refresh:SetParent(view) end
        refresh:ClearAllPoints()
        refresh:SetPoint("LEFT", search, "RIGHT", 10, 0)
        if refresh.SetFrameLevel then refresh:SetFrameLevel((view:GetFrameLevel() or 1) + 3) end
        refresh:Show()
    end

    if header.GetParent and header:GetParent() ~= view then header:SetParent(view) end
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", view, "TOPLEFT", 8, -42)
    header:SetHeight(24)
    local width = ReferenceContentWidth(shell)
    if width and header.SetWidth then header:SetWidth(width) end
    if header.SetFrameLevel then header:SetFrameLevel((view:GetFrameLevel() or 1) + 2) end
    header:Show()

    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -4, 0)
    if scroll.SetFrameLevel then scroll:SetFrameLevel((view:GetFrameLevel() or 1) + 1) end

    if content.GetParent and content:GetParent() ~= scroll then content:SetParent(scroll) end
    content:ClearAllPoints()
    content:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    if width and content.SetWidth then content:SetWidth(width) end
    if scroll.SetScrollChild then scroll:SetScrollChild(content) end

    if wrapper then
        wrapper:Hide()
    end

    ReanchorMinimalScrollBar(shell, scroll)

    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
    local maxScroll = math.max(0, tonumber(scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0)
    local current = math.max(0, tonumber(scroll.GetVerticalScroll and scroll:GetVerticalScroll()) or 0)
    if current > maxScroll and scroll.SetVerticalScroll then
        scroll:SetVerticalScroll(maxScroll)
    end

    WrapRefresh(view)

    if view.HookScript and not view.BearMinimumPinnedBenchSizeHook182 then
        view.BearMinimumPinnedBenchSizeHook182 = true
        view:HookScript("OnSizeChanged", function()
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    local liveShell = GetShell()
                    if IsBenchListActive(liveShell) then
                        ApplyPinnedBenchList(liveShell, view)
                    end
                end)
            end
        end)
    end

    return true
end

local function ApplySoon()
    local shell = GetShell()
    if not IsBenchListActive(shell) then return end
    local function Run()
        ApplyPinnedBenchList(shell, GetBenchListView(shell))
    end
    Run()
    if C_Timer and C_Timer.After then C_Timer.After(0, Run) end
end

if type(hooksecurefunc) == "function"
    and type(BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation) == "function" then
    hooksecurefunc("BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation", function()
        ApplySoon()
    end)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", ApplySoon)

ApplySoon()
