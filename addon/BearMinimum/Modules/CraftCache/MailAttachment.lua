BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local hookedTiles = setmetatable({}, { __mode = "k" })
local panelRefreshHooked = false

local SECURE_RIGHT_CLICK_ATTRIBUTES = {
    "type2", "*type2", "type-RightButton",
    "item", "item2", "*item2", "item-RightButton",
    "bag", "slot", "bag2", "slot2", "*bag2", "*slot2",
    "bag-RightButton", "slot-RightButton",
    "macrotext2", "*macrotext2",
}

local function IsCraftCacheSendMailOpen()
    local sendMailFrame = _G and _G.SendMailFrame
    return sendMailFrame and sendMailFrame.IsShown and sendMailFrame:IsShown() == true
end

local function GetCraftCacheTileBagSlot(button)
    if not button or not button.GetAttribute then return nil, nil end
    local bag = tonumber(button:GetAttribute("bag") or button:GetAttribute("bag2") or button:GetAttribute("bag-RightButton"))
    local slot = tonumber(button:GetAttribute("slot") or button:GetAttribute("slot2") or button:GetAttribute("slot-RightButton"))
    if bag == nil or slot == nil then return nil, nil end
    return bag, slot
end

local function ClearCraftCacheMailSecureAction(button)
    if not button or not button.SetAttribute then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    for _, attribute in ipairs(SECURE_RIGHT_CLICK_ATTRIBUTES) do
        button:SetAttribute(attribute, nil)
    end
    return true
end

local function CanAttachCraftCacheMailItem(bag, slot)
    if bag == nil or slot == nil then return false end
    if not IsCraftCacheSendMailOpen() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if not C_Container or not C_Container.GetContainerItemInfo or not C_Container.UseContainerItem then return false end

    local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not okInfo or not info or info.isLocked then return false end
    return true
end

local function AttachCraftCacheMailItem(button)
    local bag = button and button.CraftCacheMailBag
    local slot = button and button.CraftCacheMailSlot
    if button then
        button.CraftCacheMailBag = nil
        button.CraftCacheMailSlot = nil
    end
    if not CanAttachCraftCacheMailItem(bag, slot) then return false end
    return pcall(C_Container.UseContainerItem, bag, slot) == true
end

local function IsCraftCacheSecureItemTile(frame)
    if not frame or hookedTiles[frame] or not frame.GetAttribute or not frame.HookScript then return false end
    local actionType = frame:GetAttribute("type2") or frame:GetAttribute("*type2") or frame:GetAttribute("type-RightButton")
    if actionType ~= "item" then return false end
    local bag, slot = GetCraftCacheTileBagSlot(frame)
    return bag ~= nil and slot ~= nil
end

local function HookCraftCacheMailTile(frame)
    if not IsCraftCacheSecureItemTile(frame) then return end
    hookedTiles[frame] = true

    frame:HookScript("PreClick", function(self, mouseButton)
        if mouseButton ~= "RightButton" or not IsCraftCacheSendMailOpen() then return end
        local bag, slot = GetCraftCacheTileBagSlot(self)
        self.CraftCacheMailBag = bag
        self.CraftCacheMailSlot = slot
        ClearCraftCacheMailSecureAction(self)
    end)

    frame:HookScript("OnMouseUp", function(self, mouseButton)
        if mouseButton ~= "RightButton" or not IsCraftCacheSendMailOpen() then return end
        AttachCraftCacheMailItem(self)
    end)
end

local function ScanCraftCacheMailTiles(frame)
    if not frame then return end
    HookCraftCacheMailTile(frame)
    if not frame.GetChildren then return end

    local children = { frame:GetChildren() }
    for _, child in ipairs(children) do
        ScanCraftCacheMailTiles(child)
    end
end

local function RefreshCraftCacheMailHooks()
    local craftCachePanel = _G and _G.BearMinimumCraftCachePanel
    if not craftCachePanel then return end

    if not panelRefreshHooked and type(craftCachePanel.CraftCacheRefresh) == "function" and type(hooksecurefunc) == "function" then
        panelRefreshHooked = true
        hooksecurefunc(craftCachePanel, "CraftCacheRefresh", function()
            ScanCraftCacheMailTiles(craftCachePanel)
        end)
    end

    ScanCraftCacheMailTiles(craftCachePanel)
end

if type(hooksecurefunc) == "function" and type(CCACHE_ShowBearMinimumPanel) == "function" then
    hooksecurefunc("CCACHE_ShowBearMinimumPanel", RefreshCraftCacheMailHooks)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0, RefreshCraftCacheMailHooks)
else
    RefreshCraftCacheMailHooks()
end
