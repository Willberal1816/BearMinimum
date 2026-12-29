-- BearMinimum built-in Visibility owner.
-- These presentation rules follow only the BearMinimum load state and
-- operate on Blizzard root frames rather than protected child buttons.

BearMinimum = BearMinimum or {}

local Visibility = BearMinimum.Visibility or {}
BearMinimum.Visibility = Visibility

local FEATURE_KEY = "visibility"
local applyGeneration = 0
local eventFrame
local eventToastHooked = false
local eventToastShowHooked = false
local bossBannerHooked = false
local splashHooked = false
local rootShowHooks = setmetatable({}, { __mode = "k" })
local rootState = setmetatable({}, { __mode = "k" })
local queueEyeState = setmetatable({}, { __mode = "k" })
local queueEyeHooks = setmetatable({}, { __mode = "k" })
local eventToastState
local bossBannerState

local BAG_ROOT_NAMES = {
    "BagsBar",
    "BagBar",
    "MainMenuBarBagButtons",
    "MainMenuBarBagManager",
}

local MICRO_ROOT_NAMES = {
    "MicroMenu",
    "MicroMenuContainer",
    "MainMenuBarMicroButtons",
}


local managedRoots = {
    bags = {},
    micro = {},
    talking = {},
}

local function IsActive()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function FrameIsProtected(frame)
    if not frame or not frame.IsProtected then return false end
    local ok, protected = pcall(frame.IsProtected, frame)
    return not ok or protected == true
end

local function CanMutate(frame)
    return frame and not FrameIsProtected(frame) and not InCombat()
end

local function SafeShown(frame)
    if not frame or not frame.IsShown then return false end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function SafeAlpha(frame)
    if not frame or not frame.GetAlpha then return 1 end
    local ok, alpha = pcall(frame.GetAlpha, frame)
    return ok and type(alpha) == "number" and alpha or 1
end

local function ResolveTopRoots(names)
    local candidates, ordered = {}, {}
    for _, name in ipairs(names or {}) do
        local frame = _G[name]
        if frame and not candidates[frame] then
            candidates[frame] = true
            ordered[#ordered + 1] = frame
        end
    end

    local roots = {}
    for _, frame in ipairs(ordered) do
        local nested = false
        local parent = frame.GetParent and frame:GetParent() or nil
        local depth = 0
        while parent and depth < 12 do
            if candidates[parent] then
                nested = true
                break
            end
            parent = parent.GetParent and parent:GetParent() or nil
            depth = depth + 1
        end
        if not nested then roots[#roots + 1] = frame end
    end
    return roots
end

local function SaveRootState(frame)
    if not frame or rootState[frame] then return end
    rootState[frame] = {
        alpha = SafeAlpha(frame),
        wasShown = SafeShown(frame),
        hiddenByBearMinimum = false,
    }
end

local function HideRoot(frame)
    if not CanMutate(frame) then return end
    SaveRootState(frame)
    local state = rootState[frame]
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, 0) end
    if SafeShown(frame) and frame.Hide then
        local ok = pcall(frame.Hide, frame)
        if ok then state.hiddenByBearMinimum = true end
    end
end

local function RestoreRoot(frame)
    local state = frame and rootState[frame] or nil
    if not state or not CanMutate(frame) then return end
    if state.hiddenByBearMinimum and state.wasShown and frame.Show then pcall(frame.Show, frame) end
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, state.alpha or 1) end
    rootState[frame] = nil
end

local ScheduleApply

local function EnsureRootShowHook(frame)
    if not frame or rootShowHooks[frame] or not frame.HookScript then return end
    local ok = pcall(frame.HookScript, frame, "OnShow", function()
        if IsActive() and ScheduleApply then ScheduleApply(0) end
    end)
    if ok then rootShowHooks[frame] = true end
end

local function ReconcileCategory(category, roots)
    local managed = managedRoots[category]
    local active = {}
    for _, frame in ipairs(roots or {}) do
        active[frame] = true
        EnsureRootShowHook(frame)
    end
    for frame in pairs(managed) do
        if not active[frame] then
            RestoreRoot(frame)
            managed[frame] = nil
        end
    end
    for frame in pairs(active) do managed[frame] = true end
end

local function ApplyCategory(category, names)
    local roots = ResolveTopRoots(names)
    ReconcileCategory(category, roots)
    for frame in pairs(managedRoots[category]) do HideRoot(frame) end
end

local function RestoreCategory(category)
    for frame in pairs(managedRoots[category]) do
        RestoreRoot(frame)
        managedRoots[category][frame] = nil
    end
end

local function GetDungeonEye()
    return _G.QueueStatusButton or _G.MiniMapLFGFrame or _G.LFGMinimapFrame or _G.MiniMapInstanceDifficulty
end

local function SaveQueueEyeState(button)
    if not button or queueEyeState[button] then return end
    local state = { parent = button.GetParent and button:GetParent() or nil, points = {} }
    if button.GetNumPoints and button.GetPoint then
        local ok, count = pcall(button.GetNumPoints, button)
        if ok and type(count) == "number" then
            for index = 1, count do
                local pointOK, point, relativeTo, relativePoint, x, y = pcall(button.GetPoint, button, index)
                if pointOK and point then state.points[#state.points + 1] = { point, relativeTo, relativePoint, x, y } end
            end
        end
    end
    if button.GetFrameStrata then
        local ok, value = pcall(button.GetFrameStrata, button)
        if ok then state.strata = value end
    end
    if button.GetFrameLevel then
        local ok, value = pcall(button.GetFrameLevel, button)
        if ok then state.level = value end
    end
    if button.IsClampedToScreen then
        local ok, value = pcall(button.IsClampedToScreen, button)
        if ok then state.clamped = value end
    end
    queueEyeState[button] = state
end

local function PositionDungeonEye(button)
    if not IsActive() then return end
    button = button or GetDungeonEye()
    local anchor = _G.Minimap or _G.MinimapCluster or UIParent
    local parent = _G.MinimapCluster or UIParent
    if not button or not anchor or not parent or not CanMutate(button) then return end
    if button.IsShown and not SafeShown(button) then return end
    if not button.SetParent or not button.ClearAllPoints or not button.SetPoint then return end

    SaveQueueEyeState(button)
    local radius = 78
    if anchor.GetWidth and anchor.GetHeight then
        local ok, width, height = pcall(function()
            return tonumber(anchor:GetWidth()) or 0, tonumber(anchor:GetHeight()) or 0
        end)
        if ok then
            local size = math.max(width or 0, height or 0)
            if size > 0 then radius = (size * 0.5) + 8 end
        end
    end

    pcall(button.SetParent, button, parent)
    pcall(button.ClearAllPoints, button)
    pcall(button.SetPoint, button, "CENTER", anchor, "CENTER", -(radius + 34), -56)
    if button.SetFrameStrata then pcall(button.SetFrameStrata, button, "HIGH") end
    if button.SetFrameLevel and parent.GetFrameLevel then
        local ok, level = pcall(parent.GetFrameLevel, parent)
        if ok then pcall(button.SetFrameLevel, button, (level or 0) + 20) end
    end
    if button.SetClampedToScreen then pcall(button.SetClampedToScreen, button, true) end
end

local function EnsureDungeonEyeAnchored()
    local button = GetDungeonEye()
    if not button or FrameIsProtected(button) or InCombat() then return end
    if not queueEyeHooks[button] and button.HookScript then
        local ok = pcall(button.HookScript, button, "OnShow", function(self)
            if IsActive() then PositionDungeonEye(self) end
        end)
        if ok then queueEyeHooks[button] = true end
    end
    PositionDungeonEye(button)
end

local function RestoreDungeonEyes()
    if InCombat() then return end
    for button, state in pairs(queueEyeState) do
        if button and not FrameIsProtected(button) then
            if state.parent and button.SetParent then pcall(button.SetParent, button, state.parent) end
            if button.ClearAllPoints then pcall(button.ClearAllPoints, button) end
            if button.SetPoint then
                for _, point in ipairs(state.points or {}) do
                    pcall(button.SetPoint, button, point[1], point[2], point[3], point[4], point[5])
                end
            end
            if state.strata and button.SetFrameStrata then pcall(button.SetFrameStrata, button, state.strata) end
            if type(state.level) == "number" and button.SetFrameLevel then pcall(button.SetFrameLevel, button, state.level) end
            if state.clamped ~= nil and button.SetClampedToScreen then pcall(button.SetClampedToScreen, button, state.clamped) end
            queueEyeState[button] = nil
        end
    end
end

local function ApplyTalkingHead()
    local frame = _G.TalkingHeadFrame
    ReconcileCategory("talking", frame and { frame } or {})
    HideRoot(frame)
    if frame and frame.CloseImmediately then pcall(frame.CloseImmediately, frame) end
    if frame and frame.MainFrame and CanMutate(frame.MainFrame) and frame.MainFrame.Hide then
        pcall(frame.MainFrame.Hide, frame.MainFrame)
    end
end

local function SaveEventToastState(frame)
    if eventToastState or not frame then return end
    eventToastState = { alpha = SafeAlpha(frame) }
    if frame.IsMouseEnabled then
        local ok, enabled = pcall(frame.IsMouseEnabled, frame)
        if ok then eventToastState.mouse = enabled end
    end
end

local function ApplyEventToastSuppression()
    local frame = _G.EventToastManagerFrame
    if not frame or not CanMutate(frame) then return end
    SaveEventToastState(frame)
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, 0) end
    if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end
end

local function RestoreEventToast()
    local frame = _G.EventToastManagerFrame
    if not frame or not eventToastState or not CanMutate(frame) then return end
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, eventToastState.alpha or 1) end
    if frame.EnableMouse and eventToastState.mouse ~= nil then pcall(frame.EnableMouse, frame, eventToastState.mouse) end
    eventToastState = nil
end

local function EnsureEventToastHook()
    if eventToastHooked then return end
    local mixin = _G.EventToastManagerFrameMixin
    if not hooksecurefunc or not mixin or type(mixin.DisplayToast) ~= "function" then return end
    hooksecurefunc(mixin, "DisplayToast", function(self)
        if self == _G.EventToastManagerFrame and IsActive() then
            ApplyEventToastSuppression()
            if C_Timer and C_Timer.After then C_Timer.After(0, ApplyEventToastSuppression) end
        end
    end)
    eventToastHooked = true
end

local function EnsureEventToastOnShowHook()
    if eventToastShowHooked then return end
    local frame = _G.EventToastManagerFrame
    if not frame or type(frame.HookScript) ~= "function" then return end
    frame:HookScript("OnShow", function()
        if IsActive() then
            ApplyEventToastSuppression()
            if C_Timer and C_Timer.After then C_Timer.After(0, ApplyEventToastSuppression) end
        end
    end)
    eventToastShowHooked = true
end

local function SaveBossBannerState(frame)
    if bossBannerState or not frame then return end
    bossBannerState = { alpha = SafeAlpha(frame) }
    if frame.IsMouseEnabled then
        local ok, enabled = pcall(frame.IsMouseEnabled, frame)
        if ok then bossBannerState.mouse = enabled end
    end
end

local function ApplyBossBannerSuppression()
    local frame = _G.BossBanner
    if not frame or not CanMutate(frame) then return end
    SaveBossBannerState(frame)
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, 0) end
    if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end
end

local function RestoreBossBanner()
    local frame = _G.BossBanner
    if not frame or not bossBannerState or not CanMutate(frame) then return end
    if frame.SetAlpha then pcall(frame.SetAlpha, frame, bossBannerState.alpha or 1) end
    if frame.EnableMouse and bossBannerState.mouse ~= nil then pcall(frame.EnableMouse, frame, bossBannerState.mouse) end
    bossBannerState = nil
end

local function EnsureBossBannerHook()
    if bossBannerHooked then return end
    local frame = _G.BossBanner
    if not frame then return end
    if type(frame.HookScript) == "function" then
        frame:HookScript("OnShow", function()
            if IsActive() then
                ApplyBossBannerSuppression()
                if C_Timer and C_Timer.After then C_Timer.After(0, ApplyBossBannerSuppression) end
            end
        end)
    end
    if hooksecurefunc and type(frame.PlayBanner) == "function" then
        hooksecurefunc(frame, "PlayBanner", function()
            if IsActive() then
                ApplyBossBannerSuppression()
                if C_Timer and C_Timer.After then C_Timer.After(0, ApplyBossBannerSuppression) end
            end
        end)
    end
    bossBannerHooked = true
end

local function ApplySplashSuppression()
    local frame = _G.SplashFrame
    if not frame then return end
    if not splashHooked and type(frame.HookScript) == "function" then
        splashHooked = true
        frame:HookScript("OnShow", function(self)
            if IsActive() and (not InCombatLockdown or not InCombatLockdown()) and self.Hide then
                pcall(self.Hide, self)
            end
        end)
    end
    if frame.IsShown and frame:IsShown() and (not InCombatLockdown or not InCombatLockdown()) and frame.Hide then
        pcall(frame.Hide, frame)
    end
end

local function SkipCinematic()
    if not IsActive() then return end
    local cinematicActive = _G.CinematicFrame and SafeShown(_G.CinematicFrame)
    local movieActive = _G.MovieFrame and SafeShown(_G.MovieFrame)
    if cinematicActive then
        if _G.CinematicFrame_CancelCinematic then pcall(_G.CinematicFrame_CancelCinematic)
        elseif _G.StopCinematic then pcall(_G.StopCinematic) end
    end
    if movieActive and _G.MovieFrame then
        if _G.MovieFrame.StopMovie then pcall(_G.MovieFrame.StopMovie, _G.MovieFrame) end
        if _G.MovieFrame.Hide then pcall(_G.MovieFrame.Hide, _G.MovieFrame) end
    end
end

local function RestoreEverything()
    RestoreCategory("bags")
    RestoreCategory("micro")
    RestoreCategory("talking")
    RestoreDungeonEyes()
    RestoreEventToast()
    RestoreBossBanner()
end

local function ApplyVisibility()
    if not IsActive() then
        RestoreEverything()
        return
    end
    ApplyCategory("bags", BAG_ROOT_NAMES)
    ApplyCategory("micro", MICRO_ROOT_NAMES)
    EnsureDungeonEyeAnchored()
    ApplyTalkingHead()
    EnsureEventToastHook()
    EnsureEventToastOnShowHook()
    ApplyEventToastSuppression()
    EnsureBossBannerHook()
    ApplyBossBannerSuppression()
    ApplySplashSuppression()
end

ScheduleApply = function(delay)
    applyGeneration = applyGeneration + 1
    local generation = applyGeneration
    local function run()
        if generation == applyGeneration then ApplyVisibility() end
    end
    if delay and delay > 0 and C_Timer and C_Timer.After then C_Timer.After(delay, run) else run() end
end

local function EnsureEvents()
    if eventFrame or not CreateFrame then return end
    eventFrame = CreateFrame("Frame")
    for _, event in ipairs({
        "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_LOADED",
        "TALKINGHEAD_REQUESTED", "LFG_UPDATE", "LFG_QUEUE_STATUS_UPDATE",
        "UPDATE_BATTLEFIELD_STATUS", "CINEMATIC_START", "PLAY_MOVIE",
    }) do eventFrame:RegisterEvent(event) end
    eventFrame:SetScript("OnEvent", function(_, event)
            if event == "CINEMATIC_START" or event == "PLAY_MOVIE" then
            SkipCinematic()
            return
        end
        if not IsActive() then return end
        EnsureEventToastHook()
        EnsureEventToastOnShowHook()
        EnsureBossBannerHook()
        ScheduleApply(0)
        ScheduleApply(0.25)
        ScheduleApply(1.25)
    end)
end

function Visibility:Enable()
    EnsureEvents()
    EnsureEventToastHook()
    EnsureEventToastOnShowHook()
    EnsureBossBannerHook()
    ScheduleApply(0)
    ScheduleApply(0.25)
end

function Visibility:Disable()
    applyGeneration = applyGeneration + 1
    RestoreEverything()
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Visibility",
        defaultEnabled = true,
        alwaysOn = true,
        enable = function() Visibility:Enable() end,
        disable = function() Visibility:Disable() end,
    })
end
