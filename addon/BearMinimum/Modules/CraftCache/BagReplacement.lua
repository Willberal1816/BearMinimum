BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

-- Blizzard permanently owns normal bag, bank, and Auction House presentation.
-- This file is the narrow compatibility surface for callers that still use the
-- historical BagReplacement API names. It must not install hooks, timers,
-- frame suppression, binding overrides, or replacement-window behavior.

local function NativeBagsShown()
    local combined = _G and _G.ContainerFrameCombinedBags
    if combined and combined.IsShown and combined:IsShown() then
        return true
    end

    if type(ContainerFrameUtil_EnumerateContainerFrames) == "function" then
        for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
            if frame and frame.IsShown and frame:IsShown() then
                return true
            end
        end
    end

    return false
end

function BearMinimum_CraftCache_OpenBlizzardBags()
    if type(ToggleAllBags) == "function" then
        ToggleAllBags()
        return true
    end
    if type(OpenAllBags) == "function" then
        OpenAllBags()
        return true
    end
    if type(ToggleBackpack) == "function" then
        ToggleBackpack()
        return true
    end
    if type(OpenBackpack) == "function" then
        OpenBackpack()
        return true
    end
    return false
end

function CCACHE_InstallBagReplacement()
    -- Compatibility-only. There is no replacement runtime to install.
    return true
end

function CCACHE_RefreshBagReplacementBinding()
    -- B and all Blizzard bag bindings remain Blizzard-owned.
    return true
end

function CCACHE_IsAuctionHouseInteractionActive()
    if type(CCACHE_IsAuctionHouseVisible) == "function" and CCACHE_IsAuctionHouseVisible() == true then
        return true
    end
    local frame = _G and _G.AuctionHouseFrame
    return frame and frame.IsShown and frame:IsShown() == true or false
end

function CCACHE_CloseAuctionHouseInteractionFromBearMinimum()
    -- The retired replacement runtime never owned the current Auction House
    -- lifecycle once native bags became authoritative. Preserve that no-op
    -- contract rather than unexpectedly closing Blizzard's Auction House.
    return false
end

_G.BearMinimumCraftCacheNativeBagCompatibilityActive = true
