-- BearMinimum-owned Stance Bar mouseover control for Blizzard Edit Mode.
-- Hooks the live settings-dialog instance only when a system is attached.
-- Non-Stance systems receive no BearMinimum relayout or Blizzard-setting mutation.

local REQUESTED_KEY = "mouseoverStanceBarOptimized"
local LEGACY_KEY = "mouseoverStanceBar"

local editModeOption
local hookInstalled = false

local function GetVisibilityDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.visibility = root.visibility or {}
    local db = root.visibility
    if db[REQUESTED_KEY] == nil then db[REQUESTED_KEY] = db[LEGACY_KEY] == true end
    db[LEGACY_KEY] = nil
    return db
end

local function RefreshStanceEngine()
    local tools = _G.BearMinimum and _G.BearMinimum
    local engine = tools and tools.StanceBarMouseoverPerformance
    if engine and type(engine.Refresh) == "function" then
        engine:Refresh()
    end
end

local function SetMouseoverEnabled(enabled)
    local db = GetVisibilityDB()
    if not db then return end
    db[REQUESTED_KEY] = enabled == true
    db[LEGACY_KEY] = nil
    RefreshStanceEngine()
end

local function IsStanceSystem(systemFrame)
    if not systemFrame then return false end
    if systemFrame == _G.StanceBar or systemFrame == _G.StanceBarFrame then return true end

    local actionBarIndices = _G.Enum and _G.Enum.EditModeActionBarSystemIndices
    local stanceIndex = actionBarIndices and actionBarIndices.StanceBar or 11
    if systemFrame.systemIndex ~= stanceIndex then return false end

    local editModeSystem = _G.Enum and _G.Enum.EditModeSystem
    if editModeSystem and editModeSystem.ActionBar ~= nil then
        return systemFrame.system == editModeSystem.ActionBar
    end
    return true
end

local function EnsureOption(dialog)
    if editModeOption then return editModeOption end
    if not dialog or not dialog.Buttons or not dialog.Buttons.RevertChangesButton or not CreateFrame then return nil end

    local option = CreateFrame("Frame", "BearMinimumStanceBarMouseoverLiveEditModeOption", UIParent)
    option:SetSize(170, 28)
    option:SetFrameStrata("DIALOG")
    if dialog.GetFrameLevel and option.SetFrameLevel then
        option:SetFrameLevel((dialog:GetFrameLevel() or 0) + 20)
    end
    local btnRef = dialog.Buttons.RevertChangesButton
    local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
    local bh = (btnRef:GetHeight() or 22) * 0.5
    if rx and ry then
        option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 12, ry + bh)
    end

    local button = CreateFrame("CheckButton", nil, option, "UICheckButtonTemplate")
    button:SetSize(24, 24)
    button:SetPoint("LEFT", option, "LEFT", 0, 0)
    button:SetScript("OnClick", function(self)
        SetMouseoverEnabled(self:GetChecked() == true)
    end)

    local label = option:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
    label:SetPoint("LEFT", button, "RIGHT", 2, 0)
    label:SetText("Mouseover")

    option.Button = button
    option.Label = label
    option:Hide()
    editModeOption = option
    return option
end

local function RefreshOption(dialog, systemFrame)
    if not IsStanceSystem(systemFrame) then
        if editModeOption then editModeOption:Hide() end
        return
    end

    local option = EnsureOption(dialog)
    if not option then return end
    local btnRef = dialog and dialog.Buttons and dialog.Buttons.RevertChangesButton
    if btnRef then
        local rx, ry = btnRef:GetRight(), btnRef:GetBottom()
        local bh = (btnRef:GetHeight() or 22) * 0.5
        if rx and ry then
            option:ClearAllPoints()
            option:SetPoint("LEFT", UIParent, "BOTTOMLEFT", rx + 12, ry + bh)
        end
    end
    local db = GetVisibilityDB()
    option.Button:SetChecked(db and db[REQUESTED_KEY] == true or false)
    option:Show()
end

local function InstallHook()
    if hookInstalled or not hooksecurefunc then return end
    local dialog = _G.EditModeSystemSettingsDialog
    if not dialog or type(dialog.AttachToSystemFrame) ~= "function" then return end

    hooksecurefunc(dialog, "AttachToSystemFrame", function(self, systemFrame)
        RefreshOption(self, systemFrame)
    end)
    hookInstalled = true

    if dialog.IsShown and dialog:IsShown() and dialog.attachedToSystem then
        RefreshOption(dialog, dialog.attachedToSystem)
    end
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("ADDON_LOADED")
    eventFrame:SetScript("OnEvent", function(_, event, addonName)
        if event == "ADDON_LOADED" and addonName ~= "Blizzard_EditMode" then return end
        InstallHook()
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(0.10, InstallHook)
    C_Timer.After(1.35, InstallHook)
end
