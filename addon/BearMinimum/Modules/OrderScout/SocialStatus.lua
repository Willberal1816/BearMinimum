-- CS-133 / BearMinimum 2.0.115
-- Legacy combined OrderScout/social-status controller retired during the Whispers
-- migration. The active split controller is UI/CommunitiesSplitStatusControls.lua.
-- Keep only compatibility helpers here so the old local event/menu controller can
-- no longer overwrite Blizzard presence or the Battle.net broadcast message.

_G.BearMinimumLegacySocialStatusDisabled = true

local Trim = BM_Trim

local function GetProfile()
    if type(COS_ProfileDB) ~= "function" then return nil end
    local ok, profile = pcall(COS_ProfileDB)
    if ok and type(profile) == "table" then return profile end
    return nil
end

local function PresenceMode()
    local profile = GetProfile()
    local mode = Trim(profile and profile.socialPresenceMode or "available"):lower()
    if mode == "away" then return "away" end
    if mode == "busy" or mode == "dnd" then return "busy" end
    return "available"
end

local function CraftingMode()
    local profile = GetProfile()
    local mode = Trim(profile and profile.orderScoutAvailabilityMode or ""):lower():gsub("[%s%-]+", "_")
    if mode == "crafting" then mode = "prospecting" end
    if mode == "no_orders" then mode = "not_crafting" end
    if mode == "incoming" then mode = "incoming_only" end
    if mode == "prospecting" or mode == "incoming_only" or mode == "not_crafting" then
        return mode
    end

    local legacy = Trim(profile and profile.socialStatusMode or "available_crafting"):lower()
    if legacy == "available_not_crafting" then return "incoming_only" end
    if legacy == "busy_no_orders" or legacy == "dnd" then return "not_crafting" end
    return "prospecting"
end

local LABELS = {
    prospecting = "Prospecting",
    incoming_only = "Incoming Only",
    not_crafting = "Not Crafting",
}

local STATUS_TEXTURES = {
    available = "Interface\\FriendsFrame\\StatusIcon-Online",
    away = "Interface\\FriendsFrame\\StatusIcon-Away",
    busy = "Interface\\FriendsFrame\\StatusIcon-DnD",
}

function COS_GetSocialStatusDefinitions()
    return {}
end

function COS_GetSocialStatusMode()
    local mode = CraftingMode()
    if mode == "prospecting" then return "available_crafting" end
    if mode == "incoming_only" then return "available_not_crafting" end
    return "busy_no_orders"
end

function COS_GetSocialStatusLabel()
    return LABELS[CraftingMode()] or "Prospecting"
end

function COS_GetSocialStatusHeaderText()
    return COS_GetSocialStatusLabel()
end

function COS_GetSocialStatusIconTexture()
    return STATUS_TEXTURES[PresenceMode()] or STATUS_TEXTURES.available
end

function COS_ShouldAcceptPersonalCraftOrders()
    return CraftingMode() ~= "not_crafting"
end

function COS_IsSocialStatusQuietMode()
    return false
end

function COS_SetSocialStatusMode(mode)
    -- Compatibility only. The migrated split controller replaces this function
    -- later in the load order and owns all real state changes.
    local profile = GetProfile()
    if profile then profile.socialStatusMode = Trim(mode) end
    return false
end

function COS_GetSocialStatusTooltipText()
    return "OrderScout Status"
end

function COS_GetSocialStatusTooltipLines()
    return COS_GetSocialStatusLabel(), "The legacy combined status control is retired.", ""
end

function COS_ToggleSocialStatusMenu()
    return false
end

function COS_RequestSocialStatusRefresh()
    if type(BearMinimum_RefreshCommunitiesSplitStatusControls) == "function" then
        BearMinimum_RefreshCommunitiesSplitStatusControls()
    end
end
