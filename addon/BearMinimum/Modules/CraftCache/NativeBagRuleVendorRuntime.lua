-- BearMinimum: CS-132 runtime bridge for transient native-bag rule modes and merchant auto-sell.
-- The existing CraftCache routing engine remains the sole authority for whether an item may vendor.
-- This file only drives that existing VEND route at merchant open and makes rule-mode deactivation explicit.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local RuleControls = BearMinimum.CraftCache.NativeRuleControls
local selectedAction
local wrappedButtons = setmetatable({}, { __mode = "k" })
local merchantGeneration = 0
local selling = false
local MAX_IDLE_RETRIES = 12
local MAX_SELL_STEPS = 100
local RETRY_DELAY = 0.25

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function MerchantOpen()
    if InCombat() then return false end
    if not MerchantFrame or type(MerchantFrame.IsShown) ~= "function" or not MerchantFrame:IsShown() then return false end
    -- Retail has used nil/0/1 for the normal vendor tab across UI revisions. Only an explicit
    -- Buyback tab value should block selling.
    if tonumber(MerchantFrame.selectedTab) == 2 then return false end
    return C_Container and type(C_Container.UseContainerItem) == "function"
end

local function ClearMode()
    selectedAction = nil
    if type(RuleControls) == "table" and type(RuleControls.ClearActiveMode) == "function" then
        RuleControls.ClearActiveMode()
    end
end

local function ForceButtonOff(button)
    if not button then return end
    if button.UnlockHighlight then button:UnlockHighlight() end
    local font = button.GetFontString and button:GetFontString()
    if font and font.SetTextColor then font:SetTextColor(1, 1, 1, 1) end
end

local function WrapRuleButtons(panel)
    if type(RuleControls) ~= "table" or not panel then return end
    local controls = panel.BearMinimumRuleControls
    if type(controls) ~= "table" or type(controls.byAction) ~= "table" then return end

    for action, button in pairs(controls.byAction) do
        if button and not wrappedButtons[button] and type(button.GetScript) == "function" and type(button.SetScript) == "function" then
            local originalOnClick = button:GetScript("OnClick")
            if type(originalOnClick) == "function" then
                wrappedButtons[button] = true
                button:SetScript("OnClick", function(self, mouseButton, down)
                    if mouseButton and mouseButton ~= "LeftButton" then
                        return originalOnClick(self, mouseButton, down)
                    end

                    if selectedAction == action then
                        -- Do not feed the second click back through the toggle. Clear the authoritative
                        -- local mode directly so both behavior and presentation are unambiguously off.
                        ClearMode()
                        ForceButtonOff(self)
                        return
                    end

                    -- Start every activation from a known unarmed state. This prevents a stale local
                    -- action from surviving a visual refresh or a prior bag session.
                    ClearMode()
                    selectedAction = action
                    originalOnClick(self, mouseButton or "LeftButton", down)
                end)
            end
        end
    end

    if type(panel.HookScript) == "function" and not panel.BearMinimumRuleVendorRuntimeHideHook then
        panel.BearMinimumRuleVendorRuntimeHideHook = true
        panel:HookScript("OnHide", function()
            ClearMode()
        end)
    end
end

local function InstallRuleBridge()
    RuleControls = BearMinimum.CraftCache.NativeRuleControls
    if type(RuleControls) ~= "table" then return end

    if not RuleControls.BearMinimumRuleVendorRuntimeClearWrapped and type(RuleControls.ClearActiveMode) == "function" then
        local originalClear = RuleControls.ClearActiveMode
        RuleControls.ClearActiveMode = function(...)
            selectedAction = nil
            return originalClear(...)
        end
        RuleControls.BearMinimumRuleVendorRuntimeClearWrapped = true
    end

    if not RuleControls.BearMinimumRuleVendorRuntimeAttachWrapped and type(RuleControls.Attach) == "function" then
        local originalAttach = RuleControls.Attach
        RuleControls.Attach = function(panel, ...)
            local result = originalAttach(panel, ...)
            WrapRuleButtons(panel)
            return result
        end
        RuleControls.BearMinimumRuleVendorRuntimeAttachWrapped = true
    end

    if not RuleControls.BearMinimumRuleVendorRuntimeRefreshWrapped and type(RuleControls.Refresh) == "function" then
        local originalRefresh = RuleControls.Refresh
        RuleControls.Refresh = function(panel, ...)
            local result = originalRefresh(panel, ...)
            panel = panel or (_G and _G.BearMinimumBagUtilityPanel)
            WrapRuleButtons(panel)
            return result
        end
        RuleControls.BearMinimumRuleVendorRuntimeRefreshWrapped = true
    end

    local panel = _G and _G.BearMinimumBagUtilityPanel
    if panel then WrapRuleButtons(panel) end
end

local function BagAndSlotItem(bag, slot)
    if not C_Container or type(C_Container.GetContainerItemInfo) ~= "function" then return nil end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if type(info) ~= "table" or info.isLocked == true then return nil end

    local itemID = tonumber(info.itemID or 0) or 0
    if itemID <= 0 then return nil end

    local item = {
        itemID = itemID,
        link = info.hyperlink,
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
        local ok, name, link, quality, itemLevel, _, className, subclassName, _, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(reader, ref)
        if ok then
            item.name = name
            item.link = link or item.link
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

    if (tonumber(item.vendorPrice or 0) or 0) <= 0 and type(GetItemInfo) == "function" then
        local ok, _, _, quality, _, _, _, _, _, _, _, vendorPrice = pcall(GetItemInfo, ref)
        if ok then
            if quality ~= nil then item.quality = quality end
            item.vendorPrice = tonumber(vendorPrice or 0) or 0
        end
    end

    item.totalVendorPrice = (tonumber(item.vendorPrice or 0) or 0) * item.count
    local action = type(CCACHE_GetItemAction) == "function" and CCACHE_GetItemAction(item.itemID, item) or nil
    item.groupKey = action == "sell" and "Sell" or nil
    return item
end

local function IsExistingVendorRoute(bag, slot)
    local item = BagAndSlotItem(bag, slot)
    if not item or item.hasNoValue == true or (tonumber(item.vendorPrice or 0) or 0) <= 0 then return false end

    if type(CCACHE_IsProtected) == "function" then
        local okProtected, protected = pcall(CCACHE_IsProtected, item.itemID, item)
        if okProtected and protected == true then return false end
    end

    -- Native merchant execution must independently require an exact SELL
    -- mark for WuE gear, never an automatic/default VEND recommendation.
    if type(CCACHE_IsWarboundUntilEquipped) == "function"
        and CCACHE_IsWarboundUntilEquipped(item) then
        if type(CCACHE_GetItemAction) ~= "function"
            or CCACHE_GetItemAction(item.itemID, item) ~= "sell" then
            return false
        end
    end
    if type(CCACHE_GetRecommendedRoute) ~= "function" then return false end
    local okRoute, route = pcall(CCACHE_GetRecommendedRoute, item)
    return okRoute and route == "VEND"
end

local function FindVendorCandidate()
    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function" then return nil, nil end

    local seen = {}
    local firstBag = BACKPACK_CONTAINER or 0
    local lastBag = NUM_BAG_SLOTS or 4
    for bag = firstBag, lastBag do
        seen[bag] = true
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            if IsExistingVendorRoute(bag, slot) then return bag, slot end
        end
    end

    local reagentBag = REAGENTBAG_CONTAINER or (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag)
    if reagentBag ~= nil and not seen[reagentBag] then
        local slots = C_Container.GetContainerNumSlots(reagentBag) or 0
        for slot = 1, slots do
            if IsExistingVendorRoute(reagentBag, slot) then return reagentBag, slot end
        end
    end

    return nil, nil
end

local function RunMerchantSell(generation, idleRetries, sellSteps)
    if generation ~= merchantGeneration or not MerchantOpen() then
        selling = false
        return
    end

    local bag, slot = FindVendorCandidate()
    if bag ~= nil and slot ~= nil then
        if sellSteps >= MAX_SELL_STEPS then
            selling = false
            return
        end

        local okUse = pcall(C_Container.UseContainerItem, bag, slot)
        if not okUse then
            selling = false
            return
        end

        C_Timer.After(RETRY_DELAY, function()
            RunMerchantSell(generation, 0, sellSteps + 1)
        end)
        return
    end

    if idleRetries >= MAX_IDLE_RETRIES then
        selling = false
        return
    end

    C_Timer.After(RETRY_DELAY, function()
        RunMerchantSell(generation, idleRetries + 1, sellSteps)
    end)
end

local function StartMerchantSell()
    merchantGeneration = merchantGeneration + 1
    local generation = merchantGeneration
    selling = true
    C_Timer.After(0.10, function()
        RunMerchantSell(generation, 0, 0)
    end)
end

InstallRuleBridge()

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "BearMinimum" and addonName ~= "Blizzard_UIPanels_Game" then return end

    InstallRuleBridge()

    if eventName == "MERCHANT_SHOW" then
        StartMerchantSell()
    elseif eventName == "MERCHANT_CLOSED" then
        merchantGeneration = merchantGeneration + 1
        selling = false
    elseif eventName == "PLAYER_REGEN_ENABLED" and MerchantOpen() and not selling then
        StartMerchantSell()
    end
end)
