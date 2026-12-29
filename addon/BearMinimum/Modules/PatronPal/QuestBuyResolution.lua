local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local BaseBuildQuestAuctionBuyEntries = CPP.BuildQuestAuctionBuyEntries
if type(BaseBuildQuestAuctionBuyEntries) ~= "function" then return end

local Trim = BM_Trim

local StripText = BM_StripItemText

local function NormalizeName(name)
    name = StripText(name)
    if name == "" then return nil end
    return name:lower()
end

local SafeCall = BM_SafeCall

local function ExtractItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    local itemID = link:match("item:(%d+)")
    return itemID and tonumber(itemID) or nil
end

local function QuestIndexForID(questID)
    questID = tonumber(questID or 0) or 0
    if questID <= 0 then return nil end
    if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
        local index = SafeCall(C_QuestLog.GetLogIndexForQuestID, questID)
        if type(index) == "number" and index > 0 then return index end
    end
    if type(GetQuestLogIndexByID) == "function" then
        local index = SafeCall(GetQuestLogIndexByID, questID)
        if type(index) == "number" and index > 0 then return index end
    end
    return nil
end

local function GetActiveQuestIDs()
    local ids, seen = {}, {}
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local count = tonumber(SafeCall(C_QuestLog.GetNumQuestLogEntries) or 0) or 0
        for index = 1, count do
            local info = SafeCall(C_QuestLog.GetInfo, index)
            local questID = type(info) == "table" and tonumber(info.questID or 0) or 0
            if type(info) == "table" and not info.isHeader and questID > 0 and not seen[questID] then
                seen[questID] = true
                ids[#ids + 1] = questID
            end
        end
    end
    return ids
end

local function ParseObjectiveText(text)
    text = StripText(text)
    if text == "" then return nil end

    local fulfilled, required, name = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$")
    if fulfilled and required and name then
        return StripText(name), tonumber(fulfilled), tonumber(required)
    end

    name, fulfilled, required = text:match("^(.+):%s*(%d+)%s*/%s*(%d+)$")
    if fulfilled and required and name then
        return StripText(name), tonumber(fulfilled), tonumber(required)
    end

    name, fulfilled, required = text:match("^(.+)%s+(%d+)%s*/%s*(%d+)$")
    if fulfilled and required and name then
        return StripText(name), tonumber(fulfilled), tonumber(required)
    end

    return nil
end

local function ReadQuestObjectives(questID)
    local objectives = {}
    if C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function" then
        local result = SafeCall(C_QuestLog.GetQuestObjectives, questID)
        if type(result) == "table" then
            for _, objective in ipairs(result) do
                if type(objective) == "table" then
                    objectives[#objectives + 1] = {
                        text = objective.text,
                        objectiveType = objective.type or objective.objectiveType,
                        finished = objective.finished,
                        fulfilled = objective.numFulfilled or objective.fulfilled,
                        required = objective.numRequired or objective.required,
                        itemID = tonumber(objective.itemID or objective.itemId or objective.objectID or objective.objectId or 0) or nil,
                    }
                end
            end
        end
    end
    return objectives
end

local function RequiredItemCountForRef(ref)
    if not ref then return 0 end
    if type(GetNumQuestLogRequiredItems) == "function" then
        local count = SafeCall(GetNumQuestLogRequiredItems, ref)
        if type(count) == "number" and count > 0 then return count end
    end
    if type(GetQuestLogRequiredItems) == "function" then
        local count = SafeCall(GetQuestLogRequiredItems, ref)
        if type(count) == "number" and count > 0 then return count end
    end
    return 0
end

local function ReadRequiredItemAt(index, ref)
    if not ref then return nil end
    local name, texture, quantity, quality, usable, itemID
    if type(GetQuestLogItemInfo) == "function" then
        name, texture, quantity, quality, usable, itemID = SafeCall(GetQuestLogItemInfo, "required", index, ref)
    end
    local link
    if type(GetQuestLogItemLink) == "function" then
        link = SafeCall(GetQuestLogItemLink, "required", index, ref)
    end
    itemID = tonumber(itemID or ExtractItemIDFromLink(link) or 0) or nil
    if not name and not link and not itemID then return nil end
    return {
        itemID = itemID,
        name = name,
        link = link,
        texture = texture,
        quantity = tonumber(quantity or 0) or 0,
        quality = quality,
        usable = usable,
    }
end

local function ReadQuestRequiredItems(questID)
    local byName = {}
    local questIndex = QuestIndexForID(questID)
    local count = RequiredItemCountForRef(questID)
    local primaryRef = questID
    if count <= 0 and questIndex then
        count = RequiredItemCountForRef(questIndex)
        primaryRef = questIndex
    end
    if count <= 0 then return byName end

    for index = 1, count do
        local info = ReadRequiredItemAt(index, primaryRef)
        if (not info or (not info.itemID and not info.link)) and questIndex and primaryRef ~= questIndex then
            local fallback = ReadRequiredItemAt(index, questIndex)
            if fallback then info = fallback end
        end
        if info then
            local normalized = NormalizeName(info.name or (type(info.link) == "string" and info.link:match("%[(.-)%]") or nil))
            if normalized then byName[normalized] = info end
        end
    end
    return byName
end

local function ReadItemInfo(query)
    if not query then return nil end
    local name, link, quality, itemLevel, minLevel, itemType, itemSubType, stackCount, equipLoc, texture, sellPrice, classID, subclassID, bindType, expansionID, setID, isCraftingReagent
    name, link, quality, itemLevel, minLevel, itemType, itemSubType, stackCount, equipLoc, texture, sellPrice, classID, subclassID, bindType, expansionID, setID, isCraftingReagent = SafeCall(C_Item.GetItemInfo, query)
    if not name and type(GetItemInfo) == "function" then
        name, link, quality, itemLevel, minLevel, itemType, itemSubType, stackCount, equipLoc, texture, sellPrice, classID, subclassID, bindType, expansionID, setID, isCraftingReagent = SafeCall(GetItemInfo, query)
    end

    local instantID, instantType, instantSubType, instantEquipLoc, instantTexture, instantClassID, instantSubclassID
    if C_Item and type(C_Item.GetItemInfoInstant) == "function" then
        instantID, instantType, instantSubType, instantEquipLoc, instantTexture, instantClassID, instantSubclassID = SafeCall(C_Item.GetItemInfoInstant, query)
    elseif type(GetItemInfoInstant) == "function" then
        instantID, instantType, instantSubType, instantEquipLoc, instantTexture, instantClassID, instantSubclassID = SafeCall(GetItemInfoInstant, query)
    end

    local itemID = tonumber(ExtractItemIDFromLink(link) or instantID or 0) or 0
    if itemID <= 0 and type(query) == "number" then itemID = query end
    if itemID <= 0 and not name then return nil end

    if itemID > 0 and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        SafeCall(C_Item.RequestLoadItemDataByID, itemID)
    end

    return {
        itemID = itemID > 0 and itemID or nil,
        name = name,
        link = link,
        texture = texture or instantTexture,
        classID = classID or instantClassID,
        bindType = bindType,
        isCraftingReagent = isCraftingReagent,
    }
end

local function ResolveFromAuctionPrice(objectiveName)
    if type(CCACHE_ReadAuctionPriceInfo) ~= "function" then return nil end
    local priceInfo = CCACHE_ReadAuctionPriceInfo(nil, objectiveName, nil)
    if type(priceInfo) ~= "table" or priceInfo.hasPrice ~= true then return nil end
    local itemID = tonumber(priceInfo.itemID or 0) or 0
    if itemID <= 0 then return nil end
    local info = ReadItemInfo(priceInfo.link or itemID) or {}
    info.itemID = tonumber(info.itemID or itemID) or itemID
    info.name = info.name or priceInfo.name or objectiveName
    info.link = info.link or priceInfo.link
    info.texture = info.texture or priceInfo.texture
    info.auctionPriceVerified = true
    return info
end

local function ResolveObjectiveItem(objectiveName, requiredInfo, objectiveItemID)
    local query = requiredInfo and (requiredInfo.link or requiredInfo.itemID or requiredInfo.name) or nil
    local info = ReadItemInfo(query)
    if info then return info end

    objectiveItemID = tonumber(objectiveItemID or 0) or 0
    if objectiveItemID > 0 then
        info = ReadItemInfo(objectiveItemID)
        if info then return info end
    end

    info = ResolveFromAuctionPrice(objectiveName)
    if info then return info end

    return ReadItemInfo(objectiveName)
end

local function IsAuctionEligibleResolvedItem(info)
    if type(info) ~= "table" then return false end
    local itemID = tonumber(info.itemID or 0) or 0
    if itemID <= 0 then return false end

    if type(CCACHE_IsItemAuctionable) == "function" then
        local ok, auctionable = pcall(CCACHE_IsItemAuctionable, info)
        if ok and auctionable == false then return false end
    end

    if info.auctionPriceVerified == true then return true end

    local bindType = tonumber(info.bindType)
    if bindType ~= nil then
        return bindType == 0 or bindType == 2 or bindType == 3
    end

    local classID = tonumber(info.classID or -1) or -1
    local questClass = (Enum and Enum.ItemClass and Enum.ItemClass.Questitem) or 12
    if classID == questClass then return false end

    local tradeClass = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
    return info.isCraftingReagent == true or classID == tradeClass
end

local function IsItemObjectiveType(objectiveType)
    objectiveType = tostring(objectiveType or ""):lower()
    return objectiveType == "item" or objectiveType == "" or objectiveType == "object"
end

local function AddResolvedEntry(entries, seen, info, quantity, questTitle)
    quantity = tonumber(quantity or 0) or 0
    if quantity <= 0 or not IsAuctionEligibleResolvedItem(info) then return end

    local itemID = tonumber(info.itemID or 0) or 0
    local name = StripText(info.name or "")
    local idKey = itemID > 0 and ("id:" .. tostring(itemID)) or nil
    local nameKey = name ~= "" and ("name:" .. name:lower()) or nil
    local existing = (idKey and seen[idKey]) or (nameKey and seen[nameKey])
    if existing then
        existing.quantity = (tonumber(existing.quantity or existing.count or 0) or 0) + quantity
        existing.count = existing.quantity
        existing.rawNeed = (tonumber(existing.rawNeed or 0) or 0) + quantity
        existing.orders = (tonumber(existing.orders or 0) or 0) + 1
        if questTitle and questTitle ~= "" then
            existing.questTitles = existing.questTitles or {}
            existing.questTitles[#existing.questTitles + 1] = questTitle
        end
        if idKey then seen[idKey] = existing end
        if nameKey then seen[nameKey] = existing end
        return
    end

    local entry = {
        itemID = itemID,
        name = name ~= "" and name or nil,
        link = info.link,
        texture = info.texture,
        quantity = quantity,
        count = quantity,
        orders = 1,
        rawNeed = quantity,
        source = "PatronPal Quest",
        questTitles = questTitle and questTitle ~= "" and { questTitle } or {},
    }
    entries[#entries + 1] = entry
    if idKey then seen[idKey] = entry end
    if nameKey then seen[nameKey] = entry end
end

local function QuestTitle(questID)
    if C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
        local title = SafeCall(C_QuestLog.GetTitleForQuestID, questID)
        if title and title ~= "" then return title end
    end
    return "Quest"
end

function CPP.BuildQuestAuctionBuyEntries()
    local entries, questCount = BaseBuildQuestAuctionBuyEntries()
    entries = type(entries) == "table" and entries or {}
    local seen = {}
    for _, entry in ipairs(entries) do
        local itemID = tonumber(entry.itemID or entry.itemId or 0) or 0
        local name = NormalizeName(entry.name or entry.itemName or entry.item)
        if itemID > 0 then seen["id:" .. tostring(itemID)] = entry end
        if name then seen["name:" .. name] = entry end
    end

    local questIDs = GetActiveQuestIDs()
    for _, questID in ipairs(questIDs) do
        local requiredByName = ReadQuestRequiredItems(questID)
        local title = QuestTitle(questID)
        for _, objective in ipairs(ReadQuestObjectives(questID)) do
            if objective.finished ~= true then
                local objectiveName, parsedFulfilled, parsedRequired = ParseObjectiveText(objective.text)
                local fulfilled = tonumber(objective.fulfilled or parsedFulfilled or 0) or 0
                local required = tonumber(objective.required or parsedRequired or 0) or 0
                local missing = required - fulfilled
                local objectiveType = tostring(objective.objectiveType or ""):lower()
                if objectiveName and missing > 0 and IsItemObjectiveType(objectiveType) then
                    local requiredInfo = requiredByName[NormalizeName(objectiveName) or ""]
                    local info = ResolveObjectiveItem(objectiveName, requiredInfo, objective.itemID)
                    if info and (not info.name or info.name == "") then info.name = objectiveName end
                    AddResolvedEntry(entries, seen, info, missing, title)
                end
            end
        end
    end

    table.sort(entries, function(a, b)
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)
    return entries, tonumber(questCount or #questIDs) or #questIDs
end

if type(CPP_ScheduleQuestBuyButtonUpdate) == "function" then
    CPP_ScheduleQuestBuyButtonUpdate()
end
