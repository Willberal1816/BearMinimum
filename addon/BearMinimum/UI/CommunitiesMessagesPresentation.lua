-- BearMinimum Messages durable presentation owner.
-- Owns full/compact center geometry, composer art, compact conversation selector,
-- and size-driven refresh. It never replaces the public Messages refresh function.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local MENU_ROW_EXTENT = 20
local MAX_VISIBLE_CONVERSATIONS = 8
local MAX_SCROLL_EXTENT = MENU_ROW_EXTENT * MAX_VISIBLE_CONVERSATIONS
local sizeRefreshPending = false

local Trim = BM_Trim

local function SetShown(region, shown)
    if not region then return end
    if region.SetShown then region:SetShown(shown and true or false)
    elseif shown and region.Show then region:Show()
    elseif not shown and region.Hide then region:Hide() end
end

local function SetGenericInputArtShown(editBox, shown)
    if not editBox then return end
    for _, key in ipairs({ "Left", "Middle", "Right", "LeftTex", "MiddleTex", "RightTex" }) do
        SetShown(editBox[key], shown)
    end
end

local function EnsureNativeInputArt(editBox)
    if not editBox then return nil end
    if editBox.BearMinimumMessagesNativeInputArt then return editBox.BearMinimumMessagesNativeInputArt end

    local left = editBox:CreateTexture(nil, "BACKGROUND")
    left:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Left2")
    left:SetSize(32, 32)
    left:SetPoint("LEFT", editBox, "LEFT", -10, 0)

    local right = editBox:CreateTexture(nil, "BACKGROUND")
    right:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right2")
    right:SetSize(32, 32)
    right:SetPoint("RIGHT", editBox, "RIGHT", 10, 0)

    local middle = editBox:CreateTexture(nil, "BACKGROUND")
    middle:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Mid2")
    if middle.SetHorizTile then middle:SetHorizTile(true) end
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)

    local art = { left, middle, right }
    editBox.BearMinimumMessagesNativeInputArt = art
    return art
end

local function SetNativeInputArtShown(editBox, shown)
    for _, region in ipairs(EnsureNativeInputArt(editBox) or {}) do SetShown(region, shown) end
end

local function GetTranscript(chatPane)
    if not chatPane then return nil end
    return chatPane.BearMinimumWhispersTranscript or _G.BearMinimumWhispersTranscript
end

local function ApplyFull(shell)
    local chatPane = shell and shell.BearMinimumChatPane
    if not chatPane then return end

    chatPane:ClearAllPoints()
    chatPane:SetPoint("TOPLEFT", shell, "TOPLEFT", 201, -67)
    chatPane:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -197, 56)

    local transcript = GetTranscript(chatPane)
    local scrollBar = transcript and (transcript.ScrollBar or _G.BearMinimumWhispersTranscriptScrollBar)
    if transcript then transcript:ClearAllPoints(); transcript:SetAllPoints(chatPane) end
    if scrollBar and transcript then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", transcript, "TOPRIGHT", 15, 1)
        scrollBar:SetPoint("BOTTOMLEFT", transcript, "BOTTOMRIGHT", 10, -25)
    end

    if chatPane.InsetFrame then
        chatPane.InsetFrame:ClearAllPoints()
        chatPane.InsetFrame:SetPoint("TOPLEFT", chatPane, "TOPLEFT", -10, 7)
        chatPane.InsetFrame:SetPoint("BOTTOMRIGHT", chatPane, "BOTTOMRIGHT", 13, -28)
        chatPane.InsetFrame:Show()
    end
    if chatPane.MessageFrame then chatPane.MessageFrame:Hide() end
    if chatPane.ScrollBar then chatPane.ScrollBar:Hide() end

    local composer = chatPane.BearMinimumMessagesComposer
    local editBox = composer and composer.EditBox
    if composer and editBox then
        composer:ClearAllPoints()
        composer:SetPoint("TOPLEFT", chatPane, "BOTTOMLEFT", -4, -4)
        composer:SetPoint("TOPRIGHT", chatPane, "BOTTOMRIGHT", 3, -4)
        composer:SetHeight(32)
        editBox:ClearAllPoints(); editBox:SetAllPoints(composer); editBox:SetHeight(32)
        if editBox.SetTextInsets then editBox:SetTextInsets(0, 0, 0, 0) end
        SetGenericInputArtShown(editBox, false)
        SetNativeInputArtShown(editBox, true)
    end
end

local function ApplyCompact(shell)
    local chatPane = shell and shell.BearMinimumChatPane
    if not chatPane then return end
    local transcript = GetTranscript(chatPane)
    local scrollBar = transcript and (transcript.ScrollBar or _G.BearMinimumWhispersTranscriptScrollBar)
    if transcript then transcript:ClearAllPoints(); transcript:SetAllPoints(chatPane) end
    if scrollBar and transcript then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", transcript, "TOPRIGHT", 13, 0)
        scrollBar:SetPoint("BOTTOMLEFT", transcript, "BOTTOMRIGHT", 13, -4)
    end
    if chatPane.InsetFrame then chatPane.InsetFrame:Hide() end
    if chatPane.MessageFrame then chatPane.MessageFrame:Hide() end
    if chatPane.ScrollBar then chatPane.ScrollBar:Hide() end

    local composer = chatPane.BearMinimumMessagesComposer
    local editBox = composer and composer.EditBox
    if composer and editBox then
        composer:ClearAllPoints()
        composer:SetPoint("BOTTOMLEFT", shell, "BOTTOMLEFT", 10, 0)
        composer:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -12, 0)
        composer:SetHeight(32)
        editBox:ClearAllPoints(); editBox:SetAllPoints(composer); editBox:SetHeight(32)
        if editBox.SetTextInsets then editBox:SetTextInsets(8, 8, 0, 0) end
        SetGenericInputArtShown(editBox, false)
        SetNativeInputArtShown(editBox, true)
    end
end

local function GetConversationRecords()
    local source = type(COS_GetCustomerConversationList) == "function" and COS_GetCustomerConversationList() or {}
    local records = {}
    for _, sourceRecord in ipairs(source or {}) do
        local name = Trim(sourceRecord and sourceRecord.name or "")
        if name ~= "" then
            local record = type(COS_GetCustomerRecord) == "function" and COS_GetCustomerRecord(name) or sourceRecord
            local label = type(COS_GetHistoryListDisplayName) == "function" and Trim(COS_GetHistoryListDisplayName(name, record, nil)) or ""
            if label ~= "" then label = Trim((label:gsub("%-.*$", ""))) end
            if label == "" then label = Trim((name:gsub("%-.*$", ""))) end
            if label == "" then label = name end
            records[#records + 1] = { targetName = name, displayName = label }
        end
    end
    return records
end

local function ConfigureCompactConversationMenu(shell)
    local dropdown = shell and shell.BearMinimumCompactConversationDropdown173
    if not (dropdown and type(dropdown.SetupMenu) == "function") then return false end
    if dropdown.BearMinimumMessagesBoundedMenu then return true end

    dropdown:SetupMenu(function(_, rootDescription)
        local records = GetConversationRecords()
        if #records == 0 then
            if rootDescription.CreateTitle then rootDescription:CreateTitle("No conversations") end
            return
        end
        if #records > MAX_VISIBLE_CONVERSATIONS and type(rootDescription.SetScrollMode) == "function" then
            rootDescription:SetScrollMode(MAX_SCROLL_EXTENT)
        end
        local function IsSelected(target)
            return Trim(shell.BearMinimumMessagesActiveCustomer):lower() == Trim(target):lower()
        end
        local function Select(target)
            target = Trim(target)
            if target == "" then return end
            if type(BearMinimum_OpenCommunitiesWhisperConversation) == "function" then
                BearMinimum_OpenCommunitiesWhisperConversation(target, false)
            else
                shell.BearMinimumActiveWhispersView = "messages"
                shell.BearMinimumMessagesActiveCustomer = target
                shell.BearMinimumMessagesExplicitTarget = true
                if BearMinimum_RefreshCommunitiesMessagesView then BearMinimum_RefreshCommunitiesMessagesView() end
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
    dropdown.BearMinimumMessagesBoundedMenu = true
    return true
end

local function EnsureSizeRefresh(shell)
    if not (shell and shell.HookScript) or shell.BearMinimumMessagesSizeRefreshBound then return end
    shell.BearMinimumMessagesSizeRefreshBound = true
    shell:HookScript("OnSizeChanged", function()
        if sizeRefreshPending then return end
        sizeRefreshPending = true
        local function Run()
            sizeRefreshPending = false
            local live = _G[SHELL_NAME]
            if live and live.IsShown and live:IsShown() and live.BearMinimumActiveWhispersView == "messages"
                and BearMinimum_RefreshCommunitiesMessagesView then
                BearMinimum_RefreshCommunitiesMessagesView()
            end
        end
        if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
    end)
end

function BearMinimum_MessagesPresentation_Apply(shell)
    shell = shell or _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then return false end
    EnsureSizeRefresh(shell)
    ConfigureCompactConversationMenu(shell)
    if shell.BearMinimumCommunitiesMinimized then ApplyCompact(shell) else ApplyFull(shell) end
    return true
end

_G.BearMinimumMessagesPresentationActive = true
