-- BearMinimum low-coupling Target/Focus presentation owner.
-- Blizzard's TargetFrame, FocusFrame and target-of-target children remain the
-- unit/state/visibility/click/menu owners. BearMinimum owns only separate visual
-- widgets. Health/power/name state flows one way from unit APIs into addon-owned
-- StatusBars/FontStrings; no Blizzard StatusBar/FontString update method is
-- hooked or mirrored and no CompactUnitFrame lifecycle function is driven.
-- Native Target/Focus and child visuals are suppressed only at parent-alpha
-- boundaries; addon-owned presentation ignores parent alpha while Blizzard keeps
-- native visibility/click/menu ownership.

BearMinimum = BearMinimum or {}

local Owner = {}
local active = false
local pending = false
local applying = false

local PARTY_HEALTH_ATLAS = "RaidFrame-Hp-Fill"
local PARTY_POWER_ATLAS = "_RaidFrame-Resource-Fill"
local CHILD_GAP = 24
local CHILD_HEIGHT_RATIO = 0.5
local CHILD_POWER_HEIGHT = 3

local MAIN = {
    target = { unit = "target", parentName = "TargetFrame" },
    focus = { unit = "focus", parentName = "FocusFrame" },
}

local CHILDREN = {
    targettarget = { unit = "targettarget", parentName = "TargetFrame", globalName = "TargetFrameToT", mainUnit = "target" },
    focustarget = { unit = "focustarget", parentName = "FocusFrame", globalName = "FocusFrameToT", mainUnit = "focus" },
}

local mainRecords = {}
local childRecords = {}
local nativeAlpha = setmetatable({}, { __mode = "k" })
local nativeAuraAlpha = setmetatable({}, { __mode = "k" })
local unitWatchers = {}

local function IsCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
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

local function SafeValue(object, methodName)
    local method = object and object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object)
    if not ok or IsSecret(value) then return nil end
    return value
end

local function SafeObjectType(object, expected)
    return object ~= nil and SafeValue(object, "GetObjectType") == expected
end

local function SafeBooleanFunction(functionObject, ...)
    if type(functionObject) ~= "function" then return nil end
    local ok, value = pcall(functionObject, ...)
    if not ok or IsSecret(value) or type(value) ~= "boolean" then return nil end
    return value
end

local function CaptureAlpha(object)
    if not object then return false end
    if nativeAlpha[object] ~= nil then return true end
    local alpha = SafeValue(object, "GetAlpha")
    if type(alpha) ~= "number" then return false end
    nativeAlpha[object] = alpha
    return true
end

local function EnsurePingable(frame)
    if not frame or InCombatLockdown() or not PingableType_UnitFrameMixin then return end
    if type(frame.SetAttribute) == "function" then
        pcall(frame.SetAttribute, frame, "ping-receiver", true)
    end
    frame.IsPingable = true
    if type(frame.UpdatePingAttributes) ~= "function" then
        Mixin(frame, PingableType_UnitFrameMixin)
    end
    if type(frame.UpdatePingAttributes) == "function" then
        pcall(frame.UpdatePingAttributes, frame)
    end
end

local function SuppressAlpha(object)
    if not object or type(object.SetAlpha) ~= "function" then return object == nil end
    if not CaptureAlpha(object) then return false end
    if object == _G.TargetFrame or object == _G.FocusFrame or object == _G.TargetFrameToT or object == _G.FocusFrameToT then
        if (object == _G.TargetFrameToT or object == _G.FocusFrameToT) and type(object.SetIgnoreParentAlpha) == "function" then
            object:SetIgnoreParentAlpha(true)
        end
        object:SetAlpha(0.01)
        EnsurePingable(object)
    else
        object:SetAlpha(0)
    end
    return true
end

local function RestoreAllAlpha()
    local states = nativeAlpha
    nativeAlpha = setmetatable({}, { __mode = "k" })
    for object, alpha in pairs(states) do
        if object and type(object.SetAlpha) == "function" then pcall(object.SetAlpha, object, alpha) end
    end
end

local function GetPartyReference()
    local party = _G.CompactPartyFrame
    local members = party and party.memberUnitFrames
    local member = type(members) == "table" and members[1] or nil
    if not member or not SafeObjectType(member.healthBar, "StatusBar")
        or not SafeObjectType(member.powerBar, "StatusBar")
        or not SafeObjectType(member.name, "FontString") then
        return nil
    end
    return member
end

local function GetPartyMetrics(parent)
    local member = GetPartyReference()
    if not member or not parent then return nil end

    local width = SafeValue(member, "GetWidth")
    local height = SafeValue(member, "GetHeight")
    local referenceScale = SafeValue(member, "GetEffectiveScale")
    local parentScale = SafeValue(parent, "GetEffectiveScale")
    if type(width) ~= "number" or width <= 0 or type(height) ~= "number" or height <= 0
        or type(referenceScale) ~= "number" or referenceScale <= 0
        or type(parentScale) ~= "number" or parentScale <= 0 then
        return nil
    end

    local powerShown = SafeValue(member.powerBar, "IsShown")
    local powerHeight = powerShown == false and 0 or 8
    local auraSize = type(member.GetAuraSize) == "function" and SafeValue(member, "GetAuraSize") or nil
    if type(auraSize) ~= "number" or auraSize <= 0 then auraSize = 11 end

    local organizationType = type(member.GetAuraOrganizationType) == "function"
        and SafeValue(member, "GetAuraOrganizationType") or nil
    if organizationType == nil then
        local manager = _G.EditModeManagerFrame
        local method = manager and manager.GetRaidFrameAuraOrganizationType
        if type(method) == "function" and member.groupType ~= nil then
            local ok, value = pcall(method, manager, member.groupType)
            if ok and not IsSecret(value) then organizationType = value end
        end
    end

    local conversion = referenceScale / parentScale
    return {
        member = member,
        width = width * conversion,
        height = height * conversion,
        powerHeight = powerHeight * conversion,
        auraSize = auraSize * conversion,
        gap = CHILD_GAP * conversion,
        referenceScale = referenceScale,
        parentScale = parentScale,
        organizationType = organizationType,
    }
end

local function ApplyPartyStatusFont(destination, metrics)
    local source = metrics and metrics.member and metrics.member.statusText
    if not source or not destination or type(source.GetFont) ~= "function" or type(destination.SetFont) ~= "function" then
        return true
    end

    local ok, file, size, flags = pcall(source.GetFont, source)
    if not ok or IsSecret(file) or IsSecret(size) or IsSecret(flags)
        or type(file) ~= "string" or type(size) ~= "number" or size <= 0 then
        return true
    end

    local scale = metrics.referenceScale / metrics.parentScale
    local applied = pcall(destination.SetFont, destination, file, size * scale, type(flags) == "string" and flags or "")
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
            pcall(destination.SetShadowOffset, destination, x * scale, y * scale)
        end
    end
    return true
end

local function GetMainObjects(config)
    local parent = _G[config.parentName]
    local content = parent and parent.TargetFrameContent
    local main = content and content.TargetFrameContentMain
    local contextual = content and content.TargetFrameContentContextual
    local healthContainer = main and main.HealthBarsContainer
    if not parent or not main or not contextual or not healthContainer then return nil end
    return {
        parent = parent,
        main = main,
        contextual = contextual,
        frameContainer = parent.TargetFrameContainer,
    }
end

local function GetChildObjects(config)
    local parent = _G[config.parentName]
    local frame = parent and (parent.totFrame or _G[config.globalName]) or _G[config.globalName]
    if not frame or not SafeObjectType(frame, "Button") then return nil end
    return { parent = parent, frame = frame }
end

local function GetUseClassColors()
    local member = GetPartyReference()
    if member then
        local optionFunction = _G.CompactUnitFrame_GetOptionUseClassColors
        if type(optionFunction) == "function" then
            local ok, value = pcall(optionFunction, member)
            if ok and not IsSecret(value) and type(value) == "boolean" and value then return true end
        end
        local options = member.optionTable
        if type(options) == "table" and options.useClassColors == true then
            return true
        end
    end
    local getCVarBool = (_G.C_CVar and _G.C_CVar.GetCVarBool) or _G.GetCVarBool
    if type(getCVarBool) == "function" then
        local ok, cvarVal = pcall(getCVarBool, "raidFramesDisplayClassColor")
        if ok and not IsSecret(cvarVal) and cvarVal == true then return true end
    end
    return false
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

local function UpdateUnitData(unit, record, showStatus)
    if not record then return false end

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

    if showStatus and record.status then
        ok = SetDirectHealthText(unit, record.status) and ok
    end
    return ok
end

local function RefreshUnitData(unit)
    if not active then return true end
    local mainRecord = mainRecords[unit]
    if mainRecord and mainRecord.configured then
        return UpdateUnitData(unit, mainRecord, true)
    end
    local childRecord = childRecords[unit]
    if childRecord and childRecord.configured then
        return UpdateUnitData(unit, childRecord, true)
    end
    return true
end

local UNIT_EVENTS = {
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
}

local function EnsureUnitWatcher(unit)
    if unitWatchers[unit] then return true end
    local frame = CreateFrame("Frame")
    for _, event in ipairs(UNIT_EVENTS) do
        pcall(frame.RegisterUnitEvent, frame, event, unit)
    end
    frame:SetScript("OnEvent", function()
        if active then RefreshUnitData(unit) end
    end)
    unitWatchers[unit] = frame
    return true
end

local transitionFrame = CreateFrame("Frame")
transitionFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
transitionFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
transitionFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
transitionFrame:SetScript("OnEvent", function(_, event)
    if not active then return end
    if event == "PLAYER_TARGET_CHANGED" then
        RefreshUnitData("target")
        RefreshUnitData("targettarget")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        RefreshUnitData("focus")
        RefreshUnitData("focustarget")
    elseif event == "PLAYER_ENTERING_WORLD" then
        for watchedUnit in pairs(unitWatchers) do RefreshUnitData(watchedUnit) end
    end
end)

local targetTargetWatcher = CreateFrame("Frame")
pcall(targetTargetWatcher.RegisterUnitEvent, targetTargetWatcher, "UNIT_TARGET", "target")
targetTargetWatcher:SetScript("OnEvent", function()
    if active then RefreshUnitData("targettarget") end
end)

local focusTargetWatcher = CreateFrame("Frame")
pcall(focusTargetWatcher.RegisterUnitEvent, focusTargetWatcher, "UNIT_TARGET", "focus")
focusTargetWatcher:SetScript("OnEvent", function()
    if active then RefreshUnitData("focustarget") end
end)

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

local function SuppressNativeAuraContainer(parent)
    if not parent or type(parent.GetAuraContainer) ~= "function" then return false end
    local ok, container = pcall(parent.GetAuraContainer, parent)
    if not ok or not container or type(container.SetAlpha) ~= "function" then return false end
    if nativeAuraAlpha[container] == nil then
        local alpha = SafeValue(container, "GetAlpha")
        nativeAuraAlpha[container] = type(alpha) == "number" and alpha or 1
    end
    pcall(container.SetAlpha, container, 0)
    return true
end

local function RestoreNativeAuraContainers()
    local states = nativeAuraAlpha
    nativeAuraAlpha = setmetatable({}, { __mode = "k" })
    for container, alpha in pairs(states) do
        if container and type(container.SetAlpha) == "function" then pcall(container.SetAlpha, container, alpha) end
    end
end

local function InitializeAuraButton(button, size)
    button:SetSize(size, size)
    if type(button.EnableMouse) == "function" then button:EnableMouse(false) end
    if type(button.SetMouseMotionEnabled) == "function" then button:SetMouseMotionEnabled(false) end

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)
    button:SetIcon(icon)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(button)
    cooldown:SetDrawEdge(false)
    cooldown:SetDrawBling(false)
    if type(cooldown.SetHideCountdownNumbers) == "function" then cooldown:SetHideCountdownNumbers(true) end
    button:SetDurationCooldown(cooldown)

    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    button:SetApplicationCount(count, {})
    button:Hide()
end

local function ConfigureContainerGeometry(container, body, placement, size, maxFrames)
    container:ClearAllPoints()
    container:SetPoint(placement.point, body, placement.relativePoint, placement.x, placement.y)
    container:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Horizontal)
    container:SetFlowLayoutAnchorPoint(placement.point)
    container:SetFlowLayoutGrowthDirection(placement.horizontal, placement.vertical)
    container:SetFlowLayoutPadding(0, 0, 0, 0)
    container:SetFlowLayoutMaximumLineSize(size * maxFrames)
end

local function GetAuraPlacement(metrics, kind)
    local enum = _G.Enum and _G.Enum.RaidAuraOrganizationType
    local org = metrics.organizationType
    local left = AnchorUtil.FlowDirection.Left
    local right = AnchorUtil.FlowDirection.Right
    local up = AnchorUtil.FlowDirection.Up
    local down = AnchorUtil.FlowDirection.Down

    if enum and org == enum.BuffsTopDebuffsBottom then
        if kind == "buff" then return { point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -3, y = -3, horizontal = left, vertical = down } end
        if kind == "debuff" then return { point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -3, y = 2 + metrics.powerHeight, horizontal = left, vertical = up } end
        return { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 3, y = 2 + metrics.powerHeight, horizontal = right, vertical = up }
    end

    if enum and org == enum.BuffsRightDebuffsLeft then
        if kind == "buff" then return { point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -3, y = 2 + metrics.powerHeight, horizontal = left, vertical = up } end
        if kind == "debuff" then return { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 3, y = 2 + metrics.powerHeight, horizontal = right, vertical = up } end
        return { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 3, y = -2, horizontal = right, vertical = down }
    end

    if kind == "buff" then return { point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -3, y = 2 + metrics.powerHeight, horizontal = left, vertical = up } end
    if kind == "debuff" then return { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 3, y = 2 + metrics.powerHeight, horizontal = right, vertical = up } end
    return { point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -3, y = -2, horizontal = left, vertical = down }
end

local function CreateAuraContainer(body, unit, metrics, kind, processedType, maxFrames, size)
    local placement = GetAuraPlacement(metrics, kind)
    local container = CreateFrame("AuraContainer", nil, body, "CustomAuraContainerTemplate")
    container:SetEnabled(false)
    ConfigureContainerGeometry(container, body, placement, size, maxFrames)
    container:SetUnit(unit)
    container:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.ProcessAura, {
        displayOnlyDispellableDebuffs = false,
        ignoreBuffs = false,
        ignoreDebuffs = false,
        ignoreDispelDebuffs = false,
    })

    local filter = kind == "buff" and "HELPFUL" or "HARMFUL"
    container:AddAuraGroup("TT058" .. kind, filter, {
        maxFrameCount = maxFrames,
        candidateFilters = { processedAuraType = processedType },
        initializeFrame = function(button) InitializeAuraButton(button, size) end,
        sortMethod = AuraContainerSortMethod.Default,
        sortDirection = AuraContainerSortDirection.Normal,
        layout = {
            elementSpacing = 0,
            lineSpacing = 0,
            groupSpacing = 0,
            groupLineSpacing = 0,
            elementWidth = size,
            elementHeight = size,
        },
    })
    container:Hide()
    return container
end

local function DisableAuraBundle(bundle)
    if not bundle then return end
    for _, container in pairs(bundle.containers or {}) do
        if type(container.SetEnabled) == "function" then pcall(container.SetEnabled, container, false) end
        if type(container.Hide) == "function" then pcall(container.Hide, container) end
    end
end

local function EnableAuraBundle(bundle)
    if not bundle then return false end
    for _, container in pairs(bundle.containers or {}) do
        container:Show()
        container:SetEnabled(true)
    end
    return true
end

local function EnsureAuraBundle(record, unit, metrics)
    local enum = _G.AuraUtil and _G.AuraUtil.AuraUpdateChangedType
    if not enum or not _G.CustomAuraContainerAuraProcessingPolicy or not _G.AuraContainerSortMethod
        or not _G.AuraContainerSortDirection or not _G.AnchorUtil then
        if _G.C_AddOns and type(_G.C_AddOns.LoadAddOn) == "function" then
            pcall(_G.C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
        end
        enum = _G.AuraUtil and _G.AuraUtil.AuraUpdateChangedType
    end
    if not enum or not _G.CustomAuraContainerAuraProcessingPolicy or not _G.AuraContainerSortMethod
        or not _G.AuraContainerSortDirection or not _G.AnchorUtil then
        return false
    end

    local key = string.format("%.3f:%s", metrics.auraSize, tostring(metrics.organizationType))
    if record.auraBundle and record.auraBundle.key == key then return true end
    DisableAuraBundle(record.auraBundle)

    local ok, bundle = pcall(function()
        local buff = CreateAuraContainer(record.body, unit, metrics, "buff", enum.Buff, 6, metrics.auraSize)
        local debuff = CreateAuraContainer(record.body, unit, metrics, "debuff", enum.Debuff, 3, metrics.auraSize)
        local dispel = CreateAuraContainer(record.body, unit, metrics, "dispel", enum.Dispel, 3, math.max(metrics.auraSize, 14 * metrics.referenceScale / metrics.parentScale))
        return { key = key, containers = { buff = buff, debuff = debuff, dispel = dispel } }
    end)
    if not ok or not bundle then return false end
    record.auraBundle = bundle
    return true
end

local function CreateMainRecord(config, objects)
    local record = mainRecords[config.unit]
    if record then return record end

    local body = CreateFrame("Frame", nil, objects.parent)
    body:SetPoint("CENTER", objects.parent, "CENTER", 0, 0)
    body:SetFrameLevel((SafeValue(objects.parent, "GetFrameLevel") or 1) + 30)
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
        body = body,
        background = background,
        health = health,
        power = power,
        name = name,
        status = status,
        configured = false,
    }
    mainRecords[config.unit] = record
    EnsureUnitWatcher(config.unit)
    return record
end

local function PositionMain(record, metrics)
    record.body:SetSize(metrics.width, metrics.height)

    record.health:ClearAllPoints()
    record.health:SetPoint("TOPLEFT", record.body, "TOPLEFT", 1, -1)
    record.health:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1 + metrics.powerHeight)

    record.power:ClearAllPoints()
    record.power:SetPoint("TOPLEFT", record.health, "BOTTOMLEFT", 0, 0)
    record.power:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1)
    record.power:SetShown(metrics.powerHeight > 0)

    local enum = _G.Enum and _G.Enum.RaidAuraOrganizationType
    record.name:ClearAllPoints()
    if enum and metrics.organizationType == enum.BuffsTopDebuffsBottom then
        record.name:SetPoint("CENTER", record.body, "CENTER", 0, 0)
        record.name:SetJustifyH("CENTER")
    elseif enum and metrics.organizationType == enum.BuffsRightDebuffsLeft then
        record.name:SetPoint("TOPLEFT", record.body, "TOPLEFT", 20, -3)
        record.name:SetPoint("TOPRIGHT", record.body, "TOPRIGHT", -20, -3)
        record.name:SetJustifyH("CENTER")
    else
        record.name:SetPoint("TOPLEFT", record.body, "TOPLEFT", 3, -3)
        record.name:SetPoint("TOPRIGHT", record.body, "TOPRIGHT", -3, -3)
        record.name:SetJustifyH("LEFT")
    end

    record.status:ClearAllPoints()
    ApplyPartyStatusFont(record.status, metrics)
    local statusY = metrics.height / 3 - 2
    record.status:SetPoint("BOTTOMLEFT", record.body, "BOTTOMLEFT", 3, statusY)
    record.status:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -3, statusY)
    record.status:SetJustifyH("CENTER")
end

local function ApplyMain(config)
    if IsCombat() then
        local record = mainRecords[config.unit]
        if record and record.configured then
            RefreshUnitData(config.unit)
            return true
        end
        pending = true
        return false
    end

    local objects = GetMainObjects(config)
    if not objects then return false end
    local metrics = GetPartyMetrics(objects.parent)
    if not metrics then return false end
    local record = CreateMainRecord(config, objects)
    if not record or not EnsureAuraBundle(record, config.unit, metrics) then return false end

    applying = true
    PositionMain(record, metrics)

    local ok = UpdateUnitData(config.unit, record, true)
    if ok then
        ok = SuppressAlpha(objects.parent)
            and SuppressAlpha(objects.frameContainer) and SuppressAlpha(objects.main)
            and SuppressAlpha(objects.contextual) and SuppressNativeAuraContainer(objects.parent)
    end

    if ok then
        record.body:Show()
        EnableAuraBundle(record.auraBundle)
        record.configured = true
    end
    applying = false
    if not ok then pending = true end
    return ok
end

local function CreateChildRecord(config, objects)
    local record = childRecords[config.unit]
    if record then return record end

    local body = CreateFrame("Frame", nil, objects.frame)
    body:SetFrameLevel((SafeValue(objects.frame, "GetFrameLevel") or 1) + 30)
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
        body = body,
        background = background,
        health = health,
        power = power,
        name = name,
        status = status,
        configured = false,
    }
    childRecords[config.unit] = record
    EnsureUnitWatcher(config.unit)
    return record
end

local function PositionChild(record, objects, mainRecord, metrics)
    local childScale = SafeValue(objects.frame, "GetEffectiveScale")
    if type(childScale) ~= "number" or childScale <= 0 then return false end

    local childWidth = metrics.width * metrics.parentScale / childScale
    local childHeight = metrics.height * CHILD_HEIGHT_RATIO * metrics.parentScale / childScale
    local powerHeight = CHILD_POWER_HEIGHT * metrics.referenceScale / childScale
    local gap = metrics.gap * metrics.parentScale / childScale

    record.body:ClearAllPoints()
    record.body:SetPoint("TOP", mainRecord.body, "BOTTOM", 0, -gap)
    record.body:SetSize(childWidth, childHeight)

    if not InCombatLockdown() and objects.frame and type(objects.frame.SetHitRectInsets) == "function" then
        local fl, fb, fw, fh = objects.frame:GetRect()
        local bl, bb, bw, bh = record.body:GetRect()
        if fl and bl and fw and bw then
            objects.frame:SetHitRectInsets(bl - fl, (fl + fw) - (bl + bw), (fb + fh) - (bb + bh), bb - fb)
        end
    end

    record.health:ClearAllPoints()
    record.health:SetPoint("TOPLEFT", record.body, "TOPLEFT", 1, -1)
    record.health:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1 + powerHeight)

    record.power:ClearAllPoints()
    record.power:SetPoint("TOPLEFT", record.health, "BOTTOMLEFT", 0, 0)
    record.power:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -1, 1)
    record.power:SetShown(powerHeight > 0)

    record.name:ClearAllPoints()
    record.name:SetPoint("TOPLEFT", record.body, "TOPLEFT", 3, -2)
    record.name:SetPoint("TOPRIGHT", record.body, "TOPRIGHT", -3, -2)
    record.name:SetJustifyH("LEFT")

    local childMetrics = {
        member = metrics.member,
        referenceScale = metrics.referenceScale,
        parentScale = childScale,
    }
    record.status:ClearAllPoints()
    ApplyPartyStatusFont(record.status, childMetrics)
    local statusY = childHeight / 3 - 1
    record.status:SetPoint("BOTTOMLEFT", record.body, "BOTTOMLEFT", 3, statusY)
    record.status:SetPoint("BOTTOMRIGHT", record.body, "BOTTOMRIGHT", -3, statusY)
    record.status:SetJustifyH("CENTER")
    return true
end

local function ApplyChild(config)
    if IsCombat() then
        local record = childRecords[config.unit]
        if record and record.configured then
            RefreshUnitData(config.unit)
            return true
        end
        pending = true
        return false
    end

    local objects = GetChildObjects(config)
    local mainRecord = mainRecords[config.mainUnit]
    if not objects or not mainRecord or not mainRecord.configured then return false end
    local metrics = GetPartyMetrics(objects.parent)
    if not metrics then return false end

    local record = CreateChildRecord(config, objects)
    if not record then return false end

    applying = true
    local ok = PositionChild(record, objects, mainRecord, metrics)
    if ok then
        ok = UpdateUnitData(config.unit, record, true)
            and SuppressAlpha(objects.frame)
    end

    if ok then
        record.body:Show()
        record.configured = true
    end
    applying = false
    if not ok then pending = true end
    return ok
end

local function RestoreNativePresentation()
    if IsCombat() then pending = true return false end
    applying = true

    for _, record in pairs(mainRecords) do
        DisableAuraBundle(record.auraBundle)
        if record.body then record.body:Hide() end
        record.configured = false
    end
    for _, record in pairs(childRecords) do
        if record.body then record.body:Hide() end
        record.configured = false
    end

    RestoreNativeAuraContainers()
    RestoreAllAlpha()

    applying = false
    pending = false
    return true
end

local function AllConfigured()
    return mainRecords.target and mainRecords.target.configured
        and mainRecords.focus and mainRecords.focus.configured
        and childRecords.targettarget and childRecords.targettarget.configured
        and childRecords.focustarget and childRecords.focustarget.configured
end

local function ApplyAll()
    if not active then return true end
    if IsCombat() then
        for unit in pairs(unitWatchers) do RefreshUnitData(unit) end
        local ready = AllConfigured() == true
        if not ready then pending = true end
        return ready
    end
    if IsEditMode() then return RestoreNativePresentation() end

    local targetOK = ApplyMain(MAIN.target)
    local focusOK = ApplyMain(MAIN.focus)
    local targetChildOK = targetOK and ApplyChild(CHILDREN.targettarget)
    local focusChildOK = focusOK and ApplyChild(CHILDREN.focustarget)
    local ok = targetOK and focusOK and targetChildOK and focusChildOK
    pending = not ok
    return ok
end

function Owner:SetEnabled(enabled)
    active = enabled == true
    if not active then return RestoreNativePresentation() end
    return ApplyAll()
end

function Owner:Refresh(scope)
    if not active then return true end
    if IsEditMode() then return RestoreNativePresentation() end

    if IsCombat() then
        if scope == "target" then return RefreshUnitData("target") end
        if scope == "focus" then return RefreshUnitData("focus") end
        if scope == "children" then
            return RefreshUnitData("targettarget") and RefreshUnitData("focustarget")
        end
        for unit in pairs(unitWatchers) do RefreshUnitData(unit) end
        return AllConfigured() == true
    end

    if scope == "target" then
        local ok = ApplyMain(MAIN.target)
        if ok then ok = ApplyChild(CHILDREN.targettarget) and ok end
        pending = not ok
        return ok
    end
    if scope == "focus" then
        local ok = ApplyMain(MAIN.focus)
        if ok then ok = ApplyChild(CHILDREN.focustarget) and ok end
        pending = not ok
        return ok
    end
    if scope == "children" then
        local ok = ApplyChild(CHILDREN.targettarget) and ApplyChild(CHILDREN.focustarget)
        pending = not ok
        return ok
    end
    return ApplyAll()
end

function Owner:OnCombatEnded()
    if pending and active then return ApplyAll() end
    if pending and not active then return RestoreNativePresentation() end
    return true
end

function Owner:GetMain(unit)
    local record = mainRecords[unit]
    return record and record.body or nil
end

function Owner:Restore()
    active = false
    return RestoreNativePresentation()
end

BearMinimum.MinimalistcUnitPresentationOwner = Owner
