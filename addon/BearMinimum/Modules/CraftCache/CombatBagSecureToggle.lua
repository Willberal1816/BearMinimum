-- CS-145 / BearMinimum 2.0.224
-- Final retirement owner for the historical CraftCache replacement-window path.
--
-- Current CraftCache remains active as the Bags/inventory backend and continues
-- to provide native Blizzard-bag integrations for Auction, Bank/Warband, vendor,
-- disenchant, protection, pricing, and related services. What is retired here is
-- only the obsolete replacement-window architecture that could construct the
-- historical BearMinimumOrderScoutLeadsWindow or claim the B key.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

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

local function OpenNativeBags()
    if type(OpenAllBags) == "function" then
        OpenAllBags()
        return true
    end
    if type(OpenBackpack) == "function" then
        OpenBackpack()
        return true
    end
    if type(BearMinimum_CraftCache_OpenBlizzardBags) == "function" then
        BearMinimum_CraftCache_OpenBlizzardBags()
        return true
    end
    return false
end

local function ToggleNativeBags()
    if type(ToggleAllBags) == "function" then
        ToggleAllBags()
        return true
    end
    if type(ToggleBackpack) == "function" then
        ToggleBackpack()
        return true
    end
    return OpenNativeBags()
end

local function CloseNativeBags()
    if type(CloseAllBags) == "function" then
        CloseAllBags()
        return true
    end

    local combined = _G and _G.ContainerFrameCombinedBags
    if combined and combined.Hide then
        combined:Hide()
        return true
    end
    return false
end

-- The old CCACHE enabled flag controlled the retired replacement-window mode;
-- it never represented whether the current CraftCache backend was operating.
-- Keep that historical mode permanently off for every profile.
function CCACHE_IsEnabled()
    return false
end

-- B remains Blizzard-owned. The old secure implementation is fully retired;
-- these compatibility exports intentionally perform no work.
function CCACHE_PrepareSecureBagToggle()
    return false
end

function CCACHE_RefreshSecureBagRuntimeBinding()
    return false
end

-- Surviving public CraftCache open/toggle calls now resolve to the current
-- Blizzard-native Bags surface rather than the historical LeadsWindow workspace.
function BearMinimum_CraftCache_Open(_)
    return OpenNativeBags()
end

function BearMinimum_CraftCache_Toggle(_)
    return ToggleNativeBags()
end

function BearMinimum_CraftCache_Close()
    return CloseNativeBags()
end

function CCACHE_ShowRulesDrawer()
    -- Current rule controls live on Blizzard-native bags; there is no separate
    -- CraftCache rules window to construct.
    return OpenNativeBags()
end

-- Retire the remaining CraftCache-specific OrderScout compatibility entry
-- points. Any stale caller is redirected to native bags or safely no-ops; none
-- of these functions may construct BearMinimumOrderScoutLeadsWindow anymore.
function BearMinimum_OrderScout_OpenCraftCacheTab(_)
    return OpenNativeBags()
end

function BearMinimum_OrderScout_ToggleCraftCacheTab(_)
    return ToggleNativeBags()
end

function BearMinimum_OrderScout_IsCraftCacheTabOpen()
    return NativeBagsShown()
end

function BearMinimum_OrderScout_CloseCraftCacheTab()
    return CloseNativeBags()
end

function BearMinimum_OrderScout_OpenCraftCacheTabForAuctionHouse()
    return false
end

function BearMinimum_OrderScout_ReanchorAuctionHouseBearMinimumWindow()
    return false
end

function BearMinimum_OrderScout_CloseCraftCacheTabForAuctionHouse()
    return false
end

function BearMinimum_OrderScout_PrepareCraftCacheBagsForCombat()
    return false
end

function BearMinimum_OrderScout_ReconcileCraftCacheCombatVisibility()
    return false
end

_G.BearMinimumCraftCacheLegacyReplacementRetired224Active = true
