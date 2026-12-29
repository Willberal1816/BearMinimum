-- BearMinimum: CS-132 combined-bag rule toolbar and supporting UX.
-- NativeBagRuleControls owns the authoritative active mode; this file only renders it.
-- CS-148 routes the passive Disenchant marker through NativeBagPresentation's
-- authoritative visible-item traversal instead of owning another whole-bag scan.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local UX = BearMinimum.CraftCache.NativeBagRuleUX or {}
BearMinimum.CraftCache.NativeBagRuleUX = UX

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local TOOLBAR_GAP = 4
local TOOLBAR_MAX_HEIGHT = 16
local TOOLBAR_MIN_HEIGHT = 10
local TOOLBAR_MARGIN = 2
local syncPending = false
local bankProtectionBypass = false
local utilityShowHookInstalled = false
local combinedHideHookInstalled = false
local toolbar

local MODE_COLORS = {
    protect = { 0.92, 0.12, 0.12 },
    sell = { 0.12, 0.78, 0.22 },
    warband = { 0.10, 0.46, 1.00 },
    disenchant = { 1.00, 0.82, 0.00 },
}

local ACTION_LABELS = {
    protect = "KEEP",
    sell = "SELL",
    warband = "BANK",
    disenchant = "Mark for Disenchant",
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

local function SearchBox(combined)
    if not combined then return nil end
    return combined.SearchBox
        or combined.BagSearchBox
        or combined.SearchBoxFrame
        or (_G and _G.ContainerFrameCombinedBagsSearchBox)
        or (_G and _G.BagItemSearchBox)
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

local function PlayerHasEnchanting()
    if type(CCACHE_PlayerHasEnchanting) ~= "function" then return false end
    local ok, value = pcall(CCACHE_PlayerHasEnchanting, true)
    return ok and value == true
end

local baseGetItemAction = CCACHE_GetItemAction
local baseSetItemAction = CCACHE_SetItemAction
local baseRemoveProtected = CCACHE_RemoveProtected
local baseGetRecommendedRoute = CCACHE_GetRecommendedRoute
local baseIsProtected = CCACHE_IsProtected
local baseIsAutoProtectedItem = CCACHE_IsAutoProtectedItem

local function ExplicitAction(itemID, item)
    if type(baseGetItemAction) ~= "function" then return nil end
    local ok, action = pcall(baseGetItemAction, itemID, item)
    if ok and action and action ~= "" then return tostring(action) end
    return nil
end

local function IsBankMarked(itemID, item)
    return ExplicitAction(itemID, item) == "warband"
end

if type(baseIsProtected) == "function" then
    CCACHE_IsProtected = function(itemID, item)
        if bankProtectionBypass and IsBankMarked(itemID, item) then return false end
        return baseIsProtected(itemID, item)
    end
end

if type(baseIsAutoProtectedItem) == "function" then
    CCACHE_IsAutoProtectedItem = function(item)
        local itemID = type(item) == "table" and item.itemID or nil
        if bankProtectionBypass and IsBankMarked(itemID, item) then return false, nil end
        return baseIsAutoProtectedItem(item)
    end
end

local function CallSetItemActionAllowingBank(itemID, action, item)
    if type(baseSetItemAction) ~= "function" then return false end
    local restore = CCACHE_IsAutoProtectedItem
    if type(restore) == "function" then
        CCACHE_IsAutoProtectedItem = function() return false, nil end
    end
    local result = { pcall(baseSetItemAction, itemID, action, item) }
    CCACHE_IsAutoProtectedItem = restore
    if not result[1] then error(result[2]) end
    return unpack(result, 2)
end

if type(baseSetItemAction) == "function" then
    CCACHE_SetItemAction = function(itemID, action, item)
        local current = ExplicitAction(itemID, item)
        local clearing = action == nil or action == "" or action == "auto"
        local active = ActiveMode()

        if active == "protect" and clearing and current == "warband" then
            return true
        end

        if active == "warband" and action == "warband" then
            if current == "warband" then
                return baseSetItemAction(itemID, nil, item)
            end
            return CallSetItemActionAllowingBank(itemID, action, item)
        end

        return baseSetItemAction(itemID, action, item)
    end
end

if type(baseRemoveProtected) == "function" then
    CCACHE_RemoveProtected = function(itemID, item)
        if ActiveMode() == "warband" then return true end
        return baseRemoveProtected(itemID, item)
    end
end

if type(baseGetRecommendedRoute) == "function" then
    CCACHE_GetRecommendedRoute = function(item)
        item = type(item) == "table" and item or {}
        if IsBankMarked(item.itemID, item) then
            return "BANK", "Manual Bank rule"
        end
        return baseGetRecommendedRoute(item)
    end
end

if type(CCACHE_RunBankOpenAutomation) == "function" then
    local originalRunBankOpenAutomation = CCACHE_RunBankOpenAutomation
    CCACHE_RunBankOpenAutomation = function(...)
        bankProtectionBypass = true
        return originalRunBankOpenAutomation(...)
    end
end

if type(CCACHE_RunBankRouteDepositNow) == "function" then
    local originalRunBankRouteDepositNow = CCACHE_RunBankRouteDepositNow
    CCACHE_RunBankRouteDepositNow = function(...)
        bankProtectionBypass = true
        return originalRunBankRouteDepositNow(...)
    end
end

local function OriginalRuleTable()
    local panel = UtilityPanel()
    return panel and panel.BearMinimumRuleControls or nil
end

local function RestoreOriginalRuleFrame()
    local rules = OriginalRuleTable()
    local frame = rules and rules.frame or nil
    if not frame then return end
    if frame.SetAlpha then frame:SetAlpha(1) end
    if frame.EnableMouse then frame:EnableMouse(true) end
end

local function SuppressOriginalRuleFrame()
    local rules = OriginalRuleTable()
    local frame = rules and rules.frame or nil
    if not frame then return end
    if frame.SetAlpha then frame:SetAlpha(0) end
    if frame.EnableMouse then frame:EnableMouse(false) end
    if frame.Hide then frame:Hide() end
end

local function InstallLayoutBypass()
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) ~= "table" or layout.BearMinimumRuleUXWrapped or type(layout.Apply) ~= "function" then return end
    local originalApply = layout.Apply
    layout.BearMinimumRuleUXWrapped = true
    layout.Apply = function(panel, controls, state)
        local rules = panel and panel.BearMinimumRuleControls or nil
        local bypass = rules ~= nil and SafeShown(CombinedBag())
        if bypass then panel.BearMinimumRuleControls = nil end
        local ok, err = pcall(originalApply, panel, controls, state)
        if bypass then panel.BearMinimumRuleControls = rules end
        if not ok then error(err) end
        if bypass then SuppressOriginalRuleFrame() end
        if UX.RefreshToolbar then UX.RefreshToolbar() end
    end
end

local function EnsureBorder(button)
    if button.BearMinimumToolbarBorder then return end
    local function addEdge(pointA, pointB, horizontal)
        local texture = button:CreateTexture(nil, "OVERLAY", nil, 1)
        texture:SetTexture(WHITE_TEXTURE)
        texture:SetColorTexture(0.03, 0.03, 0.03, 0.95)
        texture:SetPoint(pointA, button, pointA, 0, 0)
        texture:SetPoint(pointB, button, pointB, 0, 0)
        if horizontal then texture:SetHeight(1) else texture:SetWidth(1) end
    end
    addEdge("TOPLEFT", "TOPRIGHT", true)
    addEdge("BOTTOMLEFT", "BOTTOMRIGHT", true)
    addEdge("TOPLEFT", "BOTTOMLEFT", false)
    addEdge("TOPRIGHT", "BOTTOMRIGHT", false)
    button.BearMinimumToolbarBorder = true
end

local function InvokeRuleMode(action)
    local controls = RuleControls()
    if type(controls) ~= "table" or type(controls.ToggleActiveMode) ~= "function" then return end
    controls.ToggleActiveMode(action)
end

local function EnsureToolbarButton(parent, action)
    parent.BearMinimumModeButtons = parent.BearMinimumModeButtons or {}
    if parent.BearMinimumModeButtons[action] then return parent.BearMinimumModeButtons[action] end

    local button = CreateFrame("Button", nil, parent)
    button:RegisterForClicks("LeftButtonUp")

    local background = button:CreateTexture(nil, "ARTWORK")
    background:SetTexture(WHITE_TEXTURE)
    background:SetAllPoints(button)
    button.Background = background

    EnsureBorder(button)

    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER", button, "CENTER", 0, 0)
    label:SetJustifyH("CENTER")
    label:SetJustifyV("MIDDLE")
    label:SetText(ACTION_LABELS[action] or string.upper(tostring(action)))
    button.Label = label

    local activeLine = button:CreateTexture(nil, "OVERLAY", nil, 2)
    activeLine:SetTexture(WHITE_TEXTURE)
    activeLine:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
    activeLine:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    activeLine:SetHeight(2)
    activeLine:SetColorTexture(1, 1, 1, 1)
    activeLine:Hide()
    button.ActiveLine = activeLine

    button:SetScript("OnClick", function() InvokeRuleMode(action) end)
    parent.BearMinimumModeButtons[action] = button
    return button
end

local function EnsureToolbar(combined)
    if toolbar then
        if toolbar.GetParent and toolbar:GetParent() ~= combined and toolbar.SetParent then toolbar:SetParent(combined) end
        return toolbar
    end
    if InCombat() then return nil end

    toolbar = CreateFrame("Frame", nil, combined)
    toolbar:EnableMouse(false)
    if toolbar.SetClipsChildren then toolbar:SetClipsChildren(false) end
    return toolbar
end

local function TitleBottom(combined)
    if not combined then return nil end
    local titleContainer = combined.TitleContainer
    if titleContainer and type(titleContainer.GetBottom) == "function" then
        local value = titleContainer:GetBottom()
        if type(value) == "number" then return value end
    end
    local titleText = combined.TitleText or (titleContainer and titleContainer.TitleText)
    if titleText and type(titleText.GetBottom) == "function" then
        local value = titleText:GetBottom()
        if type(value) == "number" then return value end
    end
    if type(combined.GetTop) == "function" then
        local top = combined:GetTop()
        if type(top) == "number" then return top - 25 end
    end
    return nil
end

local function ResolveToolbarHeight(combined, search)
    local searchTop = search and search.GetTop and search:GetTop() or nil
    local titleBottom = TitleBottom(combined)
    if type(searchTop) ~= "number" or type(titleBottom) ~= "number" then return 14, 1 end

    local rawGap = math.floor((titleBottom - searchTop) + 0.5)
    if rawGap <= 0 then return TOOLBAR_MIN_HEIGHT, 0 end

    local margin = TOOLBAR_MARGIN
    if rawGap < TOOLBAR_MIN_HEIGHT + (TOOLBAR_MARGIN * 2) then margin = 1 end
    local height = rawGap - (margin * 2)
    height = math.max(8, math.min(TOOLBAR_MAX_HEIGHT, height))
    return height, margin
end

local function FitToolbarFont(button, height)
    local label = button and button.Label
    if not label then return end
    local fontObject = GameFontNormalSmall
    if not fontObject or type(fontObject.GetFont) ~= "function" or type(label.SetFont) ~= "function" then return end
    local path, _, flags = fontObject:GetFont()
    if not path then return end
    local size = math.max(7, math.min(10, math.floor((tonumber(height or 12) or 12) - 4)))
    label:SetFont(path, size, flags)
end

local function RefreshToolbarButton(button, action)
    if not button then return end
    local color = MODE_COLORS[action]
    if not color then return end
    local active = ActiveMode() == action
    local alpha = active and 1.00 or 0.68
    button.Background:SetColorTexture(color[1], color[2], color[3], alpha)
    button.Label:SetTextColor(1, 1, 1, 1)
    if active then button.ActiveLine:Show() else button.ActiveLine:Hide() end
end

function UX.RefreshToolbar()
    if InCombat() then return false end

    local combined = CombinedBag()
    if not SafeShown(combined) then
        if toolbar then toolbar:Hide() end
        RestoreOriginalRuleFrame()
        return false
    end

    local panel = UtilityPanel()
    local controlsTable = RuleControls()
    if panel and type(controlsTable) == "table" and type(controlsTable.Attach) == "function" and not panel.BearMinimumRuleControls then
        controlsTable.Attach(panel)
    end

    local rules = OriginalRuleTable()
    if type(rules) ~= "table" or not rules.keep or not rules.sell or not rules.bank then return false end

    local search = SearchBox(combined)
    if not search then return false end

    local frame = EnsureToolbar(combined)
    if not frame then return false end

    SuppressOriginalRuleFrame()

    local height, margin = ResolveToolbarHeight(combined, search)
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", search, "TOPLEFT", 0, margin)
    local width = tonumber(search.GetWidth and search:GetWidth() or 0) or 0
    if width <= 0 then width = 420 end
    frame:SetWidth(width)
    frame:SetHeight(height)
    if frame.SetFrameStrata and combined.GetFrameStrata then frame:SetFrameStrata(combined:GetFrameStrata()) end
    if frame.SetFrameLevel and combined.GetFrameLevel then frame:SetFrameLevel((combined:GetFrameLevel() or 0) + 24) end

    local hasEnchanting = PlayerHasEnchanting()
    local entries = {
        { action = "protect", weight = 1 },
        { action = "sell", weight = 1 },
        { action = "warband", weight = 1 },
    }
    if hasEnchanting and rules.de then
        entries[#entries + 1] = { action = "disenchant", weight = 2 }
    end

    for _, action in ipairs({ "protect", "sell", "warband", "disenchant" }) do
        EnsureToolbarButton(frame, action):Hide()
    end

    local totalWeight = 0
    for _, entry in ipairs(entries) do totalWeight = totalWeight + entry.weight end
    local available = math.max(1, width - (TOOLBAR_GAP * (#entries - 1)))
    local used = 0

    for index, entry in ipairs(entries) do
        local button = EnsureToolbarButton(frame, entry.action)
        button:ClearAllPoints()
        if index == 1 then
            button:SetPoint("LEFT", frame, "LEFT", 0, 0)
        else
            local previous = EnsureToolbarButton(frame, entries[index - 1].action)
            button:SetPoint("LEFT", previous, "RIGHT", TOOLBAR_GAP, 0)
        end

        local buttonWidth
        if index == #entries then
            buttonWidth = width - used
        else
            buttonWidth = math.floor((available * entry.weight / totalWeight) + 0.5)
        end
        button:SetSize(math.max(48, buttonWidth), height)
        used = used + buttonWidth + (index < #entries and TOOLBAR_GAP or 0)
        button.Label:SetText(ACTION_LABELS[entry.action])
        FitToolbarFont(button, height)
        RefreshToolbarButton(button, entry.action)
        button:Show()
    end

    if not combinedHideHookInstalled and type(combined.HookScript) == "function" then
        combinedHideHookInstalled = true
        combined:HookScript("OnHide", function()
            local controls = RuleControls()
            if type(controls) == "table" and type(controls.ClearActiveMode) == "function" then
                controls.ClearActiveMode()
            end
            if toolbar then toolbar:Hide() end
            RestoreOriginalRuleFrame()
        end)
    end

    frame:Show()
    return true
end

local function EnsureDisenchantMarker(button)
    if not button then return nil end
    if button.BearMinimumDisenchantMarkerOverlay then return button.BearMinimumDisenchantMarkerOverlay end
    if InCombat() then return nil end

    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:EnableMouse(false)
    if overlay.SetClipsChildren then overlay:SetClipsChildren(true) end
    if overlay.SetFrameLevel and button.GetFrameLevel then
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 14)
    end

    local marker = overlay:CreateTexture(nil, "OVERLAY")
    marker:SetTexture(WHITE_TEXTURE)
    marker:SetSize(16, 16)
    marker:SetPoint("CENTER", overlay, "TOPRIGHT", 0, 0)
    if marker.SetRotation then marker:SetRotation(math.rad(45)) end
    local color = MODE_COLORS.disenchant
    marker:SetColorTexture(color[1], color[2], color[3], 1)

    overlay.Marker = marker
    overlay:Hide()
    button.BearMinimumDisenchantMarkerOverlay = overlay
    return overlay
end

local function DecorateDisenchantMarker(button, item)
    if not button then return end
    local show = type(item) == "table" and item.BearMinimumAction == "disenchant"
    local overlay = button.BearMinimumDisenchantMarkerOverlay
    if show and not overlay then overlay = EnsureDisenchantMarker(button) end
    if not overlay then return end
    if show then overlay:Show() else overlay:Hide() end
end

local nativeBags = BearMinimum.CraftCache.NativeBags
if type(nativeBags) == "table" and type(nativeBags.RegisterItemDecorator) == "function" then
    nativeBags.RegisterItemDecorator("disenchant", DecorateDisenchantMarker)
end

local function DisenchantQueuePending()
    -- CS-148: queue preview builds a full CraftCache bag scan. Never invoke it
    -- from passive rule UX while the combined bags are closed.
    if not SafeShown(CombinedBag()) then return false end
    if type(CCACHE_GetDisenchantQueuePreview) ~= "function" then return false end
    local ok, preview = pcall(CCACHE_GetDisenchantQueuePreview)
    if not ok or type(preview) ~= "table" then return false end
    return (tonumber(preview.count or 0) or 0) > 0
end

local function UtilityContextNeeded()
    if SafeShown(_G and _G.MerchantFrame) then return true end
    if SafeShown(_G and _G.AuctionHouseFrame) then return true end
    return DisenchantQueuePending()
end

local function InstallUtilityShowHook(panel)
    if utilityShowHookInstalled or not panel or type(panel.HookScript) ~= "function" then return end
    utilityShowHookInstalled = true
    panel:HookScript("OnShow", function(self)
        if not InCombat() and not UtilityContextNeeded() then self:Hide() end
    end)
end

local function SyncAll()
    syncPending = false
    if InCombat() then return end

    local controlsTable = RuleControls()
    InstallLayoutBypass()

    local panel = UtilityPanel()
    if panel and type(controlsTable) == "table" and type(controlsTable.Attach) == "function" and not panel.BearMinimumRuleControls then
        controlsTable.Attach(panel)
    end

    local toolbarReady = UX.RefreshToolbar()

    panel = UtilityPanel()
    if panel then
        InstallUtilityShowHook(panel)
        local combined = CombinedBag()
        if not SafeShown(combined) then
            if SafeShown(panel) then panel:Hide() end
        else
            local needed = UtilityContextNeeded()
            if not needed then
                if SafeShown(panel) then panel:Hide() end
            elseif not SafeShown(panel) then
                panel:Show()
                local auction = BearMinimum.CraftCache.NativeAuctionControls
                if type(auction) == "table" and type(auction.Refresh) == "function" then pcall(auction.Refresh) end
                local vendor = BearMinimum.CraftCache.NativeVendorControls
                if type(vendor) == "table" and type(vendor.Refresh) == "function" then pcall(vendor.Refresh, panel) end
                local de = BearMinimum.CraftCache.NativeDisenchantControls
                if type(de) == "table" and type(de.Refresh) == "function" then pcall(de.Refresh, panel, true) end
            end
        end
    end

    if not toolbarReady and SafeShown(CombinedBag()) and C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.08, function()
            if not syncPending then
                syncPending = true
                C_Timer.After(0, SyncAll)
            end
        end)
    end
end

local function RequestSync(delay)
    if syncPending then return end
    syncPending = true
    local wait = tonumber(delay or 0) or 0
    C_Timer.After(wait, SyncAll)
end

local function RequestNativeRefresh()
    if type(CCACHE_RefreshNativeBagPresentation) == "function" then
        pcall(CCACHE_RefreshNativeBagPresentation)
    end
end

if type(hooksecurefunc) == "function" and type(CCACHE_RefreshNativeBagPresentation) == "function" then
    hooksecurefunc("CCACHE_RefreshNativeBagPresentation", function() RequestSync(0.03) end)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
eventFrame:RegisterEvent("AUCTION_HOUSE_CLOSED")
eventFrame:RegisterEvent("BANKFRAME_OPENED")
eventFrame:RegisterEvent("BANKFRAME_CLOSED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "BearMinimum" and addonName ~= "Blizzard_UIPanels_Game" and addonName ~= "Blizzard_AuctionHouseUI" then return end

    if eventName == "BANKFRAME_OPENED" then
        bankProtectionBypass = true
    elseif eventName == "BANKFRAME_CLOSED" then
        bankProtectionBypass = false
    end

    if eventName == "AUCTION_HOUSE_SHOW" or eventName == "MERCHANT_SHOW" then
        RequestNativeRefresh()
    end

    if eventName == "BAG_UPDATE_DELAYED" then
        RequestSync(0.16)
    else
        RequestSync(0.04)
    end
end)

RequestSync(0)
