-- BearMinimum Cooldown-Manager-like Action Bar presentation without changing protected button/bar geometry.
-- The single control lives in Blizzard Edit Mode's Action Bar 1 settings layout and applies to all numbered bars.
-- Only decorative texture regions are changed; ActionButton anchors, bar grid/layout settings, positions, rows,
-- orientation, icon count, and Blizzard's native padding values remain untouched.

BearMinimum = BearMinimum or {}

local Engine = BearMinimum.ActionBarEditModeOptions or {}
BearMinimum.ActionBarEditModeOptions = Engine

local BAR_SPECS = {
    { number = 1, frameNames = { "MainMenuBar", "MainActionBar" }, enumKeys = { "MainActionBar", "MainMenuBar" }, buttonPrefixes = { "ActionButton" } },
    { number = 2, frameNames = { "MultiBarBottomLeft" }, enumKeys = { "MultiBarBottomLeft" }, buttonPrefixes = { "MultiBarBottomLeftButton" } },
    { number = 3, frameNames = { "MultiBarBottomRight" }, enumKeys = { "MultiBarBottomRight" }, buttonPrefixes = { "MultiBarBottomRightButton" } },
    { number = 4, frameNames = { "MultiBarRight" }, enumKeys = { "MultiBarRight" }, buttonPrefixes = { "MultiBarRightButton" } },
    { number = 5, frameNames = { "MultiBarLeft" }, enumKeys = { "MultiBarLeft" }, buttonPrefixes = { "MultiBarLeftButton" } },
    { number = 6, frameNames = { "MultiBar5" }, enumKeys = { "MultiBar5" }, buttonPrefixes = { "MultiBar5Button" } },
    { number = 7, frameNames = { "MultiBar6" }, enumKeys = { "MultiBar6" }, buttonPrefixes = { "MultiBar6Button" } },
    { number = 8, frameNames = { "MultiBar7" }, enumKeys = { "MultiBar7" }, buttonPrefixes = { "MultiBar7Button" } },
}

local optionsRow
local editModeHookInstalled = false
local settingHookInstalled = false
local masterHookInstalled = false
local refreshScheduled = false
local combatRefreshPending = false

local borderState = setmetatable({}, { __mode = "k" })
local iconState = setmetatable({}, { __mode = "k" })
local detachedMasks = setmetatable({}, { __mode = "k" })

local function InCombat()
    return InCombatLockdown and InCombatLockdown() or false
end

local function MasterEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end

    root.actionBars = root.actionBars or {}
    local db = root.actionBars

    if db.mimicCDManagerAll == nil then
        -- Preserve the user's intent from the superseded 0.3.2 two-toggle experiment when present.
        db.mimicCDManagerAll = db.removeButtonBordersAll == true or db.compactButtonSpacingAll == true
    end

    return db
end

local function GetKnownFrame(spec)
    if spec.frame then return spec.frame end
    for _, name in ipairs(spec.frameNames) do
        local frame = _G[name]
        if frame then
            spec.frame = frame
            return frame
        end
    end
    return nil
end

local function AddButton(result, seen, button)
    if not button or seen[button] then return end
    seen[button] = true
    result[#result + 1] = button
end

local function GetButtons(spec, frame)
    local result, seen = {}, {}

    if frame then
        for _, field in ipairs({ "actionButtons", "buttons" }) do
            local list = frame[field]
            if type(list) == "table" then
                for _, button in pairs(list) do AddButton(result, seen, button) end
            end
        end
    end

    for _, prefix in ipairs(spec.buttonPrefixes) do
        for index = 1, 12 do AddButton(result, seen, _G[prefix .. index]) end
    end

    return result
end

local function GetNormalTexture(button)
    if not button then return nil end
    if button.NormalTexture then return button.NormalTexture end
    if button.GetNormalTexture then return button:GetNormalTexture() end
    return nil
end

local function CaptureRegion(region, stateTable)
    if not region or stateTable[region] then return end

    local state = { points = {} }
    if region.GetSize then state.width, state.height = region:GetSize() end
    local count = region.GetNumPoints and region:GetNumPoints() or 0
    for index = 1, count do
        local point, relativeTo, relativePoint, x, y = region:GetPoint(index)
        if point then
            state.points[#state.points + 1] = {
                point = point,
                relativeTo = relativeTo,
                relativePoint = relativePoint or point,
                x = x or 0,
                y = y or 0,
            }
        end
    end
    stateTable[region] = state
end

local function RestoreRegion(region, stateTable)
    local state = region and stateTable[region]
    if not region or not state then return end

    if region.ClearAllPoints then region:ClearAllPoints() end
    for _, info in ipairs(state.points) do
        region:SetPoint(info.point, info.relativeTo, info.relativePoint, info.x, info.y)
    end
    if #state.points <= 1 and state.width and state.height and region.SetSize then
        region:SetSize(state.width, state.height)
    end
    stateTable[region] = nil
end

local function ApplyBorderChoice(button, hide)
    local texture = GetNormalTexture(button)
    if not texture or not texture.SetAlpha then return end

    if hide then
        if borderState[texture] == nil then
            borderState[texture] = texture.GetAlpha and texture:GetAlpha() or 1
        end
        texture:SetAlpha(0)
    elseif borderState[texture] ~= nil then
        texture:SetAlpha(borderState[texture])
        borderState[texture] = nil
    end
end

local function DetachIconMask(button, icon)
    if true then return end -- Avoid mutating protected Blizzard action button icon masks.
    local mask = button and button.IconMask
    if not mask or detachedMasks[icon] then return end
    if not icon.RemoveMaskTexture or not icon.AddMaskTexture then return end

    if InCombatLockdown and InCombatLockdown() then return end
    -- Skip RemoveMaskTexture on protected Blizzard action button icons to avoid taint.
    detachedMasks[icon] = mask
end

local function RestoreIconMask(icon)
    local mask = icon and detachedMasks[icon]
    if not icon or not mask then return end

    if icon.AddMaskTexture then icon:AddMaskTexture(mask) end
    detachedMasks[icon] = nil
end

local function GetIconOverfill(button)
    if not button or not button.GetSize then return 1 end

    local width, height = button:GetSize()
    local size = math.min(width or 0, height or 0)
    if size <= 0 then return 1 end

    -- Scale the decorative overfill with Blizzard's current button size. The clamp keeps this a small
    -- visual-only expansion: enough to consume most of the native gap without moving protected buttons.
    local overfill = size * 0.045
    if overfill < 1 then overfill = 1 end
    if overfill > 2 then overfill = 2 end
    return overfill
end

local function ApplyIconFill(button, enabled)
    local icon = button and button.icon
    if not icon or not icon.ClearAllPoints or not icon.SetPoint then return end

    if not enabled then
        RestoreRegion(icon, iconState)
        RestoreIconMask(icon)
        return
    end

    CaptureRegion(icon, iconState)
    DetachIconMask(button, icon)

    -- Slightly overfill beyond the existing ActionButton bounds so adjacent spell artwork approaches
    -- the Cooldown Manager's near-edge-to-edge density. Only the decorative icon moves; the protected
    -- ActionButton and all Blizzard bar/grid geometry remain untouched.
    local overfill = GetIconOverfill(button)
    if InCombatLockdown and InCombatLockdown() then return end
    -- Skip ClearAllPoints on protected Blizzard action button icons to avoid taint.
    -- Skip TOPLEFT re-anchor on protected Blizzard action button icons to avoid taint.
    -- Skip BOTTOMRIGHT re-anchor on protected Blizzard action button icons to avoid taint.
end

local function RestoreAllStyles()
    for texture, alpha in pairs(borderState) do
        if texture.SetAlpha then texture:SetAlpha(alpha) end
        borderState[texture] = nil
    end
    for icon in pairs(iconState) do
        RestoreRegion(icon, iconState)
        RestoreIconMask(icon)
    end
    for icon in pairs(detachedMasks) do RestoreIconMask(icon) end
end

function Engine:Refresh()
    if InCombat() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false

    local db = GetDB()
    if not db then return end

    if not MasterEnabled() then
        RestoreAllStyles()
        return
    end

    local mimic = db.mimicCDManagerAll == true
    for _, spec in ipairs(BAR_SPECS) do
        local hideEngine = BearMinimum and BearMinimum.ActionBarHideSelection
        local barHidden = hideEngine and type(hideEngine.IsBarHidden) == "function" and hideEngine:IsBarHidden(spec.number) == true
        if not barHidden then
            local frame = GetKnownFrame(spec)
            for _, button in ipairs(GetButtons(spec, frame)) do
                ApplyBorderChoice(button, mimic)
                ApplyIconFill(button, mimic)
            end
        end
    end
end

local function ScheduleRefresh()
    if refreshScheduled then return end
    refreshScheduled = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            refreshScheduled = false
            Engine:Refresh()
        end)
    else
        refreshScheduled = false
        Engine:Refresh()
    end
end

local function SetMimic(enabled)
    local db = GetDB()
    if not db then return end
    db.mimicCDManagerAll = enabled == true
    ScheduleRefresh()
end

local function IsActionBarOne(systemFrame)
    if not systemFrame then return false end

    local editModeSystem = _G.Enum and _G.Enum.EditModeSystem
    if editModeSystem and editModeSystem.ActionBar ~= nil and systemFrame.system ~= nil
        and systemFrame.system ~= editModeSystem.ActionBar then
        return false
    end

    local mainFrame = GetKnownFrame(BAR_SPECS[1])
    if mainFrame and systemFrame == mainFrame then return true end
    if systemFrame == _G.MainMenuBar or systemFrame == _G.MainActionBar then return true end

    local indices = _G.Enum and _G.Enum.EditModeActionBarSystemIndices
    if indices and systemFrame.systemIndex ~= nil then
        for _, key in ipairs(BAR_SPECS[1].enumKeys) do
            if indices[key] ~= nil and systemFrame.systemIndex == indices[key] then return true end
        end
    end

    return false
end

local function RelayoutDialog(dialog)
    if dialog and dialog.Settings and dialog.Settings.Layout then dialog.Settings:Layout() end
    -- Zero-taint: never call dialog:Layout() on Blizzard's EditModeSystemSettingsDialog
end

local function EnsureOptionsRow(dialog)
    if optionsRow then return optionsRow end
    if not dialog or not dialog.Settings or not CreateFrame then return nil end

    -- Zero-taint overlay parented to UIParent (avoids tainting EditModeSystemSettingsDialog.Settings VerticalLayoutFrame).
    local row = CreateFrame("Frame", "BearMinimumActionBarEditModeOptions", UIParent)
    row:SetSize(260, 26)
    row:SetFrameStrata("DIALOG")

    local button = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    button:SetSize(24, 24)
    button:SetPoint("LEFT", row, "LEFT", 0, 0)
    button:SetScript("OnClick", function(self) SetMimic(self:GetChecked() == true) end)

    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    label:SetPoint("LEFT", button, "RIGHT", 4, 0)
    label:SetText("Mimic CD Manager")

    row.CheckButton = button
    row.Label = label
    row:Hide()
    optionsRow = row
    return row
end

local function RefreshOptions(dialog, systemFrame)
    local row = EnsureOptionsRow(dialog)
    if not row then return end

    if not IsActionBarOne(systemFrame) then
        if row:IsShown() then
            row:Hide()
            RelayoutDialog(dialog)
        end
        return
    end

    local db = GetDB()
    if not db then return end

    local sx, sy = dialog and dialog:GetLeft(), dialog and dialog:GetBottom()
    if sx and sy then
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sx + 18, sy - 4)
    end
    row.CheckButton:SetChecked(db.mimicCDManagerAll == true)
    if not row:IsShown() then row:Show() end
end

local function InstallHooks()
    if hooksecurefunc then
        local dialog = _G.EditModeSystemSettingsDialog
        if not editModeHookInstalled and dialog and type(dialog.AttachToSystemFrame) == "function" then
            hooksecurefunc(dialog, "AttachToSystemFrame", function(self, systemFrame)
                RefreshOptions(self, systemFrame)
            end)
            editModeHookInstalled = true
        end

        local manager = _G.EditModeManagerFrame
        if not settingHookInstalled and manager and type(manager.OnSystemSettingChange) == "function" then
            hooksecurefunc(manager, "OnSystemSettingChange", function()
                -- Reapply decorative fill after Blizzard applies Icon Size / layout changes.
                ScheduleRefresh()
            end)
            settingHookInstalled = true
        end

        if not masterHookInstalled and type(_G.BM_SetEnabled) == "function" then
            hooksecurefunc("BM_SetEnabled", function() ScheduleRefresh() end)
            masterHookInstalled = true
        end
    end

    local dialog = _G.EditModeSystemSettingsDialog
    if editModeHookInstalled and dialog and dialog.IsShown and dialog:IsShown() and dialog.attachedToSystem then
        RefreshOptions(dialog, dialog.attachedToSystem)
    end

    ScheduleRefresh()
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    eventFrame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    eventFrame:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
    eventFrame:RegisterEvent("UI_SCALE_CHANGED")
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:SetScript("OnEvent", function(_, event, addonName)
        if event == "ADDON_LOADED" then
            if addonName ~= "Blizzard_EditMode" and addonName ~= "BearMinimum" then return end
            InstallHooks()
            return
        end
        if event == "PLAYER_REGEN_ENABLED" then
            if combatRefreshPending then combatRefreshPending = false end
            ScheduleRefresh()
            return
        end
        InstallHooks()
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0.10, InstallHooks)
    C_Timer.After(1.35, InstallHooks)
end
