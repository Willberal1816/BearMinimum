-- BearMinimum: bounded CS-132 native-bag interface corrections.
-- Keeps rule modes persistent until explicitly disabled or the bags close, gives each
-- rule a purpose-specific tooltip, keeps the utility shell available to Enchanters,
-- moves the Disenchant marking mode into that utility shell, and exposes the same safe
-- delete queue in vendor or Auction House context. Blizzard continues to own normal
-- bag-item left/right-click behavior.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Corrections = BearMinimum.CraftCache.NativeBagInterfaceCorrections or {}
BearMinimum.CraftCache.NativeBagInterfaceCorrections = Corrections

local TOOLBAR_GAP = 4
local MARK_BUTTON_HEIGHT = 22
local SECTION_GAP = 4
local refreshPending = false
local utilityRefreshHookInstalled = false
local layoutWrapperInstalled = false

local ACTION_LABELS = {
    protect = "KEEP",
    sell = "SELL",
    warband = "BANK",
    disenchant = "Mark for Disenchant",
}

local ACTION_HELP = {
    protect = "Protects items from sale.",
    sell = "Adds items to the sell queue for vendoring or Auction House handling.",
    warband = "Marks items to be moved to the bank.",
    disenchant = "Marks items for the Disenchant queue.",
}

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function CombinedBag()
    return _G and _G.ContainerFrameCombinedBags or nil
end

local function UtilityPanel()
    return _G and _G.BearMinimumBagUtilityPanel or nil
end

local function PlayerHasEnchanting(forceRefresh)
    if type(CCACHE_PlayerHasEnchanting) ~= "function" then return false end
    local ok, value = pcall(CCACHE_PlayerHasEnchanting, forceRefresh == true)
    return ok and value == true
end

local function MerchantOpen()
    if not MerchantFrame or type(MerchantFrame.IsShown) ~= "function" or not MerchantFrame:IsShown() then return false end
    if MerchantFrame.selectedTab ~= nil and tonumber(MerchantFrame.selectedTab) ~= 1 then return false end
    return true
end

local function AuctionHouseOpen()
    if type(CCACHE_IsAuctionHouseVisible) == "function" then
        local ok, visible = pcall(CCACHE_IsAuctionHouseVisible)
        if ok then return visible == true end
    end
    return SafeShown(_G and _G.AuctionHouseFrame)
end

local function DisenchantQueuePending()
    if type(CCACHE_GetDisenchantQueuePreview) ~= "function" then return false end
    local ok, preview = pcall(CCACHE_GetDisenchantQueuePreview)
    if not ok or type(preview) ~= "table" then return false end
    return (tonumber(preview.count or 0) or 0) > 0
end

local function UtilityContextNeeded()
    if MerchantOpen() or AuctionHouseOpen() then return true end
    if not SafeShown(CombinedBag()) then return false end
    if PlayerHasEnchanting(true) then return true end
    return DisenchantQueuePending()
end

local function RuleControls()
    return BearMinimum.CraftCache.NativeRuleControls
end

local function ActiveMode()
    local controls = RuleControls()
    if type(controls) == "table" and type(controls.GetActiveMode) == "function" then
        return controls.GetActiveMode()
    end
    return nil
end

local function ToggleMode(action)
    local controls = RuleControls()
    if type(controls) == "table" and type(controls.ToggleActiveMode) == "function" then
        controls.ToggleActiveMode(action)
    end
end

local function InstallPersistentRuleMode()
    local controls = RuleControls()
    if type(controls) ~= "table" or controls.BearMinimumPersistentModeCorrection then return end
    if type(controls.ClearActiveMode) ~= "function" then return end

    local originalClear = controls.ClearActiveMode
    controls.ClearActiveMode = function(...)
        -- The utility shell is not the lifetime owner of the active marking mode.
        -- Ignore its OnHide while the Combined Backpack is still open. Explicit
        -- same-button toggles or closing the bags end the mode.
        if SafeShown(CombinedBag()) then
            if type(controls.GetActiveMode) == "function" then return controls.GetActiveMode() end
            return nil
        end
        return originalClear(...)
    end
    controls.BearMinimumPersistentModeCorrection = true

    local combined = CombinedBag()
    if combined and type(combined.HookScript) == "function" and not combined.BearMinimumPersistentModeCloseHook then
        combined.BearMinimumPersistentModeCloseHook = true
        combined:HookScript("OnHide", function() originalClear() end)
    end
end

local function FindRuleToolbar()
    local combined = CombinedBag()
    if not combined or type(combined.GetChildren) ~= "function" then return nil end
    local children = { combined:GetChildren() }
    for _, child in ipairs(children) do
        if child and type(child.BearMinimumModeButtons) == "table" then return child end
    end
    return nil
end

local function SetPurposeTooltip(button, action, label)
    if not button or type(button.SetScript) ~= "function" then return end
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(label or ACTION_LABELS[action] or tostring(action))
        GameTooltip:AddLine(ACTION_HELP[action] or "", 1, 1, 1, true)
        GameTooltip:AddLine("Click to activate. While active, middle-click bag items. Click the active button again or close the bags to turn the mode off.", 0.82, 0.82, 0.82, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function ApplyTopToolbarCorrection()
    local toolbar = FindRuleToolbar()
    if not toolbar or type(toolbar.BearMinimumModeButtons) ~= "table" then return end

    local buttons = toolbar.BearMinimumModeButtons
    if buttons.disenchant then buttons.disenchant:Hide() end

    local entries = {
        { action = "protect", button = buttons.protect },
        { action = "sell", button = buttons.sell },
        { action = "warband", button = buttons.warband },
    }
    local width = tonumber(toolbar.GetWidth and toolbar:GetWidth() or 0) or 0
    if width <= 0 then return end
    local available = math.max(1, width - (TOOLBAR_GAP * 2))
    local each = math.floor(available / 3)
    local used = 0

    for index, entry in ipairs(entries) do
        local button = entry.button
        if button then
            button:ClearAllPoints()
            if index == 1 then
                button:SetPoint("LEFT", toolbar, "LEFT", 0, 0)
            else
                button:SetPoint("LEFT", entries[index - 1].button, "RIGHT", TOOLBAR_GAP, 0)
            end
            local buttonWidth = index == 3 and (width - used) or each
            button:SetWidth(math.max(48, buttonWidth))
            used = used + buttonWidth + (index < 3 and TOOLBAR_GAP or 0)
            SetPurposeTooltip(button, entry.action, ACTION_LABELS[entry.action])
            button:Show()
        end
    end
end

local function RefreshMarkButtonVisual(button)
    if not button then return end
    local active = ActiveMode() == "disenchant"
    if active then
        if button.LockHighlight then button:LockHighlight() end
        local font = button.GetFontString and button:GetFontString()
        if font and font.SetTextColor then font:SetTextColor(1, 0.82, 0, 1) end
    else
        if button.UnlockHighlight then button:UnlockHighlight() end
        local font = button.GetFontString and button:GetFontString()
        if font and font.SetTextColor then font:SetTextColor(1, 1, 1, 1) end
    end
end

local function UtilityContent(panel)
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" then
        return nativeBags.GetUtilityContentFrame(panel)
    end
    return panel
end

local function EnsureDisenchantMarkButton(panel)
    if not panel then return nil end
    if panel.BearMinimumDisenchantMarkButton then return panel.BearMinimumDisenchantMarkButton end
    if InCombat() then return nil end

    if panel.EnableMouse then panel:EnableMouse(true) end
    local content = UtilityContent(panel)
    if not content then return nil end
    local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    button:SetHeight(MARK_BUTTON_HEIGHT)
    button:SetText(ACTION_LABELS.disenchant)
    button:SetScript("OnClick", function()
        ToggleMode("disenchant")
        RefreshMarkButtonVisual(button)
    end)
    SetPurposeTooltip(button, "disenchant", ACTION_LABELS.disenchant)
    button:Hide()
    panel.BearMinimumDisenchantMarkButton = button
    return button
end

local function LayoutDisenchantMarkButton(panel, baseHeightOverride)
    if not panel then return end
    local button = EnsureDisenchantMarkButton(panel)
    if not button then return end

    if not PlayerHasEnchanting(true) then
        button:Hide()
        return
    end

    local content = UtilityContent(panel)
    if not content then return end
    local width = tonumber(content.GetWidth and content:GetWidth() or 0) or 0
    if width <= 0 then width = 140 end

    local baseHeight = tonumber(baseHeightOverride) or tonumber(panel.BearMinimumDisenchantMarkBaseHeight)
    if not baseHeight then
        baseHeight = tonumber(content.GetHeight and content:GetHeight() or 0) or 0
    end
    baseHeight = math.max(1, baseHeight)
    if baseHeightOverride ~= nil then panel.BearMinimumDisenchantMarkBaseHeight = baseHeight end

    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -baseHeight)
    button:SetWidth(math.max(96, math.floor(width + 0.5)))
    RefreshMarkButtonVisual(button)
    button:Show()

    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityContentHeight) == "function" then
        nativeBags.SetUtilityContentHeight(panel, baseHeight + SECTION_GAP + MARK_BUTTON_HEIGHT)
    end
end

local function InstallLayoutWrapper()
    if layoutWrapperInstalled then return end
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local originalApply = layout.Apply
    layout.Apply = function(panel, controls, state)
        originalApply(panel, controls, state)
        local content = UtilityContent(panel)
        local baseHeight = content and content.GetHeight and tonumber(content:GetHeight() or 0) or 1
        LayoutDisenchantMarkButton(panel, baseHeight)
    end
    layoutWrapperInstalled = true
end

local function InstallToolbarRefreshWrapper()
    local ux = BearMinimum.CraftCache.NativeBagRuleUX
    if type(ux) ~= "table" or ux.BearMinimumInterfaceCorrectionWrapped or type(ux.RefreshToolbar) ~= "function" then return end

    local originalRefresh = ux.RefreshToolbar
    ux.RefreshToolbar = function(...)
        local result = originalRefresh(...)
        ApplyTopToolbarCorrection()
        LayoutDisenchantMarkButton(UtilityPanel())
        return result
    end
    ux.BearMinimumInterfaceCorrectionWrapped = true
    ApplyTopToolbarCorrection()
end

local function InstallUtilityPanelGuard(panel)
    if not panel then return end

    -- RuleUX legitimately hides the utility panel when no queue context exists. For an
    -- Enchanter, the marking control itself is useful context, so keep this BearMinimum-
    -- owned panel visible while the Combined Backpack is open. Blizzard bag frames are
    -- not modified and their Hide/Show methods are never replaced.
    if not panel.BearMinimumOriginalUtilityHide and type(panel.Hide) == "function" then
        panel.BearMinimumOriginalUtilityHide = panel.Hide
        panel.Hide = function(self, ...)
            if SafeShown(CombinedBag()) and PlayerHasEnchanting(true) then return end
            return self.BearMinimumOriginalUtilityHide(self, ...)
        end
    end

    EnsureDisenchantMarkButton(panel)

    if type(panel.HookScript) == "function" and not panel.BearMinimumUsefulContextGuard then
        panel.BearMinimumUsefulContextGuard = true
        panel:HookScript("OnShow", function(self)
            if not InCombat() and not UtilityContextNeeded() then self:Hide() end
        end)
    end

    if InCombat() then return end
    local needed = UtilityContextNeeded()
    if needed and SafeShown(CombinedBag()) and not SafeShown(panel) then
        panel:Show()
    elseif not needed and SafeShown(panel) then
        panel:Hide()
    end
    LayoutDisenchantMarkButton(panel)
end

local function ScheduleUtilityGuard(delay)
    local function run()
        InstallUtilityPanelGuard(UtilityPanel())
    end
    C_Timer.After(tonumber(delay or 0) or 0, run)
end

local function InstallUtilityRefreshHook()
    if utilityRefreshHookInstalled or type(hooksecurefunc) ~= "function" or type(CCACHE_RefreshNativeBagPresentation) ~= "function" then return end
    hooksecurefunc("CCACHE_RefreshNativeBagPresentation", function()
        ScheduleUtilityGuard(0)
    end)
    utilityRefreshHookInstalled = true
end

local function Scan()
    if type(CCACHE_ScanBags) ~= "function" then return { items = {} } end
    local ok, result = pcall(CCACHE_ScanBags)
    if not ok or type(result) ~= "table" then return { items = {} } end
    result.items = type(result.items) == "table" and result.items or {}
    return result
end

local function IsDeleteQueueItem(item)
    if type(item) ~= "table" or not item.itemID or item.isLocked == true then return false end
    if type(CCACHE_GetItemAction) ~= "function" then return false end
    local okAction, action = pcall(CCACHE_GetItemAction, item.itemID, item)
    if not okAction or action ~= "sell" then return false end
    if type(CCACHE_IsDeleteWorkflowItem) ~= "function" then return false end
    local okDelete, deleteItem = pcall(CCACHE_IsDeleteWorkflowItem, item)
    return okDelete and deleteItem == true
end

local function BuildDeleteQueue()
    local result = {}
    for _, item in ipairs(Scan().items) do
        if IsDeleteQueueItem(item) then result[#result + 1] = item end
    end
    return result
end

local function ItemName(item)
    if type(item) ~= "table" then return "item" end
    return tostring(item.name or (item.link and item.link:match("%[(.-)%]")) or item.itemID or "item")
end

local function Reflow(panel)
    if not panel then return end
    local auction = panel.BearMinimumAuctionControls
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(auction) ~= "table" or type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local buyShown = auction.buy and SafeShown(auction.buy) or false
    local sellShown = auction.sell and SafeShown(auction.sell) or false
    local statusText = auction.status and auction.status.GetText and tostring(auction.status:GetText() or "") or ""
    layout.Apply(panel, auction, {
        ahOpen = buyShown or sellShown or statusText ~= "",
        buyCount = buyShown and 1 or 0,
        sellCount = sellShown and 1 or 0,
        statusText = statusText,
    })
end

local function ApplyAuctionDeleteQueue(panel)
    if not panel or not SafeShown(panel) or InCombat() or MerchantOpen() or not AuctionHouseOpen() then return end
    local controls = panel.BearMinimumVendorControls
    if type(controls) ~= "table" or not controls.frame or not controls.button or not controls.preview then return end

    local queue = BuildDeleteQueue()
    local count = #queue
    if count <= 0 then
        controls.preview:SetText("")
        controls.frame:SetHeight(25)
        controls.frame:Hide()
        Reflow(panel)
        return
    end

    controls.button:SetText("Sell Next (" .. tostring(count) .. ")")
    controls.preview:SetText("Delete: " .. ItemName(queue[1]))
    controls.frame:SetHeight(39)
    controls.frame:Show()
    Reflow(panel)
end

local function InstallVendorContextWrapper()
    local vendor = BearMinimum.CraftCache.NativeVendorControls
    if type(vendor) ~= "table" or vendor.BearMinimumAuctionDeleteContextWrapped or type(vendor.Refresh) ~= "function" then return end

    local originalRefresh = vendor.Refresh
    vendor.Refresh = function(panel)
        local result = originalRefresh(panel)
        panel = panel or UtilityPanel()
        ApplyAuctionDeleteQueue(panel)
        return result
    end
    vendor.BearMinimumAuctionDeleteContextWrapped = true
end

local function RefreshCorrectedSurfaces()
    InstallPersistentRuleMode()
    InstallLayoutWrapper()
    InstallToolbarRefreshWrapper()
    InstallUtilityRefreshHook()
    InstallUtilityPanelGuard(UtilityPanel())
    InstallVendorContextWrapper()
    ApplyTopToolbarCorrection()

    local panel = UtilityPanel()
    LayoutDisenchantMarkButton(panel)

    local vendor = BearMinimum.CraftCache.NativeVendorControls
    if type(vendor) == "table" and type(vendor.Refresh) == "function" then
        pcall(vendor.Refresh, panel)
    end
end

local function ScheduleRefresh(delay)
    if refreshPending then return end
    refreshPending = true
    local function run()
        refreshPending = false
        RefreshCorrectedSurfaces()
    end
    C_Timer.After(tonumber(delay or 0) or 0, run)
end

RefreshCorrectedSurfaces()
ScheduleRefresh(0)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
eventFrame:RegisterEvent("AUCTION_HOUSE_CLOSED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "BearMinimum" and addonName ~= "Blizzard_UIPanels_Game" and addonName ~= "Blizzard_AuctionHouseUI" then return end
    ScheduleRefresh(eventName == "BAG_UPDATE_DELAYED" and 0.12 or 0)
    ScheduleUtilityGuard(0)
end)