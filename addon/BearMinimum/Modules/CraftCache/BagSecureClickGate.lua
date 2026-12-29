-- BearMinimum: single-phase secure bag item clicks (CS-075).
-- CraftCache item tiles are built by Panel.lua. This owner-correct gate runs
-- only after an open-panel refresh and ensures each protected item action is
-- registered for exactly one hardware phase, matching the user's action-button
-- key-down preference. It performs no background polling, timers, or events.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local wrappedPanels = setmetatable({}, { __mode = "k" })
local originalShowBearMinimumPanel = CCACHE_ShowBearMinimumPanel

local function SecureClickPhase()
    if GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") then
        return "AnyDown"
    end
    return "AnyUp"
end

local function IsSecureItemTile(frame)
    if not frame or type(frame.GetAttribute) ~= "function" or type(frame.RegisterForClicks) ~= "function" then
        return false
    end
    return frame:GetAttribute("type2") == "item"
        or frame:GetAttribute("*type2") == "item"
        or frame:GetAttribute("type-RightButton") == "item"
end

local function NormalizeContainer(container)
    if not container or type(container.GetChildren) ~= "function" then return 0 end
    local normalized = 0
    for _, child in ipairs({ container:GetChildren() }) do
        if IsSecureItemTile(child) then
            child:RegisterForClicks(SecureClickPhase())
            normalized = normalized + 1
        end
    end
    return normalized
end

local function NormalizePanel(panel)
    if not panel or (InCombatLockdown and InCombatLockdown()) then return false end
    NormalizeContainer(panel.content)
    NormalizeContainer(panel.auctionContent)
    return true
end

local function WrapPanel(panel)
    if not panel then return nil end
    if wrappedPanels[panel] then
        NormalizePanel(panel)
        return panel
    end

    local originalRefresh = panel.CraftCacheRefresh
    if type(originalRefresh) == "function" then
        panel.CraftCacheRefresh = function(self, ...)
            local result = originalRefresh(self, ...)
            NormalizePanel(self)
            return result
        end
    end

    wrappedPanels[panel] = true
    NormalizePanel(panel)
    return panel
end

if type(originalShowBearMinimumPanel) == "function" then
    CCACHE_ShowBearMinimumPanel = function(...)
        return WrapPanel(originalShowBearMinimumPanel(...))
    end
end

if type(CCACHE_GetBearMinimumPanel) == "function" then
    WrapPanel(CCACHE_GetBearMinimumPanel())
end
