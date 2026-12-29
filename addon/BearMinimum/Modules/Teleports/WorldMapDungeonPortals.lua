-- BearMinimum World Map Teleports
-- Adds a BearMinimum-owned World Map side-panel overlay for dungeon portal entries.
-- Portal compendium data is intentionally external so this file can load safely
-- even before the teleport data/import layer has been added.

BearMinimum = BearMinimum or {}

local WorldMapDungeonPortals = BearMinimum.WorldMapDungeonPortals or {}
BearMinimum.WorldMapDungeonPortals = WorldMapDungeonPortals

WorldMapDungeonPortals.title = "World Map Teleports"
WorldMapDungeonPortals.description = "Adds a Teleports tab to the World Map with usable teleports, favorites, cooldowns, and map pins."
WorldMapDungeonPortals.defaultEnabled = true

local PANEL_NAME = "BearMinimumDungeonPortalsPanel"
local TAB_NAME = "BearMinimumDungeonPortalsTab"
local DEFAULT_ICON = "Interface\\Icons\\Spell_Arcane_TeleportOrgrimmar"
local ICON_ACTIVE = "Interface\\AddOns\\BearMinimum\\Media\\teleport_active.tga"
local ICON_INACTIVE = "Interface\\AddOns\\BearMinimum\\Media\\teleport_inactive.tga"

local frame = WorldMapDungeonPortals.frame or CreateFrame("Frame")
WorldMapDungeonPortals.frame = frame

local panel
local scrollFrame
local scrollChild
local tabButton
local initialized = false
local teleportsOpen = false
-- Remember an explicit Teleports selection across closing/reopening the map.
-- Only an actual Blizzard-side tab click clears this selection.
local restoreTeleportsOnReopen = false
local mapReopenSyncQueued = false
local worldMapVisibilityHooked = false
local questMapVisibilityHooked = false
local questMapSizeHooked = false
local contentsAnchorSizeHooked = false
local PopulatePanel
local activeRows = {}

-- Temporarily equip gear-backed teleport items, use them on the next click,
-- then restore the exact equipment slots changed by the temporary equip.
local pendingEquip
local pendingReequipSlots = {}
local pendingReequipSpellIDs = {}
local pendingReequipExpireAt = 0
local REEQUIP_TIMEOUT_SECONDS = 60

local EQUIP_SLOT_GROUPS = {
    [11] = { 11, 12 }, -- Finger 1 / Finger 2
    [12] = { 11, 12 },
    [13] = { 13, 14 }, -- Trinket 1 / Trinket 2
    [14] = { 13, 14 },
    [16] = { 16, 17 }, -- Main hand / Off hand
    [17] = { 16, 17 },
}

local function ClearTable(tbl)
    for key in pairs(tbl) do tbl[key] = nil end
end

local function ClearPendingReequipState()
    ClearTable(pendingReequipSlots)
    ClearTable(pendingReequipSpellIDs)
    pendingReequipExpireAt = 0
end

local function HasPendingReequip()
    return next(pendingReequipSlots) ~= nil
end

local function GetEquipCandidateSlots(preferredSlot)
    return EQUIP_SLOT_GROUPS[preferredSlot] or { preferredSlot }
end

local function FindEquippedItemSlot(itemID, preferredSlot)
    if not itemID or not preferredSlot then return nil end
    for _, slot in ipairs(GetEquipCandidateSlots(preferredSlot)) do
        if GetInventoryItemID("player", slot) == itemID then return slot end
    end
    return nil
end

local function BeginPendingEquip(itemID, preferredSlot, spellID)
    local slots = GetEquipCandidateSlots(preferredSlot)
    local before = {}
    for _, slot in ipairs(slots) do
        before[slot] = GetInventoryItemID("player", slot) or 0
    end
    pendingEquip = {
        itemID = itemID,
        preferredSlot = preferredSlot,
        spellID = spellID,
        slots = slots,
        before = before,
    }
end

local function QueueReequipRestore(slot, restoreItemID, teleportItemID, spellID)
    if not slot or not teleportItemID then return end
    pendingReequipSlots[slot] = {
        restoreItemID = restoreItemID or 0,
        teleportItemID = teleportItemID,
    }
    if spellID then pendingReequipSpellIDs[spellID] = true end
    pendingReequipExpireAt = (GetTime and GetTime() or 0) + REEQUIP_TIMEOUT_SECONDS
end

local function ResolvePendingEquip()
    local state = pendingEquip
    if not state then return nil end

    local equippedSlot = FindEquippedItemSlot(state.itemID, state.preferredSlot)
    if not equippedSlot then return nil end

    for _, slot in ipairs(state.slots) do
        local restoreItemID = state.before[slot] or 0
        local currentItemID = GetInventoryItemID("player", slot) or 0
        if currentItemID ~= restoreItemID then
            QueueReequipRestore(slot, restoreItemID, state.itemID, state.spellID)
        end
    end

    pendingEquip = nil
    return equippedSlot
end

local function IsPendingReequipSpell(spellID)
    return spellID and pendingReequipSpellIDs[spellID] == true
end

local function EquipItemForSlot(itemID, slot)
    if C_Item and C_Item.EquipItemByName then
        C_Item.EquipItemByName(itemID, slot)
        return true
    end
    if EquipItemByName then
        EquipItemByName(itemID, slot)
        return true
    end
    return false
end

local function MoveItemFromSlotToBag(slot)
    if not slot or not PickupInventoryItem or not PutItemInBackpack then return end
    PickupInventoryItem(slot)
    PutItemInBackpack()
    if ClearCursor then ClearCursor() end
end

local function FinalizeRestoredSlots()
    for slot, state in pairs(pendingReequipSlots) do
        local restoreItemID = state and state.restoreItemID or 0
        local currentItemID = GetInventoryItemID("player", slot) or 0
        local restored = restoreItemID > 0 and currentItemID == restoreItemID
            or restoreItemID == 0 and currentItemID == 0
        if restored then pendingReequipSlots[slot] = nil end
    end
    if not HasPendingReequip() then ClearPendingReequipState() end
end

local function TryRestorePendingReequip()
    if not HasPendingReequip() then return end
    if InCombatLockdown and InCombatLockdown() then return end

    local now = GetTime and GetTime() or 0
    if pendingReequipExpireAt > 0 and now > pendingReequipExpireAt then
        ClearPendingReequipState()
        return
    end

    local slots = {}
    for slot in pairs(pendingReequipSlots) do slots[#slots + 1] = slot end
    table.sort(slots)

    for _, slot in ipairs(slots) do
        local state = pendingReequipSlots[slot]
        local restoreItemID = state and state.restoreItemID or 0
        local currentItemID = GetInventoryItemID("player", slot) or 0
        if currentItemID ~= restoreItemID then
            if restoreItemID > 0 then
                EquipItemForSlot(restoreItemID, slot)
            elseif currentItemID ~= 0 then
                MoveItemFromSlotToBag(slot)
            end
        end
    end

    FinalizeRestoredSlots()
end

local function RecreateScrollChild()
    if not scrollFrame then return nil end
    if scrollChild then
        scrollChild:Hide()
        scrollChild:ClearAllPoints()
        scrollChild:SetParent(nil)
        scrollChild = nil
    end
    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    if scrollChild.SetFrameLevel and scrollFrame.GetFrameLevel then
        scrollChild:SetFrameLevel((scrollFrame:GetFrameLevel() or 4) + 1)
    end
    if scrollChild.SetClipsChildren then scrollChild:SetClipsChildren(true) end
    scrollChild:SetSize(320, 300)
    scrollFrame:SetScrollChild(scrollChild)
    return scrollChild
end

local function GetDB()
    local db = BM_DB and BM_DB()
    if not db then return {} end
    db.worldMapDungeonPortals = db.worldMapDungeonPortals or {}
    local featureDB = db.worldMapDungeonPortals
    return featureDB
end

local function SafeHide(region)
    if not region then return end
    if InCombatLockdown and InCombatLockdown() then
        region:SetAlpha(0)
        region._csPendingShown = false
        return
    end
    region:Hide()
end

local function SafeShow(region)
    if not region then return end
    if InCombatLockdown and InCombatLockdown() then
        region:SetAlpha(1)
        region._csPendingShown = true
        return
    end
    region:SetAlpha(1)
    region:Show()
end

local function IsEnabled()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled("worldMapDungeonPortals") == true
end

local function GetPreferredTabAnchor()
    local wqtTab = _G and _G.WQT_QuestMapTab
    if wqtTab then return wqtTab end
    if QuestMapFrame then
        return QuestMapFrame.MapLegendTab or QuestMapFrame.QuestsTab or QuestMapFrame.DetailsFrame
    end
    return nil
end

local function GetSections()
    if type(WorldMapDungeonPortals.GetSections) == "function" then
        local ok, sections = pcall(WorldMapDungeonPortals.GetSections)
        if ok and type(sections) == "table" then return sections end
    end

    if type(WorldMapDungeonPortals.entriesProvider) == "function" then
        local ok, sections = pcall(WorldMapDungeonPortals.entriesProvider)
        if ok and type(sections) == "table" then return sections end
    end

    return {}
end

function CSTT_RegisterDungeonPortalSectionsProvider(provider)
    if type(provider) == "function" then
        WorldMapDungeonPortals.entriesProvider = provider
        if WorldMapDungeonPortals.Refresh then WorldMapDungeonPortals:Refresh() end
    end
end

local function OpenMapAndCreatePin(mapID, x, y)
    if not mapID or not x or not y then return end
    if type(OpenWorldMap) == "function" then
        OpenWorldMap(mapID)
    elseif type(ToggleMap) == "function" and (not WorldMapFrame or not WorldMapFrame:IsShown()) then
        ToggleMap()
    end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local point = UiMapPoint.CreateFromCoordinates(mapID, x, y)
        if point then
            C_Map.SetUserWaypoint(point)
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                C_SuperTrack.SetSuperTrackedUserWaypoint(true)
            end
        end
    end
end

local function ClearTeleportSecureAction(button)
    button:SetAttribute("type1", nil)
    button:SetAttribute("spell1", nil)
    button:SetAttribute("macrotext1", nil)
    button:SetAttribute("unit", nil)
end

local function PrepareForTeleportAction()
    if type(IsFlying) == "function" and IsFlying() then
        if UIErrorsFrame and UIErrorsFrame.AddMessage then
            UIErrorsFrame:AddMessage("Land before using this teleport.", 1, 0.1, 0.1)
        end
        return false
    end

    if type(CancelShapeshiftForm) == "function" and type(GetShapeshiftForm) == "function" then
        local form = GetShapeshiftForm()
        if tonumber(form or 0) and tonumber(form or 0) > 0 then
            pcall(CancelShapeshiftForm)
        end
    end

    if type(IsMounted) == "function" and type(Dismount) == "function" and IsMounted() then
        pcall(Dismount)
    end

    return true
end

-- Shared gear action owner: both the World Map and Mount Planner use the
-- same slot snapshot, equipment event and restoration lifecycle.
function WorldMapDungeonPortals:IsGearTeleportEquipped(entry)
    if not entry or not entry.isItem or not entry.itemID or not entry.equipSlot then return nil end
    if not GetInventoryItemID then return nil end
    for _, slot in ipairs(GetEquipCandidateSlots(entry.equipSlot)) do
        local current = GetInventoryItemID("player", slot)
        if issecretvalue and issecretvalue(current) then return nil end
        if current == entry.itemID then return true end
    end
    return false
end

function WorldMapDungeonPortals:GearTeleportMacro(entry, clicked)
    if InCombatLockdown and InCombatLockdown() then return nil end
    local equipped = self:IsGearTeleportEquipped(entry)
    if equipped == nil then return nil end
    if clicked then
        ResolvePendingEquip()
        if equipped then
            if HasPendingReequip() and IsPendingReequipSpell(entry.spellID) then
                pendingReequipExpireAt = (GetTime and GetTime() or 0) + REEQUIP_TIMEOUT_SECONDS
            end
        else
            if pendingEquip and pendingEquip.itemID ~= entry.itemID then pendingEquip = nil end
            if not pendingEquip then BeginPendingEquip(entry.itemID, entry.equipSlot, entry.spellID) end
        end
    end
    return (equipped and "/use item:" or "/equip item:") .. tostring(entry.itemID)
end

local function ApplyTeleportSecureAction(button, entry, clicked)
    ClearTeleportSecureAction(button)
    if not entry or entry.disabled then return end

    if entry.isToy and entry.toyID then
        button:SetAttribute("type1", "macro")
        button:SetAttribute("macrotext1", "/use item:" .. tostring(entry.toyID))
    elseif entry.isItem and entry.itemID then
        local itemID = entry.itemID
        local preferredSlot = entry.equipSlot
        button:SetAttribute("type1", "macro")

        if preferredSlot then
            local macro = WorldMapDungeonPortals:GearTeleportMacro(entry, clicked)
            if not macro then ClearTeleportSecureAction(button); return end
            button:SetAttribute("macrotext1", macro)
        else
            button:SetAttribute("macrotext1", "/use item:" .. tostring(itemID))
        end
    elseif entry.spellID then
        button:SetAttribute("type1", "spell")
        button:SetAttribute("spell1", entry.spellID)
        button:SetAttribute("unit", "player")
        button:SetAttribute("checkselfcast", true)
    end
end

local function ConfigureTeleportButton(button, entry)
    button.itemID = entry and entry.itemID or nil
    button.equipSlot = entry and entry.equipSlot or nil
    button:SetScript("PreClick", nil)
    ClearTeleportSecureAction(button)

    if not entry or entry.disabled then return end

    button:SetScript("PreClick", function(self, mouseButton)
        if mouseButton and mouseButton ~= "LeftButton" then return end
        if not PrepareForTeleportAction() then
            ClearTeleportSecureAction(self)
            return
        end
        ApplyTeleportSecureAction(self, self.entry, true)
    end)

    ApplyTeleportSecureAction(button, entry)
end

local function SetCooldown(button)
    if not button or not button.Cooldown or not button.entry then return end
    local entry = button.entry
    local startTime, duration, enabled

    if entry.isToy and entry.toyID and C_Item and C_Item.GetItemCooldown then
        startTime, duration, enabled = C_Item.GetItemCooldown(entry.toyID)
    elseif entry.isItem and entry.itemID and C_Item and C_Item.GetItemCooldown then
        startTime, duration, enabled = C_Item.GetItemCooldown(entry.itemID)
    elseif entry.spellID and C_Spell and C_Spell.GetSpellCooldownDuration then
        local durationObj = C_Spell.GetSpellCooldownDuration(entry.spellID)
        if durationObj and button.Cooldown.SetCooldownFromDurationObject then
            button.Cooldown:SetCooldownFromDurationObject(durationObj)
            return
        end
    end

    if enabled and duration and duration > 0 then
        button.Cooldown:SetCooldown(startTime or 0, duration or 0)
    elseif button.Cooldown.Clear then
        button.Cooldown:Clear()
    else
        button.Cooldown:SetCooldown(0, 0)
    end
end

local function CreateTeleportOrnateFrame(parent)
    local ornate = CreateFrame("Frame", nil, parent)
    ornate:SetPoint("TOPLEFT", parent, "TOPLEFT", -3, 7)
    ornate:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 3, -6)
    ornate:SetFrameLevel((parent.GetFrameLevel and parent:GetFrameLevel() or 3) + 99)
    ornate:EnableMouse(false)
    if ornate.SetClipsChildren then ornate:SetClipsChildren(false) end

    local frameTexture = ornate:CreateTexture(nil, "BORDER")
    frameTexture:SetAtlas("QuestLog-frame", true)
    frameTexture:SetPoint("TOPLEFT", ornate, "TOPLEFT", 0, 0)
    frameTexture:SetPoint("BOTTOMRIGHT", ornate, "BOTTOMRIGHT", 0, 0)

    local filigree = ornate:CreateTexture(nil, "ARTWORK")
    filigree:SetAtlas("QuestLog-frame-filigree", true)
    filigree:SetPoint("TOP", ornate, "TOP", 0, 1)

    return ornate
end

local function SkinTeleportMinimalScrollBar(bar)
    if not bar then return end

    bar:SetWidth(8)
    if bar.SetClipsChildren then bar:SetClipsChildren(false) end

    local regions = { bar:GetRegions() }
    for _, region in ipairs(regions) do
        if region and region.SetAlpha then region:SetAlpha(0) end
    end

    local up = bar.ScrollUpButton or _G[(bar:GetName() or "") .. "ScrollUpButton"]
    local down = bar.ScrollDownButton or _G[(bar:GetName() or "") .. "ScrollDownButton"]
    local thumb = bar.ThumbTexture or _G[(bar:GetName() or "") .. "ThumbTexture"]

    if thumb and thumb.SetAlpha then thumb:SetAlpha(0) end

    local track = bar.BearMinimumMinimalTrack or CreateFrame("Frame", nil, bar)
    bar.BearMinimumMinimalTrack = track
    track:ClearAllPoints()
    track:SetPoint("TOP", bar, "TOP", 0, -19)
    track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 19)
    track:SetWidth(8)
    track:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 5) + 2)

    if not track.Top then
        track.Top = track:CreateTexture(nil, "ARTWORK")
        track.Top:SetAtlas("minimal-scrollbar-track-top", true)
        track.Top:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)

        track.Bottom = track:CreateTexture(nil, "ARTWORK")
        track.Bottom:SetAtlas("minimal-scrollbar-track-bottom", true)
        track.Bottom:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 0, 0)

        track.Middle = track:CreateTexture(nil, "ARTWORK")
        track.Middle:SetAtlas("!minimal-scrollbar-track-middle", true)
        track.Middle:SetPoint("TOPLEFT", track.Top, "BOTTOMLEFT", 0, 0)
        track.Middle:SetPoint("BOTTOMRIGHT", track.Bottom, "TOPRIGHT", 0, 0)
    end

    local function SkinArrow(button, atlas)
        if not button then return end
        button:SetSize(17, 11)
        local buttonRegions = { button:GetRegions() }
        for _, region in ipairs(buttonRegions) do
            if region and region.SetAlpha then region:SetAlpha(0) end
        end
        local tex = button.BearMinimumMinimalArrow or button:CreateTexture(nil, "BACKGROUND")
        button.BearMinimumMinimalArrow = tex
        tex:ClearAllPoints()
        tex:SetAtlas(atlas, true)
        tex:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
        tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
        tex:SetAlpha(1)
    end

    if up then
        up:ClearAllPoints()
        up:SetPoint("TOP", bar, "TOP", 0, 0)
        if up.SetFrameLevel then up:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 5) + 3) end
        SkinArrow(up, "minimal-scrollbar-arrow-top")
    end
    if down then
        down:ClearAllPoints()
        down:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
        if down.SetFrameLevel then down:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 5) + 3) end
        SkinArrow(down, "minimal-scrollbar-arrow-bottom")
    end

    local fakeThumb = bar.BearMinimumMinimalThumb or CreateFrame("Frame", nil, bar)
    bar.BearMinimumMinimalThumb = fakeThumb
    fakeThumb:SetSize(8, 44)
    fakeThumb:ClearAllPoints()
    fakeThumb:SetPoint("TOP", track, "TOP", 0, 0)
    fakeThumb:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 5) + 4)
    if not fakeThumb.Top then
        fakeThumb.Top = fakeThumb:CreateTexture(nil, "ARTWORK")
        fakeThumb.Top:SetAtlas("minimal-scrollbar-small-thumb-top", true)
        fakeThumb.Top:SetPoint("TOPLEFT", fakeThumb, "TOPLEFT", 0, 0)

        fakeThumb.Bottom = fakeThumb:CreateTexture(nil, "ARTWORK")
        fakeThumb.Bottom:SetAtlas("minimal-scrollbar-small-thumb-bottom", true)
        fakeThumb.Bottom:SetPoint("BOTTOMLEFT", fakeThumb, "BOTTOMLEFT", 0, 0)

        fakeThumb.Middle = fakeThumb:CreateTexture(nil, "ARTWORK")
        fakeThumb.Middle:SetAtlas("minimal-scrollbar-small-thumb-middle", true)
        fakeThumb.Middle:SetPoint("TOPLEFT", fakeThumb.Top, "BOTTOMLEFT", 0, 0)
        fakeThumb.Middle:SetPoint("BOTTOMRIGHT", fakeThumb.Bottom, "TOPRIGHT", 0, 0)
    end

    bar:HookScript("OnValueChanged", function(self, value)
        local range = self.GetMinMaxValues and select(2, self:GetMinMaxValues()) or 0
        local trackHeight = track:GetHeight() or 1
        local thumbHeight = fakeThumb:GetHeight() or 44
        local travel = math.max(1, trackHeight - thumbHeight)
        local offset = 0
        if range and range > 0 then offset = -math.floor((value or 0) / range * travel + 0.5) end
        fakeThumb:ClearAllPoints()
        fakeThumb:SetPoint("TOP", track, "TOP", 0, offset)
    end)
end

local function CreateTeleportSectionLabel(parent, labelText, width)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetWidth(width or 220)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetTextColor(1, 1, 1, 1)
    label:SetText(labelText or "Teleports")
    return label
end

local function CreateRow(parent, entry, width)
    local row = CreateFrame("Button", nil, parent, "InsecureActionButtonTemplate")
    if row.SetClipsChildren then row:SetClipsChildren(true) end
    row:SetSize(width or 300, 26)
    row.entry = entry
    row:RegisterForClicks("AnyDown", "AnyUp")

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    icon:SetSize(20, 20)
    icon:SetTexture(entry.iconID or DEFAULT_ICON)
    row.Icon = icon

    local cd = CreateFrame("Cooldown", nil, row, "CooldownFrameTemplate")
    cd:SetAllPoints(icon)
    row.Cooldown = cd

    local text = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", icon, "RIGHT", 7, 0)
    text:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetText(entry.text or entry.name or "Dungeon Portal")
    row.Text = text

    local favorite = row:CreateTexture(nil, "OVERLAY")
    favorite:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 4, 4)
    favorite:SetSize(14, 14)
    if favorite.SetAtlas then
        favorite:SetAtlas("auctionhouse-icon-favorite")
    else
        favorite:SetTexture("Interface\\COMMON\\ReputationStar")
    end
    favorite:SetShown(entry.isFavorite == true)
    row.Favorite = favorite

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(row)
    if highlight.SetAtlas then
        highlight:SetAtlas("Options_List_Active", true)
    else
        highlight:SetColorTexture(1, 1, 1, 0.08)
    end
    row:SetHighlightTexture(highlight)

    ConfigureTeleportButton(row, entry)
    SetCooldown(row)
    activeRows[#activeRows + 1] = row

    if entry.isKnown == false then
        icon:SetDesaturated(true)
        icon:SetAlpha(0.45)
        text:SetTextColor(0.6, 0.6, 0.6)
        row:SetAttribute("type1", nil)
        row:SetAttribute("spell1", nil)
        row:SetAttribute("macrotext1", nil)
    end

    row:SetScript("PostClick", function(self, button)
        if button ~= "RightButton" then return end

        local e = self.entry or {}
        if IsShiftKeyDown and IsShiftKeyDown() and e.spellID then
            local db = GetDB()
            db.favorites = db.favorites or {}
            if db.favorites[e.spellID] then
                db.favorites[e.spellID] = nil
            else
                db.favorites[e.spellID] = true
            end
            if self.Favorite then self.Favorite:SetShown(db.favorites[e.spellID] == true) end
            C_Timer.After(0, function()
                if panel and panel:IsShown() then PopulatePanel() end
            end)
            return
        end

        if e.locID and e.x and e.y then OpenMapAndCreatePin(e.locID, e.x, e.y) end
    end)

    row:SetScript("OnEnter", function(self)
        local e = self.entry or {}
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if e.isToy and e.toyID and GameTooltip.SetToyByItemID then
            GameTooltip:SetToyByItemID(e.toyID)
        elseif e.isItem and e.itemID then
            GameTooltip:SetItemByID(e.itemID)
        elseif e.spellID then
            GameTooltip:SetSpellByID(e.spellID)
        else
            GameTooltip:SetText(e.text or e.name or "Dungeon Portal")
            GameTooltip:AddLine("Portal data is not fully installed yet.", 0.8, 0.8, 0.8, true)
        end
        GameTooltip:AddLine("Shift-right-click to favorite or unfavorite.", 0.7, 0.7, 0.7, true)
        if e.locID and e.x and e.y then
            GameTooltip:AddLine("Right-click to place a map pin.", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)

    return row
end

local function ClearContent()
    activeRows = {}
    RecreateScrollChild()
end

local function RefreshVisibleCooldowns()
    for _, row in ipairs(activeRows) do
        SetCooldown(row)
    end
end

PopulatePanel = function()
    if not scrollChild then return end
    ClearContent()

    local sections = GetSections()
    local y = -10
    local rowCount = 0
    local scrollW = scrollFrame and scrollFrame:GetWidth() or 330
    local usableWidth = math.max(220, scrollW - 10)
    local columns = 2
    local colWidth = math.floor(usableWidth / columns)
    local rowHeight = 26
    local rowGap = 4
    local sectionGap = 10

    if type(sections) == "table" then
        for _, section in ipairs(sections) do
            local items = section and section.items
            if type(items) == "table" and #items > 0 then
                local visibleItems = {}
                for _, entry in ipairs(items) do
                    if entry.isKnown ~= false then
                        visibleItems[#visibleItems + 1] = entry
                    end
                end

                if #visibleItems > 0 then
                    local title = CreateTeleportSectionLabel(scrollChild, section.title or "Teleports", math.max(120, usableWidth - 8))
                    title:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 8, y)
                    y = y - 20

                    for i, entry in ipairs(visibleItems) do
                        local col = (i - 1) % columns
                        local rowIndex = math.floor((i - 1) / columns)
                        local row = CreateRow(scrollChild, entry, colWidth - 8)
                        row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 4 + (col * colWidth), y - (rowIndex * (rowHeight + rowGap)))
                        rowCount = rowCount + 1
                    end

                    local rows = math.ceil(#visibleItems / columns)
                    y = y - (rows * rowHeight) - ((rows - 1) * rowGap) - sectionGap
                end
            end
        end
    end

    if rowCount == 0 then
        local title = scrollChild:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        title:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 12, -14)
        title:SetText("Teleports")

        local msg = scrollChild:CreateFontString(nil, "ARTWORK", "GameFontDisable")
        msg:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
        msg:SetPoint("RIGHT", scrollChild, "RIGHT", -16, 0)
        msg:SetJustifyH("LEFT")
        msg:SetText("No dungeon portal data is available yet.")
        y = -88
    end

    scrollChild:SetWidth(usableWidth)
    scrollChild:SetHeight(math.max(panel and (panel:GetHeight() - 34) or 240, math.abs(y) + 34))
end

local function AnchorPanel()
    if not panel then return end
    panel:ClearAllPoints()
    local ca = QuestMapFrame and QuestMapFrame.ContentsAnchor
    if ca and ca.GetWidth and ca:GetWidth() > 0 and ca:GetHeight() > 0 then
        panel:SetPoint("TOPLEFT", ca, "TOPLEFT", 0, -29)
        panel:SetPoint("BOTTOMRIGHT", ca, "BOTTOMRIGHT", -22, 0)
    elseif QuestMapFrame then
        panel:SetPoint("TOPLEFT", QuestMapFrame, "TOPRIGHT", -330, -65)
        panel:SetPoint("BOTTOMRIGHT", QuestMapFrame, "BOTTOMRIGHT", -30, -2)
    else
        panel:SetSize(308, 468)
        panel:SetPoint("CENTER")
    end
end

local function SetTabChecked(checked)
    if not tabButton then return end
    if tabButton.SetChecked then pcall(tabButton.SetChecked, tabButton, checked == true) end
    if tabButton.CustomIcon then
        tabButton.CustomIcon:SetTexture(checked and ICON_ACTIVE or ICON_INACTIVE)
        tabButton.CustomIcon:SetDesaturated(false)
    end
end

local function SetTeleportsOpen(open)
    teleportsOpen = open == true
    if teleportsOpen then
        restoreTeleportsOnReopen = true
        AnchorPanel()
        SafeShow(panel)
        PopulatePanel()
    else
        SafeHide(panel)
    end
    SetTabChecked(teleportsOpen)
    -- SafeHide uses SetAlpha(0) during combat, so OnHide never fires.
    -- Reconcile the separately UIParent-owned Teleports covers explicitly.
    if type(WorldMapDungeonPortals.SyncExclusivePresentation) == "function" then
        WorldMapDungeonPortals:SyncExclusivePresentation()
    end
end

local function EnsurePanel()
    if panel then return panel end

    panel = CreateFrame("Frame", PANEL_NAME, UIParent)
    panel:SetFrameStrata("HIGH")
    panel:SetFrameLevel((UIParent.GetFrameLevel and UIParent:GetFrameLevel() or 0) + 20)
    if panel.SetClipsChildren then panel:SetClipsChildren(false) end

    AnchorPanel()
    panel:SetScript("OnSizeChanged", function()
        if teleportsOpen and panel:IsShown() then PopulatePanel() end
    end)
    panel:SetScript("OnHide", function()
        teleportsOpen = false
        SetTabChecked(false)
    end)

    if QuestMapFrame and not questMapSizeHooked then
        QuestMapFrame:HookScript("OnSizeChanged", function()
            if panel then
                AnchorPanel()
                if teleportsOpen and panel:IsShown() then PopulatePanel() end
            end
        end)
        questMapSizeHooked = true
    end
    if QuestMapFrame and QuestMapFrame.ContentsAnchor and not contentsAnchorSizeHooked then
        QuestMapFrame.ContentsAnchor:HookScript("OnSizeChanged", function()
            if panel then
                AnchorPanel()
                if teleportsOpen and panel:IsShown() then PopulatePanel() end
            end
        end)
        contentsAnchorSizeHooked = true
    end

    panel.OrnateFrame = CreateTeleportOrnateFrame(panel)

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    if panel.OrnateFrame then
        title:SetPoint("BOTTOM", panel.OrnateFrame, "TOP", -1, 3)
    else
        title:SetPoint("BOTTOM", panel, "TOP", -1, 10)
    end
    title:SetText("Teleports")
    panel.Title = title

    scrollFrame = CreateFrame("ScrollFrame", PANEL_NAME .. "ScrollFrame", panel, "UIPanelScrollFrameTemplate")
    if scrollFrame.SetFrameLevel then scrollFrame:SetFrameLevel(4) end
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    if scrollFrame.SetClipsChildren then scrollFrame:SetClipsChildren(true) end

    local bg = scrollFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    bg:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", 0, 0)
    if bg.SetAtlas then bg:SetAtlas("QuestLog-main-background") else bg:SetColorTexture(0.05, 0.04, 0.03, 0.92) end
    scrollFrame.Background = bg

    local bar = scrollFrame.ScrollBar or _G[(scrollFrame:GetName() or "") .. "ScrollBar"]
    if bar and bar.ClearAllPoints then
        panel.SetVerticalScroll = function(_, value)
            if scrollFrame and scrollFrame.SetVerticalScroll then
                scrollFrame:SetVerticalScroll(value or 0)
            end
        end
        panel.GetVerticalScroll = function()
            return scrollFrame and scrollFrame.GetVerticalScroll and scrollFrame:GetVerticalScroll() or 0
        end
        panel.GetVerticalScrollRange = function()
            return scrollFrame and scrollFrame.GetVerticalScrollRange and scrollFrame:GetVerticalScrollRange() or 0
        end

        bar:SetParent(panel)
        if bar.SetFrameLevel then bar:SetFrameLevel(5) end
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 8, 2)
        bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 8, -4)
        SkinTeleportMinimalScrollBar(bar)
        bar:Show()
    end

    RecreateScrollChild()

    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0
        local maxScroll = self:GetVerticalScrollRange() or 0
        if delta < 0 then
            self:SetVerticalScroll(math.min(maxScroll, current + 36))
        else
            self:SetVerticalScroll(math.max(0, current - 36))
        end
    end)

    SafeHide(panel)
    return panel
end

local function EnsureTab()
    if not QuestMapFrame then return nil end
    if tabButton then return tabButton end

    tabButton = CreateFrame("Button", TAB_NAME, UIParent, "LargeSideTabButtonTemplate")
    tabButton:SetFrameStrata("HIGH")
    tabButton:SetFrameLevel((UIParent.GetFrameLevel and UIParent:GetFrameLevel() or 0) + 21)
    tabButton.tooltipText = "Teleports"
    tabButton.activeAtlas = "questlog-tab-icon-maplegend"
    tabButton.inactiveAtlas = "questlog-tab-icon-maplegend-inactive"

    local anchor = GetPreferredTabAnchor()
    if anchor then
        tabButton:SetPoint("TOP", anchor, "BOTTOM", 0, -3)
    else
        tabButton:SetPoint("TOPRIGHT", QuestMapFrame, "TOPRIGHT", -6, -100)
    end

    if tabButton.SetText then tabButton:SetText("") end
    if tabButton.Text then tabButton.Text:SetText("") end
    if tabButton.Icon then tabButton.Icon:SetAlpha(0) end

    local customIcon = tabButton:CreateTexture(nil, "ARTWORK")
    customIcon:SetPoint("CENTER", tabButton, "CENTER", -2, 0)
    customIcon:SetSize(20, 20)
    customIcon:SetTexture(ICON_INACTIVE)
    customIcon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    tabButton.CustomIcon = customIcon

    SetTabChecked(false)

    tabButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText or "Teleports")
        GameTooltip:AddLine("Shift-right-click a teleport to favorite or unfavorite it.", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("Right-click a teleport to place a map pin when available.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    tabButton:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    tabButton:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" then return end
        WorldMapDungeonPortals:Open()
    end)

    SafeHide(tabButton)
    return tabButton
end

local function SyncMapPresentation()
    -- Combat can dismiss or transform the native World Map without hiding
    -- its addon-owned Teleports overlay. No Teleports surface remains visible
    -- during lockdown, regardless of native frame IsShown() transitions.
    if (InCombatLockdown and InCombatLockdown())
        or not IsEnabled() or not WorldMapFrame or not QuestMapFrame
        or not WorldMapFrame:IsShown() or not QuestMapFrame:IsShown() then
        SetTeleportsOpen(false)
        SafeHide(tabButton)
        return
    end

    AnchorPanel()
    SafeShow(tabButton)
    if restoreTeleportsOnReopen and not teleportsOpen then
        -- The overlay is BearMinimum-owned; Blizzard still remembers the
        -- underlying Legend/Quest tab. Restore only our own presentation.
        SetTeleportsOpen(true)
    elseif teleportsOpen then
        SafeShow(panel)
        PopulatePanel()
    else
        SafeHide(panel)
    end
end

function WorldMapDungeonPortals:SelectBlizzardTab()
    -- Called after Blizzard finishes handling its own tab mouse release.
    restoreTeleportsOnReopen = false
    SetTeleportsOpen(false)
end

-- Blizzard can rebuild the underlying Quest/Legend mode *after* OnShow.
-- Converge the addon-owned overlay once at the end of that native opening
-- sequence; a real native tab click is handled separately by SelectBlizzardTab.
local function QueueMapReopenSync()
    if mapReopenSyncQueued then return end
    mapReopenSyncQueued = true
    local function finish()
        mapReopenSyncQueued = false
        SyncMapPresentation()
    end
    C_Timer.After(0, finish)
end

local function InstallMapObservationHooks()
    if WorldMapFrame and not worldMapVisibilityHooked then
        WorldMapFrame:HookScript("OnShow", function()
            WorldMapDungeonPortals:TryInit()
            SyncMapPresentation()
            QueueMapReopenSync()
        end)
        WorldMapFrame:HookScript("OnHide", function()
            SetTeleportsOpen(false)
            SafeHide(tabButton)
        end)
        worldMapVisibilityHooked = true
    end

    if QuestMapFrame and not questMapVisibilityHooked then
        QuestMapFrame:HookScript("OnShow", function()
            WorldMapDungeonPortals:TryInit()
            SyncMapPresentation()
            QueueMapReopenSync()
        end)
        QuestMapFrame:HookScript("OnHide", function()
            SetTeleportsOpen(false)
            SafeHide(tabButton)
        end)
        questMapVisibilityHooked = true
    end

    -- Do not hide Teleports in a generic QuestMapFrame:SetDisplayMode
    -- observer: Blizzard invokes it while restoring the map on reopen.
    -- Only the player's native tab mouse release deselects Teleports.
end

function WorldMapDungeonPortals:TryInit()
    if not IsEnabled() then return end
    if not WorldMapFrame then pcall(UIParentLoadAddOn, "Blizzard_WorldMap") end
    if not WorldMapFrame or not QuestMapFrame then return end

    EnsurePanel()
    EnsureTab()
    InstallMapObservationHooks()
    SyncMapPresentation()
end

function WorldMapDungeonPortals:Open()
    if (InCombatLockdown and InCombatLockdown()) or not IsEnabled() then return end
    if not WorldMapFrame then pcall(UIParentLoadAddOn, "Blizzard_WorldMap") end
    self:TryInit()
    if not WorldMapFrame or not QuestMapFrame then return end

    if not WorldMapFrame:IsShown() or not QuestMapFrame:IsShown() then
        if type(OpenQuestLog) == "function" then
            OpenQuestLog()
        elseif type(ToggleQuestLog) == "function" then
            ToggleQuestLog()
        elseif type(ToggleMap) == "function" and not WorldMapFrame:IsShown() then
            ToggleMap()
        end
        self:TryInit()
    end

    if WorldMapFrame:IsShown() and QuestMapFrame:IsShown() then
        SafeShow(tabButton)
        SetTeleportsOpen(true)
    end
end

function WorldMapDungeonPortals:Refresh()
    if not IsEnabled() then return end
    self:TryInit()
    if teleportsOpen and panel and panel:IsShown() then PopulatePanel() end
end

function WorldMapDungeonPortals:Enable()
    if initialized then
        self:TryInit()
        return
    end
    initialized = true

    if not WorldMapFrame then pcall(UIParentLoadAddOn, "Blizzard_WorldMap") end

    frame:RegisterEvent("ADDON_LOADED")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    frame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    frame:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    frame:RegisterEvent("ZONE_CHANGED")
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    frame:RegisterEvent("ZONE_CHANGED_INDOORS")
    frame:RegisterEvent("LOADING_SCREEN_DISABLED")
    frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    frame:RegisterEvent("BAG_UPDATE_COOLDOWN")
    frame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "ADDON_LOADED" and arg1 == "Blizzard_WorldMap" then
            WorldMapDungeonPortals:TryInit()
        elseif event == "PLAYER_REGEN_DISABLED" then
            -- Hide the panel and *all* independent covers on combat entry.
            -- Preserve restoreTeleportsOnReopen for an actual later map reopen.
            SyncMapPresentation()
        elseif event == "PLAYER_REGEN_ENABLED" then
            ResolvePendingEquip()
            if HasPendingReequip() and C_Timer and C_Timer.After then
                C_Timer.After(0, TryRestorePendingReequip)
            end
            if panel and panel._csPendingShown ~= nil then
                if panel._csPendingShown then SafeShow(panel) else SafeHide(panel) end
                panel._csPendingShown = nil
            end
            if tabButton and tabButton._csPendingShown ~= nil then
                if tabButton._csPendingShown then SafeShow(tabButton) else SafeHide(tabButton) end
                tabButton._csPendingShown = nil
            end
            SyncMapPresentation()
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            ResolvePendingEquip()
            FinalizeRestoredSlots()
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
            if arg1 == "player" and HasPendingReequip() and IsPendingReequipSpell(arg3) and C_Timer and C_Timer.After then
                C_Timer.After(0, TryRestorePendingReequip)
            end
        elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED_INDOORS" or event == "LOADING_SCREEN_DISABLED" then
            if HasPendingReequip() and C_Timer and C_Timer.After then
                C_Timer.After(0.1, TryRestorePendingReequip)
            end
        elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
            if teleportsOpen and panel and panel:IsShown() then RefreshVisibleCooldowns() end
        end
    end)

    self:TryInit()
end

function WorldMapDungeonPortals:Disable()
    restoreTeleportsOnReopen = false
    teleportsOpen = false
    SafeHide(panel)
    SafeHide(tabButton)
    SetTabChecked(false)
end

BM_RegisterFeature("worldMapDungeonPortals", {
    name = WorldMapDungeonPortals.title,
    category = "User Interface",
    description = WorldMapDungeonPortals.description,
    defaultEnabled = WorldMapDungeonPortals.defaultEnabled,
    alwaysOn = true,
    hideFromOptions = true,
    enable = function() WorldMapDungeonPortals:Enable() end,
    disable = function() WorldMapDungeonPortals:Disable() end,
})
