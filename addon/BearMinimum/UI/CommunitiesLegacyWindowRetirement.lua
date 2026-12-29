-- BearMinimum legacy Leads-window retirement compatibility.
-- The current Communities shell/page builders never use the historical outer
-- Leads window. These narrow guards keep old callers from resurrecting it.

local LEGACY_WINDOW_NAME = "BearMinimumOrderScoutLeadsWindow"
local baseRegisterBearMinimumUIPanel = COS_RegisterBearMinimumUIPanel
local baseShowBearMinimumWindow = COS_ShowBearMinimumWindow

local function GetLegacyWindow()
    return _G[LEGACY_WINDOW_NAME]
end

local function IsLegacyWindow(frameObject)
    return frameObject and (frameObject == GetLegacyWindow()
        or frameObject.GetName and frameObject:GetName() == LEGACY_WINDOW_NAME)
end

local function RetireLegacyWindow()
    if UIPanelWindows then UIPanelWindows[LEGACY_WINDOW_NAME] = nil end
    local legacy = GetLegacyWindow()
    if not legacy then return end
    legacy.BearMinimumUIPanelRegistered = false
    if legacy.SetAttribute then
        legacy:SetAttribute("UIPanelLayout-defined", nil)
        legacy:SetAttribute("UIPanelLayout-enabled", nil)
        legacy:SetAttribute("UIPanelLayout-area", nil)
        legacy:SetAttribute("UIPanelLayout-pushable", nil)
        legacy:SetAttribute("UIPanelLayout-whileDead", nil)
    end
    if legacy.Hide then legacy:Hide() end
end

if type(baseRegisterBearMinimumUIPanel) == "function" then
    function COS_RegisterBearMinimumUIPanel(frameObject)
        if IsLegacyWindow(frameObject) then RetireLegacyWindow(); return end
        return baseRegisterBearMinimumUIPanel(frameObject)
    end
end

if type(baseShowBearMinimumWindow) == "function" then
    function COS_ShowBearMinimumWindow(frameObject)
        if IsLegacyWindow(frameObject) then
            RetireLegacyWindow()
            return true
        end
        return baseShowBearMinimumWindow(frameObject)
    end
end

function BearMinimum_RetireLegacyCommunitiesWindow()
    RetireLegacyWindow()
    return true
end

function BearMinimum_OrderScout_OpenLegacyLeadsWindow()
    RetireLegacyWindow()
    if type(BearMinimum_OpenCommunitiesChatView) == "function" then
        return BearMinimum_OpenCommunitiesChatView()
    end
    return false
end

RetireLegacyWindow()
_G.BearMinimumLegacyWindowRetirementActive = true
