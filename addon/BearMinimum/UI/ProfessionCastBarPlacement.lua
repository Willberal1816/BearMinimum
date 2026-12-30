
-- CS-012: When Edit Mode detaches PlayerCastingBarFrame, Blizzard leaves the
-- active profession cast at the detached screen position. Move that actual
-- frame beside the visible profession Create button only after the player cast
-- starts, then restore every original anchor after Blizzard hides the bar or
-- the profession view ends.
local BLIZZARD_PROFESSIONS_ADDON = "Blizzard_Professions"
local CREATE_BUTTON_GAP = 10
local CAST_BAR_VERTICAL_OFFSET = 4

local hooksInstalled = false
local positionSerial = 0
local savedPlacement
local eventFrame
local castBarHideHooked = false

local function IsObject(value)
    local valueType = type(value)
    return valueType == "table" or valueType == "userdata"
end

local function SafeField(object, key)
    if not IsObject(object) then return nil end
    local ok, value = pcall(function() return object[key] end)
    if not ok then return nil end
    return value
end

local function SafeMethodCall(object, methodName, ...)
    local method = SafeField(object, methodName)
    if type(method) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(method, object, ...)
    if not ok then return nil end
    return a, b, c, d, e
end

local function IsFrameLike(value)
    return IsObject(value)
        and type(SafeField(value, "GetNumPoints")) == "function"
        and type(SafeField(value, "GetPoint")) == "function"
        and type(SafeField(value, "ClearAllPoints")) == "function"
        and type(SafeField(value, "SetPoint")) == "function"
end

local function IsVisible(frame)
    return IsFrameLike(frame) and SafeMethodCall(frame, "IsVisible") == true
end

local function ResolveCreateButton(owner)
    if not IsObject(owner) then return nil end

    -- Regular recipes can expose both Create All and Create. Prefer the visible
    -- Create All button so the cast bar sits to the left of the complete button
    -- group instead of overlapping the quantity controls. Crafting orders fall
    -- back to their visible Create button.
    local createAll = SafeField(owner, "CreateAllButton")
    if IsVisible(createAll) then return createAll end

    local direct = SafeField(owner, "CreateButton") or SafeField(owner, "CraftButton")
    if IsVisible(direct) then return direct end

    local form = SafeField(owner, "SchematicForm")
        or SafeField(owner, "schematicForm")
        or SafeField(owner, "RecipeForm")
        or SafeField(owner, "RecipeDetails")
        or SafeField(owner, "Details")
    if IsObject(form) then
        local formCreateAll = SafeField(form, "CreateAllButton")
        if IsVisible(formCreateAll) then return formCreateAll end

        local formButton = SafeField(form, "CreateButton") or SafeField(form, "CraftButton")
        if IsVisible(formButton) then return formButton end
    end
    return nil
end

local function ResolveOrderView(root)
    if not IsObject(root) then return nil end
    local pages = {
        SafeField(root, "OrdersPage"),
        SafeField(root, "CraftingOrdersPage"),
        SafeField(root, "CraftingOrderPage"),
    }
    for _, page in ipairs(pages) do
        if IsObject(page) then
            local view = SafeField(page, "OrderView") or SafeField(page, "orderView")
            if IsFrameLike(view) then return view end
        end
    end
    return nil
end

local function ResolveActiveOwner()
    local root = _G and _G.ProfessionsFrame
    if not IsObject(root) or not IsVisible(root) then return nil end

    local craftingPage = SafeField(root, "CraftingPage")
        or SafeField(root, "craftingPage")
        or SafeField(root, "CraftPage")
    local orderView = ResolveOrderView(root)

    if IsVisible(craftingPage) and IsVisible(ResolveCreateButton(craftingPage)) then
        return craftingPage
    end
    if IsVisible(orderView) and IsVisible(ResolveCreateButton(orderView)) then
        return orderView
    end
    return nil
end

local function CapturePlacement(frame)
    local numPoints = tonumber(SafeMethodCall(frame, "GetNumPoints")) or 0
    if numPoints < 1 then return nil end

    local points = {}
    for index = 1, numPoints do
        local point, relativeTo, relativePoint, xOffset, yOffset = SafeMethodCall(frame, "GetPoint", index)
        if point then
            points[#points + 1] = {
                point = point,
                relativeTo = relativeTo,
                relativePoint = relativePoint,
                xOffset = xOffset or 0,
                yOffset = yOffset or 0,
            }
        end
    end
    if #points == 0 then return nil end
    return { frame = frame, points = points }
end

local function RestorePlacement()
    positionSerial = positionSerial + 1
    local placement = savedPlacement
    savedPlacement = nil
    if not placement or not IsFrameLike(placement.frame) then return end

    SafeMethodCall(placement.frame, "ClearAllPoints")
    for _, pointInfo in ipairs(placement.points) do
        SafeMethodCall(
            placement.frame,
            "SetPoint",
            pointInfo.point,
            pointInfo.relativeTo,
            pointInfo.relativePoint,
            pointInfo.xOffset,
            pointInfo.yOffset
        )
    end
end

local function EnsureCastBarHideHook(castBar)
    if castBarHideHooked then return true end
    if type(SafeField(castBar, "HookScript")) ~= "function" then return false end

    castBar:HookScript("OnHide", function(frame)
        if savedPlacement and savedPlacement.frame == frame then
            RestorePlacement()
        end
    end)
    castBarHideHooked = true
    return true
end

local function PositionActiveProfessionCast(serial)
    if serial ~= positionSerial then return end

    local owner = ResolveActiveOwner()
    local createButton = ResolveCreateButton(owner)
    local castBar = _G and _G.PlayerCastingBarFrame
    if not IsVisible(createButton) or not IsFrameLike(castBar) then return end
    if SafeMethodCall(castBar, "IsAttachedToPlayerFrame") ~= false then return end
    if SafeMethodCall(castBar, "IsVisible") ~= true then return end

    RestorePlacement()
    positionSerial = serial
    savedPlacement = CapturePlacement(castBar)
    if not savedPlacement then return end

    EnsureCastBarHideHook(castBar)
    SafeMethodCall(castBar, "ClearAllPoints")
    SafeMethodCall(castBar, "SetPoint", "RIGHT", createButton, "LEFT", -CREATE_BUTTON_GAP, CAST_BAR_VERTICAL_OFFSET)
end

local function OnCastStart()
    if not ResolveActiveOwner() then return end

    positionSerial = positionSerial + 1
    local serial = positionSerial
    C_Timer.After(0, function()
        PositionActiveProfessionCast(serial)
    end)
end

local function OnCastEnd()
    local castBar = savedPlacement and savedPlacement.frame
    if castBarHideHooked and IsFrameLike(castBar) and SafeMethodCall(castBar, "IsVisible") == true then
        return
    end
    RestorePlacement()
end

local function RegisterCastEvents()
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED_QUIET", "player")
end

local function UnregisterCastEvents()
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_START")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_STOP")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_INTERRUPTED")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_FAILED")
    eventFrame:UnregisterEvent("UNIT_SPELLCAST_FAILED_QUIET")
end

local function OnProfessionShow()
    RegisterCastEvents()
end

local function OnProfessionHide()
    UnregisterCastEvents()
    RestorePlacement()
end

local function InstallHooks()
    if hooksInstalled then return true end
    local professionsFrame = _G and _G.ProfessionsFrame
    if not IsFrameLike(professionsFrame) then return false end
    if type(SafeField(professionsFrame, "HookScript")) ~= "function" then return false end

    professionsFrame:HookScript("OnShow", OnProfessionShow)
    professionsFrame:HookScript("OnHide", OnProfessionHide)
    if IsVisible(professionsFrame) then OnProfessionShow() end
    hooksInstalled = true
    return true
end

eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", function(_, event, unit)
    if unit ~= "player" then return end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        OnCastStart()
    else
        OnCastEnd()
    end
end)

local loadFrame = CreateFrame("Frame")
loadFrame:RegisterEvent("ADDON_LOADED")
loadFrame:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= BLIZZARD_PROFESSIONS_ADDON then return end
    if InstallHooks() then self:UnregisterEvent("ADDON_LOADED") end
end)

local professionsLoaded = (C_AddOns and type(C_AddOns.IsAddOnLoaded) == "function" and C_AddOns.IsAddOnLoaded(BLIZZARD_PROFESSIONS_ADDON))
    or (type(IsAddOnLoaded) == "function" and IsAddOnLoaded(BLIZZARD_PROFESSIONS_ADDON))
if professionsLoaded and InstallHooks() then
    loadFrame:UnregisterEvent("ADDON_LOADED")
end
