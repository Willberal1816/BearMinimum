-- BearMinimum OrderScout player context menu.
-- Blizzard-style player actions for chat and friend rows. Keep actions hardware-event driven.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local menuFrame
local menuCatcher
local menuRows = {}

local PLAYER_CONTEXT_MODIFIED_CLICK_KEYS = {
    "PLAYERMENU",
    "PLAYERCONTEXTMENU",
    "OPENPLAYERMENU",
    "CHAT_PLAYERMENU",
}

local CONTEXT_CLICK_CACHE_SECONDS = 1
local contextClickCache = { builtAt = -10, bindings = nil }

local function GetClickBindingTypeInteraction()
    return Enum and Enum.ClickBindingType and Enum.ClickBindingType.Interaction or 3
end

local function GetClickBindingInteractionOpenContextMenu()
    return Enum and Enum.ClickBindingInteraction and Enum.ClickBindingInteraction.OpenContextMenu or 2
end

local function NormalizeMouseButton(button)
    button = Trim(button):lower():gsub("%s+", "")
    if button == "right" or button == "rightmousebutton" or button == "mousebutton2" or button == "button2" then return "rightbutton" end
    if button == "left" or button == "leftmousebutton" or button == "mousebutton1" or button == "button1" then return "leftbutton" end
    if button == "middle" or button == "middlemousebutton" or button == "mousebutton3" or button == "button3" then return "middlebutton" end
    return button
end

local function CurrentClickModifiers()
    if C_ClickBindings and type(C_ClickBindings.MakeModifiers) == "function" then
        local ok, modifiers = pcall(C_ClickBindings.MakeModifiers)
        if ok and tonumber(modifiers) then return tonumber(modifiers) end
    end
    return nil
end

local function IsOpenContextBinding(info)
    if type(info) ~= "table" then return false end
    local bindingType = tonumber(info.type)
    local actionID = tonumber(info.actionID or info.actionId or info.interaction)
    local button = Trim(info.button)
    return button ~= ""
        and bindingType == GetClickBindingTypeInteraction()
        and actionID == GetClickBindingInteractionOpenContextMenu()
end

local function GetClickCastContextMenuBindings()
    if not (C_ClickBindings and type(C_ClickBindings.GetProfileInfo) == "function") then return nil end
    local now = GetTime and GetTime() or 0
    if contextClickCache.bindings and now - (contextClickCache.builtAt or 0) < CONTEXT_CLICK_CACHE_SECONDS then
        return contextClickCache.bindings
    end

    local bindings = {}
    local ok, profileInfo = pcall(C_ClickBindings.GetProfileInfo)
    if ok and type(profileInfo) == "table" then
        for _, info in ipairs(profileInfo) do
            if IsOpenContextBinding(info) then
                bindings[#bindings + 1] = {
                    button = NormalizeMouseButton(info.button),
                    modifiers = tonumber(info.modifiers) or 0,
                }
            end
        end
    end
    contextClickCache.bindings = bindings
    contextClickCache.builtAt = now
    return bindings
end

local function BindingMatchesCurrentClick(binding, button, modifiers)
    if type(binding) ~= "table" then return false end
    if NormalizeMouseButton(button) ~= binding.button then return false end
    if modifiers == nil then return (tonumber(binding.modifiers) or 0) == 0 end
    return (tonumber(binding.modifiers) or 0) == modifiers
end

local function HasConfiguredModifiedContextClick()
    if not (GetModifiedClick and IsModifiedClick) then return false end
    for _, key in ipairs(PLAYER_CONTEXT_MODIFIED_CLICK_KEYS) do
        local ok, value = pcall(GetModifiedClick, key)
        if ok and value and value ~= "" and value ~= "NONE" then
            local okClick, clicked = pcall(IsModifiedClick, key)
            if okClick and clicked then return true end
        end
    end
    return false
end

function COS_IsPlayerContextMenuClick(button)
    local bindings = GetClickCastContextMenuBindings()
    if bindings and #bindings > 0 then
        local modifiers = CurrentClickModifiers()
        for _, binding in ipairs(bindings) do
            if BindingMatchesCurrentClick(binding, button, modifiers) then return true end
        end
        return false
    end

    if HasConfiguredModifiedContextClick() then return true end
    if button ~= "RightButton" then return false end
    if IsModifiedClick and IsModifiedClick("CHATLINK") then return false end
    return true
end

local function FormatContextButton(button)
    button = NormalizeMouseButton(button)
    if button == "rightbutton" then return "Right Button" end
    if button == "leftbutton" then return "Left Button" end
    if button == "middlebutton" then return "Middle Button" end
    if button == "button4" then return "Mouse Button 4" end
    if button == "button5" then return "Mouse Button 5" end
    return Trim(button) ~= "" and button or "Right Button"
end

local function FormatContextModifiers(modifiers)
    modifiers = tonumber(modifiers) or 0
    if modifiers == 0 then return "" end
    if C_ClickBindings and type(C_ClickBindings.GetStringFromModifiers) == "function" then
        local ok, text = pcall(C_ClickBindings.GetStringFromModifiers, modifiers)
        text = ok and Trim(text) or ""
        if text ~= "" then
            text = text:gsub("%s*%+%s*", "-")
            if not text:match("[-+]$") then text = text .. "-" end
            return text
        end
    end
    return ""
end

local function GetFirstContextClickBindingHint()
    local bindings = GetClickCastContextMenuBindings()
    if not (bindings and #bindings > 0) then return "" end
    local binding = bindings[1]
    return FormatContextModifiers(binding.modifiers) .. FormatContextButton(binding.button)
end

function COS_GetPlayerContextMenuHint()
    local clickCastHint = GetFirstContextClickBindingHint()
    if clickCastHint ~= "" then
        return clickCastHint .. " for player actions"
    end
    if GetModifiedClick then
        for _, key in ipairs(PLAYER_CONTEXT_MODIFIED_CLICK_KEYS) do
            local ok, value = pcall(GetModifiedClick, key)
            if ok and value and value ~= "" and value ~= "NONE" then
                return tostring(value) .. " for player actions"
            end
        end
    end
    return "Right Button for player actions"
end

local activeNativeMenu

local function HideMenu()
    if activeNativeMenu and activeNativeMenu.Close then
        pcall(activeNativeMenu.Close, activeNativeMenu)
    end
    activeNativeMenu = nil
    if menuFrame then
        menuFrame:Hide()
    end
    if menuCatcher then
        menuCatcher:Hide()
    end
end

local function Feedback(message, r, g, b)
    message = Trim(message)
    if message == "" then return end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, r or 1, g or 0.82, b or 0)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum:|r " .. message)
    end
end

local function CleanName(value)
    if COS_CleanPlayerContextName then
        return COS_CleanPlayerContextName(value)
    end
    return Trim(value):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end

local function GetContextRecord(context)
    if type(context) ~= "table" then return nil end
    if type(context.record) == "table" then return context.record end
    if context.name and COS_GetCustomerRecord then return COS_GetCustomerRecord(context.name) end
    return nil
end

local function GetActionName(context)
    if type(context) ~= "table" then return "" end
    local record = GetContextRecord(context)

    if context.event and COS_GetCustomerActionPlayerName then
        local name = COS_GetCustomerActionPlayerName(context.name, record, context.event)
        if Trim(name) ~= "" then return name end
    end

    if record and record.source == "bnet" then
        local activeToon = Trim(record.activeToon or record.bnetFullName or "")
        if activeToon ~= "" then return activeToon end
    end

    if record and Trim(record.name) ~= "" then return CleanName(record.name) end
    return CleanName(context.name)
end

local function GetCopyName(context)
    if type(context) ~= "table" then return "" end
    local record = GetContextRecord(context)
    if COS_GetHistoryCopyName and (context.event or (record and record.source ~= "wow")) then
        local name = COS_GetHistoryCopyName(context.name, record, context.event)
        if Trim(name) ~= "" then return name end
    end
    return GetActionName(context)
end

local function GetDisplaySubject(context)
    local record = GetContextRecord(context)
    if record then return record end
    return GetActionName(context) ~= "" and GetActionName(context) or context.name
end

local function RefreshSocialUI()
    if COS_InvalidateFriendContactList then COS_InvalidateFriendContactList() end
    if BearMinimum_OrderScout_RefreshContactsView then BearMinimum_OrderScout_RefreshContactsView() end
    if BearMinimum_OrderScout_RefreshCustomerHistoryView and menuFrame and menuFrame.context then
        BearMinimum_OrderScout_RefreshCustomerHistoryView(menuFrame.context.name)
    end
end

local function InvitePlayer(context)
    local name = GetActionName(context)
    if name == "" then
        Feedback("No inviteable character name is available.", 1, 0.25, 0.2)
        return
    end
    if COS_BenchListPolicyCanGroup then
        local allowed, reason = COS_BenchListPolicyCanGroup(GetDisplaySubject(context), { record = GetContextRecord(context), source = "invite_group" })
        if not allowed then
            Feedback(reason ~= "" and reason or "BenchList blocks grouping.", 1, 0.25, 0.2)
            return
        end
    end

    local ok = false
    if C_PartyInfo and type(C_PartyInfo.InviteUnit) == "function" then
        ok = pcall(C_PartyInfo.InviteUnit, name)
    elseif type(InviteUnit) == "function" then
        ok = pcall(InviteUnit, name)
    end
    Feedback(ok and ("Invite sent: " .. name) or ("Could not invite: " .. name), ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
end

local function AddFriend(context)
    local record = GetContextRecord(context)
    local name = GetActionName(context)
    if name == "" then
        Feedback("No friendable character name is available.", 1, 0.25, 0.2)
        return
    end
    if not (record and record.source == "guild") and COS_IsFriendContactName and COS_IsFriendContactName(name) then
        Feedback(name .. " is already on your friends list.", 0.35, 1, 0.35)
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        Feedback("Add Friend is unavailable in combat.", 1, 0.25, 0.2)
        return
    end
    local ok = false
    if C_FriendList and type(C_FriendList.AddFriend) == "function" then
        ok = pcall(C_FriendList.AddFriend, name)
    elseif type(_G.AddFriend) == "function" then
        ok = pcall(_G.AddFriend, name)
    end
    Feedback(ok and ("Add Friend requested: " .. name) or ("Could not add friend: " .. name), ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
    if ok then RefreshSocialUI() end
end

local function RemoveFriend(context)
    local record = GetContextRecord(context)
    local name = GetActionName(context)
    if not (record and record.source == "wow") then
        Feedback("Remove Friend currently supports WoW character friends only.", 1, 0.82, 0)
        return
    end
    if name == "" then return end
    local ok = false
    if C_FriendList and type(C_FriendList.RemoveFriend) == "function" then
        ok = pcall(C_FriendList.RemoveFriend, name)
    elseif type(_G.RemoveFriend) == "function" then
        ok = pcall(_G.RemoveFriend, name)
    end
    Feedback(ok and ("Removed friend: " .. name) or ("Could not remove friend: " .. name), ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
    if ok then RefreshSocialUI() end
end

local function IgnorePlayer(context)
    local name = GetActionName(context)
    if name == "" then
        Feedback("No ignoreable character name is available.", 1, 0.25, 0.2)
        return
    end
    local ok = COS_AddBlizzardIgnoreByName and COS_AddBlizzardIgnoreByName(name) or false
    Feedback(ok and ("Ignored: " .. name) or ("Could not ignore: " .. name), ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
end

local function CopyName(context)
    local name = GetCopyName(context)
    if name == "" then return end
    if COS_ShowCopyNamePopup then
        COS_ShowCopyNamePopup(name)
    end
end

local function RequestJoin(context)
    local record = GetContextRecord(context)
    if not (record and record.joinable == true and COS_RequestSocialQuickJoin) then
        return
    end
    if COS_BenchListPolicyCanGroup then
        local allowed, reason = COS_BenchListPolicyCanGroup(record, { record = record, source = "quick_join" })
        if not allowed then
            Feedback(reason ~= "" and reason or "BenchList blocks grouping.", 1, 0.25, 0.2)
            return
        end
    end
    local ok = COS_RequestSocialQuickJoin(record)
    Feedback(ok and "Quick Join request sent." or "Could not request Quick Join.", ok and 1 or 1, ok and 0.82 or 0.25, ok and 0 or 0.2)
end

local function ReportPlayer(context)
    local record = GetContextRecord(context)
    if COS_ReportCustomerFromBearMinimum then
        COS_ReportCustomerFromBearMinimum(context and context.name or (record and record.name), context and context.event)
    end
end

local function ChangeDisplayName(context)
    if not StaticPopupDialogs or not StaticPopup_Show then
        Feedback("Display Name popup is unavailable.", 1, 0.25, 0.2)
        return
    end
    StaticPopupDialogs.BEARMINIMUM_SET_DISPLAY_NAME = StaticPopupDialogs.BEARMINIMUM_SET_DISPLAY_NAME or {
        text = "BearMinimum display name for %s",
        button1 = ACCEPT,
        button2 = CANCEL,
        hasEditBox = true,
        maxLetters = 48,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function(self, data)
            local editBox = self and (self.editBox or self.EditBox)
            local text = editBox and editBox:GetText() or ""
            if data and COS_SetContactDisplayNameOverride then
                COS_SetContactDisplayNameOverride(data.subject, text)
                RefreshSocialUI()
            end
        end,
        OnShow = function(self, data)
            local editBox = self and (self.editBox or self.EditBox)
            if editBox and data then
                editBox:SetText(data.current or "")
                editBox:HighlightText()
                editBox:SetFocus()
            end
        end,
    }

    local subject = GetDisplaySubject(context)
    local current = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(subject) or ""
    local popupData = { subject = subject, current = current }
    local popup = StaticPopup_Show("BEARMINIMUM_SET_DISPLAY_NAME", GetActionName(context) ~= "" and GetActionName(context) or "player", nil, popupData)
    if popup then
        popup.data = popupData
    end
end

local function IsAlreadyFriend(context)
    local record = GetContextRecord(context)
    if record then
        return record.source == "wow" or record.source == "bnet"
    end
    local name = GetActionName(context)
    return name ~= "" and COS_IsFriendContactName and COS_IsFriendContactName(name) or false
end

local function CanReport(context)
    if not (COS_GetLatestReportContext and COS_ReportContextHasLocationData) then return false end
    local record = GetContextRecord(context)
    return COS_ReportContextHasLocationData(COS_GetLatestReportContext(record, context and context.event))
end

local function HasRoleBadge(record)
    return record and COS_HasContactBadge and (COS_HasContactBadge(record, "Mythic+") or COS_HasContactBadge(record, "Raid"))
end

local function SetRole(context, roleKey)
    local record = GetContextRecord(context)
    if not record or not COS_SetContactRole then
        return
    end
    COS_SetContactRole(record, roleKey)
    RefreshSocialUI()
end

local function EnsureMenu()
    if menuFrame then return menuFrame end

    menuCatcher = CreateFrame("Button", "BearMinimumPlayerContextMenuCatcher", UIParent)
    menuCatcher:SetAllPoints(UIParent)
    menuCatcher:SetFrameStrata("TOOLTIP")
    menuCatcher:SetFrameLevel(8998)
    menuCatcher:EnableMouse(true)
    menuCatcher:SetScript("OnMouseUp", HideMenu)
    menuCatcher:Hide()

    menuFrame = CreateFrame("Frame", "BearMinimumPlayerContextMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menuFrame:SetSize(184, 24)
    menuFrame:SetFrameStrata("TOOLTIP")
    menuFrame:SetFrameLevel(9000)
    if menuFrame.SetToplevel then
        menuFrame:SetToplevel(true)
    end
    menuFrame:EnableMouse(true)
    if menuFrame.SetBackdrop then
        menuFrame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        menuFrame:SetBackdropColor(0.02, 0.02, 0.02, 0.98)
        menuFrame:SetBackdropBorderColor(0.34, 0.28, 0.12, 1)
    end
    menuFrame:Hide()
    return menuFrame
end

local function ClearRows()
    for _, row in ipairs(menuRows) do
        row:Hide()
        row:SetParent(nil)
    end
    wipe(menuRows)
end

local function AddRow(parent, label, enabled, action)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(168, 20)
    if #menuRows == 0 then
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -8)
    else
        row:SetPoint("TOPLEFT", menuRows[#menuRows], "BOTTOMLEFT", 0, -1)
    end
    row:EnableMouse(true)
    row.text = row:CreateFontString(nil, "ARTWORK", enabled and "GameFontHighlightSmall" or "GameFontDisableSmall")
    row.text:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetText(label)
    if enabled then
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:SetScript("OnClick", function()
            HideMenu()
            if action then action(parent.context) end
        end)
    else
        row:SetAlpha(0.55)
    end
    menuRows[#menuRows + 1] = row
    return row
end

local function OpenNativeContextMenu(anchor, context)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return false end
    HideMenu()
    local ctx = type(context) == "table" and context or {}
    local actionName = GetActionName(ctx)
    local record = GetContextRecord(ctx)
    local alreadyFriend = IsAlreadyFriend(ctx)

    local groupAllowed = actionName ~= ""
    if groupAllowed and COS_BenchListPolicyCanGroup then
        groupAllowed = COS_BenchListPolicyCanGroup(record or actionName, { record = record, source = "context_menu" }) and true or false
    end

    activeNativeMenu = MenuUtil.CreateContextMenu(anchor or UIParent, function(_, root)
        local function addBtn(label, enabled, fn)
            local btn = root:CreateButton(label, function()
                if fn then fn(ctx) end
            end)
            if not enabled and btn and btn.SetEnabled then
                btn:SetEnabled(false)
            end
        end

        addBtn("Invite to Group", groupAllowed, InvitePlayer)
        if record and record.joinable == true then
            local joinAllowed = true
            if COS_BenchListPolicyCanGroup then
                joinAllowed = COS_BenchListPolicyCanGroup(record, { record = record, source = "context_menu" }) and true or false
            end
            addBtn("Request to Join", joinAllowed, RequestJoin)
        end
        addBtn("Change Display Name", actionName ~= "", ChangeDisplayName)

        if record and (record.source == "wow" or record.source == "bnet") and COS_GetContactBadgeDefinitions then
            root:CreateDivider()
            for _, def in ipairs(COS_GetContactBadgeDefinitions() or {}) do
                local badgeKey = def.key
                root:CreateCheckbox(tostring(def.label or badgeKey or "Badge"),
                    function() return COS_HasContactBadge and COS_HasContactBadge(record, badgeKey) or false end,
                    function()
                        if COS_SetContactBadge then
                            local active = COS_HasContactBadge and COS_HasContactBadge(record, badgeKey) or false
                            COS_SetContactBadge(record, badgeKey, not active)
                            RefreshSocialUI()
                        end
                    end)
            end
            if HasRoleBadge(record) and COS_GetContactRoleDefinitions then
                root:CreateTitle("Role")
                for _, roleDef in ipairs(COS_GetContactRoleDefinitions() or {}) do
                    local roleKey = tostring(roleDef.key or "")
                    local label = tostring(roleDef.label or roleKey)
                    local icon = tostring(roleDef.icon or "")
                    local text = (icon ~= "" and (icon .. " ") or "") .. label
                    root:CreateRadio(text,
                        function() return (COS_GetContactRole and COS_GetContactRole(record) or "") == roleKey end,
                        function() SetRole(ctx, roleKey) end)
                end
                local currentRole = COS_GetContactRole and COS_GetContactRole(record) or ""
                addBtn("Clear Role", currentRole ~= "", function(c) SetRole(c, "") end)
            end
        end

        root:CreateDivider()
        addBtn(alreadyFriend and "Remove Friend" or "Add Friend", actionName ~= "", alreadyFriend and RemoveFriend or AddFriend)
        addBtn("Copy Name", GetCopyName(ctx) ~= "", CopyName)

        if COS_BenchListApplyContextRows then
            root:CreateDivider()
            root:CreateTitle("BenchList")
            local fakeMenu = { context = ctx }
            local function benchAdapter(_, label, enabled, action)
                addBtn(label, enabled, action)
            end
            COS_BenchListApplyContextRows(benchAdapter, fakeMenu, actionName)
        end

        root:CreateDivider()
        addBtn("Ignore Player", actionName ~= "", IgnorePlayer)
        addBtn("Report", CanReport(ctx), ReportPlayer)
    end)
    return activeNativeMenu ~= nil
end

function COS_OpenPlayerContextMenu(anchor, context)
    if OpenNativeContextMenu(anchor, context) then return true end
    if not CreateFrame then return false end
    local menu = EnsureMenu()
    ClearRows()
    menu.context = type(context) == "table" and context or {}

    local actionName = GetActionName(menu.context)
    local record = GetContextRecord(menu.context)
    local alreadyFriend = IsAlreadyFriend(menu.context)

    local groupAllowed = actionName ~= ""
    if groupAllowed and COS_BenchListPolicyCanGroup then
        groupAllowed = COS_BenchListPolicyCanGroup(record or actionName, { record = record, source = "context_menu" }) and true or false
    end
    AddRow(menu, "Invite to Group", groupAllowed, InvitePlayer)
    if record and record.joinable == true then
        local joinAllowed = true
        if COS_BenchListPolicyCanGroup then
            joinAllowed = COS_BenchListPolicyCanGroup(record, { record = record, source = "context_menu" }) and true or false
        end
        AddRow(menu, "Request to Join", joinAllowed, RequestJoin)
    end
    AddRow(menu, "Change Display Name", actionName ~= "", ChangeDisplayName)
    if record and (record.source == "wow" or record.source == "bnet") and COS_GetContactBadgeDefinitions then
        for _, def in ipairs(COS_GetContactBadgeDefinitions() or {}) do
            local active = COS_HasContactBadge and COS_HasContactBadge(record, def.key) or false
            AddRow(menu, (active and "|TInterface\\Buttons\\UI-CheckBox-Check:12:12|t " or "") .. tostring(def.label or def.key or "Badge"), true, function()
                if COS_SetContactBadge then
                    COS_SetContactBadge(record, def.key, not active)
                    RefreshSocialUI()
                end
            end)
        end
        if HasRoleBadge(record) and COS_GetContactRoleDefinitions then
            local currentRole = COS_GetContactRole and COS_GetContactRole(record) or ""
            AddRow(menu, "Role", false, nil)
            for _, roleDef in ipairs(COS_GetContactRoleDefinitions() or {}) do
                local roleKey = tostring(roleDef.key or "")
                local label = tostring(roleDef.label or roleKey)
                local icon = tostring(roleDef.icon or "")
                AddRow(menu, (currentRole == roleKey and "|TInterface\\Buttons\\UI-CheckBox-Check:12:12|t " or "") .. icon .. " " .. label, true, function(context)
                    SetRole(context, roleKey)
                end)
            end
            AddRow(menu, "Clear Role", currentRole ~= "", function(context)
                SetRole(context, "")
            end)
        end
    end
    AddRow(menu, alreadyFriend and "Remove Friend" or "Add Friend", actionName ~= "", alreadyFriend and RemoveFriend or AddFriend)
    AddRow(menu, "Copy Name", GetCopyName(menu.context) ~= "", CopyName)
    if COS_BenchListApplyContextRows then
        AddRow(menu, "BenchList", false, nil)
        COS_BenchListApplyContextRows(AddRow, menu, actionName)
    end
    AddRow(menu, "Ignore Player", actionName ~= "", IgnorePlayer)
    AddRow(menu, "Report", CanReport(menu.context), ReportPlayer)

    menu:SetHeight((#menuRows * 21) + 16)
    menu:ClearAllPoints()
    if anchor and anchor.GetCenter then
        menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 8, -2)
    else
        menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    if menu.SetFrameStrata then
        menu:SetFrameStrata("TOOLTIP")
    end
    if menu.SetFrameLevel then
        menu:SetFrameLevel(9000)
    end
    if menu.Raise then
        menu:Raise()
    end
    if menuCatcher then
        menuCatcher:SetFrameStrata("TOOLTIP")
        menuCatcher:SetFrameLevel(8998)
        menuCatcher:Show()
    end
    menu:Show()
    if menu.Raise then
        menu:Raise()
    end
    return true
end

function COS_HidePlayerContextMenu()
    HideMenu()
end
