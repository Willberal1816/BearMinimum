-- BearMinimum 2.0.267 / CS-168 retained lifecycle coordination.
-- Coordinate the current BearMinimum UIPanel with PatronPal's Alt Address Book.
-- Navigation routes are owned only by CommunitiesNavigationController.lua;
-- this file reacts to frame/mail lifecycle and never replaces open/toggle functions.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local ADDRESS_BOOK_NAME = "BearMinimumPatronPalAltMailboxPanel"
local CLEARANCE = 8

local scheduled = false
local hookedShell
local hookedAddressBook
local hookedMailFrame

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function CaptureWindowState(shell)
    if not shell or shell.BearMinimumAltMailboxShift267 then return end

    local state = { points = {} }
    if shell.GetNumPoints and shell.GetPoint then
        for index = 1, shell:GetNumPoints() or 0 do
            state.points[#state.points + 1] = { shell:GetPoint(index) }
        end
    end
    if shell.IsClampedToScreen then
        local ok, clamped = pcall(shell.IsClampedToScreen, shell)
        if ok then state.clamped = clamped end
    elseif shell.GetClampedToScreen then
        local ok, clamped = pcall(shell.GetClampedToScreen, shell)
        if ok then state.clamped = clamped end
    end
    state.top = shell.GetTop and shell:GetTop() or nil
    shell.BearMinimumAltMailboxShift267 = state
end

local function RestoreWindowState(shell)
    shell = shell or (_G and _G[SHELL_NAME])
    local state = shell and shell.BearMinimumAltMailboxShift267
    if not state then return end

    shell.BearMinimumAltMailboxShift267 = nil
    if shell.SetClampedToScreen and state.clamped ~= nil then
        pcall(shell.SetClampedToScreen, shell, state.clamped)
    end
    if shell.ClearAllPoints and shell.SetPoint and #state.points > 0 then
        shell:ClearAllPoints()
        for _, point in ipairs(state.points) do
            shell:SetPoint(point[1], point[2], point[3], point[4], point[5])
        end
    end
end

local function ApplyWindowInvariant()
    scheduled = false

    local shell = _G and _G[SHELL_NAME]
    local addressBook = _G and _G[ADDRESS_BOOK_NAME]
    if not (SafeShown(shell) and SafeShown(addressBook)) then
        RestoreWindowState(shell)
        return
    end

    local addressRight = addressBook.GetRight and addressBook:GetRight() or nil
    local shellLeft = shell.GetLeft and shell:GetLeft() or nil
    if not addressRight or not shellLeft then return end

    local targetLeft = math.ceil(addressRight + CLEARANCE)
    local state = shell.BearMinimumAltMailboxShift267
    if not state and shellLeft >= targetLeft then return end

    CaptureWindowState(shell)
    state = shell.BearMinimumAltMailboxShift267
    if not state then return end

    local parentTop = UIParent and UIParent.GetTop and UIParent:GetTop() or nil
    local top = state.top or (shell.GetTop and shell:GetTop()) or nil
    if not parentTop or not top then return end

    if shell.SetClampedToScreen then pcall(shell.SetClampedToScreen, shell, false) end
    shell:ClearAllPoints()
    shell:SetPoint("TOPLEFT", UIParent, "TOPLEFT", targetLeft, top - parentTop)
end

local function ScheduleInvariant()
    if scheduled then return end
    scheduled = true
    C_Timer.After(0, ApplyWindowInvariant)
end

local function HookFrameLifecycle(frame, marker)
    if not frame or frame[marker] or type(frame.HookScript) ~= "function" then return end
    frame[marker] = true
    frame:HookScript("OnShow", ScheduleInvariant)
    frame:HookScript("OnHide", ScheduleInvariant)
    frame:HookScript("OnSizeChanged", ScheduleInvariant)
end

local function EnsureLifecycleHooks()
    local shell = _G and _G[SHELL_NAME]
    if shell and hookedShell ~= shell then
        hookedShell = shell
        HookFrameLifecycle(shell, "BearMinimumAltMailboxLifecycle267")
    end

    local addressBook = _G and _G[ADDRESS_BOOK_NAME]
    if addressBook and hookedAddressBook ~= addressBook then
        hookedAddressBook = addressBook
        HookFrameLifecycle(addressBook, "BearMinimumWindowLifecycle267")
    end

    local mailFrame = _G and _G.MailFrame
    if mailFrame and hookedMailFrame ~= mailFrame then
        hookedMailFrame = mailFrame
        HookFrameLifecycle(mailFrame, "BearMinimumAltMailboxCoordination267")
    end
end

local function ReconcileSoon()
    EnsureLifecycleHooks()
    ScheduleInvariant()
end

local baseMailboxVisibility = _G and _G.CPP_UpdateAltMailboxVisibility
if type(baseMailboxVisibility) == "function" and not _G.BearMinimumAltMailboxVisibilityWrapped267 then
    _G.CPP_UpdateAltMailboxVisibility = function(...)
        local result = baseMailboxVisibility(...)
        ReconcileSoon()
        return result
    end
    _G.BearMinimumAltMailboxVisibilityWrapped267 = true
end

ReconcileSoon()

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("MAIL_SHOW")
eventFrame:RegisterEvent("MAIL_CLOSED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED"
        and addonName ~= "Blizzard_Communities"
        and addonName ~= "Blizzard_MailUI" then
        return
    end
    ReconcileSoon()
end)
