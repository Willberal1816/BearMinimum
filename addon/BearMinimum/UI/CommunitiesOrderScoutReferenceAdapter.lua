-- CS-133 / BearMinimum 2.0.156
-- OrderScout-only adapter for the canonical SpamGuard non-Messages presentation.
-- Shared frame, header band, viewport, content width, and scrollbar geometry remain
-- owned by CommunitiesSpamGuardReference.lua. This file removes the remaining
-- legacy OrderScout-only presentation that conflicts with that shared template.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local ORDER_SCOUT_SECTION = "How to turn OrderScout on and off"

local function GetShell()
    return _G[SHELL_NAME]
end

local function GetReferenceScrollBar(scroll)
    if not scroll then return nil end
    return scroll.BearMinimumReferenceMinimalScrollBar138
        or scroll.BearMinimumSpamGuardMinimalScrollBar129
        or scroll.BearMinimumSpamGuardMinimalScrollBar127
end

local function StripLegacyOrderScoutViewportChrome(view)
    if not view then return end

    -- OrderScout was originally built with InsetFrameTemplate while the approved
    -- SpamGuard reference uses a plain page surface. Reference138 already owns the
    -- actual viewport and scrollbar. Remove only the migrated page's direct inset
    -- chrome so the visible scroll area is the same shared surface as SpamGuard.
    if view.SetBackdrop then
        view:SetBackdrop(nil)
    end
    if view.Bg and view.Bg.Hide then view.Bg:Hide() end
    if view.NineSlice and view.NineSlice.Hide then view.NineSlice:Hide() end
    if view.Border and view.Border.Hide then view.Border:Hide() end

    if view.GetRegions then
        for _, region in ipairs({ view:GetRegions() }) do
            if region and region.GetObjectType and region:GetObjectType() == "Texture" and region.Hide then
                region:Hide()
            end
        end
    end

    local scroll = view.scroll or view.Scroll or view.BearMinimumReferenceScroll138
    local referenceScrollBar = GetReferenceScrollBar(scroll)
    if view.GetChildren then
        for _, child in ipairs({ view:GetChildren() }) do
            if child
                and child ~= scroll
                and child ~= referenceScrollBar
                and child.Hide
            then
                child:Hide()
            end
        end
    end
end

local function NormalizeOrderScout(shell)
    shell = shell or GetShell()
    if not shell then return end

    local view = shell.BearMinimumOrderScoutView
    local status = view and view.orderScoutStatusText or nil
    local active = shell.BearMinimumActiveWhispersView == "orderscout"

    if view then
        StripLegacyOrderScoutViewportChrome(view)
    end

    -- The live OrderScout status belongs in the shared header only while this page
    -- is active. Hiding it here prevents it from bleeding into the other already-
    -- approved non-Messages presentations when their common header is reused.
    if not active then
        if status then status:Hide() end
        return
    end

    local header = shell.BearMinimumNonMessagesHeader138 or shell.BearMinimumSpamGuardHeader129
    local content = view and view.content or nil
    if not (view and header and content) then return end

    local title = header.BearMinimumReferenceTitle138
    local description = header.description

    if status and title then
        if status.GetParent and status:GetParent() ~= header and status.SetParent then
            status:SetParent(header)
        end
        status:ClearAllPoints()
        status:SetPoint("LEFT", title, "RIGHT", 12, 0)
        if status.SetFrameLevel then
            status:SetFrameLevel((header:GetFrameLevel() or 1) + 1)
        end
        status:Show()

        if description then
            description:ClearAllPoints()
            description:SetPoint("LEFT", status, "RIGHT", 18, 0)
            description:SetPoint("RIGHT", header, "RIGHT", -30, 0)
        end
    end

    -- OrderScout historically placed its own title and explanatory block inside
    -- the scroll content. Reference138 already replaces the title with the shared
    -- header; move the remaining first section to the same content origin used by
    -- the approved SpamGuard template. The existing rows/settings remain anchored
    -- beneath it, so their feature logic and relative layout are preserved.
    local oldTitle
    local section
    if content.GetRegions then
        for _, region in ipairs({ content:GetRegions() }) do
            if region and region.GetText then
                local text = region:GetText()
                if text == "OrderScout" then
                    oldTitle = region
                elseif text == ORDER_SCOUT_SECTION then
                    section = region
                end
            end
        end
    end

    if oldTitle then oldTitle:Hide() end
    if section and section.ClearAllPoints and section.SetPoint then
        section:ClearAllPoints()
        section:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -12)
        section:SetPoint("RIGHT", content, "RIGHT", -18, 0)
    end
end

local priorApply = _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation
if type(priorApply) == "function" then
    _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation = function(shell, refreshContent)
        local result = priorApply(shell, refreshContent)
        NormalizeOrderScout(shell)
        return result
    end
end

-- Reference138 also reapplies itself from this shared refresh path without going
-- through the exported wrapper. Register after it so the OrderScout-only content
-- normalization is always the final local step while the common presentation stays
-- authoritative for geometry.
if type(hooksecurefunc) == "function" and type(BearMinimum_RefreshCommunitiesSplitStatusControls) == "function" then
    hooksecurefunc("BearMinimum_RefreshCommunitiesSplitStatusControls", function()
        NormalizeOrderScout(GetShell())
    end)
end

local function Attach()
    local shell = GetShell()
    if not shell then return end

    if shell.HookScript and not shell.BearMinimumOrderScoutReferenceAdapterShow154 then
        shell:HookScript("OnShow", function()
            NormalizeOrderScout(shell)
        end)
        shell.BearMinimumOrderScoutReferenceAdapterShow154 = true
    end

    NormalizeOrderScout(shell)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", Attach)

Attach()
