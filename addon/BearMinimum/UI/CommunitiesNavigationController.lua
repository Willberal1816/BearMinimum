-- BearMinimum durable Guild/Whispers navigation and shell lifecycle owner.
-- CS-173 removes the migration-era first-open bootstrap: shell, tabs, and pages
-- are now constructed through direct durable builder APIs.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local REAL_FRAME_NAME = "CommunitiesFrame"
local OVERLAY_NAME = "BearMinimumCommunitiesBlizzardTabOverlay"
local PANEL_ATTRIBUTES = { area = "left", pushable = 1, whileDead = 1 }
local TAB_ORDER = {
    "messages", "orderscout", "spamguard", "briskreply", "benchlist", "analytics", "help",
}
local CUSTOM_KEYS = { benchlist = true, analytics = true, help = true }

local nativeToggleGuild = _G.ToggleGuildFrame
local Unpack = unpack or (table and table.unpack)
local ownerScripts = {}
local nativeGuildTogglePending = false
local reconcileGeneration = 0
local guardBusy = false
local displayHooksInstalled = false

local Trim = BM_Trim

local function GetShell()
    return _G[SHELL_NAME]
end

local function GetNativeGuildFrame()
    return _G[REAL_FRAME_NAME]
end

local function SetShown(object, shown)
    if not object then return end
    if object.SetShown then object:SetShown(shown and true or false)
    elseif shown and object.Show then object:Show()
    elseif not shown and object.Hide then object:Hide() end
end

local function ActiveKey(shell)
    local key = shell and shell.BearMinimumActiveWhispersView or "messages"
    for _, valid in ipairs(TAB_ORDER) do if key == valid then return key end end
    return "messages"
end

local function RemoveShellFromSpecialFrames()
    if type(UISpecialFrames) ~= "table" then return end
    for index = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[index] == SHELL_NAME then table.remove(UISpecialFrames, index) end
    end
end

local function EnsureNativeShellPanel(shell)
    if not shell then return false end
    local registered = UIPanelWindows and UIPanelWindows[SHELL_NAME] ~= nil
    if not registered then
        if type(RegisterUIPanel) == "function" then
            local ok = pcall(RegisterUIPanel, shell, PANEL_ATTRIBUTES)
            registered = ok and UIPanelWindows and UIPanelWindows[SHELL_NAME] ~= nil
        elseif UIPanelWindows then
            UIPanelWindows[SHELL_NAME] = PANEL_ATTRIBUTES
            registered = true
        end
    end
    if not registered then return false end

    if shell.SetAttribute then
        shell:SetAttribute("UIPanelLayout-defined", true)
        shell:SetAttribute("UIPanelLayout-enabled", true)
        shell:SetAttribute("UIPanelLayout-area", "left")
        shell:SetAttribute("UIPanelLayout-pushable", 1)
        shell:SetAttribute("UIPanelLayout-whileDead", true)
        shell:SetAttribute("UIPanelLayout-allowOtherPanels", nil)
    end
    if type(SetUIPanelAttribute) == "function" then
        pcall(SetUIPanelAttribute, shell, "area", "left")
        pcall(SetUIPanelAttribute, shell, "pushable", 1)
        pcall(SetUIPanelAttribute, shell, "whileDead", 1)
        pcall(SetUIPanelAttribute, shell, "allowOtherPanels", nil)
    end
    RemoveShellFromSpecialFrames()
    shell.BearMinimumNavigationControllerActive = true
    shell.BearMinimumNativePanelLifecycle227 = true
    return true
end

local function ShowShellPanel(shell)
    if not shell then return false end
    if InCombatLockdown and InCombatLockdown() then
        if shell.Show then shell:Show() end
        return shell.IsShown and shell:IsShown() or false
    end
    if EnsureNativeShellPanel(shell) and type(ShowUIPanel) == "function" then
        local ok = pcall(ShowUIPanel, shell)
        if ok and shell.IsShown and shell:IsShown() then return true end
    end
    if shell.Show then shell:Show() end
    return shell.IsShown and shell:IsShown() or false
end

local function HideShellPanel(shell)
    if not shell then return false end
    if InCombatLockdown and InCombatLockdown() then
        if shell.Hide then shell:Hide() end
        return shell.IsShown and not shell:IsShown() or true
    end
    if EnsureNativeShellPanel(shell) and type(HideUIPanel) == "function" then
        local ok = pcall(HideUIPanel, shell)
        if ok and shell.IsShown and not shell:IsShown() then return true end
    end
    if shell.Hide then shell:Hide() end
    return shell.IsShown and not shell:IsShown() or true
end

local function SetWhispersLabel(tab)
    if not tab then return end
    if tab.SetText then tab:SetText("Whispers") end
    if tab.GetWidth and tab.SetWidth and (tab:GetWidth() or 0) < 84 then tab:SetWidth(84) end
end

local function NormalizeSelectorLabels()
    local shell = GetShell()
    if shell and shell.BearMinimumGuildChatTabs then SetWhispersLabel(shell.BearMinimumGuildChatTabs.Chat) end
    local overlay = _G[OVERLAY_NAME]
    if overlay then SetWhispersLabel(overlay.Chat) end
    SetWhispersLabel(_G.BearMinimumCommunitiesChatTab)
    SetWhispersLabel(_G.BearMinimumCommunitiesBlizzardChatTab)
end

local function SetSelectorState(active)
    local shell = GetShell()
    local overlay = _G[OVERLAY_NAME]
    local function ApplyPair(pair)
        if not pair then return end
        if active == "whispers" then
            if pair.Guild and PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(pair.Guild) end
            if pair.Chat and PanelTemplates_SelectTab then PanelTemplates_SelectTab(pair.Chat) end
        elseif active == "guild" then
            if pair.Guild and PanelTemplates_SelectTab then PanelTemplates_SelectTab(pair.Guild) end
            if pair.Chat and PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(pair.Chat) end
        end
    end
    ApplyPair(shell and shell.BearMinimumGuildChatTabs)
    ApplyPair(overlay)
    NormalizeSelectorLabels()
end

local function CopyFrameGeometry(source, target)
    if not (source and target) then return end
    if source.GetScale and target.SetScale then
        local scale = source:GetScale()
        if scale and scale > 0 then target:SetScale(scale) end
    end
    if source.GetWidth and source.GetHeight and target.SetSize then
        local width, height = source:GetWidth(), source:GetHeight()
        if width and width > 0 and height and height > 0 then target:SetSize(width, height) end
    end
    if not (source.GetNumPoints and source.GetPoint and target.ClearAllPoints and target.SetPoint) then return end
    local points = {}
    for index = 1, source:GetNumPoints() or 0 do
        local point, relativeTo, relativePoint, xOffset, yOffset = source:GetPoint(index)
        points[#points + 1] = {
            point = point,
            relativeTo = relativeTo == source and UIParent or relativeTo,
            relativePoint = relativePoint or point,
            xOffset = xOffset or 0,
            yOffset = yOffset or 0,
        }
    end
    if #points == 0 then return end
    target:ClearAllPoints()
    for _, info in ipairs(points) do
        target:SetPoint(info.point, info.relativeTo or UIParent, info.relativePoint, info.xOffset, info.yOffset)
    end
end

local function IsGuildFrameMinimized(realFrame)
    if not realFrame then return false end
    if realFrame.GetDisplayMode and COMMUNITIES_FRAME_DISPLAY_MODES then
        local ok, displayMode = pcall(realFrame.GetDisplayMode, realFrame)
        if ok and displayMode == COMMUNITIES_FRAME_DISPLAY_MODES.MINIMIZED then return true end
    end
    return realFrame.GetWidth and (realFrame:GetWidth() or 814) < 500 or false
end

local function SetShellDisplayMode(shell, minimized)
    if not shell then return false end
    minimized = minimized == true
    if type(BearMinimum_ApplyCommunitiesDisplayMode) == "function" then
        BearMinimum_ApplyCommunitiesDisplayMode(shell, minimized)
        return (shell.BearMinimumCommunitiesMinimized == true) == minimized
    end
    local controls = shell.MaximizeMinimizeFrame
    local button = controls and (minimized and controls.MinimizeButton or controls.MaximizeButton)
    if button and button.Click then button:Click() end
    return (shell.BearMinimumCommunitiesMinimized == true) == minimized
end

local function FixTabIcons(shell)
    local active = ActiveKey(shell)
    for key, button in pairs(shell and shell.BearMinimumWhispersModuleTabs or {}) do
        if button and button.SetChecked then button:SetChecked(key == active) end
        local icon = button and button.Icon
        if icon then
            if icon.SetDrawLayer then icon:SetDrawLayer("OVERLAY", 7) end
            if icon.SetAlpha then icon:SetAlpha(1) end
            icon:Show()
        end
    end
end

local NavigationSupport = _G.BearMinimumCommunitiesNavigationSupport

local function RetireLegacyWindow()
    if type(BearMinimum_RetireLegacyCommunitiesWindow) == "function" then
        BearMinimum_RetireLegacyCommunitiesWindow()
        return
    end
    local legacy = _G.BearMinimumOrderScoutLeadsWindow
    if legacy and legacy.Hide then legacy:Hide() end
end

local function GetPageSurface(shell, key)
    if not shell then return nil end
    if key == "messages" then return shell.BearMinimumChatPane end
    if key == "orderscout" then return shell.BearMinimumOrderScoutView end
    if key == "spamguard" then return shell.BearMinimumSpamGuardView200 end
    if key == "briskreply" then return shell.BearMinimumBriskReplyView200 end
    if CUSTOM_KEYS[key] then
        if type(BearMinimum_GetPrimaryWhispersPage) == "function" then
            local view = BearMinimum_GetPrimaryWhispersPage(key)
            if view then return view end
        end
        return shell.BearMinimumPrimaryPages173 and shell.BearMinimumPrimaryPages173[key] or nil
    end
    return nil
end

local function FrameAllowed(expectedKey, requireExpanded)
    local shell = GetShell()
    if not shell or not shell:IsShown() then return false end
    if ActiveKey(shell) ~= expectedKey then return false end
    if requireExpanded and shell.BearMinimumCommunitiesMinimized == true then return false end
    return true
end

local function GuardFrame(frame, expectedKey, requireExpanded)
    if not (frame and frame.HookScript) then return end
    frame.BearMinimumNavigationGuards = frame.BearMinimumNavigationGuards or {}
    local guardKey = tostring(expectedKey) .. ":" .. tostring(requireExpanded == true)
    if frame.BearMinimumNavigationGuards[guardKey] then return end
    frame.BearMinimumNavigationGuards[guardKey] = true
    frame:HookScript("OnShow", function(self)
        if guardBusy or FrameAllowed(expectedKey, requireExpanded) then return end
        guardBusy = true
        self:Hide()
        guardBusy = false
    end)
end

local function InstallGuards(shell)
    for _, frame in ipairs({
        shell and shell.BearMinimumCommunitiesListPane,
        shell and shell.BearMinimumCommunitiesListScrollBar,
        shell and shell.BearMinimumMemberListPane,
        shell and shell.BearMinimumMemberListScrollBar,
        shell and shell.BearMinimumCommunitiesMemberScrollBar,
    }) do GuardFrame(frame, "messages", true) end
    GuardFrame(shell and shell.BearMinimumChatPane, "messages", false)
    GuardFrame(shell and shell.BearMinimumOrderScoutView, "orderscout", false)
    GuardFrame(shell and shell.BearMinimumSpamGuardView200, "spamguard", false)
    GuardFrame(shell and shell.BearMinimumBriskReplyView200, "briskreply", false)
    for _, key in ipairs({ "benchlist", "analytics", "help" }) do GuardFrame(GetPageSurface(shell, key), key, false) end
    GuardFrame(_G.BearMinimumCommunitiesBriskReplyMenu, "messages", false)
end

local function ApplyNonMessagesReference(shell, refreshContent)
    local apply = _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation
    if type(apply) == "function" then apply(shell or GetShell(), refreshContent == true) end
end

local function Reconcile(shell)
    shell = shell or GetShell()
    if not shell then return end
    local key = ActiveKey(shell)
    local minimized = shell.BearMinimumCommunitiesMinimized == true
    local messages = key == "messages"
    local expandedMessages = messages and not minimized

    SetShown(shell.BearMinimumCommunitiesListPane, expandedMessages)
    SetShown(shell.BearMinimumCommunitiesListScrollBar, expandedMessages)
    SetShown(shell.BearMinimumMemberListPane, expandedMessages)
    SetShown(shell.BearMinimumMemberListScrollBar, expandedMessages)
    SetShown(shell.BearMinimumCommunitiesMemberScrollBar, expandedMessages)
    SetShown(shell.BearMinimumChatPane, messages)

    local native = shell.BearMinimumNativeSplitStatusControls
    if native then
        SetShown(native.presence, expandedMessages)
        SetShown(native.crafting, expandedMessages)
    end
    local old = shell.BearMinimumSplitStatusControls
    if old then
        SetShown(old.presence, false)
        SetShown(old.crafting, false)
        SetShown(old.presenceLabel, false)
        SetShown(old.craftingLabel, false)
    end
    local labels = shell.BearMinimumStatusDescriptorLabels
    if labels then
        SetShown(labels.presence, expandedMessages)
        SetShown(labels.crafting, expandedMessages)
    end
    local footer = shell.BearMinimumWhispersFooterControls
    if footer then
        SetShown(footer.briskReply, expandedMessages)
        SetShown(footer.addFriend, expandedMessages)
    end

    for _, pageKey in ipairs({ "orderscout", "spamguard", "briskreply", "benchlist", "analytics", "help" }) do
        SetShown(GetPageSurface(shell, pageKey), key == pageKey)
    end

    local header = shell.BearMinimumNonMessagesHeader138 or shell.BearMinimumSpamGuardHeader129
    SetShown(header, not messages)
    SetShown(shell.BearMinimumSpamGuardHeader124, false)
    if key ~= "messages" then SetShown(_G.BearMinimumCommunitiesBriskReplyMenu, false) end

    RetireLegacyWindow()
    FixTabIcons(shell)
    if type(BearMinimum_ApplyCommunitiesBranding) == "function" then BearMinimum_ApplyCommunitiesBranding(shell) end
    if NavigationSupport and NavigationSupport.AttachFooterMenu then NavigationSupport.AttachFooterMenu(shell) end
    InstallGuards(shell)
    if NavigationSupport and NavigationSupport.RefreshCompactControls then NavigationSupport.RefreshCompactControls(shell, key) end
end

local function ReassertOwnerScripts(shell)
    if not (shell and shell.BearMinimumWhispersModuleTabs) then return end
    for _, key in ipairs(TAB_ORDER) do
        local button = shell.BearMinimumWhispersModuleTabs[key]
        local script = ownerScripts[key]
        if button and script and button:GetScript("OnClick") ~= script then button:SetScript("OnClick", script) end
    end
end

local function ScheduleReconcile(expectedGeneration, remaining)
    if remaining <= 0 or not (C_Timer and type(C_Timer.After) == "function") then return end
    C_Timer.After(0, function()
        if expectedGeneration ~= reconcileGeneration then return end
        local shell = GetShell()
        if not shell then return end
        ReassertOwnerScripts(shell)
        Reconcile(shell)
        ApplyNonMessagesReference(shell, false)
        ScheduleReconcile(expectedGeneration, remaining - 1)
    end)
end

local function EnsurePage(shell, key)
    local ready = GetPageSurface(shell, key)
    if ready then return ready, true end
    local view
    if key == "orderscout" and type(BearMinimum_EnsureOrderScoutPage) == "function" then
        view = BearMinimum_EnsureOrderScoutPage()
    elseif key == "spamguard" and type(BearMinimum_EnsureDirectSpamGuardView200) == "function" then
        view = BearMinimum_EnsureDirectSpamGuardView200()
    elseif key == "briskreply" and type(BearMinimum_EnsureDirectBriskReplyView200) == "function" then
        view = BearMinimum_EnsureDirectBriskReplyView200()
    elseif CUSTOM_KEYS[key] and type(BearMinimum_EnsurePrimaryWhispersPage) == "function" then
        view = BearMinimum_EnsurePrimaryWhispersPage(key)
    end
    view = view or GetPageSurface(shell, key)
    if view then GuardFrame(view, key, false) end
    return view, false
end

local function ActivateView(key, customerName)
    local shell = GetShell()
    if not shell then return false end
    if key ~= "messages" and shell.BearMinimumCommunitiesMinimized == true then SetShellDisplayMode(shell, false) end

    if key == "messages" then
        shell.BearMinimumActiveWhispersView = "messages"
        local target = Trim(customerName)
        if target ~= "" then
            shell.BearMinimumMessagesActiveCustomer = target
            shell.BearMinimumMessagesExplicitTarget = true
        end
        if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
    else
        local view, alreadyReady = EnsurePage(shell, key)
        if not view then return false end
        shell.BearMinimumActiveWhispersView = key
        SetShown(view, true)
        if type(view.Refresh) == "function" then view.Refresh() end
        ApplyNonMessagesReference(shell, alreadyReady)
    end

    reconcileGeneration = reconcileGeneration + 1
    local generation = reconcileGeneration
    ReassertOwnerScripts(shell)
    Reconcile(shell)
    ApplyNonMessagesReference(shell, false)
    ScheduleReconcile(generation, 2)
    return true
end

local function InstallOwnerScripts(shell)
    local tabs = shell and shell.BearMinimumWhispersModuleTabs
    if not tabs then return false end
    for _, key in ipairs(TAB_ORDER) do
        local button = tabs[key]
        if not button or type(button.SetScript) ~= "function" then return false end
        if not ownerScripts[key] then
            ownerScripts[key] = function(self)
                if SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
                ActivateView(key)
                if self and self.SetChecked then self:SetChecked(true) end
            end
        end
        button:SetScript("OnClick", ownerScripts[key])
        if button.SetEnabled then button:SetEnabled(true) end
        button.BearMinimumNavigationOwner = true
    end
    return true
end

local function InstallNativeCloseOwner(shell)
    local close = shell and (shell.CloseButton or shell.closeButton)
    if not (close and close.SetScript) then return end
    close:SetScript("OnClick", function() HideShellPanel(GetShell() or shell) end)
    close.BearMinimumNavigationCloseOwner = true
end

local OpenGuild
local OpenWhispers

local function WireSelectorTabs()
    local shell = GetShell()
    local shellTabs = shell and shell.BearMinimumGuildChatTabs
    if shellTabs then
        if shellTabs.Chat then
            SetWhispersLabel(shellTabs.Chat)
            shellTabs.Chat:SetScript("OnClick", function() OpenWhispers(nil, nil, true, "messages") end)
        end
        if shellTabs.Guild then shellTabs.Guild:SetScript("OnClick", function() OpenGuild() end) end
    end
    local overlay = _G[OVERLAY_NAME]
    if overlay then
        if overlay.Chat then
            SetWhispersLabel(overlay.Chat)
            overlay.Chat:SetScript("OnClick", function() OpenWhispers(nil, nil, true, "messages") end)
        end
        if overlay.Guild then overlay.Guild:SetScript("OnClick", function() OpenGuild() end) end
    end
    NormalizeSelectorLabels()
end

local function ForceMessages(shell)
    shell = shell or GetShell()
    if not shell then return false end
    shell.BearMinimumActiveWhispersView = "messages"
    return ActivateView("messages")
end

local function InstallDisplayHooks(shell)
    if displayHooksInstalled or not shell then return end
    local controls = shell.MaximizeMinimizeFrame
    if not controls then return end
    if controls.MinimizeButton and controls.MinimizeButton.HookScript then
        controls.MinimizeButton:HookScript("OnClick", function()
            local live = GetShell()
            if live then
                ForceMessages(live)
                if NavigationSupport and NavigationSupport.RefreshCompactControls then NavigationSupport.RefreshCompactControls(live, "messages") end
            end
        end)
    end
    if controls.MaximizeButton and controls.MaximizeButton.HookScript then
        controls.MaximizeButton:HookScript("OnClick", function()
            local live = GetShell()
            if live then Reconcile(live); ApplyNonMessagesReference(live, false) end
        end)
    end
    displayHooksInstalled = true
end

local function ConfigureShell(shell)
    if not shell then return false end
    if type(BearMinimum_EnsureWhispersModuleTabs) == "function" then BearMinimum_EnsureWhispersModuleTabs(shell) end
    if type(BearMinimum_ApplyCommunitiesBranding) == "function" then BearMinimum_ApplyCommunitiesBranding(shell) end
    EnsureNativeShellPanel(shell)
    InstallNativeCloseOwner(shell)
    WireSelectorTabs()
    if NavigationSupport and NavigationSupport.EnsureCompactControls then NavigationSupport.EnsureCompactControls(shell) end
    InstallDisplayHooks(shell)
    if shell.HookScript and not shell.BearMinimumNavigationOnShow then
        shell.BearMinimumNavigationOnShow = true
        shell:HookScript("OnShow", function()
            ReassertOwnerScripts(shell)
            Reconcile(shell)
            ApplyNonMessagesReference(shell, false)
            WireSelectorTabs()
        end)
    end
    return InstallOwnerScripts(shell)
end

local function EnsureReadyShell()
    local shell = GetShell()
    if not shell and type(BearMinimum_EnsureCommunitiesShell) == "function" then shell = BearMinimum_EnsureCommunitiesShell() end
    if not shell then return nil end
    if not ConfigureShell(shell) then return nil end
    _G.BearMinimumNavigationControllerActive = true
    return shell
end

local function ApplyOpeningRequest(shell, request)
    request = request or {}
    if request.copyGuildGeometry then CopyFrameGeometry(GetNativeGuildFrame(), shell) end
    if request.forceMessages then shell.BearMinimumActiveWhispersView = "messages" end
    if request.viewKey and request.viewKey ~= "" and not request.forceMessages then shell.BearMinimumActiveWhispersView = request.viewKey end
    if request.customerName and Trim(request.customerName) ~= "" then
        shell.BearMinimumActiveWhispersView = "messages"
        shell.BearMinimumMessagesActiveCustomer = Trim(request.customerName)
        shell.BearMinimumMessagesExplicitTarget = true
    end
    if request.minimized ~= nil then SetShellDisplayMode(shell, request.minimized == true) end
    ShowShellPanel(shell)
    SetSelectorState("whispers")
    ActivateView(request.forceMessages and "messages" or request.viewKey or ActiveKey(shell), request.customerName)
end

local function HideNativeGuildFrame()
    local realFrame = GetNativeGuildFrame()
    if not (realFrame and realFrame.IsShown and realFrame:IsShown()) then return end
    if type(HideUIPanel) == "function" then pcall(HideUIPanel, realFrame)
    elseif realFrame.Hide then realFrame:Hide() end
end

OpenWhispers = function(minimized, customerName, forceMessages, viewKey)
    local realFrame = GetNativeGuildFrame()
    local fromGuild = realFrame and realFrame.IsShown and realFrame:IsShown()
    local targetMinimized = minimized
    if fromGuild then
        targetMinimized = IsGuildFrameMinimized(realFrame)
        forceMessages = true
        viewKey = "messages"
    end

    local shell = EnsureReadyShell()
    if not shell then return false end
    if fromGuild then
        CopyFrameGeometry(realFrame, shell)
        HideNativeGuildFrame()
        local overlay = _G[OVERLAY_NAME]
        if overlay and overlay.Hide then overlay:Hide() end
        shell.BearMinimumActiveWhispersView = "messages"
        SetShellDisplayMode(shell, targetMinimized)
        if customerName and Trim(customerName) ~= "" then
            shell.BearMinimumMessagesActiveCustomer = Trim(customerName)
            shell.BearMinimumMessagesExplicitTarget = true
        end
        ShowShellPanel(shell)
        SetSelectorState("whispers")
        ActivateView("messages", customerName)
        return true
    end

    ApplyOpeningRequest(shell, {
        minimized = targetMinimized,
        customerName = customerName,
        forceMessages = forceMessages == true,
        viewKey = viewKey,
    })
    return true
end

local function AfterNativeGuildToggle()
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, function()
            WireSelectorTabs()
            local realFrame = GetNativeGuildFrame()
            if realFrame and realFrame.IsShown and realFrame:IsShown() then SetSelectorState("guild")
            else
                local overlay = _G[OVERLAY_NAME]
                if overlay and overlay.Hide then overlay:Hide() end
            end
        end)
    else WireSelectorTabs() end
end

local function InvokeNativeGuildToggle(...)
    if type(nativeToggleGuild) ~= "function" then return false end
    local results = { nativeToggleGuild(...) }
    AfterNativeGuildToggle()
    return Unpack(results)
end

OpenGuild = function(...)
    local realFrame = GetNativeGuildFrame()
    if realFrame and realFrame.IsShown and realFrame:IsShown() then SetSelectorState("guild"); return true end
    local shell = GetShell()
    if shell and shell.IsShown and shell:IsShown() then
        if not HideShellPanel(shell) then return false end
        if C_Timer and type(C_Timer.After) == "function" and Unpack then
            if nativeGuildTogglePending then return true end
            local args = { ... }
            local count = select("#", ...)
            nativeGuildTogglePending = true
            C_Timer.After(0, function()
                nativeGuildTogglePending = false
                InvokeNativeGuildToggle(Unpack(args, 1, count))
            end)
            return true
        end
    end
    return InvokeNativeGuildToggle(...)
end

function BearMinimum_OpenCommunitiesChatView()
    return OpenWhispers(nil, nil, false, nil)
end

function BearMinimum_ToggleCommunitiesChatView()
    local shell = GetShell()
    if shell and shell.IsShown and shell:IsShown() then
        if shell.BearMinimumCommunitiesMinimized == true then
            SetShellDisplayMode(shell, false)
            ForceMessages(shell)
            return true
        end
        return HideShellPanel(shell)
    end
    return OpenWhispers(false, nil, true, "messages")
end

function BearMinimum_OpenCommunitiesGuildView(...)
    return OpenGuild(...)
end

function BearMinimum_OrderScout_ToggleChatTab()
    local shell = GetShell()
    if shell and shell.IsShown and shell:IsShown() then return HideShellPanel(shell) end
    return OpenWhispers(true, nil, true, "messages")
end

function BearMinimum_OrderScout_OpenChatTab(customerName)
    local shell = GetShell()
    local opening = not (shell and shell.IsShown and shell:IsShown())
    return OpenWhispers(opening and true or nil, customerName, true, "messages")
end

function BearMinimum_OrderScout_OpenLeadsWindow()
    return OpenWhispers(nil, nil, true, "messages")
end

function BearMinimum_OrderScout_OpenOrderScoutTab()
    return OpenWhispers(false, nil, false, "orderscout")
end

function BearMinimum_OrderScout_OpenSpamGuardTab()
    return OpenWhispers(false, nil, false, "spamguard")
end

function BearMinimum_OrderScout_OpenBriskReplyTab()
    return OpenWhispers(false, nil, false, "briskreply")
end

function BearMinimum_OrderScout_OpenBenchListTab()
    return OpenWhispers(false, nil, false, "benchlist")
end

function BearMinimum_OrderScout_OpenAnalyticsTab()
    return OpenWhispers(false, nil, false, "analytics")
end

function BearMinimum_OrderScout_OpenSocialTab()
    local shell = GetShell()
    if shell and shell.IsShown and shell:IsShown() and shell.BearMinimumCommunitiesMinimized == true then return HideShellPanel(shell) end
    local target = NavigationSupport and NavigationSupport.ResolveLastActiveWhisper
        and NavigationSupport.ResolveLastActiveWhisper(shell) or nil
    if not target or Trim(target) == "" then return false end
    local wasShown = shell and shell.IsShown and shell:IsShown() or false
    local opener = _G.BearMinimum_OrderScout_OpenChatTabExplicitUser or _G.BearMinimum_OrderScout_OpenChatTab
    if type(opener) ~= "function" then return false end
    local results = { opener(target) }
    if wasShown then
        shell = GetShell()
        if shell then SetShellDisplayMode(shell, true); ForceMessages(shell) end
    end
    return Unpack(results)
end

if type(nativeToggleGuild) == "function" then
    _G.ToggleGuildFrame = function(...)
        local shell = GetShell()
        if shell and shell.IsShown and shell:IsShown() then return OpenGuild(...) end
        local results = { nativeToggleGuild(...) }
        AfterNativeGuildToggle()
        return Unpack(results)
    end
end

NormalizeSelectorLabels()
_G.BearMinimumNavigationControllerActive = true
