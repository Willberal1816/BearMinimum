-- keep capture bar / below-minimap widgets centered under Minimap without tainting UIWidgetBelowMinimapContainerFrame.
local pending = false
local function InCombat() return InCombatLockdown and InCombatLockdown() == true end
local function IsEnabled() return not BM_IsEnabled or BM_IsEnabled() == true end
local function Anchor() return _G.Minimap or _G.MinimapCluster end
local function Apply()
    if not IsEnabled() or InCombat() then return end
    local w, a = _G.UIWidgetBelowMinimapContainerFrame, Anchor()
    if not w or not a then return end
    local kids = { w:GetChildren() }
    for i = 1, #kids do
        local c = kids[i]
        if c and c:IsShown() and not (c.IsProtected and c:IsProtected()) then
            local p, rel, rp, x, y = c:GetPoint(1)
            if not (p == "TOP" and rel == a and rp == "BOTTOM" and x == 0 and y == -6) then
                c:ClearAllPoints()
                c:SetPoint("TOP", a, "BOTTOM", 0, -6 - ((i - 1) * 28))
            end
        end
    end
end
local function Queue()
    if pending or InCombat() then return end
    pending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() pending = false; Apply() end)
    else
        pending = false; Apply()
    end
end
if EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
    EventRegistry:RegisterCallback("EditMode.Exit", Queue)
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("UPDATE_ALL_UI_WIDGETS")
ev:SetScript("OnEvent", function() Queue() end)
