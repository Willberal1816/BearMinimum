-- BearMinimum: bounded CS-132 non-Enchanter utility-shell guard.
-- A pending/stale Disenchant route must not make the BearMinimum utility shell useful
-- on a character that cannot disenchant. Vendor and Auction House utility contexts
-- remain available, and Enchanters retain the Disenchant utility surface.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Guard = BearMinimum.CraftCache.NativeBagNonEnchanterUtilityGuard or {}
BearMinimum.CraftCache.NativeBagNonEnchanterUtilityGuard = Guard

local refreshHookInstalled = false
local combinedHookInstalled = false
local attachWrapperInstalled = false
local refreshPending = false

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function CombinedBag()
    return _G and _G.ContainerFrameCombinedBags or nil
end

local function UtilityPanel()
    return _G and _G.BearMinimumBagUtilityPanel or nil
end

local function PlayerHasEnchanting()
    if type(CCACHE_PlayerHasEnchanting) ~= "function" then return false end
    local ok, value = pcall(CCACHE_PlayerHasEnchanting, true)
    return ok and value == true
end

local function MerchantOpen()
    if not MerchantFrame or type(MerchantFrame.IsShown) ~= "function" or not MerchantFrame:IsShown() then return false end
    if MerchantFrame.selectedTab ~= nil and tonumber(MerchantFrame.selectedTab) ~= 1 then return false end
    return true
end

local function AuctionHouseOpen()
    if type(CCACHE_IsAuctionHouseVisible) == "function" then
        local ok, visible = pcall(CCACHE_IsAuctionHouseVisible)
        if ok then return visible == true end
    end
    local frame = _G and _G.AuctionHouseFrame or nil
    return SafeShown(frame)
end

local function ShouldHideForNonEnchanter()
    if PlayerHasEnchanting() then return false end
    if MerchantOpen() or AuctionHouseOpen() then return false end
    return true
end

local function InstallPanelHook(panel)
    if not panel or panel.BearMinimumNonEnchanterUtilityGuardHook then return end
    if type(panel.HookScript) ~= "function" then return end
    panel.BearMinimumNonEnchanterUtilityGuardHook = true
    panel:HookScript("OnShow", function(self)
        if not InCombat() and ShouldHideForNonEnchanter() then self:Hide() end
    end)
end

local function EnforcePanel(panel)
    InstallPanelHook(panel)
    if not panel or InCombat() then return end
    if SafeShown(panel) and ShouldHideForNonEnchanter() then panel:Hide() end
end

local function Enforce()
    refreshPending = false
    EnforcePanel(UtilityPanel())
end

local function Schedule()
    if refreshPending then return end
    refreshPending = true
    C_Timer.After(0, Enforce)
end

local function RefreshRuleToolbarAfterBagShow()
    local function run()
        if InCombat() or not SafeShown(CombinedBag()) then return end
        local ux = BearMinimum.CraftCache.NativeBagRuleUX
        if type(ux) == "table" and type(ux.RefreshToolbar) == "function" then
            ux.RefreshToolbar()
        end
    end

    C_Timer.After(0, run)
end

local function InstallRefreshHook()
    if refreshHookInstalled or type(hooksecurefunc) ~= "function" then return end
    if type(CCACHE_RefreshNativeBagPresentation) ~= "function" then return end
    hooksecurefunc("CCACHE_RefreshNativeBagPresentation", Schedule)
    refreshHookInstalled = true
end

local function InstallCombinedHook()
    if combinedHookInstalled then return end
    local combined = CombinedBag()
    if not combined or type(combined.HookScript) ~= "function" then return end
    combined:HookScript("OnShow", function()
        Schedule()
        -- RuleUX hides its toolbar on Combined Backpack OnHide, but bags-only reopen
        -- does not guarantee another AH/vendor/BAG_UPDATE event. Reconcile the toolbar
        -- from the bag's actual OnShow lifecycle so KEEP / SELL / BANK always return.
        RefreshRuleToolbarAfterBagShow()
    end)
    combinedHookInstalled = true
end

local function InstallAuctionAttachWrapper()
    if attachWrapperInstalled then return end
    local auctionControls = BearMinimum.CraftCache.NativeAuctionControls
    if type(auctionControls) ~= "table" or type(auctionControls.Attach) ~= "function" then return end

    local originalAttach = auctionControls.Attach
    auctionControls.Attach = function(panel, ...)
        -- NativeBagPresentation creates and shows the utility panel before it attaches
        -- its panel-owned controls on the very first bag open after login/reload. That
        -- ordering was the remaining race: no guard could hook a panel that did not yet
        -- exist. Attach is guaranteed on that first creation path, so install the guard
        -- synchronously here and reconcile visibility before the frame can render.
        InstallPanelHook(panel)
        local result = originalAttach(panel, ...)
        EnforcePanel(panel)
        return result
    end
    attachWrapperInstalled = true
end

function Guard.Refresh()
    InstallRefreshHook()
    InstallCombinedHook()
    InstallAuctionAttachWrapper()
    Schedule()
end

Guard.Refresh()

-- NativeBagPresentation can perform its first post-login/reload refresh directly from
-- PLAYER_ENTERING_WORLD rather than through CCACHE_RefreshNativeBagPresentation. Keep
-- the ordinary lifecycle reconciliation as a safety net in addition to the synchronous
-- first-attach guard above.
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, _, isInitialLogin, isReloadingUi)
    if not (isInitialLogin or isReloadingUi) then return end
    Guard.Refresh()
end)
