-- BearMinimum durable split-status visual owner.
-- Sole owner of the native-styled Blizzard/crafting dropdowns and descriptor labels.
-- Binds to the durable shell/display lifecycle; it does not wrap navigation routes.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local visualControls
local RefreshVisualControls
local shellLifecycleBound = false

local function FormatChoice(def)
    if type(def) ~= "table" then return "" end
    local label = tostring(def.label or def.key or "")
    local icon = tostring(def.icon or "")
    if icon ~= "" then return "|T" .. icon .. ":14:14:0:0|t " .. label end
    return label
end

local function FindDefinition(definitions, key)
    for _, def in ipairs(definitions or {}) do
        if def and def.key == key then return def end
    end
    return nil
end

local function GetNativeGuildDropdownSize()
    local reference = _G.CommunitiesFrame and _G.CommunitiesFrame.StreamDropdown
    if reference and reference.GetWidth and reference.GetHeight then
        local width = tonumber(reference:GetWidth()) or 0
        local height = tonumber(reference:GetHeight()) or 0
        if width > 0 and height > 0 then return width, height end
    end
    return 160, 24
end

local function CreateNativeStyledDropdown(parent, name, getDefinitions, getCurrent, setCurrent)
    local dropdown = CreateFrame("DropdownButton", name, parent, "WowStyle1DropdownTemplate")
    local width, height = GetNativeGuildDropdownSize()
    dropdown:SetSize(width, height)
    dropdown:SetFrameLevel((parent:GetFrameLevel() or 1) + 190)
    dropdown:SetupMenu(function(_, rootDescription)
        for _, def in ipairs(getDefinitions() or {}) do
            if type(def) == "table" and def.key then
                rootDescription:CreateRadio(
                    FormatChoice(def),
                    function(key) return getCurrent() == key end,
                    function(key)
                        setCurrent(key)
                        RefreshVisualControls()
                    end,
                    def.key
                )
            end
        end
    end)
    dropdown.BearMinimumGetDefinitions = getDefinitions
    dropdown.BearMinimumGetCurrent = getCurrent
    return dropdown
end

local function CreateHeaderLabel(parent, text, justify)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetText(text)
    label:SetTextColor(1, 0.82, 0, 1)
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    label:SetWidth(math.ceil((label.GetStringWidth and label:GetStringWidth() or 84) + 2))
    label:SetHeight(16)
    return label
end

local function RefreshDropdown(dropdown)
    if not dropdown then return end
    local definitions = dropdown.BearMinimumGetDefinitions and dropdown.BearMinimumGetDefinitions() or {}
    local current = dropdown.BearMinimumGetCurrent and dropdown.BearMinimumGetCurrent() or nil
    local def = FindDefinition(definitions, current)
    if dropdown.SetDefaultText then dropdown:SetDefaultText(FormatChoice(def)) end
    if dropdown.GenerateMenu then dropdown:GenerateMenu() end
end

local function AttachVisibilityHooks(shell)
    if not shell or shell.BearMinimumNativeStatusVisualHooksAttached then return end
    shell.BearMinimumNativeStatusVisualHooksAttached = true

    for _, button in pairs(shell.BearMinimumWhispersModuleTabs or {}) do
        if button and button.HookScript then
            button:HookScript("OnClick", function() RefreshVisualControls() end)
        end
    end

    local display = shell.MaximizeMinimizeFrame
    if display then
        for _, button in ipairs({ display.MinimizeButton, display.MaximizeButton }) do
            if button and button.HookScript then
                button:HookScript("OnClick", function() RefreshVisualControls() end)
            end
        end
    end
end

local function EnsureVisualControls()
    local shell = _G[SHELL_NAME]
    if not shell then return nil end
    AttachVisibilityHooks(shell)
    if visualControls then return visualControls end

    local presence = CreateNativeStyledDropdown(
        shell,
        "BearMinimumCommunitiesNativePresenceDropdown",
        function() return type(COS_GetPresenceStatusDefinitions) == "function" and COS_GetPresenceStatusDefinitions() or {} end,
        function() return type(COS_GetPresenceStatusMode) == "function" and COS_GetPresenceStatusMode() or "available" end,
        function(key) if type(COS_SetPresenceStatusMode) == "function" then COS_SetPresenceStatusMode(key) end end
    )
    presence:SetPoint("TOPLEFT", shell, "TOPLEFT", 188, -32)

    local presenceLabel = CreateHeaderLabel(shell, "Blizzard Status", "RIGHT")
    presenceLabel:SetPoint("RIGHT", presence, "LEFT", -6, 0)

    local crafting = CreateNativeStyledDropdown(
        shell,
        "BearMinimumCommunitiesNativeCraftingDropdown",
        function() return type(COS_GetOrderScoutAvailabilityDefinitions) == "function" and COS_GetOrderScoutAvailabilityDefinitions() or {} end,
        function() return type(COS_GetOrderScoutAvailabilityMode) == "function" and COS_GetOrderScoutAvailabilityMode() or "prospecting" end,
        function(key) if type(COS_SetOrderScoutAvailabilityMode) == "function" then COS_SetOrderScoutAvailabilityMode(key) end end
    )
    local nativeWidth = tonumber(presence:GetWidth()) or 160
    local nativeHeight = tonumber(presence:GetHeight()) or 24
    crafting:SetSize(math.max(220, nativeWidth + 35), nativeHeight)

    local craftingLabel = CreateHeaderLabel(shell, "Crafting Status", "LEFT")
    craftingLabel:SetPoint("LEFT", presence, "RIGHT", 12, 0)
    crafting:SetPoint("LEFT", craftingLabel, "RIGHT", 6, 0)

    visualControls = {
        presence = presence,
        crafting = crafting,
        presenceLabel = presenceLabel,
        craftingLabel = craftingLabel,
    }
    shell.BearMinimumNativeSplitStatusControls = visualControls
    shell.BearMinimumStatusDescriptorLabels = {
        presence = presenceLabel,
        crafting = craftingLabel,
    }
    return visualControls
end

RefreshVisualControls = function()
    local shell = _G[SHELL_NAME]
    if not shell then return false end
    local controls = EnsureVisualControls()
    if not controls then return false end

    RefreshDropdown(controls.presence)
    RefreshDropdown(controls.crafting)

    local show = shell:IsShown()
        and shell.BearMinimumCommunitiesMinimized ~= true
        and (shell.BearMinimumActiveWhispersView or "messages") == "messages"
    controls.presence:SetShown(show)
    controls.crafting:SetShown(show)
    controls.presenceLabel:SetShown(show)
    controls.craftingLabel:SetShown(show)
    return true
end

_G.BearMinimum_RefreshCommunitiesSplitStatusVisuals = RefreshVisualControls

local function BindDurableShellLifecycle()
    if shellLifecycleBound then return end
    if type(hooksecurefunc) ~= "function" then return end
    if type(_G.BearMinimum_EnsureCommunitiesShell) ~= "function" then return end

    hooksecurefunc("BearMinimum_EnsureCommunitiesShell", function()
        RefreshVisualControls()
    end)
    if type(_G.BearMinimum_ApplyCommunitiesDisplayMode) == "function" then
        hooksecurefunc("BearMinimum_ApplyCommunitiesDisplayMode", function()
            RefreshVisualControls()
        end)
    end
    shellLifecycleBound = true
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("BN_INFO_CHANGED")
eventFrame:RegisterEvent("BN_FRIEND_INFO_CHANGED")
eventFrame:SetScript("OnEvent", function()
    RefreshVisualControls()
end)

BindDurableShellLifecycle()
RefreshVisualControls()
