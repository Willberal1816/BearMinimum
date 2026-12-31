-- Zero-taint Action Bar hiding using SetAlpha() only.
-- Never calls SetFrameRef, Execute, Hide, Show, or statehidden mutations on Blizzard
-- protected action bars or action buttons (prevents MultiBarBottomLeft*:SetShown() taint).


local Runtime = BearMinimum
local Engine = Runtime.ActionBarHideSelection or {}
Runtime.ActionBarHideSelection = Engine

local BARS = {
    { number = 1, frameName = "MainActionBar", mainBar = true },
    { number = 2, frameName = "MultiBarBottomLeft" },
    { number = 3, frameName = "MultiBarBottomRight" },
    { number = 4, frameName = "MultiBarRight" },
    { number = 5, frameName = "MultiBarLeft" },
    { number = 6, frameName = "MultiBar5" },
    { number = 7, frameName = "MultiBar6" },
    { number = 8, frameName = "MultiBar7" },
}

local appliedByBar = {}
local originalBarAlpha = setmetatable({}, { __mode = "k" })
local originalChromeAlpha = setmetatable({}, { __mode = "k" })
local refreshQueued = false
local refreshPending = false
local editModeActive = false
local editModeCallbacksInstalled = false
local mainBarHooksInstalled = false

local SafeCall = BM_SafeCall

local InCombat = BM_InCombat

local function SpecialActionSuspended()
    local boundary = Runtime.TT082SpecialActionBoundary
    return type(boundary) == "table"
        and type(boundary.IsSuspended) == "function"
        and boundary:IsSuspended() == true
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("ActionBarHideSelection", action, fields)
    end
end

local function RefreshShadowDriver()
    local driver = Runtime.TT078ShadowSBADriver
    if type(driver) == "table" and type(driver.Refresh) == "function" then
        driver:Refresh()
    end
end

local function MasterEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function ReadEditModeActive()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" and SafeCall(manager.IsEditModeActive, manager) == true then return true end
    return manager.editModeActive == true
end

local function EditModeOpen()
    if editModeCallbacksInstalled then return editModeActive == true end
    return ReadEditModeActive()
end

local function GetDB()
    local root = BM_InitDB and BM_InitDB() or (BM_DB and BM_DB())
    if not root then return nil end
    root.actionBars = root.actionBars or {}
    local db = root.actionBars
    db.hiddenBars = type(db.hiddenBars) == "table" and db.hiddenBars or {}
    for number = 1, 8 do db.hiddenBars[number] = db.hiddenBars[number] == true end
    return db
end

local function GetSpec(number)
    number = tonumber(number)
    if not number or number < 1 or number > #BARS then return nil end
    return BARS[number]
end

local function GetFrame(spec)
    return spec and _G[spec.frameName] or nil
end

local function EnumerateMainBarDividers(bar)
    local frames = {}
    local seen = {}
    for _, poolName in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
        local pool = bar and bar[poolName]
        if pool and type(pool.EnumerateActive) == "function" then
            for divider in pool:EnumerateActive() do
                if divider and not seen[divider] then
                    seen[divider] = true
                    frames[#frames + 1] = divider
                end
            end
        end
    end
    return frames
end

local function SetRegionAlpha(region, hidden, store)
    if not region or type(region.SetAlpha) ~= "function" then return end
    if hidden then
        if store[region] == nil and type(region.GetAlpha) == "function" then
            local a = SafeCall(region.GetAlpha, region)
            store[region] = (type(a) == "number" and a > 0) and a or 1
        end
        SafeCall(region.SetAlpha, region, 0)
    else
        local restore = store[region]
        if restore == nil then return end
        SafeCall(region.SetAlpha, region, restore)
        store[region] = nil
    end
end

local function ApplyMainBarChromeAlpha(bar, hidden)
    if not bar then return end
    SetRegionAlpha(bar.BorderArt, hidden, originalChromeAlpha)
    SetRegionAlpha(bar.EndCaps, hidden, originalChromeAlpha)
    SetRegionAlpha(bar.ActionBarPageNumber, hidden, originalChromeAlpha)
    for _, divider in ipairs(EnumerateMainBarDividers(bar)) do
        SetRegionAlpha(divider, hidden, originalChromeAlpha)
    end
end

local originalButtonMouse = {}

local function SetBarButtonsMouse(spec, bar, hidden)
    -- fix: never call EnableMouse() on protected Blizzard action bars or ActionButton1..12.
    if true then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if bar and type(bar.EnableMouse) == "function" then
        if hidden then
            if originalButtonMouse[bar] == nil and type(bar.IsMouseEnabled) == "function" then
                originalButtonMouse[bar] = SafeCall(bar.IsMouseEnabled, bar) == true
            end
            SafeCall(bar.EnableMouse, bar, false)
        elseif originalButtonMouse[bar] ~= nil then
            SafeCall(bar.EnableMouse, bar, originalButtonMouse[bar])
            originalButtonMouse[bar] = nil
        end
    end
    local prefix = (spec.mainBar and "ActionButton") or (spec.frameName and (spec.frameName .. "Button"))
    if not prefix then return end
    for i = 1, 12 do
        local btn = _G[prefix .. i]
        if btn and type(btn.EnableMouse) == "function" then
            if hidden then
                if originalButtonMouse[btn] == nil and type(btn.IsMouseEnabled) == "function" then
                    originalButtonMouse[btn] = SafeCall(btn.IsMouseEnabled, btn) == true
                end
                SafeCall(btn.EnableMouse, btn, false)
            elseif originalButtonMouse[btn] ~= nil then
                -- fix: never call EnableMouse() on protected action buttons
                originalButtonMouse[btn] = nil
            end
        end
    end
end

local function ApplyBar(spec, hidden)
    local bar = GetFrame(spec)
    if not bar or type(bar.SetAlpha) ~= "function" then return false, "bar_unavailable" end

    SetRegionAlpha(bar, hidden, originalBarAlpha)
    -- fix: disabled SetBarButtonsMouse to prevent EnableMouse() taint on MultiBarBottomLeftButton*:SetShown() in combat
    if spec.mainBar then
        ApplyMainBarChromeAlpha(bar, hidden)
    end
    return true
end

local function EffectiveHidden(number, db)
    return MasterEnabled() and not EditModeOpen() and db.hiddenBars[number] == true
end

local hoverTicker = nil
local lastHoverAlpha = {}

local function StopHoverTicker()
    if hoverTicker and type(hoverTicker.Cancel) == "function" then
        hoverTicker:Cancel()
    end
    hoverTicker = nil
    for k in pairs(lastHoverAlpha) do lastHoverAlpha[k] = nil end
end

local function IsBarAreaHovered(spec, bar)
    if not bar then return false end
    if type(bar.IsMouseOver) == "function" and bar:IsMouseOver() then return true end
    local prefix = spec.mainBar and "ActionButton" or (spec.frameName .. "Button")
    for i = 1, 12 do
        local btn = _G[prefix .. i]
        if btn and type(btn.IsShown) == "function" and btn:IsShown()
            and type(btn.IsMouseOver) == "function" and btn:IsMouseOver() then
            return true
        end
    end
    return false
end

local function UpdateHoverAlpha()
    if SpecialActionSuspended() or InCombat() then return end
    local db = GetDB()
    if not db or not MasterEnabled() or EditModeOpen() then
        StopHoverTicker()
        return
    end
    local activeCount = 0
    local anyHovered = false
    for _, spec in ipairs(BARS) do
        if db.hiddenBars[spec.number] == true then
            activeCount = activeCount + 1
            if not anyHovered then
                local bar = GetFrame(spec)
                if bar and IsBarAreaHovered(spec, bar) then anyHovered = true end
            end
        end
    end
    if activeCount == 0 then StopHoverTicker(); return end
    local shouldHide = not anyHovered
    for _, spec in ipairs(BARS) do
        if db.hiddenBars[spec.number] == true and lastHoverAlpha[spec.number] ~= shouldHide then
            lastHoverAlpha[spec.number] = shouldHide
            ApplyBar(spec, shouldHide)
        end
    end
end

local function StartHoverTicker()
    if hoverTicker or not (C_Timer and C_Timer.NewTicker) then return end
    hoverTicker = C_Timer.NewTicker(0.20, UpdateHoverAlpha)
end

function Engine:Refresh(reason)
    if SpecialActionSuspended() then
        refreshPending = true
        return false
    end
    if InCombat() then
        refreshPending = true
        return false
    end
    refreshPending = false
    local db = GetDB()
    if not db then return false end

    local anySelected = false
    local anyHovered = false
    for _, spec in ipairs(BARS) do
        if EffectiveHidden(spec.number, db) then
            anySelected = true
            local bar = GetFrame(spec)
            if bar and IsBarAreaHovered(spec, bar) then anyHovered = true end
        end
    end
    for _, spec in ipairs(BARS) do
        local selected = EffectiveHidden(spec.number, db)
        local desired = selected and not anyHovered or false
        lastHoverAlpha[spec.number] = desired
        local ok, failure = ApplyBar(spec, desired)
        if ok then
            if appliedByBar[spec.number] ~= desired then
                appliedByBar[spec.number] = desired
                DiagnosticEvent("PRESENTATION_CHANGED", {
                    actionBar = spec.number,
                    hidden = desired,
                    reason = reason,
                    frameAlphaMutation = true,
                    secureButtonStateHidden = false,
                    mainBarSecureMouseDisable = false,
                })
            end
        else
            DiagnosticEvent("PRESENTATION_APPLY_FAILED", {
                actionBar = spec.number,
                hidden = desired,
                reason = failure,
            })
        end
    end

    if anySelected then StartHoverTicker() else StopHoverTicker() end
    RefreshShadowDriver()
    return true
end

local function QueueRefresh(reason)
    if refreshQueued then return end
    refreshQueued = true
    local function run()
        refreshQueued = false
        Engine:Refresh(reason)
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, run) else run() end
end

function Engine:IsBarHidden(number)
    local db = GetDB()
    number = tonumber(number)
    return db and number and db.hiddenBars[number] == true or false
end

function Engine:SetBarHidden(number, enabled)
    local spec = GetSpec(number)
    local db = GetDB()
    if not spec or not db or InCombat() then return false end
    local nextValue = enabled == true
    if db.hiddenBars[spec.number] == nextValue then return true end
    db.hiddenBars[spec.number] = nextValue
    DiagnosticEvent("SETTING_CHANGED", {
        actionBar = spec.number,
        setting = "hidden",
        value = nextValue,
    })
    QueueRefresh("setting")
    return true
end

function Engine:GetHiddenCount()
    local count = 0
    for number = 1, #BARS do if self:IsBarHidden(number) then count = count + 1 end end
    return count
end

function Engine:GetSelectionText()
    local count, only = 0, nil
    for number = 1, #BARS do
        if self:IsBarHidden(number) then count = count + 1; only = number end
    end
    if count == 0 then return "None" end
    if count == 1 then return "Action Bar " .. only end
    return count .. " selected"
end

function Engine:GetDiagnosticState()
    local selected = {}
    local applied = {}
    for number = 1, #BARS do
        selected[number] = self:IsBarHidden(number)
        applied[number] = appliedByBar[number] == true
    end
    return {
        hiddenOnly = true,
        hiddenBars = selected,
        appliedHiddenBars = applied,
        secureRestrictedExecution = false,
        secureButtonStateHidden = false,
        actionBarFramesRemainLogicallyShown = true,
        mainBarSecureMouseDisable = false,
        mainBarChromeSuppression = true,
        editModeRestoresBlizzardOwnership = true,
        frameAlphaMutation = true,
        blizzardEditModeSettingMutation = false,
        wholeBarVisibilityStateDriver = false,
        mousePropagationMutation = false,
        actionButtonScriptHooks = false,
        idlePolling = false,
    }
end

local function InstallEditModeCallbacks()
    if editModeCallbacksInstalled or not EventRegistry or type(EventRegistry.RegisterCallback) ~= "function" then return end
    editModeCallbacksInstalled = true
    editModeActive = ReadEditModeActive()
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        editModeActive = true
        if C_Timer and C_Timer.After then C_Timer.After(0, function() QueueRefresh("edit_mode_enter") end) end
    end, Engine)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        editModeActive = false
        if C_Timer and C_Timer.After then C_Timer.After(0, function() QueueRefresh("edit_mode_exit") end) end
    end, Engine)
end

local function InstallMainBarHooks()
    if mainBarHooksInstalled or type(hooksecurefunc) ~= "function" then return end
    local bar = _G.MainActionBar
    if not bar then return end
    mainBarHooksInstalled = true
    for _, method in ipairs({ "UpdateEndCaps", "UpdateSystemSettingHideBarArt", "UpdateSystemSettingHideBarScrolling" }) do
        if type(bar[method]) == "function" then
            hooksecurefunc(bar, method, function()
                if Engine:IsBarHidden(1) and not EditModeOpen() and C_Timer and C_Timer.After then C_Timer.After(0, function() QueueRefresh("main_bar_chrome") end) end
            end)
        end
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "EDIT_MODE_LAYOUTS_UPDATED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "ADDON_LOADED",
}) do events:RegisterEvent(event) end

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "Blizzard_EditMode" and arg1 ~= "Blizzard_ActionBar" and arg1 ~= "BearMinimum" then return end
    InstallEditModeCallbacks()
    InstallMainBarHooks()
    if event == "PLAYER_REGEN_ENABLED" and refreshPending then refreshPending = false end
    if InCombat() then refreshPending = true else QueueRefresh(event) end
end)

if type(hooksecurefunc) == "function" and type(_G.BM_SetEnabled) == "function" then
    hooksecurefunc("BM_SetEnabled", function()
        if InCombat() then refreshPending = true else QueueRefresh("master_toggle") end
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0.10, function() InstallEditModeCallbacks(); InstallMainBarHooks(); QueueRefresh("startup") end)
    C_Timer.After(1.00, function() InstallEditModeCallbacks(); InstallMainBarHooks(); QueueRefresh("startup_retry") end)
end
