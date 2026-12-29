local TT_SOURCE_TYPE_NAMES = {
    [1] = "Drop",
    [2] = "Quest",
    [3] = "Vendor",
    [4] = "Profession",
    [5] = "Pet Battle",
    [6] = "Achievement",
    [7] = "World Event",
    [8] = "Promotion",
    [9] = "TCG",
    [10] = "Shop",
    [11] = "Trading Post",
}
local function ttGetMountSourceLabel()
    return ""
end

-- BearMinimum: Rarest Mounts (zero OnUpdate, zero login scan, zero SavedVariables, zero taint)
-- Read-only C_MountJournal calls run ONLY when the user clicks "Open Rarest Mounts" in BearMinimum Options
-- or manually interacts with the already-open Rarest Mounts window.

local ADDON_NAME, ns = ...
BearMinimum = BearMinimum or ns or {}

local M = {}
BearMinimum.RarestMounts = M

local ROW_HEIGHT = 28
local WINDOW_WIDTH = 560
local WINDOW_HEIGHT = 460
local MAX_ROWS_POOL = 200 -- Hard cap for smooth scrolling without large frame allocations

M.state = {
hideRestricted = true,
retiredOnly = false,
showMissing = false,
sortLowest = true,
}

M.frame = nil
M.rows = {}
M.results = {}
M.unratedCount = 0

local RESTRICTED_SOURCE_PATTERNS = {
"class",
"paladin",
"warlock",
"death knight",
"demon hunter",
"monk",
"hunter",
"mage",
"priest",
"rogue",
"shaman",
"warrior",
"druid",
"evoker",
"profession",
"tailoring",
"engineering",
"leatherworking",
"blacksmithing",
"alchemy",
"jewelcrafting",
"racial",
}

local function safeLower(str)
if type(str) == "string" then
return str:lower()
end
return ""
end

local function isRestrictedByText(sourceText)
local lower = safeLower(sourceText)
if lower == "" then
return false
end
for i = 1, #RESTRICTED_SOURCE_PATTERNS do
if lower:find(RESTRICTED_SOURCE_PATTERNS[i], 1, true) then
return true
end
end
return false
end

local function getRarityEntry(mountID)
local data = BearMinimum and BearMinimum.RarestMountsData
if type(data) ~= "table" then
return nil
end
return data[mountID]
end

local function formatPct(pct)
if type(pct) ~= "number" then
return "—"
end
if pct < 0.01 then
return "<0.01%"
elseif pct < 1 then
return string.format("%.2f%%", pct)
elseif pct < 10 then
return string.format("%.1f%%", pct)
else
return string.format("%.1f%%", pct)
end
end

local function getMountTag(entry, isRestricted)
if entry and entry.retired then
return "Retired", 1.0, 0.55, 0.20
elseif isRestricted then
return "Restricted", 0.72, 0.72, 0.85
elseif entry and type(entry.source) == "string" and entry.source ~= "" then
return entry.source, 0.78, 0.82, 0.86
end
return "Unrated", 0.52, 0.52, 0.55
end

local function safeGetMountExtra(mountID)
if not (C_MountJournal and type(C_MountJournal.GetMountInfoExtraByID) == "function") then
return nil
end
local ok, _, _, sourceText = pcall(C_MountJournal.GetMountInfoExtraByID, mountID)
if ok then
return sourceText
end
return nil
end

function M:CollectEntries()
wipe(self.results)
self.unratedCount = 0

if not (C_MountJournal and type(C_MountJournal.GetMountIDs) == "function" and type(C_MountJournal.GetMountInfoByID) == "function") then
    return false, "Mount Journal API is unavailable on this client."
end

local okIDs, mountIDs = pcall(C_MountJournal.GetMountIDs)
if not okIDs or type(mountIDs) ~= "table" then
    return false, "Could not read Mount Journal list."
end

local totalMatched = 0
local hideRestricted = self.state.hideRestricted
local retiredOnly = self.state.retiredOnly
local showMissing = self.state.showMissing

for i = 1, #mountIDs do
    local mID = mountIDs[i]
    if type(mID) == "number" then
        local okInfo, name, spellID, icon, _, _, sourceType, _, isFactionSpecific, _, shouldHideOnChar, isCollected = pcall(C_MountJournal.GetMountInfoByID, mID)
        if okInfo and name then
            local collected = (isCollected == true)
            if collected or showMissing then
                local entry = getRarityEntry(mID)
                local isRetired = (entry and entry.retired == true) or false
                local isRestricted = (entry and entry.restricted == true) or (shouldHideOnChar == true) or false

                local sourceText = nil
                if (not entry) and hideRestricted and (not isRestricted) then
                    sourceText = safeGetMountExtra(mID)
                    if isRestrictedByText(sourceText) then
                        isRestricted = true
                    end
                end

                local include = true
                if hideRestricted and isRestricted then
                    include = false
                end
                if include and retiredOnly and not isRetired then
                    include = false
                end

                if include then
                    local pct = (entry and type(entry.pct) == "number") and entry.pct or nil
                    if not pct then
                        self.unratedCount = self.unratedCount + 1
                    end
                    totalMatched = totalMatched + 1
                    self.results[totalMatched] = {
                        mountID = mID,
                        spellID = spellID,
                        name = name,
                        icon = icon or 134400,
                        isCollected = collected,
                        isFactionSpecific = isFactionSpecific,
                        sourceType = sourceType,
                        sourceText = sourceText,
                        pct = pct,
                        isRetired = isRetired,
                        isRestricted = isRestricted,
                        entry = entry,
                    }
                end
            end
        end
    end
end

if self.state.sortLowest then
    table.sort(self.results, function(a, b)
        local aHas = (type(a.pct) == "number")
        local bHas = (type(b.pct) == "number")
        if aHas and bHas then
            if a.pct ~= b.pct then
                return a.pct < b.pct
            end
        elseif aHas ~= bHas then
            return aHas
        end
        return a.name < b.name
    end)
else
    table.sort(self.results, function(a, b)
        return a.name < b.name
    end)
end

return true, nil

end

local function createCheckbox(parent, label, initial, onToggle)
local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
cb:SetSize(22, 22)
cb:SetChecked(initial and true or false)
local text = cb.Text or cb.text
if not text then
text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
cb.Text = text
end
text:SetText(label)
cb:SetScript("OnClick", function(selfBtn)
onToggle(selfBtn:GetChecked() and true or false)
end)
return cb
end

local function createRow(parent, index)
local row = CreateFrame("Button", nil, parent)
row:SetHeight(ROW_HEIGHT)
row:SetHighlightTexture("Interface\QuestFrame\UI-QuestTitleHighlight", "ADD")

local bg = row:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
if index % 2 == 0 then
    bg:SetColorTexture(1, 1, 1, 0.04)
else
    bg:SetColorTexture(0, 0, 0, 0.10)
end
row.bg = bg

local icon = row:CreateTexture(nil, "ARTWORK")
icon:SetSize(22, 22)
icon:SetPoint("LEFT", row, "LEFT", 6, 0)
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
row.icon = icon

local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
name:SetPoint("LEFT", icon, "RIGHT", 8, 0)
name:SetPoint("RIGHT", row, "RIGHT", -170, 0)
name:SetJustifyH("LEFT")
name:SetWordWrap(false)
row.name = name

local pct = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pct:SetPoint("RIGHT", row, "RIGHT", -104, 0)
pct:SetWidth(60)
pct:SetJustifyH("RIGHT")
row.pct = pct

local tag = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
tag:SetPoint("RIGHT", row, "RIGHT", -8, 0)
tag:SetWidth(90)
tag:SetJustifyH("RIGHT")
tag:SetWordWrap(false)
tag:Hide()
row.tag = tag

row:SetScript("OnEnter", function(selfRow)
    local item = selfRow.item
    if not item then return end
    GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
    GameTooltip:SetText(item.name, 1, 0.82, 0)
    GameTooltip:AddDoubleLine("Mount ID", tostring(item.mountID), 0.75, 0.75, 0.75, 1, 1, 1)
    GameTooltip:AddDoubleLine("Status", item.isCollected and "Collected" or "Missing", 0.75, 0.75, 0.75,
        item.isCollected and 0.35 or 0.9,
        item.isCollected and 0.9 or 0.35,
        0.35)
    GameTooltip:AddDoubleLine("Ownership %", formatPct(item.pct), 0.75, 0.75, 0.75, 1, 1, 1)
    if item.isRetired then
        GameTooltip:AddLine("Retired / No longer normally obtainable", 1.0, 0.55, 0.20)
    end
    if item.isRestricted then
        GameTooltip:AddLine("Restricted (class/race/profession/character)", 0.72, 0.72, 0.85)
    end
    if item and item.isCollected then GameTooltip:AddLine("Click to summon & show in journal", 0.35, 0.9, 0.35) end
    GameTooltip:Show()
end)

row:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)
    row:SetScript("OnClick", function(selfRow)
        local item = selfRow.item
        if not item or not item.mountID then return end
        if InCombatLockdown and InCombatLockdown() then return end

        local mountID = item.mountID
        if item.isCollected and C_MountJournal and type(C_MountJournal.SummonByID) == "function" then
            pcall(C_MountJournal.SummonByID, mountID)
        end

        local function selectInJournal()
            if InCombatLockdown and InCombatLockdown() then return end
            if type(MountJournal_SelectByMountID) == "function" then
                pcall(MountJournal_SelectByMountID, mountID)
            elseif type(MountJournal_SetSelected) == "function" then
                pcall(MountJournal_SetSelected, mountID)
            end
            if type(MountJournal_UpdateMountDisplay) == "function" then
                pcall(MountJournal_UpdateMountDisplay, true)
            end
        end

        if (not CollectionsJournal or not CollectionsJournal:IsShown()) and type(ToggleCollectionsJournal) == "function" then
            pcall(ToggleCollectionsJournal, 1)
        end
        selectInJournal()
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0.15, selectInJournal)
        end
    end)

    return row
end

function M:EnsureFrame()
if self.frame then
return self.frame
end

local template = BackdropTemplateMixin and "BackdropTemplate" or nil
local f = CreateFrame("Frame", "BearMinimumRarestMountsFrame", UIParent, template)
f:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:SetClampedToScreen(true)
f:Hide()

if f.SetBackdrop then
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
end

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
title:SetText("BearMinimum — Rarest Mounts")
f.title = title

local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)

local cbHideRestricted = createCheckbox(f, "Hide class/race/profession", self.state.hideRestricted, function(val)
    self.state.hideRestricted = val
    self:Refresh()
end)
cbHideRestricted:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -40)

local cbRetiredOnly = createCheckbox(f, "Retired only", self.state.retiredOnly, function(val)
    self.state.retiredOnly = val
    self:Refresh()
end)
cbRetiredOnly:SetPoint("LEFT", cbHideRestricted, "RIGHT", 170, 0)

local cbShowMissing = createCheckbox(f, "Show missing / unowned", self.state.showMissing, function(val)
    self.state.showMissing = val
    self:Refresh()
end)
cbShowMissing:SetPoint("TOPLEFT", cbHideRestricted, "BOTTOMLEFT", 0, -2)

local cbSortLowest = createCheckbox(f, "Sort by lowest %", self.state.sortLowest, function(val)
    self.state.sortLowest = val
    self:Refresh()
end)
cbSortLowest:SetPoint("LEFT", cbShowMissing, "RIGHT", 170, 0)

local header = CreateFrame("Frame", nil, f)
header:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -92)
header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -34, -92)
header:SetHeight(18)

local hMount = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hMount:SetPoint("LEFT", header, "LEFT", 36, 0)
hMount:SetText("Mount")

local hPct = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hPct:SetPoint("RIGHT", header, "RIGHT", -104, 0)
hPct:SetWidth(60)
hPct:SetJustifyH("RIGHT")
hPct:SetText("Owned %")

local hTag = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hTag:SetPoint("RIGHT", header, "RIGHT", -8, 0)
hTag:SetWidth(90)
hTag:SetJustifyH("RIGHT")
hTag:SetText("")
hTag:Hide()

local scrollFrame = CreateFrame("ScrollFrame", "BearMinimumRarestMountsScrollFrame", f, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -112)
scrollFrame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, 34)
f.scrollFrame = scrollFrame

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetSize(WINDOW_WIDTH - 52, 1)
scrollFrame:SetScrollChild(content)
f.content = content

local status = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
status:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 12)
status:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -110, 12)
status:SetJustifyH("LEFT")
status:SetWordWrap(false)
f.status = status

local refreshBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
refreshBtn:SetSize(80, 22)
refreshBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 8)
refreshBtn:SetText("Refresh")
refreshBtn:SetScript("OnClick", function()
    self:Refresh()
end)

self.frame = f
return f

end

function M:Refresh()
local f = self:EnsureFrame()
local ok, err = self:CollectEntries()
if not ok then
f.status:SetText(err or "Mount scan failed.")
return
end

local count = #self.results
local displayCount = math.min(count, MAX_ROWS_POOL)

for i = 1, displayCount do
    local row = self.rows[i]
    if not row then
        row = createRow(f.content, i)
        row:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, -((i - 1) * ROW_HEIGHT))
        row:SetPoint("TOPRIGHT", f.content, "TOPRIGHT", 0, -((i - 1) * ROW_HEIGHT))
        self.rows[i] = row
    end

    local item = self.results[i]
    row.item = item
    row.icon:SetTexture(item.icon)
    row.name:SetText(item.name)

    if item.isCollected then
        row.name:SetTextColor(1, 1, 1)
        row.icon:SetDesaturated(false)
        row.icon:SetAlpha(1)
    else
        row.name:SetTextColor(0.62, 0.62, 0.65)
        row.icon:SetDesaturated(true)
        row.icon:SetAlpha(0.75)
    end

    row.pct:SetText(formatPct(item.pct))
    if type(item.pct) == "number" then
        if item.pct < 1 then
            row.pct:SetTextColor(1.0, 0.65, 0.15)
        elseif item.pct < 5 then
            row.pct:SetTextColor(0.72, 0.45, 1.0)
        else
            row.pct:SetTextColor(0.85, 0.85, 0.88)
        end
    else
        row.pct:SetTextColor(0.50, 0.50, 0.54)
    end

    local tagText, r, g, b = getMountTag(item.entry, item.isRestricted)
    row.tag:SetText("")
    row.tag:Hide()
    row.tag:SetTextColor(r, g, b)
    row:Show()
end

for i = displayCount + 1, #self.rows do
    self.rows[i].item = nil
self.rows[i]:Hide()
end

f.content:SetHeight(math.max(1, displayCount * ROW_HEIGHT))
f.scrollFrame:SetVerticalScroll(0)

local meta = BearMinimum.RarestMountsDataMeta
local dbCount = (meta and meta.count) or 0
local dbTag = (meta and meta.source) or "local"
local capped = (count > displayCount) and string.format(" (showing top %d)", displayCount) or ""

f.status:SetText(string.format("%d mounts%s | %d unrated | DB: %d (%s)", count, capped, self.unratedCount, dbCount, dbTag))
end
function M:Open()
local f = self:EnsureFrame()
self:Refresh()
f:Show()
f:Raise()
end

-- Expose entrypoint without registering any slash command
BearMinimum.OpenRarestMounts = function()
M:Open()
end

-- Register cleanly with BearMinimum Options (supports RegisterFeature or RegisterModule)
local featureDef = {
id = "RarestMounts",
key = "rarestMounts",
name = "Rarest Mounts",
title = "Rarest Mounts",
category = "Collections",
description = "On-demand Mount Journal rarity browser using static ownership data (zero OnUpdate / zero login scan).",
defaultEnabled = true,
buttonText = "Open Rarest Mounts",
onOpen = function() M:Open() end,
options = {
{
type = "button",
label = "Open Rarest Mounts",
text = "Open Rarest Mounts",
tooltip = "Scan your Mount Journal on demand and open the Rarest Mounts window.",
onClick = function() M:Open() end,
},
},
}

if type(BearMinimum.RegisterFeature) == "function" then
pcall(BearMinimum.RegisterFeature, BearMinimum, featureDef)
elseif type(BearMinimum.RegisterModule) == "function" then
pcall(BearMinimum.RegisterModule, BearMinimum, "RarestMounts", featureDef)
end

-- Rarest Mounts button on Blizzard's Mount Journal (zero taint, zero OnUpdate, zero polling)
local function AttachMountJournalButton()
    if _G.BearMinimumRarestMountsMJButton then return end
    local mj = _G.MountJournal
    if not mj then return end
    local btn = CreateFrame("Button", "BearMinimumRarestMountsMJButton", mj, "UIPanelButtonTemplate")
    btn:SetSize(74, 22)
    btn:SetText("Rarest")
    btn:SetPoint("TOPRIGHT", mj, "TOPRIGHT", -6, 24)
    btn:SetFrameStrata("HIGH")
    btn:SetScript("OnClick", function()
        if BearMinimum and BearMinimum.OpenRarestMounts then
            BearMinimum.OpenRarestMounts()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Rarest Mounts", 1, 0.82, 0)
        GameTooltip:AddLine("Open BearMinimum Rarest Mounts browser.", 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

if _G.MountJournal then
    AttachMountJournalButton()
else
    local mjLoader = CreateFrame("Frame")
    mjLoader:RegisterEvent("ADDON_LOADED")
    mjLoader:SetScript("OnEvent", function(self, _, loadedName)
        if loadedName == "Blizzard_Collections" or _G.MountJournal then
            AttachMountJournalButton()
            self:UnregisterEvent("ADDON_LOADED")
            self:SetScript("OnEvent", nil)
        end
    end)
end
