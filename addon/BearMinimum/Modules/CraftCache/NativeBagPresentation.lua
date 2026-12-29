-- BearMinimum: passive presentation for Blizzard-native bags (CS-132 / CS-148).
-- Blizzard owns every normal bag-item interaction. BearMinimum adds only passive
-- route/protection indicators, tooltip context, and its adjacent utility shell.
-- CS-148 makes this module the single authoritative visible-item traversal/data
-- builder for passive bag markers; lightweight decorators consume each built item.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local NativeBags = BearMinimum.CraftCache.NativeBags or {}
BearMinimum.CraftCache.NativeBags = NativeBags

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local STATE_PROTECTED = "protected"
local STATE_AUCTION = "auction"
local STATE_VENDOR = "vendor"

local STATE_COLORS = {
    [STATE_PROTECTED] = { 0.95, 0.12, 0.12, 1.00 }, -- red
    [STATE_AUCTION] = { 0.12, 0.86, 0.22, 1.00 }, -- green
    [STATE_VENDOR] = { 1.00, 0.82, 0.00, 1.00 }, -- Blizzard-like gold tooltip
}

local STATE_LABELS = {
    [STATE_PROTECTED] = "Protected",
    [STATE_AUCTION] = "Auction House",
    [STATE_VENDOR] = "Vendor",
}

local itemHookInstalled = false
local tooltipHookInstalled = false
local layoutHookInstalled = false
local refreshPending = false
local delayedRefreshPending = false
local utilityRefreshPending = false
local utilityRefreshDeferred = false
local utilityPanel

local itemDecorators = {}
local itemDecoratorOrder = {}

function NativeBags.RegisterItemDecorator(key, callback)
    if type(key) ~= "string" or key == "" or type(callback) ~= "function" then return false end
    if itemDecorators[key] == nil then
        itemDecoratorOrder[#itemDecoratorOrder + 1] = key
    end
    itemDecorators[key] = callback
    return true
end

local function ApplyItemDecorators(button, item)
    for index = 1, #itemDecoratorOrder do
        local callback = itemDecorators[itemDecoratorOrder[index]]
        if callback then callback(button, item) end
    end
end

local function GetReagentBagID()
    if REAGENTBAG_CONTAINER ~= nil then return REAGENTBAG_CONTAINER end
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag ~= nil then return Enum.BagIndex.ReagentBag end
    return 5
end

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function BuildRuleItem(button, qualityHint, noValueHint)
    if not button or not C_Container or not C_Container.GetContainerItemInfo then return nil end
    if not button.GetID then return nil end

    local bag
    if button.GetBagID then
        local ok, value = pcall(button.GetBagID, button)
        if ok then bag = value end
    end
    if bag == nil and button.GetParent and button:GetParent() and button:GetParent().GetID then
        bag = button:GetParent():GetID()
    end
    local slot = button:GetID()
    if bag == nil or slot == nil then return nil end

    local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not okInfo or type(info) ~= "table" or not info.itemID then return nil end

    local count = tonumber(info.stackCount or info.quantity or 1) or 1
    local item = {
        itemID = tonumber(info.itemID or 0) or 0,
        link = info.hyperlink,
        count = count,
        quality = qualityHint ~= nil and qualityHint or info.quality,
        bag = bag,
        slot = slot,
        hasNoValue = noValueHint == true or info.hasNoValue == true,
        isBound = info.isBound == true,
        isLocked = info.isLocked == true,
        locations = { { bag = bag, slot = slot, count = count } },
    }
    if item.itemID <= 0 then return nil end

    local ref = item.link or item.itemID
    local itemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(itemInfo) == "function" and ref then
        local ok, name, link, quality, itemLevel, _, className, subclassName, _, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(itemInfo, ref)
        if ok then
            item.name = name
            item.link = link or item.link
            item.quality = quality ~= nil and quality or item.quality
            item.itemLevel = tonumber(itemLevel or 0) or 0
            item.className = className
            item.subclassName = subclassName
            item.equipLoc = tostring(equipLoc or "")
            item.texture = texture
            item.vendorPrice = tonumber(vendorPrice or 0) or 0
            item.classID = tonumber(classID or -1) or -1
            item.subclassID = subclassID
            item.bindType = bindType
            item.expacID = expacID
            item.setID = setID
            item.isCraftingReagent = isCraftingReagent == true
        end
    end

    item.itemLevel = tonumber(item.itemLevel or 0) or 0
    item.equipLoc = tostring(item.equipLoc or "")
    item.classID = tonumber(item.classID or -1) or -1
    item.vendorPrice = tonumber(item.vendorPrice or 0) or 0
    item.totalVendorPrice = item.vendorPrice * math.max(1, tonumber(item.count or 1) or 1)
    if CCACHE_GetItemAction then
        local okAction, action = pcall(CCACHE_GetItemAction, item.itemID, item)
        if okAction then item.BearMinimumAction = action end
    end
    item.groupKey = item.BearMinimumAction == "sell" and "Sell" or nil
    return item
end

local function IsProtected(item)
    if type(item) ~= "table" then return false end

    if CCACHE_IsProtected then
        local ok, protected = pcall(CCACHE_IsProtected, item.itemID, item)
        if ok and protected == true then return true end
    end

    if item.BearMinimumAction == "keep" or item.BearMinimumAction == "protect" then
        return true
    end

    if CCACHE_IsAutoProtectedItem then
        local ok, protected = pcall(CCACHE_IsAutoProtectedItem, item)
        if ok and protected == true then return true end
    end

    return false
end

local function IsBlizzardNativeJunk(item)
    if type(item) ~= "table" then return false end
    local poor = Enum and Enum.ItemQuality and Enum.ItemQuality.Poor or 0
    return tonumber(item.quality or -1) == poor and item.hasNoValue ~= true
end

local function IsAuctionQueueRoute(item, route)
    if route == "AH" then return true end
    if route ~= "SELL" then return false end

    if type(CCACHE_IsDeleteWorkflowItem) == "function" then
        local okDelete, deleteOnly = pcall(CCACHE_IsDeleteWorkflowItem, item)
        if okDelete and deleteOnly == true then return false end
    end

    if type(CCACHE_IsItemAuctionable) == "function" then
        local okAuction, canAuction = pcall(CCACHE_IsItemAuctionable, item)
        return okAuction and canAuction == true
    end

    return false
end

local function ResolveState(item)
    if type(item) ~= "table" then return nil end

    -- The bag shows the final BearMinimum handling state, with protection always
    -- taking precedence over automation. Cache this once for sibling decorators.
    item.BearMinimumProtected = IsProtected(item)
    if item.BearMinimumProtected then return STATE_PROTECTED end

    local route
    if CCACHE_GetRecommendedRoute then
        local ok, value = pcall(CCACHE_GetRecommendedRoute, item)
        if ok then route = value end
    end

    if IsAuctionQueueRoute(item, route) then return STATE_AUCTION end

    -- Blizzard already shows its own coin icon for native poor-quality junk.
    if route == "VEND" and not IsBlizzardNativeJunk(item) then return STATE_VENDOR end

    return nil
end

local function AddBearMinimumTooltipState(tooltip, button)
    if not tooltip or not button then return end
    local state = button.BearMinimumNativeBagState
    local label = state and STATE_LABELS[state] or nil
    local color = state and STATE_COLORS[state] or nil
    if not label or not color then return end

    tooltip:AddLine(" ")
    tooltip:AddLine("BearMinimum: " .. label, color[1], color[2], color[3], true)
end

local function ApplyVendorIconStyle(button, icon)
    if not button or not icon then return end
    local native = button.JunkIcon
    if not native then return end

    local styled = false
    if native.GetAtlas and icon.SetAtlas then
        local atlas = native:GetAtlas()
        if atlas and atlas ~= "" then
            local ok = pcall(icon.SetAtlas, icon, atlas, true)
            styled = ok
        end
    end
    if not styled and native.GetTexture and icon.SetTexture then
        local texture = native:GetTexture()
        if texture then
            icon:SetTexture(texture)
            styled = true
        end
    end
    if styled and native.GetTexCoord and icon.SetTexCoord then
        local left, right, top, bottom = native:GetTexCoord()
        if left ~= nil then icon:SetTexCoord(left, right, top, bottom) end
    end
    if native.GetWidth and native.GetHeight then
        local width, height = native:GetWidth(), native:GetHeight()
        if width and height and width > 0 and height > 0 then icon:SetSize(width, height) end
    end
end

local function EnsureMarker(button)
    if not button then return nil end
    if button.BearMinimumNativeBagMarker then return button.BearMinimumNativeBagMarker end

    -- Do not create new regions on Blizzard bag buttons for the first time
    -- during combat. Existing passive indicators can still be refreshed.
    if InCombatLockdown and InCombatLockdown() then return nil end

    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:EnableMouse(false)
    if overlay.SetClipsChildren then overlay:SetClipsChildren(true) end
    if overlay.SetFrameLevel and button.GetFrameLevel then
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 12)
    end

    -- Protected/AH use the approved bottom-left triangular corner marker.
    local marker = overlay:CreateTexture(nil, "OVERLAY")
    marker:SetTexture(WHITE_TEXTURE)
    marker:SetSize(16, 16)
    marker:SetPoint("CENTER", overlay, "BOTTOMLEFT", 0, 0)
    if marker.SetRotation then marker:SetRotation(math.rad(45)) end
    marker:Hide()

    -- Vendor uses Blizzard's own junk/coin visual language without changing
    -- Blizzard's internal junk state. Copy the native JunkIcon appearance from
    -- the same bag button and show it only for BearMinimum-selected vendor routes.
    local vendorIcon = overlay:CreateTexture(nil, "OVERLAY")
    vendorIcon:SetSize(16, 16)
    vendorIcon:SetPoint("TOPLEFT", overlay, "TOPLEFT", 2, -2)
    ApplyVendorIconStyle(button, vendorIcon)
    vendorIcon:Hide()

    overlay.Marker = marker
    overlay.VendorIcon = vendorIcon
    overlay:Hide()
    button.BearMinimumNativeBagMarker = overlay
    return overlay
end

local function SetMarkerState(button, state)
    if not button then return end
    button.BearMinimumNativeBagState = state

    local overlay = button.BearMinimumNativeBagMarker
    if not overlay and state then overlay = EnsureMarker(button) end
    if not overlay then return end

    if overlay.Marker then overlay.Marker:Hide() end
    if overlay.VendorIcon then overlay.VendorIcon:Hide() end

    if state == STATE_PROTECTED or state == STATE_AUCTION then
        local color = STATE_COLORS[state]
        if overlay.Marker and color then
            if overlay.Marker.SetColorTexture then
                overlay.Marker:SetColorTexture(color[1], color[2], color[3], color[4])
            else
                overlay.Marker:SetVertexColor(color[1], color[2], color[3], color[4])
            end
            overlay.Marker:Show()
            overlay:Show()
            return
        end
    elseif state == STATE_VENDOR then
        if overlay.VendorIcon then
            ApplyVendorIconStyle(button, overlay.VendorIcon)
            overlay.VendorIcon:Show()
            overlay:Show()
            return
        end
    end

    overlay:Hide()
end

local function RefreshButton(button, qualityHint, noValueHint)
    if not button then return end
    local item = BuildRuleItem(button, qualityHint, noValueHint)
    if not item then
        SetMarkerState(button, nil)
        ApplyItemDecorators(button, nil)
        return
    end

    SetMarkerState(button, ResolveState(item))
    ApplyItemDecorators(button, item)
end

local function ForEachVisibleItemButton(callback)
    if type(callback) ~= "function" then return end
    if type(ContainerFrameUtil_EnumerateContainerFrames) ~= "function" then return end

    for _, containerFrame in ContainerFrameUtil_EnumerateContainerFrames() do
        if SafeShown(containerFrame) and type(containerFrame.EnumerateValidItems) == "function" then
            for _, button in containerFrame:EnumerateValidItems() do
                callback(button)
            end
        end
    end
end

local function FindShownReagentFrame()
    if type(ContainerFrameUtil_EnumerateContainerFrames) ~= "function" then return nil end
    local reagentBagID = GetReagentBagID()
    local combined = _G and _G.ContainerFrameCombinedBags

    for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
        if frame ~= combined and SafeShown(frame) then
            if type(frame.MatchesBagID) == "function" then
                local ok, matches = pcall(frame.MatchesBagID, frame, reagentBagID)
                if ok and matches == true then return frame end
            end
            if frame.GetID then
                local ok, id = pcall(frame.GetID, frame)
                if ok and id == reagentBagID then return frame end
            end
        end
    end
    return nil
end

local function ConfigureNativeUtilityPanel(panel)
    if not panel then return end

    if panel.CloseButton and panel.CloseButton.Hide then panel.CloseButton:Hide() end
    if panel.PortraitContainer and panel.PortraitContainer.Hide then panel.PortraitContainer:Hide() end
    if panel.Portrait and panel.Portrait.Hide then panel.Portrait:Hide() end

    local title = panel.TitleContainer and panel.TitleContainer.TitleText or panel.TitleText
    if title and title.SetText then title:SetText("BearMinimum") end

    -- The empty utility panel is intentionally blank. Queue/action content is
    -- owned by NativeBagAuctionControls and should appear only when available.
    if panel.BearMinimumHint then
        panel.BearMinimumHint:SetText("")
        panel.BearMinimumHint:Hide()
    end
end

local function EnsureUtilityScroll(panel)
    if not panel then return nil, nil end
    if panel.BearMinimumUtilityScrollFrame and panel.BearMinimumUtilityContentFrame then
        return panel.BearMinimumUtilityScrollFrame, panel.BearMinimumUtilityContentFrame
    end

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(150, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        if InCombatLockdown and InCombatLockdown() then return end
        local range = self.GetVerticalScrollRange and self:GetVerticalScrollRange() or 0
        local current = self.GetVerticalScroll and self:GetVerticalScroll() or 0
        self:SetVerticalScroll(math.max(0, math.min(range, current - (delta * 26))))
    end)

    panel.BearMinimumUtilityScrollFrame = scroll
    panel.BearMinimumUtilityContentFrame = content
    return scroll, content
end

local function RefreshUtilityScrollGeometry(panel)
    if InCombatLockdown and InCombatLockdown() then return end
    local scroll, content = EnsureUtilityScroll(panel)
    if not scroll or not content then return end
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, panel.BearMinimumUtilityStatusVisible and -58 or -40)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 10)
    content:SetWidth(math.max(120, (panel.GetWidth and panel:GetWidth() or 160) - 38))
end

function NativeBags.GetUtilityContentFrame(panel)
    local _, content = EnsureUtilityScroll(panel)
    return content
end

function NativeBags.SetUtilityStatusVisible(panel, visible)
    if not panel then return end
    panel.BearMinimumUtilityStatusVisible = visible == true
    RefreshUtilityScrollGeometry(panel)
end

function NativeBags.SetUtilityContentHeight(panel, height)
    if InCombatLockdown and InCombatLockdown() then return end
    local scroll, content = EnsureUtilityScroll(panel)
    if not scroll or not content then return end
    local requested = math.max(1, tonumber(height or 1) or 1)
    content:SetHeight(requested)
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
    local viewport = scroll.GetHeight and (scroll:GetHeight() or 0) or 0
    if requested <= viewport then
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
        if scroll.ScrollBar and scroll.ScrollBar.Hide then scroll.ScrollBar:Hide() end
    elseif scroll.ScrollBar and scroll.ScrollBar.Show then
        scroll.ScrollBar:Show()
    end
end

function NativeBags.RefreshUtilityScrollGeometry(panel)
    RefreshUtilityScrollGeometry(panel)
end

local function EnsureUtilityPanel()
    if utilityPanel then return utilityPanel end
    if not CreateFrame then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil end

    local ok, panel = pcall(CreateFrame, "Frame", "BearMinimumBagUtilityPanel", UIParent, "DefaultPanelFlatTemplate")
    if not ok or not panel then
        local template = BackdropTemplateMixin and "BackdropTemplate" or nil
        panel = CreateFrame("Frame", "BearMinimumBagUtilityPanel", UIParent, template)
        if panel.SetBackdrop then
            panel:SetBackdrop({
                bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true,
                tileSize = 32,
                edgeSize = 24,
                insets = { left = 6, right = 6, top = 6, bottom = 6 },
            })
        end
    end

    utilityPanel = panel
    utilityPanel:SetSize(178, 96)
    utilityPanel:EnableMouse(false)
    utilityPanel:Hide()
    ConfigureNativeUtilityPanel(utilityPanel)
    EnsureUtilityScroll(utilityPanel)
    RefreshUtilityScrollGeometry(utilityPanel)
    return utilityPanel
end

local function RefreshUtilityPanel()
    -- The utility panel owns a secure Disenchant descendant. Any visibility or
    -- geometry mutation of that protected hierarchy must wait until combat ends.
    if InCombatLockdown and InCombatLockdown() then
        utilityRefreshDeferred = true
        return
    end
    utilityRefreshDeferred = false

    local combined = _G and _G.ContainerFrameCombinedBags
    local reagent = FindShownReagentFrame()

    if not SafeShown(combined) or not SafeShown(reagent) then
        if utilityPanel then utilityPanel:Hide() end
        return
    end

    local panel = EnsureUtilityPanel()
    if not panel then return end

    local combinedTop = combined.GetTop and combined:GetTop() or nil
    local reagentTop = reagent.GetTop and reagent:GetTop() or nil
    local reagentWidth = reagent.GetWidth and reagent:GetWidth() or nil
    if not combinedTop or not reagentTop then
        panel:Hide()
        return
    end

    local height = math.max(96, combinedTop - reagentTop - 8)
    panel:ClearAllPoints()
    panel:SetPoint("BOTTOMLEFT", reagent, "TOPLEFT", 0, 8)
    panel:SetSize(math.max(160, reagentWidth or 178), height)
    RefreshUtilityScrollGeometry(panel)

    if reagent.GetFrameStrata and panel.SetFrameStrata then
        panel:SetFrameStrata(reagent:GetFrameStrata())
    end
    if panel.SetFrameLevel then
        local level = math.max(
            combined.GetFrameLevel and combined:GetFrameLevel() or 0,
            reagent.GetFrameLevel and reagent:GetFrameLevel() or 0
        )
        panel:SetFrameLevel(level + 1)
    end
    panel:Show()

    -- The utility panel can be created after AuctionControls' Blizzard-frame
    -- discovery hook has already run. Attach the panel-owned controls here so
    -- first bag open after /reload does not depend on opening the Auction House.
    if not panel.BearMinimumUtilityControlsAttached then
        local auctionControls = BearMinimum.CraftCache.NativeAuctionControls
        if type(auctionControls) == "table" and type(auctionControls.Attach) == "function" then
            auctionControls.Attach(panel)
            if panel.BearMinimumAuctionControls and panel.BearMinimumDisenchantControls then
                panel.BearMinimumUtilityControlsAttached = true
            end
        end
    end
end

local function RefreshVisiblePresentation()
    ForEachVisibleItemButton(function(button) RefreshButton(button) end)
    RefreshUtilityPanel()
end

local function ScheduleUtilityRefresh()
    if utilityRefreshPending then return end
    utilityRefreshPending = true
    local function run()
        utilityRefreshPending = false
        RefreshUtilityPanel()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0, run)
    else
        run()
    end
end

local function ScheduleRefresh(delay)
    local wait = tonumber(delay or 0) or 0

    -- Bag-update bursts can emit many events while Blizzard is rebuilding the
    -- visible inventory. Coalesce the burst into one full presentation pass.
    if wait > 0 then
        if delayedRefreshPending then return end
        delayedRefreshPending = true
        local function run()
            delayedRefreshPending = false
            RefreshVisiblePresentation()
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(wait, run)
        else
            run()
        end
        return
    end

    if refreshPending then return end
    refreshPending = true
    local function run()
        refreshPending = false
        RefreshVisiblePresentation()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0, run)
    else
        run()
    end
end

local function InstallTooltipHook()
    if tooltipHookInstalled then return end
    if type(TooltipDataProcessor) ~= "table"
        or type(TooltipDataProcessor.AddTooltipPostCall) ~= "function"
        or not Enum
        or not Enum.TooltipDataType
        or Enum.TooltipDataType.Item == nil
    then
        return
    end

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
        if not tooltip or not tooltip.GetOwner then return end
        local owner = tooltip:GetOwner()
        if owner and owner.BearMinimumNativeBagState then
            AddBearMinimumTooltipState(tooltip, owner)
        end
    end)
    tooltipHookInstalled = true
end

local function InstallHooks()
    InstallTooltipHook()

    if not itemHookInstalled
        and type(ContainerFrameItemButtonMixin) == "table"
        and type(ContainerFrameItemButtonMixin.UpdateJunkItem) == "function"
        and type(hooksecurefunc) == "function"
    then
        -- This is the only passive-marker UpdateJunkItem observer. One item build
        -- feeds base presentation plus every registered passive decorator.
        hooksecurefunc(ContainerFrameItemButtonMixin, "UpdateJunkItem", function(button, quality, noValue)
            RefreshButton(button, quality, noValue)
        end)
        itemHookInstalled = true
    end

    if not layoutHookInstalled and type(hooksecurefunc) == "function" then
        local hookedAny = false
        if type(UpdateContainerFrameAnchors) == "function" then
            hooksecurefunc("UpdateContainerFrameAnchors", ScheduleUtilityRefresh)
            hookedAny = true
        end
        if type(ContainerFrame_GenerateFrame) == "function" then
            hooksecurefunc("ContainerFrame_GenerateFrame", ScheduleUtilityRefresh)
            hookedAny = true
        end
        if hookedAny then layoutHookInstalled = true end
    end
end

function CCACHE_RefreshNativeBagPresentation()
    InstallHooks()
    ScheduleRefresh(0)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" then
        if addonName ~= "BearMinimum" and addonName ~= "Blizzard_UIPanels_Game" then return end
    end
    InstallHooks()
    if eventName == "BAG_UPDATE_DELAYED" then
        ScheduleRefresh(0.12)
    elseif eventName == "PLAYER_REGEN_ENABLED" and utilityRefreshDeferred then
        ScheduleRefresh(0)
    else
        ScheduleRefresh(0)
    end
end)
