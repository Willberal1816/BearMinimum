-- focus-priority interrupt alert.
-- Watches focus exclusively when one exists; otherwise watches target.
-- Presentation is addon-owned. Enemy cast interruptibility may be secret in 12.1,
-- so the visual gate passes Blizzard's boolean directly into SetAlphaFromBoolean.
-- Audio is driven only by explicit UNIT_SPELLCAST_INTERRUPTIBLE state.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Alert = Runtime.FocusInterruptAlert or {}
Runtime.FocusInterruptAlert = Alert

local FEATURE_KEY = "focusInterruptAlert"
local DEFAULT_X = 0
local DEFAULT_Y = 155
local WIDTH = 360
local HEIGHT = 72
local AUDIO_TEXT = "Interrupt Now"

local INTERRUPTS = {
    DEATHKNIGHT = {
        { id = 47528 }, -- Mind Freeze
    },
    DEMONHUNTER = {
        { id = 183752 }, -- Disrupt
    },
    DRUID = {
        { id = 106839 }, -- Skull Bash
        { id = 78675 },  -- Solar Beam
    },
    EVOKER = {
        { id = 351338 }, -- Quell
    },
    HUNTER = {
        { id = 147362 }, -- Counter Shot
        { id = 187707 }, -- Muzzle
    },
    MAGE = {
        { id = 2139 }, -- Counterspell
    },
    MONK = {
        { id = 116705 }, -- Spear Hand Strike
    },
    PALADIN = {
        { id = 96231 }, -- Rebuke
    },
    PRIEST = {
        { id = 15487 }, -- Silence
    },
    ROGUE = {
        { id = 1766 }, -- Kick
    },
    SHAMAN = {
        { id = 57994 }, -- Wind Shear
    },
    WARLOCK = {
        { id = 132409 },             -- Spell Lock (Grimoire of Sacrifice)
        { id = 19647, pet = true },  -- Spell Lock (Felhunter)
    },
    WARRIOR = {
        { id = 6552 }, -- Pummel
    },
}

local eventFrame
local banner
local gate
local mover
local editModeHooksInstalled = false
local interruptSpellID
local watchedUnit
local castActive = false
local castInterruptible
local castGeneration = 0
local audioPlayedGeneration = 0
local lastReady = false

local SafeCall = BM_SafeCall

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

local function HasValue(value)
    if IsSecret(value) then return true end
    return value ~= nil
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.features = root.features or {}
    root.features[FEATURE_KEY] = root.features[FEATURE_KEY] or {}
    local db = root.features[FEATURE_KEY]
    if db.audioEnabled == nil then db.audioEnabled = true end
    db.anchor = db.anchor or {
        point = "CENTER",
        relativePoint = "CENTER",
        x = DEFAULT_X,
        y = DEFAULT_Y,
    }
    return db
end

local function FeatureEnabled()
    return not BM_IsFeatureEnabled or BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" and SafeCall(manager.IsEditModeActive, manager) == true then
        return true
    end
    if manager.editModeActive == true then return true end
    return type(manager.IsShown) == "function" and SafeCall(manager.IsShown, manager) == true
end

local function ApplyMoverPosition()
    if not mover then return end
    local db = GetDB()
    local anchor = db and db.anchor
    if not anchor then return end
    mover:ClearAllPoints()
    mover:SetPoint(
        anchor.point or "CENTER",
        UIParent,
        anchor.relativePoint or anchor.point or "CENTER",
        tonumber(anchor.x) or DEFAULT_X,
        tonumber(anchor.y) or DEFAULT_Y
    )
end

local function SaveMoverPosition()
    if not mover then return end
    local db = GetDB()
    if not db then return end
    local point, _, relativePoint, x, y = mover:GetPoint(1)
    db.anchor.point = point or "CENTER"
    db.anchor.relativePoint = relativePoint or point or "CENTER"
    db.anchor.x = tonumber(x) or DEFAULT_X
    db.anchor.y = tonumber(y) or DEFAULT_Y
end

local function EnsureMover()
    if mover then return mover end
    if type(CreateFrame) ~= "function" then return nil end

    mover = CreateFrame("Frame", "BearMinimumFocusInterruptAlertMover", UIParent, "BackdropTemplate")
    mover:SetSize(WIDTH, HEIGHT)
    mover:SetFrameStrata("DIALOG")
    mover:SetClampedToScreen(true)
    mover:SetMovable(true)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 2,
    })
    mover:SetBackdropColor(0.02, 0.02, 0.02, 0.72)
    mover:SetBackdropBorderColor(1.0, 0.82, 0.0, 1.0)

    mover.label = mover:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    mover.label:SetPoint("CENTER")
    mover.label:SetText("Interrupt Alert")
    mover.label:SetTextColor(1.0, 0.82, 0.0)

    mover:SetScript("OnDragStart", function(self)
        if IsEditModeOpen() then self:StartMoving() end
    end)
    mover:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveMoverPosition()
    end)
    mover:Hide()
    ApplyMoverPosition()
    return mover
end

local function EnsureBanner()
    if banner then return banner end
    local anchor = EnsureMover()
    if not anchor or type(CreateFrame) ~= "function" then return nil end

    banner = CreateFrame("Frame", "BearMinimumFocusInterruptAlertBanner", UIParent, "BackdropTemplate")
    banner:SetSize(WIDTH, HEIGHT)
    banner:SetFrameStrata("HIGH")
    banner:SetPoint("CENTER", anchor, "CENTER")
    banner:EnableMouse(false)
    banner:Hide()

    gate = CreateFrame("Frame", nil, banner, "BackdropTemplate")
    gate:SetAllPoints()
    gate:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 3,
    })
    gate:SetBackdropColor(0.16, 0.01, 0.01, 0.93)
    gate:SetBackdropBorderColor(1.0, 0.13, 0.05, 1.0)

    gate.flash = gate:CreateTexture(nil, "BACKGROUND")
    gate.flash:SetAllPoints()
    gate.flash:SetColorTexture(1.0, 0.05, 0.02, 0.36)

    gate.text = gate:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    gate.text:SetPoint("CENTER", gate, "CENTER", 0, 4)
    gate.text:SetText("INTERRUPT")
    gate.text:SetTextColor(1.0, 0.95, 0.72)

    gate.source = gate:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    gate.source:SetPoint("TOP", gate.text, "BOTTOM", 0, -2)
    gate.source:SetTextColor(1.0, 0.62, 0.35)

    gate.pulse = gate.flash:CreateAnimationGroup()
    local brighten = gate.pulse:CreateAnimation("Alpha")
    brighten:SetOrder(1)
    brighten:SetDuration(0.34)
    brighten:SetFromAlpha(0.16)
    brighten:SetToAlpha(0.72)
    brighten:SetSmoothing("IN_OUT")
    local dim = gate.pulse:CreateAnimation("Alpha")
    dim:SetOrder(2)
    dim:SetDuration(0.34)
    dim:SetFromAlpha(0.72)
    dim:SetToAlpha(0.16)
    dim:SetSmoothing("IN_OUT")
    gate.pulse:SetLooping("REPEAT")

    return banner
end

local function UpdateEditModePreview()
    local handle = EnsureMover()
    if not handle then return end
    if IsEditModeOpen() and FeatureEnabled() then
        ApplyMoverPosition()
        handle:Show()
    else
        handle:Hide()
    end
end

local function InstallEditModeHooks()
    if editModeHooksInstalled then return end
    local manager = _G.EditModeManagerFrame
    if not manager or type(manager.HookScript) ~= "function" then return end
    editModeHooksInstalled = true
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("EditMode.Enter", UpdateEditModePreview, Engine or {})
        EventRegistry:RegisterCallback("EditMode.Exit",  UpdateEditModePreview, Engine or {})
    end
    UpdateEditModePreview()
end

local function SpellKnown(entry)
    if not entry or not C_SpellBook or not Enum or not Enum.SpellBookSpellBank then return false end
    local bank = entry.pet and Enum.SpellBookSpellBank.Pet or Enum.SpellBookSpellBank.Player
    if type(C_SpellBook.IsSpellKnownOrInSpellBook) == "function" then
        return SafeCall(C_SpellBook.IsSpellKnownOrInSpellBook, entry.id, bank, true) == true
    end
    if type(C_SpellBook.IsSpellKnown) == "function" then
        return SafeCall(C_SpellBook.IsSpellKnown, entry.id, bank) == true
    end
    return false
end

local function ResolveInterruptSpell()
    interruptSpellID = nil
    local _, class = UnitClass("player")
    local list = class and INTERRUPTS[class]
    if not list then return nil end
    for _, entry in ipairs(list) do
        if SpellKnown(entry) then
            interruptSpellID = entry.id
            return interruptSpellID
        end
    end
    return nil
end

local function InterruptReady()
    local spellID = interruptSpellID or ResolveInterruptSpell()
    if not spellID or not C_Spell or type(C_Spell.GetSpellCooldown) ~= "function" then return false end
    local info = SafeCall(C_Spell.GetSpellCooldown, spellID)
    if type(info) ~= "table" then return false end
    if info.isEnabled == false then return false end
    return info.isActive ~= true
end

local function UnitIsHostile(unit)
    if not unit or type(UnitExists) ~= "function" or UnitExists(unit) ~= true then return false end
    if type(UnitCanAttack) ~= "function" then return true end
    return SafeCall(UnitCanAttack, "player", unit) == true
end

local function GetWatchedUnit()
    if type(UnitExists) == "function" and UnitExists("focus") == true then
        return "focus"
    end
    return "target"
end

local function ReadCurrentCast(unit)
    if not unit then return false, nil end

    if type(UnitCastingInfo) == "function" then
        local name, _, _, _, _, _, _, notInterruptible = UnitCastingInfo(unit)
        if HasValue(name) then return true, notInterruptible end
    end

    if type(UnitChannelInfo) == "function" then
        local name, _, _, _, _, _, notInterruptible = UnitChannelInfo(unit)
        if HasValue(name) then return true, notInterruptible end
    end

    return false, nil
end

local function SelectVoiceID()
    local configured = type(GetCVar) == "function"
        and tonumber(SafeCall(GetCVar, "accessibilityScreenNarrationVoice")) or nil
    local voices = C_VoiceChat and type(C_VoiceChat.GetTtsVoices) == "function"
        and SafeCall(C_VoiceChat.GetTtsVoices) or nil
    if type(voices) ~= "table" or #voices == 0 then return nil end

    if configured then
        for _, voice in ipairs(voices) do
            if tonumber(voice.voiceID) == configured then return configured end
        end
    end
    return tonumber(voices[1] and voices[1].voiceID)
end

local function SpeakInterruptNow()
    local db = GetDB()
    if not db or db.audioEnabled ~= true then return end
    if not C_VoiceChat or type(C_VoiceChat.SpeakText) ~= "function" then return end

    local voiceID = SelectVoiceID()
    if not voiceID then return end

    local rate = C_TTSSettings and type(C_TTSSettings.GetSpeechRate) == "function"
        and tonumber(SafeCall(C_TTSSettings.GetSpeechRate)) or 0
    local volume = C_TTSSettings and type(C_TTSSettings.GetSpeechVolume) == "function"
        and tonumber(SafeCall(C_TTSSettings.GetSpeechVolume)) or 100

    pcall(C_VoiceChat.SpeakText, voiceID, AUDIO_TEXT, rate or 0, volume or 100, false)
end

local function MaybePlayAudio()
    if castActive ~= true or castInterruptible ~= true then return end
    if lastReady ~= true then return end
    if audioPlayedGeneration == castGeneration then return end
    audioPlayedGeneration = castGeneration
    SpeakInterruptNow()
end

local function SetVisualGate(notInterruptible)
    local frame = EnsureBanner()
    if not frame or not gate then return end

    local ready = lastReady == true
    local shouldPresent = FeatureEnabled()
        and castActive == true
        and ready
        and UnitIsHostile(watchedUnit)

    if not shouldPresent then
        if gate.pulse and gate.pulse:IsPlaying() then gate.pulse:Stop() end
        frame:Hide()
        return
    end

    gate.source:SetText(watchedUnit == "focus" and "FOCUS" or "TARGET")
    frame:Show()
    if gate.pulse and not gate.pulse:IsPlaying() then gate.pulse:Play() end

    local ok = pcall(gate.SetAlphaFromBoolean, gate, notInterruptible, 0, 1)
    if not ok then
        -- Fail closed if Blizzard does not provide a usable interruptibility value.
        gate:SetAlpha(0)
    end
end

local function RefreshCastFromUnit(resetGeneration)
    watchedUnit = GetWatchedUnit()
    if not UnitIsHostile(watchedUnit) then
        castActive = false
        castInterruptible = nil
        SetVisualGate(false)
        return
    end

    local active, notInterruptible = ReadCurrentCast(watchedUnit)
    if active ~= castActive or resetGeneration then
        castGeneration = castGeneration + 1
        audioPlayedGeneration = 0
    end
    castActive = active

    if not active then
        castInterruptible = nil
        SetVisualGate(false)
        return
    end

    if not IsSecret(notInterruptible) and type(notInterruptible) == "boolean" then
        castInterruptible = notInterruptible == false
    else
        castInterruptible = nil
    end

    SetVisualGate(notInterruptible)
    MaybePlayAudio()
end

local function RefreshReadyState()
    local wasReady = lastReady
    lastReady = InterruptReady()
    RefreshCastFromUnit(false)
    if wasReady ~= true and lastReady == true then MaybePlayAudio() end
end

local function CastEventIsWatched(unit)
    return unit and unit == GetWatchedUnit()
end

local function OnCastStart(unit)
    if not CastEventIsWatched(unit) then return end
    watchedUnit = unit
    castGeneration = castGeneration + 1
    audioPlayedGeneration = 0
    castActive = true
    castInterruptible = nil
    lastReady = InterruptReady()
    RefreshCastFromUnit(false)
end

local function OnCastStop(unit)
    if not CastEventIsWatched(unit) then return end
    castActive = false
    castInterruptible = nil
    SetVisualGate(false)
end

local function OnInterruptible(unit, interruptible)
    if not CastEventIsWatched(unit) then return end
    watchedUnit = unit
    castActive = true
    castInterruptible = interruptible == true
    lastReady = InterruptReady()

    if gate and castInterruptible ~= nil then
        if castInterruptible and lastReady then
            local frame = EnsureBanner()
            if frame then
                gate.source:SetText(watchedUnit == "focus" and "FOCUS" or "TARGET")
                frame:Show()
                gate:SetAlpha(1)
                if gate.pulse and not gate.pulse:IsPlaying() then gate.pulse:Play() end
            end
        else
            SetVisualGate(true)
        end
    else
        RefreshCastFromUnit(false)
    end

    MaybePlayAudio()
end

local function RefreshWatch(resetGeneration)
    watchedUnit = GetWatchedUnit()
    castActive = false
    castInterruptible = nil
    lastReady = InterruptReady()
    RefreshCastFromUnit(resetGeneration ~= false)
end

local function RegisterEvents()
    if not eventFrame then
        eventFrame = CreateFrame("Frame")
        eventFrame:SetScript("OnEvent", function(_, event, ...)
            if event == "PLAYER_FOCUS_CHANGED" or event == "PLAYER_TARGET_CHANGED"
                or event == "PLAYER_ENTERING_WORLD" then
                ResolveInterruptSpell()
                RefreshWatch(true)
                UpdateEditModePreview()
                return
            end

            if event == "PLAYER_SPECIALIZATION_CHANGED" or event == "PLAYER_TALENT_UPDATE"
                or event == "SPELLS_CHANGED" or event == "UNIT_PET" then
                ResolveInterruptSpell()
                RefreshReadyState()
                return
            end

            if event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_CHARGES"
                or event == "ACTIONBAR_UPDATE_COOLDOWN" then
                RefreshReadyState()
                return
            end

            local unit = ...
            if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START"
                or event == "UNIT_SPELLCAST_EMPOWER_START" then
                OnCastStart(unit)
            elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP"
                or event == "UNIT_SPELLCAST_EMPOWER_STOP" or event == "UNIT_SPELLCAST_FAILED"
                or event == "UNIT_SPELLCAST_INTERRUPTED" then
                OnCastStop(unit)
            elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
                OnInterruptible(unit, true)
            elseif event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
                OnInterruptible(unit, false)
            elseif event == "ADDON_LOADED" then
                local addonName = ...
                if addonName == "Blizzard_EditMode" then
                    InstallEditModeHooks()
                    UpdateEditModePreview()
                end
            end
        end)
    end

    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
    eventFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
    eventFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("UNIT_PET")
    eventFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("SPELL_UPDATE_CHARGES")
    eventFrame:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("ADDON_LOADED")

    for _, event in ipairs({
        "UNIT_SPELLCAST_START",
        "UNIT_SPELLCAST_CHANNEL_START",
        "UNIT_SPELLCAST_EMPOWER_START",
        "UNIT_SPELLCAST_STOP",
        "UNIT_SPELLCAST_CHANNEL_STOP",
        "UNIT_SPELLCAST_EMPOWER_STOP",
        "UNIT_SPELLCAST_FAILED",
        "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_INTERRUPTIBLE",
        "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    }) do
        eventFrame:RegisterUnitEvent(event, "focus", "target")
    end
end

function Alert:Enable()
    EnsureMover()
    EnsureBanner()
    InstallEditModeHooks()
    RegisterEvents()
    ResolveInterruptSpell()
    RefreshWatch(true)
    UpdateEditModePreview()
end

function Alert:Disable()
    if eventFrame then eventFrame:UnregisterAllEvents() end
    castActive = false
    castInterruptible = nil
    if banner then banner:Hide() end
    if mover then mover:Hide() end
end

function Alert:BuildOptions(parent, anchor, createCheck)
    local db = GetDB()
    if not db or type(createCheck) ~= "function" then return 0 end

    local audio = createCheck(parent, "Speak \"Interrupt Now\"")
    audio:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 26, -10)
    audio:SetChecked(db.audioEnabled == true)
    audio:SetScript("OnClick", function(self)
        local current = GetDB()
        if current then current.audioEnabled = self:GetChecked() == true end
    end)

    local note = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", audio, "BOTTOMLEFT", 26, -2)
    note:SetPoint("RIGHT", parent, "RIGHT", -6, 0)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText("Focus has priority. With no focus, the current target is watched. Move the banner in Edit Mode.")

    return 46
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Focus Interrupt Alert",
        category = "Combat",
        displayOrder = 40,
        description = "Flashes when the watched enemy is casting an interruptible spell and your interrupt is ready.",
        defaultEnabled = true,
        enable = function() Alert:Enable() end,
        disable = function() Alert:Disable() end,
        buildOptions = function(parent, anchor, createCheck)
            return Alert:BuildOptions(parent, anchor, createCheck)
        end,
    })
end
