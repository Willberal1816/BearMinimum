-- BearMinimum low-coupling pet presentation owner.
--
-- Mirrors the accepted Target-of-Target / Focus-Target visual contract without
-- taking over Blizzard pet state. Blizzard continues to own native pet unit
-- assignment, visibility, clicks, menus and lifecycle. BearMinimum renders only
-- addon-owned health/power/name/current-health widgets as children of the native
-- pet frame and suppresses the native visual presentation by captured alpha.
-- No Blizzard pet StatusBar/FontString update method is hooked or mutated and no
-- CompactUnitFrame lifecycle function is driven.

BearMinimum = BearMinimum or {}

local Owner = {}
local active = false
local desiredActive = false
local pending = false
local hooksInstalled = false

local PARTY_HEALTH_ATLAS = "RaidFrame-Hp-Fill"
local PARTY_POWER_ATLAS = "_RaidFrame-Resource-Fill"
local CHILD_HEIGHT_RATIO = 0.5
local CHILD_POWER_HEIGHT = 3
local CHILD_STATUS_FONT_SCALE = 0.60
local CHILD_STATUS_Y_OFFSET = -2

local records = setmetatable({}, { __mode = "k" })
local nativeAlpha = setmetatable({}, { __mode = "k" })

local function IsCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

local function SafeValue(object, methodName)
    local method = object and object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object)
    if not ok or IsSecret(value) then return nil end
    return value
end

local function SafeBooleanFunction(functionObject, ...)
    if type(functionObject) ~= "function" then return nil end
    local ok, value = pcall(functionObject, ...)
    if not ok or IsSecret(value) or type(value) ~= "boolean" then return nil end
    return value
end

local function IsEditMode()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" then
        local ok, value = pcall(manager.IsEditModeActive, manager)
        if ok and not IsSecret(value) and value == true then return true end
    end
    return manager.editModeActive == true
end

local function UnitTokenExists(unit)
    if IsSecret(unit) or type(unit) ~= "string" or type(UnitExists) ~= "function" then return false end
    local ok, exists = pcall(UnitExists, unit)
    return ok and not IsSecret(exists) and exists == true
end

local function IsSameUnit(left, right)
    if IsSecret(left) or IsSecret(right) or type(left) ~= "string" or type(right) ~= "string" then return false end
    if left == right then return true end
    if type(UnitIsUnit) ~= "function" then return false end
    local ok, same = pcall(UnitIsUnit, left, right)
    return ok and not IsSecret(same) and same == true
end

local function FindCompactPlayerMember()
    local party = _G.CompactPartyFrame
    local members = party and party.memberUnitFrames
    if type(members) == "table" then
        for _, member in ipairs(members) do
            if member and IsSameUnit(member.unit, "player") then return member end
        end
    end
    return nil
end

local function GetMetrics(nativeFrame)
    local member = FindCompactPlayerMember()
    if not member or not nativeFrame then return nil end

    local width = SafeValue(member, "GetWidth")
    local height = SafeValue(member, "GetHeight")
    local referenceScale = SafeValue(member, "GetEffectiveScale")
    local nativeScale = SafeValue(nativeFrame, "GetEffectiveScale")
    if type(width) ~= "number" or width <= 0 or type(height) ~= "number" or height <= 0
        or type(referenceScale) ~= "number" or referenceScale <= 0
        or type(nativeScale) ~= "number" or nativeScale <= 0 then
        return nil
    end

    local conversion = referenceScale / nativeScale
    return {
        member = member,
        width = width * conversion,
        height = height * CHILD_HEIGHT_RATIO * conversion,
        powerHeight = CHILD_POWER_HEIGHT * conversion,
        referenceScale = referenceScale,
        nativeScale = nativeScale,
    }
end

local function CaptureAlpha(object)
    if not object then return false end
    if nativeAlpha[object] ~= nil then return true end
    local alpha = SafeValue(object, "GetAlpha")
    if type(alpha) ~= "number" then return false end
    nativeAlpha[object] = alpha
    return true
end

local function SuppressAlpha(object)
    if not object or type(object.SetAlpha) ~= "function" then return false end
    if not CaptureAlpha(object) then return false end
    local ok = pcall(object.SetAlpha, object, 0)
    return ok == true
end

local function RestoreNativeAlpha()
    local captured = nativeAlpha
    nativeAlpha = setmetatable({}, { __mode = "k" })
    local ok = true
    for object, alpha in pairs(captured) do
        if object and type(object.SetAlpha) == "function" then
            ok = pcall(object.SetAlpha, object, alpha) and ok
        end
    end
    return ok
end

local function CreateAtlasStatusBar(parent, atlas, level)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetFrameLevel(level)
    bar:EnableMouse(false)
    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetAtlas(atlas)
    fill:SetVertexColor(1, 1, 1, 1)
    bar:SetStatusBarTexture(fill)
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(bar)
    background:SetColorTexture(0, 0, 0, 1)
    return bar
end

local function ApplyStatusFont(destination, metrics)
    local source = metrics and metrics.member and metrics.member.statusText
    if not source or not destination or type(source.GetFont) ~= "function" or type(destination.SetFont) ~= "function" then
        return false
    end

    local ok, file, size, flags = pcall(source.GetFont, source)
    if not ok or IsSecret(file) or IsSecret(size) or IsSecret(flags)
        or type(file) ~= "string" or type(size) ~= "number" or size <= 0 then
        return false
    end

    local conversion = metrics.referenceScale / metrics.nativeScale
    local applied = pcall(destination.SetFont, destination, file,
        size * conversion * CHILD_STATUS_FONT_SCALE,
        type(flags) == "string" and flags or "")
    if not applied then return false end

    if type(source.GetShadowColor) == "function" and type(destination.SetShadowColor) == "function" then
        local shadowOK, r, g, b, a = pcall(source.GetShadowColor, source)
        if shadowOK and not IsSecret(r) and not IsSecret(g) and not IsSecret(b) and not IsSecret(a)
            and type(r) == "number" and type(g) == "number" and type(b) == "number" then
            pcall(destination.SetShadowColor, destination, r, g, b, type(a) == "number" and a or 1)
        end
    end
    if type(source.GetShadowOffset) == "function" and type(destination.SetShadowOffset) == "function" then
        local shadowOK, x, y = pcall(source.GetShadowOffset, source)
        if shadowOK and not IsSecret(x) and not IsSecret(y) and type(x) == "number" and type(y) == "number" then
            pcall(destination.SetShadowOffset, destination, x * conversion, y * conversion)
        end
    end
    return true
end

local function GetUseClassColors()
    local member = FindCompactPlayerMember()
    if not member then return false end
    local optionFunction = _G.CompactUnitFrame_GetOptionUseClassColors
    if type(optionFunction) == "function" then
        local ok, value = pcall(optionFunction, member)
        if ok and not IsSecret(value) and type(value) == "boolean" then return value end
    end
    local options = member.optionTable
    local value = type(options) == "table" and options.useClassColors or nil
    return value == true
end

local function ApplyHealthColor(unit, destination)
    if not destination then return false end

    local connected = SafeBooleanFunction(UnitIsConnected, unit)
    if connected == false then
        destination:SetStatusBarColor(0.5, 0.5, 0.5)
        return true
    end

    if GetUseClassColors() then
        local isPlayer = SafeBooleanFunction(UnitIsPlayer, unit)
        local treatAsPlayer = SafeBooleanFunction(UnitTreatAsPlayerForDisplay, unit)
        if isPlayer == true or treatAsPlayer == true then
            local okClass, _, englishClass = pcall(UnitClass, unit)
            if okClass and not IsSecret(englishClass) and type(englishClass) == "string" then
                local classColor = type(_G.RAID_CLASS_COLORS) == "table" and _G.RAID_CLASS_COLORS[englishClass] or nil
                if classColor and type(classColor.r) == "number" and type(classColor.g) == "number"
                    and type(classColor.b) == "number" then
                    destination:SetStatusBarColor(classColor.r, classColor.g, classColor.b)
                    return true
                end
            end
        end
    end

    if type(UnitSelectionColor) == "function" then
        local ok = pcall(function()
            destination:SetStatusBarColor(UnitSelectionColor(unit, true))
        end)
        if ok then return true end
    end

    destination:SetStatusBarColor(0, 1, 0)
    return true
end

local function ApplyPowerColor(unit, destination)
    if not destination then return false end
    if type(UnitPowerType) ~= "function" then
        destination:SetStatusBarColor(0, 0.5, 1)
        return true
    end

    local ok, powerType, powerToken, altR, altG, altB = pcall(UnitPowerType, unit)
    if ok and not IsSecret(powerType) and not IsSecret(powerToken)
        and not IsSecret(altR) and not IsSecret(altG) and not IsSecret(altB) then
        local colors = _G.PowerBarColor
        local info = type(colors) == "table" and (
            (type(powerToken) == "string" and colors[powerToken])
            or (type(powerType) == "number" and colors[powerType])
        ) or nil
        if info and type(info.r) == "number" and type(info.g) == "number" and type(info.b) == "number" then
            destination:SetStatusBarColor(info.r, info.g, info.b)
            return true
        end
        if type(altR) == "number" and type(altG) == "number" and type(altB) == "number" then
            destination:SetStatusBarColor(altR, altG, altB)
            return true
        end
    end

    destination:SetStatusBarColor(0, 0.5, 1)
    return true
end

local function SetDirectName(unit, fontString)
    if not fontString then return false end
    -- GetUnitName compares the realm inside Blizzard's NameUtil.
    -- Render the raw name without inspecting restricted name or realm values.
    local ok, name, realm = false, nil, nil
    if type(UnitName) == "function" then
        ok, name, realm = pcall(UnitName, unit)
    end
    if not ok then
        fontString:SetText("")
    elseif IsSecret(name) then
        fontString:SetText(name)
    elseif type(name) ~= "string" then
        fontString:SetText("")
    elseif not IsSecret(realm) and type(realm) == "string" and realm ~= "" then
        fontString:SetText(name .. "-" .. realm)
    else
        fontString:SetText(name)
    end
    fontString:SetTextColor(1, 1, 1, 1)
    return true
end

local function SetDirectHealthText(unit, fontString)
    if not fontString then return false end

    local connected = SafeBooleanFunction(UnitIsConnected, unit)
    if connected == false then
        fontString:SetText(_G.PLAYER_OFFLINE or "Offline")
        fontString:Show()
        return true
    end

    local unconscious = SafeBooleanFunction(UnitIsUnconscious, unit)
    if unconscious == true then
        fontString:SetText(_G.UNCONSCIOUS or "Unconscious")
        fontString:Show()
        return true
    end

    local dead = SafeBooleanFunction(UnitIsDeadOrGhost, unit)
    if dead == true then
        fontString:SetText(_G.DEAD or "Dead")
        fontString:Show()
        return true
    end

    if type(UnitHealth) ~= "function" then return false end
    local ok = pcall(function() fontString:SetText(UnitHealth(unit)) end)
    if ok then fontString:Show() end
    return ok == true
end

local function CreateRecord(nativeFrame)
    local record = records[nativeFrame]
    if record then return record end

    local nativeLevel = SafeValue(nativeFrame, "GetFrameLevel") or 1
    local body = CreateFrame("Frame", nil, nativeFrame)
    body:SetFrameLevel(nativeLevel + 30)
    body:EnableMouse(false)
    if type(body.SetIgnoreParentAlpha) == "function" then body:SetIgnoreParentAlpha(true) end
    body:Hide()

    local background = body:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(body)
    background:SetColorTexture(0, 0, 0, 1)

    local health = CreateAtlasStatusBar(body, PARTY_HEALTH_ATLAS, body:GetFrameLevel() + 1)
    local power = CreateAtlasStatusBar(body, PARTY_POWER_ATLAS, body:GetFrameLevel() + 2)

    local overlay = CreateFrame("Frame", nil, body)
    overlay:SetAllPoints(body)
    overlay:SetFrameLevel(body:GetFrameLevel() + 10)
    overlay:EnableMouse(false)

    local name = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetWordWrap(false)
    name:SetTextColor(1, 1, 1, 1)

    local status = overlay:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    status:SetWordWrap(false)

    record = {
        native = nativeFrame,
        body = body,
        health = health,
        power = power,
        name = name,
        status = status,
        configured = false,
    }
    records[nativeFrame] = record
    return record
end

local function PositionRecord(record, metrics)
    record.body:ClearAllPoints()
    record.body:SetPoint("TOP", record.native, "TOP", 0, 0)
    record.body:SetSize(metrics.width, metrics.height)

    record.health:ClearAllPoints()
    record.health:SetPoint("TOPLEFT", record.body, "TOPLEFT", 1, -1)
    record.health:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1 + metrics.powerHeight)

    record.power:ClearAllPoints()
    record.power:SetPoint("TOPLEFT", record.health, "BOTTOMLEFT", 0, 0)
    record.power:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1)
    record.power:SetShown(metrics.powerHeight > 0)

    record.name:ClearAllPoints()
    record.name:SetPoint("TOPLEFT", record.body, "TOPLEFT", 3, -2)
    record.name:SetPoint("TOPRIGHT", record.body, "TOPRIGHT", -3, -2)
    record.name:SetJustifyH("LEFT")

    record.status:ClearAllPoints()
    if not ApplyStatusFont(record.status, metrics) then return false end
    local statusY = metrics.height / 3 - 1 + CHILD_STATUS_Y_OFFSET
    record.status:SetPoint("BOTTOMLEFT", record.body, "BOTTOMLEFT", 3, statusY)
    record.status:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -3, statusY)
    record.status:SetJustifyH("CENTER")
    return true
end

local function GetRecordUnit(record)
    local nativeUnit = record and record.native and record.native.unit
    if type(nativeUnit) == "string" and not IsSecret(nativeUnit) then return nativeUnit end
    if record and record.fallbackPetFrame then return "pet" end
    return nil
end

local function UpdateRecord(record)
    if not record then return false end
    local unit = GetRecordUnit(record)
    if not UnitTokenExists(unit) then
        record.body:Hide()
        return true
    end

    local ok = true
    if type(UnitHealthMax) == "function" and type(UnitHealth) == "function" then
        ok = pcall(function()
            record.health:SetMinMaxValues(0, UnitHealthMax(unit))
            record.health:SetValue(UnitHealth(unit))
        end) and ok
    else
        ok = false
    end
    ok = ApplyHealthColor(unit, record.health) and ok

    if type(UnitPowerMax) == "function" and type(UnitPower) == "function" then
        ok = pcall(function()
            record.power:SetMinMaxValues(0, UnitPowerMax(unit))
            record.power:SetValue(UnitPower(unit))
        end) and ok
    else
        ok = false
    end
    ok = ApplyPowerColor(unit, record.power) and ok
    ok = SetDirectName(unit, record.name) and ok
    ok = SetDirectHealthText(unit, record.status) and ok

    if ok then record.body:Show() end
    return ok
end

local function ApplyNativePet(nativeFrame, fallbackPetFrame)
    if not nativeFrame then return true end
    local record = CreateRecord(nativeFrame)
    if not record then return false end
    record.fallbackPetFrame = fallbackPetFrame == true

    if IsCombat() then
        if record.configured then return UpdateRecord(record) end
        pending = true
        return false
    end

    local unit = GetRecordUnit(record)
    if not UnitTokenExists(unit) then
        record.body:Hide()
        return true
    end

    local metrics = GetMetrics(nativeFrame)
    if not metrics then return false end

    local ok = PositionRecord(record, metrics)
    if ok then ok = UpdateRecord(record) and ok end
    if ok then ok = SuppressAlpha(nativeFrame) and ok end
    if ok then
        record.body:Show()
        record.configured = true
    end
    if not ok then pending = true end
    return ok
end

local function CollectCompactPets()
    local result = {}
    local selfPetFound = false
    local party = _G.CompactPartyFrame
    local pets = party and party.petUnitFrames
    if type(pets) == "table" then
        for _, frame in ipairs(pets) do
            local unit = frame and frame.unit
            if frame and type(unit) == "string" and not IsSecret(unit) and UnitTokenExists(unit) then
                result[#result + 1] = frame
                if IsSameUnit(unit, "pet") then selfPetFound = true end
            end
        end
    end
    return result, selfPetFound
end

local function RestorePresentation()
    if IsCombat() then pending = true return false end
    local ok = RestoreNativeAlpha()
    for _, record in pairs(records) do
        if record.body then record.body:Hide() end
        record.configured = false
    end
    pending = false
    return ok
end

local function ApplyAll()
    if not active then return true end
    if IsEditMode() then return RestorePresentation() end

    local ok = true
    local compactPets, selfPetFound = CollectCompactPets()
    for _, frame in ipairs(compactPets) do
        ok = ApplyNativePet(frame, false) and ok
    end

    -- Fallback for configurations where Blizzard exposes the player's normal
    -- PetFrame but the Compact Party pet list does not contain the player pet.
    local petFrame = _G.PetFrame
    if not selfPetFound and petFrame and UnitTokenExists("pet") then
        ok = ApplyNativePet(petFrame, true) and ok
    end

    pending = not ok
    return ok
end

local function RefreshMatching(unit)
    if not active then return true end
    local ok = true
    for _, record in pairs(records) do
        local recordUnit = GetRecordUnit(record)
        if record.configured and (unit == nil or IsSameUnit(recordUnit, unit)) then
            ok = UpdateRecord(record) and ok
        end
    end
    return ok
end

local function SetDesired(enabled)
    desiredActive = enabled == true
    if IsCombat() then
        pending = true
        return false
    end

    active = desiredActive
    if not active then return RestorePresentation() end
    return ApplyAll()
end

local function InstallCompactHooks()
    if hooksInstalled or type(hooksecurefunc) ~= "function" then return true end
    local party = _G.CompactPartyFrame
    if not party then return false end

    local function afterRefresh()
        if active then ApplyAll() end
    end
    if type(party.UpdateVisibility) == "function" then hooksecurefunc(party, "UpdateVisibility", afterRefresh) end
    if type(party.UpdateLayout) == "function" then hooksecurefunc(party, "UpdateLayout", afterRefresh) end
    if type(party.RefreshMembers) == "function" then hooksecurefunc(party, "RefreshMembers", afterRefresh) end
    hooksInstalled = true
    return true
end

local partyOwner = BearMinimum.MinimalistcPartyOwner
if partyOwner and type(hooksecurefunc) == "function" then
    if type(partyOwner.SetEnabled) == "function" then
        hooksecurefunc(partyOwner, "SetEnabled", function(_, enabled)
            InstallCompactHooks()
            SetDesired(enabled)
        end)
    end
    if type(partyOwner.Refresh) == "function" then
        hooksecurefunc(partyOwner, "Refresh", function()
            if active then ApplyAll() end
        end)
    end
    if type(partyOwner.OnCombatEnded) == "function" then
        hooksecurefunc(partyOwner, "OnCombatEnded", function()
            if pending then SetDesired(desiredActive) end
        end)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
eventFrame:RegisterEvent("UNIT_PET")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
for _, event in ipairs({
    "UNIT_HEALTH",
    "UNIT_HEALTH_FREQUENT",
    "UNIT_MAXHEALTH",
    "UNIT_POWER_UPDATE",
    "UNIT_POWER_FREQUENT",
    "UNIT_MAXPOWER",
    "UNIT_DISPLAYPOWER",
    "UNIT_NAME_UPDATE",
    "UNIT_CONNECTION",
    "UNIT_FACTION",
    "UNIT_FLAGS",
}) do
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_REGEN_ENABLED" then
        if pending then SetDesired(desiredActive) end
        return
    end
    if not active then return end

    if event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" or event == "UNIT_PET" then
        ApplyAll()
        return
    end
    RefreshMatching(unit)
end)

InstallCompactHooks()

function Owner:SetEnabled(enabled)
    return SetDesired(enabled)
end

function Owner:Refresh()
    if not active then return true end
    return ApplyAll()
end

function Owner:OnCombatEnded()
    if pending then return SetDesired(desiredActive) end
    return true
end

function Owner:Restore()
    desiredActive = false
    active = false
    return RestorePresentation()
end

BearMinimum.MinimalistcPetPresentationOwner = Owner
