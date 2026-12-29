BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

-- CraftCache AH Buy/Browse embed.
--
-- The important safety rule is: move Blizzard's real Buy/Browse frames, but do
-- not replace their behavior.  These frames expect their parent to provide
-- AuctionHouseFrame callback/mixin methods, so the CraftCache host delegates
-- those parent calls back to the real AuctionHouseFrame while the visible frames
-- are temporarily anchored in CraftCache.

local EMBED_HEIGHT = 482
local SEARCH_HEIGHT = 40
local BODY_GAP = 4
local CATEGORY_WIDTH = 168
local RESULT_SCROLL_ALLOWANCE = 18

local state = {
    active = false,
    releasing = false,
    host = nil,
    parts = nil,
    originals = {},
    restoreOrder = {},
    delegates = {},
    hidden = {},
}

local SafeCall = BM_SafeCall

local function SafeMethod(frame, key, ...)
    if not frame or type(frame[key]) ~= "function" then return nil end
    return SafeCall(frame[key], frame, ...)
end

local function SaveOriginal(frame)
    if not frame or state.originals[frame] then return end

    local points = {}
    if frame.GetNumPoints and frame.GetPoint then
        local okCount, count = pcall(frame.GetNumPoints, frame)
        count = okCount and tonumber(count or 0) or 0
        for index = 1, count do
            local okPoint, point, relativeTo, relativePoint, xOfs, yOfs = pcall(frame.GetPoint, frame, index)
            if okPoint and point then
                points[#points + 1] = { point, relativeTo, relativePoint, xOfs, yOfs }
            end
        end
    end

    state.originals[frame] = {
        parent = SafeMethod(frame, "GetParent"),
        points = points,
        width = SafeMethod(frame, "GetWidth"),
        height = SafeMethod(frame, "GetHeight"),
        strata = SafeMethod(frame, "GetFrameStrata"),
        level = SafeMethod(frame, "GetFrameLevel"),
        scale = SafeMethod(frame, "GetScale"),
        shown = SafeMethod(frame, "IsShown") == true,
    }
    state.restoreOrder[#state.restoreOrder + 1] = frame
end

local function RestoreFrame(frame, original)
    if not frame or type(original) ~= "table" then return end

    if frame.SetParent then pcall(frame.SetParent, frame, original.parent) end
    if frame.ClearAllPoints then pcall(frame.ClearAllPoints, frame) end
    if frame.SetSize and tonumber(original.width or 0) and tonumber(original.height or 0) then
        local width = tonumber(original.width or 0) or 0
        local height = tonumber(original.height or 0) or 0
        if width > 0 and height > 0 then pcall(frame.SetSize, frame, width, height) end
    end
    if frame.SetScale and original.scale then pcall(frame.SetScale, frame, original.scale) end
    if frame.SetFrameStrata and original.strata then pcall(frame.SetFrameStrata, frame, original.strata) end
    if frame.SetFrameLevel and original.level then pcall(frame.SetFrameLevel, frame, original.level) end

    if frame.SetPoint and type(original.points) == "table" then
        for _, point in ipairs(original.points) do
            pcall(frame.SetPoint, frame, point[1], point[2], point[3], point[4], point[5])
        end
    end

    if original.shown then
        if frame.Show then pcall(frame.Show, frame) end
    else
        if frame.Hide then pcall(frame.Hide, frame) end
    end
end

local function SetFrameHostLayer(frame, host, extraLevel)
    if not (frame and host) then return end
    if frame.SetFrameStrata and host.GetFrameStrata then
        local strata = SafeMethod(host, "GetFrameStrata")
        if strata then pcall(frame.SetFrameStrata, frame, strata) end
    end
    if frame.SetFrameLevel and host.GetFrameLevel then
        local level = tonumber(SafeMethod(host, "GetFrameLevel") or 1) or 1
        pcall(frame.SetFrameLevel, frame, level + (extraLevel or 10))
    end
end

local function AddDelegate(host, auctionHouseFrame, key)
    if not (host and auctionHouseFrame and key) then return end
    if host[key] ~= nil or type(auctionHouseFrame[key]) ~= "function" then return end

    local method = auctionHouseFrame[key]
    host[key] = function(_, ...)
        return method(auctionHouseFrame, ...)
    end
    state.delegates[host] = state.delegates[host] or {}
    state.delegates[host][key] = true
end

local REQUIRED_PARENT_METHODS = {
    "RegisterCallback",
    "UnregisterCallback",
    "TriggerEvent",
    "SetSearchText",
    "RefreshSearchResults",
    "StartSearch",
    "StartItemSearch",
    "StartCommoditiesSearch",
    "SearchForItem",
    "SearchForItemKey",
    "SetDisplayMode",
    "GetDisplayMode",
    "SetSelectedCategory",
    "GetSelectedCategory",
    "GetSelectedCategoryIndex",
    "CategorySelected",
    "OnCategorySelected",
    "UpdateSearchResults",
    "UpdateBrowseResults",
    "OnSearchResultsReceived",
}

local function InstallParentProxy(host, auctionHouseFrame)
    if not (host and auctionHouseFrame) then return end

    for key, value in pairs(auctionHouseFrame) do
        if type(key) == "string" and type(value) == "function" then
            AddDelegate(host, auctionHouseFrame, key)
        end
    end
    for _, key in ipairs(REQUIRED_PARENT_METHODS) do
        AddDelegate(host, auctionHouseFrame, key)
    end
end

local function ClearParentProxy()
    for host, keys in pairs(state.delegates) do
        if host and type(keys) == "table" then
            for key in pairs(keys) do
                host[key] = nil
            end
        end
    end
    state.delegates = {}
end

local function EnsureHostVisuals(host)
    if not host then return end
    if host.SetClipsChildren then pcall(host.SetClipsChildren, host, true) end
    if not host.CraftCacheAHEmbedBackground and host.CreateTexture then
        local bg = host:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(host)
        if bg.SetColorTexture then bg:SetColorTexture(0.015, 0.015, 0.015, 0.78) end
        host.CraftCacheAHEmbedBackground = bg
    end
end

local function ShowHostMessage(host, text)
    if not host then return end
    EnsureHostVisuals(host)
    local label = host.CraftCacheAHEmbedMessage
    if not label and host.CreateFontString then
        label = host:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("CENTER", host, "CENTER", 0, 0)
        label:SetWidth(560)
        label:SetJustifyH("CENTER")
        label:SetWordWrap(true)
        host.CraftCacheAHEmbedMessage = label
    end
    if label then
        label:SetText(text or "")
        label:Show()
    end
end

local function HideHostMessage(host)
    if host and host.CraftCacheAHEmbedMessage then host.CraftCacheAHEmbedMessage:Hide() end
end

local function ResolveParts()
    local ah = _G and _G.AuctionHouseFrame or nil
    if not ah then return nil end
    return {
        ah = ah,
        search = ah.SearchBar,
        categories = ah.CategoriesList,
        browse = ah.BrowseResultsFrame,
        itemBuy = ah.ItemBuyFrame,
        commoditiesBuy = ah.CommoditiesBuyFrame,
        wowToken = ah.WoWTokenResults,
        buyDialog = ah.BuyDialog,
    }
end

local function HideOnlyKnownCurrencyChrome(parts)
    -- The requested embed excludes the AH chrome money display.  Do not hide the
    -- item/commodity buy price frames; those are functional purchase controls.
    if not parts or not parts.ah then return end
    local money = parts.ah.MoneyFrame or parts.ah.MoneyDisplayFrame or parts.ah.MoneyFrameBorder
    if money then
        SaveOriginal(money)
        state.hidden[money] = true
        SafeMethod(money, "Hide")
    end
end

local function PrepareFrame(frame, host, levelBump)
    if not (frame and host) then return false end
    SaveOriginal(frame)
    if frame.SetParent then pcall(frame.SetParent, frame, host) end
    if frame.ClearAllPoints then pcall(frame.ClearAllPoints, frame) end
    if frame.SetScale then pcall(frame.SetScale, frame, 1) end
    SetFrameHostLayer(frame, host, levelBump or 10)
    return true
end

local function AnchorSearch(host, search)
    if not PrepareFrame(search, host, 24) then return false end
    if search.SetHeight then pcall(search.SetHeight, search, SEARCH_HEIGHT) end
    if search.SetPoint then
        pcall(search.SetPoint, search, "TOPLEFT", host, "TOPLEFT", CATEGORY_WIDTH, 0)
        pcall(search.SetPoint, search, "TOPRIGHT", host, "TOPRIGHT", -2, 0)
    end
    SafeMethod(search, "Show")
    return true
end

local function AnchorCategories(host, categories)
    if not PrepareFrame(categories, host, 14) then return false end
    if categories.SetWidth then pcall(categories.SetWidth, categories, CATEGORY_WIDTH) end
    if categories.SetPoint then
        pcall(categories.SetPoint, categories, "TOPLEFT", host, "TOPLEFT", 0, -(SEARCH_HEIGHT + BODY_GAP))
        pcall(categories.SetPoint, categories, "BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
    end
    SafeMethod(categories, "Show")
    return true
end

local function AnchorBrowse(host, categories, browse)
    if not PrepareFrame(browse, host, 16) then return false end
    if browse.SetPoint then
        if categories then
            pcall(browse.SetPoint, browse, "TOPLEFT", categories, "TOPRIGHT", 0, 0)
        else
            pcall(browse.SetPoint, browse, "TOPLEFT", host, "TOPLEFT", CATEGORY_WIDTH, -(SEARCH_HEIGHT + BODY_GAP))
        end
        pcall(browse.SetPoint, browse, "BOTTOMRIGHT", host, "BOTTOMRIGHT", -RESULT_SCROLL_ALLOWANCE, 0)
    end
    SafeMethod(browse, "Show")
    return true
end

local function AnchorBuyDisplayFrame(host, frame, levelBump)
    if not PrepareFrame(frame, host, levelBump or 18) then return false end
    if frame.SetPoint then
        pcall(frame.SetPoint, frame, "TOPLEFT", host, "TOPLEFT", CATEGORY_WIDTH, -(SEARCH_HEIGHT + BODY_GAP))
        pcall(frame.SetPoint, frame, "BOTTOMRIGHT", host, "BOTTOMRIGHT", -2, 0)
    end
    -- Preserve Blizzard's own shown/hidden display-mode state.  These frames are
    -- only shown by Blizzard after a result is selected.
    local original = state.originals[frame]
    if original and original.shown then SafeMethod(frame, "Show") else SafeMethod(frame, "Hide") end
    return true
end

local function AnchorFloatingBuyDialog(host, dialog)
    if not PrepareFrame(dialog, host, 90) then return false end
    if dialog.SetFrameStrata and host.GetFrameStrata then
        local strata = SafeMethod(host, "GetFrameStrata")
        if strata then pcall(dialog.SetFrameStrata, dialog, strata) end
    end
    if dialog.SetFrameLevel and host.GetFrameLevel then
        local level = tonumber(SafeMethod(host, "GetFrameLevel") or 1) or 1
        pcall(dialog.SetFrameLevel, dialog, level + 90)
    end
    if dialog.SetPoint then
        pcall(dialog.SetPoint, dialog, "CENTER", host, "CENTER", CATEGORY_WIDTH * 0.5, -18)
    end
    local original = state.originals[dialog]
    if original and original.shown then SafeMethod(dialog, "Show") else SafeMethod(dialog, "Hide") end

    if dialog.HookScript and not dialog.CraftCacheAHEmbedOnShowHooked then
        dialog.CraftCacheAHEmbedOnShowHooked = true
        dialog:HookScript("OnShow", function(self)
            local activeHost = state and state.active and state.host or nil
            if not activeHost or not self or SafeMethod(self, "GetParent") ~= activeHost then return end
            if self.ClearAllPoints then pcall(self.ClearAllPoints, self) end
            if self.SetPoint then pcall(self.SetPoint, self, "CENTER", activeHost, "CENTER", CATEGORY_WIDTH * 0.5, -18) end
            SetFrameHostLayer(self, activeHost, 90)
        end)
    end
    return true
end

local function AnchorOptionalBuyFrames(host, parts)
    if not parts then return end
    AnchorBuyDisplayFrame(host, parts.itemBuy, 18)
    AnchorBuyDisplayFrame(host, parts.commoditiesBuy, 18)
    AnchorBuyDisplayFrame(host, parts.wowToken, 18)
    AnchorFloatingBuyDialog(host, parts.buyDialog)
end

local function AuctionHouseBuyTabIsActive(ah)
    if not ah then return false end
    local selectedTab = tonumber(ah.selectedTab or 0) or 0
    return selectedTab == 0 or selectedTab == 1
end

local function ShouldReleaseEmbed()
    if not state.active then return false end
    local host = state.host
    if not host or not host.IsShown or not host:IsShown() then return true end
    local parts = state.parts
    local ah = parts and parts.ah or (_G and _G.AuctionHouseFrame or nil)
    if not ah or not ah.IsShown or not ah:IsShown() then return true end
    if not AuctionHouseBuyTabIsActive(ah) then return true end
    if InCombatLockdown and InCombatLockdown() then return true end
    return false
end

local watchTicker = nil
local function InstallHostWatchdog(host)
    if watchTicker then watchTicker:Cancel(); watchTicker = nil end
    if not host or not (C_Timer and type(C_Timer.NewTicker) == "function") then return end
    watchTicker = C_Timer.NewTicker(0.25, function()
        if state.host ~= host then
            if watchTicker then watchTicker:Cancel(); watchTicker = nil end
            return
        end
        if ShouldReleaseEmbed() then
            CCACHE_ReleaseAuctionHouseBuyEmbed()
        end
    end)
end

local function ClearHostWatchdog(host)
    if watchTicker then watchTicker:Cancel(); watchTicker = nil end
    if host then host.CraftCacheAHEmbedWatchElapsed = nil end
end

local function AttachParts(host, parts)
    if not (host and parts and parts.ah) then return false, "missing" end
    if not (parts.search and parts.categories and parts.browse) then return false, "incomplete" end

    InstallParentProxy(host, parts.ah)
    HideOnlyKnownCurrencyChrome(parts)

    local okSearch = AnchorSearch(host, parts.search)
    local okCategories = AnchorCategories(host, parts.categories)
    local okBrowse = AnchorBrowse(host, parts.categories, parts.browse)
    AnchorOptionalBuyFrames(host, parts)

    if not (okSearch and okCategories and okBrowse) then return false, "anchor" end
    return true
end

function CCACHE_GetAuctionHouseBuyEmbedHeight()
    return EMBED_HEIGHT
end

function CCACHE_ReleaseAuctionHouseBuyEmbed()
    if state.releasing then return end
    if not state.active and not next(state.originals) then return end

    state.releasing = true
    local host = state.host
    ClearHostWatchdog(host)

    local restored = {}
    for index = #state.restoreOrder, 1, -1 do
        local frame = state.restoreOrder[index]
        local original = state.originals[frame]
        if frame and original then
            RestoreFrame(frame, original)
            restored[frame] = true
        end
    end
    for frame, original in pairs(state.originals) do
        if frame and original and not restored[frame] then RestoreFrame(frame, original) end
    end
    ClearParentProxy()

    state.originals = {}
    state.restoreOrder = {}
    state.hidden = {}
    state.active = false
    state.host = nil
    state.parts = nil
    state.releasing = false
end

function CCACHE_AttachAuctionHouseBuyEmbed(host)
    if not host then return false, "missing_host" end

    if InCombatLockdown and InCombatLockdown() then
        ShowHostMessage(host, "Auction House embed is paused during combat.")
        return false, "combat"
    end

    EnsureHostVisuals(host)

    local parts = ResolveParts()
    if not parts then
        ShowHostMessage(host, "Open the Blizzard Auction House to show the Buy/Browse panel here.")
        return false, "missing_ah"
    end

    if parts.ah.IsShown and not parts.ah:IsShown() then
        ShowHostMessage(host, "Open the Blizzard Auction House to show the Buy/Browse panel here.")
        return false, "ah_hidden"
    end

    if not AuctionHouseBuyTabIsActive(parts.ah) then
        ShowHostMessage(host, "Switch the Blizzard Auction House to the Buy tab to show it here.")
        return false, "wrong_ah_tab"
    end

    HideHostMessage(host)
    CCACHE_ReleaseAuctionHouseBuyEmbed()
    EnsureHostVisuals(host)

    local attached, reason = AttachParts(host, parts)
    if not attached then
        ShowHostMessage(host, "The Blizzard AH Buy/Browse frames were not ready yet. Switch to the AH Buy tab, then refresh CraftCache.")
        CCACHE_ReleaseAuctionHouseBuyEmbed()
        return false, reason or "attach_failed"
    end

    state.active = true
    state.host = host
    state.parts = parts
    InstallHostWatchdog(host)
    return true
end

function CCACHE_IsAuctionHouseBuyEmbedActive()
    return state.active == true
end

local events = CreateFrame and CreateFrame("Frame") or nil
if events and events.RegisterEvent then
    pcall(events.RegisterEvent, events, "AUCTION_HOUSE_CLOSED")
    pcall(events.RegisterEvent, events, "PLAYER_REGEN_DISABLED")
    events:SetScript("OnEvent", function()
        CCACHE_ReleaseAuctionHouseBuyEmbed()
    end)
end
