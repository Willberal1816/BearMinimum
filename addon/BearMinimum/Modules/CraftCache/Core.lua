BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local function DiagnosticEvent(domain, action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if type(diagnostics) == "table" and type(diagnostics.Event) == "function" then
        diagnostics:Event(domain, action, fields)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:RegisterEvent("MAIL_SEND_SUCCESS")
frame:RegisterEvent("MAIL_SEND_INFO_UPDATE")
frame:RegisterEvent("MAIL_CLOSED")
frame:RegisterEvent("MAIL_SHOW")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:RegisterEvent("ITEM_LOCK_CHANGED")
frame:RegisterEvent("PLAYER_MONEY")
frame:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
frame:RegisterEvent("BANKFRAME_OPENED")
frame:RegisterEvent("BANKFRAME_CLOSED")
frame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")

local function ToggleNativeBags()
    if BearMinimum_CraftCache_OpenBlizzardBags then
        return BearMinimum_CraftCache_OpenBlizzardBags()
    end
    if ToggleAllBags then return ToggleAllBags() end
    if OpenAllBags then return OpenAllBags() end
    return nil
end

local function RegisterModule()
    BearMinimum.CraftCache.name = "CraftCache"
    BearMinimum.CraftCache.title = "CraftCache"
    BearMinimum.CraftCache.description = "Blizzard-native bags with BearMinimum inventory rules, Auction workflow, and Bank movement."
    BearMinimum.CraftCache.icon = "Interface\\Icons\\INV_Misc_Bag_08"
    BearMinimum.CraftCache.build = ToggleNativeBags

    if BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("CraftCache", BearMinimum.CraftCache)
    end
end

local MIN_OPEN_PANEL_REFRESH_INTERVAL = 0.20
local pendingOpenPanelRefresh = false
local pendingKeepScroll = false
local lastOpenPanelRefreshAt = 0
local pendingOpenPanelRefreshDueAt = 0
local pendingOpenPanelRefreshToken = 0
function CCACHE_RequestOpenPanelRefresh(keepScroll, delay)
    if type(CCACHE_IsPanelShown) == "function" and not CCACHE_IsPanelShown() then return end
    pendingKeepScroll = pendingKeepScroll or keepScroll == true
    if InCombatLockdown and InCombatLockdown() then
        pendingOpenPanelRefresh = true
        pendingOpenPanelRefreshDueAt = 0
        pendingOpenPanelRefreshToken = pendingOpenPanelRefreshToken + 1
        DiagnosticEvent("deferred", "panel_refresh_deferred", { reason = "combat", keepScroll = pendingKeepScroll == true })
        return
    end
    local wait = tonumber(delay or 0.05) or 0.05
    if wait < 0.05 then wait = 0.05 end

    local now = GetTime and GetTime() or 0
    local cooldown = MIN_OPEN_PANEL_REFRESH_INTERVAL - (now - lastOpenPanelRefreshAt)
    if cooldown > wait then wait = cooldown end

    local function runRefresh(token)
        if token and token ~= pendingOpenPanelRefreshToken then return end
        if InCombatLockdown and InCombatLockdown() then
            pendingOpenPanelRefresh = true
            pendingOpenPanelRefreshDueAt = 0
            DiagnosticEvent("deferred", "panel_refresh_redeferred", { reason = "combat", keepScroll = pendingKeepScroll == true })
            return
        end
        pendingOpenPanelRefresh = false
        pendingOpenPanelRefreshDueAt = 0
        local keep = pendingKeepScroll == true
        pendingKeepScroll = false
        lastOpenPanelRefreshAt = GetTime and GetTime() or now
        if CCACHE_RefreshOpenPanel then CCACHE_RefreshOpenPanel(keep) end
    end

    local dueAt = now + wait
    if pendingOpenPanelRefresh then
        if dueAt + 0.02 >= (pendingOpenPanelRefreshDueAt or 0) then return end
    end

    pendingOpenPanelRefresh = true
    pendingOpenPanelRefreshDueAt = dueAt
    pendingOpenPanelRefreshToken = pendingOpenPanelRefreshToken + 1
    local token = pendingOpenPanelRefreshToken
    if C_Timer and C_Timer.After then
        C_Timer.After(wait, function() runRefresh(token) end)
    else
        runRefresh(token)
    end
end

local function GetEnhancedDiagnosticsDeferredState()
    local now = GetTime and GetTime() or 0
    local dueIn = 0
    if pendingOpenPanelRefresh and (pendingOpenPanelRefreshDueAt or 0) > now then
        dueIn = pendingOpenPanelRefreshDueAt - now
    end
    return {
        pending = pendingOpenPanelRefresh == true,
        keepScroll = pendingKeepScroll == true,
        dueIn = dueIn,
        combat = InCombatLockdown and InCombatLockdown() == true or false,
    }
end

if BearMinimum.EnhancedDiagnostics and type(BearMinimum.EnhancedDiagnostics.RegisterDomainSnapshot) == "function" then
    BearMinimum.EnhancedDiagnostics:RegisterDomainSnapshot("craftcache.deferred", GetEnhancedDiagnosticsDeferredState)
end

local function RefreshOpenPanelSoon(keepScroll, delay)
    CCACHE_RequestOpenPanelRefresh(keepScroll, delay or 0.20)
end

frame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" and addonName == "BearMinimum" then
        CCACHE_InitDB()
        RegisterModule()
    elseif event == "PLAYER_LOGIN" then
        CCACHE_InitDB()
        RegisterModule()
        if CCACHE_RecordGoldSnapshot then CCACHE_RecordGoldSnapshot() end
        if CCACHE_InstallBagReplacement then CCACHE_InstallBagReplacement() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingOpenPanelRefresh then
            local keep = pendingKeepScroll == true
            DiagnosticEvent("deferred", "panel_refresh_resumed", { reason = "combat-ended", keepScroll = keep })
            pendingOpenPanelRefresh = false
            pendingKeepScroll = false
            pendingOpenPanelRefreshDueAt = 0
            RefreshOpenPanelSoon(keep, 0.05)
        end
    elseif event == "PLAYER_MONEY" or event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" or event == "PLAYERBANKSLOTS_CHANGED" then
        if CCACHE_RecordGoldSnapshot then CCACHE_RecordGoldSnapshot() end
        RefreshOpenPanelSoon(true, 0.25)
    elseif event == "CURRENCY_DISPLAY_UPDATE" or event == "BAG_UPDATE_DELAYED" or event == "ITEM_LOCK_CHANGED" or event == "MAIL_SHOW" or event == "MAIL_CLOSED" or event == "MAIL_SEND_INFO_UPDATE" or event == "MAIL_SEND_SUCCESS" or event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED" then
        if (event == "BAG_UPDATE_DELAYED") and CCACHE_RecordCurrentCharacterGold then CCACHE_RecordCurrentCharacterGold() end
        local delay = (event == "BAG_UPDATE_DELAYED" and 0.35) or (event == "ITEM_LOCK_CHANGED" and 0.25) or 0.25
        RefreshOpenPanelSoon(true, delay)
    end
end)
