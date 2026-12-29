-- BearMinimum split-status state/behavior owner.
-- Owns presence/crafting state and Guild OrderScout behavior only.
-- Visual construction belongs exclusively to CommunitiesSplitStatusVisualCorrection.lua.
-- Restricted Battle.net presence/broadcast writes occur only from explicit user selections.

local PRESENCE_DEFS = {
    { key = "available", label = "Available", blizzardMode = "available", icon = "Interface\\FriendsFrame\\StatusIcon-Online" },
    { key = "away", label = "Away", blizzardMode = "away", icon = "Interface\\FriendsFrame\\StatusIcon-Away" },
    { key = "busy", label = "Busy", blizzardMode = "busy", icon = "Interface\\FriendsFrame\\StatusIcon-DnD" },
}

local CRAFTING_DEFS = {
    {
        key = "prospecting",
        label = "Prospecting",
        icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
        scannerEnabled = true,
        acceptPersonalOrders = true,
        broadcastMessage = "Accepting All Crafting Orders",
    },
    {
        key = "incoming_only",
        label = "Incoming Only",
        icon = "Interface\\Icons\\INV_Letter_15",
        scannerEnabled = true,
        acceptPersonalOrders = true,
        broadcastMessage = "Accepting All Crafting Orders",
    },
    {
        key = "not_crafting",
        label = "Not Crafting",
        icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
        scannerEnabled = false,
        acceptPersonalOrders = false,
        broadcastMessage = "Not Crafting - Currently Playing",
    },
}

local PRESENCE_BY_KEY = {}
local CRAFTING_BY_KEY = {}
for _, def in ipairs(PRESENCE_DEFS) do PRESENCE_BY_KEY[def.key] = def end
for _, def in ipairs(CRAFTING_DEFS) do CRAFTING_BY_KEY[def.key] = def end

local guildDispatchInProgress = false
local originalIsChannelSelected = COS_IsChannelSelected
local originalHandleChatMessage = COS_HandleChatMessage

local Trim = BM_Trim

local function Compact(text)
    return Trim(text):lower():gsub("[%s%-]+", "_")
end

local function GetProfile()
    if type(COS_ProfileDB) ~= "function" then return nil end
    local ok, profile = pcall(COS_ProfileDB)
    if ok and type(profile) == "table" then return profile end
    return nil
end

local function NormalizePresence(mode)
    mode = Compact(mode)
    if mode == "online" then mode = "available" end
    if mode == "afk" then mode = "away" end
    if mode == "dnd" then mode = "busy" end
    if PRESENCE_BY_KEY[mode] then return mode end
    return "available"
end

local function NormalizeCrafting(mode)
    mode = Compact(mode)
    if mode == "crafting" or mode == "available_crafting" then mode = "prospecting" end
    if mode == "available_not_crafting" then mode = "incoming_only" end
    if mode == "no_orders" or mode == "busy_no_orders" or mode == "dnd" then mode = "not_crafting" end
    if mode == "incoming" then mode = "incoming_only" end
    if CRAFTING_BY_KEY[mode] then return mode end
    return "prospecting"
end

local function EnsureGuildChannelOption(profile)
    if type(COS_ChannelNames) == "table" then
        local found = false
        for _, name in ipairs(COS_ChannelNames) do
            if name == "Guild" then found = true break end
        end
        if not found then table.insert(COS_ChannelNames, "Guild") end
    end

    profile = profile or GetProfile()
    if profile then
        profile.channels = type(profile.channels) == "table" and profile.channels or {}
        if profile.channels.Guild == nil then profile.channels.Guild = true end
    end
end

local function EnsureState()
    local profile = GetProfile()
    if not profile then return "available", "prospecting", nil end

    EnsureGuildChannelOption(profile)

    local presence = NormalizePresence(profile.socialPresenceMode or "available")
    local sourceMode = profile.orderScoutAvailabilityMode
    if Trim(sourceMode) == "" then sourceMode = profile.socialStatusMode end
    local crafting = NormalizeCrafting(sourceMode)

    profile.socialPresenceMode = presence
    profile.orderScoutAvailabilityMode = crafting
    profile.socialStatusMode = crafting == "not_crafting" and "busy_no_orders" or "available_crafting"
    return presence, crafting, profile
end

local function GetPresenceMode()
    local presence = EnsureState()
    return presence
end

local function GetCraftingMode()
    local _, crafting = EnsureState()
    return crafting
end

local function ReadBlizzardPresence()
    if type(BNGetInfo) ~= "function" then return nil end
    local ok, _, _, _, _, isAFK, isDND = pcall(BNGetInfo)
    if not ok then return nil end
    if type(canaccessvalue) == "function" then
        if not canaccessvalue(isAFK) or not canaccessvalue(isDND) then return nil end
    end
    if isAFK == true then return "away" end
    if isDND == true then return "busy" end
    return "available"
end

local function SyncPresenceFromBlizzard()
    local presence = ReadBlizzardPresence()
    if not presence then return false end
    local profile = GetProfile()
    if profile then profile.socialPresenceMode = presence end
    return true
end

local function ApplyBlizzardPresenceFromUserSelection(mode)
    mode = NormalizePresence(mode)
    local api = C_BattleNet
    if type(api) ~= "table" then return false end

    if mode == "available" then
        if type(api.SetAFK) ~= "function" or type(api.SetDND) ~= "function" then return false end
        local okAFK = pcall(api.SetAFK, false)
        local okDND = pcall(api.SetDND, false)
        return okAFK and okDND
    end

    if mode == "away" then
        if type(api.SetAFK) ~= "function" then return false end
        return pcall(api.SetAFK, true)
    end

    if mode == "busy" then
        if type(api.SetDND) ~= "function" then return false end
        return pcall(api.SetDND, true)
    end

    return false
end

local function SetBroadcastMessageFromUserSelection(message)
    message = tostring(message or "")
    if C_BattleNet and type(C_BattleNet.SetCustomMessage) == "function" then
        return pcall(C_BattleNet.SetCustomMessage, message)
    end
    if type(BNSetCustomMessage) == "function" then
        return pcall(BNSetCustomMessage, message)
    end
    return false
end

local function ApplyCraftingModeFromUserSelection(mode)
    mode = NormalizeCrafting(mode)
    local def = CRAFTING_BY_KEY[mode] or CRAFTING_BY_KEY.prospecting
    if type(COS_SetOrderScoutScannerEnabled) == "function" then
        COS_SetOrderScoutScannerEnabled(def.scannerEnabled == true)
    end
    SetBroadcastMessageFromUserSelection(def.broadcastMessage)
end

local function RawChannelSelected(name)
    if type(originalIsChannelSelected) == "function" then
        return originalIsChannelSelected(name) and true or false
    end
    local profile = GetProfile()
    return profile and profile.channels and profile.channels[name] == true or false
end

if type(originalIsChannelSelected) == "function" then
    function COS_IsChannelSelected(name)
        local mode = GetCraftingMode()
        if mode == "not_crafting" then return false end
        if guildDispatchInProgress and name == "General" then return true end
        if name == "Guild" then
            return mode == "incoming_only" or RawChannelSelected("Guild")
        end
        if mode == "incoming_only" then return false end
        return RawChannelSelected(name)
    end
end

local function RewriteGuildLead(lead)
    if type(lead) == "table" and lead.event == "CHAT_MSG_GUILD" and lead.channel == "General" then
        lead.channel = "Guild"
    end
end

local function HandleGuildMessage(message, sender, ...)
    local mode = GetCraftingMode()
    if mode == "not_crafting" then return false end
    if not COS_IsEnabled or not COS_IsEnabled() then return false end
    if mode == "prospecting" and not RawChannelSelected("Guild") then return false end
    if type(originalHandleChatMessage) ~= "function" then return false end

    guildDispatchInProgress = true
    local priorAdd = COS_AddMatchedMessage
    local priorRecord = COS_RecordScannedCraft

    if type(priorAdd) == "function" then
        COS_AddMatchedMessage = function(lead, ...)
            RewriteGuildLead(lead)
            return priorAdd(lead, ...)
        end
    end
    if type(priorRecord) == "function" then
        COS_RecordScannedCraft = function(payload, ...)
            if type(payload) == "table" then RewriteGuildLead(payload.lead) end
            return priorRecord(payload, ...)
        end
    end

    local ok, result = pcall(originalHandleChatMessage, "CHAT_MSG_GUILD", message, sender, "General", ...)
    COS_AddMatchedMessage = priorAdd
    COS_RecordScannedCraft = priorRecord
    guildDispatchInProgress = false

    if not ok then
        local handler = geterrorhandler and geterrorhandler() or nil
        if type(handler) == "function" then handler(result) end
        return false
    end
    return result and true or false
end

local guildFrame = CreateFrame("Frame")
guildFrame:RegisterEvent("CHAT_MSG_GUILD")
guildFrame:SetScript("OnEvent", function(_, _, message, sender, ...)
    HandleGuildMessage(message, sender, ...)
end)

local function HideLegacyCombinedStatus()
    local frame = _G.BearMinimumSocialStatusFrame
    if frame then
        frame:Hide()
        frame:SetScript("OnShow", function(self) self:Hide() end)
    end
    local button = _G.BearMinimumSocialStatusButton
    if button then
        button:Disable()
        button:Hide()
    end
end

local function RefreshVisuals()
    local refresh = _G.BearMinimum_RefreshCommunitiesSplitStatusVisuals
    if type(refresh) == "function" then refresh() end
end

function BearMinimum_RefreshCommunitiesSplitStatusControls()
    HideLegacyCombinedStatus()
    EnsureState()
    RefreshVisuals()
end

function COS_GetPresenceStatusDefinitions() return PRESENCE_DEFS end
function COS_GetPresenceStatusMode() return GetPresenceMode() end
function COS_GetPresenceStatusLabel(mode)
    local def = PRESENCE_BY_KEY[NormalizePresence(mode or GetPresenceMode())] or PRESENCE_BY_KEY.available
    return def.label
end
function COS_SetPresenceStatusMode(mode)
    local presence, _, profile = EnsureState()
    presence = NormalizePresence(mode or presence)
    if profile then profile.socialPresenceMode = presence end
    ApplyBlizzardPresenceFromUserSelection(presence)
    SyncPresenceFromBlizzard()
    RefreshVisuals()
    return true
end

function COS_GetOrderScoutAvailabilityDefinitions() return CRAFTING_DEFS end
function COS_GetOrderScoutAvailabilityMode() return GetCraftingMode() end
function COS_GetOrderScoutAvailabilityLabel(mode)
    local def = CRAFTING_BY_KEY[NormalizeCrafting(mode or GetCraftingMode())] or CRAFTING_BY_KEY.prospecting
    return def.label
end
function COS_SetOrderScoutAvailabilityMode(mode)
    local _, crafting, profile = EnsureState()
    crafting = NormalizeCrafting(mode or crafting)
    if profile then
        profile.orderScoutAvailabilityMode = crafting
        profile.socialStatusMode = crafting == "not_crafting" and "busy_no_orders" or "available_crafting"
    end
    ApplyCraftingModeFromUserSelection(crafting)
    RefreshVisuals()
    return true
end

function COS_GetSocialStatusMode()
    local mode = GetCraftingMode()
    if mode == "prospecting" then return "available_crafting" end
    if mode == "incoming_only" then return "available_not_crafting" end
    return "busy_no_orders"
end
function COS_SetSocialStatusMode(mode)
    return COS_SetOrderScoutAvailabilityMode(NormalizeCrafting(mode))
end
function COS_GetSocialStatusLabel() return COS_GetOrderScoutAvailabilityLabel() end
function COS_GetSocialStatusHeaderText() return COS_GetOrderScoutAvailabilityLabel() end
function COS_GetSocialStatusIconTexture() return (PRESENCE_BY_KEY[GetPresenceMode()] or PRESENCE_BY_KEY.available).icon end
function COS_ShouldAcceptPersonalCraftOrders() return GetCraftingMode() ~= "not_crafting" end
function COS_IsSocialStatusQuietMode() return false end
function COS_ToggleSocialStatusMenu() return false end
function COS_RequestSocialStatusRefresh() BearMinimum_RefreshCommunitiesSplitStatusControls() end

local statusFrame = CreateFrame("Frame")
statusFrame:RegisterEvent("PLAYER_LOGIN")
statusFrame:RegisterEvent("BN_INFO_CHANGED")
statusFrame:RegisterEvent("BN_FRIEND_INFO_CHANGED")
statusFrame:SetScript("OnEvent", function()
    SyncPresenceFromBlizzard()
    EnsureState()
    HideLegacyCombinedStatus()
    RefreshVisuals()
end)

EnsureState()
HideLegacyCombinedStatus()
