-- BearMinimum independent Target/Focus/Player cast presentation owner.
--
-- Blizzard's native TargetFrame/FocusFrame/Player spell bars are never read,
-- hooked, resized, reanchored, hidden, alpha-mutated, or otherwise changed here.
-- Each Minimalistc cast surface uses a clean UIParent-owned wrapper for geometry
-- and one child StatusBar for DurationObject rendering. Once a cast DurationObject
-- is assigned, neither the StatusBar nor any frame in its ancestry is shown,
-- hidden, resized, or reanchored. Cast visibility uses SetAlphaFromBoolean on the
-- StatusBar itself, the 12.x API explicitly designed to remain callable on tainted
-- execution paths and secret-aware widget state.
--
-- The Blizzard Stance Bar keeps its native buttons/actions and lifecycle; while
-- Minimalistc is active, only its out-of-combat frame position is attached below
-- the clean player-cast wrapper, with exact native points restored for Edit Mode
-- and when Minimalistc is disabled.
--
-- Timing uses the Midnight secret-safe DurationObject path directly:
-- UnitCastingDuration / UnitChannelDuration -> StatusBar:SetTimerDuration.
-- No start/end-time arithmetic, cast-ID comparison, or native CastingBarFrame
-- state/geometry is consumed.

BearMinimum = BearMinimum or {}

local Owner = {}
local active = false
local pending = false

local CAST_HEIGHT = 17
local CAST_GAP = 2
local STANCE_GAP = 2
local CAST_ATLAS = "ui-castingbar-filling-standard"
local CHANNEL_ATLAS = "ui-castingbar-filling-channel"

local SURFACES = {
    target = { unit = "target" },
    focus = { unit = "focus" },
    player = { unit = "player", player = true },
}

local records = {}
local watchers = {}
local stanceFrame
local nativeStancePoints
local stanceManaged = false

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

local function IsPlayerUnit(unit)
    if IsSecret(unit) or type(unit) ~= "string" then return false end
    if unit == "player" then return true end
    if type(UnitIsUnit) ~= "function" then return false end
    local ok, same = pcall(UnitIsUnit, unit, "player")
    return ok and not IsSecret(same) and same == true
end

local function GetMain(unit)
    local units = BearMinimum.MinimalistcUnitPresentationOwner
    if not units or type(units.GetMain) ~= "function" then return nil end
    return units:GetMain(unit)
end

local function GetPartyPlayerMember()
    local party = _G.CompactPartyFrame
    local members = party and party.memberUnitFrames
    if type(members) ~= "table" then return nil end
    for _, member in ipairs(members) do
        if member and IsPlayerUnit(member.unit) then return member end
    end
    return nil
end

local function GetAnchor(surface)
    if surface.player then return GetPartyPlayerMember() end
    return GetMain(surface.unit)
end

local function GetAnchorGeometry(body)
    if IsCombat() then return nil end
    local uiParent = _G.UIParent
    if not body or not uiParent then return nil end

    local left = SafeValue(body, "GetLeft")
    local bottom = SafeValue(body, "GetBottom")
    local width = SafeValue(body, "GetWidth")
    local bodyScale = SafeValue(body, "GetEffectiveScale")
    local uiScale = SafeValue(uiParent, "GetEffectiveScale")
    if type(left) ~= "number" or type(bottom) ~= "number" or type(width) ~= "number"
        or type(bodyScale) ~= "number" or type(uiScale) ~= "number"
        or width <= 0 or bodyScale <= 0 or uiScale <= 0 then
        return nil
    end

    local ratio = bodyScale / uiScale
    return left * ratio, bottom * ratio, width * ratio, CAST_HEIGHT * ratio, CAST_GAP * ratio
end

local function PositionRecord(record, body)
    if not record or not body then return false end
    if IsCombat() then return record.body ~= nil end

    local uiParent = _G.UIParent
    local container = record.container
    if not uiParent or not container then return false end
    local left, bottom, width, height, gap = GetAnchorGeometry(body)
    if not left then return false end

    if type(container.GetParent) == "function" and container:GetParent() ~= uiParent then
        container:SetParent(uiParent)
    end
    container:ClearAllPoints()
    container:SetPoint("TOPLEFT", uiParent, "BOTTOMLEFT", left, bottom - gap)
    container:SetWidth(width)
    container:SetHeight(height)
    container:SetFrameLevel((type(body.GetFrameLevel) == "function" and body:GetFrameLevel() or 1) + 15)
    record.body = body
    return true
end

local function SetRecordVisible(record, visible)
    local bar = record and record.bar
    if not bar or type(bar.SetAlphaFromBoolean) ~= "function" then return false end
    return pcall(bar.SetAlphaFromBoolean, bar, visible == true) == true
end

local function CreateRecord(surface)
    local record = records[surface.unit]
    if record and IsCombat() then return record end
    if not record and IsCombat() then return nil end

    local body = GetAnchor(surface)
    if not body then return nil end
    if record then
        if not PositionRecord(record, body) then return nil end
        return record
    end

    local parent = _G.UIParent
    if not parent then return nil end

    local container = CreateFrame("Frame", nil, parent)
    container:EnableMouse(false)

    local bar = CreateFrame("StatusBar", nil, container)
    bar:SetAllPoints(container)
    bar:EnableMouse(false)
    if type(bar.SetAlphaFromBoolean) ~= "function"
        or pcall(bar.SetAlphaFromBoolean, bar, false) ~= true then
        return nil
    end

    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(bar)
    background:SetColorTexture(0.08, 0.08, 0.08, 0.95)

    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetAtlas(CAST_ATLAS)
    bar:SetStatusBarTexture(fill)

    local borderTop = bar:CreateTexture(nil, "OVERLAY")
    borderTop:SetColorTexture(0.35, 0.35, 0.35, 1)
    borderTop:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    borderTop:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 1, 1)
    borderTop:SetHeight(1)

    local borderBottom = bar:CreateTexture(nil, "OVERLAY")
    borderBottom:SetColorTexture(0.35, 0.35, 0.35, 1)
    borderBottom:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", -1, -1)
    borderBottom:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    borderBottom:SetHeight(1)

    local borderLeft = bar:CreateTexture(nil, "OVERLAY")
    borderLeft:SetColorTexture(0.35, 0.35, 0.35, 1)
    borderLeft:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    borderLeft:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", -1, -1)
    borderLeft:SetWidth(1)

    local borderRight = bar:CreateTexture(nil, "OVERLAY")
    borderRight:SetColorTexture(0.35, 0.35, 0.35, 1)
    borderRight:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 1, 1)
    borderRight:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    borderRight:SetWidth(1)

    local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", bar, "LEFT", 4, 0)
    text:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
    text:SetJustifyH("CENTER")
    text:SetWordWrap(false)

    record = {
        container = container,
        bar = bar,
        fill = fill,
        text = text,
        body = body,
        independent = true,
    }
    records[surface.unit] = record
    if not PositionRecord(record, body) then
        records[surface.unit] = nil
        SetRecordVisible(record, false)
        return nil
    end
    return record
end

local function CapturePoints(frame)
    if not frame or type(frame.GetNumPoints) ~= "function" or type(frame.GetPoint) ~= "function" then return nil end
    local count = SafeValue(frame, "GetNumPoints")
    if type(count) ~= "number" or count < 1 or count > 8 then return nil end

    local points = {}
    for index = 1, count do
        local ok, point, relativeTo, relativePoint, x, y = pcall(frame.GetPoint, frame, index)
        if not ok or IsSecret(point) or IsSecret(relativeTo) or IsSecret(relativePoint) or IsSecret(x) or IsSecret(y)
            or type(point) ~= "string" or (relativePoint ~= nil and type(relativePoint) ~= "string")
            or type(x) ~= "number" or type(y) ~= "number" then
            return nil
        end
        points[#points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    return points
end

local function ApplyPoints(frame, points)
    if not frame or type(points) ~= "table" or type(frame.ClearAllPoints) ~= "function"
        or type(frame.SetPoint) ~= "function" then
        return false
    end
    return pcall(function()
        frame:ClearAllPoints()
        for _, point in ipairs(points) do
            frame:SetPoint(point[1], point[2], point[3], point[4], point[5])
        end
    end) == true
end

local function RefreshStanceMouseover()
    local engine = BearMinimum.StanceBarMouseoverPerformance
    if engine and type(engine.Refresh) == "function" then pcall(engine.Refresh, engine) end
end

local function RestoreStancePlacement()
    if not stanceManaged then return true end
    if IsCombat() then pending = true return false end

    local frame = stanceFrame
    local points = nativeStancePoints
    local ok = ApplyPoints(frame, points)
    if ok then
        stanceManaged = false
        stanceFrame = nil
        nativeStancePoints = nil
        RefreshStanceMouseover()
    end
    return ok
end

local function PlaceStanceBar(playerRecord)
    -- Leave Blizzard's protected StanceBar anchored by Edit Mode to avoid tainting
    -- StanceBarButtonContainer/StanceButton:SetShown() in combat.
    if stanceManaged then
        RestoreStancePlacement()
    end
    RefreshStanceMouseover()
    return true
end

local function GetDuration(unit, functionObject)
    if type(functionObject) ~= "function" then return nil end
    local ok, duration = pcall(functionObject, unit)
    if not ok then return nil end
    return duration
end

local function GetCastText(unit, functionObject)
    if type(functionObject) ~= "function" then return nil end
    local ok, _name, text = pcall(functionObject, unit)
    if not ok then return nil end
    return text
end

local function ApplyTimer(record, duration, isChannel, text)
    if not record or not record.container or not duration or type(record.bar.SetTimerDuration) ~= "function" then
        return false
    end

    local interpolation = _G.Enum and _G.Enum.StatusBarInterpolation and _G.Enum.StatusBarInterpolation.Immediate or nil
    local directions = _G.Enum and _G.Enum.StatusBarTimerDirection
    local direction = directions and (isChannel and directions.RemainingTime or directions.ElapsedTime) or nil

    local ok = pcall(function()
        record.fill:SetAtlas(isChannel and CHANNEL_ATLAS or CAST_ATLAS)
        if interpolation ~= nil and direction ~= nil then
            record.bar:SetTimerDuration(duration, interpolation, direction)
        elseif direction ~= nil then
            record.bar:SetTimerDuration(duration, nil, direction)
        else
            record.bar:SetTimerDuration(duration)
        end
        record.text:SetText(text)
    end)
    if not ok then return false end
    return SetRecordVisible(record, true)
end

local function RefreshSurface(surface)
    if not active then return true end
    local record = CreateRecord(surface)
    if not record then
        pending = true
        return false
    end

    local placementOK = true
    if surface.player then placementOK = PlaceStanceBar(record) end

    local castDuration = GetDuration(surface.unit, _G.UnitCastingDuration)
    if castDuration then
        local ok = ApplyTimer(record, castDuration, false, GetCastText(surface.unit, _G.UnitCastingInfo)) and placementOK
        pending = pending or not ok
        return ok
    end

    local channelDuration = GetDuration(surface.unit, _G.UnitChannelDuration)
    if channelDuration then
        local ok = ApplyTimer(record, channelDuration, true, GetCastText(surface.unit, _G.UnitChannelInfo)) and placementOK
        pending = pending or not ok
        return ok
    end

    local visibilityOK = SetRecordVisible(record, false)
    if not placementOK or not visibilityOK then pending = true end
    return placementOK and visibilityOK
end

local CAST_EVENTS = {
    "UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_EMPOWER_START",
    "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_INTERRUPTIBLE",
    "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
}

local function EnsureWatcher(surface)
    if watchers[surface.unit] then return true end
    local watcher = CreateFrame("Frame")
    for _, event in ipairs(CAST_EVENTS) do
        pcall(watcher.RegisterUnitEvent, watcher, event, surface.unit)
    end
    watcher:SetScript("OnEvent", function()
        if active then RefreshSurface(surface) end
    end)
    watchers[surface.unit] = watcher
    return true
end

local transitionFrame = CreateFrame("Frame")
transitionFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
transitionFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
transitionFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
transitionFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
transitionFrame:SetScript("OnEvent", function(_, event)
    if not active then return end
    if event == "PLAYER_TARGET_CHANGED" then
        RefreshSurface(SURFACES.target)
    elseif event == "PLAYER_FOCUS_CHANGED" then
        RefreshSurface(SURFACES.focus)
    elseif event == "UPDATE_SHAPESHIFT_FORMS" then
        RefreshSurface(SURFACES.player)
    else
        RefreshSurface(SURFACES.target)
        RefreshSurface(SURFACES.focus)
        RefreshSurface(SURFACES.player)
    end
end)

local function ApplyAll()
    if not active then return true end
    EnsureWatcher(SURFACES.target)
    EnsureWatcher(SURFACES.focus)
    EnsureWatcher(SURFACES.player)
    local targetOK = RefreshSurface(SURFACES.target)
    local focusOK = RefreshSurface(SURFACES.focus)
    local playerOK = RefreshSurface(SURFACES.player)
    pending = not (targetOK and focusOK and playerOK)
    return targetOK and focusOK and playerOK
end

function Owner:SetEnabled(enabled)
    active = enabled == true
    if not active then return self:Restore() end
    return ApplyAll()
end

function Owner:Refresh(scope)
    if not active then return true end
    if scope == "target" then
        local ok = RefreshSurface(SURFACES.target)
        if ok then pending = false end
        return ok
    end
    if scope == "focus" then
        local ok = RefreshSurface(SURFACES.focus)
        if ok then pending = false end
        return ok
    end
    return ApplyAll()
end

function Owner:OnCombatEnded()
    if active then return ApplyAll() end
    return true
end

function Owner:Restore()
    active = false
    local stanceOK = RestoreStancePlacement()
    local barsOK = true
    for _, record in pairs(records) do
        if not SetRecordVisible(record, false) then barsOK = false end
    end
    pending = not (stanceOK and barsOK)
    return stanceOK and barsOK
end

function Owner:IsActive()
    return active
end

BearMinimum.MinimalistcCastBarOwner = Owner