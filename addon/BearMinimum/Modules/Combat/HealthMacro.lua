BearMinimum = BearMinimum or {}

local HealthMacro = {}

local FEATURE_KEY = "healthMacro"
local MACRO_NAME = "BearMinimumHealthMacro"
local MACRO_ICON = 135913 -- Interface\\Icons\\Spell_Holy_Heal
local RECUPERATE_SPELL_ID = 1231411
local RECUPERATE_FALLBACK = "Recuperate"
local UPDATE_DELAY = 0.20

local HEALTHSTONE = "stone"
local POTION = "potion"

local HEALTH_ITEMS = {
    -- Healthstones
    { key = "Healthstone", id = 5512, requiredLevel = 5, heal = 25, kind = HEALTHSTONE },
    { key = "Demonic Healthstone", id = 224464, requiredLevel = 5, heal = 25, kind = HEALTHSTONE },

    -- Midnight
    { key = "Concentrated Silvermoon Health Potion 3", id = 271883, requiredLevel = 81, heal = 300898, kind = POTION },
    { key = "Concentrated Silvermoon Health Potion 2", id = 271884, requiredLevel = 81, heal = 241304, kind = POTION },
    { key = "Silvermoon Healing Potion 2", id = 241304, requiredLevel = 81, heal = 241303, kind = POTION },
    { key = "Silvermoon Healing Potion 1", id = 241305, requiredLevel = 81, heal = 205956, kind = POTION },
    { key = "Refreshing Serum 2", id = 241306, requiredLevel = 81, heal = 202377, kind = POTION },
    { key = "Potent Healing Potion", id = 258138, requiredLevel = 81, heal = 175000, kind = POTION },
    { key = "Refreshing Serum 1", id = 241307, requiredLevel = 81, heal = 156095, kind = POTION },

    -- The War Within
    { key = "Invigorating Healing Potion 3", id = 244839, requiredLevel = 71, heal = 72000, kind = POTION },
    { key = "Invigorating Healing Potion 2", id = 244838, requiredLevel = 71, heal = 67000, kind = POTION },
    { key = "Invigorating Healing Potion 1", id = 244835, requiredLevel = 71, heal = 62000, kind = POTION },
    { key = "Algari Healing Potion 3", id = 211880, requiredLevel = 71, heal = 52200, kind = POTION },
    { key = "Algari Healing Potion 2", id = 211879, requiredLevel = 71, heal = 49800, kind = POTION },
    { key = "Algari Healing Potion 1", id = 211878, requiredLevel = 71, heal = 47400, kind = POTION },
    { key = "Cavedweller's Delight 3", id = 212244, requiredLevel = 71, heal = 47000, kind = POTION },
    { key = "Cavedweller's Delight 2", id = 212243, requiredLevel = 71, heal = 44500, kind = POTION },
    { key = "Cavedweller's Delight 1", id = 212242, requiredLevel = 71, heal = 42000, kind = POTION },

    -- Older fallbacks
    { key = "Refreshing Healing Potion 3", id = 207023, requiredLevel = 70, heal = 32000, kind = POTION },
    { key = "Refreshing Healing Potion 2", id = 207022, requiredLevel = 70, heal = 29000, kind = POTION },
    { key = "Refreshing Healing Potion 1", id = 207021, requiredLevel = 70, heal = 26000, kind = POTION },
    { key = "Refreshing Healing Potion 3", id = 191380, requiredLevel = 61, heal = 30000, kind = POTION },
    { key = "Refreshing Healing Potion 2", id = 191379, requiredLevel = 61, heal = 27000, kind = POTION },
    { key = "Refreshing Healing Potion 1", id = 191378, requiredLevel = 61, heal = 24000, kind = POTION },
    { key = "Spiritual Healing Potion", id = 171267, requiredLevel = 51, heal = 12000, kind = POTION },
    { key = "Abyssal Healing Potion", id = 169451, requiredLevel = 40, heal = 16000, kind = POTION },
    { key = "Coastal Healing Potion", id = 152615, requiredLevel = 40, heal = 8000, kind = POTION },
    { key = "Ancient Healing Potion", id = 127834, requiredLevel = 40, heal = 6000, kind = POTION },
    { key = "Aged Healing Potion", id = 136569, requiredLevel = 40, heal = 6000, kind = POTION },
    { key = "Healing Tonic", id = 109223, requiredLevel = 35, heal = 3400, kind = POTION },
    { key = "Master Healing Potion", id = 76097, requiredLevel = 32, heal = 2200, kind = POTION },
    { key = "Mystical Healing Potion", id = 57191, requiredLevel = 30, heal = 1000, kind = POTION },
    { key = "Runic Healing Potion", id = 33447, requiredLevel = 27, heal = 1200, kind = POTION },
    { key = "Survivalist's Healing Potion", id = 224021, requiredLevel = 5, heal = 750, kind = POTION },
}

local eventFrame
local updateTimer
local lastBody
local warnedMacroLimit

local function ChatWarn(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BearMinimum Health Macro:|r " .. tostring(message))
    end
end

local function IsFeatureOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function PlayerInCombat()
    return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player"))
end

local function GetPlayerLevel()
    return UnitLevel and (UnitLevel("player") or 1) or 1
end

local function GetRecuperateName()
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(RECUPERATE_SPELL_ID)
        if info and info.name and info.name ~= "" then
            return info.name
        end
    end

    if GetSpellInfo then
        local name = GetSpellInfo(RECUPERATE_SPELL_ID)
        if name and name ~= "" then
            return name
        end
    end

    return RECUPERATE_FALLBACK
end

local function GetItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, false, false) or 0
    end
    if _G.GetItemCount then
        return _G.GetItemCount(itemID, false, false) or 0
    end
    return 0
end

local function ItemIsUsable(itemID)
    if C_Item and C_Item.IsUsableItem then
        local usable = C_Item.IsUsableItem(itemID)
        return usable == true
    end
    if _G.IsUsableItem then
        local usable = _G.IsUsableItem(itemID)
        return usable == true
    end
    return true
end

local function PlayerHasUsableItem(itemID)
    return itemID and GetItemCount(itemID) > 0 and ItemIsUsable(itemID)
end

local function IsBetter(candidate, current)
    if not current then return true end

    local candidateLevel = candidate.requiredLevel or 0
    local currentLevel = current.requiredLevel or 0
    if candidateLevel ~= currentLevel then
        return candidateLevel > currentLevel
    end

    local candidateHeal = candidate.heal or 0
    local currentHeal = current.heal or 0
    if candidateHeal ~= currentHeal then
        return candidateHeal > currentHeal
    end

    return (candidate.id or 0) > (current.id or 0)
end

local function FindBestHealthstoneAndPotion()
    local playerLevel = GetPlayerLevel()
    local bestStone
    local bestPotion

    for _, item in ipairs(HEALTH_ITEMS) do
        if (item.requiredLevel or 1) <= playerLevel and PlayerHasUsableItem(item.id) then
            if item.kind == HEALTHSTONE then
                if IsBetter(item, bestStone) then bestStone = item end
            elseif item.kind == POTION then
                if IsBetter(item, bestPotion) then bestPotion = item end
            end
        end
    end

    return bestStone, bestPotion
end

local function BuildMacroBody()
    local stone, potion = FindBestHealthstoneAndPotion()
    local sequence = {}

    if stone then table.insert(sequence, "item:" .. tostring(stone.id)) end
    if potion then table.insert(sequence, "item:" .. tostring(potion.id)) end

    local body = {
        "#showtooltip",
        "/stopcasting",
        "/cast [nocombat] " .. GetRecuperateName(),
        "/stopmacro [nocombat]",
    }

    if #sequence > 0 then
        table.insert(body, "/castsequence [combat] reset=combat " .. table.concat(sequence, ", "))
    end

    return table.concat(body, "\n")
end

local function GetMacroIndex()
    if GetMacroIndexByName then
        local index = GetMacroIndexByName(MACRO_NAME)
        if index and index > 0 then return index end
    end

    if GetMacroInfo then
        for i = 1, 120 do
            local name = GetMacroInfo(i)
            if name == MACRO_NAME then return i end
        end
    end

    return nil
end

local function EnsureMacroExists(body)
    local index = GetMacroIndex()
    if index then return index end
    if PlayerInCombat() then return nil end

    local globalMacroCount = 0
    if GetNumMacros then
        globalMacroCount = select(1, GetNumMacros()) or 0
    end

    local globalMacroLimit = _G.MAX_ACCOUNT_MACROS or 120
    if globalMacroCount >= globalMacroLimit then
        if not warnedMacroLimit then
            warnedMacroLimit = true
            ChatWarn("Macro limit reached. Please free a global macro slot.")
        end
        return nil
    end

    if not CreateMacro then return nil end

    CreateMacro(MACRO_NAME, MACRO_ICON, body or "#showtooltip", false)
    return GetMacroIndex()
end

local function WriteMacro(body)
    if PlayerInCombat() then return end

    local index = EnsureMacroExists(body)
    if not index then return end

    if not GetMacroInfo or not EditMacro then return end

    local _, _, currentBody = GetMacroInfo(index)
    if currentBody == body and lastBody == body then return end

    EditMacro(index, MACRO_NAME, MACRO_ICON, body)
    lastBody = body
    warnedMacroLimit = nil
end

function HealthMacro:Update()
    if not IsFeatureOn() then return end
    WriteMacro(BuildMacroBody())
end

function HealthMacro:ScheduleUpdate(delay)
    if updateTimer and updateTimer.Cancel then
        updateTimer:Cancel()
    end

    if C_Timer and C_Timer.NewTimer then
        updateTimer = C_Timer.NewTimer(delay or UPDATE_DELAY, function()
            updateTimer = nil
            HealthMacro:Update()
        end)
    else
        HealthMacro:Update()
    end
end

function HealthMacro:Enable()
    if not eventFrame then
        eventFrame = CreateFrame("Frame")
        eventFrame:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_REGEN_ENABLED" then
                lastBody = nil
                HealthMacro:Update()
            else
                HealthMacro:ScheduleUpdate(UPDATE_DELAY)
            end
        end)
    end

    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

    HealthMacro:ScheduleUpdate(0.05)
end

function HealthMacro:Disable()
    if updateTimer and updateTimer.Cancel then
        updateTimer:Cancel()
    end
    updateTimer = nil

    if eventFrame then
        eventFrame:UnregisterAllEvents()
    end
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Health Macro",
        category = "Instances & LFG",
        displayOrder = 30,
        description = "Stops casting, uses Recuperate out of combat, then healthstone/potion in combat.",
        defaultEnabled = true,
        alwaysOn = true,
        hideFromOptions = true,
        enable = function()
            HealthMacro:Enable()
        end,
        disable = function()
            HealthMacro:Disable()
        end,
    })
end
