-- CS-133 / BearMinimum 2.0.179
-- Final OrderScout page owner for the migrated Communities shell.
-- Keeps the real OrderScout profile functions behind the page, separates saved
-- channel configuration from effective scanning state, removes the temporary
-- handled-chat test control, updates the three Crafting Status descriptions, and
-- mirrors the Messages Crafting Status selector in the OrderScout header.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local activeView
local ApplyFinalOrderScoutPresentation

local MODE_COPY = {
    {
        old = "Available - Crafting",
        label = "Prospecting",
        text = "All OrderScout automation is on. It scans selected channels and whispers for your keywords/phrases, alerts you, and responds according to your BriskReply setup.",
        height = 36,
    },
    {
        old = "Available - Not Crafting",
        label = "Incoming Only",
        text = "Turns channel scanning off, but still auto-handles whispers based on your OrderScout Scan Keywords.",
        height = 34,
    },
    {
        old = "Busy - No Orders",
        label = "Not Crafting",
        text = "Turns OrderScout automation, channel scanning, and whisper scanning completely off.",
        height = 30,
    },
}

local function GetShell()
    return _G[SHELL_NAME]
end

local function GetView(shell)
    shell = shell or GetShell()
    return shell and shell.BearMinimumOrderScoutView or nil
end

local function FindTextContaining(frameObject, needle, depth)
    if not (frameObject and needle) then return nil end
    depth = depth or 0
    if depth > 8 then return nil end

    if frameObject.GetRegions then
        for _, region in ipairs({ frameObject:GetRegions() }) do
            if region and region.GetText then
                local text = region:GetText()
                if type(text) == "string" and text:find(needle, 1, true) then
                    return region
                end
            end
        end
    end

    if frameObject.GetChildren then
        for _, child in ipairs({ frameObject:GetChildren() }) do
            local found = FindTextContaining(child, needle, depth + 1)
            if found then return found end
        end
    end
    return nil
end

local function FindRowText(row, exceptRegion)
    if not (row and row.GetRegions) then return nil end
    for _, region in ipairs({ row:GetRegions() }) do
        if region ~= exceptRegion and region and region.GetText then
            return region
        end
    end
    return nil
end

local function IsConfiguredChannel(channelName)
    if type(COS_IsOrderScoutChannelConfigured) == "function" then
        return COS_IsOrderScoutChannelConfigured(channelName) == true
    end
    if type(COS_ProfileDB) == "function" then
        local profile = COS_ProfileDB()
        return profile
            and type(profile.channels) == "table"
            and profile.channels[channelName] == true
            or false
    end
    return false
end

local function SetConfiguredChannel(channelName, selected)
    if type(COS_SetOrderScoutChannelConfigured) == "function" then
        return COS_SetOrderScoutChannelConfigured(channelName, selected == true)
    end
    if type(COS_SetChannelSelected) == "function" then
        return COS_SetChannelSelected(channelName, selected == true)
    end
    return false
end

local function RefreshSavedChannelChecks(view)
    if not (view and type(view.channelChecks) == "table") then return end

    for channelName, check in pairs(view.channelChecks) do
        if check then
            local stableChannelName = channelName
            if not check.BearMinimumConfiguredChannelOwner179 then
                check.BearMinimumConfiguredChannelOwner179 = true
                check:SetScript("OnClick", function(self)
                    SetConfiguredChannel(stableChannelName, self:GetChecked() == true)
                    -- The checkbox represents saved configuration, not the current
                    -- mode-filtered scanner state. Read back the saved value now.
                    self:SetChecked(IsConfiguredChannel(stableChannelName))
                end)
            end
            check:SetChecked(IsConfiguredChannel(stableChannelName))
        end
    end
end

local function ResolveModeRows(view)
    if not (view and view.content) then return nil end
    view.BearMinimumModeRows179 = view.BearMinimumModeRows179 or {}
    local rows = view.BearMinimumModeRows179

    for index, copy in ipairs(MODE_COPY) do
        if not rows[index] then
            local label = FindTextContaining(view.content, copy.old)
            local row = label and label.GetParent and label:GetParent() or nil
            local text = row and FindRowText(row, label) or nil
            if row and label and text then
                rows[index] = { row = row, label = label, text = text }
            end
        end
    end

    if not rows.retired then
        local retiredLabel = FindTextContaining(view.content, "DND")
        local retiredRow = retiredLabel and retiredLabel.GetParent and retiredLabel:GetParent() or nil
        if retiredRow then
            rows.retired = retiredRow
        end
    end
    return rows
end

local function ApplyModeCopy(view)
    local rows = ResolveModeRows(view)
    if not rows then return end

    for index, copy in ipairs(MODE_COPY) do
        local info = rows[index]
        if info then
            info.row:SetHeight(copy.height)
            info.row:Show()
            info.label:SetText("|cffffd100" .. copy.label .. "|r")
            if info.label.SetWidth then info.label:SetWidth(130) end
            info.text:SetText(copy.text)
            info.text:SetWordWrap(true)
            info.text:SetJustifyH("LEFT")
        end
    end

    if rows.retired then
        rows.retired:SetHeight(0)
        rows.retired:Hide()
    end
end

local function HideLegacyVisualSuppression(view)
    if not (view and view.content) then return end

    if view.visualSuppression then
        view.visualSuppression:Hide()
        if view.visualSuppression.EnableMouse then view.visualSuppression:EnableMouse(false) end
        if view.visualSuppression.SetHeight then view.visualSuppression:SetHeight(0) end
    end

    local note = view.BearMinimumLegacySuppressionNote179
    if not note then
        note = FindTextContaining(view.content, "Keeps BearMinimum-handled messages out of Blizzard chat")
        view.BearMinimumLegacySuppressionNote179 = note
    end
    if note then
        note:Hide()
        if note.SetHeight then note:SetHeight(0) end
    end

    -- Remove the dead vertical gap left by the retired test control. The real
    -- settings row remains the stable anchor for Scan Channels.
    local channelsTitle = view.BearMinimumChannelsTitle179
    if not channelsTitle then
        channelsTitle = FindTextContaining(view.content, "Scan Channels")
        view.BearMinimumChannelsTitle179 = channelsTitle
    end
    local settingsRow = view.cleanupDropdown and view.cleanupDropdown.GetParent and view.cleanupDropdown:GetParent() or nil
    if channelsTitle and settingsRow then
        channelsTitle:ClearAllPoints()
        channelsTitle:SetPoint("TOPLEFT", settingsRow, "BOTTOMLEFT", 0, -14)
    end
end

local function FormatChoice(def)
    if type(def) ~= "table" then return "" end
    local label = tostring(def.label or def.key or "")
    local icon = tostring(def.icon or "")
    if icon ~= "" then
        return "|T" .. icon .. ":14:14:0:0|t " .. label
    end
    return label
end

local function FindDefinition(definitions, key)
    for _, def in ipairs(definitions or {}) do
        if def and def.key == key then return def end
    end
    return nil
end

local function EnsureHeaderCraftingControl(shell, header)
    if not (shell and header) then return nil end
    local controls = shell.BearMinimumOrderScoutHeaderControls179
    if controls then return controls end

    local label = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetText("Crafting Status")
    label:SetTextColor(1, 0.82, 0, 1)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)

    local dropdown = CreateFrame("DropdownButton", "BearMinimumOrderScoutCraftingStatusDropdown", header, "WowStyle1DropdownTemplate")
    dropdown:SetSize(210, 24)
    dropdown:SetFrameLevel((header:GetFrameLevel() or 1) + 4)
    dropdown:SetupMenu(function(_, rootDescription)
        local definitions = type(COS_GetOrderScoutAvailabilityDefinitions) == "function" and COS_GetOrderScoutAvailabilityDefinitions() or {}
        for _, def in ipairs(definitions) do
            if type(def) == "table" and def.key then
                rootDescription:CreateRadio(
                    FormatChoice(def),
                    function(key)
                        return type(COS_GetOrderScoutAvailabilityMode) == "function" and COS_GetOrderScoutAvailabilityMode() == key
                    end,
                    function(key)
                        if type(COS_SetOrderScoutAvailabilityMode) == "function" then
                            COS_SetOrderScoutAvailabilityMode(key)
                        end
                        ApplyFinalOrderScoutPresentation()
                    end,
                    def.key
                )
            end
        end
    end)

    controls = { label = label, dropdown = dropdown }
    shell.BearMinimumOrderScoutHeaderControls179 = controls
    return controls
end

local function RefreshHeaderCraftingControl(shell, view)
    if not shell then return end
    local header = shell.BearMinimumNonMessagesHeader138 or shell.BearMinimumSpamGuardHeader129
    local active = shell:IsShown() and shell.BearMinimumActiveWhispersView == "orderscout"
    local controls = header and EnsureHeaderCraftingControl(shell, header) or shell.BearMinimumOrderScoutHeaderControls179

    if not active then
        if controls then
            controls.label:Hide()
            controls.dropdown:Hide()
        end
        return
    end

    if not (header and view and controls) then return end

    local title = header.BearMinimumReferenceTitle138
    local status = view.orderScoutStatusText
    if status and title then
        if status.GetParent and status:GetParent() ~= header and status.SetParent then
            status:SetParent(header)
        end
        status:ClearAllPoints()
        status:SetPoint("LEFT", title, "RIGHT", 12, 0)
        local enabled = type(COS_IsEnabled) == "function" and COS_IsEnabled() == true
        status:SetText(enabled and "Currently On" or "Currently Off")
        status:SetTextColor(enabled and 0.1 or 1.0, enabled and 1.0 or 0.15, enabled and 0.1 or 0.15, 1)
        status:Show()
    end

    controls.label:ClearAllPoints()
    if status then
        controls.label:SetPoint("LEFT", status, "RIGHT", 18, 0)
    elseif title then
        controls.label:SetPoint("LEFT", title, "RIGHT", 18, 0)
    else
        controls.label:SetPoint("LEFT", header, "LEFT", 180, 0)
    end
    controls.label:Show()

    controls.dropdown:ClearAllPoints()
    controls.dropdown:SetPoint("LEFT", controls.label, "RIGHT", 6, 0)
    local definitions = type(COS_GetOrderScoutAvailabilityDefinitions) == "function" and COS_GetOrderScoutAvailabilityDefinitions() or {}
    local current = type(COS_GetOrderScoutAvailabilityMode) == "function" and COS_GetOrderScoutAvailabilityMode() or "prospecting"
    local def = FindDefinition(definitions, current)
    if controls.dropdown.SetDefaultText then controls.dropdown:SetDefaultText(FormatChoice(def)) end
    if controls.dropdown.GenerateMenu then controls.dropdown:GenerateMenu() end
    controls.dropdown:Show()

    -- The duplicated Crafting Status control replaces the temporary reference
    -- sentence "Lead scanning and matching controls." on OrderScout only.
    if header.description then header.description:Hide() end
end

local function WrapViewRefresh(view)
    if not (view and type(view.Refresh) == "function") or view.BearMinimumFinalRefreshOwner179 then return end
    view.BearMinimumFinalRefreshOwner179 = true
    local priorRefresh = view.Refresh
    view.Refresh = function(...)
        local results = { priorRefresh(...) }
        ApplyModeCopy(view)
        HideLegacyVisualSuppression(view)
        RefreshSavedChannelChecks(view)
        RefreshHeaderCraftingControl(GetShell(), view)
        return unpack(results)
    end
end

ApplyFinalOrderScoutPresentation = function(shell)
    shell = shell or GetShell()
    if not shell then return end
    local view = GetView(shell)
    if not view then return end
    activeView = view

    WrapViewRefresh(view)
    ApplyModeCopy(view)
    HideLegacyVisualSuppression(view)
    RefreshSavedChannelChecks(view)
    RefreshHeaderCraftingControl(shell, view)
end

local priorApply = _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation
if type(priorApply) == "function" then
    _G.BearMinimum_ApplyCommunitiesNonMessagesReferencePresentation = function(shell, refreshContent)
        local results = { priorApply(shell, refreshContent) }
        ApplyFinalOrderScoutPresentation(shell)
        return unpack(results)
    end
end

if type(BearMinimum_RefreshCommunitiesSplitStatusControls) == "function" then
    hooksecurefunc("BearMinimum_RefreshCommunitiesSplitStatusControls", function()
        ApplyFinalOrderScoutPresentation()
    end)
end
if type(COS_SetOrderScoutAvailabilityMode) == "function" then
    hooksecurefunc("COS_SetOrderScoutAvailabilityMode", function()
        ApplyFinalOrderScoutPresentation()
    end)
end

local function Attach()
    local shell = GetShell()
    if not shell then return end
    if shell.HookScript and not shell.BearMinimumOrderScoutFinalShow179 then
        shell.BearMinimumOrderScoutFinalShow179 = true
        shell:HookScript("OnShow", function()
            ApplyFinalOrderScoutPresentation(shell)
        end)
    end
    ApplyFinalOrderScoutPresentation(shell)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", Attach)

Attach()
