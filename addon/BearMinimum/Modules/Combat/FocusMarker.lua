-- BearMinimum: BearMinimum Mythic+ FocusTargetMarker
-- Secure keybind: current target -> focus + marker.

BearMinimum = BearMinimum or {}

local BearMinimum = BearMinimum
local FocusMarker = BearMinimum.FocusMarker or {}
BearMinimum.FocusMarker = FocusMarker

FocusMarker.title = "FocusTargetMarker"
FocusMarker.description = "Creates a keybindable macro that focuses your current target and applies your selected marker."
FocusMarker.defaultEnabled = false
FocusMarker.initialized = FocusMarker.initialized or false

local DEFAULT_MARKER = 8 -- Skull
local TARGET_RAID_TARGET_BUTTON_NAME = "BearMinimumFocusMarkerTargetRaidTargetButton"

local MARKERS = {
    { id = 1, name = "Star" },
    { id = 2, name = "Circle" },
    { id = 3, name = "Diamond" },
    { id = 4, name = "Triangle" },
    { id = 5, name = "Moon" },
    { id = 6, name = "Square" },
    { id = 7, name = "Cross" },
    { id = 8, name = "Skull" },
}

local MARKER_NAMES = {}
for _, marker in ipairs(MARKERS) do
    MARKER_NAMES[marker.id] = marker.name
end

local function NormalizeMarker(value)
    local marker = tonumber(value) or DEFAULT_MARKER
    if marker < 1 or marker > 8 then marker = DEFAULT_MARKER end
    return marker
end

local function GetMarkerName(markerIndex)
    markerIndex = NormalizeMarker(markerIndex)
    return MARKER_NAMES[markerIndex] or "Skull"
end

local function GetFocusMarkerDB()
    local db = BM_DB and BM_DB()
    if not db then return nil end

    db.focusMarker = db.focusMarker or {}
    local fdb = db.focusMarker
    if fdb.markerIndex == nil then fdb.markerIndex = DEFAULT_MARKER end

    fdb.markerIndex = NormalizeMarker(fdb.markerIndex)

    return fdb
end

local function BuildMacroText(markerIndex)
    markerIndex = NormalizeMarker(markerIndex)

    -- /focus and /click are Blizzard-secure slash commands. Focus Marker is
    -- intentionally current-target only: focus the current target, then delegate
    -- the marker to SecureActionButtonTemplate's native raidtarget action.
    return table.concat({
        "/focus",
        "/tm " .. markerIndex,
    }, "\n")
end

local PRIMARY_MACRO_NAME = "BearMinimumFocusMarker"
local PRIMARY_MACRO_ICON = 132219

local LEGACY_MACRO_NAMES = {
    PRIMARY_MACRO_NAME,
    "AutoFocusMarker",
    "BearMinimum Focus Marker",
    "FocusTargetMarker",
    "Focus Target Marker",
    "TargetFocusMarker",
    "Target Focus Marker",
    "Target Focus",
    "BearMinimumFocusMarker",
    "CSFocusMarker",
}

local function FindMacroIndexByName(name)
    if not name or name == "" then return nil end

    if GetMacroIndexByName then
        local index = GetMacroIndexByName(name)
        if index and index > 0 then return index end
    end

    if GetMacroInfo then
        for i = 1, 120 do
            local macroName = GetMacroInfo(i)
            if macroName == name then return i end
        end
    end

    return nil
end

local function SafeEditMacro(index, name, icon, body)
    if not index or not body or not EditMacro then return false end
    local ok = pcall(EditMacro, index, name or PRIMARY_MACRO_NAME, icon or PRIMARY_MACRO_ICON, body)
    return ok == true
end

local function SafeCreateMacro(name, icon, body)
    if not name or not body or not CreateMacro then return false end
    local ok = pcall(CreateMacro, name, icon or PRIMARY_MACRO_ICON, body, nil)
    return ok == true
end

local function WriteFocusMacro(markerIndex)
    if InCombatLockdown and InCombatLockdown() then
        FocusMarker.pendingLegacyMacroRepair = true
        return false
    end

    FocusMarker.pendingLegacyMacroRepair = false

    if not GetMacroInfo then return false end

    local body = BuildMacroText(markerIndex)
    local wrotePrimary = false

    for _, name in ipairs(LEGACY_MACRO_NAMES) do
        local index = FindMacroIndexByName(name)
        if index then
            local macroName, icon, currentBody = GetMacroInfo(index)
            if currentBody ~= body then
                SafeEditMacro(index, macroName or name, icon or PRIMARY_MACRO_ICON, body)
            end
            if name == PRIMARY_MACRO_NAME then wrotePrimary = true end
        end
    end

    if not wrotePrimary and not FindMacroIndexByName(PRIMARY_MACRO_NAME) then
        SafeCreateMacro(PRIMARY_MACRO_NAME, PRIMARY_MACRO_ICON, body)
    end

    return true
end

local function EnsureRaidTargetButton(markerIndex)
    local button = _G[TARGET_RAID_TARGET_BUTTON_NAME]
    if not button then
        button = CreateFrame("Button", TARGET_RAID_TARGET_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    end

    if not InCombatLockdown or not InCombatLockdown() then
        button:RegisterForClicks("AnyUp", "AnyDown")
        button:SetAttribute("useOnKeyDown", false)
        button:SetAttribute("type1", "raidtarget")
        button:SetAttribute("type", "raidtarget")
        button:SetAttribute("unit", "target")
        button:SetAttribute("marker", NormalizeMarker(markerIndex))
        button:SetAttribute("action", "toggle")
    end

    FocusMarker.targetRaidTargetButton = button
    return button
end

local function EnsureSecureButton()
    local button = _G.BearMinimumFocusMarkerButton or FocusMarker.secureButton
    if not button then
        button = CreateFrame("Button", "BearMinimumFocusMarkerButton", UIParent, "SecureActionButtonTemplate")
    end

    if not InCombatLockdown or not InCombatLockdown() then
        button:RegisterForClicks("AnyDown")
        button:SetAttribute("type1", "macro")
        button:SetAttribute("type", "macro")
        button:SetAttribute("pressAndHoldAction", true)
    end

    FocusMarker.secureButton = button
    return button
end

local function GetGroupChatChannel()
    if not IsInGroup or not IsInGroup() then return nil end

    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    end

    if IsInRaid and IsInRaid() then
        return "RAID"
    end

    return "PARTY"
end

function FocusMarker:GetMarkerIndex()
    local db = GetFocusMarkerDB()
    return NormalizeMarker(db and db.markerIndex)
end

function FocusMarker:GetMarkerName()
    return GetMarkerName(self:GetMarkerIndex())
end

function FocusMarker:UpdateSecureMacro()
    if InCombatLockdown and InCombatLockdown() then
        self.pendingMacroUpdate = true
        return
    end

    self.pendingMacroUpdate = false

    local markerIndex = self:GetMarkerIndex()
    local macroText = BuildMacroText(markerIndex)

    EnsureRaidTargetButton(markerIndex)

    local button = EnsureSecureButton()
    button:SetAttribute("type1", "macro")
    button:SetAttribute("type", "macro")
    button:SetAttribute("macrotext1", macroText)
    button:SetAttribute("macrotext", macroText)

    WriteFocusMacro(markerIndex)
end

function FocusMarker:Apply()
    self:UpdateSecureMacro()
end

function FocusMarker:SetMarker(markerIndex)
    local db = GetFocusMarkerDB()
    if not db then return end

    db.markerIndex = NormalizeMarker(markerIndex)
    self:UpdateSecureMacro()
end

-- ready-check eligibility only. Never gate the manual focus marker.
local READY_CHECK_INTERRUPTS = {
    DEATHKNIGHT={47528}, DEMONHUNTER={183752}, DRUID={106839,78675},
    EVOKER={351338}, HUNTER={147362,187707}, MAGE={2139},
    MONK={116705}, PALADIN={96231}, PRIEST={15487}, ROGUE={1766},
    SHAMAN={57994}, WARLOCK={132409}, WARRIOR={6552},
}

local function ReadyCheckSpellKnown(id, pet)
    local banks=Enum and Enum.SpellBookSpellBank
    local bank=banks and (pet and banks.Pet or banks.Player)
    if bank==nil or not C_SpellBook or type(C_SpellBook.IsSpellKnown)~="function" then return false end
    local ok,known=pcall(C_SpellBook.IsSpellKnown,id,bank)
    if not ok or (issecretvalue and issecretvalue(known)) or (canaccessvalue and not canaccessvalue(known)) then return false end
    return known==true
end

local function CanAnnounceInterrupt()
    if type(GetSpecialization)~="function" or type(GetSpecializationInfo)~="function" or type(UnitClass)~="function" then return false end
    local index=GetSpecialization()
    if not index then return false end
    local specID,_,_,_,role=GetSpecializationInfo(index)
    local _,class=UnitClass("player")
    if role=="HEALER" then
        return class=="SHAMAN" and specID==264 and ReadyCheckSpellKnown(57994,false)
    end
    if role~="DAMAGER" and role~="TANK" then return false end
    for _,id in ipairs(READY_CHECK_INTERRUPTS[class] or {}) do
        if ReadyCheckSpellKnown(id,false) then return true end
    end
    return class=="WARLOCK" and ReadyCheckSpellKnown(19647,true) or false
end

function FocusMarker:AnnounceReadyCheck()
    if BM_IsEnabled and not BM_IsEnabled() then return end
    if self.readyCheckAnnounced then return end
    if IsInRaid and IsInRaid() then return end
    if not CanAnnounceInterrupt() then return end

    local channel = GetGroupChatChannel()
    if not channel or not SendChatMessage then return end

    local markerIndex = self:GetMarkerIndex()
    local markerName = GetMarkerName(markerIndex)
    local markerIcon = string.format("{rt%d}", markerIndex)
    local message = "My focus interrupt will be " .. markerIcon .. " " .. markerName

    self.readyCheckAnnounced = true
    SendChatMessage(message, channel)
end

function FocusMarker:Enable()
    self:UpdateSecureMacro()

    if not self.eventFrame then
        self.eventFrame = CreateFrame("Frame")
        self.eventFrame:SetScript("OnEvent", function(_, event)
            if event == "READY_CHECK" then
                FocusMarker:AnnounceReadyCheck()
                return
            end

            if event == "READY_CHECK_FINISHED" or event == "GROUP_LEFT" then
                FocusMarker.readyCheckAnnounced = false
                return
            end

            if event == "PLAYER_REGEN_ENABLED" and not FocusMarker.pendingMacroUpdate and not FocusMarker.pendingLegacyMacroRepair then
                return
            end

            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    if FocusMarker and FocusMarker.UpdateSecureMacro then
                        FocusMarker:UpdateSecureMacro()
                    end
                end)
            elseif FocusMarker and FocusMarker.UpdateSecureMacro then
                FocusMarker:UpdateSecureMacro()
            end
        end)
    end

    self.eventFrame:RegisterEvent("PLAYER_LOGIN")
    self.eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    self.eventFrame:RegisterEvent("READY_CHECK")
    self.eventFrame:RegisterEvent("READY_CHECK_FINISHED")
    self.eventFrame:RegisterEvent("GROUP_LEFT")
end

function FocusMarker:Disable()
    if self.eventFrame then self.eventFrame:UnregisterAllEvents() end
end

local function UIDropDownText(markerIndex)
    return GetMarkerName(markerIndex)
end

function BM_FocusMarker_GetMarker()
    return FocusMarker:GetMarkerIndex()
end

function BM_FocusMarker_SetMarker(markerIndex)
    FocusMarker:SetMarker(markerIndex)
end

function FocusMarker:BuildOptions(parent, anchor)
    local db = GetFocusMarkerDB()
    if not db then return 0 end

    local markerLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    markerLabel:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
    markerLabel:SetText("Marker")
    markerLabel:SetJustifyH("LEFT")

    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("LEFT", markerLabel, "RIGHT", 8, -2)
    UIDropDownMenu_SetWidth(dropdown, 150)
    UIDropDownMenu_SetText(dropdown, UIDropDownText(db.markerIndex))

    UIDropDownMenu_Initialize(dropdown, function(_, level)
        for _, marker in ipairs(MARKERS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = marker.name
            info.checked = NormalizeMarker(GetFocusMarkerDB().markerIndex) == marker.id
            info.func = function()
                FocusMarker:SetMarker(marker.id)
                UIDropDownMenu_SetText(dropdown, UIDropDownText(marker.id))
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    return 34
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    FocusMarker:Enable()
end)
