-- preserve last-known-good managed active timers across combat-deferred refreshes.
--
-- Cooldown Viewer override/data events can mark static metadata dirty during combat, and current/
-- linked spell signatures can change while managed aura candidate filters cannot be rebound safely.
-- 3.20 failed closed by hiding the managed container in both cases, exposing the normal cooldown.
-- During restricted combat, retain cached selfAura classification and the already-bound managed
-- AuraContainer; defer metadata/filter mutation until PLAYER_REGEN_ENABLED. Proc truth remains exact.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local AbilityState = Runtime.AssistedCombatHUDAbilityState or {}
Runtime.AssistedCombatHUDAbilityState = AbilityState

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local BLUE_R, BLUE_G, BLUE_B = 0.18, 0.62, 1.00

local trackedButtons = setmetatable({}, { __mode = "k" })
local cooldownViewerLinks = {}
local cooldownViewerSelfAuraCooldowns = {}
local cooldownViewerLinksDirty = true
local refreshQueued = false
local nativeRefreshHooked = false

local issecretvalue = _G.issecretvalue or function() return false end
local canaccessvalue = _G.canaccessvalue

local function IsAccessible(value)
    if issecretvalue(value) then return false end
    if type(canaccessvalue) == "function" and not canaccessvalue(value) then return false end
    return true
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if not ok or not IsAccessible(a) then return nil end
    return a, b, c, d, e
end

local function SafeNumber(value)
    if not IsAccessible(value) or type(value) ~= "number" then return nil end
    if value ~= value then return nil end
    return value
end

local function InRestrictedCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function BaseSpellID(spellID)
    spellID = SafeNumber(spellID)
    if not spellID then return nil end
    if C_Spell and type(C_Spell.GetBaseSpell) == "function" then
        local base = SafeNumber(SafeCall(C_Spell.GetBaseSpell, spellID))
        if base and base > 0 then return base end
    end
    if C_SpellBook and type(C_SpellBook.FindBaseSpellByID) == "function" then
        local base = SafeNumber(SafeCall(C_SpellBook.FindBaseSpellByID, spellID))
        if base and base > 0 then return base end
    end
    return spellID
end

local function CurrentSpellID(baseSpellID)
    baseSpellID = SafeNumber(baseSpellID)
    if not baseSpellID then return nil end
    if C_Spell and type(C_Spell.GetOverrideSpell) == "function" then
        local override = SafeNumber(SafeCall(C_Spell.GetOverrideSpell, baseSpellID, 0, true))
        if override and override > 0 then return override end
    end
    if C_SpellBook and type(C_SpellBook.FindSpellOverrideByID) == "function" then
        local override = SafeNumber(SafeCall(C_SpellBook.FindSpellOverrideByID, baseSpellID))
        if override and override > 0 then return override end
    end
    return baseSpellID
end

local function EnsureProcVisual(button)
    if not button or type(button.CreateFontString) ~= "function" then return nil end
    if button.bearMinimumProcVisual then return button.bearMinimumProcVisual end

    local procGlow = CreateFrame("Frame", nil, button, "BackdropTemplate")
    procGlow:SetPoint("TOPLEFT", button, "TOPLEFT", -5, 5)
    procGlow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 5, -5)
    procGlow:SetFrameLevel((button:GetFrameLevel() or 0) + 5)
    procGlow:EnableMouse(false)
    procGlow:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 3 })
    procGlow:SetBackdropColor(0, 0, 0, 0)
    procGlow:SetBackdropBorderColor(BLUE_R, BLUE_G, BLUE_B, 1)
    procGlow:SetAlpha(0.35)
    procGlow:Hide()

    local pulse = procGlow:CreateAnimationGroup()
    pulse:SetLooping("REPEAT")
    local brighten = pulse:CreateAnimation("Alpha")
    brighten:SetFromAlpha(0.35)
    brighten:SetToAlpha(1.0)
    brighten:SetDuration(0.42)
    brighten:SetOrder(1)
    local dim = pulse:CreateAnimation("Alpha")
    dim:SetFromAlpha(1.0)
    dim:SetToAlpha(0.35)
    dim:SetDuration(0.42)
    dim:SetOrder(2)

    local visuals = {
        procGlow = procGlow,
        procPulse = pulse,
    }
    button.bearMinimumProcVisual = visuals
    return visuals
end

local function SetProcVisual(button, shown)
    local visuals = EnsureProcVisual(button)
    if not visuals then return end
    if shown then
        visuals.procGlow:Show()
        if not visuals.procPulse:IsPlaying() then visuals.procPulse:Play() end
    else
        if visuals.procPulse:IsPlaying() then visuals.procPulse:Stop() end
        visuals.procGlow:SetAlpha(0.35)
        visuals.procGlow:Hide()
    end
end

local function AddAssociation(group, selfAura)
    for spellID in pairs(group) do
        cooldownViewerLinks[spellID] = cooldownViewerLinks[spellID] or {}
        for linkedID in pairs(group) do cooldownViewerLinks[spellID][linkedID] = true end
        if selfAura then cooldownViewerSelfAuraCooldowns[spellID] = true end

        local base = BaseSpellID(spellID)
        if base then
            cooldownViewerLinks[base] = cooldownViewerLinks[base] or {}
            for linkedID in pairs(group) do cooldownViewerLinks[base][linkedID] = true end
            if selfAura then cooldownViewerSelfAuraCooldowns[base] = true end
        end
    end
end

local function RebuildCooldownViewerLinks()
    if InRestrictedCombat() then return false end

    cooldownViewerLinks = {}
    cooldownViewerSelfAuraCooldowns = {}
    cooldownViewerLinksDirty = false
    if not C_CooldownViewer
        or type(C_CooldownViewer.GetCooldownViewerCategorySet) ~= "function"
        or type(C_CooldownViewer.GetCooldownViewerCooldownInfo) ~= "function" then return true end

    for category = 0, 8 do
        local cooldownIDs = SafeCall(C_CooldownViewer.GetCooldownViewerCategorySet, category, true)
        if type(cooldownIDs) == "table" then
            for _, cooldownID in ipairs(cooldownIDs) do
                local info = SafeCall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cooldownID)
                if IsAccessible(info) and type(info) == "table" then
                    local group = {}
                    local ok, spellID, overrideSpellID, overrideTooltipSpellID, linkedSpellIDs, selfAura = pcall(function()
                        return info.spellID, info.overrideSpellID, info.overrideTooltipSpellID, info.linkedSpellIDs, info.selfAura
                    end)
                    if ok then
                        for _, candidate in ipairs({ spellID, overrideSpellID, overrideTooltipSpellID }) do
                            candidate = SafeNumber(candidate)
                            if candidate and candidate > 0 then group[candidate] = true end
                        end
                        if IsAccessible(linkedSpellIDs) and type(linkedSpellIDs) == "table" then
                            for _, linkedID in ipairs(linkedSpellIDs) do
                                linkedID = SafeNumber(linkedID)
                                if linkedID and linkedID > 0 then group[linkedID] = true end
                            end
                        end
                    end
                    if next(group) then
                        AddAssociation(group, IsAccessible(selfAura) and selfAura == true)
                    end
                end
            end
        end
    end
    return true
end

local function GetButtonSpellIDs(button)
    local resource = button and button.resource or nil
    if type(resource) ~= "table" or resource.kind ~= "spell" then return nil end
    local resourceSpellID = SafeNumber(resource.spellID)
    local baseSpellID = BaseSpellID(resource.baseSpellID or resourceSpellID)
    local currentSpellID = CurrentSpellID(baseSpellID or resourceSpellID) or resourceSpellID
    return currentSpellID, baseSpellID, resourceSpellID
end

local function BuildAuraCandidateMap(currentSpellID, baseSpellID, resourceSpellID)
    if cooldownViewerLinksDirty and not InRestrictedCombat() then
        RebuildCooldownViewerLinks()
    end

    local includeSpellIDs = {}
    local function AddCandidate(spellID)
        spellID = SafeNumber(spellID)
        if spellID and spellID > 0 then includeSpellIDs[spellID] = true end
    end

    for _, spellID in ipairs({ currentSpellID, resourceSpellID, baseSpellID }) do
        AddCandidate(spellID)
    end

    local direct = {}
    for spellID in pairs(includeSpellIDs) do direct[#direct + 1] = spellID end
    for _, spellID in ipairs(direct) do
        local links = cooldownViewerLinks[spellID] or cooldownViewerLinks[BaseSpellID(spellID)]
        if type(links) == "table" then
            for linkedID in pairs(links) do AddCandidate(linkedID) end
        end

        if C_UnitAuras and type(C_UnitAuras.GetCooldownAuraBySpellID) == "function" then
            AddCandidate(SafeCall(C_UnitAuras.GetCooldownAuraBySpellID, spellID))
        end
    end

    local ids = {}
    for spellID in pairs(includeSpellIDs) do ids[#ids + 1] = spellID end
    table.sort(ids)
    return includeSpellIDs, table.concat(ids, ",")
end

local function InitializeManagedAuraButton(auraButton, container)
    auraButton:SetAllPoints(container)
    auraButton:EnableMouse(false)

    local centerMask = auraButton:CreateTexture(nil, "ARTWORK", nil, 1)
    centerMask:SetPoint("CENTER", auraButton, "CENTER", 0, 0)
    centerMask:SetSize(44, 24)
    centerMask:SetColorTexture(0, 0, 0, 0.88)

    local durationText = auraButton:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    durationText:SetPoint("CENTER", auraButton, "CENTER", 0, 0)
    durationText:SetJustifyH("CENTER")
    durationText:SetJustifyV("MIDDLE")
    durationText:SetTextColor(1, 1, 1)
    if durationText.SetFont and STANDARD_TEXT_FONT then
        durationText:SetFont(STANDARD_TEXT_FONT, 17, "OUTLINE")
    end
    auraButton:SetDurationText(durationText, {})

    local border = CreateFrame("Frame", nil, auraButton, "BackdropTemplate")
    border:SetPoint("TOPLEFT", auraButton, "TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", auraButton, "BOTTOMRIGHT", 2, -2)
    border:SetFrameLevel((auraButton:GetFrameLevel() or 0) + 2)
    border:EnableMouse(false)
    border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    border:SetBackdropColor(0, 0, 0, 0)
    border:SetBackdropBorderColor(BLUE_R, BLUE_G, BLUE_B, 1)

    auraButton.bearMinimumActiveDurationText = durationText
    auraButton.bearMinimumActiveBorder = border
end

local function EnsureManagedAuraOverlay(button, includeSpellIDs, signature)
    local state = trackedButtons[button]
    if not state then return false end

    local managed = state.managedAura
    if not managed then
        local ok, container = pcall(CreateFrame, "AuraContainer", nil, button, "CustomAuraContainerTemplate")
        if not ok or not container then
            state.managedAuraUnavailable = true
            return false
        end

        container:SetAllPoints(button)
        container:SetFrameLevel((button:GetFrameLevel() or 0) + 2)
        container:EnableMouse(false)

        local unitOK = pcall(container.SetUnit, container, "player")
        if not unitOK then
            container:Hide()
            state.managedAuraUnavailable = true
            return false
        end

        local options = {
            candidateFilters = {
                includeSpellIDs = includeSpellIDs,
                isFromPlayerOrPlayerPet = true,
            },
            initializeFrame = function(auraButton)
                InitializeManagedAuraButton(auraButton, container)
            end,
        }

        local addOK, auraFrame = pcall(container.AddAuraSlot, container, "active", "HELPFUL|PLAYER", options)
        if not addOK or not auraFrame then
            container:Hide()
            state.managedAuraUnavailable = true
            return false
        end

        managed = {
            container = container,
            auraFrame = auraFrame,
            signature = signature,
        }
        state.managedAura = managed
        state.managedAuraUnavailable = false
        container:Show()
        return true
    end

    managed.container:Show()
    if managed.signature == signature then return true end

    if InRestrictedCombat() then
        state.managedAuraDeferred = true
        managed.container:Show()
        return true
    end

    local ok = pcall(
        managed.container.SetAuraSlotCandidateFilters,
        managed.container,
        "active",
        {
            includeSpellIDs = includeSpellIDs,
            isFromPlayerOrPlayerPet = true,
        }
    )
    if ok then
        managed.signature = signature
        state.managedAuraDeferred = nil
        managed.container:Show()
        return true
    end

    managed.container:Hide()
    state.managedAuraDeferred = true
    return false
end

local function HideManagedAuraOverlay(button)
    local state = trackedButtons[button]
    local managed = state and state.managedAura or nil
    if managed and managed.container then
        pcall(managed.container.Hide, managed.container)
    end
end

local function IsProcActive(currentSpellID, _baseSpellID, resourceSpellID)
    if not C_SpellActivationOverlay
        or type(C_SpellActivationOverlay.IsSpellOverlayed) ~= "function" then
        return false
    end

    local seen = {}
    for _, spellID in ipairs({ currentSpellID, resourceSpellID }) do
        spellID = SafeNumber(spellID)
        if spellID and spellID > 0 and not seen[spellID] then
            seen[spellID] = true
            local overlayed = SafeCall(C_SpellActivationOverlay.IsSpellOverlayed, spellID)
            if overlayed == true then return true end
        end
    end
    return false
end

local function HasCooldownViewerSelfAura(currentSpellID, baseSpellID, resourceSpellID)
    if cooldownViewerLinksDirty and not InRestrictedCombat() then
        RebuildCooldownViewerLinks()
    end

    local seen = {}
    for _, spellID in ipairs({ currentSpellID, resourceSpellID, baseSpellID }) do
        spellID = SafeNumber(spellID)
        if spellID and spellID > 0 and not seen[spellID] then
            seen[spellID] = true
            if cooldownViewerSelfAuraCooldowns[spellID] == true then return true end
            local base = BaseSpellID(spellID)
            if base and cooldownViewerSelfAuraCooldowns[base] == true then return true end
        end
    end
    return false
end

local function RefreshButton(button)
    local currentSpellID, baseSpellID, resourceSpellID = GetButtonSpellIDs(button)
    if not currentSpellID and not baseSpellID and not resourceSpellID then
        HideManagedAuraOverlay(button)
        SetProcVisual(button, false)
        trackedButtons[button] = nil
        return
    end

    trackedButtons[button] = trackedButtons[button] or {}
    local state = trackedButtons[button]
    state.currentSpellID = currentSpellID
    state.baseSpellID = baseSpellID
    state.resourceSpellID = resourceSpellID

    SetProcVisual(button, IsProcActive(currentSpellID, baseSpellID, resourceSpellID))

    local activeDurationEligible = HasCooldownViewerSelfAura(currentSpellID, baseSpellID, resourceSpellID)
    state.activeDurationEligible = activeDurationEligible
    if activeDurationEligible then
        local includeSpellIDs, signature = BuildAuraCandidateMap(currentSpellID, baseSpellID, resourceSpellID)
        state.candidateSignature = signature
        EnsureManagedAuraOverlay(button, includeSpellIDs, signature)
    else
        state.candidateSignature = nil
        HideManagedAuraOverlay(button)
    end
end

local function DiscoverAndRefreshButtons()
    local viewer = _G[VIEWER_NAME]
    if not viewer or type(viewer.GetChildren) ~= "function" then return end

    local children = { viewer:GetChildren() }
    for _, child in ipairs(children) do
        if child and child.bearMinimumNativeSelection == true then RefreshButton(child) end
    end

    for button in pairs(trackedButtons) do
        local resource = button and button.resource or nil
        if type(resource) ~= "table" or resource.kind ~= "spell" then
            HideManagedAuraOverlay(button)
            SetProcVisual(button, false)
            trackedButtons[button] = nil
        end
    end
end

local function QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = false
        DiscoverAndRefreshButtons()
    end)
end

local function InstallNativeRefreshHook()
    if nativeRefreshHooked or type(hooksecurefunc) ~= "function" then return end
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) ~= "table" or type(native.Refresh) ~= "function" then return end
    nativeRefreshHooked = true
    hooksecurefunc(native, "Refresh", QueueRefresh)
end

function AbilityState:GetDiagnosticState()
    local tracked, managed, eligible, deferred, unavailable = 0, 0, 0, 0, 0
    for _, state in pairs(trackedButtons) do
        tracked = tracked + 1
        if state.managedAura then managed = managed + 1 end
        if state.activeDurationEligible then eligible = eligible + 1 end
        if state.managedAuraDeferred then deferred = deferred + 1 end
        if state.managedAuraUnavailable then unavailable = unavailable + 1 end
    end

    return {
        trackedSpellButtons = tracked,
        managedAuraSlots = managed,
        activeDurationEligible = eligible,
        managedAuraDeferred = deferred,
        managedAuraUnavailable = unavailable,
        combatSafeAuraPresentation = true,
        activeDurationRequiresCooldownViewerSelfAura = true,
        cooldownViewerSelfAuraMetadata = true,
        combatDeferredMetadataUsesCachedSelfAura = true,
        combatDeferredFilterPreservesManagedAura = true,
        directAuraTimingReads = false,
        broadAuraScanning = false,
        customCountdownTicker = false,
        cooldownViewerLinkedAuraMetadata = true,
        blizzardProcEvents = true,
        procTruthExactQuery = true,
        procEventMemory = false,
        procBaseSpellAggregation = false,
    }
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_REGEN_ENABLED",
    "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_USABLE",
    "UPDATE_BONUS_ACTIONBAR", "ACTIONBAR_PAGE_CHANGED",
    "COOLDOWN_VIEWER_DATA_LOADED", "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", "COOLDOWN_VIEWER_TABLE_HOTFIXED",
    "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
}) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW"
        or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        QueueRefresh()
        return
    end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and arg1 and arg1 ~= "player" then return end

    if event == "PLAYER_ENTERING_WORLD" then
        cooldownViewerLinksDirty = true
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "COOLDOWN_VIEWER_DATA_LOADED" or event == "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED"
        or event == "COOLDOWN_VIEWER_TABLE_HOTFIXED" then
        cooldownViewerLinksDirty = true
    elseif event == "PLAYER_REGEN_ENABLED" and cooldownViewerLinksDirty then
        RebuildCooldownViewerLinks()
    end

    InstallNativeRefreshHook()
    QueueRefresh()
end)

C_Timer.After(0.25, function()
    InstallNativeRefreshHook()
    cooldownViewerLinksDirty = true
    if not InRestrictedCombat() then RebuildCooldownViewerLinks() end
    QueueRefresh()
end)
