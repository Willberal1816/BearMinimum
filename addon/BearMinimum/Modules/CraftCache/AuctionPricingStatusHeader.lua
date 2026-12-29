BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Layout = {}
local installedPanel

local function ReanchorAuctionPricingStatus()
    local panel = _G.BearMinimumCraftCachePanel
    if not panel or panel.selectedTab ~= "Auction" then return end

    local statusLine = panel.auctionHeaderStatus
    if not statusLine then return end

    local contentPane = panel.GetParent and panel:GetParent()
    local inset = contentPane and contentPane.GetParent and contentPane:GetParent()
    local window = inset and inset.GetParent and inset:GetParent()
    local shelf = window and window.BearMinimumTopTabShelf
    if not shelf then return end

    statusLine:ClearAllPoints()
    statusLine:SetPoint("BOTTOMRIGHT", shelf, "TOPRIGHT", -14, 4)
    statusLine:SetWidth(math.max((shelf.GetWidth and shelf:GetWidth() or 0) - 28, 200))
end

local function InstallPanelOwner()
    local panel = _G.BearMinimumCraftCachePanel
    if not panel or panel == installedPanel or type(panel.CraftCacheRefresh) ~= "function" then return end

    installedPanel = panel
    hooksecurefunc(panel, "CraftCacheRefresh", ReanchorAuctionPricingStatus)
    panel:HookScript("OnShow", ReanchorAuctionPricingStatus)
    ReanchorAuctionPricingStatus()
end

if type(CCACHE_ShowBearMinimumPanel) == "function" then
    hooksecurefunc("CCACHE_ShowBearMinimumPanel", InstallPanelOwner)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0, InstallPanelOwner)
else
    InstallPanelOwner()
end

BearMinimum.CraftCache.AuctionPricingStatusHeader = Layout
