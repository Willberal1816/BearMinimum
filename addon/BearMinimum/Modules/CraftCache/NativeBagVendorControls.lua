-- BearMinimum: explicit manual SELL/delete queue in the Blizzard-native bag utility.
-- Visible with bags alone, including safely eligible quest items. Vendor/AH routes
-- remain separate and every deletion requires a deliberate user click.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeVendorControls or {}
BearMinimum.CraftCache.NativeVendorControls = Controls

local panelAttached
local refreshPending = false
local combatRefreshPending = false

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function Scan()
    if type(CCACHE_ScanBags) ~= "function" then return { items = {} } end
    local ok, result = pcall(CCACHE_ScanBags)
    if not ok or type(result) ~= "table" then return { items = {} } end
    result.items = type(result.items) == "table" and result.items or {}
    return result
end

local function IsDeleteQueueItem(item)
    if type(item) ~= "table" or not item.itemID then return false end
    if item.isLocked == true then return false end

    if type(CCACHE_GetItemAction) == "function" then
        local okAction, action = pcall(CCACHE_GetItemAction, item.itemID, item)
        if not okAction or action ~= "sell" then return false end
    else
        return false
    end

    if type(CCACHE_IsDeleteWorkflowItem) ~= "function" then return false end
    local okDelete, deleteItem = pcall(CCACHE_IsDeleteWorkflowItem, item)
    return okDelete and deleteItem == true
end

local function BuildDeleteQueue()
    local result = {}
    for _, item in ipairs(Scan().items) do
        if IsDeleteQueueItem(item) then result[#result + 1] = item end
    end
    return result
end

local function ItemName(item)
    if type(item) ~= "table" then return "item" end
    return tostring(item.name or (item.link and item.link:match("%[(.-)%]")) or item.itemID or "item")
end

local function UtilityContent(panel)
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" then
        return nativeBags.GetUtilityContentFrame(panel)
    end
    return panel
end

local function Reflow(panel)
    if not panel then return end
    local auction = panel.BearMinimumAuctionControls
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(auction) ~= "table" or type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local buyShown = auction.buy and SafeShown(auction.buy) or false
    local sellShown = auction.sell and SafeShown(auction.sell) or false
    local statusText = auction.status and auction.status.GetText and tostring(auction.status:GetText() or "") or ""
    layout.Apply(panel, auction, {
        ahOpen = buyShown or sellShown or statusText ~= "",
        buyCount = buyShown and 1 or 0,
        sellCount = sellShown and 1 or 0,
        statusText = statusText,
    })
end

local function Ensure(panel)
    if not panel then return false end
    if panel.BearMinimumVendorControls then return true end
    if InCombatLockdown and InCombatLockdown() then return false end

    local content = UtilityContent(panel)
    local frame = CreateFrame("Frame", nil, content)
    frame:SetHeight(25)

    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetHeight(22)
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    button:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
    button:SetText("Delete Next")
    button:SetScript("OnClick", function()
        if InCombatLockdown and InCombatLockdown() then
            if CCACHE_Print then CCACHE_Print("Delete Next is unavailable during combat.") end
            return
        end
        local queue = BuildDeleteQueue()
        if #queue <= 0 then
            Controls.Refresh(panel)
            return
        end
        if type(CCACHE_RunAuctionSellNextPost) == "function" then
            CCACHE_RunAuctionSellNextPost(queue)
        end
        Controls.Refresh(panel)
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("BearMinimum Delete Next")
        GameTooltip:AddLine("Only explicitly SELL-marked items that cannot be vendored or auctioned appear here. Click to delete the shown item, one at a time. This cannot be undone.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    local preview = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    preview:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 2, -1)
    preview:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    preview:SetJustifyH("LEFT")
    preview:SetWordWrap(false)

    panel.BearMinimumVendorControls = {
        frame = frame,
        button = button,
        preview = preview,
    }
    frame:Hide()
    return true
end

local function Fit(panel, controls)
    local content = UtilityContent(panel)
    local width = content and content.GetWidth and tonumber(content:GetWidth() or 0) or 0
    if width <= 0 then width = 140 end
    width = math.max(120, math.floor(width + 0.5))
    controls.frame:SetWidth(width)
end

function Controls.Refresh(panel)
    panel = panel or panelAttached or (_G and _G.BearMinimumBagUtilityPanel)
    if not panel or not SafeShown(panel) then return end
    if InCombatLockdown and InCombatLockdown() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false
    if not Ensure(panel) then return end

    local controls = panel.BearMinimumVendorControls
    Fit(panel, controls)

    local queue = BuildDeleteQueue()
    local count = #queue
    if count <= 0 then
        controls.preview:SetText("")
        controls.frame:SetHeight(25)
        controls.frame:Hide()
        Reflow(panel)
        return
    end

    controls.button:SetText("Delete Next (" .. tostring(count) .. ")")
    controls.preview:SetText("Delete: " .. ItemName(queue[1]))
    controls.frame:SetHeight(39)
    controls.frame:Show()
    Reflow(panel)
end

function Controls.Attach(panel)
    if not panel then return end
    panelAttached = panel
    Ensure(panel)
    Controls.Refresh(panel)
end

local function ScheduleRefresh(delay)
    if refreshPending then return end
    refreshPending = true
    local function run()
        refreshPending = false
        Controls.Refresh()
    end
    C_Timer.After(delay or 0, run)
end

local existing = _G and _G.BearMinimumBagUtilityPanel
if existing then Controls.Attach(existing) end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" and addonName ~= "Blizzard_UIPanels_Game" then return end
    local panel = _G and _G.BearMinimumBagUtilityPanel
    if panel and panel ~= panelAttached then Controls.Attach(panel) end
    if event == "PLAYER_REGEN_ENABLED" and combatRefreshPending then
        ScheduleRefresh(0)
    else
        ScheduleRefresh(event == "MERCHANT_SHOW" and 0.10 or 0)
    end
end)
