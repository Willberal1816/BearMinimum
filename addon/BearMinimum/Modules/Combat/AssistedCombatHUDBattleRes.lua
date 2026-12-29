-- high-visibility shared battle-resurrection presentation.
--
-- The existing HUD battle-res spell icon remains the visual/action surface and
-- Blizzard remains the real charge/recharge owner. BearMinimum changes only the
-- available-charge overlay: while charges are available, a large centered number
-- replaces the tiny count. At zero charges, Blizzard's native cooldown swipe and
-- countdown numbers remain the timer presentation.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local BattleRes = Runtime.AssistedCombatHUDBattleRes or {}
Runtime.AssistedCombatHUDBattleRes = BattleRes

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local SHARED_CHARGE_SPELL_ID = 20484 -- Rebirth exposes the shared encounter battle-res pool.
local MAX_DISPLAY_COUNT = 99

local BATTLE_RES_SPELL_IDS = {
    [20484] = true,  -- Rebirth
    [61999] = true,  -- Raise Ally
    [20707] = true,  -- Soulstone
    [95750] = true,  -- Soulstone Resurrection
    [391054] = true, -- Intercession
    [345130] = true, -- Disposable Spectrophasic Reanimator
    [385403] = true, -- Tinker: Arclight Vital Correctors
    [384893] = true, -- Convincingly Realistic Jumper Cables
}

local hooksInstalled = false
local refreshQueued = false
local lastAppliedCount = 0
local lastSharedCharges
local lastNextChargeActive = false
local lastPresentationMode = "inactive"

local SafeCall = BM_SafeCall

local function BaseSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    if C_Spell and type(C_Spell.GetBaseSpell) == "function" then
        local base = SafeCall(C_Spell.GetBaseSpell, spellID)
        if type(base) == "number" and base > 0 then return base end
    end
    if C_SpellBook and type(C_SpellBook.FindBaseSpellByID) == "function" then
        local base = SafeCall(C_SpellBook.FindBaseSpellByID, spellID)
        if type(base) == "number" and base > 0 then return base end
    end
    return spellID
end

local function IsBattleResResource(resource)
    if type(resource) ~= "table" or resource.kind ~= "spell" then return false end
    local spellID = tonumber(resource.spellID)
    local baseSpellID = tonumber(resource.baseSpellID) or (spellID and BaseSpellID(spellID))
    return (spellID and BATTLE_RES_SPELL_IDS[spellID] == true)
        or (baseSpellID and BATTLE_RES_SPELL_IDS[baseSpellID] == true)
        or false
end

local function IsSharedBattleResContext()
    if type(IsInGroup) ~= "function" or IsInGroup() ~= true then return false end

    local instanceType
    if type(GetInstanceInfo) == "function" then
        local _, resolvedType = SafeCall(GetInstanceInfo)
        instanceType = resolvedType
    end
    if instanceType ~= "party" and instanceType ~= "raid" then return false end

    if type(IsEncounterInProgress) == "function" and SafeCall(IsEncounterInProgress) == true then return true end
    if type(UnitAffectingCombat) == "function" and SafeCall(UnitAffectingCombat, "player") == true then return true end

    if C_ChallengeMode and type(C_ChallengeMode.GetActiveChallengeMapID) == "function" then
        local mapID = SafeCall(C_ChallengeMode.GetActiveChallengeMapID)
        if type(mapID) == "number" and mapID > 0 then return true end
    end
    return false
end

local function GetSharedChargeInfo()
    if not IsSharedBattleResContext() then return nil end
    if not C_Spell or type(C_Spell.GetSpellCharges) ~= "function" then return nil end

    local info = SafeCall(C_Spell.GetSpellCharges, SHARED_CHARGE_SPELL_ID)
    if type(info) ~= "table" then return nil end

    local ok, currentCharges, maxCharges, cooldownStartTime, cooldownDuration, chargeModRate = pcall(function()
        return tonumber(info.currentCharges), tonumber(info.maxCharges), tonumber(info.cooldownStartTime), tonumber(info.cooldownDuration), tonumber(info.chargeModRate)
    end)
    if not ok or not currentCharges or not maxCharges or maxCharges < 1 then return nil end

    return {
        currentCharges = currentCharges,
        maxCharges = maxCharges,
        cooldownStartTime = cooldownStartTime or 0,
        cooldownDuration = cooldownDuration or 0,
        chargeModRate = chargeModRate or 1,
    }
end

local function IsRecharging(info)
    return type(info) == "table"
        and (tonumber(info.currentCharges) or 0) < (tonumber(info.maxCharges) or 0)
        and (tonumber(info.cooldownStartTime) or 0) > 0
        and (tonumber(info.cooldownDuration) or 0) > 0
end

local function EnsureOverlay(button)
    if not button or button.bearMinimumBattleResOverlay then return button and button.bearMinimumBattleResOverlay or nil end

    local overlay = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    overlay:SetPoint("CENTER", button, "CENTER", 0, 0)
    overlay:SetJustifyH("CENTER")
    overlay:SetJustifyV("MIDDLE")
    overlay:SetTextColor(1, 1, 1)
    if overlay.SetFont and STANDARD_TEXT_FONT then
        overlay:SetFont(STANDARD_TEXT_FONT, 28, "OUTLINE")
    end
    overlay:SetText("")
    overlay:Hide()
    button.bearMinimumBattleResOverlay = overlay
    return overlay
end

local function ConfigureCooldownPresentation(cooldown, showCountdownNumbers)
    if not cooldown then return end
    if type(cooldown.SetDrawSwipe) == "function" then
        pcall(cooldown.SetDrawSwipe, cooldown, true)
    end
    if type(cooldown.SetHideCountdownNumbers) == "function" then
        pcall(cooldown.SetHideCountdownNumbers, cooldown, showCountdownNumbers ~= true)
    end
end

local function SetSharedCooldown(cooldown, info)
    if not cooldown or type(cooldown.Clear) ~= "function" then return false end
    if not IsRecharging(info) then
        cooldown:Clear()
        return false
    end

    if type(cooldown.SetCooldown) ~= "function" then return false end
    local ok = pcall(cooldown.SetCooldown, cooldown, info.cooldownStartTime, info.cooldownDuration, info.chargeModRate)
    if not ok then ok = pcall(cooldown.SetCooldown, cooldown, info.cooldownStartTime, info.cooldownDuration) end
    if not ok then cooldown:Clear() end
    return ok
end

local function RestoreNativeCount(button)
    if not button or not button.nativeCount or type(button.nativeCount.SetText) ~= "function" then return end
    local resource = button.resource
    if type(resource) ~= "table" or not resource.spellID then
        button.nativeCount:SetText("")
        return
    end
    if C_Spell and type(C_Spell.GetSpellDisplayCount) == "function" then
        local displayCount = SafeCall(C_Spell.GetSpellDisplayCount, resource.spellID, MAX_DISPLAY_COUNT, "*")
        button.nativeCount:SetText(type(displayCount) == "string" and displayCount or "")
    else
        button.nativeCount:SetText("")
    end
end

local function ClearPresentation(button)
    if not button then return end
    local overlay = EnsureOverlay(button)
    if overlay then
        overlay:SetText("")
        overlay:Hide()
    end
    RestoreNativeCount(button)
    if button.nativeCooldown then ConfigureCooldownPresentation(button.nativeCooldown, true) end
    button.bearMinimumBattleResSharedPresentation = false
end

local function Apply()
    local viewer = _G[VIEWER_NAME]
    if not viewer or type(viewer.GetChildren) ~= "function" then return end

    local sharedInfo = GetSharedChargeInfo()
    local applied = 0
    local nextChargeActive = false
    local mode = "inactive"

    for _, child in ipairs({ viewer:GetChildren() }) do
        if child and child.bearMinimumNativeSelection == true and IsBattleResResource(child.resource) then
            if sharedInfo then
                local overlay = EnsureOverlay(child)
                local currentCharges = math.max(0, math.floor((tonumber(sharedInfo.currentCharges) or 0) + 0.5))
                local recharging = IsRecharging(sharedInfo)

                if child.nativeCount and type(child.nativeCount.SetText) == "function" then
                    child.nativeCount:SetText("")
                end

                if currentCharges > 0 then
                    if overlay then
                        overlay:SetText(tostring(currentCharges))
                        overlay:Show()
                    end
                    if child.nativeCooldown then
                        -- Keep the swipe when another charge is recharging, but hide
                        -- its small timer text so the large available-charge count
                        -- remains the single dominant number on the icon.
                        ConfigureCooldownPresentation(child.nativeCooldown, false)
                        nextChargeActive = SetSharedCooldown(child.nativeCooldown, sharedInfo) or nextChargeActive
                    end
                    mode = "charges"
                elseif recharging then
                    if overlay then
                        overlay:SetText("")
                        overlay:Hide()
                    end
                    if child.nativeCooldown then
                        -- At zero charges Blizzard's normal swipe plus built-in
                        -- countdown numbers are the complete timer presentation.
                        ConfigureCooldownPresentation(child.nativeCooldown, true)
                        nextChargeActive = SetSharedCooldown(child.nativeCooldown, sharedInfo) or nextChargeActive
                    end
                    mode = "nativeCountdown"
                else
                    if overlay then
                        overlay:SetText("0")
                        overlay:Show()
                    end
                    if child.nativeCooldown then
                        child.nativeCooldown:Clear()
                        ConfigureCooldownPresentation(child.nativeCooldown, true)
                    end
                    mode = "zero"
                end

                child.bearMinimumBattleResSharedPresentation = true
                applied = applied + 1
            else
                ClearPresentation(child)
            end
        end
    end

    lastAppliedCount = applied
    lastSharedCharges = sharedInfo and sharedInfo.currentCharges or nil
    lastNextChargeActive = nextChargeActive
    lastPresentationMode = mode
end

local function QueueApply(delay)
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(delay or 0, function()
        refreshQueued = false
        Apply()
    end)
end

local function InstallHooks()
    if hooksInstalled then return end
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) ~= "table" or type(native.Refresh) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    hooksInstalled = true
    hooksecurefunc(native, "Refresh", function() QueueApply(0) end)
end

function BattleRes:Refresh()
    InstallHooks()
    QueueApply(0)
end

function BattleRes:GetDiagnosticState()
    return {
        sharedChargeSourceSpellID = SHARED_CHARGE_SPELL_ID,
        eventDriven = true,
        idlePolling = false,
        customCountdownTimer = false,
        nativeZeroChargeCountdown = true,
        lastAppliedCount = lastAppliedCount,
        lastSharedCharges = lastSharedCharges,
        nextChargeCountdownActive = lastNextChargeActive,
        presentationMode = lastPresentationMode,
    }
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD",
    "PLAYER_SPECIALIZATION_CHANGED",
    "GROUP_ROSTER_UPDATE",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "ENCOUNTER_START",
    "ENCOUNTER_END",
    "SPELL_UPDATE_CHARGES",
    "SPELL_UPDATE_COOLDOWN",
    "COOLDOWN_VIEWER_DATA_LOADED",
}) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function()
    InstallHooks()
    QueueApply(0)
end)

C_Timer.After(0.25, function()
    InstallHooks()
    QueueApply(0)
end)
