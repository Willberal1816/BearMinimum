BearMinimum = BearMinimum or {}

local QuestActionButton = {}
BearMinimum.QuestActionButton = QuestActionButton

local BUTTON_NAME = "BearMinimumQuestActionButton"
local SHARED_BINDING_COMMAND = "EXTRAACTIONBUTTON1"
local MAX_CONTEXT_DISTANCE_YARDS = 1000
local MAX_CONTEXT_DISTANCE_SQ = MAX_CONTEXT_DISTANCE_YARDS * MAX_CONTEXT_DISTANCE_YARDS

-- The button itself owns the protected action, secure visibility state, and
-- binding. Keeping those responsibilities on one secure frame follows the
-- reference ExtraQuestButton architecture and avoids split protected ownership.
local ATTRIBUTE_HANDLER = [[
local bindingParent = "EXTRAACTIONBUTTON1"

if name == "item" then
    if value and not self:IsShown() and not HasExtraActionBar() then
        self:Show()
    elseif not value then
        self:Hide()
        self:ClearBindings()
    end
elseif name == "state-visible" then
    if value == "show" then
        self:CallMethod("UpdateState")
    else
        self:Hide()
        self:ClearBindings()
        self:SetAttribute("item", nil)
    end
end

if self:IsShown() then
    self:ClearBindings()
    local key1, key2 = GetBindingKey(bindingParent)
    if key1 then self:SetBindingClick(true, key1, self:GetName(), "LeftButton") end
    if key2 then self:SetBindingClick(true, key2, self:GetName(), "LeftButton") end
end
]]

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function CurrentMapID()
    if C_Map and C_Map.GetBestMapForUnit then
        return C_Map.GetBestMapForUnit("player")
    end
end

local function GetItemID(itemLink)
    if not itemLink or not C_Item or not C_Item.GetItemInfoInstant then return nil end
    return C_Item.GetItemInfoInstant(itemLink)
end

local function GetItemCount(itemID)
    if not itemID or not C_Item or not C_Item.GetItemCount then return 0 end
    local count = C_Item.GetItemCount(itemID)
    if IsSecret(count) then return 0 end
    return tonumber(count) or 0
end

local function ResolveQuestItem(questID, logIndex)
    if not logIndex or type(GetQuestLogSpecialItemInfo) ~= "function" then return nil end

    local itemLink, _, _, showWhenComplete = GetQuestLogSpecialItemInfo(logIndex)
    if not itemLink then return nil end

    local itemID = GetItemID(itemLink)
    if not itemID or GetItemCount(itemID) <= 0 then return nil end

    if C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) and not showWhenComplete then
        return nil
    end

    return itemLink, itemID
end

local function QuestContextScore(questID, info)
    if C_QuestLog and C_QuestLog.GetDistanceSqToQuest then
        local distanceSq = C_QuestLog.GetDistanceSqToQuest(questID)
        if type(distanceSq) == "number" and not IsSecret(distanceSq) and distanceSq <= MAX_CONTEXT_DISTANCE_SQ then
            return math.sqrt(distanceSq)
        end
    end

    if CurrentMapID() and info and info.hasLocalPOI and C_QuestLog and C_QuestLog.IsOnMap and C_QuestLog.IsOnMap(questID) then
        return MAX_CONTEXT_DISTANCE_YARDS
    end
end

local function AddCandidate(candidates, seen, questID, logIndex, info)
    if not questID then return end

    local itemLink, itemID = ResolveQuestItem(questID, logIndex)
    if not itemLink or not itemID or seen[itemID] then return end

    local contextScore = QuestContextScore(questID, info)
    if not contextScore then return end

    seen[itemID] = true
    candidates[#candidates + 1] = {
        itemLink = itemLink,
        itemID = itemID,
        contextScore = contextScore,
    }
end

local function FindBestQuestItem()
    if not C_QuestLog or not C_QuestLog.GetNumQuestLogEntries or not C_QuestLog.GetInfo then
        return nil
    end

    local candidates, seen = {}, {}
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and info.questID then
            AddCandidate(candidates, seen, info.questID, index, info)
        end
    end

    table.sort(candidates, function(a, b)
        if a.contextScore ~= b.contextScore then return a.contextScore < b.contextScore end
        return a.itemID < b.itemID
    end)

    local best = candidates[1]
    return best and best.itemLink, best and best.itemID
end

local function SetHotkeyText(button)
    local key1 = GetBindingKey(SHARED_BINDING_COMMAND)
    button.HotKey:SetText(key1 and GetBindingText(key1, 1) or "")
end

local function UpdateVisuals(button, itemLink, itemID)
    local icon
    if C_Item and C_Item.GetItemIconByID then
        icon = C_Item.GetItemIconByID(itemID)
    end
    if not icon and C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, instantIcon = C_Item.GetItemInfoInstant(itemID)
        icon = instantIcon
    end

    button.Icon:SetTexture(icon or 134400)
    local count = GetItemCount(itemID)
    button.Count:SetText(count > 1 and count or "")

    if C_Item and C_Item.GetItemCooldown then
        local start, duration, enable = C_Item.GetItemCooldown(itemID)
        CooldownFrame_Set(button.Cooldown, start or 0, duration or 0, enable or 0)
    end

    button.itemLink = itemLink
    button.itemID = itemID
end

local function ClearVisuals(button)
    button.itemLink = nil
    button.itemID = nil
    button.Count:SetText("")
    CooldownFrame_Set(button.Cooldown, 0, 0, 0)
end

local function AnchorButton(button)
    if not button then return end
    if InCombatLockdown() then
        QuestActionButton.pendingAnchor = true
        return
    end

    button:ClearAllPoints()

    local anchor = _G.ExtraAbilityContainer
    local x, y
    if anchor and type(anchor.GetCenter) == "function" then
        x, y = anchor:GetCenter()
    end

    if type(x) == "number" and type(y) == "number" and not IsSecret(x) and not IsSecret(y) then
        local anchorScale = anchor.GetEffectiveScale and anchor:GetEffectiveScale() or 1
        local parentScale = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
        local scaleRatio = (tonumber(anchorScale) or 1) / math.max(tonumber(parentScale) or 1, 0.001)
        button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scaleRatio, y * scaleRatio)
    else
        button:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
    end

    QuestActionButton.pendingAnchor = nil
end

local function ConfigureSecureState(button)
    if not button then return end
    if InCombatLockdown() then
        QuestActionButton.pendingSecureConfiguration = true
        return
    end

    UnregisterStateDriver(button, "visible")
    button:SetAttribute("_onattributechanged", ATTRIBUTE_HANDLER)
    button:SetAttribute("type", "item")
    RegisterStateDriver(button, "visible", "[extrabar][petbattle] hide; show")
    button:SetAttribute("binding", GetTime())
    SetHotkeyText(button)
    QuestActionButton.pendingSecureConfiguration = nil
end

function QuestActionButton:Update()
    local button = self.button
    if not self.enabled or not button then return end

    if InCombatLockdown() then
        self.pendingUpdate = true
        return
    end

    local itemLink, itemID = FindBestQuestItem()
    if not itemLink or not itemID then
        button:SetAttribute("item", nil)
        ClearVisuals(button)
        self.pendingUpdate = nil
        return
    end

    UpdateVisuals(button, itemLink, itemID)
    button:SetAttribute("item", "item:" .. tostring(itemID))
    self.pendingUpdate = nil
end

function QuestActionButton:CreateButton()
    if self.button then return self.button end

    local templates = "SecureActionButtonTemplate,SecureHandlerStateTemplate,SecureHandlerAttributeTemplate"
    local button = CreateFrame("CheckButton", BUTTON_NAME, UIParent, templates)
    button:SetSize(52, 52)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:Hide()

    local icon = button:CreateTexture("$parentIcon", "BACKGROUND")
    icon:SetAllPoints(button)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(134400)
    button.Icon = icon

    local normal = button:CreateTexture("$parentNormalTexture", "ARTWORK")
    normal:SetPoint("TOPLEFT")
    normal:SetSize(55, 54)
    normal:SetAtlas("UI-HUD-ActionBar-IconFrame")
    button:SetNormalTexture(normal)

    local pushed = button:CreateTexture("$parentPushedTexture", "OVERLAY")
    pushed:SetPoint("TOPLEFT")
    pushed:SetSize(55, 54)
    pushed:SetAtlas("UI-HUD-ActionBar-IconFrame-Down")
    button:SetPushedTexture(pushed)

    local highlight = button:CreateTexture("$parentHighlightTexture", "OVERLAY")
    highlight:SetPoint("TOPLEFT")
    highlight:SetSize(54, 53)
    highlight:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
    button:SetHighlightTexture(highlight)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    button.Cooldown = cooldown

    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
    button.Count = count

    local hotkey = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    hotkey:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -1, -1)
    button.HotKey = hotkey

    button:SetScript("OnEnter", function(selfButton)
        if selfButton.itemLink then
            GameTooltip:SetOwner(selfButton, "ANCHOR_LEFT")
            GameTooltip:SetHyperlink(selfButton.itemLink)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)

    button.UpdateState = function()
        QuestActionButton:Update()
    end

    self.button = button
    AnchorButton(button)
    ConfigureSecureState(button)
    return button
end

function QuestActionButton:Enable()
    self.enabled = true
    local button = self:CreateButton()
    ConfigureSecureState(button)
    self:Update()
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD",
    "QUEST_LOG_UPDATE",
    "QUEST_POI_UPDATE",
    "QUEST_WATCH_LIST_CHANGED",
    "ZONE_CHANGED",
    "ZONE_CHANGED_NEW_AREA",
    "PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED",
    "WAYPOINT_UPDATE",
    "BAG_UPDATE_DELAYED",
    "BAG_UPDATE_COOLDOWN",
    "UPDATE_BINDINGS",
    "UPDATE_EXTRA_ACTIONBAR",
    "PLAYER_REGEN_ENABLED",
}) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if QuestActionButton.pendingAnchor and QuestActionButton.button then
            AnchorButton(QuestActionButton.button)
        end
        if QuestActionButton.pendingSecureConfiguration and QuestActionButton.button then
            ConfigureSecureState(QuestActionButton.button)
        end
    elseif event == "PLAYER_ENTERING_WORLD" and QuestActionButton.button then
        AnchorButton(QuestActionButton.button)
    elseif event == "UPDATE_BINDINGS" and QuestActionButton.button then
        ConfigureSecureState(QuestActionButton.button)
    end

    if QuestActionButton.enabled and QuestActionButton.button then
        QuestActionButton:Update()
    end
end)

local startupFrame = CreateFrame("Frame")
startupFrame:RegisterEvent("PLAYER_LOGIN")
startupFrame:SetScript("OnEvent", function()
    QuestActionButton:Enable()
end)
