-- BearMinimum Minimalistc Player/Party presentation owner.
-- Blizzard owns compact-frame unit assignment and refresh lifecycle.
-- BearMinimum changes only out-of-combat presentation geometry and uses a
-- secure visibility driver. 12.1.0.2.14 keeps the accepted 2.13 Delve
-- player-identity ordering while removing the one-frame native-layout flash
-- during Blizzard party rebuilds (notably dungeon exit).

BearMinimum = BearMinimum or {}

local Owner = {}
local active = false
local pending = false
local applying = false
local reapplying = false
local refreshQueued = false
local hooksInstalled = false
local playerManaged = false
local layoutDirty = false
local transitionHold = false
local transitionRetries = 0
local nativePlayerAlpha
local nativePlayerMouse
local nativePoints = setmetatable({}, { __mode = "k" })

-- only supported macro conditionals reach the secure driver.
-- Arena visibility is resolved by IsArenaInstance() before registration.
local ACTIVE_VISIBILITY_DRIVER = "[group:raid] hide; show"
local TRANSITION_RETRY_DELAY = 0.05
local MAX_TRANSITION_RETRIES = 8

local QueueApply

local function IsCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

-- arena groups can report IsInRaid() even though they must use the
-- same CompactPartyFrame member layout/PlayerFrame anchor as outdoor parties.
-- The arena instance type is available on PLAYER_ENTERING_WORLD.
local function IsArenaInstance()
    if type(IsInInstance) ~= "function" then return false end
    local ok, _, instanceType = pcall(IsInInstance)
    return ok and not IsSecret(instanceType) and instanceType == "arena"
end

-- / resolve arena and raid state out of combat using native APIs.
-- Arenas use static show; non-arena raids use static hide. Ordinary parties
-- retain the valid group-based secure driver, including in-combat raid changes.
local function EffectiveVisibilityDriver()
    if IsArenaInstance() then return "show" end
    if type(IsInRaid) == "function" then
        local ok, inRaid = pcall(IsInRaid)
        if ok and not IsSecret(inRaid) and inRaid == true then return "hide" end
    end
    return ACTIVE_VISIBILITY_DRIVER
end

local function IsEditMode()
    local frame = _G.EditModeManagerFrame
    if not frame then return false end
    if type(frame.IsEditModeActive) == "function" then
        local ok, value = pcall(frame.IsEditModeActive, frame)
        if ok and not IsSecret(value) and value == true then return true end
    end
    return frame.editModeActive == true
end

local function SafeValue(object, methodName)
    local method = object and object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object)
    if not ok or IsSecret(value) then return nil end
    return value
end

local function SafeBoolean(object, methodName)
    local value = SafeValue(object, methodName)
    if type(value) == "boolean" then return value end
    return nil
end

local function IsPlayerUnit(unit)
    if IsSecret(unit) or type(unit) ~= "string" then return false end
    if unit == "player" then return true end
    if type(UnitIsUnit) ~= "function" then return false end
    local ok, same = pcall(UnitIsUnit, unit, "player")
    return ok and not IsSecret(same) and same == true
end

local function UnitTokenExists(unit)
    if IsSecret(unit) or type(unit) ~= "string" or type(UnitExists) ~= "function" then return false end
    local ok, exists = pcall(UnitExists, unit)
    return ok and not IsSecret(exists) and exists == true
end

local function GetPlayerFrame()
    local frame = _G.PlayerFrame
    if not frame or type(frame.GetAlpha) ~= "function" or type(frame.SetAlpha) ~= "function"
        or type(frame.IsMouseEnabled) ~= "function" or type(frame.EnableMouse) ~= "function" then
        return nil
    end
    return frame
end

local function GetPartyFrame()
    return _G.CompactPartyFrame
end

local function CapturePoints(object)
    if not object then return false end
    if nativePoints[object] then return true end
    local count = SafeValue(object, "GetNumPoints")
    if type(count) ~= "number" or count < 0 or count > 8 or type(object.GetPoint) ~= "function" then return false end

    local points = {}
    for index = 1, count do
        local ok, point, relativeTo, relativePoint, x, y = pcall(object.GetPoint, object, index)
        if not ok or IsSecret(point) or IsSecret(relativeTo) or IsSecret(relativePoint) or IsSecret(x) or IsSecret(y)
            or type(point) ~= "string" or (relativePoint ~= nil and type(relativePoint) ~= "string")
            or type(x) ~= "number" or type(y) ~= "number" then
            return false
        end
        points[#points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    nativePoints[object] = points
    return true
end

local function RestorePoints(object, points)
    if not object or type(points) ~= "table" or type(object.ClearAllPoints) ~= "function"
        or type(object.SetPoint) ~= "function" then
        return false
    end
    local ok = pcall(function()
        object:ClearAllPoints()
        for _, point in ipairs(points) do
            object:SetPoint(point[1], point[2], point[3], point[4], point[5])
        end
    end)
    return ok == true
end

local function RestoreCapturedLayout()
    if IsCombat() then pending = true return false end
    local captured = nativePoints
    nativePoints = setmetatable({}, { __mode = "k" })
    local ok = true
    applying = true
    for object, points in pairs(captured) do
        ok = RestorePoints(object, points) and ok
    end
    applying = false
    layoutDirty = false
    transitionHold = false
    transitionRetries = 0
    return ok
end

local function DiscardCapturedLayoutAfterBlizzardLayout()
    if layoutDirty then
        nativePoints = setmetatable({}, { __mode = "k" })
        layoutDirty = false
    end
end

local function GetNativePartyShouldShow(frame)
    if not frame or type(frame.ShouldShow) ~= "function" then return false end
    local ok, value = pcall(frame.ShouldShow, frame)
    return ok and not IsSecret(value) and value == true
end

local function RegisterVisibility(frame, expression)
    if not frame or IsCombat() then pending = true return false end
    if type(RegisterAttributeDriver) ~= "function" then return false end
    local ok = pcall(RegisterAttributeDriver, frame, "state-visibility", expression)
    return ok == true
end

local function EnsureActiveVisibilityDriver()
    local frame = GetPartyFrame()
    if not frame then return false end
    return RegisterVisibility(frame, EffectiveVisibilityDriver())
end

local function RestoreNativeVisibilityDriver()
    local frame = GetPartyFrame()
    if not frame then return true end
    if IsCombat() then pending = true return false end
    if type(RegisterAttributeDriver) ~= "function" or type(UnregisterAttributeDriver) ~= "function" then return false end

    local expression = GetNativePartyShouldShow(frame) and "show" or "hide"
    local ok = pcall(RegisterAttributeDriver, frame, "state-visibility", expression)
    if ok then ok = pcall(UnregisterAttributeDriver, frame, "state-visibility") end
    return ok == true
end

local function FindPlayerMember(entry)
    if not entry then return nil end
    if IsPlayerUnit(entry.unit) then return entry end
    local members = entry.memberUnitFrames
    if type(members) == "table" then
        for _, member in ipairs(members) do
            if member and IsPlayerUnit(member.unit) then return member end
        end
    end
    return nil
end

local function GetRaidPlayerMember()
    local container = _G.CompactRaidFrameContainer
    if not container then return nil end

    local updateList = container.frameUpdateList and container.frameUpdateList.normal
    if type(updateList) == "table" then
        for _, entry in ipairs(updateList) do
            local member = FindPlayerMember(entry)
            if member then return member end
        end
    end

    local flowFrames = container.flowFrames
    if type(flowFrames) == "table" then
        for _, entry in ipairs(flowFrames) do
            local member = FindPlayerMember(entry)
            if member then return member end
        end
    end
    return nil
end

local function GetPartyPlayerMember()
    local frame = GetPartyFrame()
    local members = frame and frame.memberUnitFrames
    if type(members) ~= "table" then return nil end

    for _, member in ipairs(members) do
        if member and IsPlayerUnit(member.unit) then return member end
    end
    return nil
end

local function GetCompactPlayerMember()
    if type(IsInRaid) == "function" and IsInRaid() and not IsArenaInstance() then
        return GetRaidPlayerMember()
    end
    return GetPartyPlayerMember()
end

local function GetRoleRank(unit)
    if IsSecret(unit) or type(unit) ~= "string" or type(UnitGroupRolesAssigned) ~= "function" then return 4 end
    local ok, role = pcall(UnitGroupRolesAssigned, unit)
    if not ok or IsSecret(role) then return 4 end
    if role == "TANK" then return 1 end
    if role == "HEALER" then return 2 end
    if role == "DAMAGER" then return 3 end
    return 4
end

local function BuildOrderedMembers(frame)
    local members = frame and frame.memberUnitFrames
    if type(members) ~= "table" then return nil end

    local playerEntry
    local others = {}
    for index, member in ipairs(members) do
        local unit = member and member.unit
        if member and type(unit) == "string" and not IsSecret(unit) and UnitTokenExists(unit) then
            local entry = { frame = member, unit = unit, index = index, rank = GetRoleRank(unit) }
            if IsPlayerUnit(unit) then
                playerEntry = entry
            else
                others[#others + 1] = entry
            end
        end
    end
    if not playerEntry then return nil end

    table.sort(others, function(left, right)
        if left.rank ~= right.rank then return left.rank < right.rank end
        return left.index < right.index
    end)
    others[#others + 1] = playerEntry
    return others
end

local function IsHorizontal(frame)
    local members = frame and frame.memberUnitFrames
    local second = members and members[2]
    if not second or type(second.GetPoint) ~= "function" then return false end
    local ok, point = pcall(second.GetPoint, second, 1)
    return ok and not IsSecret(point) and (point == "LEFT" or point == "RIGHT")
end

local function IsSingleAnchor(obj, point, rel, relPoint, x, y)
    if not obj or type(obj.GetNumPoints) ~= "function" or type(obj.GetPoint) ~= "function" then return false end
    local okN, count = pcall(obj.GetNumPoints, obj)
    if not okN or IsSecret(count) or count ~= 1 then return false end
    local okP, p, r, rp, ox, oy = pcall(obj.GetPoint, obj, 1)
    if not okP or IsSecret(p) or IsSecret(rp) then return false end
    if p ~= point or r ~= rel or rp ~= relPoint then return false end
    ox = tonumber(ox) or 0
    oy = tonumber(oy) or 0
    return math.abs(ox - (x or 0)) < 0.05 and math.abs(oy - (y or 0)) < 0.05
end

local function ApplyMemberLayout(frame, ordered)
    local player = GetPlayerFrame()
    if not player or type(ordered) ~= "table" or #ordered == 0 then return false end
    local horizontal = IsHorizontal(frame)
    local playerMember = ordered[#ordered].frame

    if not CapturePoints(playerMember) then return false end
    if not IsSingleAnchor(playerMember, "CENTER", player, "CENTER", 0, 0) then
        playerMember:ClearAllPoints()
        playerMember:SetPoint("CENTER", player, "CENTER", 0, 0)
    end

    local relative = playerMember
    for index = #ordered - 1, 1, -1 do
        local member = ordered[index].frame
        if not CapturePoints(member) then return false end
        local p, rp = horizontal and "RIGHT" or "BOTTOM", horizontal and "LEFT" or "TOP"
        if not IsSingleAnchor(member, p, relative, rp, 0, 0) then
            member:ClearAllPoints()
            member:SetPoint(p, relative, rp, 0, 0)
        end
        relative = member
    end

    local first = ordered[1].frame
    if frame.title then
        if not CapturePoints(frame.title) then return false end
        local tp, trp = horizontal and "BOTTOMLEFT" or "BOTTOM", horizontal and "TOPLEFT" or "TOP"
        if not IsSingleAnchor(frame.title, tp, first, trp, 0, 0) then
            frame.title:ClearAllPoints()
            frame.title:SetPoint(tp, first, trp, 0, 0)
        end
    end
    if frame.borderFrame then
        if not CapturePoints(frame.borderFrame) then return false end
        frame.borderFrame:ClearAllPoints()
        frame.borderFrame:SetPoint("TOPLEFT", first, "TOPLEFT", -2, 2)
        frame.borderFrame:SetPoint("BOTTOMRIGHT", playerMember, "BOTTOMRIGHT", 2, -3)
    end
    return true
end

local function ApplyPetLayout(frame, ordered)
    local pets = frame and frame.petUnitFrames
    if type(pets) ~= "table" or type(ordered) ~= "table" or #ordered == 0 then return true end
    local horizontal = IsHorizontal(frame)
    local first = ordered[1].frame
    local playerMember = ordered[#ordered].frame
    local previous

    for _, pet in ipairs(pets) do
        if not CapturePoints(pet) then return false end
        pet:ClearAllPoints()
        if horizontal then
            if previous then pet:SetPoint("LEFT", previous, "RIGHT", 0, 0)
            else pet:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 0, 0) end
        else
            if previous then pet:SetPoint("TOP", previous, "BOTTOM", 0, 0)
            else pet:SetPoint("TOP", playerMember, "BOTTOM", 0, 0) end
        end
        local shown = SafeBoolean(pet, "IsShown")
        if shown == true then previous = pet end
    end
    return true
end

local function RestorePlayerPresentation()
    if not playerManaged then return true end
    if IsCombat() then pending = true return false end
    local player = GetPlayerFrame()
    if not player then return false end
    player:SetAlpha(nativePlayerAlpha or 1)
    player:EnableMouse(nativePlayerMouse == true)
    playerManaged = false
    nativePlayerAlpha = nil
    nativePlayerMouse = nil
    transitionHold = false
    transitionRetries = 0
    return true
end

local function HoldManagedPlayerPresentation()
    if not playerManaged or IsEditMode() then return false end
    if IsCombat() then pending = true return false end
    local player = GetPlayerFrame()
    if not player then return false end
    player:SetAlpha(0)
    player:EnableMouse(false)
    return true
end

local function ApplyPlayerPresentation()
    local player = GetPlayerFrame()
    local compactPlayer = GetCompactPlayerMember()
    if not player then return false end

    if not compactPlayer then
        if transitionHold and playerManaged and not IsEditMode() then
            return HoldManagedPlayerPresentation()
        end
        return RestorePlayerPresentation()
    end
    if IsCombat() then pending = true return false end

    if not playerManaged then
        local alpha = SafeValue(player, "GetAlpha")
        local mouse = SafeBoolean(player, "IsMouseEnabled")
        if type(alpha) ~= "number" or mouse == nil then return false end
        nativePlayerAlpha = alpha
        nativePlayerMouse = mouse
        playerManaged = true
    end

    if IsEditMode() then
        player:SetAlpha(nativePlayerAlpha or 1)
        player:EnableMouse(nativePlayerMouse == true)
    else
        player:SetAlpha(0)
        player:EnableMouse(false)
    end
    return true
end

local function ApplyLayout()
    if not active or applying then return true end
    if IsCombat() then pending = true return false end
    if not EnsureActiveVisibilityDriver() then pending = true return false end

    if IsEditMode() then
        local layoutOK = RestoreCapturedLayout()
        local playerOK = RestorePlayerPresentation()
        pending = not (layoutOK and playerOK)
        return layoutOK and playerOK
    end

    -- Normal raids retain Blizzard's native RAID frame layout; arenas still
    -- use the accepted world party layout even if assigned a raid-style group.
    -- Visibility is handled by the secure static "hide" driver above, never
    -- by insecure post-refresh Hide() calls on a protected Blizzard frame.
    if type(IsInRaid) == "function" and IsInRaid() and not IsArenaInstance() then
        local layoutOK = RestoreCapturedLayout()
        local playerOK = ApplyPlayerPresentation()
        pending = not (layoutOK and playerOK)
        return layoutOK and playerOK
    end

    local frame = GetPartyFrame()
    local compactPlayer = GetPartyPlayerMember()
    if not frame or not compactPlayer then
        local playerOK
        if transitionHold and playerManaged then
            playerOK = HoldManagedPlayerPresentation()
        else
            playerOK = RestorePlayerPresentation()
        end
        pending = true
        return playerOK and false
    end

    DiscardCapturedLayoutAfterBlizzardLayout()
    local ordered = BuildOrderedMembers(frame)
    if not ordered then
        local playerOK = transitionHold and playerManaged and HoldManagedPlayerPresentation() or true
        pending = true
        return playerOK and false
    end

    applying = true
    local ok = ApplyMemberLayout(frame, ordered)
    if ok then ok = ApplyPetLayout(frame, ordered) and ok end
    applying = false
    if ok then ok = ApplyPlayerPresentation() and ok end
    if ok then
        transitionHold = false
        transitionRetries = 0
    end
    pending = not ok
    return ok
end

QueueApply = function(delay)
    if refreshQueued then return end
    refreshQueued = true
    local timer = _G.C_Timer
    local function run()
        refreshQueued = false
        if not active then return end

        reapplying = true
        local ok = ApplyLayout()
        reapplying = false

        if not ok and transitionHold then
            transitionRetries = transitionRetries + 1
            if transitionRetries < MAX_TRANSITION_RETRIES then
                QueueApply(TRANSITION_RETRY_DELAY)
            else
                transitionHold = false
                ApplyLayout()
            end
        end
    end

    if type(timer) == "table" and type(timer.After) == "function" then
        timer.After(delay or 0, run)
    else
        run()
    end
end

local function ReapplyAfterBlizzardRefresh(markLayoutDirty)
    if not active or applying or reapplying then return end
    if markLayoutDirty then layoutDirty = true end

    transitionHold = true
    transitionRetries = 0

    if IsCombat() then
        pending = true
        return
    end

    reapplying = true
    local ok = ApplyLayout()
    reapplying = false
    if not ok then QueueApply(TRANSITION_RETRY_DELAY) end
end

local function InstallHooks()
    if hooksInstalled then return true end
    local frame = GetPartyFrame()
    if not frame or type(hooksecurefunc) ~= "function" then return false end

    if type(frame.UpdateVisibility) == "function" then
        hooksecurefunc(frame, "UpdateVisibility", function()
            ReapplyAfterBlizzardRefresh(false)
        end)
    end

    if type(frame.UpdateLayout) == "function" then
        hooksecurefunc(frame, "UpdateLayout", function()
            ReapplyAfterBlizzardRefresh(true)
        end)
    end

    if type(frame.RefreshMembers) == "function" then
        hooksecurefunc(frame, "RefreshMembers", function()
            ReapplyAfterBlizzardRefresh(true)
        end)
    end

    hooksInstalled = true
    return true
end

function Owner:SetEnabled(enabled)
    if IsCombat() then pending = true return false end
    active = enabled == true
    InstallHooks()

    if not active then
        transitionHold = false
        transitionRetries = 0
        local layoutOK = RestoreCapturedLayout()
        local playerOK = RestorePlayerPresentation()
        local visibilityOK = RestoreNativeVisibilityDriver()
        pending = not (layoutOK and playerOK and visibilityOK)
        return layoutOK and playerOK and visibilityOK
    end

    local visibilityOK = EnsureActiveVisibilityDriver()
    local layoutOK = visibilityOK and ApplyLayout()
    pending = not layoutOK
    return layoutOK
end

function Owner:Refresh()
    if not active then return true end
    InstallHooks()
    return ApplyLayout()
end

function Owner:OnCombatEnded()
    if not pending then return true end
    if active then return ApplyLayout() end
    return self:SetEnabled(false)
end

function Owner:Restore()
    active = false
    transitionHold = false
    transitionRetries = 0
    return self:SetEnabled(false)
end

BearMinimum.MinimalistcPartyOwner = Owner

-- Ensure party frame class colors + health text stay applied on login/reload
do
    local function EnsurePartyFrameDisplayCVars()
        if _G.InCombatLockdown and _G.InCombatLockdown() then return end
        local getCVar = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar
        local setCVar = (_G.C_CVar and _G.C_CVar.SetCVar) or _G.SetCVar
        if type(setCVar) ~= "function" then return end
                if type(getCVar) ~= "function" or tostring(getCVar("raidFramesDisplayClassColor") or "") ~= "1" then
            pcall(setCVar, "raidFramesDisplayClassColor", "1")
        end
        if type(getCVar) ~= "function" or tostring(getCVar("raidFramesHealthText") or "") ~= "health" then
            pcall(setCVar, "raidFramesHealthText", "health")
        end
    end

    local cvarGuard = CreateFrame("Frame")
    cvarGuard:RegisterEvent("PLAYER_ENTERING_WORLD")
    cvarGuard:SetScript("OnEvent", function()
        if _G.C_Timer and type(_G.C_Timer.After) == "function" then
            _G.C_Timer.After(0.2, EnsurePartyFrameDisplayCVars)
        else
            EnsurePartyFrameDisplayCVars()
        end
    end)
end
