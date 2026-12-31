BearMinimum.CraftDatabase = BearMinimum.CraftDatabase or {}

local runtimeIndexes = {
    recipeIndex = {},
    itemIndex = {},
    itemNameIndex = {},
}

local function DeepCopyValue(src)
    if type(src) ~= "table" then return src end
    local copy = {}
    for k, v in pairs(src) do
        if type(v) == "table" then
            copy[k] = DeepCopyValue(v)
        else
            copy[k] = v
        end
    end
    return copy
end

local CSCD = BearMinimum.CraftDatabase

local DB_VERSION = 10
local UNKNOWN = "Unknown"
local Trim = BearMinimum.Trim
local CountTable = BearMinimum.CountTable

local PROFESSION_RECIPE_PREFIXES = {
    ["alchemy"] = true,
    ["blacksmithing"] = true,
    ["enchanting"] = true,
    ["engineering"] = true,
    ["herbalism"] = true,
    ["inscription"] = true,
    ["jewelcrafting"] = true,
    ["leatherworking"] = true,
    ["mining"] = true,
    ["skinning"] = true,
    ["tailoring"] = true,
    ["midnight alchemy"] = true,
    ["midnight blacksmithing"] = true,
    ["midnight enchanting"] = true,
    ["midnight engineering"] = true,
    ["midnight herbalism"] = true,
    ["midnight inscription"] = true,
    ["midnight jewelcrafting"] = true,
    ["midnight leatherworking"] = true,
    ["midnight mining"] = true,
    ["midnight skinning"] = true,
    ["midnight tailoring"] = true,
    ["khaz algar alchemy"] = true,
    ["khaz algar blacksmithing"] = true,
    ["khaz algar enchanting"] = true,
    ["khaz algar engineering"] = true,
    ["khaz algar herbalism"] = true,
    ["khaz algar inscription"] = true,
    ["khaz algar jewelcrafting"] = true,
    ["khaz algar leatherworking"] = true,
    ["khaz algar mining"] = true,
    ["khaz algar skinning"] = true,
    ["khaz algar tailoring"] = true,
}

local function NormalizeKey(text)
    text = Trim(text):lower()
    text = text:gsub("|c%x%x%x%x%x%x%x%x|H.-|h%[([^%]]+)%]|h|r", "%1")
    text = text:gsub("|H.-|h%[([^%]]+)%]|h", "%1")
    text = text:gsub("^%[", ""):gsub("%]$", "")
    text = text:gsub("%s+%[%d+%]$", "")

    local prefix, rest = text:match("^%s*([^:]+):%s*(.+)$")
    if prefix and rest and PROFESSION_RECIPE_PREFIXES[Trim(prefix)] then
        text = rest
    end

    text = text:gsub("[%c]", " ")
    text = text:gsub("[%.,;!%?]+", " ")
    text = text:gsub("%s+", " ")
    text = Trim(text)

    -- Players often link or type profession recipes with small article differences,
    -- e.g. "Flask of Magisters" vs "Flask of the Magisters".
    text = (" " .. text .. " "):gsub("%s+the%s+", " ")
    return Trim(text:gsub("%s+", " "))
end

local function IsUnknownProfessionName(name)
    local normalized = NormalizeKey(name)
    return normalized == "" or normalized == NormalizeKey(UNKNOWN) or normalized == "name:unknown"
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then
        return false
    end

    return pcall(fn, ...)
end

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = {}
            end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local defaults = {
    version = DB_VERSION,
    characters = {},
    scanner = {
        briskReply = {},
    },
}

local Now = BM_Now


function CSCD_EnsureProfessionScanStatusFrame()
    if not CreateFrame then
        return nil
    end

    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local form = page and page.SchematicForm
    local parent = form or page or ProfessionsFrame or UIParent

    if not parent then
        return nil
    end

    if not CSCD.professionScanStatusFrame then
        local frame = CreateFrame("Frame", "BearMinimumProfessionScanStatusFrame", parent)
        frame:SetSize(210, 18)
        frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        frame.text:SetAllPoints(frame)
        frame.text:SetJustifyH("RIGHT")
        frame.text:SetTextColor(1, 0.82, 0)
        frame:Hide()
        CSCD.professionScanStatusFrame = frame
    end

    local frame = CSCD.professionScanStatusFrame
    if frame:GetParent() ~= parent then
        frame:SetParent(parent)
    end

    frame:ClearAllPoints()

    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local form = page and page.SchematicForm
    local createButton = (form and (form.CreateButton or form.CraftButton or form.CreateAllButton)) or (page and (page.CreateButton or page.CraftButton or page.CreateAllButton))
    local createAllButton = (form and form.CreateAllButton) or (page and page.CreateAllButton)

    if createAllButton and createAllButton.GetObjectType then
        frame:SetPoint("RIGHT", createAllButton, "LEFT", -10, 0)
    elseif createButton and createButton.GetObjectType then
        frame:SetPoint("RIGHT", createButton, "LEFT", -10, 0)
    else
        frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -170, 16)
    end

    if parent.GetFrameLevel and frame.SetFrameLevel then
        frame:SetFrameLevel((parent:GetFrameLevel() or 1) + 50)
    end

    return frame
end

function CSCD_SetProfessionScanProgress(done, total, stateText)
    local frame = CSCD_EnsureProfessionScanStatusFrame and CSCD_EnsureProfessionScanStatusFrame() or nil
    if not frame or not frame.text then
        return
    end

    done = tonumber(done) or 0
    total = tonumber(total) or 0

    local percent = 0
    if total > 0 then
        percent = math.floor((done / total) * 100 + 0.5)
    end

    if percent < 0 then percent = 0 end
    if percent > 100 then percent = 100 end

    stateText = Trim(stateText)
    if stateText == "" then
        stateText = "scanning"
    end

    if percent >= 100 then
        frame.text:SetText("BearMinimum scan: 100% complete (" .. tostring(total) .. ")")
        CSCD.professionScanStatusHideToken = (CSCD.professionScanStatusHideToken or 0) + 1
        local hideToken = CSCD.professionScanStatusHideToken
        if C_Timer and C_Timer.After then
            C_Timer.After(4, function()
                if CSCD.professionScanStatusHideToken == hideToken and CSCD.professionScanStatusFrame then
                    CSCD.professionScanStatusFrame:Hide()
                end
            end)
        end
    else
        frame.text:SetText("BearMinimum scan: " .. tostring(percent) .. "%")
    end

    frame:Show()
end

local function GetPlayerIdentity()
    local name = UnitName and UnitName("player") or UNKNOWN
    local realm = GetRealmName and GetRealmName() or UNKNOWN

    name = Trim(name)
    realm = Trim(realm)

    if name == "" then name = UNKNOWN end
    if realm == "" then realm = UNKNOWN end

    return name, realm, realm .. " - " .. name
end

local function GetDB()
    if type(BearMinimumCraftDB) ~= "table" then
        BearMinimumCraftDB = {}
    end

    if BearMinimumCraftDB.migratedFromLegacyDB ~= true then
        local legacy = type(BearMinimumDB) == "table"
            and type(BearMinimumDB.craft) == "table"
            and BearMinimumDB.craft.CraftDatabase
        if type(legacy) == "table" then
            if type(legacy.characters) == "table"
                and (type(BearMinimumCraftDB.characters) ~= "table" or next(BearMinimumCraftDB.characters) == nil) then
                BearMinimumCraftDB.characters = DeepCopyValue(legacy.characters)
            end
            if type(legacy.scanner) == "table" and type(BearMinimumCraftDB.scanner) ~= "table" then
                BearMinimumCraftDB.scanner = DeepCopyValue(legacy.scanner)
            end
            if BearMinimumCraftDB.version == nil and legacy.version ~= nil then
                BearMinimumCraftDB.version = legacy.version
            end
        end
        BearMinimumCraftDB.migratedFromLegacyDB = true
    end

    CopyDefaults(defaults, BearMinimumCraftDB)
    BearMinimumCraftDB.version = DB_VERSION

    -- Once migration is verified populated, prune the legacy BearMinimumDB copy so BearMinimum.lua shrinks under 10 MB.
    if BearMinimumCraftDB.migratedFromLegacyDB == true
        and type(BearMinimumCraftDB.characters) == "table"
        and next(BearMinimumCraftDB.characters) ~= nil
        and type(BearMinimumDB) == "table"
        and type(BearMinimumDB.craft) == "table"
        and BearMinimumDB.craft.CraftDatabase ~= nil then
        BearMinimumDB.craft.CraftDatabase = nil
    end

    -- Derived lookup indexes live strictly in runtimeIndexes (never persisted to disk).
    BearMinimumCraftDB.recipeIndex = nil
    BearMinimumCraftDB.itemIndex = nil
    BearMinimumCraftDB.itemNameIndex = nil

    return BearMinimumCraftDB
end

local function GetPlayerFaction()
    if type(UnitFactionGroup) ~= "function" then
        return nil, nil
    end

    local englishFaction, localizedFaction = UnitFactionGroup("player")
    englishFaction = Trim(englishFaction)
    localizedFaction = Trim(localizedFaction)

    if englishFaction == "" then
        englishFaction = nil
    end

    if localizedFaction == "" then
        localizedFaction = englishFaction
    end

    return englishFaction, localizedFaction
end

local function MigrateCharacterKeyByGUID(db, guid, newKey, newName, newRealm)
    if type(db) ~= "table" or type(guid) ~= "string" or guid == "" or type(db.characters) ~= "table" then
        return
    end
    local staleKeys = {}
    for oldKey, oldRec in pairs(db.characters) do
        if oldKey ~= newKey and type(oldRec) == "table" and oldRec.guid == guid then
            staleKeys[#staleKeys + 1] = oldKey
        end
    end
    if #staleKeys == 0 then return end
    db.characters[newKey] = db.characters[newKey] or {}
    local dest = db.characters[newKey]
    dest.professions = dest.professions or {}
    for _, oldKey in ipairs(staleKeys) do
        local oldRec = db.characters[oldKey]
        if type(oldRec) == "table" and type(oldRec.professions) == "table" then
            for profKey, profData in pairs(oldRec.professions) do
                if dest.professions[profKey] == nil then
                    dest.professions[profKey] = profData
                end
            end
        end
        if type(runtimeIndexes.recipeIndex) == "table" then
            for _, entry in pairs(runtimeIndexes.recipeIndex) do
                if type(entry) == "table" and type(entry.characters) == "table" and entry.characters[oldKey] ~= nil then
                    local rec = entry.characters[oldKey]
                    if type(rec) == "table" then
                        rec.characterKey = newKey
                        rec.characterName = newName
                        rec.realm = newRealm
                    end
                    if entry.characters[newKey] == nil then entry.characters[newKey] = rec end
                    entry.characters[oldKey] = nil
                end
            end
        end
        if type(runtimeIndexes.itemIndex) == "table" then
            for _, entry in pairs(runtimeIndexes.itemIndex) do
                if type(entry) == "table" and type(entry.characters) == "table" and entry.characters[oldKey] ~= nil then
                    local charRecipes = entry.characters[oldKey]
                    if type(charRecipes) == "table" then
                        for _, rec in pairs(charRecipes) do
                            if type(rec) == "table" then
                                rec.characterKey = newKey
                                rec.characterName = newName
                                rec.realm = newRealm
                            end
                        end
                    end
                    if entry.characters[newKey] == nil then entry.characters[newKey] = charRecipes end
                    entry.characters[oldKey] = nil
                end
            end
        end
        db.characters[oldKey] = nil
    end
end

local function GetCurrentCharacterRecord()
    local db = GetDB()
    local name, realm, key = GetPlayerIdentity()
    local guid
    if type(UnitGUID) == "function" then
        local ok, value = pcall(UnitGUID, "player")
        if ok and not (issecretvalue and issecretvalue(value)) and type(value) == "string" and value ~= "" then
            guid = value
        end
    end
    if guid then
        MigrateCharacterKeyByGUID(db, guid, key, name, realm)
    end
    db.characters[key] = db.characters[key] or {}

    local character = db.characters[key]
    character.name = name
    character.realm = realm
    character.key = key
    if guid then character.guid = guid end

    local faction, factionName = GetPlayerFaction()
    character.faction = faction
    character.factionName = factionName
    character.lastSeen = Now()
    character.professions = character.professions or {}

    return character, key
end

local function MakeProfessionKey(name, skillLineID, professionID)
    if skillLineID then
        return "skillLine:" .. tostring(skillLineID)
    end

    if professionID then
        return "profession:" .. tostring(professionID)
    end

    local normalized = NormalizeKey(name)
    if normalized ~= "" then
        return "name:" .. normalized
    end

    return "name:unknown"
end

local function GetProfessionRecord(character, professionData)
    professionData = professionData or {}
    local professionName = Trim(professionData.name)
    if professionName == "" then
        professionName = UNKNOWN
    end

    local professionKey = MakeProfessionKey(professionName, professionData.skillLineID, professionData.professionID)
    character.professions = character.professions or {}
    character.professions[professionKey] = character.professions[professionKey] or {}

    local profession = character.professions[professionKey]
    profession.key = professionKey
    profession.name = professionName
    profession.normalizedName = NormalizeKey(professionName)
    profession.skillLineID = professionData.skillLineID
    profession.professionID = professionData.professionID
    profession.icon = professionData.icon
    profession.skillLevel = professionData.skillLevel
    profession.maxSkillLevel = professionData.maxSkillLevel
    profession.numAbilities = professionData.numAbilities
    profession.lastUpdated = Now()
    profession.recipes = profession.recipes or {}
    profession.recipeCount = profession.recipeCount or 0

    return profession, professionKey
end

local function ExtractItemIDFromLink(link)
    if type(link) ~= "string" then
        return nil
    end

    local itemID = link:match("|Hitem:(%d+):") or link:match("item:(%d+)")
    return itemID and tonumber(itemID) or nil
end

local function ExtractNameFromLink(link)
    if type(link) ~= "string" then
        return nil
    end

    local name = link:match("%[([^%]]+)%]")
    return name and Trim(name) or nil
end

local function FirstBoolean(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "boolean" then
            return value
        end
    end

    return nil
end

local function FirstNumber(...)
    for i = 1, select("#", ...) do
        local rawValue = select(i, ...)
        local value = tonumber(rawValue)
        if value then
            return value
        end
    end

    return nil
end

local function GetTableNumber(tbl, ...)
    if type(tbl) ~= "table" then
        return nil
    end

    for i = 1, select("#", ...) do
        local key = select(i, ...)
        local value = tonumber(tbl[key])
        if value then
            return value
        end
    end

    return nil
end

local function GetTableString(tbl, ...)
    if type(tbl) ~= "table" then
        return nil
    end

    for i = 1, select("#", ...) do
        local key = select(i, ...)
        local value = tbl[key]
        if type(value) == "string" and Trim(value) ~= "" then
            return value
        end
    end

    return nil
end

local function ReadNestedItemInfo(tbl)
    if type(tbl) ~= "table" then
        return nil, nil, nil
    end

    local link = GetTableString(tbl, "hyperlink", "itemLink", "link")
    local itemID = GetTableNumber(tbl, "itemID", "itemId", "outputItemID", "outputItemId") or ExtractItemIDFromLink(link)
    local itemName = GetTableString(tbl, "itemName", "name") or ExtractNameFromLink(link)

    return itemID, itemName, link
end

local function IsGenericItemLabel(text)
    text = Trim(text)
    if text == "" then
        return false
    end

    return text:match("^Item%s+%d+$") ~= nil or text:match("^%d+$") ~= nil
end

local function GetRecipeItemName(recipe)
    if type(recipe) ~= "table" then
        return nil
    end

    local itemName = Trim(recipe.itemName)
    if itemName ~= "" then
        return itemName
    end

    itemName = ExtractNameFromLink(recipe.itemLink)
    if itemName and itemName ~= "" then
        return itemName
    end

    return nil
end

local function RebuildItemNameIndex(db)
    runtimeIndexes.itemNameIndex = {}

    if type(runtimeIndexes.itemIndex) ~= "table" then
        return
    end

    for itemKey, itemEntry in pairs(runtimeIndexes.itemIndex) do
        local itemName = Trim(itemEntry and itemEntry.itemName)
        if itemName == "" then
            itemName = ExtractNameFromLink(itemEntry and itemEntry.itemLink) or ""
        end

        local normalized = NormalizeKey(itemName)
        if normalized ~= "" then
            runtimeIndexes.itemNameIndex[normalized] = runtimeIndexes.itemNameIndex[normalized] or {
                itemName = itemName,
                itemIDs = {},
            }

            local entry = runtimeIndexes.itemNameIndex[normalized]
            entry.itemName = itemName
            entry.itemIDs[itemKey] = true
        end
    end
end

local function ReadSchematicItemInfo(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        return nil, nil, nil
    end

    local ok, schematic = SafeCall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not ok then
        ok, schematic = SafeCall(C_TradeSkillUI.GetRecipeSchematic, recipeID)
    end

    if not ok or type(schematic) ~= "table" then
        return nil, nil, nil
    end

    local itemID, itemName, itemLink = ReadNestedItemInfo(schematic)
    if itemID or itemName or itemLink then
        return itemID, itemName, itemLink
    end

    itemID, itemName, itemLink = ReadNestedItemInfo(schematic.outputItemInfo)
    if itemID or itemName or itemLink then
        return itemID, itemName, itemLink
    end

    itemID, itemName, itemLink = ReadNestedItemInfo(schematic.outputItem)
    if itemID or itemName or itemLink then
        return itemID, itemName, itemLink
    end

    return nil, nil, nil
end

local function ReadRecipeOutputData(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeOutputItemData) ~= "function" then
        return nil, nil, nil
    end

    local ok, data = SafeCall(C_TradeSkillUI.GetRecipeOutputItemData, recipeID)
    if not ok or type(data) ~= "table" then
        return nil, nil, nil
    end

    return ReadNestedItemInfo(data)
end

local function ReadRecipeItemLink(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeItemLink) ~= "function" then
        return nil, nil, nil
    end

    local ok, link = SafeCall(C_TradeSkillUI.GetRecipeItemLink, recipeID)
    if not ok or type(link) ~= "string" or link == "" then
        return nil, nil, nil
    end

    return ExtractItemIDFromLink(link), ExtractNameFromLink(link), link
end

local function ReadRecipeLink(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeLink) ~= "function" then
        return nil
    end

    local ok, link = SafeCall(C_TradeSkillUI.GetRecipeLink, recipeID)
    if ok and type(link) == "string" and link ~= "" then
        return link
    end

    return nil
end

local function GetRecipeInfo(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then
        return nil
    end

    local ok, info = SafeCall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    if ok and type(info) == "table" then
        return info
    end

    return nil
end

local GOLD_STAR_ITEM_ID = 246450
local REAGENT_TYPE_REQUIRED = Enum and Enum.CraftingReagentType and (Enum.CraftingReagentType.Basic or Enum.CraftingReagentType.Required) or 1

local function CopyScalarTable(tbl)
    if type(tbl) ~= "table" then
        return nil
    end

    local copy = {}
    for key, value in pairs(tbl) do
        if type(value) ~= "table" then
            copy[key] = value
        end
    end
    return copy
end

local function ReadOperationSkill(operationInfo)
    if type(operationInfo) ~= "table" then
        return nil
    end

    local baseSkill = tonumber(operationInfo.baseSkill)
    local bonusSkill = tonumber(operationInfo.bonusSkill)
    if baseSkill or bonusSkill then
        return (baseSkill or 0) + (bonusSkill or 0)
    end

    return FirstNumber(operationInfo.skill, operationInfo.craftingSkill, operationInfo.currentSkill)
end

local function ReadOperationDifficulty(operationInfo)
    if type(operationInfo) ~= "table" then
        return nil
    end

    return FirstNumber(operationInfo.recipeDifficulty, operationInfo.difficulty, operationInfo.baseDifficulty)
end

local function GetQualityThresholds(maxQuality, recipeDifficulty)
    maxQuality = tonumber(maxQuality) or 1
    recipeDifficulty = tonumber(recipeDifficulty) or 0

    if maxQuality <= 1 or recipeDifficulty <= 0 then
        return {}
    end

    if maxQuality == 2 then
        return { recipeDifficulty }
    end

    if maxQuality == 3 then
        return { recipeDifficulty * 0.5, recipeDifficulty }
    end

    if maxQuality == 5 then
        return {
            recipeDifficulty * 0.2,
            recipeDifficulty * 0.5,
            recipeDifficulty * 0.8,
            recipeDifficulty,
        }
    end

    local thresholds = {}
    for quality = 2, maxQuality do
        thresholds[#thresholds + 1] = recipeDifficulty * ((quality - 1) / (maxQuality - 1))
    end
    return thresholds
end

local function GetExpectedQualityForSkill(skill, maxQuality, recipeDifficulty)
    skill = tonumber(skill) or 0
    maxQuality = tonumber(maxQuality) or 1
    recipeDifficulty = tonumber(recipeDifficulty) or 0

    if maxQuality <= 1 or recipeDifficulty <= 0 then
        return 1
    end

    local expectedQuality = 1
    for _, threshold in ipairs(GetQualityThresholds(maxQuality, recipeDifficulty)) do
        if skill >= threshold then
            expectedQuality = expectedQuality + 1
        end
    end

    return math.min(maxQuality, expectedQuality)
end

local function ReadLiveConcentrationForSkillLine(skillLineID)
    skillLineID = tonumber(skillLineID)
    if not skillLineID or not C_TradeSkillUI or type(C_TradeSkillUI.GetConcentrationCurrencyID) ~= "function" then
        return nil
    end

    local ok, currencyID = SafeCall(C_TradeSkillUI.GetConcentrationCurrencyID, skillLineID)
    currencyID = ok and tonumber(currencyID) or nil
    if not currencyID or not C_CurrencyInfo or type(C_CurrencyInfo.GetCurrencyInfo) ~= "function" then
        return nil
    end

    local infoOK, info = SafeCall(C_CurrencyInfo.GetCurrencyInfo, currencyID)
    if not infoOK or type(info) ~= "table" then
        return nil
    end

    local amount = FirstNumber(info.quantity, info.amount, info.currentAmount)
    if amount == nil then
        return nil
    end

    local maxQuantity = FirstNumber(info.maxQuantity, info.maxAmount, info.totalMax, 1000)
    local rechargeMS = FirstNumber(info.rechargingCycleDurationMS, info.rechargeTimePerPointMS, info.rechargingDurationMS, 0)

    return {
        currencyID = currencyID,
        skillLineID = skillLineID,
        amount = amount,
        maxQuantity = maxQuantity,
        rechargeTimePerPointMS = rechargeMS,
        rechargingDurationMS = rechargeMS,
        lastUpdated = GetServerTime and GetServerTime() or Now(),
    }
end

local function ReadProfessionInfoByRecipeID(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetProfessionInfoByRecipeID) ~= "function" then
        return nil
    end

    local ok, info = SafeCall(C_TradeSkillUI.GetProfessionInfoByRecipeID, recipeID)
    if ok and type(info) == "table" then
        return info
    end

    return nil
end

local function GetConcentrationSkillLineIDForRecipe(recipeID, fallbackSkillLineID)
    local info = ReadProfessionInfoByRecipeID(recipeID)
    -- Prefer the recipe-specific profession ID for concentration.  The active
    -- profession context can expose a base/parent skill line, which causes
    -- GetConcentrationCurrencyID to fail or read the wrong snapshot.
    return FirstNumber(
        info and info.professionID,
        info and info.professionId,
        info and info.skillLineID,
        info and info.skillLineId,
        fallbackSkillLineID
    )
end

local function ReadLiveConcentrationForRecipe(recipeID, fallbackSkillLineID)
    local skillLineID = GetConcentrationSkillLineIDForRecipe(recipeID, fallbackSkillLineID)
    local concentration = ReadLiveConcentrationForSkillLine(skillLineID)
    if concentration and skillLineID then
        concentration.skillLineID = skillLineID
    end
    return concentration, skillLineID
end

local function GetRecoveredConcentrationAmount(snapshot)
    if type(snapshot) ~= "table" then
        return nil
    end

    local amount = FirstNumber(snapshot.amount, snapshot.quantity, snapshot.currentAmount)
    if amount == nil then
        return nil
    end

    local maxQuantity = FirstNumber(snapshot.maxQuantity, snapshot.maxAmount, snapshot.totalMax, 1000)
    local rechargeMS = FirstNumber(snapshot.rechargeTimePerPointMS, snapshot.rechargeTimePerPoint, snapshot.rechargingDurationMS, 0)
    local lastUpdated = tonumber(snapshot.lastUpdated) or 0
    local now = GetServerTime and GetServerTime() or Now()
    if rechargeMS > 0 and lastUpdated > 0 and now > lastUpdated then
        amount = amount + ((now - lastUpdated) / (rechargeMS / 1000))
    end

    return math.min(maxQuantity, amount)
end

local function BuildMaxQualityRequiredReagents(schematic, maxQuality)
    local reagents = {}
    if type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then
        return reagents
    end

    for _, slot in pairs(schematic.reagentSlotSchematics) do
        if type(slot) == "table" and slot.reagentType == REAGENT_TYPE_REQUIRED and type(slot.reagents) == "table" and #slot.reagents > 1 then
            local bestReagent
            for i = #slot.reagents, 1, -1 do
                local candidate = slot.reagents[i]
                if type(candidate) == "table" and (candidate.itemID or candidate.currencyID) then
                    bestReagent = candidate
                    break
                end
            end

            if bestReagent then
                reagents[#reagents + 1] = {
                    reagent = {
                        itemID = bestReagent.itemID,
                        currencyID = bestReagent.currencyID,
                    },
                    quantity = tonumber(slot.quantityRequired) or 0,
                    dataSlotIndex = slot.dataSlotIndex,
                }
            end
        end
    end

    return reagents
end

local function FindGoldStarReagentInfo(recipeID, profession, schematic)
    if type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then
        return nil, false, "no schematic"
    end

    for _, slot in pairs(schematic.reagentSlotSchematics) do
        if type(slot) == "table" and type(slot.reagents) == "table" then
            for _, reagent in ipairs(slot.reagents) do
                if type(reagent) == "table" and tonumber(reagent.itemID) == GOLD_STAR_ITEM_ID then
                    local locked = false
                    local lockKnown = false
                    if slot.slotInfo and slot.slotInfo.mcrSlotID and C_TradeSkillUI and type(C_TradeSkillUI.GetReagentSlotStatus) == "function" then
                        local ok, isLocked = SafeCall(C_TradeSkillUI.GetReagentSlotStatus, slot.slotInfo.mcrSlotID, recipeID, profession and profession.skillLineID)
                        if ok and type(isLocked) == "boolean" then
                            locked = isLocked
                            lockKnown = true
                        end
                    end

                    if locked then
                        return nil, false, "Gold Star slot locked"
                    end

                    if not lockKnown and slot.slotInfo and slot.slotInfo.mcrSlotID then
                        return nil, false, "Gold Star lock state unknown"
                    end

                    return {
                        reagent = {
                            itemID = GOLD_STAR_ITEM_ID,
                            currencyID = nil,
                        },
                        quantity = tonumber(slot.quantityRequired) or 1,
                        dataSlotIndex = slot.dataSlotIndex,
                    }, true, "Gold Star usable"
                end
            end
        end
    end

    return nil, false, "no Gold Star slot"
end

local function CopyReagentList(reagents)
    local copy = {}
    for _, reagentInfo in ipairs(reagents or {}) do
        copy[#copy + 1] = {
            reagent = {
                itemID = reagentInfo.reagent and reagentInfo.reagent.itemID or nil,
                currencyID = reagentInfo.reagent and reagentInfo.reagent.currencyID or nil,
            },
            quantity = reagentInfo.quantity,
            dataSlotIndex = reagentInfo.dataSlotIndex,
        }
    end
    return copy
end

local function GetCraftingOperation(recipeID, reagents, concentrating)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetCraftingOperationInfo) ~= "function" then
        return nil
    end

    local ok, operationInfo = SafeCall(C_TradeSkillUI.GetCraftingOperationInfo, recipeID, reagents or {}, nil, concentrating == true)
    if ok and type(operationInfo) == "table" then
        return operationInfo
    end

    ok, operationInfo = SafeCall(C_TradeSkillUI.GetCraftingOperationInfo, recipeID, reagents or {}, concentrating == true)
    if ok and type(operationInfo) == "table" then
        return operationInfo
    end

    return nil
end

local function ReadConcentrationCost(operationInfo)
    if type(operationInfo) ~= "table" then
        return nil
    end

    return FirstNumber(operationInfo.concentrationCost, operationInfo.concentrateCost)
end

local function BuildMaxRankPlan(recipeID, profession, recipeInfo, schematic)
    local plan = {
        verified = false,
        maxRankCraftable = false,
        method = "unknown",
        reason = "max-rank not checked",
        usesMaxQualityMats = false,
        needsGoldStar = false,
        needsConcentration = false,
        goldStarUsable = false,
        goldStarReason = "not checked",
        concentrationAvailableAtScan = nil,
    }

    recipeInfo = recipeInfo or {}
    local supportsQualities = FirstBoolean(recipeInfo.supportsQualities, recipeInfo.hasQualityLevels)
    local maxQuality = FirstNumber(recipeInfo.maxQuality, recipeInfo.maxQualityLevel, recipeInfo.quality)
    plan.maxQuality = maxQuality

    if supportsQualities == false or (tonumber(maxQuality) or 1) <= 1 then
        plan.verified = true
        plan.maxRankCraftable = true
        plan.method = "no_quality"
        plan.reason = "recipe has no quality tiers"
        return plan
    end

    if not maxQuality then
        plan.reason = "max quality unknown"
        return plan
    end

    local maxReagents = BuildMaxQualityRequiredReagents(schematic, maxQuality)
    plan.usesMaxQualityMats = #maxReagents > 0
    local maxOperation = GetCraftingOperation(recipeID, maxReagents, false)
    if not maxOperation then
        plan.reason = "operation info unavailable for max mats"
        return plan
    end

    local maxSkill = ReadOperationSkill(maxOperation)
    local difficulty = ReadOperationDifficulty(maxOperation)
    plan.requiredSkill = difficulty
    plan.skillWithMaxMats = maxSkill
    plan.expectedQualityWithMaxMats = GetExpectedQualityForSkill(maxSkill, maxQuality, difficulty)

    if not maxSkill or not difficulty or difficulty <= 0 then
        plan.reason = "skill or recipe difficulty unavailable"
        return plan
    end

    plan.verified = true
    if plan.expectedQualityWithMaxMats >= maxQuality then
        plan.maxRankCraftable = true
        plan.method = "max_mats"
        plan.reason = "max rank with max-quality mats"
        return plan
    end

    local goldInfo, goldUsable, goldReason = FindGoldStarReagentInfo(recipeID, profession, schematic)
    plan.goldStarUsable = goldUsable == true
    plan.goldStarReason = goldReason

    local concentrationCandidateSkill = maxSkill
    local concentrationCandidateOperation = maxOperation
    local concentrationCandidateUsesGold = false
    local concentrationCandidateExpectedQuality = plan.expectedQualityWithMaxMats

    if goldInfo and goldUsable then
        local goldReagents = CopyReagentList(maxReagents)
        goldReagents[#goldReagents + 1] = goldInfo
        local goldOperation = GetCraftingOperation(recipeID, goldReagents, false)
        local goldSkill = ReadOperationSkill(goldOperation)
        local goldDifficulty = ReadOperationDifficulty(goldOperation) or difficulty
        local goldExpectedQuality = GetExpectedQualityForSkill(goldSkill, maxQuality, goldDifficulty)
        plan.skillWithGoldStar = goldSkill
        plan.expectedQualityWithGoldStar = goldExpectedQuality

        if goldOperation and goldSkill and goldDifficulty then
            if goldExpectedQuality >= maxQuality then
                plan.maxRankCraftable = true
                plan.method = "gold_star"
                plan.needsGoldStar = true
                plan.reason = "max rank with max-quality mats and Gold Star"
                return plan
            end

            if goldExpectedQuality > concentrationCandidateExpectedQuality or (goldExpectedQuality == concentrationCandidateExpectedQuality and (goldSkill or 0) > (concentrationCandidateSkill or 0)) then
                concentrationCandidateSkill = goldSkill
                concentrationCandidateOperation = goldOperation
                concentrationCandidateUsesGold = true
                concentrationCandidateExpectedQuality = goldExpectedQuality
                difficulty = goldDifficulty
            end
        end
    end

    if concentrationCandidateExpectedQuality < (maxQuality - 1) then
        plan.reason = "max rank unreachable; concentration can only guarantee the next quality tier"
        plan.blockedReason = "below_max_minus_one"
        return plan
    end

    local concentrationCost = ReadConcentrationCost(concentrationCandidateOperation)
    plan.concentrationCost = concentrationCost
    if concentrationCost == nil or concentrationCost <= 0 then
        plan.reason = "concentration cost unavailable for max-rank check"
        plan.blockedReason = "concentration_cost_unavailable"
        return plan
    end

    plan.needsGoldStar = concentrationCandidateUsesGold
    plan.needsConcentration = true
    plan.method = concentrationCandidateUsesGold and "gold_star_concentration" or "concentration"
    local liveConcentration = ReadLiveConcentrationForRecipe(recipeID, profession and profession.concentrationSkillLineID or profession and profession.skillLineID) or (profession and profession.concentration)
    plan.concentrationAvailableAtScan = GetRecoveredConcentrationAmount(liveConcentration)
    plan.concentrationSkillLineID = liveConcentration and liveConcentration.skillLineID or (profession and profession.concentrationSkillLineID) or (profession and profession.skillLineID)
    plan.maxRankCraftable = plan.concentrationAvailableAtScan ~= nil and plan.concentrationAvailableAtScan >= concentrationCost
    if plan.maxRankCraftable then
        plan.reason = "max rank with " .. tostring(concentrationCost) .. " concentration" .. (concentrationCandidateUsesGold and " and Gold Star" or "")
    else
        plan.reason = "not enough concentration for max rank"
        plan.blockedReason = "not_enough_concentration"
    end

    return plan
end

local function GetResultConcentrationSnapshot(result)
    if type(result) ~= "table" then
        return nil
    end

    local currentCharacterKey = CSCD_GetCurrentCharacterKey and CSCD_GetCurrentCharacterKey() or nil
    if currentCharacterKey and result.characterKey == currentCharacterKey then
        local live = ReadLiveConcentrationForRecipe(result.recipeID, result.professionSkillLineID)
        if live then
            return live
        end

        live = ReadLiveConcentrationForSkillLine(result.professionSkillLineID)
        if live then
            return live
        end
    end

    return result.concentration
end

local function ApplyMaxRankCraftability(result)
    if type(result) ~= "table" then
        return result
    end

    local maxRank = result.maxRank
    local maxQuality = tonumber(result.maxQuality or (maxRank and maxRank.maxQuality)) or 1
    if result.supportsQualities ~= true or maxQuality <= 1 then
        result.maxRankCraftable = result.craftable ~= false
        return result
    end

    if type(maxRank) ~= "table" or maxRank.verified ~= true then
        result.craftable = false
        result.maxRankCraftable = false
        result.maxRankReason = maxRank and maxRank.reason or "max-rank not verified"
        return result
    end

    if maxRank.method == "max_mats" or maxRank.method == "gold_star" or maxRank.method == "no_quality" then
        result.craftable = result.craftable ~= false
        result.maxRankCraftable = result.craftable ~= false
        result.maxRankReason = maxRank.reason
        return result
    end

    if maxRank.needsConcentration == true then
        local cost = tonumber(maxRank.concentrationCost)
        local available = GetRecoveredConcentrationAmount(GetResultConcentrationSnapshot(result))
        result.concentrationAvailable = available
        result.concentrationCost = cost
        if cost and available and available >= cost then
            result.craftable = result.craftable ~= false
            result.maxRankCraftable = result.craftable ~= false
            result.maxRankReason = "max rank with " .. tostring(cost) .. " concentration" .. (maxRank.needsGoldStar and " and Gold Star" or "")
        else
            result.craftable = false
            result.maxRankCraftable = false
            result.maxRankReason = "not enough concentration for max rank"
        end
        return result
    end

    result.craftable = false
    result.maxRankCraftable = false
    result.maxRankReason = maxRank.reason or "max rank blocked"
    return result
end

local function AddRecipeIDToList(ids, seen, value)
    local recipeID = tonumber(value)
    if recipeID and recipeID > 0 and not seen[recipeID] then
        seen[recipeID] = true
        ids[#ids + 1] = recipeID
    end
end

local function AddRecipeIDsFromData(ids, seen, data, depth)
    if type(data) ~= "table" then
        return
    end

    depth = tonumber(depth) or 0
    if depth > 4 then
        return
    end

    AddRecipeIDToList(ids, seen, data.recipeID or data.recipeId or data.id)

    if type(data.recipeInfo) == "table" then
        AddRecipeIDsFromData(ids, seen, data.recipeInfo, depth + 1)
    end

    if type(data.optionData) == "table" then
        AddRecipeIDsFromData(ids, seen, data.optionData, depth + 1)
    end

    if type(data.elementData) == "table" then
        AddRecipeIDsFromData(ids, seen, data.elementData, depth + 1)
    end

    if type(data.data) == "table" then
        AddRecipeIDsFromData(ids, seen, data.data, depth + 1)
    end
end

local function AddRecipeIDsFromDataProvider(ids, seen, provider)
    if type(provider) ~= "table" then
        return
    end

    if type(provider.Enumerate) == "function" then
        local ok, iterator, state, initial = pcall(provider.Enumerate, provider)
        if ok and type(iterator) == "function" then
            for indexOrData, data in iterator, state, initial do
                AddRecipeIDsFromData(ids, seen, data or indexOrData, 0)
            end
        end
    end

    if type(provider.ForEach) == "function" then
        SafeCall(provider.ForEach, provider, function(data)
            AddRecipeIDsFromData(ids, seen, data, 0)
        end)
    end

    if type(provider.GetSize) == "function" and type(provider.GetElementDataByIndex) == "function" then
        local sizeOK, size = SafeCall(provider.GetSize, provider)
        size = sizeOK and tonumber(size) or 0
        for index = 1, size do
            local dataOK, data = SafeCall(provider.GetElementDataByIndex, provider, index)
            if dataOK then
                AddRecipeIDsFromData(ids, seen, data, 0)
            end
        end
    end
end

local function AddRecipeIDsFromScrollBox(ids, seen, scrollBox)
    if type(scrollBox) ~= "table" then
        return
    end

    if type(scrollBox.GetDataProvider) == "function" then
        local ok, provider = SafeCall(scrollBox.GetDataProvider, scrollBox)
        if ok then
            AddRecipeIDsFromDataProvider(ids, seen, provider)
        end
    end

    if type(scrollBox.ForEachFrame) == "function" then
        SafeCall(scrollBox.ForEachFrame, scrollBox, function(frame)
            if type(frame) ~= "table" then
                return
            end

            if type(frame.GetElementData) == "function" then
                local ok, data = SafeCall(frame.GetElementData, frame)
                if ok then
                    AddRecipeIDsFromData(ids, seen, data, 0)
                end
            end

            AddRecipeIDsFromData(ids, seen, frame.elementData, 0)
            AddRecipeIDsFromData(ids, seen, frame.data, 0)
        end)
    end
end

local function GetRecipeIDsFromProfessionsFrame()
    local ids = {}
    local seen = {}
    local frame = ProfessionsFrame
    local page = frame and frame.CraftingPage
    local recipeList = page and page.RecipeList
    local schematicForm = page and page.SchematicForm

    AddRecipeIDsFromScrollBox(ids, seen, recipeList and recipeList.ScrollBox)
    AddRecipeIDsFromScrollBox(ids, seen, page and page.RecipeListScrollBox)
    AddRecipeIDsFromScrollBox(ids, seen, page and page.ScrollBox)

    AddRecipeIDsFromData(ids, seen, schematicForm, 0)
    if type(schematicForm) == "table" and type(schematicForm.GetElementData) == "function" then
        local ok, data = SafeCall(schematicForm.GetElementData, schematicForm)
        if ok then
            AddRecipeIDsFromData(ids, seen, data, 0)
        end
    end

    return #ids > 0 and ids or nil
end

local function NormalizeRecipeIDList(rawIDs)
    if type(rawIDs) ~= "table" then
        return nil
    end

    local ids = {}
    local seen = {}

    for _, recipeID in pairs(rawIDs) do
        AddRecipeIDToList(ids, seen, recipeID)
    end

    return #ids > 0 and ids or nil
end

local function TryRecipeIDGetter(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end

    local ok, ids = SafeCall(fn, ...)
    if ok then
        return NormalizeRecipeIDList(ids)
    end

    return nil
end

local function GetRecipeIDs()
    if not C_TradeSkillUI then
        return nil
    end

    local ids = TryRecipeIDGetter(C_TradeSkillUI.GetAllRecipeIDs)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetAllRecipeIDs, true)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetAllRecipeIDs, false)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetRecipeIDs)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetFilteredRecipeIDs)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetFilteredRecipeIDs, true)
    if ids then return ids end

    ids = TryRecipeIDGetter(C_TradeSkillUI.GetFilteredRecipeIDs, false)
    if ids then return ids end

    return GetRecipeIDsFromProfessionsFrame()
end

local function ApplyProfessionInfoToContext(context, info)
    if type(info) ~= "table" then
        return
    end

    local professionName = Trim(info.professionName or info.parentProfessionName or info.name or info.displayName)
    if professionName ~= "" and IsUnknownProfessionName(context.name) then
        context.name = professionName
    end

    context.skillLineID = FirstNumber(info.skillLineID, info.skillLineId, info.parentSkillLineID, info.parentSkillLineId, context.skillLineID)
    context.professionID = FirstNumber(info.professionID, info.professionId, context.professionID)
    context.skillLevel = FirstNumber(info.skillLevel, info.currentSkill, context.skillLevel)
    context.maxSkillLevel = FirstNumber(info.maxSkillLevel, info.maxSkill, context.maxSkillLevel)
    context.icon = info.icon or context.icon
end

local function ReadActiveProfessionContext()
    local context = {}

    if C_TradeSkillUI then
        local ok, name, skillLevel, maxSkillLevel = SafeCall(C_TradeSkillUI.GetTradeSkillLine)
        if ok then
            context.name = Trim(name)
            context.skillLevel = tonumber(skillLevel)
            context.maxSkillLevel = tonumber(maxSkillLevel)
        end

        if type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
            local infoOK, info = SafeCall(C_TradeSkillUI.GetChildProfessionInfo)
            if infoOK then
                ApplyProfessionInfoToContext(context, info)
            end
        end

        if type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
            local infoOK, info = SafeCall(C_TradeSkillUI.GetBaseProfessionInfo)
            if infoOK then
                ApplyProfessionInfoToContext(context, info)
            end
        end
    end

    if context.name == nil or IsUnknownProfessionName(context.name) then
        local ok, name, skillLevel, maxSkillLevel = SafeCall(GetTradeSkillLine)
        if ok and Trim(name) ~= "" and not IsUnknownProfessionName(name) then
            context.name = Trim(name)
            context.skillLevel = tonumber(skillLevel) or context.skillLevel
            context.maxSkillLevel = tonumber(maxSkillLevel) or context.maxSkillLevel
        end
    end

    if context.name == nil or context.name == "" then
        context.name = UNKNOWN
    end

    return context
end

local function ReadProfessionSlots()
    local professions = {}
    local ok, prof1, prof2, archaeology, fishing, cooking = SafeCall(GetProfessions)
    if not ok then
        return professions
    end

    local slots = { [1] = prof1, [2] = prof2, [3] = archaeology, [4] = fishing, [5] = cooking }
    for i = 1, 5 do
        local index = slots[i]
        if index then
            local infoOK, name, icon, skillLevel, maxSkillLevel, numAbilities, spellOffset, skillLineID = SafeCall(GetProfessionInfo, index)
            name = Trim(name)
            if infoOK and name ~= "" then
                table.insert(professions, {
                    name = name,
                    icon = icon,
                    skillLevel = tonumber(skillLevel),
                    maxSkillLevel = tonumber(maxSkillLevel),
                    numAbilities = tonumber(numAbilities),
                    spellOffset = tonumber(spellOffset),
                    skillLineID = tonumber(skillLineID),
                })
            end
        end
    end

    return professions
end

local function CopyProfessionDataFromRecord(profession)
    if type(profession) ~= "table" then
        return nil
    end

    return {
        name = profession.name,
        skillLineID = profession.skillLineID,
        professionID = profession.professionID,
        icon = profession.icon,
        skillLevel = profession.skillLevel,
        maxSkillLevel = profession.maxSkillLevel,
        numAbilities = profession.numAbilities,
    }
end

local function CountArrayValues(values)
    local count = 0

    if type(values) ~= "table" then
        return count
    end

    for _, value in ipairs(values) do
        if value ~= nil then
            count = count + 1
        end
    end

    return count
end

local function InferProfessionContextFromRecipeIDs(recipeIDs, fallbackContext)
    local inferred = {}

    if type(fallbackContext) == "table" then
        for key, value in pairs(fallbackContext) do
            inferred[key] = value
        end
    end

    if type(recipeIDs) ~= "table" then
        return inferred
    end

    for _, recipeID in ipairs(recipeIDs) do
        local info = ReadProfessionInfoByRecipeID(recipeID)
        if type(info) == "table" then
            ApplyProfessionInfoToContext(inferred, info)
            if not IsUnknownProfessionName(inferred.name) or inferred.professionID or inferred.skillLineID then
                break
            end
        end
    end

    if inferred.name == nil or inferred.name == "" then
        inferred.name = fallbackContext and fallbackContext.name or UNKNOWN
    end

    return inferred
end

local function ResolveProfessionContextFallback(character, context, recipeIDs)
    if not IsUnknownProfessionName(context and context.name) then
        return context
    end

    if type(character and character.professions) == "table" and type(recipeIDs) == "table" then
        for _, recipeID in ipairs(recipeIDs) do
            local recipeKey = tostring(recipeID)
            for _, profession in pairs(character.professions) do
                if type(profession) == "table" and not IsUnknownProfessionName(profession.name) and type(profession.recipes) == "table" and profession.recipes[recipeKey] then
                    local professionData = CopyProfessionDataFromRecord(profession)
                    if professionData then
                        return professionData
                    end
                end
            end
        end
    end

    local recipeCount = CountArrayValues(recipeIDs)
    if recipeCount > 0 then
        local matches = {}
        for _, professionData in ipairs(ReadProfessionSlots()) do
            if not IsUnknownProfessionName(professionData.name) and tonumber(professionData.numAbilities) == recipeCount then
                table.insert(matches, professionData)
            end
        end

        if #matches == 1 then
            return matches[1]
        end
    end

    return context
end

local function BuildRecipeRecord(recipeID, profession)
    recipeID = tonumber(recipeID)
    if not recipeID then
        return nil
    end

    local info = GetRecipeInfo(recipeID) or {}
    if info.isHeader or info.isCategory then
        return nil
    end

    local schematic = nil
    if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeSchematic) == "function" then
        local schematicOK, schematicData = SafeCall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
        if schematicOK and type(schematicData) == "table" then
            schematic = schematicData
        end
    end

    local learnedFlag = FirstBoolean(
        info.learned,
        info.isLearned,
        info.recipeLearned,
        info.isRecipeLearned,
        info.unlocked,
        info.isUnlocked
    )

    -- Unknown learned state is stored as learned for discovery purposes but is
    -- marked with learnedKnown=false so later phases can treat it cautiously.
    local learned = learnedFlag ~= false
    if not learned then
        return nil
    end

    local itemID, itemName, itemLink = ReadRecipeItemLink(recipeID)
    if not itemID and not itemName and not itemLink then
        itemID, itemName, itemLink = ReadRecipeOutputData(recipeID)
    end
    if not itemID and not itemName and not itemLink then
        itemID, itemName, itemLink = ReadSchematicItemInfo(recipeID)
    end

    local recipeLink = ReadRecipeLink(recipeID)
    local disabled = FirstBoolean(info.disabled, info.isDisabled) == true
    local concentrationSkillLineID = GetConcentrationSkillLineIDForRecipe(recipeID, profession and profession.skillLineID)
    if concentrationSkillLineID then
        profession.concentrationSkillLineID = concentrationSkillLineID
        profession.concentration = ReadLiveConcentrationForSkillLine(concentrationSkillLineID) or profession.concentration
        profession.lastConcentrationUpdate = profession.concentration and Now() or profession.lastConcentrationUpdate
    end

    local recipe = {
        recipeID = recipeID,
        name = Trim(info.name or info.recipeName or ""),
        recipeLink = recipeLink,
        itemID = itemID,
        itemName = itemName,
        itemLink = itemLink,
        learned = learned,
        learnedKnown = type(learnedFlag) == "boolean",
        craftable = disabled and false or true,
        disabled = disabled,
        professionName = profession and profession.name or nil,
        professionKey = profession and profession.key or nil,
        professionSkillLineID = concentrationSkillLineID or (profession and profession.skillLineID) or nil,
        skillLineAbilityID = FirstNumber(info.skillLineAbilityID, info.skillLineAbilityId),
        categoryID = FirstNumber(info.categoryID, info.categoryId),
        numAvailable = FirstNumber(info.numAvailable, info.numCraftable),
        supportsQualities = FirstBoolean(info.supportsQualities, info.hasQualityLevels),
        maxQuality = FirstNumber(info.maxQuality, info.maxQualityLevel, info.quality),
        lastSeen = Now(),
    }

    recipe.maxRank = BuildMaxRankPlan(recipeID, profession, info, schematic)
    if recipe.supportsQualities == true and (tonumber(recipe.maxQuality) or 1) > 1 then
        recipe.craftable = recipe.disabled and false or (recipe.maxRank and recipe.maxRank.maxRankCraftable == true)
        recipe.maxRankCraftable = recipe.craftable == true
    end

    if recipe.name == "" then
        recipe.name = itemName or (recipeLink and ExtractNameFromLink(recipeLink)) or ("Recipe " .. tostring(recipeID))
    end

    return recipe
end

local function ItemEntryHasRecipeCharacter(itemEntry, recipeKey)
    if type(itemEntry and itemEntry.characters) ~= "table" then
        return false
    end

    for _, recipeMap in pairs(itemEntry.characters) do
        if type(recipeMap) == "table" and recipeMap[recipeKey] then
            return true
        end
    end

    return false
end

local function RemoveRecipeFromIndex(db, characterKey, recipeKey, recipe)
    if type(db) ~= "table" or not characterKey or not recipeKey then
        return
    end

    recipeKey = tostring(recipeKey)

    local indexedItemID
    local recipeEntry = runtimeIndexes.recipeIndex and runtimeIndexes.recipeIndex[recipeKey]
    if type(recipeEntry) == "table" then
        indexedItemID = recipeEntry.itemID
        if type(recipeEntry.characters) == "table" then
            recipeEntry.characters[characterKey] = nil
            if not next(recipeEntry.characters) then
                runtimeIndexes.recipeIndex[recipeKey] = nil
            end
        end
    end

    local itemID = recipe and recipe.itemID or indexedItemID
    if itemID and runtimeIndexes.itemIndex then
        local itemKey = tostring(itemID)
        local itemEntry = runtimeIndexes.itemIndex[itemKey]
        if type(itemEntry) == "table" then
            if type(itemEntry.characters) == "table" then
                local characterRecipes = itemEntry.characters[characterKey]
                if type(characterRecipes) == "table" then
                    characterRecipes[recipeKey] = nil
                    if not next(characterRecipes) then
                        itemEntry.characters[characterKey] = nil
                    end
                elseif characterRecipes ~= nil then
                    itemEntry.characters[characterKey] = nil
                end
            end

            if type(itemEntry.recipes) == "table" and not ItemEntryHasRecipeCharacter(itemEntry, recipeKey) then
                itemEntry.recipes[recipeKey] = nil
            end

            local hasCharacter = itemEntry.characters and next(itemEntry.characters) ~= nil
            local hasRecipe = itemEntry.recipes and next(itemEntry.recipes) ~= nil
            if not hasCharacter and not hasRecipe then
                runtimeIndexes.itemIndex[itemKey] = nil
            end
        end
    end
end

local craftingProfessionLookupCache
local craftingProfessionFastQueryCache
local InvalidateCraftabilityResolutionCache

local function ClearProfessionRecipesFromIndex(db, characterKey, profession)
    craftingProfessionLookupCache = nil
    craftingProfessionFastQueryCache = nil
    if not profession or type(profession.recipes) ~= "table" then
        return
    end

    for recipeKey, recipe in pairs(profession.recipes) do
        RemoveRecipeFromIndex(db, characterKey, recipeKey, recipe)
    end
end

local function ProfessionRecipeSnapshotMatchesIDs(profession, recipeIDs)
    if type(profession and profession.recipes) ~= "table" or type(recipeIDs) ~= "table" then
        return false
    end

    local expected = CountArrayValues(recipeIDs)
    if expected == 0 then
        return false
    end

    local actual = 0
    for _ in pairs(profession.recipes) do
        actual = actual + 1
    end

    if actual ~= expected then
        return false
    end

    for _, recipeID in ipairs(recipeIDs) do
        if not profession.recipes[tostring(recipeID)] then
            return false
        end
    end

    return true
end

local function BuildRecipeIDSet(recipeIDs)
    local set = {}

    if type(recipeIDs) ~= "table" then
        return set
    end

    for _, recipeID in ipairs(recipeIDs) do
        local normalizedRecipeID = tonumber(recipeID)
        if normalizedRecipeID then
            set[tostring(normalizedRecipeID)] = true
        end
    end

    return set
end

local function CountRecipeMap(recipeMap)
    local count = 0
    if type(recipeMap) ~= "table" then
        return count
    end

    for _ in pairs(recipeMap) do
        count = count + 1
    end

    return count
end

local function PruneDuplicateProfessionRecipeSnapshots(db, characterKey, character, targetProfession, recipeIDs)
    if type(character and character.professions) ~= "table" or type(targetProfession) ~= "table" then
        return
    end

    local recipeIDSet = BuildRecipeIDSet(recipeIDs)
    if not next(recipeIDSet) then
        return
    end

    for professionKey, profession in pairs(character.professions) do
        if profession ~= targetProfession and type(profession and profession.recipes) == "table" then
            local removedAny = false

            for recipeKey, recipe in pairs(profession.recipes) do
                if recipeIDSet[tostring(recipeKey)] then
                    RemoveRecipeFromIndex(db, characterKey, recipeKey, recipe)
                    profession.recipes[recipeKey] = nil
                    removedAny = true
                end
            end

            if removedAny then
                profession.recipeCount = CountRecipeMap(profession.recipes)
                profession.lastDuplicateRecipePrune = Now()

                if profession.recipeCount <= 0 and ProfessionRecipeSnapshotMatchesIDs(profession, recipeIDs) then
                    character.professions[professionKey] = nil
                end
            end
        end
    end
end

local function GetProfessionSpecificityScore(professionName)
    local normalizedName = NormalizeKey(professionName)
    if normalizedName == "" or IsUnknownProfessionName(normalizedName) then
        return 0
    end

    local score = 100
    if normalizedName:match("^midnight%s+") or normalizedName:match("^khaz%s+algar%s+") or normalizedName:match("^dragon%s+isles%s+") or normalizedName:match("^shadowlands%s+") then
        score = score + 100
    end

    return score
end

local function GetIndexedRecipeSnapshotScore(snapshot)
    if type(snapshot) ~= "table" then
        return -1
    end

    local score = 0
    local maxRank = type(snapshot.maxRank) == "table" and snapshot.maxRank or nil

    if maxRank and maxRank.verified == true then
        score = score + 10000
    end

    if maxRank and Trim(maxRank.method) ~= "" and Trim(maxRank.method) ~= "unknown" then
        score = score + 2500
    end

    if snapshot.maxRankCraftable == true then
        score = score + 1000
    elseif maxRank and maxRank.verified == true then
        score = score + 500
    end

    if snapshot.learnedKnown == true then
        score = score + 250
    end

    if snapshot.learned ~= false then
        score = score + 100
    end

    if snapshot.supportsQualities ~= nil then
        score = score + 75
    end

    if tonumber(snapshot.maxQuality) then
        score = score + 75
    end

    score = score + GetProfessionSpecificityScore(snapshot.professionName)

    return score
end

local function ShouldReplaceIndexedRecipeSnapshot(existing, candidate)
    if type(candidate) ~= "table" then
        return false
    end

    if type(existing) ~= "table" then
        return true
    end

    local existingScore = GetIndexedRecipeSnapshotScore(existing)
    local candidateScore = GetIndexedRecipeSnapshotScore(candidate)
    if candidateScore ~= existingScore then
        return candidateScore > existingScore
    end

    return (tonumber(candidate.lastSeen) or 0) >= (tonumber(existing.lastSeen) or 0)
end

local function BuildIndexedCharacterRecipeSnapshot(character, profession, recipe)
    return {
        characterName = character.name,
        realm = character.realm,
        faction = character.faction,
        factionName = character.factionName,
        professionName = profession.name,
        professionKey = profession.key,
        recipeName = recipe.name,
        recipeLink = recipe.recipeLink,
        itemName = GetRecipeItemName(recipe),
        itemLink = recipe.itemLink,
        learned = recipe.learned,
        learnedKnown = recipe.learnedKnown,
        craftable = recipe.craftable,
        disabled = recipe.disabled,
        supportsQualities = recipe.supportsQualities,
        maxQuality = recipe.maxQuality,
        maxRank = CopyScalarTable(recipe.maxRank),
        maxRankCraftable = recipe.maxRankCraftable == true,
        professionSkillLineID = recipe.professionSkillLineID or profession.concentrationSkillLineID or profession.skillLineID,
        concentration = CopyScalarTable(profession.concentration),
        numAvailable = recipe.numAvailable,
        skillLineAbilityID = recipe.skillLineAbilityID,
        categoryID = recipe.categoryID,
        lastSeen = recipe.lastSeen,
    }
end

local function AddRecipeToIndex(db, characterKey, character, profession, recipe)
    craftingProfessionLookupCache = nil
    craftingProfessionFastQueryCache = nil
    if not recipe or not recipe.recipeID then
        return
    end

    local recipeKey = tostring(recipe.recipeID)
    runtimeIndexes.recipeIndex[recipeKey] = runtimeIndexes.recipeIndex[recipeKey] or {
        recipeID = recipe.recipeID,
        characters = {},
    }

    local recipeEntry = runtimeIndexes.recipeIndex[recipeKey]
    recipeEntry.name = recipe.name
    recipeEntry.recipeLink = recipe.recipeLink
    recipeEntry.itemID = recipe.itemID
    recipeEntry.itemName = GetRecipeItemName(recipe)
    recipeEntry.itemLink = recipe.itemLink
    recipeEntry.lastSeen = recipe.lastSeen
    recipeEntry.characters = recipeEntry.characters or {}

    local indexedCharacterRecipe = BuildIndexedCharacterRecipeSnapshot(character, profession, recipe)
    local existingCharacterRecipe = recipeEntry.characters[characterKey]
    local shouldUpdateRecipeIndex = ShouldReplaceIndexedRecipeSnapshot(existingCharacterRecipe, indexedCharacterRecipe)
    if shouldUpdateRecipeIndex then
        recipeEntry.characters[characterKey] = indexedCharacterRecipe
    end

    if recipe.itemID then
        local itemKey = tostring(recipe.itemID)
        runtimeIndexes.itemIndex[itemKey] = runtimeIndexes.itemIndex[itemKey] or {
            itemID = recipe.itemID,
            recipes = {},
            characters = {},
        }

        local itemEntry = runtimeIndexes.itemIndex[itemKey]
        itemEntry.itemName = GetRecipeItemName(recipe)
        itemEntry.itemLink = recipe.itemLink
        itemEntry.lastSeen = recipe.lastSeen
        itemEntry.recipes = itemEntry.recipes or {}
        itemEntry.recipes[recipeKey] = true
        itemEntry.characters = itemEntry.characters or {}
        itemEntry.characters[characterKey] = itemEntry.characters[characterKey] or {}
        local existingItemCharacterRecipe = itemEntry.characters[characterKey][recipeKey]
        if ShouldReplaceIndexedRecipeSnapshot(existingItemCharacterRecipe, indexedCharacterRecipe) then
            itemEntry.characters[characterKey][recipeKey] = indexedCharacterRecipe
        end
    end
end

local automaticIndexRebuildScheduled = false
local AUTOMATIC_INDEX_REBUILD_THROTTLE_SECONDS = 3600

local slicedRebuildState = nil
local SLICED_REBUILD_CHARS_PER_FRAME = 3

local function IndexSingleCharacter(db, characterKey, character, stats)
    if type(character) ~= "table" then return end
    stats.characters = stats.characters + 1
    character.key = character.key or characterKey
    character.name = Trim(character.name) ~= "" and Trim(character.name) or characterKey
    character.realm = Trim(character.realm) ~= "" and Trim(character.realm) or UNKNOWN

    if type(character.professions) ~= "table" then return end
    for professionKey, profession in pairs(character.professions) do
        if type(profession) == "table" then
            stats.professions = stats.professions + 1
            profession.key = profession.key or professionKey
            profession.name = Trim(profession.name) ~= "" and Trim(profession.name) or professionKey
            profession.normalizedName = NormalizeKey(profession.name)
            profession.recipeCount = 0

            if type(profession.recipes) == "table" then
                for _, recipe in pairs(profession.recipes) do
                    if type(recipe) == "table" and recipe.recipeID then
                        recipe.professionName = recipe.professionName or profession.name
                        recipe.professionKey = recipe.professionKey or profession.key
                        AddRecipeToIndex(db, characterKey, character, profession, recipe)
                        profession.recipeCount = profession.recipeCount + 1
                        stats.recipes = stats.recipes + 1
                    end
                end
            end
        end
    end
end

local function FinishSlicedIndexRebuild(state)
    if not state or state.done then return state and state.stats or nil end
    state.done = true
    if slicedRebuildState == state then
        slicedRebuildState = nil
    end

    local db = state.db or GetDB()
    RebuildItemNameIndex(db)
    if InvalidateCraftabilityResolutionCache then
        InvalidateCraftabilityResolutionCache()
    end
    db.lastIndexRebuild = (GetServerTime and GetServerTime()) or Now()

    local itemCount = 0
    if type(runtimeIndexes.itemIndex) == "table" then
        for _ in pairs(runtimeIndexes.itemIndex) do
            itemCount = itemCount + 1
        end
    end
    state.stats.items = itemCount
    return state.stats
end

local function EnsureRuntimeIndexesReady()
    local state = slicedRebuildState
    if not state or state.done then
        return true
    end
    local db = state.db or GetDB()
    local chars = type(db.characters) == "table" and db.characters or {}
    while state.index <= #state.keys do
        local ckey = state.keys[state.index]
        state.index = state.index + 1
        IndexSingleCharacter(db, ckey, chars[ckey], state.stats)
    end
    FinishSlicedIndexRebuild(state)
    return true
end

local function RebuildIndexesFromStoredRecipes()
    slicedRebuildState = nil
    local db = GetDB()
    runtimeIndexes.recipeIndex = {}
    runtimeIndexes.itemIndex = {}
    runtimeIndexes.itemNameIndex = {}

    local stats = {
        characters = 0,
        professions = 0,
        recipes = 0,
        items = 0,
    }

    if type(db.characters) == "table" then
        for characterKey, character in pairs(db.characters) do
            IndexSingleCharacter(db, characterKey, character, stats)
        end
    end

    RebuildItemNameIndex(db)
    if InvalidateCraftabilityResolutionCache then
        InvalidateCraftabilityResolutionCache()
    end
    db.lastIndexRebuild = Now()

    local itemCount = 0
    if type(runtimeIndexes.itemIndex) == "table" then
        for _ in pairs(runtimeIndexes.itemIndex) do
            itemCount = itemCount + 1
        end
    end
    stats.items = itemCount

    return stats
end

local function StartSlicedIndexRebuild(db)
    db = db or GetDB()
    if not (C_Timer and type(C_Timer.After) == "function") then
        return RebuildIndexesFromStoredRecipes()
    end

    runtimeIndexes.recipeIndex = {}
    runtimeIndexes.itemIndex = {}
    runtimeIndexes.itemNameIndex = {}

    local keys = {}
    if type(db.characters) == "table" then
        for ckey in pairs(db.characters) do
            keys[#keys + 1] = ckey
        end
    end

    local state = {
        db = db,
        keys = keys,
        index = 1,
        done = false,
        stats = { characters = 0, professions = 0, recipes = 0, items = 0 },
    }
    slicedRebuildState = state

    local function Step()
        if state.done or slicedRebuildState ~= state then return end
        local chars = type(state.db.characters) == "table" and state.db.characters or {}
        local processed = 0
        while state.index <= #state.keys and processed < SLICED_REBUILD_CHARS_PER_FRAME do
            local ckey = state.keys[state.index]
            state.index = state.index + 1
            IndexSingleCharacter(state.db, ckey, chars[ckey], state.stats)
            processed = processed + 1
        end
        if state.index <= #state.keys then
            C_Timer.After(0, Step)
        else
            FinishSlicedIndexRebuild(state)
        end
    end

    C_Timer.After(0, Step)
    return state.stats
end

local function ScheduleAutomaticIndexRebuild(reason, delaySeconds)
    if automaticIndexRebuildScheduled then
        return
    end

    automaticIndexRebuildScheduled = true

    local function RunAutomaticIndexRebuild()
        automaticIndexRebuildScheduled = false

        local db = GetDB()
        local now = Now()
        local lastAutomaticRebuild = tonumber(db.lastAutomaticIndexRebuild) or 0
        if lastAutomaticRebuild > 0 and (now - lastAutomaticRebuild) < AUTOMATIC_INDEX_REBUILD_THROTTLE_SECONDS then
            return
        end

        local stats = RebuildIndexesFromStoredRecipes()
        db.lastAutomaticIndexRebuild = Now()
        db.lastAutomaticIndexRebuildReason = tostring(reason or "automatic")
        db.lastAutomaticIndexRebuildStats = stats
    end

    delaySeconds = tonumber(delaySeconds) or 0
    if C_Timer and C_Timer.After and delaySeconds > 0 then
        C_Timer.After(delaySeconds, RunAutomaticIndexRebuild)
    else
        RunAutomaticIndexRebuild()
    end
end


local concentrationRefreshFrame = CreateFrame and CreateFrame("Frame") or nil
if concentrationRefreshFrame then
    concentrationRefreshFrame:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    concentrationRefreshFrame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
    concentrationRefreshFrame:SetScript("OnEvent", function()
        local character = GetCurrentCharacterRecord()
        local context = ReadActiveProfessionContext()
        if not character or IsUnknownProfessionName(context and context.name) then
            return
        end
        local profession = GetProfessionRecord(character, context)
        local concentration = ReadLiveConcentrationForSkillLine(profession.skillLineID)
        if concentration then
            profession.concentration = concentration
            profession.lastConcentrationUpdate = Now()
        end
    end)
end

function CSCD_DB()
    return GetDB()
end

function CSCD_GetCurrentCharacterKey()
    local _, _, key = GetPlayerIdentity()
    return key
end

local openProfessionScanToken = 0
local professionFrameHooksInstalled = false

local function IsProfessionWindowLikelyOpen()
    local craftingPage = ProfessionsFrame and ProfessionsFrame.CraftingPage
    if craftingPage and craftingPage.IsShown then
        local ok, shown = SafeCall(craftingPage.IsShown, craftingPage)
        if ok and shown then
            return true
        end
    end

    local recipeIDs = GetRecipeIDs()
    if type(recipeIDs) == "table" and #recipeIDs > 0 then
        return true
    end

    if C_TradeSkillUI and type(C_TradeSkillUI.IsTradeSkillReady) == "function" then
        local ok, ready = SafeCall(C_TradeSkillUI.IsTradeSkillReady)
        if ok and ready and not ProfessionsFrame then
            return true
        end
    end

    return false
end

local function InstallProfessionFrameHooks()
    if professionFrameHooksInstalled then
        return
    end

    local hookedAny = false
    local function hookFrame(frame)
        if type(frame) ~= "table" or type(frame.HookScript) ~= "function" or frame.BearMinimumProfessionScanHooked then
            return
        end

        local ok = SafeCall(frame.HookScript, frame, "OnShow", function()
            if CSCD_ScheduleOpenProfessionScan then
                CSCD_ScheduleOpenProfessionScan("profession_frame_show")
            end
        end)

        if ok then
            frame.BearMinimumProfessionScanHooked = true
            hookedAny = true
        end
    end

    hookFrame(ProfessionsFrame)
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    hookFrame(page)
    hookFrame(page and page.RecipeList)

    if hookedAny then
        professionFrameHooksInstalled = true
    end
end

function CSCD_ScheduleOpenProfessionScan(reason)
    openProfessionScanToken = openProfessionScanToken + 1
    local token = openProfessionScanToken
    local delays = { 0.35, 1.75 }

    local function runScheduledScan()
        if token ~= openProfessionScanToken then
            return
        end

        if not IsProfessionWindowLikelyOpen() then
            return
        end

        local count = CSCD_ScanOpenProfessionRecipes and CSCD_ScanOpenProfessionRecipes() or nil
        local db = GetDB()
        db.lastAutomaticOpenProfessionScan = {
            time = Now(),
            reason = tostring(reason or "automatic"),
            count = count,
        }
    end

    if not C_Timer or type(C_Timer.After) ~= "function" then
        runScheduledScan()
        return
    end

    for _, delay in ipairs(delays) do
        C_Timer.After(delay, runScheduledScan)
    end
end

local SECONDARY_PROFESSION_SKILL_LINES = {
    [185] = true, -- Cooking
    [356] = true, -- Fishing
    [794] = true, -- Archaeology
}

local SECONDARY_PROFESSION_NAMES = {
    cooking = true,
    fishing = true,
    archaeology = true,
}

local function IsSecondaryProfessionRecord(professionKey, profession)
    local slID = profession and tonumber(profession.skillLineID)
    if slID and SECONDARY_PROFESSION_SKILL_LINES[slID] then
        return true
    end
    local nameKey = NormalizeKey(profession and profession.name or professionKey)
    return SECONDARY_PROFESSION_NAMES[nameKey] == true
end

local function NameMatchesLiveBaseProfession(candidateName, seenNames)
    if type(candidateName) ~= "string" then return false end
    local lower = Trim(candidateName):lower()
    if lower == "" then return false end
    if seenNames[lower] then return true end
    for liveName in pairs(seenNames) do
        local suffix = " " .. liveName
        if #lower > #suffix and lower:sub(-#suffix) == suffix then
            return true
        end
    end
    return false
end

local function IsStoredProfessionActive(professionKey, rec, seen, seenSkillLines, seenNames)
    if seen[professionKey] then return true end
    if IsSecondaryProfessionRecord(professionKey, rec) then return true end
    if type(rec) ~= "table" then return false end

    local slID = tonumber(rec.skillLineID)
    if slID and seenSkillLines[slID] then return true end

    local parentID = tonumber(rec.parentProfessionID) or tonumber(rec.parentSkillLineID)
    if parentID and seenSkillLines[parentID] then return true end

    if NameMatchesLiveBaseProfession(rec.parentProfessionName, seenNames)
        or NameMatchesLiveBaseProfession(rec.baseProfessionName, seenNames)
        or NameMatchesLiveBaseProfession(rec.name, seenNames)
        or NameMatchesLiveBaseProfession(rec.professionName, seenNames) then
        return true
    end

    return false
end

function CSCD_UpdateCurrentCharacterProfessions()
    local db = GetDB()
    local character, characterKey = GetCurrentCharacterRecord()
    local professionList = ReadProfessionSlots()
    local seen = {}
    local seenSkillLines = {}
    local seenNames = {}

    for _, professionData in ipairs(professionList) do
        local profession, professionKey = GetProfessionRecord(character, professionData)
        profession.lastKnownFromProfessionSlots = Now()
        profession.concentration = ReadLiveConcentrationForSkillLine(profession.skillLineID) or profession.concentration
        profession.lastConcentrationUpdate = profession.concentration and Now() or profession.lastConcentrationUpdate
        seen[professionKey] = true
        if profession.skillLineID then
            seenSkillLines[tonumber(profession.skillLineID)] = true
        end
        local baseName = Trim(professionData.name or profession.name or ""):lower()
        if baseName ~= "" then
            seenNames[baseName] = true
        end
    end

    -- Prune dropped primary professions only when GetProfessions() returned valid live data.
    -- Matches expansion-level records (skillLineID = nil) by parent ID or base/suffix name.
    -- Secondary professions (Cooking/Fishing/Archaeology) are preserved to guard against partial slot loads.
    if next(seen) ~= nil and type(character.professions) == "table" then
        local staleKeys = {}
        for professionKey, profession in pairs(character.professions) do
            if not IsStoredProfessionActive(professionKey, profession, seen, seenSkillLines, seenNames) then
                staleKeys[#staleKeys + 1] = professionKey
            end
        end

        if #staleKeys > 0 then
            for _, staleKey in ipairs(staleKeys) do
                ClearProfessionRecipesFromIndex(db, characterKey, character.professions[staleKey])
                character.professions[staleKey] = nil
            end
            RebuildIndexesFromStoredRecipes()
        end
    end

    character.lastProfessionUpdate = Now()
    return character
end

function CSCD_ScanOpenProfessionRecipes(showProgress)
    if ProfessionsFrame and ProfessionsFrame.IsShown then
        local frameOK, frameShown = SafeCall(ProfessionsFrame.IsShown, ProfessionsFrame)
        if frameOK and frameShown then
            local craftingPage = ProfessionsFrame.CraftingPage
            if craftingPage and craftingPage.IsShown then
                local pageOK, pageShown = SafeCall(craftingPage.IsShown, craftingPage)
                if pageOK and not pageShown then
                    return nil
                end
            end
        end
    end

    local recipeIDs = GetRecipeIDs()
    if not recipeIDs then
        return nil
    end

    local recipeTotal = #recipeIDs
    local showScanProgress = showProgress == true
    if showScanProgress then
        CSCD_SetProfessionScanProgress(0, recipeTotal, "scanning")
    end

    local db = GetDB()
    local character, characterKey = GetCurrentCharacterRecord()
    CSCD_UpdateCurrentCharacterProfessions()
    local activeProfessionContext = ReadActiveProfessionContext()
    local inferredProfessionContext = InferProfessionContextFromRecipeIDs(recipeIDs, activeProfessionContext)
    local professionContext = ResolveProfessionContextFallback(character, inferredProfessionContext, recipeIDs)
    local profession = GetProfessionRecord(character, professionContext)
    profession.concentration = ReadLiveConcentrationForSkillLine(profession.skillLineID) or profession.concentration
    profession.lastConcentrationUpdate = profession.concentration and Now() or profession.lastConcentrationUpdate

    if not showScanProgress
        and (tonumber(profession.recipeCount) or 0) > 0
        and ProfessionRecipeSnapshotMatchesIDs(profession, recipeIDs) then
        profession.lastRecipeScan = Now()
        return profession.recipeCount
    end

    PruneDuplicateProfessionRecipeSnapshots(db, characterKey, character, profession, recipeIDs)
    ClearProfessionRecipesFromIndex(db, characterKey, profession)
    profession.recipes = {}
    profession.recipeCount = 0
    profession.lastRecipeScan = Now()

    for recipeIndex, recipeID in ipairs(recipeIDs) do
        local recipe = BuildRecipeRecord(recipeID, profession)
        if recipe then
            profession.recipes[tostring(recipe.recipeID)] = recipe
            profession.recipeCount = profession.recipeCount + 1
            AddRecipeToIndex(db, characterKey, character, profession, recipe)
        end

        if showScanProgress and (recipeIndex == recipeTotal or recipeIndex == 1 or (recipeIndex % 25) == 0) then
            CSCD_SetProfessionScanProgress(recipeIndex, recipeTotal, "scanning")
        end
    end

    if showScanProgress then
        CSCD_SetProfessionScanProgress(recipeTotal, recipeTotal, "complete")
    end

    character.lastRecipeScan = Now()
    db.lastRecipeScan = character.lastRecipeScan
    RebuildItemNameIndex(db)
    if InvalidateCraftabilityResolutionCache then
        InvalidateCraftabilityResolutionCache()
    end

    return profession.recipeCount
end

function CSCD_GetRecipeIndex(recipeID)
    EnsureRuntimeIndexesReady()
    local db = GetDB()
    if not recipeID then
        return nil
    end

    return runtimeIndexes.recipeIndex and runtimeIndexes.recipeIndex[tostring(recipeID)] or nil
end

function CSCD_GetItemIndex(itemID)
    EnsureRuntimeIndexesReady()
    local db = GetDB()
    if not itemID then
        return nil
    end

    return runtimeIndexes.itemIndex and runtimeIndexes.itemIndex[tostring(itemID)] or nil
end

CSCD.DB = CSCD_DB
CSCD.GetCurrentCharacterKey = CSCD_GetCurrentCharacterKey
CSCD.UpdateCurrentCharacterProfessions = CSCD_UpdateCurrentCharacterProfessions
CSCD.ScanOpenProfessionRecipes = CSCD_ScanOpenProfessionRecipes
CSCD.GetRecipeIndex = CSCD_GetRecipeIndex
CSCD.GetItemIndex = CSCD_GetItemIndex
CSCD.RebuildIndexes = RebuildIndexesFromStoredRecipes


local function ParseItemQuery(query)
    query = Trim(query)
    if query == "" then
        return nil, nil
    end

    local linkedName = ExtractNameFromLink(query)
    local normalizedLinkedName = linkedName and NormalizeKey(linkedName) or nil

    local itemID = ExtractItemIDFromLink(query)
    if itemID then
        return itemID, normalizedLinkedName
    end

    itemID = tonumber(query:match("^(%d+)$"))
    if itemID then
        return itemID, nil
    end

    return nil, NormalizeKey(query)
end

local function FindItemIndexes(query)
    EnsureRuntimeIndexesReady()
    local db = GetDB()
    local itemID, normalizedName = ParseItemQuery(query)
    local results = {}

    if itemID then
        local itemKey = tostring(itemID)
        if runtimeIndexes.itemIndex and runtimeIndexes.itemIndex[itemKey] then
            results[itemKey] = runtimeIndexes.itemIndex[itemKey]
        end

        return results, itemID, normalizedName
    end

    if normalizedName and normalizedName ~= "" then
        if type(runtimeIndexes.itemNameIndex) ~= "table" or not next(runtimeIndexes.itemNameIndex) then
            RebuildItemNameIndex(db)
        end

        local nameEntry = runtimeIndexes.itemNameIndex and runtimeIndexes.itemNameIndex[normalizedName]
        if type(nameEntry) == "table" and type(nameEntry.itemIDs) == "table" then
            for itemKey in pairs(nameEntry.itemIDs) do
                if runtimeIndexes.itemIndex and runtimeIndexes.itemIndex[itemKey] then
                    results[itemKey] = runtimeIndexes.itemIndex[itemKey]
                end
            end
        end
    end

    return results, nil, normalizedName
end

local function PrintItemLookup(query)
    local results, itemID, normalizedName = FindItemIndexes(query)
    local count = CountTable(results)

    if itemID then
        BearMinimum.Print("CraftDB item lookup: itemID " .. tostring(itemID) .. " - " .. tostring(count) .. " match(es).")
    else
        BearMinimum.Print("CraftDB item lookup: " .. Trim(query) .. " - " .. tostring(count) .. " match(es).")
    end

    if count == 0 then
        if normalizedName and normalizedName ~= "" then
            BearMinimum.Print("CraftDB: no indexed item name match yet. Open and scan the profession that crafts this item, then try again.")
        else
            BearMinimum.Print("CraftDB: no indexed itemID match yet. Open and scan the profession that crafts this item, then try again.")
        end
        return
    end

    for itemKey, itemEntry in pairs(results) do
        local itemName = Trim(itemEntry.itemName)
        if itemName == "" then
            itemName = ExtractNameFromLink(itemEntry.itemLink) or ("Item " .. tostring(itemKey))
        end

        local characterCount = CountTable(itemEntry.characters)
        BearMinimum.Print("CraftDB item: " .. itemName .. " (" .. tostring(itemKey) .. ") - " .. tostring(characterCount) .. " character(s).")

        if type(itemEntry.characters) == "table" then
            for characterKey, recipeMap in pairs(itemEntry.characters) do
                if type(recipeMap) == "table" then
                    for recipeKey, characterRecipe in pairs(recipeMap) do
                        BearMinimum.Print("CraftDB craft: " .. characterKey .. " / " .. tostring(characterRecipe.professionName or UNKNOWN) .. " / recipe " .. tostring(recipeKey))
                    end
                end
            end
        end
    end
end

CSCD.FindItemIndexes = FindItemIndexes
CSCD.PrintItemLookup = PrintItemLookup

local function AddCrafterLookupResult(results, seen, itemKey, itemEntry, characterKey, recipeKey, characterRecipe)
    if type(characterRecipe) ~= "table" then
        return
    end

    local seenKey = tostring(characterKey) .. "|" .. tostring(recipeKey)
    if seen[seenKey] then
        return
    end

    seen[seenKey] = true

    local itemName = Trim(itemEntry and itemEntry.itemName)
    if itemName == "" or IsGenericItemLabel(itemName) then
        itemName = ExtractNameFromLink(itemEntry and itemEntry.itemLink) or Trim(characterRecipe and characterRecipe.itemName)
    end
    if itemName == "" or IsGenericItemLabel(itemName) then
        itemName = Trim(characterRecipe and characterRecipe.recipeName)
    end
    if itemName == "" then
        itemName = "Item " .. tostring(itemKey)
    end

    local result = {
        itemID = tonumber(itemKey),
        itemName = itemName,
        itemLink = itemEntry and itemEntry.itemLink or nil,
        recipeID = tonumber(recipeKey),
        characterKey = characterKey,
        characterName = characterRecipe.characterName,
        realm = characterRecipe.realm,
        faction = characterRecipe.faction,
        factionName = characterRecipe.factionName,
        professionName = characterRecipe.professionName or UNKNOWN,
        professionKey = characterRecipe.professionKey,
        recipeName = characterRecipe.recipeName,
        recipeLink = characterRecipe.recipeLink,
        learned = characterRecipe.learned ~= false,
        learnedKnown = characterRecipe.learnedKnown == true,
        craftable = characterRecipe.craftable ~= false,
        disabled = characterRecipe.disabled == true,
        supportsQualities = characterRecipe.supportsQualities,
        maxQuality = tonumber(characterRecipe.maxQuality),
        maxRank = CopyScalarTable(characterRecipe.maxRank),
        maxRankCraftable = characterRecipe.maxRankCraftable == true,
        professionSkillLineID = tonumber(characterRecipe.professionSkillLineID),
        concentration = CopyScalarTable(characterRecipe.concentration),
        numAvailable = tonumber(characterRecipe.numAvailable),
        skillLineAbilityID = tonumber(characterRecipe.skillLineAbilityID),
        categoryID = tonumber(characterRecipe.categoryID),
        lastSeen = characterRecipe.lastSeen,
    }
    ApplyMaxRankCraftability(result)
    table.insert(results, result)
end

local function IsCraftabilityMatchUsable(result)
    return type(result) == "table"
        and result.craftable ~= false
        and result.learned ~= false
        and result.disabled ~= true
end

local function GetCrafterResultRequirementScore(result)
    if type(result) ~= "table" then
        return 900000
    end

    if not IsCraftabilityMatchUsable(result) then
        return 800000
    end

    local maxRank = type(result.maxRank) == "table" and result.maxRank or nil
    local method = Trim(maxRank and maxRank.method or "")
    local cost = tonumber(result.concentrationCost or (maxRank and maxRank.concentrationCost)) or 0

    if method == "no_quality" or method == "max_mats" then
        return 0
    end

    if method == "gold_star" then
        return 100000
    end

    if method == "concentration" then
        return 200000 + cost
    end

    if method == "gold_star_concentration" then
        return 300000 + cost
    end

    return 400000
end

local function SortCrafterLookupResults(results)
    local currentCharacterKey = CSCD_GetCurrentCharacterKey()

    table.sort(results, function(a, b)
        local aScore = GetCrafterResultRequirementScore(a)
        local bScore = GetCrafterResultRequirementScore(b)
        if aScore ~= bScore then
            return aScore < bScore
        end

        local aCurrent = a.characterKey == currentCharacterKey
        local bCurrent = b.characterKey == currentCharacterKey
        if aCurrent ~= bCurrent then
            return aCurrent
        end

        if tostring(a.characterKey) ~= tostring(b.characterKey) then
            return tostring(a.characterKey) < tostring(b.characterKey)
        end

        if tostring(a.professionName) ~= tostring(b.professionName) then
            return tostring(a.professionName) < tostring(b.professionName)
        end

        return tonumber(a.recipeID or 0) < tonumber(b.recipeID or 0)
    end)
end

local function GetRecipeEntryDisplayName(recipeEntry, characterRecipe)
    local itemName = GetRecipeItemName(characterRecipe)
    if itemName then
        return itemName
    end

    itemName = GetRecipeItemName(recipeEntry)
    if itemName then
        return itemName
    end

    local recipeName = Trim(characterRecipe and characterRecipe.recipeName)
    if recipeName ~= "" then
        return recipeName
    end

    recipeName = Trim(recipeEntry and recipeEntry.name)
    if recipeName ~= "" then
        return recipeName
    end

    return UNKNOWN
end

local function AddRecipeIndexLookupResult(results, seen, recipeKey, recipeEntry, characterKey, characterRecipe)
    if type(recipeEntry) ~= "table" or type(characterRecipe) ~= "table" then
        return
    end

    local seenKey = tostring(characterKey) .. "|" .. tostring(recipeKey)
    if seen[seenKey] then
        return
    end

    seen[seenKey] = true

    local result = {
        itemID = tonumber(recipeEntry.itemID),
        itemName = GetRecipeEntryDisplayName(recipeEntry, characterRecipe),
        itemLink = characterRecipe.itemLink or recipeEntry.itemLink,
        recipeID = tonumber(recipeKey),
        characterKey = characterKey,
        characterName = characterRecipe.characterName,
        realm = characterRecipe.realm,
        faction = characterRecipe.faction,
        factionName = characterRecipe.factionName,
        professionName = characterRecipe.professionName or UNKNOWN,
        professionKey = characterRecipe.professionKey,
        recipeName = characterRecipe.recipeName or recipeEntry.name,
        recipeLink = characterRecipe.recipeLink or recipeEntry.recipeLink,
        learned = characterRecipe.learned ~= false,
        learnedKnown = characterRecipe.learnedKnown == true,
        craftable = characterRecipe.craftable ~= false,
        disabled = characterRecipe.disabled == true,
        supportsQualities = characterRecipe.supportsQualities,
        maxQuality = tonumber(characterRecipe.maxQuality),
        maxRank = CopyScalarTable(characterRecipe.maxRank),
        maxRankCraftable = characterRecipe.maxRankCraftable == true,
        professionSkillLineID = tonumber(characterRecipe.professionSkillLineID),
        concentration = CopyScalarTable(characterRecipe.concentration),
        numAvailable = tonumber(characterRecipe.numAvailable),
        skillLineAbilityID = tonumber(characterRecipe.skillLineAbilityID),
        categoryID = tonumber(characterRecipe.categoryID),
        lastSeen = characterRecipe.lastSeen or recipeEntry.lastSeen,
        matchedByRecipeName = true,
    }
    ApplyMaxRankCraftability(result)
    table.insert(results, result)
end

local function RecipeEntryMatchesNormalizedName(recipeEntry, normalizedName)
    if type(recipeEntry) ~= "table" or normalizedName == nil or normalizedName == "" then
        return false
    end

    local candidates = {
        recipeEntry.itemName,
        recipeEntry.name,
    }

    for _, candidate in ipairs(candidates) do
        if NormalizeKey(candidate) == normalizedName then
            return true
        end
    end

    if type(recipeEntry.characters) == "table" then
        for _, characterRecipe in pairs(recipeEntry.characters) do
            if type(characterRecipe) == "table" then
                if NormalizeKey(characterRecipe.itemName) == normalizedName or NormalizeKey(characterRecipe.recipeName) == normalizedName then
                    return true
                end
            end
        end
    end

    return false
end

local function AddRecipeNameFallbackResults(db, results, seen, normalizedName)
    if type(db) ~= "table" or type(runtimeIndexes.recipeIndex) ~= "table" or normalizedName == nil or normalizedName == "" then
        return 0
    end

    local recipeMatchCount = 0

    for recipeKey, recipeEntry in pairs(runtimeIndexes.recipeIndex) do
        if RecipeEntryMatchesNormalizedName(recipeEntry, normalizedName) then
            recipeMatchCount = recipeMatchCount + 1

            if type(recipeEntry.characters) == "table" then
                for characterKey, characterRecipe in pairs(recipeEntry.characters) do
                    AddRecipeIndexLookupResult(results, seen, recipeKey, recipeEntry, characterKey, characterRecipe)
                end
            end
        end
    end

    return recipeMatchCount
end

local function NormalizeCraftDBCrafterLookupName(name)
    name = Trim(name):lower()
    local realmFirstName = name:match("^.+%s+%-%s+(.+)$")
    if realmFirstName then
        name = Trim(realmFirstName)
    end
    name = name:match("^([^%-]+)") or name
    return Trim(name)
end

local CRAFTING_PROFESSION_LOOKUP_KEYS = {
    alchemy = true,
    blacksmithing = true,
    enchanting = true,
    engineering = true,
    inscription = true,
    jewelcrafting = true,
    leatherworking = true,
    tailoring = true,
}

local function GetCraftingProfessionLookupKey(professionName)
    local key = NormalizeKey(professionName)
    if key == "" then
        return ""
    end

    for baseKey in pairs(CRAFTING_PROFESSION_LOOKUP_KEYS) do
        if key == baseKey or key:find(baseKey, 1, true) then
            return baseKey
        end
    end

    return ""
end

local function AddFastProfessionMapEntry(map, key, professionName, crafterName)
    key = NormalizeKey(key)
    professionName = Trim(professionName)
    if key == "" or professionName == "" or GetCraftingProfessionLookupKey(professionName) == "" then
        return
    end

    local entry = map[key]
    if not entry then
        entry = { byCrafter = {} }
        map[key] = entry
    end

    local crafterKey = NormalizeCraftDBCrafterLookupName(crafterName)
    if crafterKey ~= "" then
        entry.byCrafter[crafterKey] = professionName
    end

    if not entry.professionName then
        entry.professionName = professionName
    elseif entry.professionName ~= professionName then
        entry.mixed = true
    end
end

local function AddFastProfessionItemIDEntry(map, itemID, professionName, crafterName)
    itemID = tonumber(itemID)
    professionName = Trim(professionName)
    if not itemID or professionName == "" or GetCraftingProfessionLookupKey(professionName) == "" then
        return
    end

    local key = tostring(itemID)
    local entry = map[key]
    if not entry then
        entry = { byCrafter = {} }
        map[key] = entry
    end

    local crafterKey = NormalizeCraftDBCrafterLookupName(crafterName)
    if crafterKey ~= "" then
        entry.byCrafter[crafterKey] = professionName
    end

    if not entry.professionName then
        entry.professionName = professionName
    elseif entry.professionName ~= professionName then
        entry.mixed = true
    end
end

local function ResolveFastProfessionMapEntry(entry, crafterName)
    if type(entry) ~= "table" then
        return ""
    end

    local crafterKey = NormalizeCraftDBCrafterLookupName(crafterName)
    if crafterKey ~= "" and type(entry.byCrafter) == "table" and entry.byCrafter[crafterKey] then
        return entry.byCrafter[crafterKey]
    end

    if not entry.mixed then
        return Trim(entry.professionName)
    end

    return ""
end

local function AddFastProfessionSingleCrafter(cache, crafterName, professionName)
    local crafterKey = NormalizeCraftDBCrafterLookupName(crafterName)
    local professionKey = GetCraftingProfessionLookupKey(professionName)
    if crafterKey == "" or professionKey == "" then
        return
    end

    local entry = cache.singleCrafterProfession[crafterKey]
    if not entry then
        cache.singleCrafterProfession[crafterKey] = { key = professionKey, name = Trim(professionName), mixed = false }
    elseif entry.key ~= professionKey then
        entry.mixed = true
    end
end

local function AddFastProfessionRecipe(cache, characterKey, recipeEntry, characterRecipe)
    if type(characterRecipe) ~= "table" then
        return
    end

    local professionName = Trim(characterRecipe.professionName)
    if professionName == "" or GetCraftingProfessionLookupKey(professionName) == "" then
        return
    end

    local crafterName = characterRecipe.characterName or characterKey
    AddFastProfessionItemIDEntry(cache.byItemID, recipeEntry and recipeEntry.itemID, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, recipeEntry and recipeEntry.itemName, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, recipeEntry and recipeEntry.itemLink, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, recipeEntry and recipeEntry.name, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, recipeEntry and recipeEntry.recipeLink, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, characterRecipe.itemName, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, characterRecipe.itemLink, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, characterRecipe.recipeName, professionName, crafterName)
    AddFastProfessionMapEntry(cache.byName, characterRecipe.recipeLink, professionName, crafterName)
end

local function BuildCraftingProfessionLookupCache()
    local db = GetDB()
    local cache = {
        byItemID = {},
        byName = {},
        singleCrafterProfession = {},
    }

    for characterKey, character in pairs(db.characters or {}) do
        if type(character) == "table" and type(character.professions) == "table" then
            local characterName = Trim(character.name)
            if characterName == "" then
                characterName = tostring(characterKey or "")
            end
            for _, profession in pairs(character.professions) do
                AddFastProfessionSingleCrafter(cache, characterName, profession and profession.name)
                AddFastProfessionSingleCrafter(cache, characterKey, profession and profession.name)
            end
        end
    end

    for crafterKey, entry in pairs(cache.singleCrafterProfession) do
        if type(entry) == "table" then
            cache.singleCrafterProfession[crafterKey] = entry.mixed and "" or Trim(entry.name)
        end
    end

    for _, itemEntry in pairs(runtimeIndexes.itemIndex or {}) do
        if type(itemEntry) == "table" and type(itemEntry.characters) == "table" then
            for characterKey, recipeMap in pairs(itemEntry.characters) do
                if type(recipeMap) == "table" then
                    for _, characterRecipe in pairs(recipeMap) do
                        AddFastProfessionRecipe(cache, characterKey, itemEntry, characterRecipe)
                    end
                end
            end
        end
    end

    for _, recipeEntry in pairs(runtimeIndexes.recipeIndex or {}) do
        if type(recipeEntry) == "table" and type(recipeEntry.characters) == "table" then
            for characterKey, characterRecipe in pairs(recipeEntry.characters) do
                AddFastProfessionRecipe(cache, characterKey, recipeEntry, characterRecipe)
            end
        end
    end

    craftingProfessionLookupCache = cache
    return cache
end

local function GetCraftingProfessionLookupCache()
    return craftingProfessionLookupCache or BuildCraftingProfessionLookupCache()
end

local FindProfessionForItemDirect

local function FindProfessionForItemFast(query, crafterName)
    if craftingProfessionLookupCache then
        local cache = craftingProfessionLookupCache
        local itemID, normalizedName = ParseItemQuery(query)
        local professionName = ""

        if itemID then
            professionName = ResolveFastProfessionMapEntry(cache.byItemID[tostring(itemID)], crafterName)
            if professionName ~= "" then
                return professionName
            end
        end

        if normalizedName and normalizedName ~= "" then
            professionName = ResolveFastProfessionMapEntry(cache.byName[normalizedName], crafterName)
            if professionName ~= "" then
                return professionName
            end
        end

        local crafterKey = NormalizeCraftDBCrafterLookupName(crafterName)
        if crafterKey ~= "" then
            return Trim(cache.singleCrafterProfession[crafterKey])
        end

        return ""
    end

    craftingProfessionFastQueryCache = craftingProfessionFastQueryCache or {}
    local cacheKey = Trim(query) .. "|" .. NormalizeCraftDBCrafterLookupName(crafterName)
    if craftingProfessionFastQueryCache[cacheKey] ~= nil then
        return craftingProfessionFastQueryCache[cacheKey]
    end

    local resolved = FindProfessionForItemDirect and FindProfessionForItemDirect(query, crafterName) or ""
    craftingProfessionFastQueryCache[cacheKey] = resolved
    return resolved
end

local function CraftDBCrafterLookupMatches(characterKey, characterRecipe, target)
    if target == "" then
        return false
    end

    return NormalizeCraftDBCrafterLookupName(characterKey) == target
        or NormalizeCraftDBCrafterLookupName(characterRecipe and characterRecipe.characterName) == target
end

local function FindProfessionInRecipeMap(recipeMap, characterKey, targetCrafter)
    if type(recipeMap) ~= "table" then
        return "", 0
    end

    local fallbackProfession = ""
    local professionCount = 0
    for _, characterRecipe in pairs(recipeMap) do
        if type(characterRecipe) == "table" then
            local profession = Trim(characterRecipe.professionName)
            if profession ~= "" then
                if targetCrafter ~= "" and CraftDBCrafterLookupMatches(characterKey, characterRecipe, targetCrafter) then
                    return profession, 1, true
                end
                if fallbackProfession == "" then
                    fallbackProfession = profession
                end
                professionCount = professionCount + 1
            end
        end
    end

    return fallbackProfession, professionCount, false
end

local function FindSingleCraftingProfessionForCrafter(crafterName)
    local targetCrafter = NormalizeCraftDBCrafterLookupName(crafterName)
    if targetCrafter == "" then
        return ""
    end

    local db = GetDB()
    local found = ""
    for characterKey, character in pairs(db.characters or {}) do
        if type(character) == "table" and type(character.professions) == "table" then
            local characterName = Trim(character.name)
            if NormalizeCraftDBCrafterLookupName(characterKey) == targetCrafter or NormalizeCraftDBCrafterLookupName(characterName) == targetCrafter then
                for _, profession in pairs(character.professions) do
                    local professionName = Trim(profession and profession.name)
                    if GetCraftingProfessionLookupKey(professionName) ~= "" then
                        if found ~= "" and found ~= professionName then
                            return ""
                        end
                        found = professionName
                    end
                end
            end
        end
    end

    return found
end

FindProfessionForItemDirect = function(query, crafterName)
    local db = GetDB()
    local itemID, normalizedName = ParseItemQuery(query)
    local itemEntries = {}

    if itemID and type(runtimeIndexes.itemIndex) == "table" then
        local itemEntry = runtimeIndexes.itemIndex[tostring(itemID)]
        if itemEntry then
            itemEntries[tostring(itemID)] = itemEntry
        end
    elseif normalizedName and normalizedName ~= "" and type(runtimeIndexes.itemNameIndex) == "table" and next(runtimeIndexes.itemNameIndex) then
        local nameEntry = runtimeIndexes.itemNameIndex[normalizedName]
        if type(nameEntry) == "table" and type(nameEntry.itemIDs) == "table" then
            for itemKey in pairs(nameEntry.itemIDs) do
                if runtimeIndexes.itemIndex and runtimeIndexes.itemIndex[itemKey] then
                    itemEntries[itemKey] = runtimeIndexes.itemIndex[itemKey]
                end
            end
        end
    end

    local targetCrafter = NormalizeCraftDBCrafterLookupName(crafterName)
    local fallbackProfession = ""
    local fallbackCount = 0
    for _, itemEntry in pairs(itemEntries) do
        if type(itemEntry) == "table" and type(itemEntry.characters) == "table" then
            for characterKey, recipeMap in pairs(itemEntry.characters) do
                local profession, count, matchedTarget = FindProfessionInRecipeMap(recipeMap, characterKey, targetCrafter)
                if profession ~= "" and matchedTarget then
                    return profession
                end
                if profession ~= "" and fallbackProfession == "" then
                    fallbackProfession = profession
                end
                fallbackCount = fallbackCount + (tonumber(count) or 0)
            end
        end
    end

    if fallbackProfession ~= "" and fallbackCount == 1 then
        return fallbackProfession
    end

    return FindSingleCraftingProfessionForCrafter(crafterName)
end

local function FindProfessionForItem(query, crafterName)
    local db = GetDB()
    local itemEntries, _, normalizedName = FindItemIndexes(query)
    local targetCrafter = NormalizeCraftDBCrafterLookupName(crafterName)
    local fallbackProfession = ""
    local fallbackCount = 0

    for _, itemEntry in pairs(itemEntries) do
        if type(itemEntry) == "table" and type(itemEntry.characters) == "table" then
            for characterKey, recipeMap in pairs(itemEntry.characters) do
                local profession, count, matchedTarget = FindProfessionInRecipeMap(recipeMap, characterKey, targetCrafter)
                if profession ~= "" and matchedTarget then
                    return profession
                end
                if profession ~= "" and fallbackProfession == "" then
                    fallbackProfession = profession
                end
                fallbackCount = fallbackCount + (tonumber(count) or 0)
            end
        end
    end

    if fallbackProfession ~= "" and fallbackCount == 1 then
        return fallbackProfession
    end

    if CountTable(itemEntries) > 0 or normalizedName == nil or normalizedName == "" or type(runtimeIndexes.recipeIndex) ~= "table" then
        return ""
    end

    fallbackProfession = ""
    fallbackCount = 0
    for _, recipeEntry in pairs(runtimeIndexes.recipeIndex) do
        if RecipeEntryMatchesNormalizedName(recipeEntry, normalizedName) and type(recipeEntry.characters) == "table" then
            for characterKey, characterRecipe in pairs(recipeEntry.characters) do
                if type(characterRecipe) == "table" then
                    local profession = Trim(characterRecipe.professionName)
                    if profession ~= "" then
                        if targetCrafter ~= "" and CraftDBCrafterLookupMatches(characterKey, characterRecipe, targetCrafter) then
                            return profession
                        end
                        if fallbackProfession == "" then
                            fallbackProfession = profession
                        end
                        fallbackCount = fallbackCount + 1
                    end
                end
            end
        end
    end

    if fallbackCount == 1 then
        return fallbackProfession
    end
    return ""
end

local function FindCraftersForItem(query)
    EnsureRuntimeIndexesReady()
    local db = GetDB()
    local itemEntries, itemID, normalizedName = FindItemIndexes(query)
    local results = {}
    local seen = {}

    for itemKey, itemEntry in pairs(itemEntries) do
        if type(itemEntry) == "table" and type(itemEntry.characters) == "table" then
            for characterKey, recipeMap in pairs(itemEntry.characters) do
                if type(recipeMap) == "table" then
                    for recipeKey, characterRecipe in pairs(recipeMap) do
                        AddCrafterLookupResult(results, seen, itemKey, itemEntry, characterKey, recipeKey, characterRecipe)
                    end
                end
            end
        end
    end

    local recipeNameMatches = 0
    if CountTable(itemEntries) == 0 then
        recipeNameMatches = AddRecipeNameFallbackResults(db, results, seen, normalizedName)
    end

    SortCrafterLookupResults(results)

    return results, {
        query = Trim(query),
        itemID = itemID,
        normalizedName = normalizedName,
        itemMatches = CountTable(itemEntries),
        recipeNameMatches = recipeNameMatches,
    }
end

-- Canonical read-only craftability resolution shared by BearMinimum consumers.
-- The short cache prevents repeated stored-index scans; UI modules own presentation.
local CRAFTABILITY_RESOLUTION_CACHE_SECONDS = 3
local CRAFTABILITY_RESOLUTION_CACHE_LIMIT = 40
local craftabilityResolutionCache = {}
local craftabilityResolutionCacheOrder = {}

InvalidateCraftabilityResolutionCache = function()
    craftabilityResolutionCache = {}
    craftabilityResolutionCacheOrder = {}
end

local function GetCraftabilityCacheNow()
    return GetTime and GetTime() or (time and time() or 0)
end

local function CopyCraftabilityValue(value, depth)
    if type(value) ~= "table" then
        return value
    end

    depth = (tonumber(depth) or 0) + 1
    if depth > 4 then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = CopyCraftabilityValue(child, depth)
    end
    return copy
end

local function BuildCraftabilityCacheKey(itemQuery, currentCharacterKey)
    itemQuery = Trim(itemQuery)
    if itemQuery == "" then
        return ""
    end

    local itemID, normalizedName = ParseItemQuery(itemQuery)
    local queryKey
    if itemID then
        queryKey = "item:" .. tostring(itemID)
    else
        normalizedName = normalizedName or NormalizeKey(itemQuery)
        queryKey = "name:" .. tostring(normalizedName or "")
    end

    return tostring(currentCharacterKey or "") .. "|" .. queryKey
end

local function GetCachedCraftabilityResolution(cacheKey)
    local cached = craftabilityResolutionCache[cacheKey]
    if not cached then
        return nil
    end

    local now = GetCraftabilityCacheNow()
    if now > 0 and cached.createdAt and (now - cached.createdAt) > CRAFTABILITY_RESOLUTION_CACHE_SECONDS then
        craftabilityResolutionCache[cacheKey] = nil
        return nil
    end

    return CopyCraftabilityValue(cached.resolution, 0)
end

local function StoreCachedCraftabilityResolution(cacheKey, resolution)
    if cacheKey == "" or type(resolution) ~= "table" then
        return
    end

    if not craftabilityResolutionCache[cacheKey] then
        table.insert(craftabilityResolutionCacheOrder, cacheKey)
    end

    craftabilityResolutionCache[cacheKey] = {
        createdAt = GetCraftabilityCacheNow(),
        resolution = CopyCraftabilityValue(resolution, 0),
    }

    while #craftabilityResolutionCacheOrder > CRAFTABILITY_RESOLUTION_CACHE_LIMIT do
        local oldKey = table.remove(craftabilityResolutionCacheOrder, 1)
        if oldKey then
            craftabilityResolutionCache[oldKey] = nil
        end
    end
end

local function CopyCraftabilityResult(result)
    local copy = {}
    if type(result) ~= "table" then
        return copy
    end

    for key, value in pairs(result) do
        copy[key] = value
    end
    return copy
end

local function GetCraftabilityMethodRank(result)
    if type(result) ~= "table" then
        return 900000
    end

    if not IsCraftabilityMatchUsable(result) then
        return 800000
    end

    local maxRank = type(result.maxRank) == "table" and result.maxRank or nil
    local method = Trim(maxRank and maxRank.method or "")
    local reason = Trim(result.maxRankReason or (maxRank and maxRank.reason) or ""):lower()
    local cost = tonumber(result.concentrationCost or (maxRank and maxRank.concentrationCost)) or 0

    if method == "no_quality" or method == "max_mats" then
        return 0
    end
    if method == "gold_star" then
        return 100000
    end
    if method == "concentration" then
        return 200000 + cost
    end
    if method == "gold_star_concentration" then
        return 300000 + cost
    end

    if result.maxRankCraftable == true then
        if reason:find("concentration", 1, true) then
            return (reason:find("gold star", 1, true) and 300000 or 200000) + cost
        end
        if reason:find("gold star", 1, true) then
            return 100000
        end
        if reason:find("max%-quality mats") or reason:find("max quality mats") or reason:find("max mats") then
            return 0
        end
        return 400000
    end

    return 800000
end

local function GetCraftabilityPriority(result, currentCharacterKey)
    if type(result) ~= "table" then
        return 900000
    end

    local priority = GetCraftabilityMethodRank(result)
    if priority < 800000 then
        if result.characterKey ~= currentCharacterKey then
            priority = priority + 1000
        end
        return priority
    end

    if result.characterKey == currentCharacterKey then
        return priority + 1000
    end
    return priority + 2000
end

local function ResolveCraftabilityForItem(itemQuery)
    itemQuery = Trim(itemQuery)
    local currentCharacterKey = CSCD_GetCurrentCharacterKey()
    local cacheKey = BuildCraftabilityCacheKey(itemQuery, currentCharacterKey)
    local cachedResolution = cacheKey ~= "" and GetCachedCraftabilityResolution(cacheKey) or nil
    if cachedResolution then
        return cachedResolution
    end

    local resolution = {
        query = itemQuery,
        status = "no_query",
        hasMatches = false,
        itemMatches = 0,
        crafterCount = 0,
        currentCharacterCount = 0,
        altCount = 0,
        matches = {},
        bestMatch = nil,
        bestMatchType = nil,
    }

    if itemQuery == "" then
        return resolution
    end

    local results, meta = FindCraftersForItem(itemQuery)
    resolution.status = "not_found"
    resolution.itemMatches = tonumber(meta and meta.itemMatches) or 0
    resolution.recipeNameMatches = tonumber(meta and meta.recipeNameMatches) or 0

    local bestMatch
    local bestPriority = 900000
    for _, result in ipairs(results or {}) do
        local match = CopyCraftabilityResult(result)
        match.isCurrentCharacter = currentCharacterKey ~= nil and match.characterKey == currentCharacterKey
        if match.isCurrentCharacter then
            resolution.currentCharacterCount = resolution.currentCharacterCount + 1
        else
            resolution.altCount = resolution.altCount + 1
        end
        table.insert(resolution.matches, match)

        local priority = GetCraftabilityPriority(match, currentCharacterKey)
        if not bestMatch or priority < bestPriority then
            bestMatch = match
            bestPriority = priority
        end
    end

    resolution.crafterCount = #resolution.matches
    resolution.hasMatches = resolution.crafterCount > 0
    if not resolution.hasMatches then
        StoreCachedCraftabilityResolution(cacheKey, resolution)
        return CopyCraftabilityValue(resolution, 0)
    end

    resolution.bestMatch = bestMatch
    resolution.bestPriority = bestPriority
    if bestMatch then
        if bestMatch.isCurrentCharacter then
            resolution.bestMatchType = "current_character"
            resolution.status = "current_character"
        else
            resolution.bestMatchType = "alt"
            resolution.status = "alt"
        end
    end

    StoreCachedCraftabilityResolution(cacheKey, resolution)
    return CopyCraftabilityValue(resolution, 0)
end

local function PrintCraftabilityLookup(query)
    local results, meta = FindCraftersForItem(query)
    local itemMatchCount = meta and meta.itemMatches or 0
    local recipeNameMatchCount = meta and meta.recipeNameMatches or 0
    local crafterCount = #results

    BearMinimum.Print("CraftDB can lookup: " .. Trim(query) .. " - " .. tostring(crafterCount) .. " crafter(s), " .. tostring(itemMatchCount) .. " item match(es), " .. tostring(recipeNameMatchCount) .. " recipe-name match(es).")

    if crafterCount == 0 then
        BearMinimum.Print("CraftDB: no stored crafter match yet. Open and scan the profession that crafts this item, then try again.")
        return
    end

    local currentCharacterKey = CSCD_GetCurrentCharacterKey()
    for _, result in ipairs(results) do
        local characterLabel = tostring(result.characterKey)
        local locationLabel = result.characterKey == currentCharacterKey and "current character" or "alt"
        local craftableLabel = result.craftable and "craftable" or "not currently craftable"
        local learnedLabel = result.learnedKnown and (result.learned and "known" or "not known") or "learned state unknown"

        local factionLabel = Trim(result.factionName or result.faction)
        if factionLabel ~= "" then
            locationLabel = locationLabel .. ", " .. factionLabel
        end
        local matchSourceLabel = result.matchedByRecipeName and " / recipe-name fallback" or ""

        BearMinimum.Print("CraftDB can: " .. characterLabel .. " (" .. locationLabel .. ") / " .. tostring(result.professionName or UNKNOWN) .. " / " .. tostring(result.itemName or UNKNOWN) .. " / recipe " .. tostring(result.recipeID or UNKNOWN) .. " / " .. craftableLabel .. " / " .. learnedLabel .. matchSourceLabel .. ".")
    end
end

CSCD.FindCraftersForItem = FindCraftersForItem
CSCD.ResolveCraftabilityForItem = ResolveCraftabilityForItem
CSCD.InvalidateCraftabilityResolutionCache = InvalidateCraftabilityResolutionCache
CSCD.IsCraftabilityMatchUsable = IsCraftabilityMatchUsable
CSCD.FindProfessionForItem = FindProfessionForItem
CSCD.FindProfessionForItemFast = FindProfessionForItemFast
CSCD.PrewarmProfessionLookupCache = GetCraftingProfessionLookupCache
CSCD.PrintCraftabilityLookup = PrintCraftabilityLookup

local COS_SKIPPED_ANALYTICS_PROFESSIONS = {
    ["archaeology"] = true,
    ["cooking"] = true,
    ["fishing"] = true,
    ["herbalism"] = true,
    ["mining"] = true,
    ["skinning"] = true,
}

local COS_PROFESSION_SORT_ORDER = {
    alchemy = 1,
    blacksmithing = 2,
    enchanting = 3,
    engineering = 4,
    inscription = 5,
    jewelcrafting = 6,
    leatherworking = 7,
    tailoring = 8,
}

function CSCD.GetStoredCraftingProfessionRows()
    local db = GetDB()
    local rows = {}
    local byKey = {}

    for characterKey, character in pairs(db.characters or {}) do
        if type(character and character.professions) == "table" then
            local characterName = Trim(character.name)
            if characterName == "" then
                characterName = tostring(characterKey or "")
            end

            for _, profession in pairs(character.professions) do
                local professionName = Trim(profession and profession.name)
                local professionKey = NormalizeKey(professionName)
                local baseProfessionKey = professionKey
                for knownKey in pairs(COS_PROFESSION_SORT_ORDER) do
                    if professionKey == knownKey or professionKey:find(knownKey, 1, true) then
                        baseProfessionKey = knownKey
                        break
                    end
                end
                if baseProfessionKey ~= "" and not COS_SKIPPED_ANALYTICS_PROFESSIONS[baseProfessionKey] then
                    local row = byKey[baseProfessionKey]
                    if not row then
                        row = {
                            professionName = professionName,
                            professionKey = baseProfessionKey,
                            skillLineID = profession.skillLineID,
                            professionSkillLineID = profession.skillLineID,
                            crafterCount = 0,
                            recipeCount = 0,
                            crafters = {},
                        }
                        byKey[baseProfessionKey] = row
                        rows[#rows + 1] = row
                    elseif not row.skillLineID and profession.skillLineID then
                        row.skillLineID = profession.skillLineID
                        row.professionSkillLineID = profession.skillLineID
                    end

                    row.crafterCount = row.crafterCount + 1
                    row.recipeCount = row.recipeCount + (tonumber(profession.recipeCount) or CountTable(profession.recipes))
                    row.crafters[#row.crafters + 1] = characterName
                end
            end
        end
    end

    table.sort(rows, function(a, b)
        local orderA = COS_PROFESSION_SORT_ORDER[a.professionKey or ""] or 99
        local orderB = COS_PROFESSION_SORT_ORDER[b.professionKey or ""] or 99
        if orderA ~= orderB then
            return orderA < orderB
        end
        return tostring(a.professionName or "") < tostring(b.professionName or "")
    end)

    return rows
end

local function FormatKnownState(result)
    if not result.learnedKnown then
        return "learned state unknown"
    end

    return result.learned and "known" or "not known"
end

local function FormatCraftableState(result)
    if result.disabled then
        return "disabled"
    end

    return result.craftable and "craftable" or "not currently craftable"
end

local function FormatQualityState(result)
    if result.supportsQualities == true then
        if result.maxQuality then
            return "qualities supported, max quality " .. tostring(result.maxQuality)
        end

        return "qualities supported"
    end

    if result.supportsQualities == false then
        return "no quality tiers stored"
    end

    return "quality support unknown"
end

local function PrintCraftabilityDetails(query)
    local results, meta = FindCraftersForItem(query)
    local itemMatchCount = meta and meta.itemMatches or 0
    local recipeNameMatchCount = meta and meta.recipeNameMatches or 0
    local crafterCount = #results

    BearMinimum.Print("CraftDB detail lookup: " .. Trim(query) .. " - " .. tostring(crafterCount) .. " crafter(s), " .. tostring(itemMatchCount) .. " item match(es), " .. tostring(recipeNameMatchCount) .. " recipe-name match(es).")

    if crafterCount == 0 then
        BearMinimum.Print("CraftDB: no stored detail match yet. Open and scan the profession that crafts this item, then try again.")
        return
    end

    local currentCharacterKey = CSCD_GetCurrentCharacterKey()
    for _, result in ipairs(results) do
        local locationLabel = result.characterKey == currentCharacterKey and "current character" or "alt"
        local recipeName = Trim(result.recipeName)
        if recipeName == "" then
            recipeName = "Recipe " .. tostring(result.recipeID or UNKNOWN)
        end

        local factionLabel = Trim(result.factionName or result.faction)
        if factionLabel ~= "" then
            locationLabel = locationLabel .. ", " .. factionLabel
        end
        local matchSourceLabel = result.matchedByRecipeName and " / recipe-name fallback" or ""

        BearMinimum.Print("CraftDB detail: " .. tostring(result.characterKey) .. " (" .. locationLabel .. ") / " .. tostring(result.professionName or UNKNOWN) .. " / " .. tostring(result.itemName or UNKNOWN) .. matchSourceLabel .. ".")
        BearMinimum.Print("CraftDB detail recipe: " .. recipeName .. " / recipe " .. tostring(result.recipeID or UNKNOWN) .. " / " .. FormatCraftableState(result) .. " / " .. FormatKnownState(result) .. ".")
        BearMinimum.Print("CraftDB detail quality: " .. FormatQualityState(result) .. ".")
        if type(result.maxRank) == "table" then
            local reason = Trim(result.maxRankReason or result.maxRank.reason)
            if reason == "" then reason = result.maxRankCraftable and "max-rank ready" or "max-rank blocked" end
            local extra = ""
            if result.maxRank.needsGoldStar == true then extra = extra .. " / needs Gold Star" end
            if result.maxRank.needsConcentration == true then
                extra = extra .. " / needs " .. tostring(result.maxRank.concentrationCost or "?") .. " concentration"
                if result.concentrationAvailable ~= nil then
                    extra = extra .. " / available " .. tostring(math.floor((tonumber(result.concentrationAvailable) or 0) + 0.0001))
                end
            end
            BearMinimum.Print("CraftDB detail max-rank: " .. (result.maxRankCraftable and "ready" or "blocked") .. " / " .. reason .. extra .. ".")
        elseif result.supportsQualities == true and (tonumber(result.maxQuality) or 1) > 1 then
            BearMinimum.Print("CraftDB detail max-rank: unknown / no stored max-rank scan for this crafter; open this profession table with the current build and wait 2 seconds.")
        end

        if result.numAvailable ~= nil then
            BearMinimum.Print("CraftDB detail availability: currently available craft count " .. tostring(result.numAvailable) .. ".")
        end
    end
end

CSCD.PrintCraftabilityDetails = PrintCraftabilityDetails

local function SortedKeys(tbl)
    local keys = {}

    if type(tbl) ~= "table" then
        return keys
    end

    for key in pairs(tbl) do
        table.insert(keys, key)
    end

    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)

    return keys
end

local function PrintCraftDatabaseSummary()
    local db = GetDB()
    local character, characterKey = GetCurrentCharacterRecord()
    local characterCount = CountTable(db.characters)
    local recipeCount = CountTable(runtimeIndexes.recipeIndex)
    local itemCount = CountTable(runtimeIndexes.itemIndex)
    local currentProfessionCount = CountTable(character.professions)

    BearMinimum.Print("CraftDB: " .. characterCount .. " character(s), " .. currentProfessionCount .. " profession(s) on this character, " .. recipeCount .. " indexed recipe(s), " .. itemCount .. " indexed item(s).")
    BearMinimum.Print("CraftDB current character: " .. characterKey)

    if currentProfessionCount == 0 then
        BearMinimum.Print("CraftDB: no professions found for this character yet.")
        return
    end

    for _, professionKey in ipairs(SortedKeys(character.professions)) do
        local profession = character.professions[professionKey]
        local professionName = profession.name or professionKey
        local recipes = tonumber(profession.recipeCount) or CountTable(profession.recipes)
        BearMinimum.Print("CraftDB profession: " .. professionName .. " - " .. recipes .. " learned/open recipe(s) captured.")
    end
end

local function PrintCraftDatabaseCharacters()
    local db = GetDB()
    local characterKeys = SortedKeys(db.characters)

    BearMinimum.Print("CraftDB characters: " .. tostring(#characterKeys) .. " stored character(s).")

    if #characterKeys == 0 then
        BearMinimum.Print("CraftDB: no stored characters yet.")
        return
    end

    for _, characterKey in ipairs(characterKeys) do
        local character = db.characters[characterKey]
        local professionCount = CountTable(character and character.professions)
        local recipeTotal = 0

        if type(character and character.professions) == "table" then
            for _, profession in pairs(character.professions) do
                recipeTotal = recipeTotal + (tonumber(profession.recipeCount) or CountTable(profession.recipes))
            end
        end

        local factionLabel = Trim(character and (character.factionName or character.faction))
        if factionLabel ~= "" then
            factionLabel = " / " .. factionLabel
        end

        BearMinimum.Print("CraftDB character: " .. tostring(characterKey) .. factionLabel .. " - " .. tostring(professionCount) .. " profession(s), " .. tostring(recipeTotal) .. " learned/open recipe(s).")

        if type(character and character.professions) == "table" then
            for _, professionKey in ipairs(SortedKeys(character.professions)) do
                local profession = character.professions[professionKey]
                local professionName = profession.name or professionKey
                local recipes = tonumber(profession.recipeCount) or CountTable(profession.recipes)
                BearMinimum.Print("CraftDB character profession: " .. tostring(characterKey) .. " / " .. tostring(professionName) .. " - " .. tostring(recipes) .. " learned/open recipe(s).")
            end
        end
    end
end

local function PrintCraftDatabaseCharacterSearch(query)
    local db = GetDB()
    local normalizedQuery = NormalizeKey(query)

    if normalizedQuery == "" then
        BearMinimum.Print("CraftDB: usage is /craftdb char <character name>")
        return
    end

    local matches = {}

    if type(db.characters) == "table" then
        for characterKey, character in pairs(db.characters) do
            local keyMatch = NormalizeKey(characterKey):find(normalizedQuery, 1, true) ~= nil
            local nameMatch = NormalizeKey(character and character.name):find(normalizedQuery, 1, true) ~= nil

            if keyMatch or nameMatch then
                table.insert(matches, characterKey)
            end
        end
    end

    table.sort(matches, function(a, b) return tostring(a) < tostring(b) end)

    BearMinimum.Print("CraftDB character lookup: " .. Trim(query) .. " - " .. tostring(#matches) .. " match(es).")

    if #matches == 0 then
        BearMinimum.Print("CraftDB: no stored character match. Log into that character once, open professions, then scan again.")
        return
    end

    for _, characterKey in ipairs(matches) do
        local character = db.characters[characterKey]
        local professionCount = CountTable(character and character.professions)
        local recipeTotal = 0
        local factionLabel = Trim(character and (character.factionName or character.faction))
        if factionLabel ~= "" then
            factionLabel = " / " .. factionLabel
        end

        if type(character and character.professions) == "table" then
            for _, profession in pairs(character.professions) do
                recipeTotal = recipeTotal + (tonumber(profession.recipeCount) or CountTable(profession.recipes))
            end
        end

        BearMinimum.Print("CraftDB character: " .. tostring(characterKey) .. factionLabel .. " - " .. tostring(professionCount) .. " profession(s), " .. tostring(recipeTotal) .. " learned/open recipe(s).")

        if type(character and character.professions) == "table" then
            for _, professionKey in ipairs(SortedKeys(character.professions)) do
                local profession = character.professions[professionKey]
                local professionName = profession.name or professionKey
                local recipes = tonumber(profession.recipeCount) or CountTable(profession.recipes)
                BearMinimum.Print("CraftDB character profession: " .. tostring(characterKey) .. " / " .. tostring(professionName) .. " - " .. tostring(recipes) .. " learned/open recipe(s).")
            end
        end
    end
end



local function GetBearMinimumVersion()
    local version = "unknown"
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        version = C_AddOns.GetAddOnMetadata("BearMinimum", "Version") or version
    end
    return version
end

local function PrintBearMinimumVersionInfo()
    local version = GetBearMinimumVersion()
    BearMinimum.Print("BearMinimum version: " .. tostring(version) .. ".")
    BearMinimum.Print("BearMinimum quick check: /bearminimum diag.")
    BearMinimum.Print("BearMinimum help: /bearminimum for normal commands.")
end

local function PrintBearMinimumHealth()
    local version = GetBearMinimumVersion()

    BearMinimum.Print("BearMinimum health: version " .. tostring(version) .. ".")

    local db = GetDB()
    local characterCount = CountTable(db.characters)
    local recipeCount = CountTable(runtimeIndexes.recipeIndex)
    local itemCount = CountTable(runtimeIndexes.itemIndex)
    local professionCount = 0

    if type(db.characters) == "table" then
        for _, character in pairs(db.characters) do
            professionCount = professionCount + CountTable(character and character.professions)
        end
    end

    BearMinimum.Print("BearMinimum health CraftDB: " .. tostring(characterCount) .. " character(s), " .. tostring(professionCount) .. " stored profession(s), " .. tostring(recipeCount) .. " indexed recipe(s), " .. tostring(itemCount) .. " indexed item(s).")

    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if type(profile) == "table" then
        local enabledText = profile.enabled and "enabled" or "disabled"
        local channelNames = {}
        if type(profile.channels) == "table" then
            for _, channelName in ipairs(COS_ChannelNames or {}) do
                if profile.channels[channelName] then
                    table.insert(channelNames, channelName)
                end
            end
        end
        local channelText = #channelNames > 0 and table.concat(channelNames, ", ") or "no monitored channels"
        local recentLeadCount = type(profile.matchedMessages) == "table" and #profile.matchedMessages or 0
        local readyAlertCount = CountTable(profile.readyCraftAlerts)
        local stats = type(profile.craftRequestStats) == "table" and profile.craftRequestStats or {}
        local analyticsCount = tonumber(stats.totalScans) or 0
        local classCacheCount = CountTable(profile.classCache)

        BearMinimum.Print("BearMinimum health OrderScout: " .. enabledText .. "; channels: " .. channelText .. ".")
        BearMinimum.Print("BearMinimum health activity: " .. tostring(recentLeadCount) .. " stored lead(s), " .. tostring(readyAlertCount) .. " ready alert task(s), " .. tostring(analyticsCount) .. " analytics request(s), " .. tostring(classCacheCount) .. " cached class name(s).")
    else
        BearMinimum.Print("BearMinimum health OrderScout: profile unavailable.")
    end

    if COS_IsSmartCraftAutoReplyEnabled then
        BearMinimum.Print("BearMinimum health Smart Craft: click-to-send " .. (COS_IsSmartCraftAutoReplyEnabled() and "enabled" or "disabled") .. ".")
    else
        BearMinimum.Print("BearMinimum health Smart Craft: status unavailable.")
    end

    if COS_GetAnalyticsData then
        local analytics = COS_GetAnalyticsData(3) or {}
        local summary = type(analytics.summary) == "table" and analytics.summary or {}
        BearMinimum.Print("BearMinimum health Analytics: " .. Trim(summary.dataStatus or "Collecting signal") .. " - " .. Trim(summary.topAction or "Collect more OrderScout data") .. ".")
    else
        BearMinimum.Print("BearMinimum health Analytics: unavailable.")
    end

    local moduleKeys = {}
    if BearMinimum and type(BearMinimum.modules) == "table" then
        for key in pairs(BearMinimum.modules) do
            table.insert(moduleKeys, tostring(key))
        end
    end
    table.sort(moduleKeys)
    BearMinimum.Print("BearMinimum health modules: " .. (#moduleKeys > 0 and table.concat(moduleKeys, ", ") or "none registered") .. ".")
end




local CRAFTDB_KNOWN_COMMANDS = {
    "scan", "refresh", "rebuild", "help", "commands", "?", "h",
    "version", "about", "info",
    "health", "status", "diagnostics", "diag",
    "analytics", "stats",
    "ready", "alerts", "readyalerts", "craftalerts",
    "char", "character", "chars", "characters",
    "item", "can", "detail", "suggest", "reply", "vars", "render", "leadrender",
    "brisk", "briskreply", "replytemplate", "briskset", "setbrisk", "activebrisk",
    "briskactive", "activebriskreply", "briskcurrent", "briskclear", "clearbrisk", "briskunset",
    "smart", "smarton", "smartoff", "smartguard", "smartthrottle",
    "smartset", "setsmart", "smartassign", "smartclear", "clearsmart", "smartunset",
    "leadrole", "leadtype", "leaddecision", "leadwhisper", "whisperpreview", "replypreview", "whisper",
    "leadbrisk", "leadbriskreply", "leadreplytemplate", "leads",
}

local function CraftDBCommandEditDistance(a, b)
    a = tostring(a or "")
    b = tostring(b or "")

    if a == b then
        return 0
    end

    local aLen = #a
    local bLen = #b

    if aLen == 0 then
        return bLen
    end
    if bLen == 0 then
        return aLen
    end

    local previous = {}
    for j = 0, bLen do
        previous[j] = j
    end

    for i = 1, aLen do
        local current = { [0] = i }
        local aChar = a:sub(i, i)

        for j = 1, bLen do
            local cost = aChar == b:sub(j, j) and 0 or 1
            current[j] = math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
        end

        previous = current
    end

    return previous[bLen]
end

local function FindCraftDBCommandSuggestion(cmd)
    cmd = Trim(cmd):lower()
    if cmd == "" then
        return nil
    end

    local bestCommand = nil
    local bestScore = nil

    for _, knownCommand in ipairs(CRAFTDB_KNOWN_COMMANDS) do
        local score = CraftDBCommandEditDistance(cmd, knownCommand)

        if #cmd >= 3 and knownCommand:sub(1, #cmd) == cmd then
            score = 0
        end

        if not bestScore or score < bestScore then
            bestScore = score
            bestCommand = knownCommand
        end
    end

    local threshold = 2
    if #cmd <= 3 then
        threshold = 1
    elseif #cmd >= 9 then
        threshold = 3
    end

    if bestCommand and bestScore and bestScore <= threshold then
        return bestCommand
    end

    return nil
end

local CRAFTDB_HELP_TOPICS = {
    { key = "normal", aliases = { "normal", "common", "compact", "short" } },
    { key = "test", aliases = { "test", "tests", "testing", "diagnostic", "diagnostics" } },
    { key = "analytics", aliases = { "analytics", "gold", "goldmaking" } },
    { key = "database", aliases = { "database", "db", "craftdb", "coverage", "scan", "scanning" } },
    { key = "smart", aliases = { "smart", "brisk", "briskreply", "reply", "replies" } },
    { key = "topics", aliases = { "topic", "topics", "list" } },
    { key = "all", aliases = { "all", "full", "verbose", "everything" } },
}

local function FindCraftDBHelpTopicSuggestion(topic)
    topic = Trim(topic):lower()
    if topic == "" then
        return nil
    end

    local bestTopic = nil
    local bestScore = nil

    for _, entry in ipairs(CRAFTDB_HELP_TOPICS) do
        for _, alias in ipairs(entry.aliases or {}) do
            local score = CraftDBCommandEditDistance(topic, alias)
            if #topic >= 3 and alias:sub(1, #topic) == topic then
                score = 0
            end
            if not bestScore or score < bestScore then
                bestScore = score
                bestTopic = entry.key
            end
        end
    end

    local threshold = 2
    if #topic <= 3 then
        threshold = 1
    elseif #topic >= 9 then
        threshold = 3
    end

    if bestTopic and bestScore and bestScore <= threshold then
        return bestTopic
    end

    return nil
end

local function PrintCraftDBHelpCompact()
    BearMinimum.Print("CraftDB commands (normal gameplay is automatic):")
    BearMinimum.Print("/bearminimum diag - run the master BearMinimum diagnostic")
    BearMinimum.Print("/bearminimum diag <sample message> - test OrderScout/CraftDB/Smart Craft routing without sending")
    BearMinimum.Print("/craftdb version - show addon version")
    BearMinimum.Print("/craftdb analytics [limit] - Analytics summary")
    BearMinimum.Print("/craftdb scan - scan the currently open profession window")
    BearMinimum.Print("/craftdb item|can|detail <item> - inspect stored crafter coverage")
    BearMinimum.Print("/craftdb chars or char <name> - inspect stored characters")
    BearMinimum.Print("/craftdb help topics - show focused help topics")
    BearMinimum.Print("/craftdb help all - show every diagnostic command")
    BearMinimum.Print("/craftdb ? - show this compact help list")
end

local function PrintCraftDBHelpTopics()
    BearMinimum.Print("CraftDB help topics:")
    BearMinimum.Print("/craftdb help normal - compact common command list")
    BearMinimum.Print("/craftdb help analytics - Analytics commands")
    BearMinimum.Print("/craftdb help database - scan and crafter-coverage commands")
    BearMinimum.Print("/craftdb help smart - Smart Craft and BriskReply diagnostics")
    BearMinimum.Print("/craftdb help all - every diagnostic command")
end


local function PrintCraftDBHelpAnalytics()
    BearMinimum.Print("CraftDB Analytics commands:")
    BearMinimum.Print("/craftdb analytics [limit] - print top requested items and profession demand")
    BearMinimum.Print("/craftdb health - include Analytics status and top action in the health summary")
    BearMinimum.Print("OrderScout > Analytics - open the read-only guidance tab in the BearMinimum window")
end

local function PrintCraftDBHelpDatabase()
    BearMinimum.Print("CraftDB scan and coverage commands:")
    BearMinimum.Print("/craftdb - show stored character/profession/recipe/item counts")
    BearMinimum.Print("/craftdb scan - scan the currently open profession window")
    BearMinimum.Print("/craftdb refresh - rebuild account indexes from stored snapshots")
    BearMinimum.Print("/craftdb chars - show all stored characters and professions")
    BearMinimum.Print("/craftdb char <character name> - inspect one stored character")
    BearMinimum.Print("/craftdb item <item> - show stored crafters for an indexed item")
    BearMinimum.Print("/craftdb can <item> - summarize whether a stored character can craft an indexed item")
    BearMinimum.Print("/craftdb detail <item> - show stored recipe/crafter detail for an indexed item")
end

local function PrintCraftDBHelpSmart()
    BearMinimum.Print("CraftDB Smart Craft / BriskReply diagnostics:")
    BearMinimum.Print("/craftdb smart - show Smart Craft Reply Assist template assignments")
    BearMinimum.Print("/craftdb smarton | smartoff - enable or disable Smart Craft Reply Assist click-to-send")
    BearMinimum.Print("/craftdb smartset <role> <heading> - assign a BriskReply heading to a Smart Craft role")
    BearMinimum.Print("/craftdb smartclear <role|all> - clear one or all Smart Craft assignments")
    BearMinimum.Print("/craftdb brisk <heading> | <sample message> - preview a stored BriskReply template without sending")
    BearMinimum.Print("/craftdb leadbrisk <lead number> <heading> - preview a BriskReply template against a stored lead")
    BearMinimum.Print("/craftdb leadwhisper <lead number> [heading] - preview exact whisper text/command without sending")
    BearMinimum.Print("/craftdb leadrole <lead number> - show Fresh/Return and Smart Craft role selection")
    BearMinimum.Print("/craftdb vars|render|leadrender - preview template variables without sending")
end

local function PrintCraftDBHelpFull()
    BearMinimum.Print("CraftDB diagnostic commands (normal gameplay is automatic):")
    BearMinimum.Print("/craftdb version - show addon version and support check")
    BearMinimum.Print("/craftdb - show stored character/profession/recipe counts")
    BearMinimum.Print("/craftdb chars - show all stored characters and professions")
    BearMinimum.Print("/craftdb char <character name> - inspect one stored character and their professions")
    BearMinimum.Print("/craftdb refresh - rebuild account indexes from stored snapshots")
    BearMinimum.Print("/craftdb scan - scan the currently open profession window")
    BearMinimum.Print("/craftdb item <itemID, item link, or exact item name> - show stored crafters for an indexed item")
    BearMinimum.Print("/craftdb can <itemID, item link, or exact item name> - summarize whether a stored character can craft an indexed item")
    BearMinimum.Print("/craftdb detail <itemID, item link, or exact item name> - show stored recipe/crafter detail for an indexed item")
    BearMinimum.Print("/craftdb suggest <sample customer message> - preview a controlled suggested reply without sending")
    BearMinimum.Print("/craftdb vars <sample customer message> - preview BriskReply-style template variables for a detected craft")
    BearMinimum.Print("/craftdb render <template> | <sample customer message> - preview BriskReply-style variable replacement without sending")
    BearMinimum.Print("/craftdb leadrender <lead number> <template> - preview a template against a stored lead without sending")
    BearMinimum.Print("/craftdb brisk <heading> | <sample customer message> - preview a stored BriskReply template without sending")
    BearMinimum.Print("/craftdb leadbrisk <lead number> <heading> - preview a stored BriskReply template against a stored lead")
    BearMinimum.Print("/craftdb leadwhisper <lead number> [heading] - preview exact whisper text/command for a stored lead without sending")
    BearMinimum.Print("/craftdb leadrole <lead number> - show Fresh/Return and Smart Craft Reply Assist role selection for a stored lead")
    BearMinimum.Print("/craftdb smart - show Smart Craft Reply Assist template assignments")
    BearMinimum.Print("/craftdb smarton | smartoff - enable or disable Smart Craft Reply Assist click-to-send")
    BearMinimum.Print("/craftdb smartguard [clear] - show or clear the Smart Craft Reply Assist duplicate send guard")
    BearMinimum.Print("/craftdb smartthrottle [clear] - show or clear the Smart Craft Reply Assist click throttle")
    BearMinimum.Print("/craftdb smartset <role> <heading> - assign a BriskReply heading to a Smart Craft Reply Assist role")
    BearMinimum.Print("/craftdb smartclear <role|all> - clear one or all Smart Craft Reply Assist assignments")
    BearMinimum.Print("/craftdb leads - show hidden craftability snapshots and suggested replies stored active lead data")
    BearMinimum.Print("/craftdb leads refresh - re-analyze existing active leads for craftability")
    BearMinimum.Print("/craftdb ready [limit] - print persistent ready-craft alert task diagnostics")
    BearMinimum.Print("/craftdb analytics [limit] - print a readable Analytics summary")
    BearMinimum.Print("/craftdb health - print a quick read-only BearMinimum health summary")
    BearMinimum.Print("/craftdb help topics - show focused help topics")
    BearMinimum.Print("/craftdb help analytics|database|smart - show focused command groups")
    BearMinimum.Print("/craftdb help, commands, ?, h - show compact help; /craftdb help all shows every diagnostic")
end

local function CraftDatabaseCommand(msg)
    local cmd = ((msg or ""):match("^(%S*)") or ""):lower()

    if cmd == "scan" then
        CSCD_UpdateCurrentCharacterProfessions()
        local count = CSCD_ScanOpenProfessionRecipes(true)

        if count == nil then
            if CSCD_ScheduleOpenProfessionScan then
                CSCD_ScheduleOpenProfessionScan("manual_scan_retry")
            end
            BearMinimum.Print("CraftDB: profession data is not ready yet. Keep the profession window open; a delayed scan retry has been queued.")
        else
            if CSCD_ScheduleOpenProfessionScan then
                CSCD_ScheduleOpenProfessionScan("manual_scan_verify")
            end
            BearMinimum.Print("CraftDB: scanned " .. tostring(count) .. " learned/open recipe(s) from the current profession window. A delayed verify scan will refresh max-rank data.")
        end

        PrintCraftDatabaseSummary()
        return
    end

    if cmd == "refresh" or cmd == "rebuild" then
        local stats = RebuildIndexesFromStoredRecipes()
        BearMinimum.Print("CraftDB: rebuilt account indexes from stored character/profession/recipe snapshots.")
        BearMinimum.Print("CraftDB rebuild: " .. tostring(stats.characters) .. " character(s), " .. tostring(stats.professions) .. " profession(s), " .. tostring(stats.recipes) .. " recipe(s), " .. tostring(stats.items) .. " item(s).")
        return
    end

    if cmd == "help" or cmd == "commands" or cmd == "?" or cmd == "h" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local mode = query:lower()
        if mode == "" or mode == "normal" or mode == "common" or mode == "compact" or mode == "short" then
            PrintCraftDBHelpCompact()
        elseif mode == "all" or mode == "full" or mode == "verbose" or mode == "everything" then
            PrintCraftDBHelpFull()
        elseif mode == "topic" or mode == "topics" or mode == "list" then
            PrintCraftDBHelpTopics()
        elseif mode == "analytics" or mode == "gold" or mode == "goldmaking" then
            PrintCraftDBHelpAnalytics()
        elseif mode == "database" or mode == "db" or mode == "craftdb" or mode == "coverage" or mode == "scan" or mode == "scanning" then
            PrintCraftDBHelpDatabase()
        elseif mode == "smart" or mode == "brisk" or mode == "briskreply" or mode == "reply" or mode == "replies" then
            PrintCraftDBHelpSmart()
        else
            local suggestion = FindCraftDBHelpTopicSuggestion(mode)
            if suggestion then
                BearMinimum.Print("CraftDB: unknown help topic '" .. tostring(mode) .. "'. Did you mean /craftdb help " .. tostring(suggestion) .. "? Use /craftdb help topics to list help topics.")
            else
                BearMinimum.Print("CraftDB: unknown help topic '" .. tostring(mode) .. "'. Use /craftdb help topics to list help topics.")
            end
        end
        return
    end

    if cmd == "version" or cmd == "about" or cmd == "info" then
        PrintBearMinimumVersionInfo()
        return
    end

    if cmd == "health" or cmd == "status" or cmd == "diagnostics" or cmd == "diag" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if BearMinimum and BearMinimum.Diagnostics and BearMinimum.Diagnostics.Run then
            BearMinimum.Diagnostics.Run(query)
        else
            PrintBearMinimumHealth()
        end
        return
    end


    if cmd == "analytics" or cmd == "stats" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local limit = tonumber(query) or 5

        if COS_PrintAnalyticsData then
            COS_PrintAnalyticsData(limit)
        else
            BearMinimum.Print("CraftDB: Analytics summary is not available yet.")
        end
        return
    end

    if cmd == "ready" or cmd == "alerts" or cmd == "readyalerts" or cmd == "craftalerts" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local limit = tonumber(query) or 10

        if COS_PrintReadyCraftAlerts then
            COS_PrintReadyCraftAlerts(limit)
        else
            BearMinimum.Print("CraftDB: ready-craft alert diagnostics are not available yet.")
        end
        return
    end


    if cmd == "char" or cmd == "character" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        PrintCraftDatabaseCharacterSearch(query)
        return
    end

    if cmd == "item" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb item <itemID, item link, or exact item name>")
            return
        end

        PrintItemLookup(query)
        return
    end

    if cmd == "can" or cmd == "craft" or cmd == "crafters" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb can <itemID, item link, or exact item name>")
            return
        end

        PrintCraftabilityLookup(query)
        return
    end

    if cmd == "detail" or cmd == "details" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb detail <itemID, item link, or exact item name>")
            return
        end

        PrintCraftabilityDetails(query)
        return
    end



    if cmd == "suggest" or cmd == "reply" or cmd == "suggestion" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb suggest <sample customer message>")
            return
        end

        if COS_PrintSuggestedReplyForMessage then
            COS_PrintSuggestedReplyForMessage(query)
        else
            BearMinimum.Print("CraftDB: OrderScout suggested reply preview is not available yet.")
        end
        return
    end

    if cmd == "vars" or cmd == "variables" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb vars <sample customer message>")
            return
        end

        if COS_PrintSuggestedReplyVariablesForMessage then
            COS_PrintSuggestedReplyVariablesForMessage(query)
        else
            BearMinimum.Print("CraftDB: OrderScout reply variable preview is not available yet.")
        end
        return
    end


    if cmd == "render" or cmd == "template" or cmd == "preview" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local template, message = query:match("^(.-)%s+||%s+(.+)$")
        if not template then
            template, message = query:match("^(.-)%s+|%s+(.+)$")
        end
        template = Trim(template)
        message = Trim(message)

        if template == "" or message == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb render <template> | <sample customer message>")
            BearMinimum.Print("CraftDB: example is /craftdb render {craftreply} | LF crafter for [Example Item]")
            return
        end

        if COS_PrintTemplatePreviewForMessage then
            COS_PrintTemplatePreviewForMessage(template, message)
        else
            BearMinimum.Print("CraftDB: OrderScout template preview is not available yet.")
        end
        return
    end

    if cmd == "leadrender" or cmd == "leadpreview" or cmd == "leadtemplate" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local leadIndex, template = query:match("^(%d+)%s+(.+)$")
        leadIndex = tonumber(leadIndex)
        template = Trim(template)

        if not leadIndex or template == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb leadrender <lead number> <template>")
            BearMinimum.Print("CraftDB: example is /craftdb leadrender 1 {craftreply}")
            return
        end

        if COS_PrintTemplatePreviewForRecentLead then
            COS_PrintTemplatePreviewForRecentLead(leadIndex, template)
        else
            BearMinimum.Print("CraftDB: OrderScout stored lead template preview is not available yet.")
        end
        return
    end


    if cmd == "smart" or cmd == "smartreplies" or cmd == "smartreply" then
        if COS_PrintSmartCraftReplyTemplates then
            COS_PrintSmartCraftReplyTemplates()
            if COS_IsSmartCraftAutoReplyEnabled then
                BearMinimum.Print("OrderScout Smart Craft Reply Assist click-to-send: " .. (COS_IsSmartCraftAutoReplyEnabled() and "enabled" or "disabled") .. ".")
            end
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist template support is not available yet.")
        end
        return
    end

    if cmd == "smarton" or cmd == "smartenable" or cmd == "smartenabled" then
        if COS_SetSmartCraftAutoReplyEnabled then
            COS_SetSmartCraftAutoReplyEnabled(true)
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist click-to-send support is not available yet.")
        end
        return
    end

    if cmd == "smartoff" or cmd == "smartdisable" or cmd == "smartdisabled" then
        if COS_SetSmartCraftAutoReplyEnabled then
            COS_SetSmartCraftAutoReplyEnabled(false)
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist click-to-send support is not available yet.")
        end
        return
    end

    if cmd == "smartguard" or cmd == "smartdupes" or cmd == "smartcooldown" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if query:lower() == "clear" then
            if COS_ClearSmartCraftAutoReplyGuard then
                COS_ClearSmartCraftAutoReplyGuard()
            else
                BearMinimum.Print("CraftDB: Smart Craft Reply Assist send guard support is not available yet.")
            end
            return
        end

        if COS_PrintSmartCraftAutoReplyGuard then
            COS_PrintSmartCraftAutoReplyGuard()
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist send guard support is not available yet.")
        end
        return
    end

    if cmd == "smartthrottle" or cmd == "smartthrottleclear" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if cmd == "smartthrottleclear" or query:lower() == "clear" then
            if COS_ClearSmartCraftAutoReplyThrottle then
                COS_ClearSmartCraftAutoReplyThrottle()
            else
                BearMinimum.Print("CraftDB: Smart Craft Reply Assist throttle support is not available yet.")
            end
            return
        end

        if COS_PrintSmartCraftAutoReplyThrottle then
            COS_PrintSmartCraftAutoReplyThrottle()
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist throttle support is not available yet.")
        end
        return
    end

    if cmd == "smartset" or cmd == "setsmart" or cmd == "smartassign" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local roleKey, heading = query:match("^(%S+)%s+(.+)$")
        roleKey = Trim(roleKey)
        heading = Trim(heading)

        if roleKey == "" or heading == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb smartset <role> <BriskReply heading>")
            if COS_GetSmartCraftReplyRoles then
                local roleKeys = {}
                for _, role in ipairs(COS_GetSmartCraftReplyRoles() or {}) do
                    if type(role) == "table" and role.key then
                        table.insert(roleKeys, role.key)
                    end
                end
                BearMinimum.Print("CraftDB: roles are " .. table.concat(roleKeys, ", "))
            else
                BearMinimum.Print("CraftDB: roles are craftFound, noCrafter, noItem, followUp, correctToon, swapToAlt, thankYou, closeOutLead")
            end
            return
        end

        if COS_SetSmartCraftReplyTemplateHeading then
            COS_SetSmartCraftReplyTemplateHeading(roleKey, heading)
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist template support is not available yet.")
        end
        return
    end

    if cmd == "smartclear" or cmd == "clearsmart" or cmd == "smartunset" then
        local roleKey = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if roleKey == "" or roleKey:lower() == "all" then
            if COS_ClearAllSmartCraftReplyTemplateHeadings then
                COS_ClearAllSmartCraftReplyTemplateHeadings()
            else
                BearMinimum.Print("CraftDB: Smart Craft Reply Assist template support is not available yet.")
            end
            return
        end

        if COS_ClearSmartCraftReplyTemplateHeading then
            COS_ClearSmartCraftReplyTemplateHeading(roleKey)
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist template support is not available yet.")
        end
        return
    end

    if cmd == "briskset" or cmd == "setbrisk" or cmd == "activebrisk" then
        local heading = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        if heading == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb briskset <BriskReply heading>")
            return
        end

        if COS_SetActiveBriskReplyTemplateHeading then
            COS_SetActiveBriskReplyTemplateHeading(heading)
        else
            BearMinimum.Print("CraftDB: OrderScout active BriskReply template support is not available yet.")
        end
        return
    end

    if cmd == "briskactive" or cmd == "activebriskreply" or cmd == "briskcurrent" then
        if COS_PrintActiveBriskReplyTemplateHeading then
            COS_PrintActiveBriskReplyTemplateHeading()
        else
            BearMinimum.Print("CraftDB: OrderScout active BriskReply template support is not available yet.")
        end
        return
    end

    if cmd == "briskclear" or cmd == "clearbrisk" or cmd == "briskunset" then
        if COS_ClearActiveBriskReplyTemplateHeading then
            COS_ClearActiveBriskReplyTemplateHeading()
        else
            BearMinimum.Print("CraftDB: OrderScout active BriskReply template support is not available yet.")
        end
        return
    end

    if cmd == "brisk" or cmd == "briskreply" or cmd == "replytemplate" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local heading, message = query:match("^(.-)%s+||%s+(.+)$")
        if not heading then
            heading, message = query:match("^(.-)%s+|%s+(.+)$")
        end
        heading = Trim(heading)
        message = Trim(message)

        if heading == "" or message == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb brisk <BriskReply heading> | <sample customer message>")
            BearMinimum.Print("CraftDB: example is /craftdb brisk Alt Craft | LF crafter for [Example Item]")
            return
        end

        if COS_PrintBriskReplyTemplatePreviewForMessage then
            COS_PrintBriskReplyTemplatePreviewForMessage(heading, message)
        else
            BearMinimum.Print("CraftDB: OrderScout BriskReply template preview is not available yet.")
        end
        return
    end



    if cmd == "leadrole" or cmd == "leadtype" or cmd == "leaddecision" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local leadIndex = tonumber(query)

        if not leadIndex then
            BearMinimum.Print("CraftDB: usage is /craftdb leadrole <lead number>")
            return
        end

        if COS_PrintSmartCraftAutoReplyDecisionForRecentLead then
            COS_PrintSmartCraftAutoReplyDecisionForRecentLead(leadIndex)
        else
            BearMinimum.Print("CraftDB: Smart Craft Reply Assist lead decision support is not available yet.")
        end
        return
    end

    if cmd == "leadwhisper" or cmd == "whisperpreview" or cmd == "replypreview" or cmd == "whisper" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local leadIndex, heading = query:match("^(%d+)%s*(.*)$")
        leadIndex = tonumber(leadIndex)
        heading = Trim(heading)

        if not leadIndex then
            BearMinimum.Print("CraftDB: usage is /craftdb leadwhisper <lead number> [BriskReply heading]")
            BearMinimum.Print("CraftDB: example is /craftdb leadwhisper 1 Test.")
            BearMinimum.Print("CraftDB: if no heading is provided, the matching Smart Craft Reply Assist template is used; if none is assigned, the built-in suggested reply is previewed.")
            return
        end

        if COS_PrintWhisperPreviewForRecentLead then
            COS_PrintWhisperPreviewForRecentLead(leadIndex, heading)
        else
            BearMinimum.Print("CraftDB: OrderScout whisper preview is not available yet.")
        end
        return
    end

    if cmd == "leadbrisk" or cmd == "leadbriskreply" or cmd == "leadreplytemplate" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local leadIndex, heading = query:match("^(%d+)%s+(.+)$")
        leadIndex = tonumber(leadIndex)
        heading = Trim(heading)

        if not leadIndex or heading == "" then
            BearMinimum.Print("CraftDB: usage is /craftdb leadbrisk <lead number> <BriskReply heading>")
            BearMinimum.Print("CraftDB: example is /craftdb leadbrisk 1 Alt Craft")
            return
        end

        if COS_PrintBriskReplyTemplatePreviewForRecentLead then
            COS_PrintBriskReplyTemplatePreviewForRecentLead(leadIndex, heading)
        else
            BearMinimum.Print("CraftDB: OrderScout stored lead BriskReply template preview is not available yet.")
        end
        return
    end


    if cmd == "leads" then
        local query = Trim((msg or ""):match("^%S+%s+(.+)$") or "")
        local firstArg = (query:match("^(%S*)") or ""):lower()
        local limit = tonumber(firstArg)

        if firstArg == "refresh" or firstArg == "analyze" or firstArg == "reanalyze" then
            if COS_AnalyzeRecentLeadCraftability then
                local count = COS_AnalyzeRecentLeadCraftability(true)
                BearMinimum.Print("OrderScout lead craftability: analyzed " .. tostring(count) .. " stored lead(s).")
            else
                BearMinimum.Print("CraftDB: OrderScout lead craftability analyzer is not available yet.")
            end

            limit = tonumber((query:match("^%S+%s+(%d+)") or "")) or nil
        end

        if COS_PrintRecentLeadCraftability then
            COS_PrintRecentLeadCraftability(limit)
        else
            BearMinimum.Print("CraftDB: OrderScout lead craftability snapshots are not available yet.")
        end
        return
    end

    if cmd == "chars" or cmd == "characters" then
        PrintCraftDatabaseCharacters()
        return
    end

    if cmd ~= "" then
        local suggestion = FindCraftDBCommandSuggestion(cmd)
        if suggestion then
            BearMinimum.Print("CraftDB: unknown command '" .. tostring(cmd) .. "'. Did you mean /craftdb " .. tostring(suggestion) .. "? Use /craftdb help for common commands or /craftdb help all for every diagnostic command.")
        else
            BearMinimum.Print("CraftDB: unknown command '" .. tostring(cmd) .. "'. Use /craftdb help for common commands or /craftdb help all for every diagnostic command.")
        end
        return
    end

    PrintCraftDatabaseSummary()
end

CSCD.PrintSummary = PrintCraftDatabaseSummary
CSCD.PrintCharacters = PrintCraftDatabaseCharacters
CSCD.Command = CraftDatabaseCommand

-- [removed slash] SLASH_BEARMINIMUMCRAFTDB1 = "/craftdb"
-- [removed slash] SlashCmdList.BEARMINIMUMCRAFTDB = CraftDatabaseCommand

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("SKILL_LINES_CHANGED")
frame:RegisterEvent("TRADE_SKILL_SHOW")
frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")

frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == "Blizzard_Professions" or arg1 == "Blizzard_TradeSkillUI" then
            InstallProfessionFrameHooks()
            if CSCD_ScheduleOpenProfessionScan then
                CSCD_ScheduleOpenProfessionScan("profession_addon_loaded")
            end
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        local db = CSCD_DB()
        StartSlicedIndexRebuild(db)
        CSCD_UpdateCurrentCharacterProfessions()
        InstallProfessionFrameHooks()
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        InstallProfessionFrameHooks()
        return
    end

    if event == "SKILL_LINES_CHANGED" then
        if C_Timer and type(C_Timer.After) == "function" then
            if not frame.skillLinesDebouncePending then
                frame.skillLinesDebouncePending = true
                C_Timer.After(0.25, function()
                    frame.skillLinesDebouncePending = false
                    if CSCD_UpdateCurrentCharacterProfessions then
                        CSCD_UpdateCurrentCharacterProfessions()
                    end
                end)
            end
        else
            CSCD_UpdateCurrentCharacterProfessions()
        end
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
        CSCD_UpdateCurrentCharacterProfessions()
        InstallProfessionFrameHooks()
        if CSCD_ScheduleOpenProfessionScan then
            CSCD_ScheduleOpenProfessionScan(event)
        end
    end
end)
