BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local DISENCHANT_SPELL_ID = 13262
local WEEKLY_KNOWLEDGE_CAP = 12
local WEEKLY_DISENCHANT_DROP_POINTS = 9
local BRIMMING_MANA_SHARD_ITEM_ID = 267655
local ACTIVE_DE_WINDOW_SECONDS = 25
local activeDisenchant = nil

-- Weekly Enchanting KP source data follows the quest-flag tracking pattern
-- used by Myu's Knowledge Points Tracker, kept narrow to CraftCache's DE gate.
local ENCHANTING_WEEKLY_KNOWLEDGE_SOURCES = {
    -- Midnight Enchanting
    { itemID = 245759, name = "Thalassian Treatise on Enchanting", points = 1, questIDs = { 95129 }, once = true },
    { itemID = 263464, name = "Thalassian Enchanter's Folio", points = 3, questIDs = { 93699, 93698, 93697 }, once = true, weeklyTurnIn = true },
    { itemID = 267654, name = "Swirling Arcane Essence", points = 1, questIDs = { 95048, 95049, 95050, 95051, 95052 }, disenchantLoot = true },
    { itemID = 267655, name = "Brimming Mana Shard", points = 4, questIDs = { 95053 }, disenchantLoot = true },
    { itemID = 259192, name = "Voidstorm Ashes", points = 2, questIDs = { 93532 }, once = true },
    { itemID = 259193, name = "Lost Thalassian Vellum", points = 2, questIDs = { 93533 }, once = true },

    -- The War Within Enchanting
    { itemID = 222550, name = "Algari Treatise on Enchanting", points = 1, questIDs = { 83727 }, once = true },
    { itemID = 227667, name = "Algari Enchanter's Folio", points = 3, questIDs = { 84084, 84085, 84086 }, once = true, weeklyTurnIn = true },
    { itemID = 227659, name = "Fleeting Arcane Manifestation", points = 1, questIDs = { 84290, 84291, 84292, 84293, 84294 }, disenchantLoot = true },
    { itemID = 227661, name = "Gleaming Telluric Crystal", points = 4, questIDs = { 84295 }, disenchantLoot = true },
    { itemID = 225231, name = "Powdered Fulgurance", points = 1, questIDs = { 83258 }, once = true },
    { itemID = 225230, name = "Crystalline Repository", points = 1, questIDs = { 83259 }, once = true },
}

local KNOWLEDGE_LOOT_BY_ITEM_ID = {}
local KNOWLEDGE_LOOT_BY_NAME = {}
local WEEKLY_TURNIN_QUEST_POINTS = {}
local WEEKLY_TURNIN_ITEM_POINTS = {}
local WEEKLY_TURNIN_ITEM_NAMES = {}
for _, source in ipairs(ENCHANTING_WEEKLY_KNOWLEDGE_SOURCES) do
    if source.disenchantLoot == true then
        if source.itemID then KNOWLEDGE_LOOT_BY_ITEM_ID[tonumber(source.itemID)] = tonumber(source.points or 0) or 0 end
        if source.name and source.name ~= "" then KNOWLEDGE_LOOT_BY_NAME[string.lower(source.name)] = tonumber(source.points or 0) or 0 end
    end
    if source.weeklyTurnIn == true then
        local points = tonumber(source.points or 0) or 0
        if source.itemID and points > 0 then WEEKLY_TURNIN_ITEM_POINTS[tonumber(source.itemID)] = points end
        if source.name and source.name ~= "" and points > 0 then WEEKLY_TURNIN_ITEM_NAMES[string.lower(source.name)] = points end
        if type(source.questIDs) == "table" and points > 0 then
            for _, questID in ipairs(source.questIDs) do
                questID = tonumber(questID or 0) or 0
                if questID > 0 then WEEKLY_TURNIN_QUEST_POINTS[questID] = points end
            end
        end
    end
end

local SafeCall = BM_SafeCall

local function CharacterKey()
    local name, realm
    if UnitFullName then name, realm = UnitFullName("player") end
    if not name or name == "" then name = UnitName and UnitName("player") or "Unknown" end
    if not realm or realm == "" then realm = GetRealmName and GetRealmName() or "Realm" end
    return tostring(realm or "Realm") .. "-" .. tostring(name or "Unknown")
end

local function CurrentWeekKey()
    local now = time and time() or 0
    if now <= 0 then return "unknown" end
    local utc = date and date("!*t", now) or nil
    if type(utc) ~= "table" then return tostring(now) end

    -- US Retail weekly reset is Tuesday 15:00 UTC. Use that boundary so
    -- CraftCache does not carry a completed DE week across reset morning.
    local secondsToday = (tonumber(utc.hour or 0) or 0) * 3600 + (tonumber(utc.min or 0) or 0) * 60 + (tonumber(utc.sec or 0) or 0)
    local utcMidnight = now - secondsToday
    local wday = tonumber(utc.wday or 1) or 1 -- Sunday = 1, Tuesday = 3.
    local daysSinceTuesday = (wday - 3) % 7
    local resetStart = utcMidnight - (daysSinceTuesday * 86400) + (15 * 3600)
    if now < resetStart then resetStart = resetStart - (7 * 86400) end
    return date("!%Y-%m-%dT15Z", resetStart)
end

local function GetDisenchantDB()
    local db = CCACHE_DB and CCACHE_DB() or nil
    if type(db) ~= "table" then return nil end
    db.disenchant = db.disenchant or {}
    db.disenchant.weeklyKnowledge = db.disenchant.weeklyKnowledge or {}
    return db.disenchant
end

local function GetCharacterWeeklyRecord()
    local db = GetDisenchantDB()
    if not db then return nil end
    local key = CharacterKey()
    db.weeklyKnowledge[key] = db.weeklyKnowledge[key] or {}
    local record = db.weeklyKnowledge[key]
    local weekKey = CurrentWeekKey()
    if record.weekKey ~= weekKey then
        record.weekKey = weekKey
        record.points = 0
        record.updatedAt = time and time() or 0
    end
    return record
end

local function QuestFlagCompleted(questID)
    questID = tonumber(questID or 0) or 0
    if questID <= 0 then return false end
    if C_QuestLog and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
        local ok, completed = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        return ok and completed == true
    end
    if type(IsQuestFlaggedCompleted) == "function" then
        local ok, completed = pcall(IsQuestFlaggedCompleted, questID)
        return ok and completed == true
    end
    return false
end

local function GetQuestFlagWeeklyKnowledge()
    local total = 0
    for _, source in ipairs(ENCHANTING_WEEKLY_KNOWLEDGE_SOURCES) do
        -- Only the weekly turn-in is counted from quest flags. DE drop flags can
        -- remain completed across weeks, so those are tracked from loot events.
        if source.weeklyTurnIn == true then
            local points = tonumber(source.points or 0) or 0
            local questIDs = type(source.questIDs) == "table" and source.questIDs or nil
            if points > 0 and questIDs then
                for _, questID in ipairs(questIDs) do
                    if QuestFlagCompleted(questID) then
                        total = total + points
                        break
                    end
                end
            end
        end
    end
    return math.min(WEEKLY_KNOWLEDGE_CAP, total), total
end

function CCACHE_GetDisenchantWeeklyKnowledge()
    local record = GetCharacterWeeklyRecord()
    local stored = tonumber(record and record.points or 0) or 0
    local questPoints, rawQuestPoints = GetQuestFlagWeeklyKnowledge()
    local effective = math.min(WEEKLY_KNOWLEDGE_CAP, math.max(stored, tonumber(questPoints or 0) or 0))
    if record and effective > stored then
        record.points = effective
        record.questFlagPoints = questPoints
        record.rawQuestFlagPoints = rawQuestPoints
        record.updatedAt = time and time() or 0
    end
    return effective, WEEKLY_KNOWLEDGE_CAP, record and record.weekKey or CurrentWeekKey(), questPoints, rawQuestPoints
end

function CCACHE_IsDisenchantKnowledgeCapReached()
    local points = CCACHE_GetDisenchantWeeklyKnowledge()
    return (tonumber(points or 0) or 0) >= WEEKLY_KNOWLEDGE_CAP
end

function CCACHE_GetEnchantingKPText()
    local points, cap = CCACHE_GetDisenchantWeeklyKnowledge()
    points = tonumber(points or 0) or 0
    cap = tonumber(cap or WEEKLY_KNOWLEDGE_CAP) or WEEKLY_KNOWLEDGE_CAP
    return "Enchanting KP: " .. tostring(points) .. "/" .. tostring(cap)
end

function CCACHE_GetEnchantingKPWeekText()
    local _, _, weekKey = CCACHE_GetDisenchantWeeklyKnowledge()
    return "Reset week key: " .. tostring(weekKey or CurrentWeekKey())
end

local function SetWeeklyKnowledge(points)
    local record = GetCharacterWeeklyRecord()
    if not record then return end
    record.points = math.max(0, math.min(WEEKLY_KNOWLEDGE_CAP, tonumber(points or 0) or 0))
    record.updatedAt = time and time() or 0
end

local function EnsureWeeklyKnowledgeAtLeast(points)
    points = tonumber(points or 0) or 0
    if points <= 0 then return end
    local current = CCACHE_GetDisenchantWeeklyKnowledge()
    if (tonumber(current or 0) or 0) < points then SetWeeklyKnowledge(points) end
end

local function RecordWeeklyTurnInKnowledge(points)
    EnsureWeeklyKnowledgeAtLeast(points or 3)
end

function CCACHE_RecordWeeklyEnchantingBook(points)
    local before = CCACHE_GetDisenchantWeeklyKnowledge()
    RecordWeeklyTurnInKnowledge(points or 3)
    if CCACHE_Print then
        local current = CCACHE_GetDisenchantWeeklyKnowledge()
        local text = CCACHE_GetEnchantingKPText and CCACHE_GetEnchantingKPText() or ("Enchanting KP: " .. tostring(current or 0) .. "/" .. tostring(WEEKLY_KNOWLEDGE_CAP))
        if (tonumber(current or 0) or 0) > (tonumber(before or 0) or 0) then
            CCACHE_Print("Enchanting weekly book recorded. " .. text .. ".")
        else
            CCACHE_Print("Enchanting weekly book already recorded. " .. text .. ".")
        end
    end
end

local function WeeklyTurnInKnownPoints()
    local questPoints = GetQuestFlagWeeklyKnowledge()
    return tonumber(questPoints or 0) or 0
end

local function RecordDisenchantDropPoolComplete()
    local turnInPoints = WeeklyTurnInKnownPoints()
    local current = CCACHE_GetDisenchantWeeklyKnowledge()
    if turnInPoints <= 0 and (tonumber(current or 0) or 0) >= 3 then
        -- Preserve a manually repaired weekly book value from /csdebook.
        turnInPoints = 3
    end
    EnsureWeeklyKnowledgeAtLeast(math.min(WEEKLY_KNOWLEDGE_CAP, turnInPoints + WEEKLY_DISENCHANT_DROP_POINTS))
end

function CCACHE_RecordDisenchantDropPoolComplete()
    local before = CCACHE_GetDisenchantWeeklyKnowledge()
    RecordDisenchantDropPoolComplete()
    if CCACHE_Print then
        local current = CCACHE_GetDisenchantWeeklyKnowledge()
        local text = CCACHE_GetEnchantingKPText and CCACHE_GetEnchantingKPText() or ("Enchanting KP: " .. tostring(current or 0) .. "/" .. tostring(WEEKLY_KNOWLEDGE_CAP))
        if (tonumber(current or 0) or 0) > (tonumber(before or 0) or 0) then
            CCACHE_Print("Enchanting DE weekly drops recorded complete. " .. text .. ".")
        else
            CCACHE_Print("Enchanting DE weekly drops already recorded complete. " .. text .. ".")
        end
    end
end

function CCACHE_RecordDisenchantKnowledge(amount)
    amount = tonumber(amount or 0) or 0
    if amount <= 0 then return end
    local current = CCACHE_GetDisenchantWeeklyKnowledge()
    local nextValue = math.min(WEEKLY_KNOWLEDGE_CAP, (tonumber(current or 0) or 0) + amount)
    SetWeeklyKnowledge(nextValue)
    if CCACHE_Print then
        CCACHE_Print("Enchanting knowledge from disenchanting: " .. tostring(nextValue) .. "/" .. tostring(WEEKLY_KNOWLEDGE_CAP) .. " this week.")
    end
end

local function DisenchantSpellName()
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local info = SafeCall(C_Spell.GetSpellInfo, DISENCHANT_SPELL_ID)
        if type(info) == "table" and info.name and info.name ~= "" then return info.name end
    end
    local name = SafeCall(GetSpellInfo, DISENCHANT_SPELL_ID)
    if name and name ~= "" then return name end
    return "Disenchant"
end


local DE_MATERIAL_CANDIDATES = {
    Dust = {
        { itemID = 219946, name = "Storm Dust" },
        { itemID = 194123, name = "Chromatic Dust" },
        { itemID = 172230, name = "Soul Dust" },
        { itemID = 152875, name = "Gloom Dust" },
        { itemID = 124440, name = "Arkhana" },
        { itemID = 52555, name = "Hypnotic Dust" },
        { itemID = 34054, name = "Infinite Dust" },
        { itemID = 22445, name = "Arcane Dust" },
        { itemID = 11176, name = "Dream Dust" },
        { itemID = 11137, name = "Vision Dust" },
        { itemID = 11083, name = "Soul Dust" },
        { itemID = 10940, name = "Strange Dust" },
    },
    Essence = {
        { itemID = 16203, name = "Greater Eternal Essence" },
        { itemID = 16202, name = "Lesser Eternal Essence" },
        { itemID = 22446, name = "Greater Planar Essence" },
        { itemID = 22447, name = "Lesser Planar Essence" },
        { itemID = 34055, name = "Greater Cosmic Essence" },
        { itemID = 34056, name = "Lesser Cosmic Essence" },
        { itemID = 52719, name = "Greater Celestial Essence" },
        { itemID = 52718, name = "Lesser Celestial Essence" },
    },
    Shard = {
        { name = "Radiant Shard" },
        { itemID = 219947, name = "Gleaming Shard" },
        { itemID = 194124, name = "Vibrant Shard" },
        { itemID = 172231, name = "Sacred Shard" },
        { itemID = 152876, name = "Umbra Shard" },
        { itemID = 124441, name = "Leylight Shard" },
        { itemID = 52721, name = "Heavenly Shard" },
        { itemID = 34052, name = "Dream Shard" },
        { itemID = 22448, name = "Small Prismatic Shard" },
    },
    Crystal = {
        { itemID = 219948, name = "Refulgent Crystal" },
        { itemID = 200113, name = "Resonant Crystal" },
        { itemID = 172232, name = "Eternal Crystal" },
        { itemID = 152877, name = "Veiled Crystal" },
        { itemID = 124442, name = "Chaos Crystal" },
        { itemID = 52722, name = "Maelstrom Crystal" },
        { itemID = 34057, name = "Abyss Crystal" },
        { itemID = 22449, name = "Large Prismatic Shard" },
    },
}

local DE_MATERIAL_ICONS = {
    Dust = "Interface\\Icons\\INV_Enchant_DustArcane",
    Essence = "Interface\\Icons\\INV_Enchant_EssenceArcaneLarge",
    Shard = "Interface\\Icons\\INV_Enchant_ShardGleamingSmall",
    Crystal = "Interface\\Icons\\INV_Enchant_CrystalArcane",
}

local function GetApproxDisenchantCountRange(countText)
    local minCount, maxCount = 1, 1
    if countText and countText ~= "" then
        local rangeMin, rangeMax = tostring(countText):match("^(%d+)%-(%d+)$")
        if rangeMin and rangeMax then
            minCount = tonumber(rangeMin) or 1
            maxCount = tonumber(rangeMax) or minCount
        else
            minCount = tonumber(countText) or 1
            maxCount = minCount
        end
    end
    return minCount, maxCount
end

local function ApproxDisenchantMaterial(item)
    item = type(item) == "table" and item or {}
    local quality = tonumber(item.quality or -1) or -1
    if quality == 2 then
        local equipLoc = tostring(item.equipLoc or "")
        if equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_WEAPONMAINHAND" or equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" then
            return "Essence", "1-2"
        end
        return "Dust", "1-3"
    elseif quality == 3 then
        return "Shard", nil
    elseif quality == 4 then
        return "Crystal", nil
    end
    return "", nil
end

function CCACHE_GetApproxDisenchantInfo(item)
    local material, countText = ApproxDisenchantMaterial(item)
    if material == "" then return "", nil, nil, nil end
    return material, DE_MATERIAL_ICONS[material], "Approximate disenchant result: " .. tostring(material) .. ".", countText
end

local function ReadMaterialAuctionPrice(material)
    local candidates = DE_MATERIAL_CANDIDATES[material]
    if type(candidates) ~= "table" or type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return nil end
    for _, candidate in ipairs(candidates) do
        local ok, info = pcall(CCACHE_ReadAuctionPriceInfo, candidate.itemID, candidate.name)
        if ok and type(info) == "table" and info.hasPrice == true and tonumber(info.price or 0) and tonumber(info.price or 0) > 0 then
            return tonumber(info.price or 0), candidate.name, candidate.itemID
        end
    end
    return nil
end

function CCACHE_GetExpectedDisenchantValue(item)
    local material, _, _, countText = CCACHE_GetApproxDisenchantInfo(item)
    if not material or material == "" then return nil end
    local price, materialName, materialItemID = ReadMaterialAuctionPrice(material)
    if not price then return nil, material end
    local minCount, maxCount = GetApproxDisenchantCountRange(countText)
    local expectedCount = (minCount + maxCount) / 2
    local expectedValue = math.floor((price * expectedCount) + 0.5)
    return expectedValue, material, materialName, materialItemID, expectedCount, minCount, maxCount, price
end

function CCACHE_GetExpectedDisenchantValueText(item)
    local value = CCACHE_GetExpectedDisenchantValue(item)
    if value and BearMinimum and BearMinimum.FormatMoney then return BearMinimum.FormatMoney(value) end
    return value and tostring(value) or "N/A"
end

local function BuildDisenchantMacro(item)
    if type(item) ~= "table" or not item.bag or not item.slot then return "" end
    return string.format("/cast %s\n/use %d %d", DisenchantSpellName(), tonumber(item.bag) or 0, tonumber(item.slot) or 0)
end

local function SameBagSlot(a, b)
    return type(a) == "table" and type(b) == "table" and a.bag == b.bag and a.slot == b.slot
end

local function ItemStillDisenchantable(item)
    if type(item) ~= "table" or not item.bag or not item.slot then return false end
    if type(CCACHE_IsItemDisenchantable) == "function" then
        local scan = CCACHE_ScanBags and CCACHE_ScanBags() or nil
        if type(scan) == "table" and type(scan.items) == "table" then
            for _, candidate in ipairs(scan.items) do
                if SameBagSlot(candidate, item) then return CCACHE_IsItemDisenchantable(candidate) == true end
            end
        end
    end
    return false
end

local function SortQueue(a, b)
    local ab, bb = tonumber(a.bag or 0) or 0, tonumber(b.bag or 0) or 0
    if ab ~= bb then return ab < bb end
    return (tonumber(a.slot or 0) or 0) < (tonumber(b.slot or 0) or 0)
end

local function AddQueueItem(queue, item)
    if type(item) ~= "table" or not item.bag or not item.slot then return end
    if CCACHE_IsItemDisenchantable and CCACHE_IsItemDisenchantable(item) ~= true then return end
    if CCACHE_GetRecommendedRoute then
        local route = CCACHE_GetRecommendedRoute(item)
        if route ~= "DE" then return end
    end
    queue[#queue + 1] = item
end

function CCACHE_BuildDisenchantQueue(scan)
    local queue = {}
    scan = type(scan) == "table" and scan or (CCACHE_ScanBags and CCACHE_ScanBags() or nil)
    if type(scan) ~= "table" then return queue end

    if type(scan.items) == "table" then
        for _, item in ipairs(scan.items) do AddQueueItem(queue, item) end
    elseif type(scan.groups) == "table" and type(scan.groups.Disenchant) == "table" then
        for _, item in ipairs(scan.groups.Disenchant) do AddQueueItem(queue, item) end
    end

    table.sort(queue, SortQueue)
    return queue
end

function CCACHE_GetDisenchantQueuePreview(scan)
    local queue = CCACHE_BuildDisenchantQueue(scan)
    return { count = #queue, next = queue[1], items = queue }
end

local function ArmDisenchantButton(button, item)
    if not button or not button.SetAttribute then return false end
    local macroText = BuildDisenchantMacro(item)
    if macroText == "" then return false end
    button:SetAttribute("*macrotext1", macroText)
    button.currentMacroText = macroText
    button.currentDisenchantItem = item
    activeDisenchant = {
        item = item,
        startedAt = GetTime and GetTime() or 0,
    }
    return true
end

function CCACHE_PreClickDisenchant(button, mouseButton)
    if button and button.SetAttribute then
        button:SetAttribute("*type1", "macro")
        button:SetAttribute("*macrotext1", "")
        button.currentMacroText = ""
        button.currentDisenchantItem = nil
    end

    if mouseButton and mouseButton ~= "LeftButton" then return end
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        if CCACHE_Print then CCACHE_Print("Cannot disenchant while in combat.") end
        return
    end
    if CCACHE_PlayerHasEnchanting and CCACHE_PlayerHasEnchanting() ~= true then
        if CCACHE_Print then CCACHE_Print("This character does not have Enchanting.") end
        return
    end

    local preview = CCACHE_GetDisenchantQueuePreview()
    local item = preview.next
    while item and not ItemStillDisenchantable(item) do
        table.remove(preview.items, 1)
        item = preview.items[1]
    end

    if not item then
        if CCACHE_Print then CCACHE_Print("No CraftCache DE-routed disenchantable gear is queued.") end
        return
    end

    if ArmDisenchantButton(button, item) and CCACHE_Print then
        CCACHE_Print("Disenchanting " .. tostring(item.link or item.name or "queued item") .. ". Click Disenchant again for the next queued item.")
    end
end

function CCACHE_PostClickDisenchant(button, mouseButton)
    if mouseButton ~= "LeftButton" then return end
    if not (button and button.currentMacroText and button.currentMacroText ~= "") then return end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.6, function()
            if CCACHE_RefreshOpenPanel then CCACHE_RefreshOpenPanel(true) end
        end)
    elseif CCACHE_RefreshOpenPanel then
        CCACHE_RefreshOpenPanel(true)
    end
end

function CCACHE_GetDisenchantKnowledgeStatusText()
    local points, cap, _, questPoints = CCACHE_GetDisenchantWeeklyKnowledge()
    points = tonumber(points or 0) or 0
    cap = tonumber(cap or WEEKLY_KNOWLEDGE_CAP) or WEEKLY_KNOWLEDGE_CAP
    local sourceText = ""
    if tonumber(questPoints or 0) and tonumber(questPoints or 0) > 0 then
        sourceText = " Weekly turn-in detected " .. tostring(math.min(cap, tonumber(questPoints or 0) or 0)) .. "."
    end
    if points >= cap then
        return "Weekly enchanting knowledge tracked: " .. tostring(points) .. "/" .. tostring(cap) .. "." .. sourceText .. " DE now competes with AH/vendor by value.", "gold"
    end
    return "Weekly enchanting knowledge tracked: " .. tostring(points) .. "/" .. tostring(cap) .. "." .. sourceText .. " Disenchantable non-protected gear auto-queues for DE.", "dim"
end

local function ParseLootItem(message)
    if type(message) ~= "string" then return nil, 1, nil end
    local itemString = message:match("item[%-:]([%d:]+)")
    local itemID = itemString and tonumber(itemString:match("^(%d+)")) or nil
    local count = tonumber(message:match("x(%d+)")) or tonumber(message:match("×(%d+)")) or 1
    local name = message:match("|h%[([^%]]+)%]|h") or message:match("%[([^%]]+)%]")
    return itemID, count, name
end

local function TooltipTextForItem(itemID)
    if not itemID then return "" end
    local text = ""
    if C_TooltipInfo and type(C_TooltipInfo.GetItemByID) == "function" then
        local data = SafeCall(C_TooltipInfo.GetItemByID, itemID)
        if type(data) == "table" and type(data.lines) == "table" then
            for _, line in ipairs(data.lines) do
                if line and line.leftText then text = text .. "\n" .. tostring(line.leftText) end
            end
        end
    end
    return text
end

local function KnowledgeAmountFromKnownSource(itemID, name, text)
    itemID = tonumber(itemID or 0) or 0
    if itemID > 0 and KNOWLEDGE_LOOT_BY_ITEM_ID[itemID] then
        return KNOWLEDGE_LOOT_BY_ITEM_ID[itemID]
    end

    local lowerName = type(name) == "string" and string.lower(name) or nil
    if lowerName and KNOWLEDGE_LOOT_BY_NAME[lowerName] then
        return KNOWLEDGE_LOOT_BY_NAME[lowerName]
    end

    local lowerText = type(text) == "string" and string.lower(text) or ""
    for knownName, amount in pairs(KNOWLEDGE_LOOT_BY_NAME) do
        if lowerText:find(knownName, 1, true) then return amount end
    end
    return nil
end

local function ParseKnowledgeAmount(lower)
    return tonumber(lower:match("grants%s+(%d+)%s+.-knowledge"))
        or tonumber(lower:match("knowledge%s+by%s+(%d+)"))
        or tonumber(lower:match("enchanting%s+knowledge%s+by%s+(%d+)"))
        or tonumber(lower:match("(%d+)%s+.-knowledge"))
        or 1
end

local function IsEnchantingKnowledgeLoot(itemID, message, itemName)
    local rawText = tostring(message or "") .. "\n" .. TooltipTextForItem(itemID)
    local knownAmount = KnowledgeAmountFromKnownSource(itemID, itemName, rawText)
    if knownAmount then return true, knownAmount end

    local lower = rawText:lower()
    if not lower:find("knowledge", 1, true) then return false, 0 end
    if not lower:find("enchant", 1, true) then return false, 0 end
    return true, math.max(1, ParseKnowledgeAmount(lower))
end

local function WeeklyTurnInPointsFromLoot(itemID, itemName, message)
    itemID = tonumber(itemID or 0) or 0
    if itemID > 0 and WEEKLY_TURNIN_ITEM_POINTS[itemID] then return WEEKLY_TURNIN_ITEM_POINTS[itemID] end
    local lowerName = type(itemName) == "string" and string.lower(itemName) or nil
    if lowerName and WEEKLY_TURNIN_ITEM_NAMES[lowerName] then return WEEKLY_TURNIN_ITEM_NAMES[lowerName] end
    local lowerMessage = tostring(message or ""):lower()
    for knownName, points in pairs(WEEKLY_TURNIN_ITEM_NAMES) do
        if lowerMessage:find(knownName, 1, true) then return points end
    end
    return nil
end

local function IsBrimmingManaShardLoot(itemID, itemName, message)
    itemID = tonumber(itemID or 0) or 0
    if itemID == BRIMMING_MANA_SHARD_ITEM_ID then return true end
    local lowerName = type(itemName) == "string" and string.lower(itemName) or ""
    if lowerName == "brimming mana shard" then return true end
    return tostring(message or ""):lower():find("brimming mana shard", 1, true) ~= nil
end

local function RecordWeeklyTurnInQuest(questID)
    questID = tonumber(questID or 0) or 0
    local points = WEEKLY_TURNIN_QUEST_POINTS[questID]
    if points then RecordWeeklyTurnInKnowledge(points) end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("CHAT_MSG_LOOT")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("QUEST_LOG_UPDATE")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:SetScript("OnEvent", function(_, event, message)
    if event == "PLAYER_ENTERING_WORLD" or event == "SKILL_LINES_CHANGED" or event == "QUEST_LOG_UPDATE" then
        CCACHE_GetDisenchantWeeklyKnowledge()
        return
    end
    if event == "QUEST_TURNED_IN" then
        RecordWeeklyTurnInQuest(message)
        return
    end
    if event ~= "CHAT_MSG_LOOT" then return end

    local itemID, count, itemName = ParseLootItem(message)
    local bookPoints = WeeklyTurnInPointsFromLoot(itemID, itemName, message)
    if bookPoints then
        RecordWeeklyTurnInKnowledge(bookPoints)
        return
    end

    if not activeDisenchant then return end
    local now = GetTime and GetTime() or 0
    if now > 0 and (now - (tonumber(activeDisenchant.startedAt or 0) or 0)) > ACTIVE_DE_WINDOW_SECONDS then
        activeDisenchant = nil
        return
    end
    local isKnowledge, amount = IsEnchantingKnowledgeLoot(itemID, message, itemName)
    if isKnowledge then
        if IsBrimmingManaShardLoot(itemID, itemName, message) then
            -- Brimming Mana Shard is the final weekly DE KP drop. If earlier
            -- 1-point drops were missed, this safely repairs the DE-drop portion.
            RecordDisenchantDropPoolComplete()
        else
            -- DE-source KP must be tracked from the loot event. Quest flags for these
            -- drops can persist across resets, so do not rely on hidden quest flags here.
            CCACHE_RecordDisenchantKnowledge((tonumber(amount or 1) or 1) * math.max(1, tonumber(count or 1) or 1))
        end
    end
end)

-- [removed slash] SLASH_BEARMINIMUMDEBOOK1 = "/csdebook"
-- [removed slash] SLASH_BEARMINIMUMDEBOOK2 = "/csweeklybook"
SlashCmdList.BEARMINIMUMDEBOOK = function()
    if CCACHE_RecordWeeklyEnchantingBook then CCACHE_RecordWeeklyEnchantingBook(3) end
end

-- [removed slash] SLASH_BEARMINIMUMDECOMPLETE1 = "/csdecomplete"
-- [removed slash] SLASH_BEARMINIMUMDECOMPLETE2 = "/csdekpcomplete"
SlashCmdList.BEARMINIMUMDECOMPLETE = function()
    if CCACHE_RecordDisenchantDropPoolComplete then CCACHE_RecordDisenchantDropPoolComplete() end
end

-- [removed slash] SLASH_BEARMINIMUMDEKPSTATUS1 = "/csdekp"
-- [removed slash] SLASH_BEARMINIMUMDEKPSTATUS2 = "/csenchantkp"
SlashCmdList.BEARMINIMUMDEKPSTATUS = function()
    if not CCACHE_Print or type(CCACHE_GetEnchantingKPText) ~= "function" then return end
    local text = CCACHE_GetEnchantingKPText()
    if type(CCACHE_GetEnchantingKPWeekText) == "function" then
        text = text .. ". " .. CCACHE_GetEnchantingKPWeekText()
    end
    CCACHE_Print(text .. ".")
end

