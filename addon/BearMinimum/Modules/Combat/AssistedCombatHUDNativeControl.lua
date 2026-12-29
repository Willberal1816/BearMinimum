-- sole Assisted Combat HUD resource renderer.
-- restore one bounded action-binding snapshot per render and
-- attribute the real deferred render instead of timing only the queue request.
-- restore structural/dynamic ownership separation. Shapeshift and
-- action-page events update already-rendered resources in place and never rebuild
-- explicit membership, hide buttons, or recalculate HUD geometry. Current override
-- spell IDs remain presentation-local and never mutate structural resource objects.
-- Explicit tracking from AssistedCombatHUDResourceVisibility is the only membership
-- source. This renderer owns BearMinimum HUD resource buttons and geometry; Blizzard
-- Action Buttons and Cooldown Viewer frames remain read-only.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Native = Runtime.AssistedCombatHUDNativeControl or {}
Runtime.AssistedCombatHUDNativeControl = Native

local VIEWER_NAME = "BearMinimumAssistedCombatViewer"
local ICON_SIZE = 48
local SIDE_WRAP = 8
local DEFAULT_UTILITY_WRAP = 12
local MAX_UTILITY_WRAP = 40
local MAX_DISPLAY_COUNT = 99

local ACTION_BUTTON_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}

local buttons = { offensive = {}, defensive = {}, utility = {} }
local lastLayoutSignature = ""
local refreshQueued = false
local refreshStructural = false
local dynamicRefreshQueued = false
local dynamicRefreshNeedsBinding = false
local lastRendered = { offensive = 0, defensive = 0, utility = 0 }

local SafeCall = BM_SafeCall

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("AssistedCombatHUDNativeControl", action, fields)
    end
end

local function StartRenderPerformance(structural)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) ~= "table" or type(provider.PerformanceStart) ~= "function" then return nil end
    return provider:PerformanceStart(
        "assisted_combat_hud",
        "native.render",
        structural == true and "structural" or "dynamic"
    )
end

local function FinishRenderPerformance(token, actualWorkCount, noOpCount, workUnitCount)
    if not token then return end
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) ~= "table" or type(provider.PerformanceFinish) ~= "function" then return end
    provider:PerformanceFinish(token, actualWorkCount, noOpCount, 0, workUnitCount, true)
end

local function GetViewer()
    return _G[VIEWER_NAME]
end

local function GetDB()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.assistedCombatViewer = root.assistedCombatViewer or {}
    local db = root.assistedCombatViewer
    if db.showCooldowns == nil then db.showCooldowns = true end
    if db.showDefensives == nil then db.showDefensives = true end
    if db.showUtility == nil then db.showUtility = true end
    local wrap = tonumber(db.utilityWrapCount) or DEFAULT_UTILITY_WRAP
    wrap = math.max(1, math.min(MAX_UTILITY_WRAP, math.floor(wrap + 0.5)))
    db.utilityWrapCount = wrap
    return db
end

local function IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" and SafeCall(manager.IsEditModeActive, manager) == true then return true end
    if manager.editModeActive == true then return true end
    return type(manager.IsShown) == "function" and SafeCall(manager.IsShown, manager) == true or false
end

local function BaseSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    if C_Spell and type(C_Spell.GetBaseSpell) == "function" then
        local base = tonumber(SafeCall(C_Spell.GetBaseSpell, spellID))
        if base and base > 0 then return base end
    end
    if C_SpellBook and type(C_SpellBook.FindBaseSpellByID) == "function" then
        local base = tonumber(SafeCall(C_SpellBook.FindBaseSpellByID, spellID))
        if base and base > 0 then return base end
    end
    return spellID
end

local function CurrentSpellID(baseSpellID)
    baseSpellID = tonumber(baseSpellID)
    if not baseSpellID then return nil end
    if C_Spell and type(C_Spell.GetOverrideSpell) == "function" then
        local override = tonumber(SafeCall(C_Spell.GetOverrideSpell, baseSpellID, 0, true))
        if override and override > 0 then return override end
    end
    if C_SpellBook and type(C_SpellBook.FindSpellOverrideByID) == "function" then
        local override = tonumber(SafeCall(C_SpellBook.FindSpellOverrideByID, baseSpellID))
        if override and override > 0 then return override end
    end
    return baseSpellID
end

local function CompactBinding(text)
    if type(text) ~= "string" or text == "" then return text end
    local rest, modifiers = text, ""
    local prefixes = {
        { "CONTROL", "C" }, { "CTRL", "C" }, { "SHIFT", "S" },
        { "ALT", "A" }, { "META", "M" },
    }
    for _ = 1, 4 do
        local upper, matched = rest:upper(), false
        for _, entry in ipairs(prefixes) do
            local s, e = upper:find("^" .. entry[1] .. "%s*[%-%+]%s*")
            if s then
                modifiers = modifiers .. entry[2]
                rest = rest:sub(e + 1)
                matched = true
                break
            end
        end
        if not matched then break end
    end
    rest = rest:gsub("^%s+", ""):gsub("%s+$", "")
    return modifiers == "" and rest or (modifiers .. rest)
end

local function GetBindingForButton(button)
    if not button or type(button.GetName) ~= "function" then return nil end
    local key
    if type(button.bindingAction) == "string" and button.bindingAction ~= "" and type(GetBindingKey) == "function" then
        key = SafeCall(GetBindingKey, button.bindingAction)
    end
    if not key and type(GetBindingKey) == "function" then
        local name = SafeCall(button.GetName, button)
        if type(name) == "string" and name ~= "" then
            key = SafeCall(GetBindingKey, "CLICK " .. name .. ":LeftButton")
        end
    end
    if type(key) ~= "string" or key == "" then return nil end
    local display = type(GetBindingText) == "function" and SafeCall(GetBindingText, key, 1) or key
    return CompactBinding(type(display) == "string" and display or key)
end

local function BuildActionBindingSnapshot()
    local snapshot = {}
    if type(GetActionInfo) ~= "function" then return snapshot end

    for prefixIndex, prefix in ipairs(ACTION_BUTTON_PREFIXES) do
        for buttonIndex = 1, 12 do
            local button = _G[prefix .. buttonIndex]
            if button and type(button.action) == "number" then
                local actionType, id, subType = SafeCall(GetActionInfo, button.action)
                local spellID, itemID
                if actionType == "spell" then
                    spellID = tonumber(id)
                elseif actionType == "macro" then
                    if subType == "spell" and tonumber(id) then spellID = tonumber(id) end
                    if not spellID and type(GetMacroSpell) == "function" then
                        spellID = tonumber(SafeCall(GetMacroSpell, tonumber(id)))
                    end
                elseif actionType == "item" then
                    itemID = tonumber(id)
                end

                if spellID or itemID then
                    snapshot[#snapshot + 1] = {
                        spellID = spellID,
                        baseSpellID = spellID and (BaseSpellID(spellID) or spellID) or nil,
                        itemID = itemID,
                        key = GetBindingForButton(button),
                        order = ((prefixIndex - 1) * 12) + buttonIndex,
                    }
                end
            end
        end
    end

    return snapshot
end

local function FindSpellBinding(baseSpellID, currentSpellID, snapshot)
    local wantedBase = BaseSpellID(baseSpellID) or tonumber(baseSpellID)
    local wantedCurrent = tonumber(currentSpellID) or wantedBase
    local bestKey, bestScore
    local entries = type(snapshot) == "table" and snapshot or BuildActionBindingSnapshot()
    for _, entry in ipairs(entries) do
        local spellID = entry.spellID
        if spellID and (spellID == wantedCurrent or spellID == wantedBase or entry.baseSpellID == wantedBase) then
            local key = entry.key
            if key then
                local score = 1000 - (entry.order or 0)
                if not bestScore or score > bestScore then bestScore, bestKey = score, key end
            end
        end
    end
    return bestKey
end
Runtime.TTFindSpellBinding = FindSpellBinding

local function FindItemBinding(itemID, snapshot)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    local entries = type(snapshot) == "table" and snapshot or BuildActionBindingSnapshot()
    for _, entry in ipairs(entries) do
        if entry.itemID == itemID and entry.key then return entry.key end
    end
    return nil
end

local function CreateResourceButton(viewer)
    local button = CreateFrame("Frame", nil, viewer, "BackdropTemplate")
    button:SetSize(ICON_SIZE, ICON_SIZE)
    button:EnableMouse(false)
    button.bearMinimumNativeSelection = true
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    button:SetBackdropColor(0.02, 0.02, 0.02, 0.72)
    button:SetBackdropBorderColor(0.20, 0.20, 0.20, 0.82)

    button.nativeIcon = button:CreateTexture(nil, "ARTWORK")
    button.nativeIcon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    button.nativeIcon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
    button.nativeIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    button.nativeCooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.nativeCooldown:SetAllPoints(button.nativeIcon)
    button.nativeCooldown:SetDrawEdge(false)
    button.nativeCooldown:SetDrawBling(false)
    button.nativeCooldown:SetHideCountdownNumbers(false)

    button.nativeKeybind = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.nativeKeybind:SetPoint("TOPRIGHT", button, "TOPRIGHT", -3, -3)
    button.nativeKeybind:SetJustifyH("RIGHT")
    button.nativeKeybind:SetTextColor(1, 1, 1)
    if button.nativeKeybind.SetFont and STANDARD_TEXT_FONT then
        button.nativeKeybind:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    end

    button.nativeCount = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.nativeCount:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
    button.nativeCount:SetJustifyH("RIGHT")
    button.nativeCount:SetJustifyV("BOTTOM")
    button.nativeCount:SetTextColor(1, 1, 1)
    if button.nativeCount.SetFont and STANDARD_TEXT_FONT then
        button.nativeCount:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
    end

    button:Hide()
    return button
end

local function EnsureButton(lane, index, viewer)
    buttons[lane][index] = buttons[lane][index] or CreateResourceButton(viewer)
    return buttons[lane][index]
end

local function ClearButton(button)
    if not button then return end
    button.resource = nil
    button.nativeIcon:SetTexture(nil)
    button.nativeKeybind:SetText("")
    button.nativeCount:SetText("")
    button.nativeCooldown:Clear()
    button:Hide()
end

local function SpellIcon(spellID)
    if C_Spell and type(C_Spell.GetSpellTexture) == "function" then return SafeCall(C_Spell.GetSpellTexture, spellID) end
    local info = C_Spell and type(C_Spell.GetSpellInfo) == "function" and SafeCall(C_Spell.GetSpellInfo, spellID) or nil
    return type(info) == "table" and info.iconID or nil
end

local function UpdateSpellCooldown(button, spellID)
    if C_Spell and type(C_Spell.GetSpellCooldownDuration) == "function" then
        local duration = SafeCall(C_Spell.GetSpellCooldownDuration, spellID, true)
        if duration and type(button.nativeCooldown.SetCooldownFromDurationObject) == "function" then
            local ok = pcall(button.nativeCooldown.SetCooldownFromDurationObject, button.nativeCooldown, duration)
            if ok then return end
        end
    end
    if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
        local info = SafeCall(C_Spell.GetSpellCooldown, spellID)
        if type(info) == "table" and info.isEnabled ~= false
            and tonumber(info.startTime) and tonumber(info.duration)
            and info.startTime > 0 and info.duration > 0 then
            button.nativeCooldown:SetCooldown(info.startTime, info.duration, tonumber(info.modRate) or 1)
            return
        end
    end
    button.nativeCooldown:Clear()
end

local function UpdateItemCooldown(button, resource)
    if resource.equipSlot and type(GetInventoryItemCooldown) == "function" then
        local startTime, duration, enabled = SafeCall(GetInventoryItemCooldown, "player", resource.equipSlot)
        if enabled == 1 and tonumber(startTime) and tonumber(duration) and startTime > 0 and duration > 0 then
            button.nativeCooldown:SetCooldown(startTime, duration)
            return
        end
    end
    if C_Item and type(C_Item.GetItemCooldown) == "function" then
        local startTime, duration, enabled = SafeCall(C_Item.GetItemCooldown, resource.itemID)
        if enabled ~= false and tonumber(startTime) and tonumber(duration) and startTime > 0 and duration > 0 then
            button.nativeCooldown:SetCooldown(startTime, duration)
            return
        end
    end
    button.nativeCooldown:Clear()
end

local function UpdateButton(button, resource, bindingSnapshot, updateBinding)
    button.resource = resource
    if resource.kind == "spell" then
        local spellID = CurrentSpellID(resource.baseSpellID or resource.spellID) or resource.spellID
        button.nativeIcon:SetTexture(SpellIcon(spellID) or resource.icon)
        if updateBinding ~= false then
            button.nativeKeybind:SetText(FindSpellBinding(resource.baseSpellID, spellID, bindingSnapshot) or "")
        end
        UpdateSpellCooldown(button, spellID)
        if C_Spell and type(C_Spell.GetSpellDisplayCount) == "function" then
            local value = SafeCall(C_Spell.GetSpellDisplayCount, spellID, MAX_DISPLAY_COUNT, "*")
            button.nativeCount:SetText(type(value) == "string" and value or "")
        else
            button.nativeCount:SetText("")
        end
    elseif resource.kind == "item" then
        local icon = C_Item and type(C_Item.GetItemIconByID) == "function"
            and SafeCall(C_Item.GetItemIconByID, resource.itemID)
            or resource.icon
        button.nativeIcon:SetTexture(icon)
        if updateBinding ~= false then
            button.nativeKeybind:SetText(FindItemBinding(resource.itemID, bindingSnapshot) or "")
        end
        UpdateItemCooldown(button, resource)
        local count = C_Item and type(C_Item.GetItemCount) == "function"
            and tonumber(SafeCall(C_Item.GetItemCount, resource.itemID, false, false, false, false))
            or 0
        button.nativeCount:SetText(count and count > 1 and tostring(count) or "")
    end
end

local function LaneEnabled(lane)
    local db = GetDB()
    if not db then return true end
    if lane == "offensive" then return db.showCooldowns ~= false end
    if lane == "defensive" then return db.showDefensives ~= false end
    if lane == "utility" then return db.showUtility ~= false end
    return true
end

local function LayoutSide(viewer, lane, resources, side, bindingSnapshot)
    local enabled = LaneEnabled(lane)
    local rendered = 0
    for index = 1, math.max(#resources, #buttons[lane]) do
        local resource = resources[index]
        local button = EnsureButton(lane, index, viewer)
        if resource and enabled then
            UpdateButton(button, resource, bindingSnapshot, true)
            local zero = index - 1
            local column, row = zero % SIDE_WRAP, math.floor(zero / SIDE_WRAP)
            button:ClearAllPoints()
            if side == "LEFT" then
                button:SetPoint("BOTTOMRIGHT", viewer, "BOTTOMLEFT", -(column * ICON_SIZE), row * ICON_SIZE)
            else
                button:SetPoint("BOTTOMLEFT", viewer, "BOTTOMRIGHT", column * ICON_SIZE, row * ICON_SIZE)
            end
            button:Show()
            rendered = rendered + 1
        else
            ClearButton(button)
        end
    end
    return rendered
end

local function LayoutUtility(viewer, resources, bindingSnapshot)
    local enabled = LaneEnabled("utility")
    local db = GetDB()
    local wrap = db and db.utilityWrapCount or DEFAULT_UTILITY_WRAP
    local rendered = 0
    for index = 1, math.max(#resources, #buttons.utility) do
        local resource = resources[index]
        local button = EnsureButton("utility", index, viewer)
        if resource and enabled then
            UpdateButton(button, resource, bindingSnapshot, true)
            local zero = index - 1
            local row, column = math.floor(zero / wrap), zero % wrap
            local rowStart = row * wrap + 1
            local rowCount = math.min(wrap, #resources - rowStart + 1)
            local startX = -(rowCount * ICON_SIZE) / 2
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", viewer, "BOTTOM", startX + column * ICON_SIZE, -(row * ICON_SIZE))
            button:Show()
            rendered = rendered + 1
        else
            ClearButton(button)
        end
    end
    return rendered, wrap
end

local function UpdateDynamicState(updateBinding)
    local bindingSnapshot = updateBinding == false and nil or BuildActionBindingSnapshot()
    for _, lane in ipairs({ "offensive", "defensive", "utility" }) do
        for _, button in ipairs(buttons[lane]) do
            if button and type(button.IsShown) == "function" and button:IsShown()
                and type(button.resource) == "table" then
                UpdateButton(button, button.resource, bindingSnapshot, updateBinding ~= false)
            end
        end
    end
end

local function QueueDynamicRefresh(updateBinding)
    if updateBinding == true then dynamicRefreshNeedsBinding = true end
    if dynamicRefreshQueued then return end
    dynamicRefreshQueued = true
    C_Timer.After(0, function()
        local needsBinding = dynamicRefreshNeedsBinding
        dynamicRefreshQueued = false
        dynamicRefreshNeedsBinding = false
        UpdateDynamicState(needsBinding)
    end)
end

local function SaveViewerPosition(viewer)
    if not viewer or not UIParent then return end
    local vx, vy = SafeCall(viewer.GetCenter, viewer)
    local ux, uy = SafeCall(UIParent.GetCenter, UIParent)
    if type(vx) ~= "number" or type(vy) ~= "number" or type(ux) ~= "number" or type(uy) ~= "number" then return end
    local scale = tonumber(SafeCall(viewer.GetScale, viewer)) or 1
    if scale <= 0 then scale = 1 end
    local x, y = (vx - ux) / scale, (vy - uy) / scale
    local db = GetDB()
    if db then
        db.point, db.relativePoint, db.x, db.y = "CENTER", "CENTER", x, y
        db.centerAnchorV2 = true
        db.persistViewerSaved, db.persistViewerPoint = true, "CENTER"
        db.persistViewerX, db.persistViewerY, db.scale = x * scale, y * scale, scale
    end
    viewer:ClearAllPoints()
    viewer:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function EnsureMover(viewer)
    if not viewer then return nil end
    local mover = viewer.bearMinimumHUDMoverV2
    if not mover then
        mover = CreateFrame("Button", nil, viewer, "BackdropTemplate")
        viewer.bearMinimumHUDMoverV2 = mover
        mover:SetFrameLevel((viewer:GetFrameLevel() or 0) + 100)
        mover:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
        mover:SetBackdropBorderColor(1.0, 0.82, 0.0, 1.0)
        mover:SetBackdropColor(0, 0, 0, 0.03)
        mover:RegisterForDrag("LeftButton")
        mover:RegisterForClicks("LeftButtonUp")
        mover:SetScript("OnDragStart", function(self)
            if not IsEditModeOpen() then return end
            self.bearMinimumDidDrag = true
            viewer:SetMovable(true)
            viewer:StartMoving()
        end)
        mover:SetScript("OnDragStop", function(self)
            viewer:StopMovingOrSizing()
            SaveViewerPosition(viewer)
            C_Timer.After(0, function() self.bearMinimumDidDrag = false end)
        end)
        mover:SetScript("OnClick", function(self)
            if self.bearMinimumDidDrag or not IsEditModeOpen() then return end
            local engine = Runtime.AssistedCombatViewer
            if type(engine) == "table" and type(engine.OpenEditSettings) == "function" then engine:OpenEditSettings() end
        end)
        mover:Hide()
    end
    return mover
end

local function UpdateMover(viewer, offensiveCount, defensiveCount, utilityCount, utilityWrap)
    local mover = EnsureMover(viewer)
    if not mover then return end
    local leftWidth = math.min(offensiveCount, SIDE_WRAP) * ICON_SIZE
    local rightWidth = math.min(defensiveCount, SIDE_WRAP) * ICON_SIZE
    local sideRows = math.max(
        offensiveCount > 0 and math.ceil(offensiveCount / SIDE_WRAP) or 0,
        defensiveCount > 0 and math.ceil(defensiveCount / SIDE_WRAP) or 0
    )
    local utilityRows = utilityCount > 0 and math.ceil(utilityCount / utilityWrap) or 0
    local utilityHalfWidth = math.min(utilityCount, utilityWrap) * ICON_SIZE / 2
    local minX = math.min(-37 - leftWidth, -utilityHalfWidth)
    local maxX = math.max(37 + rightWidth, utilityHalfWidth)
    local minY = -37 - utilityRows * ICON_SIZE
    local maxY = math.max(37, -37 + sideRows * ICON_SIZE)
    local padding = 8
    mover:ClearAllPoints()
    mover:SetSize((maxX - minX) + padding * 2, (maxY - minY) + padding * 2)
    mover:SetPoint("CENTER", viewer, "CENTER", (minX + maxX) / 2, (minY + maxY) / 2)
    mover:EnableMouse(IsEditModeOpen())
    if IsEditModeOpen() then mover:Show() else mover:Hide() end
end

local function BuildLayoutSignature(lanes, wrap)
    local parts = { "wrap=" .. tostring(wrap) }
    for _, lane in ipairs({ "offensive", "defensive", "utility" }) do
        parts[#parts + 1] = lane .. "=" .. tostring(#lanes[lane])
        for _, resource in ipairs(lanes[lane]) do parts[#parts + 1] = resource.key end
    end
    return table.concat(parts, "|")
end

local function Render(structural)
    local token = StartRenderPerformance(structural)
    local viewer = GetViewer()
    local manager = Runtime.AssistedCombatHUDResourceVisibility
    if not viewer or type(manager) ~= "table" or type(manager.GetRenderableResources) ~= "function" then
        FinishRenderPerformance(token, 0, 1, 0)
        return
    end
    local lanes = manager:GetRenderableResources()
    if type(lanes) ~= "table" then
        FinishRenderPerformance(token, 0, 1, 0)
        return
    end
    lanes.offensive = type(lanes.offensive) == "table" and lanes.offensive or {}
    lanes.defensive = type(lanes.defensive) == "table" and lanes.defensive or {}
    lanes.utility = type(lanes.utility) == "table" and lanes.utility or {}

    -- 's known-good low-P renderer built the Blizzard action-bar binding
    -- snapshot once and reused it for every HUD resource. consolidation
    -- regressed to scanning up to 96 action buttons separately per resource.
    local bindingSnapshot = BuildActionBindingSnapshot()
    local offensiveCount = LayoutSide(viewer, "offensive", lanes.offensive, "LEFT", bindingSnapshot)
    local defensiveCount = LayoutSide(viewer, "defensive", lanes.defensive, "RIGHT", bindingSnapshot)
    local utilityCount, wrap = LayoutUtility(viewer, lanes.utility, bindingSnapshot)
    lastRendered.offensive, lastRendered.defensive, lastRendered.utility =
        offensiveCount, defensiveCount, utilityCount
    UpdateMover(viewer, offensiveCount, defensiveCount, utilityCount, wrap)

    local signature = BuildLayoutSignature(lanes, wrap)
    if signature ~= lastLayoutSignature then
        lastLayoutSignature = signature
        DiagnosticEvent("EXPLICIT_LAYOUT_CHANGED", {
            offensive = offensiveCount,
            defensive = defensiveCount,
            utility = utilityCount,
            utilityWrap = wrap,
            membershipAuthority = "explicit",
        })
    end

    FinishRenderPerformance(
        token,
        1,
        0,
        #bindingSnapshot + #lanes.offensive + #lanes.defensive + #lanes.utility
    )
end

local function QueueRefresh(structural)
    if structural == true then refreshStructural = true end
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, function()
        local needsStructural = refreshStructural
        refreshQueued = false
        refreshStructural = false
        Render(needsStructural)
    end)
end

function Native:Refresh(structural)
    QueueRefresh(structural == true)
end

function Native:CommitFormTransition()
    -- Compatibility surface only. Current-form state projects onto the existing side
    -- buttons in place; it never owns explicit membership, order, or geometry.
    QueueDynamicRefresh(true)
end

function Native:GetDiagnosticState()
    return {
        explicitMembership = true,
        soleResourceRenderer = true,
        cooldownViewerMembership = false,
        actionBarMembership = false,
        formTransitionHold = false,
        formProjectionInPlace = true,
        structuralDynamicSeparation = true,
        formEventsRebuildMembership = false,
        structuralResourceObjectsImmutable = true,
        spellUpdateUsableListener = false,
        canonicalPostLayoutWrapper = false,
        renderedOffensive = lastRendered.offensive,
        renderedDefensive = lastRendered.defensive,
        renderedUtility = lastRendered.utility,
        actionBindingSnapshot = true,
        renderPerformanceAttribution = true,
        idlePolling = false,
    }
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
    "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_USABLE", "UPDATE_BONUS_ACTIONBAR", "ACTIONBAR_PAGE_CHANGED",
    "SPELLS_CHANGED", "UPDATE_BINDINGS", "UPDATE_MACROS", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES",
    "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED",
}) do events:RegisterEvent(event) end

events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LOGIN" then
        QueueRefresh(true)
        return
    end

    if event == "UPDATE_SHAPESHIFT_FORM" or event == "UPDATE_SHAPESHIFT_USABLE"
        or event == "UPDATE_BONUS_ACTIONBAR" or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "SPELLS_CHANGED" or event == "UPDATE_BINDINGS" or event == "UPDATE_MACROS" then
        QueueDynamicRefresh(true)
        return
    end

    if event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_CHARGES" then
        QueueDynamicRefresh(false)
        return
    end

    QueueRefresh(false)
end)

C_Timer.After(0.10, function() QueueRefresh(true) end)
C_Timer.After(0.75, function() QueueRefresh(true) end)
