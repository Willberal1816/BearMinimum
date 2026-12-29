-- CS-168 support module for the single current Communities navigation owner.
-- Owns compact controls plus BriskReplies click/menu behavior. Full-size footer
-- construction is owned by CommunitiesMessagesFooter.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"

local compactDropdown
local compactBriskRepliesButton
local quickReplyMenu
local quickReplyRows = {}

local Trim = BM_Trim

local function GetShell()
    return _G[SHELL_NAME]
end

local function Feedback(message)
    message = Trim(message)
    if message == "" then return end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, 1, 0.82, 0)
    elseif BearMinimum and BearMinimum.Print then
        BearMinimum.Print(message)
    end
end

local function GetConversationRecords()
    local source = type(COS_GetCustomerConversationList) == "function" and COS_GetCustomerConversationList() or {}
    local records = {}
    for _, sourceRecord in ipairs(source or {}) do
        local name = Trim(sourceRecord and sourceRecord.name or "")
        if name ~= "" then
            local record = type(COS_GetCustomerRecord) == "function" and COS_GetCustomerRecord(name) or sourceRecord
            local label = ""
            if type(COS_GetHistoryListDisplayName) == "function" then
                label = Trim(COS_GetHistoryListDisplayName(name, record, nil))
            end
            if label ~= "" then label = Trim((label:gsub("%-.*$", ""))) end
            if label == "" then label = Trim((name:gsub("%-.*$", ""))) end
            if label == "" then label = name end
            records[#records + 1] = { targetName = name, displayName = label }
        end
    end
    return records
end

local function EnsureCompactDropdown(shell)
    if compactDropdown then return compactDropdown end
    if not (shell and type(CreateFrame) == "function") then return nil end

    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, shell, "WowStyle1DropdownTemplate")
    if not ok or not dropdown then return nil end
    dropdown:SetSize(275, 26)
    dropdown:SetPoint("TOPLEFT", shell, "TOPLEFT", 12, -34)
    dropdown:SetFrameLevel((shell:GetFrameLevel() or 1) + 40)
    if dropdown.SetDefaultText then dropdown:SetDefaultText("Conversations") end
    if dropdown.SetupMenu then
        dropdown:SetupMenu(function(_, rootDescription)
            local records = GetConversationRecords()
            if #records == 0 then
                if rootDescription.CreateTitle then rootDescription:CreateTitle("No conversations") end
                return
            end
            local function IsSelected(target)
                return Trim(shell.BearMinimumMessagesActiveCustomer):lower() == Trim(target):lower()
            end
            local function Select(target)
                target = Trim(target)
                if target == "" then return end
                shell.BearMinimumActiveWhispersView = "messages"
                shell.BearMinimumMessagesActiveCustomer = target
                shell.BearMinimumMessagesExplicitTarget = true
                if BearMinimum_RefreshCommunitiesMessagesView then
                    BearMinimum_RefreshCommunitiesMessagesView()
                end
            end
            for _, record in ipairs(records) do
                if rootDescription.CreateRadio then
                    rootDescription:CreateRadio(record.displayName, IsSelected, Select, record.targetName)
                else
                    rootDescription:CreateButton(record.displayName, Select, record.targetName)
                end
            end
        end)
    end
    dropdown:Hide()
    compactDropdown = dropdown
    shell.BearMinimumCompactConversationDropdown = dropdown
    shell.BearMinimumCompactConversationDropdown173 = dropdown
    return dropdown
end

local function ClearQuickReplyRows()
    for _, row in ipairs(quickReplyRows) do
        row:Hide()
        if row.SetParent then row:SetParent(nil) end
    end
    wipe(quickReplyRows)
end

local function RaiseQuickReplyMenu(menu)
    if not menu then return end
    menu:SetFrameStrata("TOOLTIP")
    if menu.SetToplevel then menu:SetToplevel(true) end
    if menu.Raise then menu:Raise() end
end

local function EnsureQuickReplyMenu()
    local shell = GetShell()
    if not shell then return nil end
    if quickReplyMenu then
        quickReplyMenu:SetParent(shell)
        RaiseQuickReplyMenu(quickReplyMenu)
        return quickReplyMenu
    end

    local menu = CreateFrame("Frame", "BearMinimumCommunitiesBriskReplyMenu", shell, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menu:SetSize(184, 24)
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel((shell:GetFrameLevel() or 1) + 210)
    if menu.SetToplevel then menu:SetToplevel(true) end
    if menu.SetBackdrop then
        menu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        menu:SetBackdropColor(0.03, 0.03, 0.03, 0.96)
        menu:SetBackdropBorderColor(0.42, 0.36, 0.18, 0.95)
    end
    menu:Hide()
    quickReplyMenu = menu
    return menu
end

local function RefreshQuickReplyMenu(anchor)
    local shell = GetShell()
    local menu = EnsureQuickReplyMenu()
    if not (shell and menu and anchor) then return false end

    ClearQuickReplyRows()
    menu:ClearAllPoints()
    menu:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 4)

    local replies = {}
    if CBR_IsEnabled and not CBR_IsEnabled() then
        replies = {}
    elseif CBR_DB then
        replies = CBR_DB().replies or {}
    end

    local rowCount = 0
    local previous
    for _, reply in ipairs(replies) do
        rowCount = rowCount + 1
        local replyValue = reply
        local row = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
        row:SetSize(168, 22)
        if previous then
            row:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -2)
        else
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8)
        end
        row:SetText(CBR_DisplayHeading and CBR_DisplayHeading(replyValue.heading) or Trim(replyValue.heading))
        row:SetScript("OnClick", function()
            local target = Trim(shell.BearMinimumMessagesActiveCustomer or "")
            if target == "" then
                Feedback("Select a whisper conversation first.")
                return
            end
            if not CBR_SendReplyToPlayer then
                Feedback("BriskReply sender is unavailable.")
                return
            end
            if CBR_SendReplyToPlayer(replyValue, target) then
                menu:Hide()
                if BearMinimum_RefreshCommunitiesMessagesView then
                    BearMinimum_RefreshCommunitiesMessagesView()
                end
            end
        end)
        quickReplyRows[#quickReplyRows + 1] = row
        previous = row
    end

    if rowCount == 0 then
        local row = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
        row:SetSize(168, 22)
        row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8)
        row:SetText(CBR_IsEnabled and not CBR_IsEnabled() and "BriskReply Disabled" or "No Saved Replies")
        row:Disable()
        quickReplyRows[#quickReplyRows + 1] = row
        rowCount = 1
    end

    menu:SetHeight((rowCount * 24) + 14)
    menu:Show()
    RaiseQuickReplyMenu(menu)
    return true
end

local function ToggleQuickReplyMenu(anchor)
    local menu = EnsureQuickReplyMenu()
    if not menu then return false end
    if menu:IsShown() then
        menu:Hide()
        return true
    end
    return RefreshQuickReplyMenu(anchor)
end

local function AttachFooterMenu(shell)
    local footer = shell and shell.BearMinimumWhispersFooterControls
    local button = footer and footer.briskReply
    if not button then return end
    if button.BearMinimumNavigationQuickMenu then return end

    button:SetText("BriskReplies")
    button:SetScript("OnClick", function(self)
        ToggleQuickReplyMenu(self)
    end)
    button.BearMinimumNavigationQuickMenu = true
    button.BearMinimumCS213QuickMenu = true
    button.BearMinimumCS119QuickMenu = true
end

local function OpenCompactQuickReplies(button)
    local shell = GetShell()
    if type(BearMinimum_EnsureMessagesFooter) == "function" then BearMinimum_EnsureMessagesFooter(shell) end
    AttachFooterMenu(shell)
    local footer = shell and shell.BearMinimumWhispersFooterControls
    local source = footer and footer.briskReply
    local handler = source and source.GetScript and source:GetScript("OnClick") or nil
    if type(handler) ~= "function" then return end

    handler(button, "LeftButton")
    local menu = _G.BearMinimumCommunitiesBriskReplyMenu
    if menu and menu:IsShown() then
        menu:ClearAllPoints()
        menu:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -4)
        RaiseQuickReplyMenu(menu)
    end
end

local function EnsureCompactBriskRepliesButton(shell)
    if compactBriskRepliesButton then return compactBriskRepliesButton end
    if not (shell and type(CreateFrame) == "function") then return nil end

    local button = CreateFrame("Button", nil, shell, "UIPanelButtonTemplate")
    button:SetSize(88, 24)
    button:SetFrameLevel((shell:GetFrameLevel() or 1) + 42)
    button:SetText("BriskReplies")
    button:SetScript("OnClick", OpenCompactQuickReplies)
    button:Hide()

    compactBriskRepliesButton = button
    shell.BearMinimumCompactBriskRepliesButton = button
    shell.BearMinimumCompactBriskRepliesButton173 = button
    return button
end

local function RefreshCompactControls(shell, activeKey)
    shell = shell or GetShell()
    if not shell then return end

    local dropdown = EnsureCompactDropdown(shell)
    local briskReplies = EnsureCompactBriskRepliesButton(shell)
    if not dropdown then return end

    local visible = shell:IsShown()
        and shell.BearMinimumCommunitiesMinimized == true
        and (activeKey or shell.BearMinimumActiveWhispersView or "messages") == "messages"

    dropdown:SetShown(visible)
    if briskReplies then briskReplies:SetShown(visible) end

    if visible then
        local shellWidth = math.max(220, tonumber(shell.GetWidth and shell:GetWidth()) or 322)
        local leftInset, gap, rightInset, buttonWidth = 12, 4, 12, 88
        local dropdownWidth = math.max(150, shellWidth - leftInset - gap - buttonWidth - rightInset)
        dropdown:SetWidth(dropdownWidth)
        dropdown:ClearAllPoints()
        dropdown:SetPoint("TOPLEFT", shell, "TOPLEFT", leftInset, -34)
        if briskReplies then
            briskReplies:ClearAllPoints()
            briskReplies:SetPoint("LEFT", dropdown, "RIGHT", gap, 0)
        end
    else
        dropdown:SetWidth(275)
        dropdown:ClearAllPoints()
        dropdown:SetPoint("TOPLEFT", shell, "TOPLEFT", 12, -34)
    end

    if not visible or not dropdown.SetDefaultText then return end

    local active = Trim(shell.BearMinimumMessagesActiveCustomer):lower()
    local label = ""
    local records = GetConversationRecords()
    for _, record in ipairs(records) do
        if Trim(record.targetName):lower() == active then
            label = record.displayName
            break
        end
    end
    dropdown:SetDefaultText(label ~= "" and label or (#records > 0 and "Conversations" or "No conversations"))
end

local function ResolveLastActiveWhisper(shell)
    shell = shell or GetShell()
    local activeName = Trim(shell and shell.BearMinimumMessagesActiveCustomer or "")
    local records = GetConversationRecords()

    if activeName ~= "" then
        for _, record in ipairs(records) do
            if Trim(record.targetName):lower() == activeName:lower() then
                return record.targetName
            end
        end
    end
    return records[1] and records[1].targetName or nil
end

_G.BearMinimumCommunitiesNavigationSupport = {
    AttachFooterMenu = AttachFooterMenu,
    EnsureCompactControls = function(shell)
        if type(BearMinimum_EnsureMessagesFooter) == "function" then BearMinimum_EnsureMessagesFooter(shell) end
        EnsureCompactDropdown(shell)
        EnsureCompactBriskRepliesButton(shell)
        AttachFooterMenu(shell)
    end,
    RefreshCompactControls = RefreshCompactControls,
    ResolveLastActiveWhisper = ResolveLastActiveWhisper,
}
