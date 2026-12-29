-- Zero-taint Cat Form -> Track Humanoids (replaces macro /run popup).
-- Druid-only, event-driven (no polling), only toggles tracking when not already active.

local _, playerClass = UnitClass("player")
if playerClass ~= "DRUID" then return end

local cachedIndex
local function GetTrackHumanoidsIndex()
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return nil end
    if cachedIndex then
        local info = C_Minimap.GetTrackingInfo(cachedIndex)
        if info and info.name == "Track Humanoids" then return cachedIndex, info end
        cachedIndex = nil
    end
    local count = C_Minimap.GetNumTrackingTypes()
    for i = 1, count do
        local info = C_Minimap.GetTrackingInfo(i)
        if info and info.name == "Track Humanoids" then
            cachedIndex = i
            return i, info
        end
    end
    return nil
end

local function ApplyTrackHumanoids()
    if not (GetShapeshiftForm and C_Minimap and C_Minimap.SetTracking) then return end
    if GetShapeshiftForm() ~= 2 then return end
    local idx, info = GetTrackHumanoidsIndex()
    if idx and not (info and info.active) then
        pcall(C_Minimap.SetTracking, idx, true)
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", ApplyTrackHumanoids)