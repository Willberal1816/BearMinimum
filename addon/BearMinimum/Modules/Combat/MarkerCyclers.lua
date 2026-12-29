-- BearMinimum: BearMinimum Marker Cyclers
-- Always-on keybindable secure buttons for cycling raid target markers and world markers.

BearMinimum = BearMinimum or {}

local MarkerCyclers = {}
BearMinimum.MarkerCyclers = MarkerCyclers

local RAID_BUTTON_NAME = "BearMinimumRaidMarkerCycler"
local WORLD_BUTTON_NAME = "BearMinimumWorldMarkerCycler"

local function CreateCyclerButton(name, mode)
    local button = _G[name]
    if button then return button end

    button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
    button:SetAttribute("type", "macro")
    button:RegisterForClicks("AnyDown", "AnyUp")

    local body = "i = 0; order = newtable()"
    for marker = 1, 8 do
        body = body .. string.format("\ntinsert(order, %d)", marker)
    end
    SecureHandlerExecute(button, body)

    if SecureHandlerUnwrapScript then
        SecureHandlerUnwrapScript(button, "PreClick")
    end

    if mode == "world" then
        SecureHandlerWrapScript(button, "PreClick", button, [=[
            if not down or not next(order) then return end
            i = i % #order + 1
            self:SetAttribute("macrotext", "/wm [@cursor]" .. order[i])
        ]=])
    else
        SecureHandlerWrapScript(button, "PreClick", button, [=[
            if not down or not next(order) then return end
            i = i % #order + 1
            self:SetAttribute("macrotext", "/tm [@mouseover,exists,nodead][] " .. order[i])
        ]=])
    end

    return button
end

function MarkerCyclers:Enable()
    CreateCyclerButton(RAID_BUTTON_NAME, "raid")
    CreateCyclerButton(WORLD_BUTTON_NAME, "world")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    MarkerCyclers:Enable()
end)

if IsLoggedIn and IsLoggedIn() then
    MarkerCyclers:Enable()
end
