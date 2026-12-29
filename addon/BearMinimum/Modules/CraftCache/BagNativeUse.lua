-- BearMinimum: exact bag-slot use on the existing secure CraftCache tile (CS-075 / CS-105 / CS-103).
-- Ordinary right-click remains one hardware click on the SecureActionButtonTemplate
-- created by Panel.lua. Out of combat, that same tile is prepared with an exact
-- /use <bag> <slot> secure macro so equippable appearance-learning items follow
-- bag-slot use semantics instead of generic item/equip semantics. Secure attributes
-- are prepared during panel show/refresh, never from the hardware-click path.
-- Send Mail and vendor contexts keep their existing dedicated owners.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local hookedTiles = setmetatable({}, { __mode = "k" })
local panelRefreshHooked = false

local function IsCraftCacheSendMailOpen()
    local sendMailFrame = _G and _G.SendMailFrame
    return sendMailFrame and sendMailFrame.IsShown and sendMailFrame:IsShown() == true
end

local function IsCraftCacheVendorOpen()
    return MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() == true
end

local function GetCraftCacheTileBagSlot(button)
    if not button or not button.GetAttribute then return nil, nil end
    local bag = tonumber(button:GetAttribute("bag") or button:GetAttribute("bag2") or button:GetAttribute("bag-RightButton"))
    local slot = tonumber(button:GetAttribute("slot") or button:GetAttribute("slot2") or button:GetAttribute("slot-RightButton"))
    if bag == nil or slot == nil then return nil, nil end
    return bag, slot
end

local function PrepareCraftCacheExactSlotMacro(button, bag, slot)
    if not button or not button.SetAttribute then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if bag == nil or slot == nil then return false end

    -- CS-103: protected attributes may only be changed from the out-of-combat
    -- refresh/show preparation path. The retained PreClick hook below is
    -- intentionally read-only with respect to secure attributes.
    if button.CraftCacheNativeUseRefreshPreparing ~= true then return false end

    local macroText = "/use " .. tostring(bag) .. " " .. tostring(slot)

    -- Replace Panel.lua's generic secure item action on the existing secure tile.
    -- No child/proxy button participates in the protected hardware click.
    button:SetAttribute("item", nil)
    button:SetAttribute("item2", nil)
    button:SetAttribute("*item2", nil)
    button:SetAttribute("item-RightButton", nil)
    button:SetAttribute("clickbutton2", nil)
    button:SetAttribute("*clickbutton2", nil)
    button:SetAttribute("clickbutton-RightButton", nil)

    button:SetAttribute("type2", "macro")
    button:SetAttribute("*type2", "macro")
    button:SetAttribute("type-RightButton", "macro")
    button:SetAttribute("macrotext2", macroText)
    button:SetAttribute("*macrotext2", macroText)
    button:SetAttribute("macrotext-RightButton", macroText)

    -- Preserve exact slot identity for the already-installed Send Mail owner and
    -- for any later refresh/discovery that needs the tile's container identity.
    button:SetAttribute("bag", bag)
    button:SetAttribute("slot", slot)
    button:SetAttribute("bag2", bag)
    button:SetAttribute("slot2", slot)
    button:SetAttribute("*bag2", bag)
    button:SetAttribute("*slot2", slot)
    button:SetAttribute("bag-RightButton", bag)
    button:SetAttribute("slot-RightButton", slot)
    return true
end

local function IsCraftCacheSecureItemTile(frame)
    if not frame or not frame.GetAttribute or not frame.HookScript then return false end
    local actionType = frame:GetAttribute("type2") or frame:GetAttribute("*type2") or frame:GetAttribute("type-RightButton")
    if actionType ~= "item" and actionType ~= "macro" then return false end
    local bag, slot = GetCraftCacheTileBagSlot(frame)
    return bag ~= nil and slot ~= nil
end

local function PrepareCraftCacheNativeUseTile(frame)
    if not IsCraftCacheSecureItemTile(frame) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if IsCraftCacheSendMailOpen() or IsCraftCacheVendorOpen() then return false end

    local bag, slot = GetCraftCacheTileBagSlot(frame)
    if bag == nil or slot == nil then return false end
    if C_Container and C_Container.GetContainerItemInfo then
        local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if not okInfo or not info or info.isLocked then return false end
    end

    frame.CraftCacheNativeUseRefreshPreparing = true
    local prepared = PrepareCraftCacheExactSlotMacro(frame, bag, slot)
    frame.CraftCacheNativeUseRefreshPreparing = nil
    return prepared == true
end

local function HookCraftCacheNativeUseTile(frame)
    if not IsCraftCacheSecureItemTile(frame) or hookedTiles[frame] then return end
    hookedTiles[frame] = true

    -- Retained only as a read-only compatibility hook. Exact secure macro
    -- attributes are already installed by PrepareCraftCacheNativeUseTile during
    -- panel show/refresh, before the hardware click begins.
    frame:HookScript("PreClick", function(self, mouseButton)
        if mouseButton ~= "RightButton" then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if IsCraftCacheSendMailOpen() or IsCraftCacheVendorOpen() then return end

        local bag, slot = GetCraftCacheTileBagSlot(self)
        if bag == nil or slot == nil then return end
        if C_Container and C_Container.GetContainerItemInfo then
            local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            if not okInfo or not info or info.isLocked then return end
        end

        -- This call intentionally cannot mutate secure attributes because the
        -- refresh-only preparation guard is not active during PreClick.
        PrepareCraftCacheExactSlotMacro(self, bag, slot)
    end)
end

local function ScanCraftCacheNativeUseTiles(frame)
    if not frame then return end
    PrepareCraftCacheNativeUseTile(frame)
    HookCraftCacheNativeUseTile(frame)
    if not frame.GetChildren then return end

    local children = { frame:GetChildren() }
    for _, child in ipairs(children) do
        ScanCraftCacheNativeUseTiles(child)
    end
end

local function RefreshCraftCacheNativeUseHooks()
    local craftCachePanel = _G and _G.BearMinimumCraftCachePanel
    if not craftCachePanel then return end

    if not panelRefreshHooked and type(craftCachePanel.CraftCacheRefresh) == "function" and type(hooksecurefunc) == "function" then
        panelRefreshHooked = true
        hooksecurefunc(craftCachePanel, "CraftCacheRefresh", function()
            ScanCraftCacheNativeUseTiles(craftCachePanel)
        end)
    end

    ScanCraftCacheNativeUseTiles(craftCachePanel)
end

if type(hooksecurefunc) == "function" and type(CCACHE_ShowBearMinimumPanel) == "function" then
    hooksecurefunc("CCACHE_ShowBearMinimumPanel", RefreshCraftCacheNativeUseHooks)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0, RefreshCraftCacheNativeUseHooks)
else
    RefreshCraftCacheNativeUseHooks()
end
