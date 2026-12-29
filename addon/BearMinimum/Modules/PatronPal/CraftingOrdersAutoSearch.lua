-- CS-160: make Crafting Orders tab changes reliably populate their order list.
-- Blizzard already requests orders during the tab OnClick. BearMinimum follows that
-- transition with one bounded, deferred native request equivalent to Search.
-- This runs only while the Crafting Orders browse page is visible.

local SEARCH_DELAY = 0.20
local searchSerial = 0
local installed = false

local function FrameVisible(frame)
    if not frame then return false end
    if type(frame.IsVisible) == "function" then
        local ok, visible = pcall(frame.IsVisible, frame)
        if ok then return visible == true end
    end
    if type(frame.IsShown) == "function" then
        local ok, shown = pcall(frame.IsShown, frame)
        return ok and shown == true
    end
    return false
end

local function SupportedOrderType(orderType)
    local types = Enum and Enum.CraftingOrderType
    if not types then return false end
    return orderType == types.Public
        or orderType == types.Guild
        or orderType == types.Personal
        or orderType == types.Npc
end

local function ScheduleTabSearch(page, orderType)
    if not (page and SupportedOrderType(orderType)) then return end
    if not (C_Timer and type(C_Timer.After) == "function") then return end

    searchSerial = searchSerial + 1
    local serial = searchSerial

    C_Timer.After(SEARCH_DELAY, function()
        if serial ~= searchSerial then return end
        if not (page and page.orderType == orderType) then return end
        if not (FrameVisible(page) and FrameVisible(page.BrowseFrame)) then return end
        if type(page.RequestOrders) ~= "function" then return end

        -- Mirror Blizzard's Search button request instead of synthesizing a click.
        if type(page.ClearCachedRequests) == "function" then
            pcall(page.ClearCachedRequests, page)
        end
        pcall(page.RequestOrders, page, nil, false, false)
    end)
end

local function Install()
    if installed or type(hooksecurefunc) ~= "function" then return end
    local mixin = _G and _G.ProfessionsCraftingOrderPageMixin
    if not (type(mixin) == "table" and type(mixin.SetCraftingOrderType) == "function") then return end

    local ok = pcall(hooksecurefunc, mixin, "SetCraftingOrderType", function(self, orderType)
        ScheduleTabSearch(self, orderType)
    end)
    if ok then installed = true end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")
eventFrame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" and addonName ~= "Blizzard_Professions" and addonName ~= "BearMinimum" then
        return
    end
    Install()
end)

Install()
