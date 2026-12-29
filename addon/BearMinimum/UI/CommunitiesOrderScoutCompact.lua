-- CS-133 / BearMinimum 2.0.180
-- Compact OrderScout-only layout correction.
--
-- 2.0.179 established the accepted OrderScout state ownership, saved channel
-- configuration, Crafting Status control, and automation policy. This file changes
-- only the migrated OrderScout page layout: keep those controls together at the top,
-- remove the dead vertical gaps left by retired controls, and size the scroll child
-- to the actual keyword content instead of the historical fixed-height surface.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local ApplyCompactOrderScout

local function GetShell()
    return _G[SHELL_NAME]
end

local function GetView(shell)
    shell = shell or GetShell()
    return shell and shell.BearMinimumOrderScoutView or nil
end

local function FindTextContaining(frameObject, needle, depth)
    if not (frameObject and needle) then return nil end
    depth = depth or 0
    if depth > 8 then return nil end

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

local function GetModeRows(view)
    local rows = view and view.BearMinimumModeRows179 or nil
    if type(rows) ~= "table" or not rows[1] or not rows[2] or not rows[3] then
        return nil
    end
    return rows
end

local function GetFirstChannelCheck(view)
    if not (view and type(view.channelChecks) == "table") then return nil end

    for _, channelName in ipairs(COS_ChannelNames or {}) do
        if view.channelChecks[channelName] then
            return view.channelChecks[channelName]
        end
    end

    for _, channelName in ipairs({ "Trade", "Services", "General", "LookingForGroup", "Guild" }) do
        if view.channelChecks[channelName] then
            return view.channelChecks[channelName]
        end
    end

    for _, check in pairs(view.channelChecks) do
        if check then return check end
    end
    return nil
end

local function GetKeywordCount()
    if type(COS_ProfileDB) ~= "function" then return 0 end
    local ok, profile = pcall(COS_ProfileDB)
    if not ok or type(profile) ~= "table" or type(profile.keywords) ~= "table" then
        return 0
    end
    return #profile.keywords
end

local function FindModeSeparator(view, rows)
    if not (view and view.content and rows) then return nil end
    if view.BearMinimumCompactModeSeparator180 then
        return view.BearMinimumCompactModeSeparator180
    end

    local retired = rows.retired
    if retired and view.content.GetRegions then
        for _, region in ipairs({ view.content:GetRegions() }) do
            if region and region.GetObjectType and region:GetObjectType() == "Texture" and region.GetPoint then
                local _, relativeTo = region:GetPoint(1)
                if relativeTo == retired then
                    view.BearMinimumCompactModeSeparator180 = region
                    return region
                end
            end
        end
    end
    return nil
end

local function SyncCompactScrollExtent(view)
    if not (view and view.content and view.scroll and view.keywordList) then return end

    local content = view.content
    local scroll = view.scroll
    local keywordList = view.keywordList
    keywordList:SetHeight(math.max(42, (GetKeywordCount() * 36) + 6))

    local viewportHeight = math.max(1, tonumber(scroll.GetHeight and scroll:GetHeight()) or 0)
    local neededHeight
    local contentTop = content.GetTop and content:GetTop() or nil
    local listBottom = keywordList.GetBottom and keywordList:GetBottom() or nil
    if contentTop and listBottom then
        neededHeight = math.ceil(contentTop - listBottom + 12)
    else
        neededHeight = 250 + (keywordList.GetHeight and keywordList:GetHeight() or 42)
    end
    content:SetHeight(math.max(viewportHeight, neededHeight))

    if scroll.UpdateScrollChildRect then
        scroll:UpdateScrollChildRect()
    end
    local maxScroll = math.max(0, tonumber(scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0)
    local current = math.max(0, tonumber(scroll.GetVerticalScroll and scroll:GetVerticalScroll()) or 0)
    if current > maxScroll then
        scroll:SetVerticalScroll(maxScroll)
    end
end

local function ScheduleCompactScrollExtent(view)
    SyncCompactScrollExtent(view)
    C_Timer.After(0, function()
        if view and view.GetParent then
            SyncCompactScrollExtent(view)
        end
    end)
end

local function ApplyCompactLayout(view)
    if not (view and view.content) then return end
    local rows = GetModeRows(view)
    if not rows then return end
    local content = view.content

    -- The three current modes are the explanation now; the retired migration
    -- heading is redundant and only consumes vertical space.
    local legacyHeading = view.BearMinimumCompactLegacyHeading180
    if legacyHeading == nil then
        legacyHeading = FindTextContaining(content, "How to turn OrderScout on and off")
        view.BearMinimumCompactLegacyHeading180 = legacyHeading or false
    elseif legacyHeading == false then
        legacyHeading = nil
    end
    if legacyHeading then
        legacyHeading:Hide()
        if legacyHeading.SetHeight then legacyHeading:SetHeight(0) end
    end

    local heights = { 30, 24, 24 }
    for index = 1, 3 do
        local info = rows[index]
        local row = info and info.row or nil
        if row then
            row:ClearAllPoints()
            if index == 1 then
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -6)
            else
                row:SetPoint("TOPLEFT", rows[index - 1].row, "BOTTOMLEFT", 0, -2)
            end
            row:SetPoint("RIGHT", content, "RIGHT", -18, 0)
            row:SetHeight(heights[index])
            row:Show()
            if info.label and info.label.SetWidth then info.label:SetWidth(130) end
            if info.text and info.text.SetJustifyV then info.text:SetJustifyV("MIDDLE") end
        end
    end

    if rows.retired then
        rows.retired:SetHeight(0)
        rows.retired:Hide()
    end

    local separator = FindModeSeparator(view, rows)
    if separator then
        separator:ClearAllPoints()
        separator:SetPoint("TOPLEFT", rows[3].row, "BOTTOMLEFT", 0, -6)
        separator:SetPoint("RIGHT", content, "RIGHT", -18, 0)
        separator:SetHeight(1)
        separator:Show()
    end

    local settingsRow = view.cleanupDropdown and view.cleanupDropdown.GetParent and view.cleanupDropdown:GetParent() or nil
    if settingsRow then
        settingsRow:ClearAllPoints()
        if separator then
            settingsRow:SetPoint("TOPLEFT", separator, "BOTTOMLEFT", 0, -6)
        else
            settingsRow:SetPoint("TOPLEFT", rows[3].row, "BOTTOMLEFT", 0, -10)
        end
        settingsRow:SetPoint("RIGHT", content, "RIGHT", -18, 0)
        settingsRow:SetHeight(28)
    end

    local channelsTitle = view.BearMinimumChannelsTitle179 or FindTextContaining(content, "Scan Channels")
    if channelsTitle and settingsRow then
        view.BearMinimumChannelsTitle179 = channelsTitle
        channelsTitle:ClearAllPoints()
        channelsTitle:SetPoint("TOPLEFT", settingsRow, "BOTTOMLEFT", 0, -7)
    end

    local firstCheck = GetFirstChannelCheck(view)
    if firstCheck and channelsTitle then
        firstCheck:ClearAllPoints()
        firstCheck:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", -4, -2)
    end

    local keywordLabel = view.BearMinimumCompactKeywordLabel180
    if keywordLabel == nil then
        keywordLabel = FindTextContaining(content, "Scan Keywords/Phrases")
        view.BearMinimumCompactKeywordLabel180 = keywordLabel or false
    elseif keywordLabel == false then
        keywordLabel = nil
    end
    if keywordLabel then
        keywordLabel:ClearAllPoints()
        if firstCheck then
            keywordLabel:SetPoint("TOPLEFT", firstCheck, "BOTTOMLEFT", 4, -6)
        elseif channelsTitle then
            keywordLabel:SetPoint("TOPLEFT", channelsTitle, "BOTTOMLEFT", 0, -34)
        end
    end

    local inputRow = view.keywordEdit and view.keywordEdit.GetParent and view.keywordEdit:GetParent() or nil
    if inputRow and keywordLabel then
        inputRow:ClearAllPoints()
        inputRow:SetPoint("TOPLEFT", keywordLabel, "BOTTOMLEFT", 0, -4)
        inputRow:SetPoint("RIGHT", content, "RIGHT", -18, 0)
        inputRow:SetHeight(28)
    end

    if view.errorText and inputRow then
        view.errorText:ClearAllPoints()
        view.errorText:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -2)
    end

    if view.keywordList and inputRow then
        view.keywordList:ClearAllPoints()
        view.keywordList:SetPoint("TOPLEFT", inputRow, "BOTTOMLEFT", 0, -16)
        view.keywordList:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    end

    ScheduleCompactScrollExtent(view)
end

local function WrapViewRefresh(view)
    if not (view and type(view.Refresh) == "function") or view.BearMinimumCompactRefreshOwner180 then return end
    view.BearMinimumCompactRefreshOwner180 = true
    local priorRefresh = view.Refresh
    view.Refresh = function(...)
        local results = { priorRefresh(...) }
        ApplyCompactLayout(view)
        return unpack(results)
    end

    if view.HookScript and not view.BearMinimumCompactSizeHook180 then
        view.BearMinimumCompactSizeHook180 = true
        view:HookScript("OnSizeChanged", function()
            ScheduleCompactScrollExtent(view)
        end)
    end
end

ApplyCompactOrderScout = function(shell)
    shell = shell or GetShell()
    local view = GetView(shell)
    if not view then return end
    WrapViewRefresh(view)
    ApplyCompactLayout(view)
end

-- Run after the accepted 2.0.179 final presentation so shared-reference geometry
-- and state controls stay authoritative while this correction owns only spacing.
local priorApply = _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation
if type(priorApply) == "function" then
    _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation = function(shell, refreshContent)
        local results = { priorApply(shell, refreshContent) }
        ApplyCompactOrderScout(shell)
        return unpack(results)
    end
end

if type(BearMinimum_RefreshCommunitiesSplitStatusControls) == "function" then
    hooksecurefunc("BearMinimum_RefreshCommunitiesSplitStatusControls", function()
        ApplyCompactOrderScout()
    end)
end
if type(COS_SetOrderScoutAvailabilityMode) == "function" then
    hooksecurefunc("COS_SetOrderScoutAvailabilityMode", function()
        ApplyCompactOrderScout()
    end)
end

local function Attach()
    local shell = GetShell()
    if not shell then return end
    if shell.HookScript and not shell.BearMinimumOrderScoutCompactShow180 then
        shell.BearMinimumOrderScoutCompactShow180 = true
        shell:HookScript("OnShow", function()
            ApplyCompactOrderScout(shell)
        end)
    end
    ApplyCompactOrderScout(shell)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", Attach)

Attach()
