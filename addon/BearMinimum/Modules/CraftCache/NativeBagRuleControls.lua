-- BearMinimum: persistent manual item-rule tools for Blizzard-native bags (CS-132).
-- NativeBagRuleControls is the single owner of the active manual rule mode.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeRuleControls or {}
BearMinimum.CraftCache.NativeRuleControls = Controls

local FRAME_HEIGHT = 43
local BUTTON_HEIGHT = 20
local GAP = 3
local panelAttached
local activeAction
local combatRefreshPending = false
local observerHookInstalled = false
local observedButtons = setmetatable({}, { __mode = "k" })

local ACTION_LABELS = {
    protect = "KEEP",
    sell = "SELL",
    warband = "BANK",
    disenchant = "Mark for Disenchant",
}

local VALID_ACTIONS = {
    protect = true,
    sell = true,
    warband = true,
    disenchant = true,
}

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function PlayerHasEnchanting(forceRefresh)
    if type(CCACHE_PlayerHasEnchanting) ~= "function" then return false end
    local ok, value = pcall(CCACHE_PlayerHasEnchanting, forceRefresh == true)
    return ok and value == true
end

local function BagAndSlot(button)
    if not button or type(button.GetID) ~= "function" then return nil, nil end
    local bag
    if type(button.GetBagID) == "function" then
        local ok, value = pcall(button.GetBagID, button)
        if ok then bag = value end
    end
    if bag == nil and type(button.GetParent) == "function" then
        local parent = button:GetParent()
        if parent and type(parent.GetID) == "function" then bag = parent:GetID() end
    end
    return bag, button:GetID()
end

local function BuildRuleItem(button)
    if not C_Container or type(C_Container.GetContainerItemInfo) ~= "function" then return nil end
    local bag, slot = BagAndSlot(button)
    if bag == nil or slot == nil then return nil end

    local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not okInfo or type(info) ~= "table" then return nil end
    local itemID = tonumber(info.itemID or 0) or 0
    if itemID <= 0 then return nil end

    local link = info.hyperlink
    if (not link or link == "") and type(C_Container.GetContainerItemLink) == "function" then
        local okLink, value = pcall(C_Container.GetContainerItemLink, bag, slot)
        if okLink then link = value end
    end

    local item = {
        itemID = itemID,
        link = link,
        count = tonumber(info.stackCount or info.quantity or 1) or 1,
        quality = info.quality,
        bag = bag,
        slot = slot,
        hasNoValue = info.hasNoValue == true,
        isBound = info.isBound == true,
        isLocked = info.isLocked == true,
        locations = { { bag = bag, slot = slot, count = tonumber(info.stackCount or info.quantity or 1) or 1 } },
    }

    if type(C_Container.GetContainerItemQuestInfo) == "function" then
        local okQuest, quest = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
        if okQuest and type(quest) == "table" then
            item.isQuestItem = quest.isQuestItem == true or quest.questID ~= nil
        end
    end

    local ref = item.link or item.itemID
    local reader = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(reader) == "function" then
        local ok, name, foundLink, quality, itemLevel, _, className, subclassName, _, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(reader, ref)
        if ok then
            item.name = name
            item.link = foundLink or item.link
            if quality ~= nil then item.quality = quality end
            item.itemLevel = tonumber(itemLevel or 0) or 0
            item.className = className
            item.subclassName = subclassName
            item.equipLoc = equipLoc
            item.texture = texture
            item.vendorPrice = tonumber(vendorPrice or 0) or 0
            item.classID = classID
            item.subclassID = subclassID
            item.bindType = bindType
            item.expacID = expacID
            item.setID = setID
            item.isCraftingReagent = isCraftingReagent == true
        end
    end

    local classID = tonumber(item.classID or -1) or -1
    item.isGear = tostring(item.equipLoc or "") ~= "" or classID == 2 or classID == 4
    item.totalVendorPrice = (tonumber(item.vendorPrice or 0) or 0) * item.count
    return item
end

local function CurrentRule(item)
    if type(item) ~= "table" or not item.itemID then return nil end
    if type(CCACHE_IsProtected) == "function" then
        local ok, protected = pcall(CCACHE_IsProtected, item.itemID, item)
        if ok and protected == true then return "protect" end
    end
    if type(CCACHE_GetItemAction) == "function" then
        local ok, action = pcall(CCACHE_GetItemAction, item.itemID, item)
        if ok and action and action ~= "" then return tostring(action) end
    end
    return nil
end

local function Reflow(panel)
    if not panel then return end
    local auction = panel.BearMinimumAuctionControls
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(auction) == "table" and type(layout) == "table" and type(layout.Apply) == "function" then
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
end

local function RefreshRelatedSurfaces(panel)
    if type(CCACHE_RefreshNativeBagPresentation) == "function" then pcall(CCACHE_RefreshNativeBagPresentation) end

    local de = BearMinimum.CraftCache.NativeDisenchantControls
    if type(de) == "table" and type(de.Refresh) == "function" then de.Refresh(panel, true) end

    local auction = BearMinimum.CraftCache.NativeAuctionControls
    if type(auction) == "table" and type(auction.Refresh) == "function" then auction.Refresh() end

    local vendor = BearMinimum.CraftCache.NativeVendorControls
    if type(vendor) == "table" and type(vendor.Refresh) == "function" then vendor.Refresh(panel) end
end

local function ApplyRuleToItem(action, item)
    if type(item) ~= "table" or not item.itemID then return false end
    local current = CurrentRule(item)

    if action == "protect" then
        if current == "protect" then
            if type(CCACHE_RemoveProtected) == "function" then CCACHE_RemoveProtected(item.itemID, item) end
        elseif type(CCACHE_AddProtected) == "function" then
            if current and current ~= "protect" and type(CCACHE_SetItemAction) == "function" then
                CCACHE_SetItemAction(item.itemID, nil, item)
            end
            CCACHE_AddProtected(item.itemID, item.link, item.name, item.texture, item)
        end
        return true
    end

    if action == "disenchant" then
        if not PlayerHasEnchanting() then return false end
        local panelData = BearMinimum.CraftCache.PanelData
        local allowed = type(panelData) == "table"
            and type(panelData.ItemCanUseDisenchantRoute) == "function"
            and panelData.ItemCanUseDisenchantRoute(item) == true
        if not allowed then
            if CCACHE_Print then CCACHE_Print("Mark for Disenchant was not applied because this item is not disenchantable: " .. tostring(item.link or item.name or item.itemID)) end
            return false
        end
    end

    if current == action then
        if type(CCACHE_SetItemAction) == "function" then
            return CCACHE_SetItemAction(item.itemID, nil, item) ~= false
        end
        return false
    end

    if current == "protect" and type(CCACHE_RemoveProtected) == "function" then
        CCACHE_RemoveProtected(item.itemID, item)
    end
    if type(CCACHE_SetItemAction) ~= "function" then return false end
    return CCACHE_SetItemAction(item.itemID, action, item) ~= false
end

local function SetModeVisual(button, active)
    if not button then return end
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

local function RefreshModeVisuals(controls)
    if type(controls) ~= "table" or type(controls.byAction) ~= "table" then return end
    for action, button in pairs(controls.byAction) do
        SetModeVisual(button, activeAction == action)
    end
end

local function RefreshExternalModeVisuals()
    local ux = BearMinimum.CraftCache.NativeBagRuleUX
    if type(ux) == "table" and type(ux.RefreshToolbar) == "function" then
        ux.RefreshToolbar()
    end
end

local function CommitActiveMode(action)
    activeAction = action
    local panel = panelAttached or (_G and _G.BearMinimumBagUtilityPanel)
    if panel and panel.BearMinimumRuleControls then RefreshModeVisuals(panel.BearMinimumRuleControls) end
    RefreshExternalModeVisuals()
    return activeAction
end

function Controls.GetActiveMode()
    return activeAction
end

function Controls.SetActiveMode(action)
    if action == nil or action == "" then
        return CommitActiveMode(nil)
    end

    action = tostring(action)
    if not VALID_ACTIONS[action] then return activeAction end
    if InCombat() then
        if CCACHE_Print then CCACHE_Print("Item rule modes are unavailable during combat.") end
        return activeAction
    end
    if action == "disenchant" and not PlayerHasEnchanting(true) then return activeAction end
    return CommitActiveMode(action)
end

function Controls.ToggleActiveMode(action)
    if activeAction == action then
        return CommitActiveMode(nil)
    end
    return Controls.SetActiveMode(action)
end

function Controls.ClearActiveMode()
    return CommitActiveMode(nil)
end

local function MakeButton(parent, action)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetHeight(BUTTON_HEIGHT)
    button:SetText(ACTION_LABELS[action] or string.upper(tostring(action)))
    button:SetScript("OnClick", function() Controls.ToggleActiveMode(action) end)
    return button
end

local function ApplyProfessionVisibility(controls, forceRefresh)
    if type(controls) ~= "table" then return false end
    local hasEnchanting = PlayerHasEnchanting(forceRefresh)
    if not hasEnchanting and activeAction == "disenchant" then CommitActiveMode(nil) end
    if controls.de then
        if hasEnchanting then controls.de:Show() else controls.de:Hide() end
    end
    return hasEnchanting
end

local function EnsureControls(panel)
    if not panel then return false end
    if panel.BearMinimumRuleControls then return true end
    if InCombat() then return false end

    local nativeBags = BearMinimum.CraftCache.NativeBags
    local content = type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function"
        and nativeBags.GetUtilityContentFrame(panel) or panel
    local frame = CreateFrame("Frame", nil, content)
    frame:SetHeight(FRAME_HEIGHT)

    local keep = MakeButton(frame, "protect")
    local sell = MakeButton(frame, "sell")
    local bank = MakeButton(frame, "warband")
    local de = MakeButton(frame, "disenchant")

    keep:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    sell:SetPoint("LEFT", keep, "RIGHT", GAP, 0)
    bank:SetPoint("LEFT", sell, "RIGHT", GAP, 0)
    de:SetPoint("TOPLEFT", keep, "BOTTOMLEFT", 0, -GAP)

    panel.BearMinimumRuleControls = {
        frame = frame,
        keep = keep,
        sell = sell,
        bank = bank,
        de = de,
        byAction = {
            protect = keep,
            sell = sell,
            warband = bank,
            disenchant = de,
        },
    }
    if type(panel.HookScript) == "function" and not panel.BearMinimumRuleModeClearHook then
        panel.BearMinimumRuleModeClearHook = true
        panel:HookScript("OnHide", function() Controls.ClearActiveMode() end)
    end
    ApplyProfessionVisibility(panel.BearMinimumRuleControls, true)
    RefreshModeVisuals(panel.BearMinimumRuleControls)
    frame:Show()
    return true
end

local function FitWidths(panel, controls)
    local nativeBags = BearMinimum.CraftCache.NativeBags
    local content = type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function"
        and nativeBags.GetUtilityContentFrame(panel) or nil
    local width = content and content.GetWidth and tonumber(content:GetWidth() or 0) or 0
    if width <= 0 then width = 140 end
    width = math.max(120, math.floor(width + 0.5))
    controls.frame:SetWidth(width)

    local each = math.floor((width - (GAP * 2)) / 3)
    controls.keep:SetWidth(each)
    controls.sell:SetWidth(each)
    controls.bank:SetWidth(width - (each * 2) - (GAP * 2))
    controls.de:SetWidth(width)
end

function Controls.Refresh(panel)
    panel = panel or panelAttached or (_G and _G.BearMinimumBagUtilityPanel)
    if not SafeShown(panel) then return end
    if InCombat() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false
    if not EnsureControls(panel) then return end

    local controls = panel.BearMinimumRuleControls
    ApplyProfessionVisibility(controls, true)
    FitWidths(panel, controls)
    RefreshModeVisuals(controls)
    controls.frame:Show()
    Reflow(panel)

    local vendor = BearMinimum.CraftCache.NativeVendorControls
    if type(vendor) == "table" and type(vendor.Refresh) == "function" then vendor.Refresh(panel) end
end

local function ApplyActiveModeToButton(button)
    if not activeAction then return end
    if InCombat() then
        combatRefreshPending = true
        if CCACHE_Print then CCACHE_Print("Item rules are unavailable during combat.") end
        return
    end
    local item = BuildRuleItem(button)
    if not item then return end
    if ApplyRuleToItem(activeAction, item) then
        local panel = panelAttached or (_G and _G.BearMinimumBagUtilityPanel)
        RefreshRelatedSurfaces(panel)
    end
end

-- CS-182: only the new, synchronous no-refund popup caused by the user's
-- deliberate cosmetic right-click may be accepted. Do not observe or accept
-- other popups, delayed callbacks, automatic item use, or combat actions.
local appearanceUse = setmetatable({}, { __mode = "k" })
local appearanceRefundDialog = "USE_NO_REFUND_CONFIRM"

local function AppearanceClickAllowed(mouseButton)
    if mouseButton ~= "RightButton" or InCombat() or activeAction then return false end
    if type(IsModifiedClick) ~= "function" or IsModifiedClick() then return false end
    if type(GetCursorInfo) ~= "function" or GetCursorInfo() ~= nil then return false end
    if type(SpellIsTargeting) ~= "function" or SpellIsTargeting() then return false end
    if SafeShown(MerchantFrame) or SafeShown(SendMailFrame) or SafeShown(TradeFrame)
        or SafeShown(BankFrame) or SafeShown(AuctionHouseFrame) then return false end
    return true
end

local function PrepareAppearanceConfirmation(button, mouseButton)
    appearanceUse[button] = nil
    if not AppearanceClickAllowed(mouseButton) then return end
    if type(StaticPopup_FindVisible) ~= "function" or type(StaticPopup_OnClick) ~= "function"
        or StaticPopup_FindVisible(appearanceRefundDialog) then return end
    if not C_Item or type(C_Item.IsCosmeticItem) ~= "function"
        or type(C_Item.CanBeRefunded) ~= "function"
        or type(C_Item.GetItemGUID) ~= "function" or not ItemLocation then return end

    local item = BuildRuleItem(button)
    if not item or item.isLocked or item.count ~= 1 or not item.link
        or type(item.bag) ~= "number" or item.bag < 0 or item.bag > 4
        or type(item.slot) ~= "number" then return end
    local ok, guid = pcall(function()
        local location = ItemLocation:CreateFromBagAndSlot(item.bag, item.slot)
        if not location or not location:IsValid() or C_Item.CanBeRefunded(location) ~= true then return end
        -- The live Response Team's Vestments test (275172) proved that
        -- appearance-learning cosmetics may have no GetItemSpell result.
        -- Require Blizzard's cosmetic classification, refundable location,
        -- unchanged GUID and the fresh, exact item-use dialog instead.
        if C_Item.IsCosmeticItem(item.itemID) ~= true then return end
        return C_Item.GetItemGUID(location)
    end)
    if not ok or type(guid) ~= "string" or guid == "" then return end
    appearanceUse[button] = { bag = item.bag, slot = item.slot, guid = guid }
end

local function ConfirmAppearanceUse(button, mouseButton)
    local pending = appearanceUse[button]
    appearanceUse[button] = nil
    if not pending or not AppearanceClickAllowed(mouseButton) then return end
    local bag, slot = BagAndSlot(button)
    if bag ~= pending.bag or slot ~= pending.slot then return end
    local ok, guid = pcall(function()
        local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
        if location and location:IsValid() then return C_Item.GetItemGUID(location) end
    end)
    if not ok or guid ~= pending.guid then return end
    local dialog = StaticPopup_FindVisible(appearanceRefundDialog)
    if not dialog or dialog.which ~= appearanceRefundDialog or not SafeShown(dialog) then return end
    -- Native acceptance path, during the originating hardware-click dispatch.
    -- No retry and no attempt to bypass a protected or failed native action.
    StaticPopup_OnClick(dialog, 1)
end

local function ObserveButton(button)
    if InCombatLockdown and InCombatLockdown() then return end
    if not button or observedButtons[button] or type(button.HookScript) ~= "function" then return end
    observedButtons[button] = true
    if type(CCACHE_IsEnabled) ~= "function" or CCACHE_IsEnabled() then
        button:HookScript("PreClick", PrepareAppearanceConfirmation)
        button:HookScript("PostClick", ConfirmAppearanceUse)
    end
    button:HookScript("OnMouseUp", function(clickedButton, mouseButton)
        if mouseButton == "MiddleButton" and activeAction then ApplyActiveModeToButton(clickedButton) end
    end)
end

local function InstallObserverHook()
    if observerHookInstalled or type(hooksecurefunc) ~= "function" then return end
    local mixin = _G and _G.ContainerFrameItemButtonMixin
    if type(mixin) == "table" and type(mixin.OnEnter) == "function" then
        hooksecurefunc(mixin, "OnEnter", function(button) ObserveButton(button) end)
        observerHookInstalled = true
    end
end

function Controls.Attach(panel)
    if not panel then return end
    panelAttached = panel
    if not EnsureControls(panel) then return end
    if SafeShown(panel) then Controls.Refresh(panel) end
end

local function WrapDisenchantAttachment()
    local de = BearMinimum.CraftCache.NativeDisenchantControls
    if type(de) ~= "table" or type(de.Attach) ~= "function" or de.BearMinimumRuleAttachWrapped then return end
    local originalAttach = de.Attach
    de.Attach = function(panel)
        originalAttach(panel)
        Controls.Attach(panel)
    end
    de.BearMinimumRuleAttachWrapped = true
end

InstallObserverHook()
WrapDisenchantAttachment()
local existingPanel = _G and _G.BearMinimumBagUtilityPanel
if existingPanel then Controls.Attach(existingPanel) end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "Blizzard_UIPanels_Game" then return end
    InstallObserverHook()
    WrapDisenchantAttachment()
    if eventName == "PLAYER_REGEN_ENABLED" and combatRefreshPending and SafeShown(panelAttached) then
        Controls.Refresh(panelAttached)
    end
end)
