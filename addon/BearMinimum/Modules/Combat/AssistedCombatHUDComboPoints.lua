-- Discrete class-resource pips beside the player's party frame.
-- This is presentation only. It never changes assisted recommendations, action
-- buttons, Blizzard unit frames, combat state, or cooldown resource membership.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Pips = Runtime.AssistedCombatHUDComboPoints or {}
Runtime.AssistedCombatHUDComboPoints = Pips

-- The only tracked resources are native, discrete, spendable/ready class powers.
-- Aura-stack systems and continuous meters are deliberately not inferred.
-- IDs are Blizzard Enum.PowerType fallbacks, not invented spell identifiers.
local POWER_TYPE_FALLBACKS = {
    ComboPoints = 4, Energy = 3, Runes = 5, SoulShards = 7,
    HolyPower = 9, Chi = 12, ArcaneCharges = 16, Essence = 19,
}
local RESOURCE_PROFILES = {
    DRUID = { power = "ComboPoints", catForm = true },
    ROGUE = { power = "ComboPoints" },
    PALADIN = { power = "HolyPower" },
    MONK = { power = "Chi", specID = 269 }, -- Windwalker
    WARLOCK = { power = "SoulShards" },
    MAGE = { power = "ArcaneCharges", specID = 62 }, -- Arcane
    EVOKER = { power = "Essence" },
    DEATHKNIGHT = { power = "Runes", runes = true },
}
local MAX_SUPPORTED_POINTS = 12
local PIP_GAP = 2

local holder
local dots = {}
local lastCount
local lastMaximum
local lastResourceKey

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) or false
end

local function PlainNumber(value)
    if IsSecret(value) then return nil end
    return type(value) == "number" and value or nil
end

local SafeCall = BM_SafeCall

-- read the same player-member frame the accepted Minimalistc party
-- layout positions. Never move, parent to, or modify Blizzard unit frames.
local function GetVisiblePartyPlayerMember()
    local party = _G.CompactPartyFrame
    local members = party and party.memberUnitFrames
    if type(members) ~= "table" then return nil end
    for _, member in ipairs(members) do
        if member and not IsSecret(member) then
            local unit = member.unit
            if type(unit) == "string" and not IsSecret(unit) then
                local isPlayer = unit == "player"
                if not isPlayer and type(UnitIsUnit) == "function" then
                    local same = SafeCall(UnitIsUnit, unit, "player")
                    isPlayer = not IsSecret(same) and same == true
                end
                if isPlayer then
                    local shown = SafeCall(member.IsShown, member)
                    if not IsSecret(shown) and shown == true then return member end
                    return nil
                end
            end
        end
    end
    return nil
end

local function PowerType(name)
    local values = Enum and Enum.PowerType
    local fromEnum = values and PlainNumber(values[name])
    return fromEnum or POWER_TYPE_FALLBACKS[name]
end

local function ResolveActiveResource()
    local class
    -- UnitClass returns localized and unlocalized class strings.
    if type(UnitClass) == "function" then
        local ok, _, english = pcall(UnitClass, "player")
        if ok then class = english end
    end
    if IsSecret(class) or type(class) ~= "string" then return nil end
    local profile = RESOURCE_PROFILES[class]
    if not profile then return false end

    -- Druid Cat Form, regardless of Druid specialization, is already accepted.
    if profile.catForm then
        local primary = PlainNumber(SafeCall(UnitPowerType, "player"))
        if primary == nil then return nil end
        if primary ~= PowerType("Energy") then return false end
    end

    -- Chi and Arcane Charges belong to Windwalker and Arcane respectively.
    if profile.specID then
        local index = PlainNumber(SafeCall(GetSpecialization))
        if index == nil then return nil end
        local specID = PlainNumber(SafeCall(GetSpecializationInfo, index))
        if specID == nil then return nil end
        if specID ~= profile.specID then return false end
    end

    local powerType = PowerType(profile.power)
    if powerType == nil then return nil end
    return profile, powerType, class
end

local function ReadResource(profile, powerType)
    if profile.runes then
        -- Six independent rune slots. Count only ready runes rather than
        -- pretending rune recharge is a continuous primary power bar.
        if type(GetRuneCount) == "function" then
            local ready = 0
            for rune = 1, 6 do
                local value = PlainNumber(SafeCall(GetRuneCount, rune))
                if value == nil or value < 0 or value > 1 then return nil end
                ready = ready + value
            end
            return 6, ready
        end
        -- Some clients only expose ready-rune count through UnitPower.
    end

    local maximum = PlainNumber(SafeCall(UnitPowerMax, "player", powerType))
    local count = PlainNumber(SafeCall(UnitPower, "player", powerType))
    if maximum == nil or count == nil then return nil end
    return maximum, count
end

local function MakeDot(parent)
    local dot = CreateFrame("Frame", nil, parent)
    dot:EnableMouse(false)

    local empty = dot:CreateTexture(nil, "ARTWORK")
    empty:SetAllPoints(dot)
    empty:SetTexture("Interface\\Common\\Indicator-Gray")
    empty:SetAlpha(0.45)
    dot.empty = empty

    local fill = dot:CreateTexture(nil, "OVERLAY", nil, 1)
    fill:SetAllPoints(dot)
    fill:SetTexture("Interface\\Common\\Indicator-Yellow")
    fill:SetAlpha(1)
    fill:Hide()
    dot.fill = fill

    local glow = dot:CreateTexture(nil, "OVERLAY", nil, 2)
    glow:SetPoint("CENTER", dot, "CENTER", 0, 0)
    glow:SetTexture("Interface\\Common\\Indicator-Yellow")
    glow:SetAlpha(0)
    glow:Hide()
    dot.glow = glow

    local flash = glow:CreateAnimationGroup()
    local rise = flash:CreateAnimation("Alpha")
    rise:SetOrder(1)
    rise:SetFromAlpha(0)
    rise:SetToAlpha(0.9)
    rise:SetDuration(0.12)
    local fade = flash:CreateAnimation("Alpha")
    fade:SetOrder(2)
    fade:SetFromAlpha(0.9)
    fade:SetToAlpha(0)
    fade:SetDuration(0.45)
    flash:SetScript("OnFinished", function()
        glow:SetAlpha(0)
        glow:Hide()
    end)
    dot.flash = flash
    return dot
end

local function EnsureHolder(member)
    if not holder then
        -- Independent noninteractive decoration, not a child of Blizzard's
        -- protected party member and not part of the rotation button.
        holder = CreateFrame("Frame", nil, UIParent)
        holder:EnableMouse(false)
        holder:SetFrameStrata("MEDIUM")
        holder:SetSize(12, 65)
        for index = 1, MAX_SUPPORTED_POINTS do
            dots[index] = MakeDot(holder)
        end
        holder:Hide()
    end
    if holder.bearMinimumAnchoredPartyMember ~= member then
        holder:ClearAllPoints()
        holder:SetPoint("LEFT", member, "RIGHT", 4, 0)
        holder.bearMinimumAnchoredPartyMember = member
    end
    return holder
end

local function HideResource()
    if holder then
        holder:Hide()
        for _, dot in ipairs(dots) do
            dot.flash:Stop()
            dot.glow:Hide()
        end
    end
    lastCount, lastMaximum, lastResourceKey = nil, nil, nil
end

local function PositionDots(maximum)
    -- Higher talent-driven caps still fit as one column beside the party box.
    local diameter = maximum >= 10 and 6 or maximum >= 8 and 7
        or maximum > 6 and 8 or maximum > 5 and 9 or 11
    local gap = maximum >= 10 and 1 or PIP_GAP
    local step = diameter + gap
    local totalHeight = maximum * diameter + (maximum - 1) * gap
    holder:SetSize(13, totalHeight)
    for index, dot in ipairs(dots) do
        dot:ClearAllPoints()
        dot:SetSize(diameter, diameter)
        dot:SetPoint("BOTTOM", holder, "BOTTOM", 0, (index - 1) * step)
        dot.glow:SetSize(diameter + 10, diameter + 10)
        if index <= maximum then dot:Show() else dot:Hide() end
    end
end

function Pips:Refresh()
    local member = GetVisiblePartyPlayerMember()
    if not member then
        HideResource()
        return
    end

    local profile, powerType, class = ResolveActiveResource()
    if profile == false then
        HideResource()
        return
    elseif profile == nil then
        -- A secret/unknown identity is not evidence for a state change.
        return
    end

    local resourceKey = class .. ":" .. profile.power
    if lastResourceKey and lastResourceKey ~= resourceKey then
        HideResource()
    end

    local maximum, count = ReadResource(profile, powerType)
    -- In restricted combat some power readings are secret; never compare,
    -- branch on, or use a secret value as an array index.
    if maximum == nil or count == nil then return end
    if maximum < 1 or maximum > MAX_SUPPORTED_POINTS then
        HideResource()
        return
    end
    maximum = math.floor(maximum)
    count = math.max(0, math.min(maximum, math.floor(count)))

    EnsureHolder(member)
    if maximum ~= lastMaximum then PositionDots(maximum) end

    local wasBelowFull = lastCount ~= nil
        and lastMaximum == maximum
        and lastCount < maximum
    local becameFull = count == maximum and wasBelowFull
    for index = 1, maximum do
        local dot = dots[index]
        if index <= count then dot.fill:Show() else dot.fill:Hide() end
        if index > count then
            dot.flash:Stop()
            dot.glow:Hide()
        elseif becameFull then
            dot.flash:Stop()
            dot.glow:SetAlpha(0)
            dot.glow:Show()
            dot.flash:Play()
        end
    end

    lastCount, lastMaximum, lastResourceKey = count, maximum, resourceKey
    holder:Show()
end

function Pips:GetDiagnosticState()
    return {
        owner = "AssistedCombatHUDComboPoints",
        presentationOnly = true,
        nativeDiscreteClassResources = true,
        supportedClasses = 8,
        druidAllSpecsInCatForm = true,
        readyRuneCounts = true,
        addonOwned = true,
        anchoredToVisiblePartyPlayerMember = true,
        rotationButtonUnchanged = true,
        visible = holder and holder:IsShown() == true or false,
        lastCount = lastCount,
        maximum = lastMaximum,
        resourceKey = lastResourceKey,
        idlePolling = false,
    }
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED",
    "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "UNIT_POWER_UPDATE",
    "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UPDATE_SHAPESHIFT_FORM",
    "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    "GROUP_ROSTER_UPDATE", "EDIT_MODE_LAYOUTS_UPDATED",
    "RUNE_POWER_UPDATE",
}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, unit)
    if (event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER"
        or event == "UNIT_DISPLAYPOWER" or event == "PLAYER_SPECIALIZATION_CHANGED")
        and unit ~= "player" then return end
    Pips:Refresh()
end)

-- Party player-member assignment may settle after the first world-entry event.
C_Timer.After(0.3, function() Pips:Refresh() end)
C_Timer.After(0.8, function() Pips:Refresh() end)
