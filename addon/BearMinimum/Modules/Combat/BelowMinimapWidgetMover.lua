-- Keep capture bar / below-minimap widgets centered under Minimap without tainting UIWidgetBelowMinimapContainerFrame.
local applyPending = false
local isApplying = false
local layoutHooked = false
local hookedChildren = setmetatable({}, { __mode = "k" })

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function IsEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function Anchor()
    return _G.Minimap or _G.MinimapCluster
end

local Queue

local function EnsureContainerHook(w)
    if layoutHooked or not w or type(hooksecurefunc) ~= "function" then return end
    if type(w.Layout) == "function" then
        layoutHooked = true
        hooksecurefunc(w, "Layout", function()
            Queue()
        end)
    end
end

local function EnsureChildOnShowHook(c)
    if not c or hookedChildren[c] or type(c.HookScript) ~= "function" then return end
    hookedChildren[c] = true
    c:HookScript("OnShow", function()
        Queue()
    end)
end

local function Apply()
    if isApplying or not IsEnabled() or InCombat() then return end
    local w, a = _G.UIWidgetBelowMinimapContainerFrame, Anchor()
    if not w or not a then return end
    EnsureContainerHook(w)
    isApplying = true
    local kids = { w:GetChildren() }
    local shownIndex = 0
    for i = 1, #kids do
        local c = kids[i]
        if c and not (c.IsForbidden and c:IsForbidden()) and not (c.IsProtected and c:IsProtected()) then
            EnsureChildOnShowHook(c)
            if c:IsShown() then
                shownIndex = shownIndex + 1
                local expectedY = -6 - ((shownIndex - 1) * 28)
                local p, rel, rp, x, y = c:GetPoint(1)
                if not (p == "TOP" and rel == a and rp == "BOTTOM"
                    and type(x) == "number" and math.abs(x) < 0.01
                    and type(y) == "number" and math.abs(y - expectedY) < 0.01) then
                    c:ClearAllPoints()
                    c:SetPoint("TOP", a, "BOTTOM", 0, expectedY)
                end
            end
        end
    end
    isApplying = false
end

Queue = function()
    if applyPending or isApplying or InCombat() then return end
    applyPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            applyPending = false
            Apply()
        end)
    else
        applyPending = false
        Apply()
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
ev:RegisterEvent("UPDATE_UI_WIDGET")
ev:SetScript("OnEvent", function()
    Queue()
end)
