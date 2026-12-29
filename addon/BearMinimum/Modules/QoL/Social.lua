BearMinimum = BearMinimum or {}

local Social = {}
local FEATURE_KEY = "social"

local DEFAULTS = {
    acceptGroupInvites = false,
    acceptSummons = false,
}

local OPTIONS = {
    { key = "acceptGroupInvites", label = "Automatically accept group invites" },
    { key = "acceptSummons", label = "Automatically accept summons" },
}

local frame
local dropdown
local suppressPartyAccept

local function IsOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function DB()
    local db = BM_DB and BM_DB()
    if not db then return nil end

    db.social = db.social or {}

    for key, value in pairs(DEFAULTS) do
        if db.social[key] == nil then
            db.social[key] = value
        end
    end

    return db.social
end

local function IsSelected(key)
    local db = DB()
    return IsOn() and db and db[key] == true
end

local function AcceptInvite()
    if not IsSelected("acceptGroupInvites") then return end
    if suppressPartyAccept then return end

    suppressPartyAccept = true
    if AcceptGroup then pcall(AcceptGroup) end
    if StaticPopup_Hide then pcall(StaticPopup_Hide, "PARTY_INVITE") end
    C_Timer.After(0.2, function()
        suppressPartyAccept = false
    end)
end

local function AcceptSummon()
    if not IsSelected("acceptSummons") then return end
    if C_SummonInfo and C_SummonInfo.ConfirmSummon then
        pcall(C_SummonInfo.ConfirmSummon)
    end
    if StaticPopup_Hide then pcall(StaticPopup_Hide, "CONFIRM_SUMMON") end
end

local function UpdateDropdownText()
    if not dropdown or not UIDropDownMenu_SetText then return end

    local db = DB()
    local selected = {}
    if db then
        for _, option in ipairs(OPTIONS) do
            if db[option.key] == true then
                selected[#selected + 1] = option.label
            end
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

local function BuildSocialDropdown(parent, anchor)
    if not CreateFrame or not UIDropDownMenu_Initialize then return 0 end

    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    if anchor then
        label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
    else
        label:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -2)
    end
    label:SetText("Social actions")

    dropdown = CreateFrame("Frame", "BearMinimumSocialDropdown", parent, "UIDropDownMenuTemplate")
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
                local socialDB = DB()
                if not socialDB then return end
                socialDB[option.key] = checked == true
                UpdateDropdownText()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    UpdateDropdownText()

    local tooltipHeight = 0
    if type(BearMinimum_BuildTooltipIDsDropdown) == "function" then
        tooltipHeight = tonumber(BearMinimum_BuildTooltipIDsDropdown(parent, 220)) or 0
    end

    return math.max(54, tooltipHeight)
end

function Social.Enable()
    if not frame then
        frame = CreateFrame("Frame")
        frame:RegisterEvent("PARTY_INVITE_REQUEST")
        frame:RegisterEvent("CONFIRM_SUMMON")
        frame:SetScript("OnEvent", function(_, event)
            if event == "PARTY_INVITE_REQUEST" then
                AcceptInvite()
            elseif event == "CONFIRM_SUMMON" then
                AcceptSummon()
            end
        end)
    end
end

function Social.Disable()
    if DropDownList1 and DropDownList1:IsShown() then
        DropDownList1:Hide()
    end
end

local function BuildOptions(row, anchor)
    return BuildSocialDropdown(row, anchor)
end

BM_RegisterFeature(FEATURE_KEY, {
    name = "Social",
    optionsOnly = true,
    description = "Social quality-of-life tools.",
    optionText = "Social actions Automatically accept group invites Automatically accept summons Tooltip Id's ItemID SpellID QuestID CurrencyID NPC ID AchievementID",
    category = "General",
    defaultEnabled = true,
    enable = Social.Enable,
    disable = Social.Disable,
    buildOptions = BuildOptions,
})