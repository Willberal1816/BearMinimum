-- keep the Rotation Helper on Blizzard's native Assisted Combat cadence even
-- when the Single Button Assistant is not physically placed on an action bar.
--
-- Blizzard's SBA rotation frame refreshes at AssistedCombatManager:GetUpdateRate(),
-- forces its action update, then calls OnActionBarSlotChanged. BearMinimum previously
-- got that ideal cadence only when such a button existed. This module now supplies the
-- same cadence independently while retaining the native-button hooks and the viewer's
-- existing 10 Hz combat poll as redundant event/fallback coverage. Unchanged samples
-- are gated before the renderer runs.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local FastPath = Runtime.AssistedCombatViewerFastPath or {}
Runtime.AssistedCombatViewerFastPath = FastPath

local ACTION_BUTTON_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarLeftButton",
    "MultiBarRightButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}

local callbacksInstalled = false
local refreshWrapped = false
local refreshing = false
local observedInitialized = false
local lastObservedSpellID
local lastObservedAvailable
local hookedButtons = setmetatable({}, { __mode = "k" })
local nativeDriverCount = 0
local cadenceFrame
local cadenceTimeLeft = 0
local cadenceDriverInstalled = false

local SafeCall = BM_SafeCall

local function ReadRecommendation()
    -- Observe the same effective recommendation the viewer renders. Group-buff
    -- priority is part of the center recommendation contract and must participate in
    -- the change gate rather than being hidden behind Blizzard-only state sampling.
    local priority = Runtime.AssistedCombatHUDGroupBuffPriority
    if type(priority) == "table" and type(priority.GetCurrentPrioritySpell) == "function" then
        local spellID = SafeCall(priority.GetCurrentPrioritySpell, priority)
        spellID = tonumber(spellID)
        if spellID and spellID > 0 then return spellID, true end
    end

    if not C_AssistedCombat or type(C_AssistedCombat.GetNextCastSpell) ~= "function" then
        return nil, false
    end

    if type(C_AssistedCombat.IsAvailable) == "function" then
        local available = SafeCall(C_AssistedCombat.IsAvailable)
        if available ~= true then return nil, false end
    end

    local spellID = SafeCall(C_AssistedCombat.GetNextCastSpell)
    if type(spellID) ~= "number" then spellID = nil end
    return spellID, true
end

local function ObserveRecommendation()
    local spellID, available = ReadRecommendation()
    local changed = not observedInitialized
        or spellID ~= lastObservedSpellID
        or available ~= lastObservedAvailable

    observedInitialized = true
    lastObservedSpellID = spellID
    lastObservedAvailable = available
    return changed
end

local function WrapViewerRefresh()
    if refreshWrapped then return true end
    local engine = Runtime.AssistedCombatViewer
    if type(engine) ~= "table" or type(engine.Refresh) ~= "function" then return false end

    local originalRefresh = engine.Refresh
    refreshWrapped = true

    engine.Refresh = function(self, force)
        if force == true then
            ObserveRecommendation()
            return originalRefresh(self, true)
        end

        if not ObserveRecommendation() then return end
        return originalRefresh(self, false)
    end
    return true
end

local function RefreshNow()
    if refreshing then return end
    if not WrapViewerRefresh() then return end

    local engine = Runtime.AssistedCombatViewer
    if type(engine) ~= "table" or type(engine.Refresh) ~= "function" then return end

    refreshing = true
    engine:Refresh(false)
    refreshing = false
end

local function GetNativeUpdateRate()
    local manager = _G.AssistedCombatManager
    if type(manager) == "table" and type(manager.GetUpdateRate) == "function" then
        local rate = tonumber(SafeCall(manager.GetUpdateRate, manager))
        if rate then return math.max(0.10, math.min(1, rate)) end
    end

    if type(GetCVar) == "function" then
        local rate = tonumber(SafeCall(GetCVar, "assistedCombatIconUpdateRate"))
        if rate then return math.max(0.10, math.min(1, rate)) end
    end
    return 0.10
end

local cadenceTicker = nil
local function SetCadencePolling(enabled)
    if not enabled then
        if cadenceTicker then cadenceTicker:Cancel(); cadenceTicker = nil end
        return
    end
    if cadenceTicker then return end
    cadenceTicker = C_Timer.NewTicker(GetNativeUpdateRate() or 0.10, function()
        if not (InCombatLockdown and InCombatLockdown()) then
            SetCadencePolling(false)
            return
        end
        RefreshNow()
    end)
end

local function InstallCadenceDriver()
    cadenceDriverInstalled = true
    SetCadencePolling(InCombatLockdown and InCombatLockdown())
end

local function IsAssistedCombatButton(button)
    if not button or type(button.action) ~= "number" then return false end
    if not C_ActionBar or type(C_ActionBar.IsAssistedCombatAction) ~= "function" then return false end
    return SafeCall(C_ActionBar.IsAssistedCombatAction, button.action) == true
end

local function HookNativeButton(button)
    -- Disabled to avoid tainting protected Blizzard ActionButton frames; EventRegistry callbacks cover updates.
    return false
end

local function ScanNativeButtons()
    for _, prefix in ipairs(ACTION_BUTTON_PREFIXES) do
        for index = 1, 12 do HookNativeButton(_G[prefix .. index]) end
    end
end

local function InstallCallbacks()
    if callbacksInstalled then return true end
    if not EventRegistry or type(EventRegistry.RegisterCallback) ~= "function" then return false end

    callbacksInstalled = true

    EventRegistry:RegisterCallback("ActionButton.OnAssistedCombatRotationFrameChanged", function(_, button, shown)
        if shown == true then
            HookNativeButton(button)
            RefreshNow()
        end
    end, FastPath)

    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", function(_, button)
        if IsAssistedCombatButton(button) then
            HookNativeButton(button)
            RefreshNow()
        end
    end, FastPath)

    EventRegistry:RegisterCallback("AssistedCombatManager.OnSetActionSpell", function()
        ScanNativeButtons()
        RefreshNow()
    end, FastPath)

    EventRegistry:RegisterCallback("AssistedCombatManager.OnAssistedHighlightSpellChange", function()
        RefreshNow()
    end, FastPath)

    return true
end

local function Initialize()
    WrapViewerRefresh()
    InstallCallbacks()
    InstallCadenceDriver()
    ScanNativeButtons()
    RefreshNow()
end

function FastPath:Refresh()
    Initialize()
end

function FastPath:GetDiagnosticState()
    return {
        managerCallbacksInstalled = callbacksInstalled,
        viewerRefreshChangeGate = refreshWrapped,
        nativeActionButtonDrivers = nativeDriverCount,
        nativeActionButtonPostUpdate = nativeDriverCount > 0,
        independentNativeCadence = cadenceDriverInstalled,
        nativeCadenceRate = GetNativeUpdateRate(),
        effectiveRecommendationGate = true,
        fallbackCombatPollPreserved = true,
        unchangedPollFullRender = false,
        addedPolling = true,
    }
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        SetCadencePolling(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        SetCadencePolling(false)
        RefreshNow()
    else
        Initialize()
    end
end)

C_Timer.After(0, Initialize)
C_Timer.After(0.50, Initialize)
