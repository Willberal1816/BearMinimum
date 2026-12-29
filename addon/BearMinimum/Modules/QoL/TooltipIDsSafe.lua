-- keep optional tooltip IDs without forcing tooltip re-show from addon callbacks.
-- TooltipDataProcessor post-calls already run during tooltip population. Calling Show()
-- again from those callbacks is unnecessary and can extend addon-tainted execution into
-- Blizzard's protected/secret-value tooltip/widget path.

BearMinimum = BearMinimum or {}

local TooltipIDs = BearMinimum.TooltipIDs or {}
BearMinimum.TooltipIDs = TooltipIDs

local hooked = false
local dropdown

local OPTIONS = {
    { key = "showItemID", label = "Show ItemID on Tooltip" },
    { key = "showSpellID", label = "Show SpellID on Tooltip" },
    { key = "showQuestID", label = "Show QuestID on Tooltip" },
    { key = "showCurrencyID", label = "Show CurrencyID on Tooltip" },
    { key = "showNPCID", label = "Show NPC ID on Tooltip" },
    { key = "showAchievementID", label = "Show AchievementID on Tooltip" },
}

local function DB()
    local db = BM_InitDB and BM_InitDB() or (BM_DB and BM_DB())
    if not db then return nil end
    db.tooltipIDs = db.tooltipIDs or {}
    return db.tooltipIDs
end

local function IsOn()
    return BM_IsEnabled and BM_IsEnabled() == true
end

local function IsSelected(key)
    local db = DB()
    return IsOn() and db and db[key] == true
end

local function SafeNumber(value)
    local ok, result = pcall(function()
        if issecretvalue and issecretvalue(value) then return nil end
        return tonumber(value)
    end)
    if ok and result and result > 0 then return math.floor(result) end
    return nil
end

local function SafeString(value)
    local ok, result = pcall(function()
        if issecretvalue and issecretvalue(value) then return nil end
        if type(value) == "string" and value ~= "" then return value end
        return nil
    end)
    if ok then return result end
    return nil
end

local function SafeTableNumber(data, ...)
    if type(data) ~= "table" then return nil end
    for index = 1, select("#", ...) do
        local key = select(index, ...)
        local ok, value = pcall(function() return data[key] end)
        if ok then
            local numberValue = SafeNumber(value)
            if numberValue then return numberValue end
        end
    end
    return nil
end

local function SafeTableString(data, ...)
    if type(data) ~= "table" then return nil end
    for index = 1, select("#", ...) do
        local key = select(index, ...)
        local ok, value = pcall(function() return data[key] end)
        if ok then
            local stringValue = SafeString(value)
            if stringValue then return stringValue end
        end
    end
    return nil
end

local function IDFromLink(link, kind)
    link = SafeString(link)
    if not link then return nil end
    local ok, value = pcall(string.match, link, kind .. ":(%d+)")
    if ok then return SafeNumber(value) end
    return nil
end

local function AddIDLine(tooltip, label, value)
    value = SafeNumber(value)
    if not tooltip or not value or type(tooltip.AddLine) ~= "function" then return end
    pcall(tooltip.AddLine, tooltip, "BearMinimum " .. label .. ": " .. tostring(value), 0.72, 0.88, 1.00, true)
end

local function GetItemID(data)
    local direct = SafeTableNumber(data, "id", "itemID")
    if direct then return direct end

    local fromLink = IDFromLink(SafeTableString(data, "hyperlink", "link"), "item")
    if fromLink then return fromLink end

    if GameTooltip and type(GameTooltip.GetItem) == "function" then
        local ok, _, tooltipLink = pcall(GameTooltip.GetItem, GameTooltip)
        if ok then return IDFromLink(tooltipLink, "item") end
    end
end

local function GetSpellID(data)
    local direct = SafeTableNumber(data, "id", "spellID")
    if direct then return direct end

    local fromLink = IDFromLink(SafeTableString(data, "hyperlink", "link"), "spell")
    if fromLink then return fromLink end

    if GameTooltip and type(GameTooltip.GetSpell) == "function" then
        local ok, _, spellID = pcall(GameTooltip.GetSpell, GameTooltip)
        if ok then return SafeNumber(spellID) end
    end
end

local function GetQuestID(data)
    return SafeTableNumber(data, "id", "questID") or IDFromLink(SafeTableString(data, "hyperlink", "link"), "quest")
end

local function GetCurrencyID(data)
    return SafeTableNumber(data, "id", "currencyID") or IDFromLink(SafeTableString(data, "hyperlink", "link"), "currency")
end

local function GetAchievementID(data)
    return SafeTableNumber(data, "id", "achievementID") or IDFromLink(SafeTableString(data, "hyperlink", "link"), "achievement")
end

local function GetNPCIDFromGUID(guid)
    local ok, npcID = pcall(function()
        if issecretvalue and issecretvalue(guid) then return nil end
        if type(guid) ~= "string" then return nil end
        return guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    end)
    if ok then return SafeNumber(npcID) end
    return nil
end

local function GetNPCIDFromUnit(unit)
    local ok, guid = pcall(function()
        if issecretvalue and issecretvalue(unit) then return nil end
        if type(unit) ~= "string" or unit == "" then return nil end
        if UnitIsPlayer and UnitIsPlayer(unit) then return nil end
        if UnitGUID then return UnitGUID(unit) end
        return nil
    end)
    if ok then return GetNPCIDFromGUID(guid) end
    return nil
end

local function AddItemID(tooltip, data)
    if IsSelected("showItemID") then AddIDLine(tooltip, "ItemID", GetItemID(data)) end
end

local function AddSpellID(tooltip, data)
    if IsSelected("showSpellID") then AddIDLine(tooltip, "SpellID", GetSpellID(data)) end
end

local function AddQuestID(tooltip, data)
    if IsSelected("showQuestID") then AddIDLine(tooltip, "QuestID", GetQuestID(data)) end
end

local function AddCurrencyID(tooltip, data)
    if IsSelected("showCurrencyID") then AddIDLine(tooltip, "CurrencyID", GetCurrencyID(data)) end
end

local function AddAchievementID(tooltip, data)
    if IsSelected("showAchievementID") then AddIDLine(tooltip, "AchievementID", GetAchievementID(data)) end
end

local function AddNPCID(tooltip, unit)
    if IsSelected("showNPCID") then AddIDLine(tooltip, "NPC ID", GetNPCIDFromUnit(unit)) end
end

local function RegisterPostCall(dataType, callback)
    if not TooltipDataProcessor or type(TooltipDataProcessor.AddTooltipPostCall) ~= "function" or not dataType then return false end
    return pcall(TooltipDataProcessor.AddTooltipPostCall, dataType, function(tooltip, data)
        if not IsOn() then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if tooltip ~= GameTooltip then return end
        if tooltip.IsForbidden and tooltip:IsForbidden() then return end
        local tooltipTypes = Enum and Enum.TooltipDataType or nil
        if tooltipTypes and dataType == tooltipTypes.Quest and WorldMapFrame and WorldMapFrame:IsShown() then return end
        pcall(callback, tooltip, data)
    end)
end

local function EnsureHooks()
    if hooked then return end

    local installed = false
    local tooltipTypes = Enum and Enum.TooltipDataType or nil
    if tooltipTypes then
        installed = RegisterPostCall(tooltipTypes.Item, AddItemID) or installed
        installed = RegisterPostCall(tooltipTypes.Spell, AddSpellID) or installed
        installed = RegisterPostCall(tooltipTypes.Quest, AddQuestID) or installed
        installed = RegisterPostCall(tooltipTypes.Currency, AddCurrencyID) or installed
        installed = RegisterPostCall(tooltipTypes.Achievement, AddAchievementID) or installed
    end

    if hooksecurefunc and GameTooltip and GameTooltip.SetUnit then
        local ok = pcall(hooksecurefunc, GameTooltip, "SetUnit", function(tooltip, unit)
            if not IsOn() then return end
            pcall(AddNPCID, tooltip, unit)
            -- SetUnit owns tooltip presentation; do not force a second Show here.
        end)
        installed = ok or installed
    end

    hooked = installed
end

local function UpdateDropdownText()
    if not dropdown or not UIDropDownMenu_SetText then return end

    local db = DB()
    local selected = {}
    if db then
        for _, option in ipairs(OPTIONS) do
            if db[option.key] == true then selected[#selected + 1] = option.label end
        end
    end

    if #selected == 0 then
        UIDropDownMenu_SetText(dropdown, "None selected")
    elseif #selected == #OPTIONS then
        UIDropDownMenu_SetText(dropdown, "All selected")
    else
        UIDropDownMenu_SetText(dropdown, tostring(#selected) .. " selected")
    end
end

function BearMinimum_BuildTooltipIDsDropdown(parent, xOffset)
    if not parent or not CreateFrame or not UIDropDownMenu_Initialize then return 0 end

    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", tonumber(xOffset) or 220, -2)
    label:SetText("Tooltip Id's")

    dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -2)
    UIDropDownMenu_SetWidth(dropdown, 170)

    UIDropDownMenu_Initialize(dropdown, function(_, level)
        if level and level > 1 then return end
        local db = DB()
        for _, option in ipairs(OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.label
            info.checked = db and db[option.key] == true
            info.isNotRadio = true
            info.keepShownOnClick = true
            info.func = function(_, _, _, checked)
                local current = DB()
                if not current then return end
                current[option.key] = checked == true
                UpdateDropdownText()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    UpdateDropdownText()
    return 54
end

DB()
EnsureHooks()

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", EnsureHooks)
