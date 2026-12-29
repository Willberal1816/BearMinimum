-- exclusive Teleports presentation without Blizzard UI ownership.
-- The Teleports panel remains BearMinimum-owned. This module only observes Blizzard
-- tab presentation and visually occludes the underlying Blizzard side-panel while
-- Teleports is open; it does not change Blizzard displayMode, tab checked state,
-- content-frame visibility, lifecycle registries, data providers, or pin systems.

BearMinimum = BearMinimum or {}

local Portals = BearMinimum.WorldMapDungeonPortals
if not Portals then return end

local PANEL_NAME = "BearMinimumDungeonPortalsPanel"
local TAB_NAME = "BearMinimumDungeonPortalsTab"
local OCCLUSION_NAME = "BearMinimumDungeonPortalsOcclusion"
local HEADER_OCCLUSION_NAME = "BearMinimumDungeonPortalsHeaderOcclusion"
local MASK_NAME = "BearMinimumDungeonPortalsBlizzardTabMask"

-- Blizzard can rebuild a high-level Legend scrollbar when the map reopens.
-- Keep the addon-owned occlusion above native controls, but its own contents,
-- frame border and scrollbar above the occlusion. Never mutate native frames.
local BODY_OCCLUSION_OFFSET = 196
local HEADER_OCCLUSION_OFFSET = 197
local CONTENT_OFFSET = 198
local ORNATE_OFFSET = 199
local SCROLLBAR_OFFSET = 200

local occlusion
local headerOcclusion
local tabMask
local maskedBlizzardTab
local attachedPanel
local hookedTabs = {}

local function GetPanel()
    return _G and _G[PANEL_NAME] or nil
end

local function GetTeleportTab()
    return _G and _G[TAB_NAME] or nil
end

local function RaiseTeleportContent(panel)
    if not panel or not _G then return end

    local baseLevel = panel:GetFrameLevel() or 20
    local scrollFrame = _G[PANEL_NAME .. "ScrollFrame"]
    if scrollFrame and scrollFrame.SetFrameLevel then
        scrollFrame:SetFrameLevel(baseLevel + CONTENT_OFFSET)
    end

    local scrollBar = scrollFrame and (scrollFrame.ScrollBar or _G[(scrollFrame:GetName() or "") .. "ScrollBar"])
    if scrollBar and scrollBar.SetFrameLevel then
        local level = baseLevel + SCROLLBAR_OFFSET
        scrollBar:SetFrameLevel(level)
        -- The custom narrow scrollbar track/arrow/thumb are separate frames;
        -- keep their explicit levels in sync whenever the parent layer moves.
        if scrollBar.BearMinimumMinimalTrack then
            scrollBar.BearMinimumMinimalTrack:SetFrameLevel(level + 2)
        end
        if scrollBar.BearMinimumMinimalThumb then
            scrollBar.BearMinimumMinimalThumb:SetFrameLevel(level + 4)
        end
        for _, arrow in ipairs({ scrollBar.ScrollUpButton, scrollBar.ScrollDownButton }) do
            if arrow then arrow:SetFrameLevel(level + 3) end
        end
    end

    if panel.OrnateFrame then
        panel.OrnateFrame:SetFrameLevel(baseLevel + ORNATE_OFFSET)
    end

    local scrollChild = scrollFrame and scrollFrame.GetScrollChild and scrollFrame:GetScrollChild()
    if scrollChild and scrollChild.SetFrameLevel then
        scrollChild:SetFrameLevel(baseLevel + SCROLLBAR_OFFSET)
    end
end

local function PortalIsShown()
    local panel = GetPanel()
    -- The Teleports panel can remain IsShown() while SafeHide uses alpha zero
    -- in combat. The body/header occlusions are independent UIParent frames:
    -- their visibility must follow *effective* panel/map visibility.
    if not panel or panel:IsShown() ~= true or panel:GetAlpha() <= 0 then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    return WorldMapFrame and WorldMapFrame:IsShown() == true
        and QuestMapFrame and QuestMapFrame:IsShown() == true
end

local function BlizzardTabs()
    if not QuestMapFrame then return {} end
    return {
        QuestMapFrame.QuestsTab,
        QuestMapFrame.EventsTab,
        QuestMapFrame.MapLegendTab,
    }
end

local function GetSelectedBlizzardTab()
    for _, tab in ipairs(BlizzardTabs()) do
        if tab and tab.SelectedTexture and tab.SelectedTexture:IsShown() then
            return tab
        end
    end
    return nil
end

local function EnsureOcclusion(panel)
    if occlusion then return occlusion end
    if not panel or not QuestMapFrame or not QuestMapFrame.ContentsAnchor then return nil end

    occlusion = CreateFrame("Frame", OCCLUSION_NAME, UIParent)
    -- This is the body interaction boundary. It sits above every underlying Blizzard
    -- side-panel control but below all Teleports content, so hidden Blizzard controls
    -- cannot render through or receive mouse input while Teleports is open.
    occlusion:EnableMouse(true)
    occlusion:SetFrameStrata(panel:GetFrameStrata() or "HIGH")
    occlusion:SetFrameLevel((panel:GetFrameLevel() or 20) + BODY_OCCLUSION_OFFSET)
    occlusion:SetPoint("TOPLEFT", QuestMapFrame.ContentsAnchor, "TOPLEFT", 0, -29)
    -- Cover the native Legend scrollbar gutter as well as its content.
    -- The Teleports scrollbar renders above this cover in an addon-owned layer.
    occlusion:SetPoint("BOTTOMRIGHT", QuestMapFrame.ContentsAnchor, "BOTTOMRIGHT", 0, 0)

    local blocker = occlusion:CreateTexture(nil, "BACKGROUND")
    blocker:SetAllPoints()
    blocker:SetColorTexture(0.025, 0.02, 0.015, 1)
    occlusion.Blocker = blocker

    occlusion:Hide()
    return occlusion
end

local function EnsureHeaderOcclusion(panel)
    if headerOcclusion then return headerOcclusion end
    if not panel or not QuestMapFrame or not QuestMapFrame.ContentsAnchor then return nil end

    headerOcclusion = CreateFrame("Frame", HEADER_OCCLUSION_NAME, UIParent)
    headerOcclusion:EnableMouse(false)
    headerOcclusion:SetFrameStrata(panel:GetFrameStrata() or "HIGH")
    -- Blizzard Quest/Legend border frames render at high child levels. Keep this
    -- BearMinimum-owned header surface above them but below the Teleports ornate frame.
    headerOcclusion:SetFrameLevel((panel:GetFrameLevel() or 20) + HEADER_OCCLUSION_OFFSET)
    headerOcclusion:SetPoint("TOPLEFT", QuestMapFrame.ContentsAnchor, "TOPLEFT", 0, 0)
    headerOcclusion:SetPoint("BOTTOMRIGHT", QuestMapFrame.ContentsAnchor, "TOPRIGHT", -22, -29)

    -- Blizzard PortraitFrameTexturedBaseTemplate uses this exact native texture for
    -- the World Map interior. Reuse it instead of approximating the header color.
    local background = headerOcclusion:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock")
    if background.SetHorizTile then background:SetHorizTile(true) end
    if background.SetVertTile then background:SetVertTile(true) end
    headerOcclusion.Background = background

    -- The original panel title is below this cover. Re-render the same title on the
    -- addon-owned header surface so underlying Blizzard titles remain fully masked.
    local title = headerOcclusion:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    if panel.OrnateFrame then
        title:SetPoint("BOTTOM", panel.OrnateFrame, "TOP", -1, 3)
    else
        title:SetPoint("CENTER", headerOcclusion, "CENTER", -1, 0)
    end
    title:SetText("Teleports")
    headerOcclusion.Title = title

    headerOcclusion:Hide()
    return headerOcclusion
end

local function EnsureTabMask()
    if tabMask then return tabMask end

    tabMask = CreateFrame("Button", MASK_NAME, UIParent, "LargeSideTabButtonTemplate")
    tabMask:EnableMouse(false)
    tabMask:Hide()
    return tabMask
end

local function HideTabMask()
    maskedBlizzardTab = nil
    if tabMask then
        if tabMask.HighlightTexture then tabMask.HighlightTexture:Hide() end
        tabMask:Hide()
    end
end

local function RefreshTabMask()
    if not PortalIsShown() then
        HideTabMask()
        return
    end

    local sourceTab = GetSelectedBlizzardTab()
    if not sourceTab then
        HideTabMask()
        return
    end

    local mask = EnsureTabMask()
    maskedBlizzardTab = sourceTab
    mask.activeAtlas = sourceTab.activeAtlas
    mask.inactiveAtlas = sourceTab.inactiveAtlas
    mask.tooltipText = sourceTab.tooltipText
    mask:ClearAllPoints()
    mask:SetAllPoints(sourceTab)
    mask:SetFrameStrata(sourceTab:GetFrameStrata() or "HIGH")
    mask:SetFrameLevel((sourceTab:GetFrameLevel() or 0) + 5)
    mask:SetChecked(false)
    if mask.HighlightTexture then
        mask.HighlightTexture:SetShown(sourceTab:IsMouseOver() == true)
    end
    mask:Show()
end

local function SyncPresentation()
    local panel = GetPanel()
    if not panel then
        if occlusion then occlusion:Hide() end
        if headerOcclusion then headerOcclusion:Hide() end
        HideTabMask()
        return
    end

    if PortalIsShown() then
        RaiseTeleportContent(panel)
        local cover = EnsureOcclusion(panel)
        if cover then
            cover:SetFrameStrata(panel:GetFrameStrata() or "HIGH")
            cover:SetFrameLevel((panel:GetFrameLevel() or 20) + BODY_OCCLUSION_OFFSET)
            cover:Show()
        end
        local header = EnsureHeaderOcclusion(panel)
        if header then
            header:SetFrameStrata(panel:GetFrameStrata() or "HIGH")
            header:SetFrameLevel((panel:GetFrameLevel() or 20) + HEADER_OCCLUSION_OFFSET)
            header:Show()
        end
        RefreshTabMask()
    else
        if occlusion then occlusion:Hide() end
        if headerOcclusion then headerOcclusion:Hide() end
        HideTabMask()
    end
end

local function HookBlizzardTab(tab)
    if not tab or hookedTabs[tab] then return end
    hookedTabs[tab] = true

    tab:HookScript("OnEnter", function(self)
        if PortalIsShown() and maskedBlizzardTab == self and tabMask and tabMask.HighlightTexture then
            tabMask.HighlightTexture:Show()
        end
    end)

    tab:HookScript("OnLeave", function(self)
        if maskedBlizzardTab == self and tabMask and tabMask.HighlightTexture then
            tabMask.HighlightTexture:Hide()
        end
    end)

    tab:HookScript("OnMouseUp", function(self, button)
        if button ~= "LeftButton" or not self:IsMouseOver() then return end
        -- Do not hide/re-layer the scroll frames during the native tab's
        -- mouse-up dispatch: doing so can interrupt a scrollbar's release.
        -- Defer one frame so Blizzard completes the click before our overlay
        -- relinquishes its input boundary and remembered Teleports selection.
        local function finishTabSelection()
            if type(Portals.SelectBlizzardTab) == "function" then
                Portals:SelectBlizzardTab()
            end
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0, finishTabSelection)
        else
            finishTabSelection()
        end
    end)
end

local function TryAttach()
    for _, tab in ipairs(BlizzardTabs()) do HookBlizzardTab(tab) end

    local panel = GetPanel()
    if panel and attachedPanel ~= panel then
        attachedPanel = panel
        panel:HookScript("OnShow", SyncPresentation)
        panel:HookScript("OnHide", SyncPresentation)
        panel:HookScript("OnSizeChanged", SyncPresentation)
    end
    if panel then RaiseTeleportContent(panel) end

    local teleportTab = GetTeleportTab()
    if teleportTab and teleportTab.SetFrameLevel and QuestMapFrame then
        teleportTab:SetFrameStrata("HIGH")
    end

    SyncPresentation()
end

-- Owned Teleports state changes must directly update independent occlusions;
-- alpha-only hiding intentionally does not dispatch panel OnHide.
Portals.SyncExclusivePresentation = SyncPresentation
hooksecurefunc(Portals, "TryInit", TryAttach)
TryAttach()
