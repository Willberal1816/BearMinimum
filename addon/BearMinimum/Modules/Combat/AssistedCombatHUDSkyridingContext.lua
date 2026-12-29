-- / contextual Skyriding essentials around the Assisted Combat HUD.
-- Display-only. The active Blizzard bonus bar is the sole visibility/source owner.
-- No mount, aura, or canGlide heuristics are used, and this module never rebuilds
-- the existing cooldown/item/trinket lanes.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Skyriding = Runtime.AssistedCombatHUDSkyriding or {}
Runtime.AssistedCombatHUDSkyriding = Skyriding

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local CENTER_SIZE = 96
local ICON_SIZE = 48
local MAX_DISPLAY_COUNT = 99

local SPELLS = {
    { key = "skywardAscent", spellID = 372610 },
    { key = "surgeForward", spellID = 372608 },
    { key = "whirlingSurge", spellID = 361584 },
    { key = "secondWind", spellID = 425782 },
}

local buttons = {}
local hooksInstalled = false
local refreshQueued = false
local trailingGeneration = 0
local lastStateSignature = ""
local lastActiveBonusIndex
local lastActiveCount = 0

local SafeCall = BM_SafeCall

local function IsReadableValue(value)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret == true then return false end
    end
    if type(canaccessvalue) == "function" then
        local ok, accessible = pcall(canaccessvalue, value)
        if ok and accessible == false then return false end
    end
    return true
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatHUDSkyriding", action, fields)
    end
end

local function GetViewer()
    return _G[VIEWER_NAME]
end

local function CompactBinding(text)
    if type(text) ~= "string" or text == "" then return text end
    local rest, modifiers = text, ""
    local prefixes = {
        { "CONTROL", "C" }, { "CTRL", "C" }, { "SHIFT", "S" },
        { "ALT", "A" }, { "META", "M" },
    }
    for _ = 1, 4 do
        local upper, matched = rest:upper(), false
        for _, entry in ipairs(prefixes) do
            local startPos, endPos = upper:find("^" .. entry[1] .. "%s*[%-%+]%s*")
            if startPos then
                modifiers = modifiers .. entry[2]
                rest = rest:sub(endPos + 1)
                matched = true
                break
            end
        end
        if not matched then break end
    end
    rest = rest:gsub("^%s+", ""):gsub("%s+$", "")
    return modifiers == "" and rest or (modifiers .. rest)
end

local function GetBindingForButton(button)
    if not button or type(button.GetName) ~= "function" then return nil end
    local key
    if type(button.bindingAction) == "string" and button.bindingAction ~= ""
        and type(GetBindingKey) == "function" then
        key = SafeCall(GetBindingKey, button.bindingAction)
    end
    if not key and type(GetBindingKey) == "function" then
        local name = SafeCall(button.GetName, button)
        if type(name) == "string" and name ~= "" then
            key = SafeCall(GetBindingKey, "CLICK " .. name .. ":LeftButton")
        end
    end
    if type(key) ~= "string" or key == "" then return nil end
    local display = type(GetBindingText) == "function" and SafeCall(GetBindingText, key, 1) or key
    if type(display) ~= "string" or display == "" then display = key end
    return CompactBinding(display)
end

local function FindBindingForSlot(slot)
    slot = IsReadableValue(slot) and tonumber(slot) or nil
    if not slot then return nil end

    for index = 1, 12 do
        local actionButton = _G["ActionButton" .. index]
        local action = actionButton and actionButton.action
        if IsReadableValue(action) and tonumber(action) == slot then
            return GetBindingForButton(actionButton)
        end
    end

    -- During a bonus-page transition the button.action fields can settle one frame
    -- after the bonus-bar event. The physical main-bar binding remains ACTIONBUTTONn,
    -- where n is the position within the twelve-slot page.
    local buttonIndex = ((slot - 1) % 12) + 1
    return GetBindingForButton(_G["ActionButton" .. buttonIndex])
end

local function GetCurrentBonusIndex()
    local api = C_ActionBar
    if type(api) ~= "table"
        or type(api.HasBonusActionBar) ~= "function"
        or type(api.GetBonusBarIndex) ~= "function" then
        return nil
    end
    if SafeCall(api.HasBonusActionBar) ~= true then return nil end
    local index = SafeCall(api.GetBonusBarIndex)
    if not IsReadableValue(index) or type(index) ~= "number" then return nil end
    return index
end

local function FindActiveBonusSlot(spellID, currentBonusIndex)
    local api = C_ActionBar
    if type(api) ~= "table"
        or type(api.FindSpellActionButtons) ~= "function"
        or type(api.GetBonusBarIndexForSlot) ~= "function" then
        return nil
    end

    local slots = SafeCall(api.FindSpellActionButtons, spellID)
    if type(slots) ~= "table" or not IsReadableValue(slots) then return nil end

    for _, rawSlot in ipairs(slots) do
        local slot = IsReadableValue(rawSlot) and tonumber(rawSlot) or nil
        if slot then
            local slotBonusIndex = SafeCall(api.GetBonusBarIndexForSlot, slot)
            if IsReadableValue(slotBonusIndex) and slotBonusIndex == currentBonusIndex then
                return slot
            end
        end
    end
    return nil
end

local function CreateButton(parent, definition)
    local button = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    button:SetSize(ICON_SIZE, ICON_SIZE)
    button:EnableMouse(false)
    button.bearMinimumSkyridingHUD = true
    button.skyDefinition = definition
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    button:SetBackdropColor(0.02, 0.02, 0.02, 0.72)
    button:SetBackdropBorderColor(0.20, 0.20, 0.20, 0.82)

    -- Deliberately use Skyriding-owned field names. Existing item/trinket code uses
    -- generic icon/cooldown/keybind fields as a legacy spell-frame discriminator.
    button.skyIcon = button:CreateTexture(nil, "ARTWORK")
    button.skyIcon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    button.skyIcon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
    button.skyIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    button.skyCooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.skyCooldown:SetAllPoints(button.skyIcon)
    button.skyCooldown:SetDrawEdge(false)
    button.skyCooldown:SetDrawBling(false)
    button.skyCooldown:SetHideCountdownNumbers(false)

    button.skyKeybind = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.skyKeybind:SetPoint("TOPRIGHT", button, "TOPRIGHT", -3, -3)
    button.skyKeybind:SetJustifyH("RIGHT")
    button.skyKeybind:SetTextColor(1, 1, 1)
    if button.skyKeybind.SetFont and STANDARD_TEXT_FONT then
        button.skyKeybind:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    end

    button.skyCount = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.skyCount:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
    button.skyCount:SetJustifyH("RIGHT")
    button.skyCount:SetJustifyV("BOTTOM")
    button.skyCount:SetTextColor(1, 1, 1)
    if button.skyCount.SetFont and STANDARD_TEXT_FONT then
        button.skyCount:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
    end

    button:Hide()
    return button
end

local function EnsureCenterGeometry()
    local viewer = GetViewer()
    if not viewer then return false end
    local width, height = SafeCall(viewer.GetSize, viewer)
    width, height = tonumber(width), tonumber(height)
    if width and height and math.abs(width - CENTER_SIZE) < 0.01 and math.abs(height - CENTER_SIZE) < 0.01 then
        return true
    end
    viewer:SetSize(CENTER_SIZE, CENTER_SIZE)
    return true
end

local function EnsureButtons()
    local viewer = GetViewer()
    if not viewer then return false end
    for _, definition in ipairs(SPELLS) do
        if not buttons[definition.key] then
            buttons[definition.key] = CreateButton(viewer, definition)
        end
    end

    local skyward = buttons.skywardAscent
    local surge = buttons.surgeForward
    local whirling = buttons.whirlingSurge
    local secondWind = buttons.secondWind

    -- one authoritative layout writer. The accepted left-side order is
    -- Surge Forward outer-left, Skyward Ascent inner-left.
    skyward:ClearAllPoints()
    skyward:SetPoint("TOPRIGHT", viewer, "TOPLEFT", 0, 0)
    surge:ClearAllPoints()
    surge:SetPoint("TOPRIGHT", skyward, "TOPLEFT", 0, 0)
    whirling:ClearAllPoints()
    whirling:SetPoint("TOPLEFT", viewer, "TOPRIGHT", 0, 0)
    secondWind:ClearAllPoints()
    secondWind:SetPoint("TOPLEFT", whirling, "TOPRIGHT", 0, 0)
    return true
end

local function ApplyDuration(cooldown, durationObject)
    if not durationObject or type(cooldown.SetCooldownFromDurationObject) ~= "function" then return false end
    return pcall(cooldown.SetCooldownFromDurationObject, cooldown, durationObject)
end

local function UpdateCooldown(button, slot)
    local api = C_ActionBar
    local applied = false

    if type(api) == "table" and type(api.GetActionCharges) == "function"
        and type(api.GetActionChargeDuration) == "function" then
        local chargeInfo = SafeCall(api.GetActionCharges, slot)
        local rechargeActive = type(chargeInfo) == "table"
            and IsReadableValue(chargeInfo.isActive)
            and chargeInfo.isActive == true
        if rechargeActive then
            applied = ApplyDuration(button.skyCooldown, SafeCall(api.GetActionChargeDuration, slot))
        end
    end

    if not applied and type(api) == "table" and type(api.GetActionCooldownDuration) == "function" then
        applied = ApplyDuration(button.skyCooldown, SafeCall(api.GetActionCooldownDuration, slot, true))
    end

    if not applied then button.skyCooldown:Clear() end
end

local function UpdateButton(button, slot)
    local api = C_ActionBar
    button.skyActionSlot = slot

    local texture = type(api) == "table" and type(api.GetActionTexture) == "function"
        and SafeCall(api.GetActionTexture, slot) or nil
    button.skyIcon:SetTexture(IsReadableValue(texture) and texture or nil)
    button.skyKeybind:SetText(FindBindingForSlot(slot) or "")

    local displayCount = type(api) == "table" and type(api.GetActionDisplayCount) == "function"
        and SafeCall(api.GetActionDisplayCount, slot, MAX_DISPLAY_COUNT, "*") or nil
    button.skyCount:SetText(IsReadableValue(displayCount) and type(displayCount) == "string" and displayCount or "")

    UpdateCooldown(button, slot)
    button:Show()
end

local function HideButton(button)
    if not button then return end
    button.skyActionSlot = nil
    button.skyIcon:SetTexture(nil)
    button.skyKeybind:SetText("")
    button.skyCount:SetText("")
    button.skyCooldown:Clear()
    button:Hide()
end

local function Refresh()
    if not EnsureCenterGeometry() or not EnsureButtons() then return end

    local currentBonusIndex = GetCurrentBonusIndex()
    local activeCount = 0
    local signatureParts = { "bonus=" .. tostring(currentBonusIndex or 0) }

    for _, definition in ipairs(SPELLS) do
        local slot = currentBonusIndex and FindActiveBonusSlot(definition.spellID, currentBonusIndex) or nil
        local button = buttons[definition.key]
        if slot then
            activeCount = activeCount + 1
            UpdateButton(button, slot)
            signatureParts[#signatureParts + 1] = definition.key .. "=" .. tostring(slot)
        else
            HideButton(button)
            signatureParts[#signatureParts + 1] = definition.key .. "=0"
        end
    end

    lastActiveBonusIndex = currentBonusIndex
    lastActiveCount = activeCount

    local signature = table.concat(signatureParts, ",")
    if signature ~= lastStateSignature then
        lastStateSignature = signature
        DiagnosticEvent("ACTIVE_BONUSBAR_STATE_CHANGED", {
            active = activeCount > 0,
            bonusBarIndex = currentBonusIndex or 0,
            activeSkyridingActionCount = activeCount,
            slots = signature,
            source = "activeBonusBarSlots",
        })
    end
end

local function QueueRefresh(withTrailing)
    if not refreshQueued then
        refreshQueued = true
        C_Timer.After(0, function()
            refreshQueued = false
            Refresh()
        end)
    end

    if withTrailing then
        trailingGeneration = trailingGeneration + 1
        local generation = trailingGeneration
        C_Timer.After(0.10, function()
            if generation ~= trailingGeneration then return end
            Refresh()
        end)
    end
end

local function InstallHooks()
    if hooksInstalled or type(hooksecurefunc) ~= "function" then return end
    local engine = Runtime.AssistedCombatViewer
    if type(engine) ~= "table" or type(engine.Refresh) ~= "function" then return end
    hooksInstalled = true
    hooksecurefunc(engine, "Refresh", function()
        QueueRefresh(false)
    end)
end

function Skyriding:Refresh()
    InstallHooks()
    QueueRefresh(true)
end

function Skyriding:GetDiagnosticState()
    return {
        active = lastActiveCount > 0,
        activeBonusBarIndex = lastActiveBonusIndex or 0,
        activeSkyridingActionCount = lastActiveCount,
        centerLogicalSize = CENTER_SIZE,
        iconLogicalSize = ICON_SIZE,
        source = "activeBonusBarSlots",
        mountHeuristic = false,
        auraHeuristic = false,
        canGlideHeuristic = false,
        nativeLaneRefreshInvocations = false,
        isolatedChildFields = true,
        idlePolling = false,
    }
end

local eventFrame = CreateFrame("Frame")
local events = {
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "UPDATE_BONUS_ACTIONBAR",
    "ACTIONBAR_PAGE_CHANGED",
    "ACTIONBAR_SLOT_CHANGED",
    "UPDATE_BINDINGS",
    "ACTIONBAR_UPDATE_COOLDOWN",
    "SPELL_UPDATE_COOLDOWN",
    "SPELL_UPDATE_CHARGES",
    "SPELLS_CHANGED",
}
for _, event in ipairs(events) do eventFrame:RegisterEvent(event) end

eventFrame:SetScript("OnEvent", function(_, event)
    InstallHooks()
    local structural = event == "PLAYER_LOGIN"
        or event == "PLAYER_ENTERING_WORLD"
        or event == "UPDATE_BONUS_ACTIONBAR"
        or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "ACTIONBAR_SLOT_CHANGED"
        or event == "SPELLS_CHANGED"
    QueueRefresh(structural)
end)

C_Timer.After(0, function()
    InstallHooks()
    QueueRefresh(true)
end)
