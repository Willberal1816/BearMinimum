BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end

local TAB_ORDER = {
    { key = "Bags", title = "Bags", width = 72 },
    { key = "Auction", title = "Auction", width = 88 },
    { key = "Warband", title = "Bank", width = 70 },
    { key = "Analytics", title = "Analytics", width = 104 },
}

local ROW_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local panel

local UI = BearMinimum.CraftCache.UI or {}
local Scroll = BearMinimum.CraftCache.Scroll or {}
local PanelData = BearMinimum.CraftCache.PanelData
local SetTextColor = UI.SetTextColor
local ClearChildren = UI.ClearChildren
local TrackChild = UI.TrackChild
local CreateLabel = UI.CreateLabel
local WrapLabel = UI.WrapLabel
local CreateWrappedLabel = UI.CreateWrappedLabel
local CreateButton = UI.CreateButton
local CreateGoldOnlyInput = UI.CreateGoldOnlyInput
local CraftCache_GetNativeScrollBar = Scroll.GetNativeScrollBar
local CraftCache_SetStableScrollChild = Scroll.SetStableScrollChild
local CraftCache_StyleNativeScrollFrame = Scroll.StyleNativeScrollFrame

local function CraftCache_GetTabWidth(tab, minimumWidth)
    if COS_GetBottomTabWidth then return COS_GetBottomTabWidth(tab, minimumWidth or 96) end
    local width = minimumWidth or 96
    local text = tab and tab.GetFontString and tab:GetFontString()
    if text and text.GetStringWidth then width = math.max(width, math.ceil((text:GetStringWidth() or 0) + 34)) end
    return width
end

local function CraftCache_StyleTopTab(button, selected)
    if not button then return end
    if COS_StyleMainNavTab then
        COS_StyleMainNavTab(button, selected)
        return
    end
    if PanelTemplates_TabResize then PanelTemplates_TabResize(button, 0) end
    if selected and PanelTemplates_SelectTab then
        PanelTemplates_SelectTab(button)
    elseif PanelTemplates_DeselectTab then
        PanelTemplates_DeselectTab(button)
    end
    local textRegion = button:GetFontString()
    if textRegion then
        textRegion:ClearAllPoints()
        textRegion:SetPoint("CENTER", button, "CENTER", 0, selected and -2 or -3)
        textRegion:SetTextColor(1, 0.82, 0, 1)
        if textRegion.SetFontObject then textRegion:SetFontObject(GameFontNormalSmall) end
    end
end

local function CraftCache_GetTabAnchor()
    if panel and panel:GetParent() then return panel:GetParent() end
    return panel
end

local VALID_TAB_KEYS = {
    Bags = true,
    Auction = true,
    Warband = true,
    Analytics = true,
}

local function CraftCacheAuctionTabAvailable()
    if type(CCACHE_IsAuctionHouseInteractionActive) == "function" then
        local ok, active = pcall(CCACHE_IsAuctionHouseInteractionActive)
        if ok then return active == true end
    end
    if type(CCACHE_IsAuctionHouseVisible) == "function" then
        local ok, visible = pcall(CCACHE_IsAuctionHouseVisible)
        if ok then return visible == true end
    end
    local ahFrame = _G and _G.AuctionHouseFrame
    return ahFrame and ahFrame.IsShown and ahFrame:IsShown() == true or false
end

local function CraftCachePanelTabAvailable(tabKey)
    if tabKey == "Auction" then
        return CraftCacheAuctionTabAvailable()
    end
    if tabKey == "Warband" then
        return CCACHE_IsBankOpen and CCACHE_IsBankOpen() == true
    end
    return true
end

local function NormalizeCraftCachePanelTabKey(tabKey)
    tabKey = tostring(tabKey or "")
    if CCACHE_NormalizeAuctionTabKey then tabKey = CCACHE_NormalizeAuctionTabKey(tabKey) end
    if VALID_TAB_KEYS[tabKey] and CraftCachePanelTabAvailable(tabKey) then return tabKey end
    return "Bags"
end


local function CreateCheck(parent, text, checked, onClick)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetChecked(checked == true)
    if check.Text then check.Text:SetText(text or "") end
    if type(onClick) == "function" then
        check:SetScript("OnClick", function(self) onClick(self:GetChecked() == true, self) end)
    end
    return TrackChild(parent, check)
end

local function MakeRowBackground(row, alpha)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(ROW_TEXTURE)
    if bg.SetColorTexture then bg:SetColorTexture(0.05, 0.05, 0.05, alpha or 0.22) end
    row.CraftCacheBackground = bg
end

local function AddSubtleAccentLine(frame, anchorPoint, relativePoint, yOffset, alpha)
    if not frame then return nil end
    local line = frame:CreateTexture(nil, "BORDER")
    line:SetTexture(ROW_TEXTURE)
    line:SetPoint(anchorPoint or "TOPLEFT", frame, relativePoint or anchorPoint or "TOPLEFT", 0, yOffset or 0)
    line:SetPoint(anchorPoint == "BOTTOMLEFT" and "BOTTOMRIGHT" or "TOPRIGHT", frame, anchorPoint == "BOTTOMLEFT" and "BOTTOMRIGHT" or "TOPRIGHT", -8, yOffset or 0)
    line:SetHeight(1)
    if line.SetColorTexture then line:SetColorTexture(1, 0.82, 0, alpha or 0.18) end
    return line
end

local function AddTileHoverFrame(tile)
    if not tile or tile.CraftCacheHoverPieces then return end
    local pieces = {}

    local top = tile:CreateTexture(nil, "OVERLAY")
    top:SetPoint("TOPLEFT", tile, "TOPLEFT", 1, -1)
    top:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -1, -1)
    top:SetHeight(2)
    pieces[#pieces + 1] = top

    local bottom = tile:CreateTexture(nil, "OVERLAY")
    bottom:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 1, 1)
    bottom:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -1, 1)
    bottom:SetHeight(2)
    pieces[#pieces + 1] = bottom

    local left = tile:CreateTexture(nil, "OVERLAY")
    left:SetPoint("TOPLEFT", tile, "TOPLEFT", 1, -1)
    left:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 1, 1)
    left:SetWidth(2)
    pieces[#pieces + 1] = left

    local right = tile:CreateTexture(nil, "OVERLAY")
    right:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -1, -1)
    right:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -1, 1)
    right:SetWidth(2)
    pieces[#pieces + 1] = right

    for _, piece in ipairs(pieces) do
        piece:SetTexture(ROW_TEXTURE)
        if piece.SetColorTexture then piece:SetColorTexture(1, 0.82, 0, 0.72) end
        piece:Hide()
    end

    tile.CraftCacheHoverPieces = pieces
end

local function SetTileHoverShown(tile, shown)
    if not tile or type(tile.CraftCacheHoverPieces) ~= "table" then return end
    for _, piece in ipairs(tile.CraftCacheHoverPieces) do
        if shown then piece:Show() else piece:Hide() end
    end
end

local function GetCraftCacheRowHighlight(item)
    if type(item) ~= "table" then return nil end
    if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then return "never" end

    local action = nil
    if item.itemID and CCACHE_GetItemAction then action = CCACHE_GetItemAction(item.itemID, item) end
    if action == "sell" then return "sell" end
    if action == "keep" then return "never" end

    local quality = tonumber(item.quality or -1) or -1
    local vendorPrice = tonumber(item.vendorPrice or 0) or 0
    if quality == 0 and vendorPrice > 0 then return "sell" end
    if item.groupKey == "Sell" then return "sell" end

    return nil
end

local function ApplyCraftCacheRowTint(row, item, selected)
    if not row or not row.CraftCacheBackground or not row.CraftCacheBackground.SetColorTexture then return end

    local mode = GetCraftCacheRowHighlight(item)
    if mode == "sell" then
        row.CraftCacheBackground:SetColorTexture(0.02, selected and 0.22 or 0.13, 0.03, selected and 0.56 or 0.34)
    elseif mode == "never" then
        row.CraftCacheBackground:SetColorTexture(selected and 0.24 or 0.16, 0.025, 0.025, selected and 0.58 or 0.36)
    elseif selected then
        row.CraftCacheBackground:SetColorTexture(0.16, 0.12, 0.02, 0.46)
    end
end


local function CraftCacheMoneyText(value)
    if CCACHE_FormatMoney then return CCACHE_FormatMoney(value) end
    value = tonumber(value or 0) or 0
    return value > 0 and tostring(math.floor(value)) or "--"
end

local function AddRoutePriceTooltipLines(item, route)
    if not CCACHE_GetRoutePriceBreakdown then return end
    local info = CCACHE_GetRoutePriceBreakdown(item)
    if type(info) ~= "table" then return end

    GameTooltip:AddLine(" ")
    if info.hasAuction and tonumber(info.auctionEach or 0) > 0 then
        local auctionText = CraftCacheMoneyText(info.auctionEach) .. " each"
        if tonumber(info.count or 1) > 1 then
            auctionText = auctionText .. " / " .. CraftCacheMoneyText(info.auctionTotal) .. " total"
        end
        GameTooltip:AddDoubleLine("AH Price", auctionText, 1, 0.82, 0, 0.9, 0.9, 0.9)
    else
        GameTooltip:AddDoubleLine("AH Price", "No price", 1, 0.82, 0, 0.65, 0.65, 0.65)
    end

    if tonumber(info.vendorTotal or 0) > 0 then
        local vendorText = CraftCacheMoneyText(info.vendorTotal)
        if tonumber(info.count or 1) > 1 and tonumber(info.vendorEach or 0) > 0 then
            vendorText = vendorText .. " total / " .. CraftCacheMoneyText(info.vendorEach) .. " each"
        end
        GameTooltip:AddDoubleLine("Vendor Price", vendorText, 1, 0.82, 0, 0.9, 0.9, 0.9)
    else
        GameTooltip:AddDoubleLine("Vendor Price", "No value", 1, 0.82, 0, 0.65, 0.65, 0.65)
    end
end


local function IsCraftCacheVendorOpen()
    return MerchantFrame and MerchantFrame:IsShown()
end


local function IsCraftCacheKeepProtectedItem(item)
    if type(item) ~= "table" then return false end
    if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then return true end
    if item.itemID and CCACHE_GetItemAction then
        local okAction, action = pcall(CCACHE_GetItemAction, item.itemID, item)
        if okAction and (action == "keep" or action == "protect") then return true end
    end
    if CCACHE_IsAutoProtectedItem then
        local okProtected, protected = pcall(CCACHE_IsAutoProtectedItem, item)
        if okProtected and protected == true then return true end
    end
    return false
end

local function CanCraftCacheVendorIconItem(item)
    if type(item) ~= "table" then return false, "invalid item" end
    if item.bag == nil or item.slot == nil then return false, "missing bag slot" end
    if IsCraftCacheKeepProtectedItem(item) then return false, "item is protected" end
    if CCACHE_IsItemVendorable then
        local okVendor, canVendor, reason = pcall(CCACHE_IsItemVendorable, item)
        if not okVendor then return false, "vendor safety check failed" end
        if canVendor ~= true then return false, tostring(reason or "item cannot be vendored") end
    elseif tonumber(item.vendorPrice or 0) <= 0 then
        return false, "No vendor sell value"
    end
    if InCombatLockdown and InCombatLockdown() then return false, "combat lockdown" end
    if not IsCraftCacheVendorOpen() then return false, "merchant is closed" end
    if not C_Container or not C_Container.GetContainerItemInfo or not C_Container.UseContainerItem then
        return false, "vendor bag API unavailable"
    end

    local info = C_Container.GetContainerItemInfo(item.bag, item.slot)
    if not info then return false, "bag slot is unavailable" end
    if info.isLocked then return false, "item is locked" end
    return true, nil
end

local function IsCraftCacheDeleteWorkflowItem(item)
    if type(CCACHE_IsDeleteWorkflowItem) ~= "function" then return false end
    local ok, value = pcall(CCACHE_IsDeleteWorkflowItem, item)
    return ok and value == true
end

local function RefreshCraftCachePanelDelayedTarget()
    if not panel or not panel.CraftCacheRefresh then return end
    panel:CraftCacheRefresh(true)
end

local function VendorCraftCacheIconItem(item)
    local canVendor, reason = CanCraftCacheVendorIconItem(item)
    if not canVendor then
        local deleteWorkflow = IsCraftCacheDeleteWorkflowItem(item)
        DiagnosticEvent("vendor", "right_click_rejected", {
            itemID = tonumber(type(item) == "table" and item.itemID or 0) or 0,
            itemLevel = tonumber(type(item) == "table" and item.itemLevel or 0) or 0,
            bag = tonumber(type(item) == "table" and item.bag or -1) or -1,
            slot = tonumber(type(item) == "table" and item.slot or -1) or -1,
            reason = tostring(reason or "vendor rejected"),
            deleteWorkflow = deleteWorkflow,
        })
        if CCACHE_Print and IsCraftCacheVendorOpen() then
            local label = type(item) == "table" and (item.link or item.name or item.itemID) or "item"
            if deleteWorkflow then
                CCACHE_Print("Cannot vendor " .. tostring(label) .. ": " .. tostring(reason or "vendor rejected") .. ". This manual SELL item uses CraftCache > Auction > Delete Item instead.")
            else
                CCACHE_Print("Cannot vendor " .. tostring(label) .. ": " .. tostring(reason or "vendor rejected") .. ".")
            end
        end
        return false
    end

    local okUse, useError = pcall(C_Container.UseContainerItem, item.bag, item.slot)
    if not okUse then
        DiagnosticEvent("vendor", "right_click_failed", {
            itemID = tonumber(item.itemID or 0) or 0,
            itemLevel = tonumber(item.itemLevel or 0) or 0,
            bag = tonumber(item.bag or -1) or -1,
            slot = tonumber(item.slot or -1) or -1,
            reason = tostring(useError or "UseContainerItem failed"),
        })
        return false
    end

    DiagnosticEvent("vendor", "right_click_handoff", {
        itemID = tonumber(item.itemID or 0) or 0,
        itemLevel = tonumber(item.itemLevel or 0) or 0,
        bag = tonumber(item.bag or -1) or -1,
        slot = tonumber(item.slot or -1) or -1,
    })
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, RefreshCraftCachePanelDelayedTarget)
    else
        RefreshCraftCachePanelDelayedTarget()
    end
    return true
end

local function SetCraftCacheSecureAttribute(button, key, value)
    if not button or not button.SetAttribute then return end
    if InCombatLockdown and InCombatLockdown() then return end
    button:SetAttribute(key, value)
end

local function ClearCraftCacheSecureRightClick(button)
    if not button or not button.SetAttribute then return end
    SetCraftCacheSecureAttribute(button, "type2", nil)
    SetCraftCacheSecureAttribute(button, "*type2", nil)
    SetCraftCacheSecureAttribute(button, "type-RightButton", nil)
    SetCraftCacheSecureAttribute(button, "item", nil)
    SetCraftCacheSecureAttribute(button, "item2", nil)
    SetCraftCacheSecureAttribute(button, "*item2", nil)
    SetCraftCacheSecureAttribute(button, "item-RightButton", nil)
    SetCraftCacheSecureAttribute(button, "bag", nil)
    SetCraftCacheSecureAttribute(button, "slot", nil)
    SetCraftCacheSecureAttribute(button, "bag2", nil)
    SetCraftCacheSecureAttribute(button, "slot2", nil)
    SetCraftCacheSecureAttribute(button, "*bag2", nil)
    SetCraftCacheSecureAttribute(button, "*slot2", nil)
    SetCraftCacheSecureAttribute(button, "bag-RightButton", nil)
    SetCraftCacheSecureAttribute(button, "slot-RightButton", nil)
    SetCraftCacheSecureAttribute(button, "macrotext2", nil)
    SetCraftCacheSecureAttribute(button, "*macrotext2", nil)
end

local function GetCraftCacheBagSlot(item)
    if type(item) ~= "table" then return nil, nil end
    local bag = tonumber(item.bag)
    local slot = tonumber(item.slot)
    if bag == nil or slot == nil then return nil, nil end
    return bag, slot
end

local function BuildCraftCacheSecureItemString(item, bag, slot)
    if type(item) == "table" and item.link and item.link ~= "" then
        return item.link
    end
    if bag ~= nil and slot ~= nil then
        return tostring(bag) .. " " .. tostring(slot)
    end
    return nil
end

local function PrepareCraftCacheSecureRightClick(button, item)
    if not button or not button.SetAttribute then return end
    ClearCraftCacheSecureRightClick(button)
    if InCombatLockdown and InCombatLockdown() then return end
    if IsCraftCacheVendorOpen() then return end
    local bag, slot = GetCraftCacheBagSlot(item)
    if bag == nil or slot == nil then return end
    if C_Container and C_Container.GetContainerItemInfo then
        local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if not okInfo or not info or info.isLocked then return end
    end

    -- SecureActionButtonTemplate prefers the item attribute. Its bag/slot
    -- fallback is deprecated, so use the item link when available and keep
    -- bag/slot attributes as a fallback for true bag-slot behavior.
    local secureItem = BuildCraftCacheSecureItemString(item, bag, slot)
    SetCraftCacheSecureAttribute(button, "type2", "item")
    SetCraftCacheSecureAttribute(button, "*type2", "item")
    SetCraftCacheSecureAttribute(button, "type-RightButton", "item")
    if secureItem then
        SetCraftCacheSecureAttribute(button, "item", secureItem)
        SetCraftCacheSecureAttribute(button, "item2", secureItem)
        SetCraftCacheSecureAttribute(button, "*item2", secureItem)
        SetCraftCacheSecureAttribute(button, "item-RightButton", secureItem)
    end
    SetCraftCacheSecureAttribute(button, "bag", bag)
    SetCraftCacheSecureAttribute(button, "slot", slot)
    SetCraftCacheSecureAttribute(button, "bag2", bag)
    SetCraftCacheSecureAttribute(button, "slot2", slot)
    SetCraftCacheSecureAttribute(button, "bag-RightButton", bag)
    SetCraftCacheSecureAttribute(button, "slot-RightButton", slot)
end

local function PickupCraftCacheIconItem(item)
    local bag, slot = GetCraftCacheBagSlot(item)
    if not bag or not slot then return false end
    if ClearCursor then pcall(ClearCursor) end
    if C_Container and type(C_Container.PickupContainerItem) == "function" then
        local ok = pcall(C_Container.PickupContainerItem, bag, slot)
        if ok then return true end
    end
    if type(PickupContainerItem) == "function" then
        local ok = pcall(PickupContainerItem, bag, slot)
        if ok then return true end
    end
    return false
end

local function RefreshCraftCacheAfterItemCursorAction()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, RefreshCraftCachePanelDelayedTarget)
    else
        RefreshCraftCachePanelDelayedTarget()
    end
end

local function SetCraftCacheVendorCursor(item)
    if not CanCraftCacheVendorIconItem(item) then return end
    if SetCursor then
        SetCursor("BUY_CURSOR")
    end
end

local function ClearCraftCacheVendorCursor()
    if ResetCursor then
        ResetCursor()
    elseif SetCursor then
        SetCursor(nil)
    end
end

local function GetGearStatusText(item)
    if not PanelData.IsEquipmentSlotItem(item) then return nil end
    local status = tostring(item.equipStatus or "")
    if status == "SB" or status == "BOE" or status == "BOP" or status == "WUE" then return status end
    return nil
end

local function GetItemQualityColorValues(item)
    local quality = tonumber(type(item) == "table" and item.quality or nil)
    if quality and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(quality)
        if r and g and b then return r, g, b end
    end
    return 0.45, 0.45, 0.45
end

local function AddItemQualityBorder(tile, icon, item)
    if not tile or not icon then return end
    local r, g, b = GetItemQualityColorValues(item)
    local thickness = 2

    local top = tile:CreateTexture(nil, "OVERLAY")
    top:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    top:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 1, 1)
    top:SetHeight(thickness)
    top:SetColorTexture(r, g, b, 1)

    local bottom = tile:CreateTexture(nil, "OVERLAY")
    bottom:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", -1, -1)
    bottom:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    bottom:SetHeight(thickness)
    bottom:SetColorTexture(r, g, b, 1)

    local left = tile:CreateTexture(nil, "OVERLAY")
    left:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    left:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", -1, -1)
    left:SetWidth(thickness)
    left:SetColorTexture(r, g, b, 1)

    local right = tile:CreateTexture(nil, "OVERLAY")
    right:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 1, 1)
    right:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    right:SetWidth(thickness)
    right:SetColorTexture(r, g, b, 1)
end

local function AddGearIconLabels(tile, icon, item)
    if not PanelData.IsEquipmentSlotItem(item) then return end
    local r, g, b = GetItemQualityColorValues(item)

    local level = tonumber(item.itemLevel or 0) or 0
    if level > 0 then
        local levelText = tile:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        levelText:SetPoint("TOP", icon, "TOP", 0, -1)
        levelText:SetJustifyH("CENTER")
        levelText:SetText(tostring(level))
        levelText:SetTextColor(r, g, b, 1)
        if levelText.SetFont then levelText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE") end
    end

    local status = GetGearStatusText(item)
    if status then
        local statusText = tile:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        statusText:SetPoint("BOTTOM", icon, "BOTTOM", 0, 1)
        statusText:SetJustifyH("CENTER")
        statusText:SetText(status)
        statusText:SetTextColor(r, g, b, 1)
        if statusText.SetFont then statusText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE") end
    end
end


local function SetupItemTooltip(frame, item)
    if not frame or not item or not item.link then return end
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function(self)
        SetTileHoverShown(self, true)
        SetCraftCacheVendorCursor(item)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(item.link)
        if CCACHE_AddEquipmentSetTooltipLines then CCACHE_AddEquipmentSetTooltipLines(item) end
        local route
        if CCACHE_GetRecommendedRoute then
            route = CCACHE_GetRecommendedRoute(item)
        else
            route = GetCraftCacheIconRoute and GetCraftCacheIconRoute(item) or nil
        end
        AddRoutePriceTooltipLines(item, route)
        local canVendor, vendorReason = CanCraftCacheVendorIconItem(item)
        if canVendor then
            GameTooltip:AddLine("Right-click to vendor this item.", 0.2, 1, 0.2, true)
        elseif IsCraftCacheVendorOpen() and IsCraftCacheDeleteWorkflowItem(item) then
            GameTooltip:AddLine("Cannot vendor: " .. tostring(vendorReason or "no safe vendor route") .. ".", 1, 0.35, 0.2, true)
            GameTooltip:AddLine("Use CraftCache > Auction > Delete Item to remove this manual SELL item.", 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function(self)
        SetTileHoverShown(self, false)
        ClearCraftCacheVendorCursor()
        GameTooltip:Hide()
    end)
end

local function RefreshPanel(keepScroll)
    if panel and panel.CraftCacheRefresh then panel:CraftCacheRefresh(keepScroll == true) end
end



local function GetItemSelectionKey(item)
    if type(item) ~= "table" then return nil end
    local itemID = tonumber(item.itemID or 0) or 0
    if itemID > 0 then
        if PanelData.IsEquipmentSlotItem(item) then
            return table.concat({
                "gear",
                tostring(itemID),
                tostring(tonumber(item.itemLevel or 0) or 0),
                tostring(item.equipStatus or ""),
                item.isBound == true and "bound" or "unbound",
            }, ":")
        end
        return "item:" .. tostring(itemID)
    end
    if item.link and item.link ~= "" then return "link:" .. tostring(item.link) end
    if item.name and item.locationText then return "name:" .. tostring(item.name) .. ":" .. tostring(item.locationText) end
    return nil
end

local function GetSelectedItem()
    return panel and panel.selectedItem or nil
end

local function IsSelectedItem(item)
    local key = GetItemSelectionKey(item)
    if not key or not panel then return false end
    if panel.selectedItems and panel.selectedItems[key] then return true end
    return panel.selectedItemKey == key
end

local function EnsureSelectionMap()
    if not panel then return nil end
    panel.selectedItems = panel.selectedItems or {}
    return panel.selectedItems
end

local function ClearMultiSelection()
    if not panel then return end
    panel.selectedItems = {}
end

local function AddSelectedItem(item)
    local key = GetItemSelectionKey(item)
    local map = EnsureSelectionMap()
    if not key or not map then return end
    map[key] = item
    panel.selectedItemKey = key
    panel.selectedItem = item
end

local function ToggleSelectedItem(item)
    local key = GetItemSelectionKey(item)
    local map = EnsureSelectionMap()
    if not key or not map then return end

    if map[key] then
        map[key] = nil
        if panel.selectedItemKey == key then
            panel.selectedItemKey = nil
            panel.selectedItem = nil
            for _, selected in pairs(map) do
                panel.selectedItemKey = GetItemSelectionKey(selected)
                panel.selectedItem = selected
                break
            end
        end
    else
        map[key] = item
        panel.selectedItemKey = key
        panel.selectedItem = item
    end
end

local function SelectItemFromClick(item)
    if not panel or type(item) ~= "table" then return end
    if IsShiftKeyDown and IsShiftKeyDown() then
        ToggleSelectedItem(item)
    else
        ClearMultiSelection()
        AddSelectedItem(item)
    end
    RefreshPanel(true)
end

local function GetSelectedItemList()
    local list = {}
    if panel and panel.selectedItems then
        for _, item in pairs(panel.selectedItems) do
            if type(item) == "table" then list[#list + 1] = item end
        end
    end
    if #list == 0 and panel and type(panel.selectedItem) == "table" then
        list[1] = panel.selectedItem
    end
    table.sort(list, function(a, b)
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)
    return list
end

local function PriceQueueRecordHasPrice(record)
    if type(record) ~= "table" or type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return false end
    local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, record.itemID, record.name, record.itemLevel)
    local price = ok and type(info) == "table" and tonumber(info.price or 0) or 0
    if not (ok and type(info) == "table" and info.hasPrice == true and price > 0) then return false end
    if CCACHE_AuctionPriceReadyForDecision then return CCACHE_AuctionPriceReadyForDecision(record.itemID, record.name, record.itemLevel) == true end
    return true
end

local function PriceQueueRecordSkipped(record)
    return type(record) == "table" and (record.skippedAt ~= nil or record.searchStatus == "skipped" or record.searchStatus == "timeout" or record.searchStatus == "failed")
end

local function PriceQueueRecordMatchesItem(record, item)
    if type(record) ~= "table" or type(item) ~= "table" then return false end
    local recordID = tonumber(record.itemID or 0) or 0
    local itemID = tonumber(item.itemID or 0) or 0
    local recordLevel = tonumber(record.itemLevel or 0) or 0
    local itemLevel = tonumber(item.itemLevel or 0) or 0
    if recordID > 0 and itemID > 0 and recordID == itemID then
        if recordLevel > 0 or itemLevel > 0 then return recordLevel > 0 and itemLevel > 0 and recordLevel == itemLevel end
        return true
    end
    local recordName = tostring(record.name or "")
    local itemName = tostring(item.name or "")
    return recordName ~= "" and itemName ~= "" and recordName:lower() == itemName:lower()
end

local function FindPendingAuctionPriceRecord(item)
    if type(item) ~= "table" then return nil end
    if item.pricePending == true then return item end
    local needsRefresh = CCACHE_AuctionPriceNeedsRefresh and CCACHE_AuctionPriceNeedsRefresh(item.itemID, item.name, item.itemLevel) == true
    if item.hasAuctionPrice and tonumber(item.auctionPrice or 0) and tonumber(item.auctionPrice or 0) > 0 and not needsRefresh then return nil end
    if type(CCACHE_GetAuctionScanQueue) ~= "function" then return nil end
    local queue = CCACHE_GetAuctionScanQueue()
    if type(queue) ~= "table" then return nil end

    for _, record in ipairs(queue) do
        if PriceQueueRecordMatchesItem(record, item) and not PriceQueueRecordHasPrice(record) and not PriceQueueRecordSkipped(record) then
            return record
        end
    end
    return nil
end

local function GetItemValueText(item)
    item = type(item) == "table" and item or {}
    if item.undercutWorkflow == true then
        return "Lowest " .. CCACHE_FormatMoney(tonumber(item.currentLowest or item.auctionPrice or 0) or 0)
    elseif item.repostWorkflow == true then
        return "Repost"
    elseif CCACHE_IsDeleteWorkflowItem and CCACHE_IsDeleteWorkflowItem(item) == true then
        return "Delete"
    elseif item.priceSkipped == true then
        return "No AH rows"
    elseif FindPendingAuctionPriceRecord(item) then
        return "Pricing..."
    elseif item.hasAuctionPrice and (item.auctionPrice or 0) > 0 then
        return CCACHE_FormatMoney((item.auctionPrice or 0) * (item.count or 1))
    elseif (item.totalVendorPrice or 0) > 0 then
        return "Vendor " .. CCACHE_FormatMoney(item.totalVendorPrice or 0)
    end
    return "No price"
end

local function GetCurrentDecisionText(item)
    if type(item) ~= "table" then return "Auto" end
    if item.undercutWorkflow == true then
        return "Cancel: undercut by " .. CCACHE_FormatMoney(tonumber(item.undercutBy or 0) or 0)
    elseif item.repostWorkflow == true then
        return "Repost when returned to bags"
    end
    if CCACHE_IsProtected(item.itemID, item) then return "KEEP" end
    local action = CCACHE_GetItemAction(item.itemID, item)
    if action and action ~= "" then return PanelData.GetActionLabel(action) end
    if FindPendingAuctionPriceRecord(item) then return "Pricing: waiting for AH price" end
    if item.priceSkipped == true then return "No price: skipped safely" end
    if item.groupKey == "Unknown" then return "Bags: " .. tostring(item.groupReason or "unrouted") end
    return "Auto: " .. tostring(item.groupReason or "classified")
end


local function ResolveItemInfo(itemID)
    if not itemID then return nil, nil, nil, nil end
    local result = { pcall(C_Item.GetItemInfo, itemID) }
    if result[1] and (result[2] or result[3] or result[11]) then return result[2], result[3], result[11], result[12] end
    local result = { pcall(GetItemInfo, itemID) }
    if result[1] and (result[2] or result[3] or result[11]) then return result[2], result[3], result[11], result[12] end
    return nil, nil, nil, nil
end

local function BuildAuctionBuySelection(entry)
    entry = type(entry) == "table" and entry or {}
    local itemID = entry.itemID
    local name, link, texture, sellPrice = ResolveItemInfo(itemID)
    local count = tonumber(entry.quantity or entry.count or 1) or 1
    local item = {
        itemID = itemID,
        link = entry.link or link,
        name = entry.name or name or (itemID and ("Item " .. tostring(itemID))) or "Unknown Reagent",
        texture = entry.texture or texture,
        count = count,
        vendorPrice = tonumber(sellPrice or 0) or 0,
        totalVendorPrice = (tonumber(sellPrice or 0) or 0) * count,
        groupReason = "Captured Auction buy reagent",
        locationText = entry.tier and ("Auction Buy • Tier " .. tostring(entry.tier)) or "Auction Buy",
    }
    if CCACHE_GetPriceInfo then
        local priceInfo = CCACHE_GetPriceInfo(item)
        if type(priceInfo) == "table" then
            for key, value in pairs(priceInfo) do item[key] = value end
        end
    end
    return item
end

local CreateIconItemGrid

local TYPE_GROUP_ORDER = {
    Default = {
        { key = "Travel", title = "Travel & Hearthstones", order = 1 },
        { key = "Gear", title = "Gear", order = 2 },
        { key = "Reagents", title = "Reagents & Materials", order = 3 },
        { key = "Consumables", title = "Consumables & Utility", order = 4 },
        { key = "Recipes", title = "Recipes & Patterns", order = 5 },
        { key = "Containers", title = "Bags & Containers", order = 6 },
        { key = "Quest", title = "Quest / Locked", order = 7 },
        { key = "Delete", title = "Delete Workflow", order = 98 },
        { key = "Other", title = "Other", order = 99 },
    },
    Unknown = {
        { key = "Travel", title = "Travel / Utility", order = 1 },
        { key = "Gear", title = "Gear to Review", order = 2 },
        { key = "Reagents", title = "Reagents to Review", order = 3 },
        { key = "Consumables", title = "Consumables & Utility", order = 4 },
        { key = "Recipes", title = "Recipes / Patterns", order = 5 },
        { key = "Containers", title = "Bags / Containers", order = 6 },
        { key = "Other", title = "Other to Review", order = 99 },
    },
    Keep = {
        { key = "Travel", title = "Travel & Hearthstones", order = 1 },
        { key = "SetGear", title = "Equipment Set Gear", order = 2 },
        { key = "SoulboundGear", title = "Soulbound Gear", order = 3 },
        { key = "WarboundGear", title = "Warbound / WUE Gear", order = 4 },
        { key = "TradableGear", title = "BoE / Tradable Gear", order = 5 },
        { key = "Gear", title = "Other Protected Gear", order = 6 },
        { key = "Reagents", title = "Protected Crafting", order = 7 },
        { key = "Consumables", title = "Protected Utility", order = 8 },
        { key = "Quest", title = "Quest / Locked", order = 9 },
        { key = "Other", title = "Other Protected", order = 99 },
    },
    Crafting = {
        { key = "Herbs", title = "Herbs", order = 1 },
        { key = "OreStone", title = "Ore / Stone / Metal", order = 2 },
        { key = "Cloth", title = "Cloth", order = 3 },
        { key = "Leather", title = "Leather / Scales", order = 4 },
        { key = "Enchanting", title = "Enchanting", order = 5 },
        { key = "Gems", title = "Gems / Jewelcrafting", order = 6 },
        { key = "Inscription", title = "Inscription", order = 7 },
        { key = "Cooking", title = "Cooking", order = 8 },
        { key = "Engineering", title = "Engineering Parts", order = 9 },
        { key = "Optional", title = "Optional / Finishing Reagents", order = 10 },
        { key = "Reagents", title = "Other Reagents", order = 90 },
        { key = "Other", title = "Other Crafting", order = 99 },
    },
    Patron = {
        { key = "Herbs", title = "Herbs Needed", order = 1 },
        { key = "OreStone", title = "Ore / Stone Needed", order = 2 },
        { key = "Cloth", title = "Cloth Needed", order = 3 },
        { key = "Leather", title = "Leather Needed", order = 4 },
        { key = "Enchanting", title = "Enchanting Needed", order = 5 },
        { key = "Gems", title = "Gems Needed", order = 6 },
        { key = "Inscription", title = "Inscription Needed", order = 7 },
        { key = "Cooking", title = "Cooking Needed", order = 8 },
        { key = "Engineering", title = "Engineering Needed", order = 9 },
        { key = "Optional", title = "Optional / Finishing Needed", order = 10 },
        { key = "Reagents", title = "Other Reagents Needed", order = 90 },
        { key = "Other", title = "Other Patron Items", order = 99 },
    },
    Auction = {
        { key = "AuctionReady", title = "Auction Ready", order = 1 },
        { key = "VendorReady", title = "Vendor Route", order = 2 },
        { key = "NeedsPrice", title = "Needs AH Price", order = 3 },
        { key = "Gear", title = "Sell Gear", order = 4 },
        { key = "Reagents", title = "Sell Reagents", order = 5 },
        { key = "Consumables", title = "Sell Consumables", order = 6 },
        { key = "Delete", title = "Delete Workflow", order = 98 },
        { key = "Other", title = "Other Selling", order = 99 },
    },
    Sell = {
        { key = "NeedsPrice", title = "Needs AH Price", order = 1 },
        { key = "AuctionReady", title = "Auction Ready", order = 2 },
        { key = "VendorReady", title = "Vendor Route", order = 3 },
        { key = "Delete", title = "Delete Workflow", order = 98 },
        { key = "Other", title = "Other Sell Rules", order = 99 },
    },
    AuctionSell = {
        { key = "AuctionReady", title = "Auction Ready", order = 1 },
        { key = "NeedsPrice", title = "Needs AH Price", order = 2 },
        { key = "VendorReady", title = "Vendor Route", order = 3 },
        { key = "Delete", title = "Delete Workflow", order = 98 },
        { key = "Other", title = "Other Sell Queue", order = 99 },
    },
    AuctionUndercut = {
        { key = "Undercut", title = "Ready to Cancel", order = 1 },
        { key = "NeedsPrice", title = "Needs Current Price", order = 2 },
        { key = "Repost", title = "Queued to Repost", order = 3 },
        { key = "Other", title = "Other Owned Auctions", order = 99 },
    },
    AuctionBuy = {
        { key = "Herbs", title = "Buy Herbs", order = 1 },
        { key = "OreStone", title = "Buy Ore / Stone", order = 2 },
        { key = "Cloth", title = "Buy Cloth", order = 3 },
        { key = "Leather", title = "Buy Leather", order = 4 },
        { key = "Enchanting", title = "Buy Enchanting", order = 5 },
        { key = "Gems", title = "Buy Gems", order = 6 },
        { key = "Inscription", title = "Buy Inscription", order = 7 },
        { key = "Cooking", title = "Buy Cooking", order = 8 },
        { key = "Engineering", title = "Buy Engineering", order = 9 },
        { key = "Optional", title = "Buy Optional / Finishing", order = 10 },
        { key = "Reagents", title = "Buy Other Reagents", order = 90 },
        { key = "Other", title = "Buy Other Items", order = 99 },
    },
    Disenchant = {
        { key = "Weapons", title = "Weapons", order = 1 },
        { key = "Armor", title = "Armor", order = 2 },
        { key = "Jewelry", title = "Jewelry / Trinkets", order = 3 },
        { key = "Gear", title = "Other Gear", order = 4 },
        { key = "Other", title = "Other DE Candidates", order = 99 },
    },
    Warband = {
        { key = "Reagents", title = "Bank Reagents", order = 1 },
        { key = "Gear", title = "Bank Gear", order = 2 },
        { key = "Consumables", title = "Bank Consumables", order = 3 },
        { key = "Recipes", title = "Bank Recipes", order = 4 },
        { key = "Containers", title = "Bank Containers", order = 5 },
        { key = "Other", title = "Other Bank Items", order = 99 },
    },
    ManualRules = {
        { key = "SellRule", title = "SELL Rules", order = 1 },
        { key = "DERule", title = "DE Rules", order = 2 },
        { key = "BankRule", title = "BANK Rules", order = 3 },
        { key = "Other", title = "Other Manual Rules", order = 99 },
    },
}

local function ItemTextHas(text, ...)
    text = tostring(text or ""):lower()
    for index = 1, select("#", ...) do
        local needleText = tostring(select(index, ...) or ""):lower()
        if needleText ~= "" and text:find(needleText, 1, true) then return true end
    end
    return false
end

local function ItemFullSearchText(item)
    item = type(item) == "table" and item or {}
    return tostring(item.name or "") .. " " .. tostring(item.className or "") .. " " .. tostring(item.subclassName or "") .. " " .. tostring(item.groupReason or "")
end

local function CraftCacheShouldHideTeleportUtilities()
    if BearMinimum and type(BearMinimum.HasFeature) == "function" then
        return BearMinimum:HasFeature("TeleportBrowser") == true
    end
    return false
end

local function ItemLooksTeleportUtility(item)
    item = type(item) == "table" and item or {}
    local id = tonumber(item.itemID or 0) or 0
    local teleports = BearMinimum and BearMinimum.Teleports
    if id > 0 and teleports and type(teleports.IsTeleportItemID) == "function" and teleports.IsTeleportItemID(id) then
        return true
    end
    return ItemTextHas(ItemFullSearchText(item), "hearthstone", "teleport", "wormhole", "beacon", "portal")
end

local function ItemLooksGear(item)
    item = type(item) == "table" and item or {}
    if item.isGear == true or tostring(item.equipLoc or "") ~= "" then return true end
    local classID = tonumber(item.classID or -1) or -1
    return classID == 2 or classID == 4
end

local function ItemLooksReagent(item)
    item = type(item) == "table" and item or {}
    if item.isCraftingReagent == true then return true end
    return tonumber(item.classID or -1) == 7
end

local function ItemLooksConsumable(item)
    return tonumber(type(item) == "table" and item.classID or -1) == 0
end

local function ItemLooksContainer(item)
    return tonumber(type(item) == "table" and item.classID or -1) == 1
end

local function ItemLooksRecipe(item)
    return tonumber(type(item) == "table" and item.classID or -1) == 9
end

local function ItemLooksQuestOrLocked(item)
    item = type(item) == "table" and item or {}
    return item.isQuestItem == true or item.isLocked == true
end

local function ItemReagentBucketKey(item)
    local text = ItemFullSearchText(item)
    if ItemTextHas(text, "herb", "herbalism") then return "Herbs" end
    if ItemTextHas(text, "ore", "stone", "metal", "mining") then return "OreStone" end
    if ItemTextHas(text, "cloth", "tailoring") then return "Cloth" end
    if ItemTextHas(text, "leather", "hide", "scale", "skinning") then return "Leather" end
    if ItemTextHas(text, "enchant", "dust", "shard", "crystal") then return "Enchanting" end
    if ItemTextHas(text, "gem", "jewel") then return "Gems" end
    if ItemTextHas(text, "inscription", "ink", "pigment") then return "Inscription" end
    if ItemTextHas(text, "cooking", "meat", "fish") then return "Cooking" end
    if ItemTextHas(text, "engineering", "parts", "device", "explosive") then return "Engineering" end
    if ItemTextHas(text, "optional reagent", "finishing reagent", "embellishment") then return "Optional" end
    return "Reagents"
end

local function ItemGearBucketKey(item, sectionKey)
    item = type(item) == "table" and item or {}
    local equipLoc = tostring(item.equipLoc or "")
    local status = tostring(item.equipStatus or "")
    if sectionKey == "Disenchant" then
        if tonumber(item.classID or -1) == 2 then return "Weapons" end
        if equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_NECK" or equipLoc == "INVTYPE_TRINKET" then return "Jewelry" end
        if tonumber(item.classID or -1) == 4 then return "Armor" end
        return "Gear"
    end
    if sectionKey == "Keep" then
        local reason = tostring(item.groupReason or ""):lower()
        if tonumber(item.setID or 0) > 0 or reason:find("equipment set", 1, true) or reason:find("item set", 1, true) then return "SetGear" end
        if status == "SB" or item.isBound == true then return "SoulboundGear" end
        if status == "WUE" then return "WarboundGear" end
        if status == "BOE" then return "TradableGear" end
    end
    return "Gear"
end

local function ItemSellBucketKey(item)
    if CCACHE_IsDeleteWorkflowItem and CCACHE_IsDeleteWorkflowItem(item) == true then return "Delete" end
    local route = CCACHE_GetRecommendedRoute and CCACHE_GetRecommendedRoute(item) or nil
    if route == "AH" then return "AuctionReady" end
    if route == "VEND" then return "VendorReady" end
    if route == "SELL" then return "NeedsPrice" end
    if ItemLooksGear(item) then return "Gear" end
    if ItemLooksReagent(item) then return "Reagents" end
    if ItemLooksConsumable(item) then return "Consumables" end
    return "Other"
end

local function ItemManualRuleBucketKey(item)
    local action = item and item.action
    if action == "sell" then return "SellRule" end
    if action == "disenchant" then return "DERule" end
    if action == "warband" then return "BankRule" end
    return "Other"
end

local function ItemTypeGroupKey(item, sectionKey)
    item = type(item) == "table" and item or {}
    sectionKey = tostring(sectionKey or "Default")
    if sectionKey == "ManualRules" then return ItemManualRuleBucketKey(item) end
    if sectionKey == "AuctionUndercut" then
        if item.repostWorkflow == true then return "Repost" end
        if item.undercutWorkflow == true then return "Undercut" end
        if FindPendingAuctionPriceRecord(item) then return "NeedsPrice" end
        return "Other"
    end
    if sectionKey == "Auction" or sectionKey == "Sell" or sectionKey == "AuctionSell" then return ItemSellBucketKey(item) end
    if CCACHE_IsDeleteWorkflowItem and CCACHE_IsDeleteWorkflowItem(item) == true then return "Delete" end
    if ItemLooksTeleportUtility(item) then return "Travel" end
    if ItemLooksQuestOrLocked(item) then return "Quest" end
    if ItemLooksGear(item) then return ItemGearBucketKey(item, sectionKey) end
    if ItemLooksReagent(item) or sectionKey == "Crafting" or sectionKey == "Patron" or sectionKey == "AuctionBuy" then return ItemReagentBucketKey(item) end
    if ItemLooksConsumable(item) then return "Consumables" end
    if ItemLooksRecipe(item) then return "Recipes" end
    if ItemLooksContainer(item) then return "Containers" end
    return "Other"
end

local function GetTypeGroupOrder(sectionKey)
    sectionKey = tostring(sectionKey or "Default")
    return TYPE_GROUP_ORDER[sectionKey] or TYPE_GROUP_ORDER.Default
end

local function TypeGroupTitle(sectionKey, key)
    for _, info in ipairs(GetTypeGroupOrder(sectionKey)) do
        if info.key == key then return info.title end
    end
    for _, info in ipairs(TYPE_GROUP_ORDER.Default) do
        if info.key == key then return info.title end
    end
    return tostring(key or "Items")
end

local function TypeGroupSortOrder(sectionKey, key)
    for _, info in ipairs(GetTypeGroupOrder(sectionKey)) do
        if info.key == key then return tonumber(info.order or 99) or 99 end
    end
    return 99
end

local function CreateTypeSubheader(parent, offset, title, count)
    local label = CreateLabel(parent, tostring(title or "Items") .. "  " .. tostring(count or 0), "GameFontNormalSmall", "gold")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -offset)
    return offset + 18
end

local function SortItemTypeBucket(items, bucketKey)
    if type(items) ~= "table" then return end
    table.sort(items, function(a, b)
        local al = tonumber(a and a.itemLevel or 0) or 0
        local bl = tonumber(b and b.itemLevel or 0) or 0
        if tostring(bucketKey or ""):find("Gear", 1, true) and al ~= bl then return al > bl end
        local an = tostring(a and (a.name or a.itemID) or "")
        local bn = tostring(b and (b.name or b.itemID) or "")
        if an ~= bn then return an < bn end
        return tonumber(a and a.itemID or 0) < tonumber(b and b.itemID or 0)
    end)
end

local function BuildItemTypeBuckets(items, sectionKey)
    local buckets = {}
    if type(items) ~= "table" then return buckets end
    for _, item in ipairs(items) do
        if type(item) == "table" then
            local key = ItemTypeGroupKey(item, sectionKey)
            buckets[key] = buckets[key] or {}
            buckets[key][#buckets[key] + 1] = item
        end
    end
    for key, bucket in pairs(buckets) do SortItemTypeBucket(bucket, key) end
    return buckets
end

local function CountVisibleTypeBuckets(buckets, sectionKey)
    local count = 0
    local seen = {}
    for _, info in ipairs(GetTypeGroupOrder(sectionKey)) do
        local bucket = buckets[info.key]
        seen[info.key] = true
        if type(bucket) == "table" and #bucket > 0 then count = count + 1 end
    end
    for key, bucket in pairs(buckets) do
        if not seen[key] and type(bucket) == "table" and #bucket > 0 then count = count + 1 end
    end
    return count
end

local function RenderTypeBucket(parent, offset, sectionKey, key, bucket)
    if type(bucket) ~= "table" or #bucket <= 0 then return offset end
    offset = CreateTypeSubheader(parent, offset, TypeGroupTitle(sectionKey, key), #bucket)
    offset = CreateIconItemGrid(parent, bucket, offset)
    return offset + 4
end


local function SellQueueSortRank(item)
    if CCACHE_IsDeleteWorkflowItem and CCACHE_IsDeleteWorkflowItem(item) then return 90 end
    local route = CCACHE_GetRecommendedRoute and CCACHE_GetRecommendedRoute(item) or ""
    if route == "AH" then return 10 end
    if route == "SELL" then return 20 end
    return 30
end

local function CreateSection(parent, offset, title, description, count)
    local section = CreateFrame("Frame", nil, parent)
    section:SetHeight(44)
    section:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -offset)
    section:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    TrackChild(parent, section)

    local titleText = section:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    titleText:SetPoint("TOPLEFT", section, "TOPLEFT", 0, -9)
    titleText:SetText(title or "")
    titleText:SetTextColor(1, 0.82, 0, 1)

    local countText = section:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    countText:SetPoint("LEFT", titleText, "RIGHT", 8, 0)
    countText:SetText(count and ("(" .. tostring(count) .. ")") or "")

    local descText = section:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    descText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -3)
    descText:SetPoint("RIGHT", section, "RIGHT", -10, 0)
    descText:SetJustifyH("LEFT")
    descText:SetWordWrap(true)
    if descText.SetNonSpaceWrap then descText:SetNonSpaceWrap(false) end
    descText:SetText(description or "")

    AddSubtleAccentLine(section, "TOPLEFT", "TOPLEFT", 0, 0.16)
    return offset + 48
end

local function StyleSecureDisenchantButton(button, enabled)
    if not button then return end
    MakeRowBackground(button, enabled and 0.34 or 0.14)
    if button.CraftCacheBackground and button.CraftCacheBackground.SetColorTexture then
        if enabled then
            button.CraftCacheBackground:SetColorTexture(0.13, 0.10, 0.02, 0.72)
        else
            button.CraftCacheBackground:SetColorTexture(0.08, 0.08, 0.08, 0.42)
        end
    end
    local label = button.CraftCacheLabel or button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:ClearAllPoints()
    label:SetPoint("CENTER", button, "CENTER", 0, 0)
    label:SetJustifyH("CENTER")
    label:SetJustifyV("MIDDLE")
    label:SetText("Disenchant")
    if enabled then label:SetTextColor(1, 0.82, 0, 1) else label:SetTextColor(0.55, 0.55, 0.55, 1) end
    button.CraftCacheLabel = label
end

local function CreateSecureDisenchantButton(parent, enabled)
    local button = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    button:SetSize(132, 24)
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("*macrotext1", "")
    button:RegisterForClicks((GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and "LeftButtonDown" or "LeftButtonUp")
    button:EnableMouse(true)
    if enabled then button:Enable() else button:Disable() end
    StyleSecureDisenchantButton(button, enabled)
    button:SetScript("PreClick", function(self, mouseButton)
        if CCACHE_PreClickDisenchant then CCACHE_PreClickDisenchant(self, mouseButton) end
    end)
    button:SetScript("PostClick", function(self, mouseButton)
        if CCACHE_PostClickDisenchant then CCACHE_PostClickDisenchant(self, mouseButton) end
    end)
    button:SetScript("OnEnter", function(self)
        if self.CraftCacheLabel and enabled then self.CraftCacheLabel:SetTextColor(1, 1, 1, 1) end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Disenchant")
        GameTooltip:AddLine("Click once per item. CraftCache uses the first DE-routed bag icon in this section.", 1, 1, 1, true)
        if CCACHE_GetDisenchantKnowledgeStatusText then
            local status = CCACHE_GetDisenchantKnowledgeStatusText()
            GameTooltip:AddLine(status or "", 0.72, 0.72, 0.72, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        if self.CraftCacheLabel and enabled then self.CraftCacheLabel:SetTextColor(1, 0.82, 0, 1) end
        GameTooltip:Hide()
    end)
    return button
end

local function CreateDisenchantSection(parent, offset, title, description, count)
    local section = CreateFrame("Frame", nil, parent)
    section:SetHeight(58)
    section:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -offset)
    section:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    TrackChild(parent, section)

    local button = CreateSecureDisenchantButton(section, (tonumber(count or 0) or 0) > 0)
    button:SetPoint("TOPLEFT", section, "TOPLEFT", 0, -8)

    local countText = section:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    countText:SetPoint("LEFT", button, "RIGHT", 8, 0)
    countText:SetText(count and ("(" .. tostring(count) .. ")") or "")

    local desc = tostring(description or "")

    local descText = section:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    descText:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -6)
    descText:SetPoint("RIGHT", section, "RIGHT", -10, 0)
    descText:SetJustifyH("LEFT")
    descText:SetWordWrap(true)
    if descText.SetNonSpaceWrap then descText:SetNonSpaceWrap(false) end
    SetTextColor(descText, "dim")
    descText:SetText(desc)

    AddSubtleAccentLine(section, "TOPLEFT", "TOPLEFT", 0, 0.16)
    return offset + 62
end




local ICON_GRID = { W = 46, H = 46, GAP = 2, COLUMNS = 15 }


local function GetCraftCacheIconRoute(item)
    if type(item) == "table" and item.priceSkipped == true then return "NO", "red" end
    if FindPendingAuctionPriceRecord(item) then return "PRICE", "gold" end
    if CCACHE_GetRecommendedRoute then
        local route = CCACHE_GetRecommendedRoute(item)
        if route then
            if route == "KEEP" then return route, "red" end
            if route == "VEND" or route == "AH" or route == "SELL" then return route, "green" end
            if route == "DE" or route == "BANK" then return route, "gold" end
            return route, nil
        end
    end
    return nil, nil
end



local function CreateItemIconTile(parent, item, x, y)
    local selected = IsSelectedItem(item)
    local tile = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    tile:SetSize(ICON_GRID.W, ICON_GRID.H)
    tile:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    tile:RegisterForClicks("AnyDown", "AnyUp")
    tile:RegisterForDrag("LeftButton")
    PrepareCraftCacheSecureRightClick(tile, item)
    TrackChild(parent, tile)
    MakeRowBackground(tile, selected and 0.40 or 0.10)
    AddTileHoverFrame(tile)
    ApplyCraftCacheRowTint(tile, item, selected)
    SetupItemTooltip(tile, item)
    tile:EnableMouse(true)
    tile:SetScript("PreClick", function(self, button)
        if button == "RightButton" then
            if IsCraftCacheVendorOpen() then
                ClearCraftCacheSecureRightClick(self)
            else
                PrepareCraftCacheSecureRightClick(self, item)
            end
        end
    end)
    tile:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            if IsCraftCacheVendorOpen() and VendorCraftCacheIconItem(item) then return end
            return
        elseif button == "LeftButton" then
            SelectItemFromClick(item)
        end
    end)
    tile:SetScript("OnDragStart", function()
        if PickupCraftCacheIconItem(item) then
            RefreshCraftCacheAfterItemCursorAction()
        end
    end)
    tile:SetScript("OnReceiveDrag", function()
        if PickupCraftCacheIconItem(item) then
            RefreshCraftCacheAfterItemCursorAction()
        end
    end)
    tile:SetScript("PostClick", function(_, button)
        if button == "RightButton" then
            RefreshCraftCacheAfterItemCursorAction()
        end
    end)

    local icon = tile:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("CENTER", tile, "CENTER", 0, 0)
    icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    AddItemQualityBorder(tile, icon, item)
    AddGearIconLabels(tile, icon, item)

    local count = tonumber(item.count or 1) or 1
    if count > 1 then
        local countText = tile:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        countText:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
        countText:SetText(tostring(count))
    end

    if selected then
        local top = tile:CreateTexture(nil, "OVERLAY")
        top:SetTexture(ROW_TEXTURE)
        top:SetPoint("TOPLEFT", tile, "TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", tile, "TOPRIGHT", 0, 0)
        top:SetHeight(2)
        top:SetColorTexture(1, 0.82, 0, 1)

        local bottom = tile:CreateTexture(nil, "OVERLAY")
        bottom:SetTexture(ROW_TEXTURE)
        bottom:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 0, 0)
        bottom:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", 0, 0)
        bottom:SetHeight(2)
        bottom:SetColorTexture(1, 0.82, 0, 1)
    end
end

local function GetSmartIconDisplayItems(items)
    local display = {}
    if type(items) ~= "table" then return display end
    for _, item in ipairs(items) do display[#display + 1] = item end
    if CCACHE_SortSmartDisplayItems then CCACHE_SortSmartDisplayItems(display) end
    return display
end

local function GetIconGridColumns(parent)
    local available = UI.GetContentTextWidth(parent, 700)
    local columns = math.floor((available + ICON_GRID.GAP) / (ICON_GRID.W + ICON_GRID.GAP))
    if columns < 1 then columns = 1 end
    if columns > ICON_GRID.COLUMNS then columns = ICON_GRID.COLUMNS end
    return columns
end

CreateIconItemGrid = function(parent, items, offset)
    if type(items) ~= "table" or #items <= 0 then return offset end
    local displayItems = GetSmartIconDisplayItems(items)
    local columns = GetIconGridColumns(parent)
    for index, item in ipairs(displayItems) do
        local zero = index - 1
        local col = zero % columns
        local row = math.floor(zero / columns)
        local x = col * (ICON_GRID.W + ICON_GRID.GAP)
        local y = offset + row * (ICON_GRID.H + ICON_GRID.GAP)
        CreateItemIconTile(parent, item, x, y)
    end

    local rows = math.ceil(#displayItems / columns)
    return offset + (rows * ICON_GRID.H) + math.max(0, rows - 1) * ICON_GRID.GAP + 10
end



local BANK_GRID = { W = 46, H = 46, GAP = 2, COLUMNS = 15 }

local function GetBankMoveSelectionKey(item)
    if type(item) ~= "table" then return nil end
    local source = tostring(item.sourceLabel or "")
    local bag = item.bag
    if bag == nil then bag = item.containerID end
    local slot = item.slot or item.bankSlot
    local tab = item.bankTab
    return table.concat({
        "bankmove",
        source,
        tostring(bag or ""),
        tostring(slot or ""),
        tostring(tab or ""),
        tostring(item.itemID or item.link or item.name or ""),
        tostring(tonumber(item.itemLevel or 0) or 0),
    }, ":")
end

local function EnsureBankMoveSelectionMap()
    if not panel then return nil end
    panel.bankMoveItems = panel.bankMoveItems or {}
    return panel.bankMoveItems
end

local function IsBankMoveSelected(item)
    local key = GetBankMoveSelectionKey(item)
    if not key or not panel then return false end
    if panel.bankMoveItems and panel.bankMoveItems[key] then return true end
    return panel.bankMoveItemKey == key
end

local function AddBankMoveSelection(item)
    if not panel or type(item) ~= "table" then return end
    local key = GetBankMoveSelectionKey(item)
    local map = EnsureBankMoveSelectionMap()
    if not key or not map then return end
    map[key] = item
    panel.bankMoveItem = item
    panel.bankMoveItemKey = key
end

local function ToggleBankMoveSelection(item)
    if not panel or type(item) ~= "table" then return end
    local key = GetBankMoveSelectionKey(item)
    local map = EnsureBankMoveSelectionMap()
    if not key or not map then return end
    if map[key] then
        map[key] = nil
        if panel.bankMoveItemKey == key then
            panel.bankMoveItem = nil
            panel.bankMoveItemKey = nil
            for selectedKey, selectedItem in pairs(map) do
                panel.bankMoveItemKey = selectedKey
                panel.bankMoveItem = selectedItem
                break
            end
        end
    else
        AddBankMoveSelection(item)
    end
end

local function SelectBankMoveItem(item)
    if not panel or type(item) ~= "table" then return end
    if IsShiftKeyDown and IsShiftKeyDown() then
        ToggleBankMoveSelection(item)
    else
        panel.bankMoveItems = {}
        AddBankMoveSelection(item)
    end
    RefreshPanel(true)
end

local function GetSelectedBankMoveItems()
    local list = {}
    if panel and panel.bankMoveItems then
        for _, item in pairs(panel.bankMoveItems) do
            if type(item) == "table" then list[#list + 1] = item end
        end
    end
    if #list == 0 and panel and type(panel.bankMoveItem) == "table" then
        list[1] = panel.bankMoveItem
    end
    table.sort(list, function(a, b)
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)
    return list
end

local function ClearBankMoveSelection()
    if not panel then return end
    panel.bankMoveItem = nil
    panel.bankMoveItemKey = nil
    panel.bankMoveItems = {}
end

local pendingBankPanelRefresh = false
local pendingBankPanelKeepSelection = false
local function RefreshBankPanelSoon(keepSelection)
    pendingBankPanelKeepSelection = pendingBankPanelKeepSelection or keepSelection == true
    if pendingBankPanelRefresh then return end
    pendingBankPanelRefresh = true

    local function RunBankPanelRefresh()
        pendingBankPanelRefresh = false
        local keepSelectionNow = pendingBankPanelKeepSelection == true
        pendingBankPanelKeepSelection = false
        if keepSelectionNow ~= true then ClearBankMoveSelection() end
        RefreshPanel(true)
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.18, RunBankPanelRefresh)
    else
        RunBankPanelRefresh()
    end
end

local function SetupBankMoveTooltip(frame, item)
    if not frame or type(item) ~= "table" then return end
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function(self)
        SetTileHoverShown(self, true)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if item.link then
            GameTooltip:SetHyperlink(item.link)
        else
            GameTooltip:SetText(tostring(item.name or "Bank item"), 1, 1, 1)
        end
        if CCACHE_AddEquipmentSetTooltipLines then CCACHE_AddEquipmentSetTooltipLines(item) end
        local route = CCACHE_GetRecommendedRoute and CCACHE_GetRecommendedRoute(item) or nil
        AddRoutePriceTooltipLines(item, route)
        -- Keep bank item tooltips compact: the bank panel already shows selection and movement instructions above the action buttons.
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function(self)
        SetTileHoverShown(self, false)
        GameTooltip:Hide()
    end)
end

local function CreateReadOnlyBankTile(parent, item, x, y)
    local selected = IsBankMoveSelected(item)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetSize(BANK_GRID.W, BANK_GRID.H)
    tile:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    tile:RegisterForClicks("LeftButtonUp")
    TrackChild(parent, tile)
    MakeRowBackground(tile, selected and 0.40 or 0.10)
    AddTileHoverFrame(tile)
    SetupBankMoveTooltip(tile, item)
    tile:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then SelectBankMoveItem(item) end
    end)

    local icon = tile:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("CENTER", tile, "CENTER", 0, 0)
    icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    AddItemQualityBorder(tile, icon, item)
    AddGearIconLabels(tile, icon, item)

    local count = tonumber(item.count or 1) or 1
    if count > 1 then
        local countText = tile:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        countText:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
        countText:SetText(tostring(count))
    end


    if selected then
        local top = tile:CreateTexture(nil, "OVERLAY")
        top:SetTexture(ROW_TEXTURE)
        top:SetPoint("TOPLEFT", tile, "TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", tile, "TOPRIGHT", 0, 0)
        top:SetHeight(2)
        top:SetColorTexture(1, 0.82, 0, 1)
        local bottom = tile:CreateTexture(nil, "OVERLAY")
        bottom:SetTexture(ROW_TEXTURE)
        bottom:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 0, 0)
        bottom:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", 0, 0)
        bottom:SetHeight(2)
        bottom:SetColorTexture(1, 0.82, 0, 1)
    end
end

local function GetBankGridColumns(parent)
    local available = UI.GetContentTextWidth(parent, 700)
    local columns = math.floor((available + BANK_GRID.GAP) / (BANK_GRID.W + BANK_GRID.GAP))
    if columns < 1 then columns = 1 end
    if columns > BANK_GRID.COLUMNS then columns = BANK_GRID.COLUMNS end
    return columns
end

local function CreateReadOnlyBankItemGrid(parent, items, offset)
    if type(items) ~= "table" or #items <= 0 then return offset end
    local columns = GetBankGridColumns(parent)
    for index, item in ipairs(items) do
        local zero = index - 1
        local col = zero % columns
        local row = math.floor(zero / columns)
        local x = col * (BANK_GRID.W + BANK_GRID.GAP)
        local y = offset + row * (BANK_GRID.H + BANK_GRID.GAP)
        CreateReadOnlyBankTile(parent, item, x, y)
    end

    local rows = math.ceil(#items / columns)
    return offset + (rows * BANK_GRID.H) + math.max(0, rows - 1) * BANK_GRID.GAP + 10
end

local function BuildAuctionBuyIconItems(entries)
    local items = {}
    if type(entries) ~= "table" then return items end
    for _, entry in ipairs(entries) do
        items[#items + 1] = BuildAuctionBuySelection(entry)
    end
    return items
end

local BANK_MONEY_ACTIONS = {
    { key = "target", label = "Set Target" },
    { key = "deposit", label = "Deposit" },
    { key = "withdraw", label = "Withdraw" },
}

local function BankMoneyActionLabel(key)
    key = tostring(key or "target")
    for _, action in ipairs(BANK_MONEY_ACTIONS) do
        if action.key == key then return action.label end
    end
    return "Set Target"
end

local function GetBankMoneyAction()
    if not panel then return "target" end
    local action = tostring(panel.bankMoneyAction or "target")
    if action ~= "target" and action ~= "deposit" and action ~= "withdraw" then action = "target" end
    panel.bankMoneyAction = action
    return action
end

local BANK_HEADER = {
    MONEY_CONTROL_WIDTH = 124,
    GOLD_INPUT_WIDTH = 110,
    DROPDOWN_VISIBLE_LEFT_INSET = 24,
    DROPDOWN_VISIBLE_BOTTOM_INSET = 7,
    BUTTON_BOTTOM_OFFSET = 9,
    TOP_ROW_BOTTOM_OFFSET = 46,
}

local function CreateBankMoneyActionDropdown(parent)
    if UIDropDownMenu_Initialize and UIDropDownMenu_SetWidth and UIDropDownMenu_SetText and UIDropDownMenu_AddButton then
        local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
        dropdown:SetSize(BANK_HEADER.MONEY_CONTROL_WIDTH, 24)
        UIDropDownMenu_SetWidth(dropdown, BANK_HEADER.MONEY_CONTROL_WIDTH - 36)
        UIDropDownMenu_SetText(dropdown, BankMoneyActionLabel(GetBankMoneyAction()))
        UIDropDownMenu_Initialize(dropdown, function(_, level)
            if level ~= 1 then return end
            for _, action in ipairs(BANK_MONEY_ACTIONS) do
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                info.text = action.label
                info.checked = GetBankMoneyAction() == action.key
                info.func = function()
                    if not panel then return end
                    panel.bankMoneyAction = action.key
                    if UIDropDownMenu_SetText then UIDropDownMenu_SetText(dropdown, action.label) end
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    RefreshPanel(true)
                end
                UIDropDownMenu_AddButton(info, level)
            end
        end)
        return TrackChild(parent, dropdown)
    end

    local button = CreateButton(parent, BankMoneyActionLabel(GetBankMoneyAction()) .. "  \226\150\190", 118, 22, function(self)
        if not panel then return end
        local current = GetBankMoneyAction()
        local nextAction = current == "target" and "deposit" or (current == "deposit" and "withdraw" or "target")
        panel.bankMoneyAction = nextAction
        RefreshPanel(true)
    end)
    return button
end

local function FormatGoldRecapMoney(formatter, value)
    if type(formatter) == "function" then return formatter(value or 0) end
    return tostring(value or 0) .. "c"
end

local function CreateBankGoldRecap(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(168, 58)
    TrackChild(parent, frame)

    local preview = CCACHE_GetLedgerPreview and CCACHE_GetLedgerPreview() or nil
    local summary = CCACHE_GetGoldSummary and CCACHE_GetGoldSummary() or nil
    local moneyText = preview and preview.moneyText or CCACHE_FormatMoney
    local total = summary and tonumber(summary.total or 0) or 0
    local warband = summary and tonumber(summary.warband or 0) or 0
    local hasWarband = summary and summary.hasWarband == true
    local currentKey = summary and summary.currentKey
    local otherToons = 0
    if summary and type(summary.characters) == "table" then
        for _, record in ipairs(summary.characters) do
            if type(record) == "table" and tostring(record.key or "") ~= tostring(currentKey or "") then
                otherToons = otherToons + (tonumber(record.money or 0) or 0)
            end
        end
    end
    local target = preview and preview.target or (CCACHE_GetLedgerTargetCopper and CCACHE_GetLedgerTargetCopper() or nil)

    local rows = {
        { label = "Total Gold", value = FormatGoldRecapMoney(moneyText, total) },
        { label = "Warband", value = hasWarband and FormatGoldRecapMoney(moneyText, warband) or "--" },
        { label = "Other Toons", value = FormatGoldRecapMoney(moneyText, otherToons) },
        { label = "Target", value = target and FormatGoldRecapMoney(moneyText, target) or "--" },
    }

    for index, row in ipairs(rows) do
        local label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        label:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -((index - 1) * 14))
        label:SetWidth(72)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetText(row.label .. ":")
        SetTextColor(label, index == 1 and "gold" or "dim")

        local value = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        value:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -((index - 1) * 14))
        value:SetWidth(96)
        value:SetJustifyH("RIGHT")
        value:SetWordWrap(false)
        value:SetText(row.value)
        SetTextColor(value, index == 1 and "gold" or nil)
    end

    return frame
end

local function SaveLedgerGoldOnlyInput(input)
    if not input or not CCACHE_SetLedgerTargetFromText then return false, "Ledger target is unavailable." end
    local ok, message = CCACHE_SetLedgerTargetFromText(tostring(input:GetCopper() or 0) .. "c")
    return ok, message
end

local function RunBankTopMoneyAction(input)
    local action = GetBankMoneyAction()
    local ok, message
    if action == "target" then
        ok, message = SaveLedgerGoldOnlyInput(input)
        if ok then
            if input and input.SetCopper then input:SetCopper(0) end
            message = "Ledger target set."
            if CCACHE_IsBankOpen and CCACHE_IsBankOpen() and CCACHE_BalanceLedger then
                local balanceOK, balanceMessage = CCACHE_BalanceLedger()
                message = balanceMessage or (balanceOK and "Ledger balanced." or message)
            end
        end
    elseif action == "deposit" and CCACHE_DepositWarbandBankMoney then
        ok, message = CCACHE_DepositWarbandBankMoney(input and input:GetCopper() or 0)
        if ok and input and input.SetCopper then input:SetCopper(0) end
    elseif action == "withdraw" and CCACHE_WithdrawWarbandBankMoney then
        ok, message = CCACHE_WithdrawWarbandBankMoney(input and input:GetCopper() or 0)
        if ok and input and input.SetCopper then input:SetCopper(0) end
    else
        ok, message = false, "Bank gold action is unavailable."
    end
    if CCACHE_Print then CCACHE_Print(message or (ok and "Bank gold action complete." or "Bank gold action failed.")) end
    if BearMinimum_OrderScout_RefreshGoldTracker then BearMinimum_OrderScout_RefreshGoldTracker() end
    RefreshPanel(true)
end

local function CreateBankActionBar(parent, offset)
    local selectedList = GetSelectedBankMoveItems()
    local selectedCount = #selectedList
    local hasSelection = selectedCount > 0
    local withdrawableCount = 0
    local transferableCount = 0
    for _, item in ipairs(selectedList) do
        local source = tostring(type(item) == "table" and item.sourceLabel or "")
        if source == "Personal Bank" or source == "Reagent Bank" or source == "Warband Bank" then
            withdrawableCount = withdrawableCount + 1
        end
        if source == "Personal Bank" or source == "Warband Bank" then
            transferableCount = transferableCount + 1
        end
    end

    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(72)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -offset)
    bar:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    TrackChild(parent, bar)
    MakeRowBackground(bar, 0.15)
    AddSubtleAccentLine(bar, "TOPLEFT", "TOPLEFT", -1, 0.20)

    local recap = CreateBankGoldRecap(bar)
    recap:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -4, -6)

    local confirm = CreateButton(bar, "Confirm", 94, 22, function()
        RunBankTopMoneyAction(bar.moneyInput)
    end)
    confirm:SetPoint("BOTTOMRIGHT", recap, "BOTTOMLEFT", -12, 1)

    local dropdown = CreateBankMoneyActionDropdown(bar)
    dropdown:SetPoint("BOTTOMRIGHT", confirm, "BOTTOMLEFT", -8, -BANK_HEADER.DROPDOWN_VISIBLE_BOTTOM_INSET)

    local initial = 0
    local moneyInput = CreateGoldOnlyInput(bar, initial, function(self)
        RunBankTopMoneyAction(self:GetParent())
    end, BANK_HEADER.GOLD_INPUT_WIDTH)
    bar.moneyInput = moneyInput
    moneyInput:SetPoint("BOTTOMLEFT", dropdown, "BOTTOMLEFT", BANK_HEADER.DROPDOWN_VISIBLE_LEFT_INSET, BANK_HEADER.TOP_ROW_BOTTOM_OFFSET - (BANK_HEADER.BUTTON_BOTTOM_OFFSET - BANK_HEADER.DROPDOWN_VISIBLE_BOTTOM_INSET))

    local help = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 8, BANK_HEADER.TOP_ROW_BOTTOM_OFFSET)
    help:SetPoint("RIGHT", moneyInput, "LEFT", -10, 0)
    help:SetJustifyH("LEFT")
    help:SetWordWrap(false)
    help:SetText("Click an icon to select. Shift-click multiple icons.")

    local withdraw = CreateButton(bar, "Withdraw", 92, 22, function()
        local items = GetSelectedBankMoveItems()
        local ok, message = false, "Select one or more Bank items first."
        if CCACHE_MoveBankItems then
            ok, message = CCACHE_MoveBankItems(items)
        elseif #items == 1 and CCACHE_MoveBankItem then
            local source = tostring(type(items[1]) == "table" and items[1].sourceLabel or "")
            if source == "Personal Bank" or source == "Reagent Bank" then ok, message = CCACHE_MoveBankItem(items[1]) end
        end
        if CCACHE_Print then CCACHE_Print(message or (ok and "Withdrawing selected bank items." or "Unable to withdraw selected bank items.")) end
        if ok then ClearBankMoveSelection() end
        RefreshBankPanelSoon(false)
    end)
    withdraw:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 8, 9)

    local moveBank = CreateButton(bar, "Transfer", 92, 22, function()
        local items = GetSelectedBankMoveItems()
        local ok, message = false, "Select one or more Personal/Warband Bank items first."
        if CCACHE_TransferBankItems then ok, message = CCACHE_TransferBankItems(items) end
        if CCACHE_Print then CCACHE_Print(message or (ok and "Moving selected bank items." or "Unable to move selected bank items.")) end
        if ok then ClearBankMoveSelection() end
        RefreshBankPanelSoon(false)
    end)
    moveBank:SetPoint("LEFT", withdraw, "RIGHT", 8, 0)

    local clear = CreateButton(bar, "Clear", 92, 22, function()
        ClearBankMoveSelection()
        RefreshPanel(true)
    end)
    clear:SetPoint("LEFT", moveBank, "RIGHT", 8, 0)

    local name = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    name:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -1)
    name:SetPoint("RIGHT", moneyInput, "LEFT", -14, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)

    if selectedCount > 1 then
        name:SetText(tostring(selectedCount) .. " bank items selected.")
    elseif selectedCount == 1 then
        local selected = selectedList[1]
        name:SetText((selected.link or selected.name or "Selected bank item") .. "  x" .. tostring(selected.count or 1))
    else
        name:SetText("No bank item selected.")
        SetTextColor(name, "dim")
    end

    local bankCounterText, warbandCounterText = PanelData.BankCounterLines()
    local warbandCounter = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    warbandCounter:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, BANK_HEADER.TOP_ROW_BOTTOM_OFFSET)
    warbandCounter:SetPoint("LEFT", confirm, "LEFT", 0, 0)
    warbandCounter:SetWidth(110)
    warbandCounter:SetJustifyH("LEFT")
    warbandCounter:SetWordWrap(false)
    warbandCounter:SetText(warbandCounterText)
    warbandCounter:SetTextColor(1, 0.82, 0, 1)

    local counter = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    counter:SetPoint("BOTTOMLEFT", warbandCounter, "TOPLEFT", 0, 1)
    counter:SetWidth(110)
    counter:SetJustifyH("LEFT")
    counter:SetWordWrap(false)
    counter:SetText(bankCounterText)
    counter:SetTextColor(1, 0.82, 0, 1)

    if withdrawableCount <= 0 then withdraw:Disable() end
    if transferableCount <= 0 then moveBank:Disable() end
    if not hasSelection then clear:Disable() end

    return offset + 76
end

local function CreateSelectedActionBar(parent, offset)
    local selected = GetSelectedItem()
    local selectedList = GetSelectedItemList()
    local selectedCount = #selectedList
    local hasItem = selectedCount > 0
    local hasItemID = hasItem and selected and selected.itemID ~= nil

    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(66)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -offset)
    bar:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    TrackChild(parent, bar)
    MakeRowBackground(bar, 0.15)
    AddSubtleAccentLine(bar, "TOPLEFT", "TOPLEFT", -1, 0.20)

    local enabledCheck = CreateCheck(bar, "Enable CraftCache", CCACHE_IsEnabled and CCACHE_IsEnabled() == true, function(value)
        if CCACHE_SetEnabled then CCACHE_SetEnabled(value == true) end
    end)
    enabledCheck:SetPoint("TOPLEFT", bar, "TOPLEFT", 6, -2)
    if enabledCheck.Text then
        enabledCheck.Text:SetTextColor(1, 0.82, 0, 1)
        if enabledCheck.Text.SetFontObject then enabledCheck.Text:SetFontObject(GameFontNormalSmall) end
    end

    local bagCounter = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    bagCounter:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -10, -5)
    bagCounter:SetJustifyH("RIGHT")
    bagCounter:SetWordWrap(false)
    local bagText, bagsFull = PanelData.BagCounterText()
    bagCounter:SetText(bagText or "")
    if bagsFull then
        if bagCounter.SetFont then bagCounter:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE") end
        bagCounter:SetTextColor(1, 0.05, 0.05, 1)
    else
        bagCounter:SetTextColor(1, 0.82, 0, 1)
    end

    local enchantingKP = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    enchantingKP:SetPoint("TOPRIGHT", bagCounter, "BOTTOMRIGHT", 0, -2)
    enchantingKP:SetJustifyH("RIGHT")
    enchantingKP:SetWordWrap(false)
    enchantingKP:SetText(PanelData.EnchantingKPText() or "")
    enchantingKP:SetTextColor(0.86, 0.74, 0.42, 1)

    local name = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    name:SetPoint("LEFT", enabledCheck.Text or enabledCheck, "RIGHT", 26, 0)
    name:SetPoint("RIGHT", bagCounter, "LEFT", -16, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)

    local current = bar:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    current:SetPoint("TOPLEFT", enabledCheck, "BOTTOMLEFT", 2, -5)
    current:SetPoint("RIGHT", bar, "RIGHT", -12, 0)
    current:SetJustifyH("LEFT")
    current:SetWordWrap(false)

    if selectedCount > 1 then
        name:SetText("Shift-click icons to add/remove selections.")
        current:SetText("Action buttons apply to all selected items.")
    elseif hasItem then
        name:SetText((selected.link or selected.name or "Unknown Item") .. "  x" .. tostring(selected.count or 1))
        current:SetText("Current: " .. GetCurrentDecisionText(selected) .. "  •  " .. GetItemValueText(selected))
    else
        name:SetText("Click an icon to select. Shift-click multiple icons.")
        current:SetText("No item selected.")
    end

    local function apply(action)
        local items = GetSelectedItemList()
        if #items <= 0 then
            CCACHE_Print("Select an item first.")
            return
        end

        local shouldRunBankDeposit = action == "warband"

        for _, item in ipairs(items) do
            if item.itemID then
                if action == nil or action == "" or action == "auto" then
                    CCACHE_SetItemAction(item.itemID, nil, item)
                    if CCACHE_IsProtected(item.itemID, item) then CCACHE_RemoveProtected(item.itemID, item) end
                elseif action == "protect" then
                    if CCACHE_IsProtected(item.itemID, item) then
                        CCACHE_RemoveProtected(item.itemID, item)
                    else
                        CCACHE_AddProtected(item.itemID, item.link, item.name, item.texture, item)
                        CCACHE_SetItemAction(item.itemID, nil, item)
                    end
                else
                    if action == "disenchant" and not PanelData.ItemCanUseDisenchantRoute(item) then
                        if CCACHE_Print then CCACHE_Print("DE was not applied because this item is not disenchantable: " .. tostring(item.link or item.name or item.itemID)) end
                    else
                        if CCACHE_IsProtected(item.itemID, item) then CCACHE_RemoveProtected(item.itemID, item) end
                        CCACHE_SetItemAction(item.itemID, action, item)
                    end
                end
            end
        end

        if shouldRunBankDeposit and CCACHE_IsBankOpen and CCACHE_IsBankOpen() and CCACHE_RunBankRouteDepositNow then
            local function runBankDeposit()
                if CCACHE_IsBankOpen and CCACHE_IsBankOpen() and CCACHE_RunBankRouteDepositNow then
                    CCACHE_RunBankRouteDepositNow("BANK route applied while bank is open")
                end
            end
            if C_Timer and C_Timer.After then C_Timer.After(0.08, runBankDeposit) else runBankDeposit() end
        end

        RefreshPanel(true)
    end

    local auto = CreateButton(bar, "AUTO", 56, 22, function() apply(nil) end)
    auto:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 8, 4)

    local protect = CreateButton(bar, hasItemID and selectedCount == 1 and (CCACHE_IsProtected(selected.itemID, selected) and "UNKEEP" or "KEEP") or "KEEP", 78, 22, function() apply("protect") end)
    protect:SetPoint("LEFT", auto, "RIGHT", 6, 0)

    local sell = CreateButton(bar, "SELL", 56, 22, function() apply("sell") end)
    sell:SetPoint("LEFT", protect, "RIGHT", 6, 0)

    local disenchant
    if PanelData.PlayerCanUseDisenchantRoute() then
        disenchant = CreateButton(bar, "DE", 50, 22, function() apply("disenchant") end)
        disenchant:SetPoint("LEFT", sell, "RIGHT", 6, 0)
    end

    local bank = CreateButton(bar, "BANK", 58, 22, function() apply("warband") end)
    if disenchant then
        bank:SetPoint("LEFT", disenchant, "RIGHT", 6, 0)
    else
        bank:SetPoint("LEFT", sell, "RIGHT", 6, 0)
    end

    local rulesButton = CreateButton(bar, panel and panel.rulesDrawerOpen and "Hide Rules" or "Rules", 86, 22, function()
        if not panel then return end
        panel.rulesDrawerOpen = not panel.rulesDrawerOpen
        RefreshPanel(false)
    end)
    rulesButton:SetPoint("LEFT", bank, "RIGHT", 6, 0)

    local clear = CreateButton(bar, "Clear", 58, 22, function()
        ClearMultiSelection()
        if panel then
            panel.selectedItem = nil
            panel.selectedItemKey = nil
        end
        RefreshPanel(true)
    end)
    clear:SetPoint("LEFT", rulesButton, "RIGHT", 6, 0)

    if not hasItemID then
        auto:Disable()
        protect:Disable()
        sell:Disable()
        if disenchant then disenchant:Disable() end
        bank:Disable()
        clear:Disable()
    elseif disenchant and not PanelData.SelectionCanUseDisenchantRoute(selectedList) then
        disenchant:Disable()
    end

    return offset + 72
end

local function AddBagDisplayItems(target, items)
    if type(target) ~= "table" or type(items) ~= "table" then return end
    for _, item in ipairs(items) do target[#target + 1] = item end
end

local function BuildFilteredKeepBagItems(items)
    local filtered = {}
    if type(items) ~= "table" then return filtered end

    -- Only hide teleport/hearthstone utilities from CraftCache's Keep bag grid when
    -- the combined dev build is actively providing a dedicated teleport browser.
    -- Public BearMinimum releases keep these items visible.
    if not CraftCacheShouldHideTeleportUtilities() then
        for _, item in ipairs(items) do filtered[#filtered + 1] = item end
        return filtered
    end

    for _, item in ipairs(items) do
        local hideTeleport = ItemLooksTeleportUtility(item)
        if not hideTeleport and CCACHE_IsAutoProtectedItem then
            local ok, protected, reason = pcall(CCACHE_IsAutoProtectedItem, item)
            if ok and protected == true then
                reason = tostring(reason or ""):lower()
                hideTeleport = reason:find("teleport", 1, true) or reason:find("hearthstone", 1, true)
            end
        end
        if not hideTeleport then filtered[#filtered + 1] = item end
    end
    return filtered
end

local function BuildBagDisplayBuckets(scan)
    local buckets = { bags = {}, selling = {}, removal = {}, bank = {}, keep = {}, disenchant = {} }
    local groups = type(scan) == "table" and scan.groups or nil
    if type(groups) ~= "table" then return buckets end

    local handled = {
        Auction = true,
        Vendor = true,
        Sell = true,
        Warband = true,
        Keep = true,
        Disenchant = true,
    }

    AddBagDisplayItems(buckets.selling, groups.Auction)
    AddBagDisplayItems(buckets.selling, groups.Vendor)
    for _, item in ipairs(type(groups.Sell) == "table" and groups.Sell or {}) do
        if IsCraftCacheDeleteWorkflowItem(item) then
            buckets.removal[#buckets.removal + 1] = item
        else
            buckets.selling[#buckets.selling + 1] = item
        end
    end
    AddBagDisplayItems(buckets.bank, groups.Warband)
    AddBagDisplayItems(buckets.keep, BuildFilteredKeepBagItems(groups.Keep))
    AddBagDisplayItems(buckets.disenchant, groups.Disenchant)

    for key, items in pairs(groups) do
        if not handled[key] then AddBagDisplayItems(buckets.bags, items) end
    end

    return buckets
end

local function RenderNamedBagSection(content, offset, key, title, description, items)
    local count = type(items) == "table" and #items or 0
    if count <= 0 then return offset end
    if key == "Disenchant" then
        offset = CreateDisenchantSection(content, offset, title, description, count)
    else
        offset = CreateSection(content, offset, title, description, count)
    end
    offset = CreateIconItemGrid(content, items, offset)
    return offset + 8
end

local function RenderBags(content)
    local scan = CCACHE_ScanBags and CCACHE_ScanBags() or { items = {}, groups = {}, count = 0 }
    local buckets = BuildBagDisplayBuckets(scan)
    local offset = 0

    if #buckets.bags > 0 then
        offset = CreateIconItemGrid(content, buckets.bags, offset) + 8
    end

    offset = RenderNamedBagSection(content, offset, "Auction", "Selling", "Items CraftCache can route through Auction House or vendor handling.", buckets.selling)
    offset = RenderNamedBagSection(content, offset, "Remove", "Delete / Remove", "Manual SELL items with no safe AH/vendor route. Use CraftCache > Auction > Delete Item to remove them.", buckets.removal)
    offset = RenderNamedBagSection(content, offset, "Warband", "Bank", "BANK route items marked for bank/account storage handling.", buckets.bank)
    offset = RenderNamedBagSection(content, offset, "Keep", "Keep / Protected", "KEEP route items protected from selling, vendoring, and disenchanting.", buckets.keep)
    offset = RenderNamedBagSection(content, offset, "Disenchant", "Disenchant", "DE-routed bag gear handled by the CraftCache per-click disenchant queue.", buckets.disenchant)

    content:SetHeight(math.max(offset + 40, 520))
end




local function AddRouteQueueItems(routeBuckets, items)
    if type(routeBuckets) ~= "table" or type(items) ~= "table" then return end
    for _, item in ipairs(items) do
        if type(item) == "table" then
            local route = CCACHE_GetRecommendedRoute and CCACHE_GetRecommendedRoute(item) or nil
            if route == "VEND" or route == "AH" or route == "SELL" or route == "DE" or route == "BANK" then
                routeBuckets[route] = routeBuckets[route] or {}
                routeBuckets[route][#routeBuckets[route] + 1] = item
            end
        end
    end
end

local function BuildRouteQueueBuckets(scan)
    scan = type(scan) == "table" and scan or {}
    local buckets = { VEND = {}, AH = {}, SELL = {}, DE = {}, BANK = {} }

    -- Build route queues from every scanned bag item, not only from the visible
    -- display bucket. Patron-tied items can still be manually routed to AH/SELL
    -- after the buy list is covered, and those must be available to Auction > Sell.
    AddRouteQueueItems(buckets, scan.items)

    return buckets
end




local function AddAuctionSectionItems(target, items)
    if type(target) ~= "table" or type(items) ~= "table" then return end
    for _, item in ipairs(items) do
        if type(item) == "table" then
            local adjusted = item
            if CCACHE_AdjustAuctionSellItemForRecentPosts then adjusted = CCACHE_AdjustAuctionSellItemForRecentPosts(item) end
            if type(adjusted) == "table" and not (type(CCACHE_AuctionSellItemSkipped) == "function" and CCACHE_AuctionSellItemSkipped(adjusted)) then target[#target + 1] = adjusted end
        end
    end
end

local function BuildAuctionSellSectionItems(ahItems, pendingSellItems)
    local items = {}
    AddAuctionSectionItems(items, ahItems)
    AddAuctionSectionItems(items, pendingSellItems)
    table.sort(items, function(a, b)
        local ar = SellQueueSortRank(a)
        local br = SellQueueSortRank(b)
        if ar ~= br then return ar < br end
        local at = ItemTypeGroupKey(a, "AuctionSell")
        local bt = ItemTypeGroupKey(b, "AuctionSell")
        local ao = TypeGroupSortOrder("AuctionSell", at)
        local bo = TypeGroupSortOrder("AuctionSell", bt)
        if ao ~= bo then return ao < bo end
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)
    return items
end

local function SellPreviewCount(item)
    if type(item) ~= "table" then return 0 end
    local count = tonumber(item.count or item.quantity or 0) or 0
    if count < 1 then count = 1 end
    return count
end

local function BuildAuctionSellPreview(sellItems)
    local preview = { total = 0, ready = 0, missingPrice = 0, blocked = 0, estimatedValue = 0, next = nil }
    if type(sellItems) ~= "table" then return preview end

    for _, item in ipairs(sellItems) do
        if type(item) == "table" then
            preview.total = preview.total + 1
            local deleteReady = CCACHE_IsDeleteWorkflowItem and CCACHE_IsDeleteWorkflowItem(item) == true
            local blocked = false
            if item.itemID and CCACHE_IsProtected and CCACHE_IsProtected(item.itemID, item) then
                blocked = true
            elseif not deleteReady and CCACHE_IsItemAuctionable then
                local okAuction, canAuction = pcall(CCACHE_IsItemAuctionable, item)
                if okAuction and canAuction ~= true then blocked = true end
            end

            if blocked then
                preview.blocked = preview.blocked + 1
            else
                if deleteReady then
                    local count = SellPreviewCount(item)
                    local row = {
                        itemID = item.itemID,
                        name = item.name,
                        link = item.link,
                        texture = item.texture,
                        quantity = count,
                        price = 0,
                        total = 0,
                        itemLevel = item.itemLevel,
                        deleteWorkflow = true,
                    }
                    preview.ready = preview.ready + 1
                    if not preview.next then preview.next = row end
                else
                    local info = CCACHE_ReadAuctionPriceInfo and CCACHE_ReadAuctionPriceInfo(item.itemID, item.name, item.itemLevel) or nil
                    local price = type(info) == "table" and tonumber(info.price or 0) or 0
                    local readyPrice = type(info) == "table" and info.hasPrice == true and price > 0
                    if readyPrice and CCACHE_AuctionPriceReadyForDecision then readyPrice = CCACHE_AuctionPriceReadyForDecision(item.itemID, item.name, item.itemLevel) == true end
                    if readyPrice then
                        local count = SellPreviewCount(item)
                        local lastPrice = CCACHE_ReadAuctionLastSellPrice and CCACHE_ReadAuctionLastSellPrice(item.itemID, item.name, item.itemLevel) or nil
                        local row = {
                            itemID = item.itemID,
                            name = item.name,
                            link = item.link,
                            texture = item.texture,
                            quantity = count,
                            price = price,
                            total = price * count,
                            itemLevel = item.itemLevel,
                            lastSellPrice = lastPrice,
                        }
                        preview.ready = preview.ready + 1
                        preview.estimatedValue = preview.estimatedValue + row.total
                        if not preview.next then preview.next = row end
                    else
                        preview.missingPrice = preview.missingPrice + 1
                    end
                end
            end
        end
    end
    return preview
end

local function AuctionPreviewTargetName(target, fallback)
    if type(target) ~= "table" then return fallback or "none" end
    local name = tostring(target.name or target.itemID or fallback or "item")
    if name == "" then name = fallback or "item" end
    local level = tonumber(target.itemLevel or 0) or 0
    local suffix = level > 0 and (" ilvl " .. tostring(level)) or ""
    local maxName = math.max(10, 26 - suffix:len())
    if #name > maxName then name = name:sub(1, math.max(1, maxName - 3)) .. "..." end
    return name .. suffix
end

local function FormatAuctionBuyActionDetail()
    local pending = CCACHE_GetAuctionBuyPendingPurchase and CCACHE_GetAuctionBuyPendingPurchase() or nil
    if type(pending) == "table" then
        local qty = tonumber(pending.quantity or 0) or 0
        local each = tonumber(pending.price or 0) or 0
        local total = tonumber(pending.total or 0) or (each * qty)
        local verb = pending.state == "ready" and "confirm" or "wait for confirmation"
        return string.format("%s %s x%d at %s each (%s total)", verb, AuctionPreviewTargetName(pending, "buy item"), qty, CraftCacheMoneyText(each), CraftCacheMoneyText(total))
    end

    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or {}
    local target = type(preview.next) == "table" and preview.next or nil
    if target then
        local qty = tonumber(target.quantity or 0) or 0
        local each = tonumber(target.price or 0) or 0
        local total = tonumber(target.total or 0) or (each * qty)
        return string.format("%s x%d at %s each (%s total)", AuctionPreviewTargetName(target, "buy item"), qty, CraftCacheMoneyText(each), CraftCacheMoneyText(total))
    end

    local missing = tonumber(preview.missingPrice or 0) or 0
    local blocked = tonumber(preview.blocked or 0) or 0
    if missing > 0 then
        return "capture prices for " .. tostring(missing) .. " missing reagent" .. (missing == 1 and "" or "s")
    end
    if blocked > 0 then
        return "no safe buy target"
    end
    return "no captured Patron buy items"
end

local function FormatAuctionSellActionDetail(sellItems)
    local pending = CCACHE_GetAuctionSellPendingPost and CCACHE_GetAuctionSellPendingPost() or nil
    if type(pending) == "table" then
        local qty = tonumber(pending.quantity or 0) or 0
        local each = tonumber(pending.price or 0) or 0
        local total = each * qty
        return string.format("waiting for Blizzard post confirmation: %s x%d at %s each (%s total)", AuctionPreviewTargetName(pending, "sell item"), qty, CraftCacheMoneyText(each), CraftCacheMoneyText(total))
    end

    local preview = BuildAuctionSellPreview(sellItems)
    local target = type(preview.next) == "table" and preview.next or nil
    if target and target.deleteWorkflow == true and (tonumber(preview.missingPrice or 0) or 0) > 0 then target = nil end
    if target then
        local qty = tonumber(target.quantity or 0) or 0
        if target.deleteWorkflow == true then
            return string.format("delete %s x%d (manual SELL delete workflow)", AuctionPreviewTargetName(target, "sell item"), qty)
        end
        local each = tonumber(target.price or 0) or 0
        local total = tonumber(target.total or 0) or (each * qty)
        local line = string.format("%s x%d at %s each (%s est.)", AuctionPreviewTargetName(target, "sell item"), qty, CraftCacheMoneyText(each), CraftCacheMoneyText(total))
        local statusKind = CCACHE_GetAuctionSellStatusKind and CCACHE_GetAuctionSellStatusKind() or nil
        if statusKind == "failed" then
            local statusKey = CCACHE_GetAuctionSellStatusTargetKey and CCACHE_GetAuctionSellStatusTargetKey() or nil
            local targetKey = CCACHE_GetAuctionSellTargetKey and CCACHE_GetAuctionSellTargetKey(target) or nil
            if not statusKey or not targetKey or statusKey == targetKey then return "retry: " .. line end
        end
        return line
    end

    local status = CCACHE_GetAuctionSellStatusText and CCACHE_GetAuctionSellStatusText() or nil
    if status and status ~= "" then return status end

    local hidden = CCACHE_GetAuctionSellHiddenPostSummary and CCACHE_GetAuctionSellHiddenPostSummary() or nil
    if hidden and hidden ~= "" then return hidden end

    local missing = tonumber(preview.missingPrice or 0) or 0
    local blocked = tonumber(preview.blocked or 0) or 0
    if missing > 0 then
        return "capture prices for " .. tostring(missing) .. " AH/SELL item" .. (missing == 1 and "" or "s")
    end
    if blocked > 0 then
        return "no safe sell target"
    end
    return "no AH/SELL routed bag items"
end

local function GetAuctionSellNextButtonText(sellItems)
    local preview = BuildAuctionSellPreview(sellItems)
    if (tonumber(preview.missingPrice or 0) or 0) > 0 then return "Sell Next Item" end
    local target = type(preview.next) == "table" and preview.next or nil
    if target and target.deleteWorkflow == true then return "Delete Item" end
    return "Sell Next Item"
end

local function PreviewAuctionSellNextItem(sellItems)
    if CCACHE_GetAuctionSellPendingPost and CCACHE_GetAuctionSellPendingPost() and CCACHE_RunAuctionSellNextPost then
        return CCACHE_RunAuctionSellNextPost(sellItems)
    end

    local preview = BuildAuctionSellPreview(sellItems)
    local missing = tonumber(preview.missingPrice or 0) or 0
    if missing > 0 then
        if CCACHE_Print then
            CCACHE_Print("CraftCache must finish AH price capture for " .. tostring(missing) .. " sell item" .. (missing == 1 and "" or "s") .. " before Sell Next can choose a target. No auction was posted.")
        end
        if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
        return false
    end

    local target = type(preview.next) == "table" and preview.next or nil
    if target then
        if CCACHE_RunAuctionSellNextPost then return CCACHE_RunAuctionSellNextPost(sellItems) end
        if CCACHE_Print then
            local priceText = CCACHE_FormatMoney and CCACHE_FormatMoney(target.price) or tostring(target.price)
            local totalText = CCACHE_FormatMoney and CCACHE_FormatMoney(target.total) or tostring(target.total)
            CCACHE_Print("Next sell target is " .. tostring(target.link or target.name or "item") .. " x" .. tostring(target.quantity or 1) .. " at " .. priceText .. " each (" .. totalText .. " estimated). Posting is preview-only; no auction was posted.")
        end
        return true
    end

    if CCACHE_Print then
        CCACHE_Print("No fully priced CraftCache sell target is ready. No auction was posted.")
    end
    return false
end

local function PreviewAuctionBuyNextItem(buyEntries)
    if CCACHE_GetAuctionBuyPendingPurchase and CCACHE_GetAuctionBuyPendingPurchase() and CCACHE_RunAuctionBuyNextPurchase then
        return CCACHE_RunAuctionBuyNextPurchase(buyEntries)
    end
    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or {}
    local missing = tonumber(preview.missingPrice or 0) or 0
    if missing > 0 then
        if CCACHE_Print then
            CCACHE_Print("CraftCache must finish AH price capture for " .. tostring(missing) .. " buy reagent" .. (missing == 1 and "" or "s") .. " before Buy Next can choose a target. No purchase was attempted.")
        end
        if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end
        return false
    end

    if type(preview.next) == "table" then
        if CCACHE_RunAuctionBuyNextPurchase then return CCACHE_RunAuctionBuyNextPurchase(buyEntries) end
        if CCACHE_PreviewBuyNextAuctionItem then return CCACHE_PreviewBuyNextAuctionItem() end
        return true
    end

    if CCACHE_Print then
        CCACHE_Print("No fully priced CraftCache buy target is ready. No Auction House purchase was attempted.")
    end
    return false
end

local function AuctionStatusName(record)
    if type(record) ~= "table" then return nil end
    local text = tostring(record.name or record.itemName or record.item or record.itemID or "")
    if text == "" then return nil end
    if text:len() > 36 then text = text:sub(1, 33) .. "..." end
    return text
end

local function FormatAuctionPriceFirstStatus(queuedNow)
    if type(CCACHE_GetAuctionScanSearchSummary) ~= "function" then return "Price-first automation is not loaded yet.", "dim" end
    local summary = CCACHE_GetAuctionScanSearchSummary()
    if type(summary) ~= "table" then return "Price-first automation is not ready yet.", "dim" end
    local queued = tonumber(summary.queued or 0) or 0
    local priced = tonumber(summary.priced or 0) or 0
    local remaining = tonumber(summary.remaining or 0) or 0
    local pending = tonumber(summary.pending or 0) or 0
    local skipped = tonumber(summary.skipped or 0) or 0
    local awaiting = type(summary.awaiting) == "table"
    local open = CCACHE_IsAuctionHouseVisible and CCACHE_IsAuctionHouseVisible()
    if queued <= 0 and tonumber(queuedNow or 0) > 0 then queued = tonumber(queuedNow or 0) or 0 end
    if queued <= 0 then return "Pricing: ready from recent AH prices, or no missing prices for current buy/sell candidates.", "green" end
    local text = "Pricing: " .. tostring(priced) .. "/" .. tostring(queued) .. " captured"
    if remaining > 0 then text = text .. ", " .. tostring(remaining) .. " queued" end
    if pending > 0 or awaiting then text = text .. ", waiting for AH results" end
    if skipped > 0 then text = text .. ", " .. tostring(skipped) .. " skipped" end
    if not open then text = text .. ". Open the Blizzard AH to continue automatically." end
    return text, (skipped > 0 and "red" or "gold")
end

local function FormatAuctionInlineStatus()
    local status, color = FormatAuctionPriceFirstStatus()
    if type(CCACHE_GetAuctionScanSearchSummary) ~= "function" then return status, color end
    local summary = CCACHE_GetAuctionScanSearchSummary()
    if type(summary) ~= "table" then return status, color end

    local preview = CCACHE_GetAuctionBuyPurchasePreview and CCACHE_GetAuctionBuyPurchasePreview() or nil
    local missing = type(preview) == "table" and (tonumber(preview.missingPrice or 0) or 0) or 0
    local queued = tonumber(summary.queued or 0) or 0
    local pending = tonumber(summary.pending or 0) or 0
    local remaining = tonumber(summary.remaining or 0) or 0
    local ahOpen = CCACHE_IsAuctionHouseVisible and CCACHE_IsAuctionHouseVisible() == true
    local current = type(summary.awaiting) == "table" and summary.awaiting or summary.nextRecord
    local name = AuctionStatusName(current)

    if missing > 0 and ahOpen and queued <= 0 and pending <= 0 and remaining <= 0 then
        return "Pricing warning: " .. tostring(missing) .. " Buy price" .. (missing == 1 and "" or "s") .. " missing, but the AH scan queue is empty. Run /bearminimum diag if this persists.", "red"
    end

    if name and (pending > 0 or type(summary.awaiting) == "table") then
        return status .. " • Current: " .. name, color
    end

    local last = tostring(summary.lastAction or "")
    if last ~= "" and queued > 0 and remaining > 0 and last:len() <= 90 then
        return status .. " • Last: " .. last, color
    end

    return status, color
end


local function CreateAuctionQueueRow(parent, offset, primaryText, primaryOnClick, primaryEnabled, secondaryAction, detailText, detailColor, rowIconTexture)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(38)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -offset)
    row:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    TrackChild(parent, row)
    MakeRowBackground(row, 0.11)
    AddSubtleAccentLine(row, "BOTTOMLEFT", "BOTTOMLEFT", 3, 0.14)

    local button = CreateButton(row, primaryText, 122, 24, primaryOnClick)
    button:SetPoint("LEFT", row, "LEFT", 8, 0)
    if primaryEnabled == false then button:Disable() end

    local skip = nil
    local skipSpec = type(secondaryAction) == "table" and secondaryAction or nil
    local skipLabel = skipSpec and skipSpec.text or secondaryAction
    if skipLabel and skipLabel ~= "" then
        skip = CreateButton(row, skipLabel, 108, 24, (skipSpec and skipSpec.onClick) or function() end)
        skip:SetPoint("LEFT", button, "RIGHT", 6, 0)
        if not skipSpec or skipSpec.enabled == false then skip:Disable() end
    end

    local anchor = skip or button
    if rowIconTexture and rowIconTexture ~= "" then
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(24, 24)
        icon:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
        icon:SetTexture(rowIconTexture)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        anchor = icon
    end

    local detail = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    detail:SetPoint("LEFT", anchor, "RIGHT", 7, 0)
    detail:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    detail:SetJustifyH("LEFT")
    detail:SetWordWrap(false)
    detail:SetText(detailText or "")
    SetTextColor(detail, detailColor or "dim")


    return offset + 44
end

local function HideAuctionHeaderStatus()
    if panel and panel.auctionHeaderStatus then panel.auctionHeaderStatus:Hide() end
end

local function EnsureAuctionHeaderStatus()
    if not panel then return nil end
    local statusLine = panel.auctionHeaderStatus
    if not statusLine then
        statusLine = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        statusLine:SetJustifyH("RIGHT")
        statusLine:SetWordWrap(false)
        panel.auctionHeaderStatus = statusLine
    end
    statusLine:ClearAllPoints()
    local isAuction = NormalizeCraftCachePanelTabKey(panel.selectedTab or "Bags") == "Auction"
    local anchor = isAuction and panel.auctionContent or panel.scroll
    if anchor then
        statusLine:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", -14, 4)
        statusLine:SetWidth(math.max((anchor.GetWidth and anchor:GetWidth() or 0) - 28, 200))
    else
        statusLine:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -18)
        statusLine:SetWidth(720)
    end
    return statusLine
end

local function CreateAuctionInlineStatus(parent, offset)
    local inlineStatus, inlineColor = FormatAuctionInlineStatus()
    local text = tostring(inlineStatus or "")
    if inlineColor == "green" and text:find("^Pricing: ready") then
        HideAuctionHeaderStatus()
        return offset
    end
    local statusLine = EnsureAuctionHeaderStatus()
    if statusLine then
        statusLine:SetText(inlineStatus or "")
        SetTextColor(statusLine, inlineColor or "gold")
        statusLine:Show()
    end
    -- Header status is anchored outside the scroll content, so it must not consume
    -- row-stack height. Keeping the offset unchanged prevents the Auction rows from
    -- shifting downward/widening the black gap when pricing text appears after a scan.
    return offset
end

local function CreateAuctionTopRowsForLayout(content, offset, buyItems, sellItems, undercutItems, buyEntries, undercutCount, undercutStatusText, undercutStatusColor)
    buyItems = type(buyItems) == "table" and buyItems or {}
    sellItems = type(sellItems) == "table" and sellItems or {}
    undercutItems = type(undercutItems) == "table" and undercutItems or {}
    local buyCount = #buyItems
    local sellCount = #sellItems

    if buyCount > 0 then
        offset = CreateAuctionQueueRow(content, offset, "Buy Next Item", function()
            PreviewAuctionBuyNextItem(buyEntries)
            RefreshPanel(true)
        end, true, {
            text = "Skip Buy",
            enabled = true,
            onClick = function()
                if CCACHE_SkipAuctionBuyNext then CCACHE_SkipAuctionBuyNext() end
                RefreshPanel(true)
            end,
        }, FormatAuctionBuyActionDetail(), "gold", buyItems[1] and buyItems[1].texture)
    end

    if sellCount > 0 then
        offset = CreateAuctionQueueRow(content, offset, GetAuctionSellNextButtonText(sellItems), function()
            PreviewAuctionSellNextItem(sellItems)
            RefreshPanel(true)
        end, true, {
            text = "Skip Sell",
            enabled = true,
            onClick = function()
                if CCACHE_SkipAuctionSellNext then CCACHE_SkipAuctionSellNext(sellItems) end
                RefreshPanel(true)
            end,
        }, FormatAuctionSellActionDetail(sellItems), "gold", sellItems[1] and sellItems[1].texture)
    end

    local undercutDetail = undercutStatusText or "No undercut scan has run yet."
    local undercutColor = undercutCount > 0 and (undercutStatusColor or "gold") or "dim"
    offset = CreateAuctionQueueRow(content, offset, "Scan Undercuts", function()
        if CCACHE_StartAuctionUndercutScan then CCACHE_StartAuctionUndercutScan() end
        RefreshPanel(true)
    end, true, {
        text = "Cancel Next",
        enabled = undercutCount > 0,
        onClick = function()
            if undercutCount > 0 and CCACHE_CancelNextAuctionUndercut then CCACHE_CancelNextAuctionUndercut() end
            RefreshPanel(true)
        end,
    }, undercutDetail, undercutColor, undercutItems[1] and undercutItems[1].texture)

    return offset + 4
end

local function GetAuctionEmbedVisibleHeight(offset, content)
    local visibleHeight = content and content.GetHeight and (content:GetHeight() or 0) or 0
    if visibleHeight <= 0 and panel and panel.auctionContent and panel.auctionContent.GetHeight then
        visibleHeight = panel.auctionContent:GetHeight() or 0
    end
    if visibleHeight <= 0 and panel and panel.scroll and panel.scroll.GetHeight then
        visibleHeight = panel.scroll:GetHeight() or 0
    end

    local bottomPadding = 10
    if visibleHeight <= 0 then
        return type(CCACHE_GetAuctionHouseBuyEmbedHeight) == "function" and CCACHE_GetAuctionHouseBuyEmbedHeight() or 482, 520
    end

    local height = math.floor(visibleHeight - (tonumber(offset or 0) or 0) - bottomPadding + 0.5)
    if height < 260 then height = 260 end
    return height, math.floor(visibleHeight + 0.5)
end

local function RenderAuction(content)
    local scan = CCACHE_ScanBags and CCACHE_ScanBags() or { groups = {} }
    local buckets = BuildRouteQueueBuckets(scan)
    local ahItems = buckets.AH or {}
    local pendingSellItems = buckets.SELL or {}
    local sellItems = BuildAuctionSellSectionItems(ahItems, pendingSellItems)
    local buyEntries = CCACHE_GetAuctionBuyEntries and CCACHE_GetAuctionBuyEntries() or {}
    if CCACHE_EnsureAuctionPriceFirstScan then CCACHE_EnsureAuctionPriceFirstScan(buyEntries, scan) end
    if CCACHE_StartAuctionPriceFirstAutomation then CCACHE_StartAuctionPriceFirstAutomation() end

    local buyItems = BuildAuctionBuyIconItems(buyEntries)
    local undercutPreview = CCACHE_GetAuctionUndercutPreview and CCACHE_GetAuctionUndercutPreview() or {}
    local undercutItems = type(undercutPreview.items) == "table" and undercutPreview.items or {}
    local undercutCount = tonumber(undercutPreview.undercut or 0) or 0
    local undercutStatusText, undercutStatusColor = "No undercut scan has run yet.", "dim"
    if CCACHE_GetAuctionUndercutStatusText then undercutStatusText, undercutStatusColor = CCACHE_GetAuctionUndercutStatusText() end

    local offset = CreateAuctionInlineStatus(content, 0)
    offset = CreateAuctionTopRowsForLayout(content, offset, buyItems, sellItems, undercutItems, buyEntries, undercutCount, undercutStatusText, undercutStatusColor)

    local visibleContentHeight = 520
    if type(CCACHE_AttachAuctionHouseBuyEmbed) == "function" then
        local embedHeight
        embedHeight, visibleContentHeight = GetAuctionEmbedVisibleHeight(offset, content)
        local host = CreateFrame("Frame", nil, content)
        host:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -offset)
        host:SetPoint("RIGHT", content, "RIGHT", -8, 0)
        host:SetHeight(embedHeight)
        host:SetFrameStrata(content:GetFrameStrata())
        host:SetFrameLevel((content:GetFrameLevel() or 1) + 20)
        if host.SetClipsChildren then host:SetClipsChildren(true) end
        host:SetScript("OnHide", function()
            if type(CCACHE_ReleaseAuctionHouseBuyEmbed) == "function" then CCACHE_ReleaseAuctionHouseBuyEmbed() end
        end)
        TrackChild(content, host)
        CCACHE_AttachAuctionHouseBuyEmbed(host)
        offset = offset + embedHeight + 10
    end

    content:SetHeight(visibleContentHeight)
    if panel and panel.scroll and panel.scroll.SetVerticalScroll then panel.scroll:SetVerticalScroll(0) end
end

local function CreateAnalyticsCardRow(parent, previousRow, height)
    local row = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    row:SetHeight(height or 104)
    row:SetPoint("LEFT", parent, "LEFT", 0, 0)
    row:SetPoint("RIGHT", parent, "RIGHT", -4, 0)

    if previousRow then
        row:SetPoint("TOP", previousRow, "BOTTOM", 0, -1)
    else
        row:SetPoint("TOP", parent, "TOP", 0, -1)
    end

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(ROW_TEXTURE)
    bg:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    bg:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    row.background = bg

    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetTexture(ROW_TEXTURE)
    line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, 0)
    line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    row.bottomLine = line

    if COS_SetNativeTableListTexture then
        COS_SetNativeTableListTexture(bg, 0.72)
    elseif bg.SetColorTexture then
        bg:SetColorTexture(0.045, 0.04, 0.034, 0.72)
    end

    return TrackChild(parent, row)
end

local function RenderAnalytics(content)
    if not content then return end

    local rows = {}
    local function AddFallbackRow(titleText, detailText, previousRow)
        local row = CreateAnalyticsCardRow(content, previousRow, 54)
        rows[#rows + 1] = row
        local title = CreateLabel(row, titleText or "Analytics", "GameFontNormalSmall", "gold")
        title:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -8)
        title:SetPoint("RIGHT", row, "RIGHT", -10, 0)
        title:SetJustifyH("LEFT")
        local detail = CreateWrappedLabel(row, detailText or "Crafting analytics will appear here once captured.", "GameFontDisableSmall", "dim")
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        detail:SetPoint("RIGHT", row, "RIGHT", -10, 0)
        return row
    end

    if type(COS_AddCraftingSummaryRows) ~= "function" or type(COS_AddCraftingAnalyticsRows) ~= "function" then
        AddFallbackRow("Analytics unavailable", "OrderScout analytics helpers are not loaded yet.")
        content:SetHeight(120)
        return
    end

    local crafts = {}
    if type(GetCompletedCraftListSafe) == "function" then
        crafts = GetCompletedCraftListSafe() or {}
    elseif type(COS_GetCompletedCraftList) == "function" then
        crafts = COS_GetCompletedCraftList() or {}
    end

    local summaryData = type(COS_BuildCraftingSummary) == "function" and COS_BuildCraftingSummary(crafts) or nil
    local previousRow = COS_AddCraftingSummaryRows(content, rows, CreateAnalyticsCardRow, summaryData)
    previousRow = COS_AddCraftingAnalyticsRows(content, rows, CreateAnalyticsCardRow, previousRow, summaryData)

    if #rows <= 0 then
        AddFallbackRow("No analytics", "Completed crafts and OrderScout request data will summarize here once captured.")
    end

    local totalHeight = 12
    for _, row in ipairs(rows) do
        if row and row.GetHeight then
            totalHeight = totalHeight + (row:GetHeight() or 0) + 1
        end
    end
    content:SetHeight(math.max(420, totalHeight + 28))
end

local function RenderWarband(content)
    local offset = 0

    local grid = CCACHE_GetUnifiedBankItems and CCACHE_GetUnifiedBankItems() or nil
    offset = CreateSection(content, offset, "Personal Bank", nil, grid and grid.personalCount)
    if not grid or grid.isOpen ~= true then
        local empty = CreateWrappedLabel(content, "Open a bank to show Personal Bank items.", "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 34
    elseif not grid.personalItems or #grid.personalItems <= 0 then
        local empty = CreateWrappedLabel(content, "No Personal Bank items detected.", "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 34
    else
        offset = CreateReadOnlyBankItemGrid(content, grid.personalItems, offset)
    end

    offset = offset + 8
    offset = CreateSection(content, offset, "Warband Bank", nil, grid and grid.warbandCount)
    if not grid or grid.isOpen ~= true then
        local empty = CreateWrappedLabel(content, "Open a bank to show Warband Bank items.", "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 34
    elseif not grid.warbandItems or #grid.warbandItems <= 0 then
        local empty = CreateWrappedLabel(content, "No Warband Bank items detected.", "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 34
    else
        offset = CreateReadOnlyBankItemGrid(content, grid.warbandItems, offset)
    end

    content:SetHeight(math.max(offset + 40, 520))
end

local function RenderManualRuleRoute(content, offset, title, description, items)
    if #items <= 0 then return offset end
    offset = CreateSection(content, offset, title, description, #items)
    offset = CreateIconItemGrid(content, items, offset)
    return offset + 8
end

local function RenderRuleLists(content, offset)
    local manualActions = PanelData.BuildManualActionList()
    local protectedList = PanelData.BuildProtectedList()

    local manualDescription = PanelData.PlayerCanUseDisenchantRoute()
        and "Items you manually marked for SELL, DE, or BANK. AUTO removes the manual rule and returns the item to CraftCache auto-classification."
        or "Items you manually marked for SELL or BANK. AUTO removes the manual rule and returns the item to CraftCache auto-classification."
    offset = CreateSection(content, offset, "Manual Action Rules", manualDescription, #manualActions)
    if #manualActions <= 0 then
        local emptyText = PanelData.PlayerCanUseDisenchantRoute()
            and "No manual action rules yet. Select an item in Bags, then use SELL, DE, or BANK in the shared action bar."
            or "No manual action rules yet. Select an item in Bags, then use SELL or BANK in the shared action bar."
        local empty = CreateLabel(content, emptyText, "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 38
    else
        local sellRules, disenchantRules, bankRules, otherRules = {}, {}, {}, {}
        for _, item in ipairs(manualActions) do
            local action = tostring(item.action or "")
            if action == "sell" then
                sellRules[#sellRules + 1] = item
            elseif action == "disenchant" then
                disenchantRules[#disenchantRules + 1] = item
            elseif action == "warband" then
                bankRules[#bankRules + 1] = item
            else
                otherRules[#otherRules + 1] = item
            end
        end

        local sharedDescription = "Uses the same organization and sorting as Bags, Personal Bank, and Warband Bank."
        offset = RenderManualRuleRoute(content, offset, "SELL Rules", sharedDescription, sellRules)
        offset = RenderManualRuleRoute(content, offset, "DE Rules", sharedDescription, disenchantRules)
        offset = RenderManualRuleRoute(content, offset, "BANK Rules", sharedDescription, bankRules)
        offset = RenderManualRuleRoute(content, offset, "Other Manual Rules", sharedDescription, otherRules)
    end

    offset = CreateSection(content, offset, "Protected List", "KEEP routes using the same organization and sorting as Bags, Personal Bank, and Warband Bank.", #protectedList)
    if #protectedList <= 0 then
        local empty = CreateLabel(content, "No protected items yet. Select an item in Bags, then use KEEP in the shared action bar.", "GameFontDisableSmall", "dim")
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -offset)
        offset = offset + 30
    else
        offset = CreateIconItemGrid(content, protectedList, offset)
    end
    return offset
end

local function RenderRulesDrawer(content)
    local offset = 0

    local header = CreateLabel(content, "Rules / Protected", "GameFontNormalHuge", "gold")
    header:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -offset)

    local close = CreateButton(content, "Close", 70, 22, function()
        if panel then panel.rulesDrawerOpen = false end
        RefreshPanel(false)
    end)
    close:SetPoint("TOPRIGHT", content, "TOPRIGHT", -8, -offset)

    offset = offset + 30
    local note = CreateWrappedLabel(content, "Review and clear manual item routes or protected KEEP items. Day-to-day routing still happens directly from item icons in Bags, Auction, and Bank.", "GameFontHighlightSmall", "dim")
    note:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -offset)
    offset = offset + 46

    offset = RenderRuleLists(content, offset)
    content:SetHeight(math.max(offset + 40, 520))
end

local RENDERERS = {
    Bags = RenderBags,
    Auction = RenderAuction,
    Warband = RenderWarband,
    Analytics = RenderAnalytics,
}

local function PositionCraftCacheTopTabs()
    if not panel or not panel.tabs then return end
    local anchor = CraftCache_GetTabAnchor()
    local previous
    for _, tabInfo in ipairs(TAB_ORDER) do
        local button = panel.tabs[tabInfo.key]
        if button then
            if CraftCachePanelTabAvailable(tabInfo.key) then
                button:ClearAllPoints()
                if previous then
                    button:SetPoint("TOPLEFT", previous, "TOPRIGHT", 2, 0)
                else
                    button:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 14, 2)
                end
                button:SetWidth(CraftCache_GetTabWidth(button, tabInfo.width or 96))
                button:SetFrameStrata(panel:GetFrameStrata())
                button:SetFrameLevel((panel:GetFrameLevel() or 1) + 90)
                button:Show()
                previous = button
            else
                button:Hide()
            end
        end
    end
end

local function CraftCache_UpdatePanelContentWidth()
    if InCombatLockdown and InCombatLockdown() then
        if type(CCACHE_RequestOpenPanelRefresh) == "function" then
            CCACHE_RequestOpenPanelRefresh(true, 0.05)
        end
        return false
    end
    if not panel then return false end
    local isAuction = NormalizeCraftCachePanelTabKey(panel.selectedTab or "Bags") == "Auction"
    if isAuction and panel.auctionContent then
        local width = panel.auctionContent.GetWidth and (panel.auctionContent:GetWidth() or 0) or 0
        if width > 1 then panel.auctionContent:SetWidth(math.floor(width + 0.5)) end
        return true
    end

    if not (panel.scroll and panel.content) then return end
    local width = panel.scroll.GetWidth and (panel.scroll:GetWidth() or 0) or 0
    if width > 1 then
        panel.content:SetWidth(math.floor(width + 0.5))
    end
    return true
end

local function SetCraftCacheScrollBarSuppressed(scrollBar, suppressed)
    if not scrollBar then return end
    local shown = suppressed ~= true
    if scrollBar.SetShown then scrollBar:SetShown(shown) elseif shown then scrollBar:Show() else scrollBar:Hide() end
    if scrollBar.EnableMouse then scrollBar:EnableMouse(shown) end

    local pieces = {
        scrollBar.Track, scrollBar.CraftCacheNativeTrack, scrollBar.ThumbTexture, scrollBar.thumbTexture,
        scrollBar.ScrollUpButton, scrollBar.ScrollDownButton, scrollBar.ScrollUp, scrollBar.ScrollDown,
        scrollBar.UpButton, scrollBar.DownButton, scrollBar.Back, scrollBar.Forward,
    }
    for _, piece in ipairs(pieces) do
        if piece and piece.SetShown then piece:SetShown(shown) elseif piece then if shown and piece.Show then piece:Show() elseif piece.Hide then piece:Hide() end end
        if piece and piece.EnableMouse then piece:EnableMouse(shown) end
    end
end

local function SetCraftCacheAuctionOuterScrollStatic(isAuction)
    if not (panel and panel.scroll) then return end
    local scroll = panel.scroll
    local enabled = isAuction ~= true
    if scroll.EnableMouse then scroll:EnableMouse(enabled) end
    if scroll.EnableMouseWheel then scroll:EnableMouseWheel(enabled) end
    if isAuction then
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
        if scroll.Hide then scroll:Hide() end
    elseif scroll.Show then
        scroll:Show()
    end

    local scrollBar = CraftCache_GetNativeScrollBar(scroll)
    SetCraftCacheScrollBarSuppressed(scrollBar, isAuction == true)
end

local function PositionCraftCacheScrollForTab(tabKey)
    if not panel then return end
    local normalizedTab = NormalizeCraftCachePanelTabKey(tabKey or panel.selectedTab or "Bags")
    local isAuction = normalizedTab == "Auction"
    local isAnalytics = normalizedTab == "Analytics"

    if panel.auctionContent then
        panel.auctionContent:ClearAllPoints()
        panel.auctionContent:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -4)
        panel.auctionContent:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -6, 8)
        if isAuction then panel.auctionContent:Show() else panel.auctionContent:Hide() end
    end

    if panel.scroll then
        panel.scroll:ClearAllPoints()
        local scrollTopOffset = isAnalytics and -18 or -78
        local scrollBarTopOffset = isAnalytics and -20 or -80
        panel.scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, scrollTopOffset)
        panel.scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 34)

        local scrollBar = CraftCache_GetNativeScrollBar(panel.scroll)
        if scrollBar then
            scrollBar:ClearAllPoints()
            scrollBar:SetPoint("TOPLEFT", panel, "TOPRIGHT", 2, scrollBarTopOffset)
            scrollBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMRIGHT", 2, 36)
        end
    end

    SetCraftCacheAuctionOuterScrollStatic(isAuction)
    CraftCache_UpdatePanelContentWidth()
end

local function RefreshStickyActionBar()
    if not panel or not panel.actionHost then return end
    ClearChildren(panel.actionHost)

    local tabKey = NormalizeCraftCachePanelTabKey(panel.selectedTab or "Bags")
    if tabKey == "Auction" or tabKey == "Analytics" then
        panel.actionHost:Hide()
        PositionCraftCacheScrollForTab(tabKey)
        return
    end

    if type(CCACHE_ReleaseAuctionHouseBuyEmbed) == "function" then CCACHE_ReleaseAuctionHouseBuyEmbed() end
    HideAuctionHeaderStatus()
    panel.actionHost:Show()
    PositionCraftCacheScrollForTab(tabKey)
    if tabKey == "Warband" then
        CreateBankActionBar(panel.actionHost, 0)
    else
        CreateSelectedActionBar(panel.actionHost, 0)
    end
end

local function RefreshGoldTracker()
    if not panel or not panel.goldButton or not panel.goldText then return end
    if CCACHE_RecordCurrentCharacterGold then CCACHE_RecordCurrentCharacterGold() end
    local text = CCACHE_GetVisibleGoldText and CCACHE_GetVisibleGoldText() or (CCACHE_FormatMoney and CCACHE_FormatMoney(GetMoney and GetMoney() or 0)) or ""
    panel.goldText:SetText(text or "")
end

local function SelectTab(tabKey)
    if not panel then return end
    tabKey = NormalizeCraftCachePanelTabKey(tabKey or panel.selectedTab or "Bags")
    panel.rulesDrawerOpen = false
    panel.selectedTab = tabKey
    CCACHE_DB().selectedTab = tabKey

    if panel.tabs then
        for key, button in pairs(panel.tabs) do
            local available = CraftCachePanelTabAvailable(key)
            local selected = available and key == tabKey
            CraftCache_StyleTopTab(button, selected)
            if selected then button:Disable() else button:Enable() end
            if available then button:Show() else button:Hide() end
        end
    end
    panel:CraftCacheRefresh()
end

local function BuildPanel(parent)
    if panel then
        panel:SetParent(parent)
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        panel:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        return panel
    end

    panel = CreateFrame("Frame", "BearMinimumCraftCachePanel", parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    panel:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    panel:Hide()

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -10)
    title:SetText("CraftCache")
    title:SetTextColor(1, 0.82, 0, 1)
    title:Hide()
    panel.title = title

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    subtitle:SetPoint("LEFT", title, "RIGHT", 8, -1)
    subtitle:SetText("...your crafting inventory command center")
    subtitle:Hide()
    panel.subtitle = subtitle

    panel.tabs = {}
    local previous
    for index, tab in ipairs(TAB_ORDER) do
        local tabKey = tab.key
        local button = CreateFrame("Button", nil, panel, "PanelTopTabButtonTemplate")
        button:SetText(tab.title)
        button:SetScript("OnClick", function() SelectTab(tabKey) end)
        button:SetWidth(CraftCache_GetTabWidth(button, tab.width or 96))
        button:SetFrameStrata(panel:GetFrameStrata())
        button:SetFrameLevel((panel:GetFrameLevel() or 1) + 90)
        panel.tabs[tabKey] = button
        previous = button
    end

    local actionHost = CreateFrame("Frame", nil, panel)
    actionHost:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -8)
    actionHost:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
    actionHost:SetHeight(64)
    panel.actionHost = actionHost

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -78)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 34)
    scroll:EnableMouseWheel(true)
    -- Preserve the inherited Blizzard UIPanelScrollFrameTemplate OnMouseWheel handler.
    -- The native handler owns its scrollbar value change and remains usable from a
    -- hardware wheel event while the protected CraftCache hierarchy is in combat.
    CraftCache_StyleNativeScrollFrame(scroll, panel, 2, -2, 2)
    local scrollBar = CraftCache_GetNativeScrollBar(scroll)
    if scrollBar then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", panel, "TOPRIGHT", 2, -80)
        scrollBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMRIGHT", 2, 36)
    end
    panel.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(720, 520)
    CraftCache_SetStableScrollChild(scroll, content, 1)
    panel.content = content
    scroll:HookScript("OnSizeChanged", function()
        CraftCache_UpdatePanelContentWidth()
    end)

    local auctionContent = CreateFrame("Frame", nil, panel)
    auctionContent:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -4)
    auctionContent:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -6, 8)
    auctionContent:SetFrameStrata(panel:GetFrameStrata())
    auctionContent:SetFrameLevel((panel:GetFrameLevel() or 1) + 10)
    if auctionContent.SetClipsChildren then auctionContent:SetClipsChildren(true) end
    auctionContent:Hide()
    panel.auctionContent = auctionContent
    auctionContent:HookScript("OnSizeChanged", function()
        CraftCache_UpdatePanelContentWidth()
    end)

    panel.CraftCacheRefresh = function(self, keepScroll)
        if InCombatLockdown and InCombatLockdown() then
            if type(CCACHE_RequestOpenPanelRefresh) == "function" then
                CCACHE_RequestOpenPanelRefresh(keepScroll == true, 0.05)
            end
            return false
        end
        if not self.content then return end
        local oldScroll = 0
        if keepScroll and self.scroll and self.scroll.GetVerticalScroll then oldScroll = self.scroll:GetVerticalScroll() or 0 end
        local normalizedTab = NormalizeCraftCachePanelTabKey(self.selectedTab or "Bags")
        if normalizedTab ~= self.selectedTab then
            self.selectedTab = normalizedTab
            CCACHE_DB().selectedTab = normalizedTab
        end
        PositionCraftCacheTopTabs()
        RefreshStickyActionBar()
        RefreshGoldTracker()
        CraftCache_UpdatePanelContentWidth()
        if type(CCACHE_ReleaseAuctionHouseBuyEmbed) == "function" then CCACHE_ReleaseAuctionHouseBuyEmbed() end
        ClearChildren(self.content)
        if self.auctionContent then ClearChildren(self.auctionContent) end

        local renderContent = (normalizedTab == "Auction" and self.auctionContent) or self.content
        if self.rulesDrawerOpen then
            RenderRulesDrawer(renderContent)
        else
            local renderer = RENDERERS[normalizedTab] or RenderBags
            renderer(renderContent)
        end
        if self.scroll and self.scroll.SetVerticalScroll then
            if normalizedTab == "Auction" then
                self.scroll:SetVerticalScroll(0)
                SetCraftCacheAuctionOuterScrollStatic(true)
            else
                self.scroll:SetVerticalScroll(keepScroll and oldScroll or 0)
                SetCraftCacheAuctionOuterScrollStatic(false)
            end
        end
    end

    panel:SetScript("OnShow", function(self)
        if InCombatLockdown and InCombatLockdown() then return end
        PositionCraftCacheTopTabs()
        RefreshGoldTracker()
        SelectTab(NormalizeCraftCachePanelTabKey(self.selectedTab or CCACHE_DB().selectedTab or "Bags"))
    end)
    panel:SetScript("OnHide", function()
        if type(CCACHE_ReleaseAuctionHouseBuyEmbed) == "function" then CCACHE_ReleaseAuctionHouseBuyEmbed() end
    end)

    return panel
end


local function EnsureAuctionVisibilityRefreshEvents()
    if BearMinimum.CraftCache.auctionVisibilityFrame or not CreateFrame then return end
    local frame = CreateFrame("Frame")
    BearMinimum.CraftCache.auctionVisibilityFrame = frame
    if frame.RegisterEvent then
        pcall(frame.RegisterEvent, frame, "AUCTION_HOUSE_SHOW")
        pcall(frame.RegisterEvent, frame, "AUCTION_HOUSE_CLOSED")
    end
    frame:SetScript("OnEvent", function(_, eventName)
        if not panel or not panel:IsShown() then return end
        local normalized = NormalizeCraftCachePanelTabKey(panel.selectedTab or "Bags")
        if normalized ~= panel.selectedTab then
            SelectTab(normalized)
        else
            PositionCraftCacheTopTabs()
            RefreshPanel(true)
        end
    end)
end

EnsureAuctionVisibilityRefreshEvents()

function CCACHE_ShowBearMinimumPanel(parent, tabKey)
    if not parent then return nil end
    local frame = BuildPanel(parent)
    frame.selectedTab = NormalizeCraftCachePanelTabKey(tabKey or CCACHE_DB().selectedTab or "Bags")
    frame:Show()
    SelectTab(frame.selectedTab)
    return frame
end

BearMinimum.CraftCache.combatPanelHideFrame = BearMinimum.CraftCache.combatPanelHideFrame or CreateFrame("Frame")
BearMinimum.CraftCache.combatPanelHideFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
BearMinimum.CraftCache.combatPanelHideFrame:SetScript("OnEvent", function()
    if BearMinimum.CraftCache.pendingCombatPanelHide then
        BearMinimum.CraftCache.pendingCombatPanelHide = nil
        if panel then panel:Hide() end
    end
end)

function CCACHE_HideBearMinimumPanel()
    if InCombatLockdown and InCombatLockdown() then
        BearMinimum.CraftCache.pendingCombatPanelHide = true
        return false
    end
    if panel then panel:Hide() end
    return true
end

function CCACHE_ShowRulesDrawer()
    if BearMinimum_OrderScout_OpenCraftCacheTab then
        BearMinimum_OrderScout_OpenCraftCacheTab("Bags")
    elseif CCACHE_ShowBearMinimumPanel and panel and panel:GetParent() then
        CCACHE_ShowBearMinimumPanel(panel:GetParent(), "Bags")
    else
        BearMinimum_CraftCache_Open("Bags")
    end
    if panel then
        panel.selectedTab = NormalizeCraftCachePanelTabKey(panel.selectedTab or "Bags")
        panel.rulesDrawerOpen = true
        RefreshPanel(false)
    end
end


function CCACHE_GetBearMinimumPanel()
    return panel
end

function CCACHE_IsPanelShown()
    return panel and panel.IsShown and panel:IsShown() == true
end

function CCACHE_RefreshOpenPanel(keepScroll)
    if InCombatLockdown and InCombatLockdown() then
        if type(CCACHE_RequestOpenPanelRefresh) == "function" then
            CCACHE_RequestOpenPanelRefresh(keepScroll == true, 0.05)
        end
        return false
    end
    if CCACHE_IsPanelShown() and panel.CraftCacheRefresh then
        panel:CraftCacheRefresh(keepScroll == true)
        return true
    end
    return false
end

function BearMinimum_CraftCache_Open(tabKey)
    if BearMinimum_OrderScout_OpenCraftCacheTab then
        BearMinimum_OrderScout_OpenCraftCacheTab(tabKey or "Bags")
    else
        CCACHE_Print("BearMinimum window is not available yet.")
    end
end

function BearMinimum_CraftCache_Close()
    if CCACHE_HideBearMinimumPanel then CCACHE_HideBearMinimumPanel() end
end

function BearMinimum_CraftCache_Toggle(tabKey)
    if BearMinimum_OrderScout_ToggleCraftCacheTab then
        BearMinimum_OrderScout_ToggleCraftCacheTab(tabKey or "Bags")
    else
        BearMinimum_CraftCache_Open(tabKey or "Bags")
    end
end
