-- BearMinimum 1.0 baseline marker spacing.
-- The Nameplates engine owns marker creation and visibility. This narrow layer only
-- separates the fixed TOP quest icon from the fixed TOP elite icon when both apply.

BearMinimum = BearMinimum or {}
BearMinimum.Nameplates = BearMinimum.Nameplates or {}

local Nameplates = BearMinimum.Nameplates
local QUEST_ATLAS = "QuestNormal"
local QUEST_SIZE = 38
local NORMAL_TOP_OFFSET = 2
local ELITE_TOP_CLEARANCE = 22 -- 18px elite marker + 2px base offset + 2px gap.
local refreshQueued = false

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function IsNameplateUnit(unit)
    return type(unit) == "string" and not IsSecret(unit) and unit:match("^nameplate%d+$") ~= nil
end

local function GetAnchor(unitFrame)
    if not unitFrame or IsSecret(unitFrame) then return nil end
    if unitFrame.IsForbidden and unitFrame:IsForbidden() then return nil end

    local anchor = unitFrame.HealthBarsContainer
    if IsSecret(anchor) then anchor = nil end
    if not anchor then anchor = unitFrame.healthBar end
    if not anchor and unitFrame.HealthBarsContainer and not IsSecret(unitFrame.HealthBarsContainer) then
        anchor = unitFrame.HealthBarsContainer.healthBar
    end
    if not anchor then anchor = unitFrame.HealthBar end
    if IsSecret(anchor) then anchor = nil end
    if not anchor then anchor = unitFrame end
    if anchor.IsForbidden and anchor:IsForbidden() then return nil end
    return anchor
end

local function FindQuestMarker(unitFrame)
    if not unitFrame or type(unitFrame.GetRegions) ~= "function" then return nil end
    for _, region in ipairs({ unitFrame:GetRegions() }) do
        if region and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture"
            and type(region.GetAtlas) == "function" and region:GetAtlas() == QUEST_ATLAS then
            local width = type(region.GetWidth) == "function" and region:GetWidth() or 0
            local height = type(region.GetHeight) == "function" and region:GetHeight() or 0
            if math.abs((tonumber(width) or 0) - QUEST_SIZE) < 0.5
                and math.abs((tonumber(height) or 0) - QUEST_SIZE) < 0.5 then
                return region
            end
        end
    end
    return nil
end

local function HasEliteMarker(unit)
    if not IsNameplateUnit(unit) or type(UnitClassification) ~= "function" then return false end
    local classification = UnitClassification(unit)
    if IsSecret(classification) then return false end
    return classification == "worldboss"
        or classification == "rare"
        or classification == "elite"
        or classification == "rareelite"
end

local function RepositionQuestMarker(unitFrame, unit)
    if not IsNameplateUnit(unit) then return end
    local marker = FindQuestMarker(unitFrame)
    if not marker or (marker.IsShown and not marker:IsShown()) then return end

    local anchor = GetAnchor(unitFrame)
    if not anchor then return end

    local y = HasEliteMarker(unit) and ELITE_TOP_CLEARANCE or NORMAL_TOP_OFFSET
    marker:ClearAllPoints()
    marker:SetPoint("BOTTOM", anchor, "TOP", 0, y)
end

local function RefreshAllQuestMarkerSpacing()
    refreshQueued = false
    if not (C_NamePlate and type(C_NamePlate.GetNamePlates) == "function") then return end
    for _, namePlate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        local unitFrame = namePlate and namePlate.UnitFrame
        if unitFrame then
            local unit = unitFrame.unit
            if not IsNameplateUnit(unit) then unit = unitFrame.displayedUnit end
            RepositionQuestMarker(unitFrame, unit)
        end
    end
end

local function QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, RefreshAllQuestMarkerSpacing)
end

if type(hooksecurefunc) == "function" and Nameplates and type(Nameplates.RefreshAll) == "function" then
    hooksecurefunc(Nameplates, "RefreshAll", QueueRefresh)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("UNIT_QUEST_LOG_CHANGED")
frame:SetScript("OnEvent", QueueRefresh)

QueueRefresh()
