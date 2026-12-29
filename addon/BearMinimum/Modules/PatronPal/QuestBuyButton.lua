local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local BUTTON_NAME = "BearMinimumQuestBuyButton"
local UPDATE_DELAY = 0.20
local frame
local button
local updateQueued = false

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
end

local function Trim(text)
    text = tostring(text or "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

local StripText = BM_StripItemTextWithQuality

local function NormalizeName(name)
    name = StripText(name)
    if name == "" then return nil end
    return name:lower()
end

local function ExtractItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    local itemID = link:match("item:(%d+)")
    return itemID and tonumber(itemID) or nil
end

local SafeCall = BM_SafeCall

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

local function AddQuestID(ids, seen, questID)
    questID = tonumber(questID or 0) or 0
    if questID <= 0 or seen[questID] then return end
    seen[questID] = true
    ids[#ids + 1] = questID
end

local function GetActiveQuestIDs()
    local ids, seen = {}, {}

    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local count = tonumber(SafeCall(C_QuestLog.GetNumQuestLogEntries) or 0) or 0
        for index = 1, count do
            local info = SafeCall(C_QuestLog.GetInfo, index)
            if type(info) == "table" and not info.isHeader then
                AddQuestID(ids, seen, info.questID)
            end
        end
    elseif type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
        local count = tonumber(SafeCall(GetNumQuestLogEntries) or 0) or 0
        for index = 1, count do
            local _, _, _, isHeader, _, _, _, questID = SafeCall(GetQuestLogTitle, index)
            if not isHeader then
                AddQuestID(ids, seen, questID)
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
                    }
                end
            end
        end
    end

    if #objectives <= 0 and C_QuestLog and type(C_QuestLog.GetNumQuestObjectives) == "function" and type(C_QuestLog.GetQuestObjectiveInfo) == "function" then
        local count = tonumber(SafeCall(C_QuestLog.GetNumQuestObjectives, questID) or 0) or 0
        for index = 1, count do
            local text, objectiveType, finished, fulfilled, required = SafeCall(C_QuestLog.GetQuestObjectiveInfo, questID, index, false)
            if text then
                objectives[#objectives + 1] = {
                    text = text,
                    objectiveType = objectiveType,
                    finished = finished,
                    fulfilled = fulfilled,
                    required = required,
                }
            end
        end
    end

    if #objectives <= 0 and type(GetNumQuestLeaderBoards) == "function" and type(GetQuestLogLeaderBoard) == "function" then
        local questIndex = QuestIndexForID(questID)
        local count = questIndex and tonumber(SafeCall(GetNumQuestLeaderBoards, questIndex) or 0) or 0
        for index = 1, count do
            local text, objectiveType, finished = SafeCall(GetQuestLogLeaderBoard, index, questIndex)
            if text then
                objectives[#objectives + 1] = {
                    text = text,
                    objectiveType = objectiveType,
                    finished = finished,
                }
            end
        end
    end

    return objectives
end

local function GetRequiredItemCount(questIndex)
    if not questIndex then return 0 end
    if type(GetNumQuestLogRequiredItems) == "function" then
        local count = SafeCall(GetNumQuestLogRequiredItems, questIndex)
        if type(count) == "number" then return count end
    end
    if type(GetQuestLogRequiredItems) == "function" then
        local count = SafeCall(GetQuestLogRequiredItems, questIndex)
        if type(count) == "number" then return count end
    end
    return 0
end

local function ReadQuestRequiredItems(questID)
    local byName = {}
    local questIndex = QuestIndexForID(questID)
    local count = GetRequiredItemCount(questIndex)

    if count <= 0 or not questIndex then
        return byName
    end

    for index = 1, count do
        local name, texture, quantity, quality, usable, itemID
        if type(GetQuestLogItemInfo) == "function" then
            name, texture, quantity, quality, usable, itemID = SafeCall(GetQuestLogItemInfo, "required", index, questIndex)
        end
        local link
        if type(GetQuestLogItemLink) == "function" then
            link = SafeCall(GetQuestLogItemLink, "required", index, questIndex)
        end
        itemID = tonumber(itemID or ExtractItemIDFromLink(link) or 0) or nil
        local normalized = NormalizeName(name or (type(link) == "string" and link:match("%[(.-)%]") or nil))
        if normalized then
            byName[normalized] = {
                itemID = itemID,
                name = name,
                link = link,
                texture = texture,
                quantity = tonumber(quantity or 0) or 0,
                quality = quality,
                usable = usable,
            }
        end
    end

    return byName
end

local function ResolveFromCraftDatabase(name)
    if not (BearMinimum and BearMinimum.CraftDatabase and type(BearMinimum.CraftDatabase.FindItemIndexes) == "function") then return nil end
    local results = BearMinimum.CraftDatabase.FindItemIndexes(name)
    if type(results) ~= "table" then return nil end
    local bestKey, bestEntry
    for itemKey, entry in pairs(results) do
        bestKey, bestEntry = itemKey, entry
        break
    end
    if not bestKey then return nil end
    local itemID = tonumber(bestKey or 0) or nil
    local itemName = type(bestEntry) == "table" and (bestEntry.itemName or bestEntry.name) or nil
    local link = type(bestEntry) == "table" and (bestEntry.itemLink or bestEntry.link) or nil
    return itemID, itemName, link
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

    return {
        itemID = itemID > 0 and itemID or nil,
        name = name,
        link = link,
        texture = texture or instantTexture,
        classID = classID or instantClassID,
        subclassID = subclassID or instantSubclassID,
        bindType = bindType,
        isCraftingReagent = isCraftingReagent,
        stackCount = stackCount,
        itemType = itemType or instantType,
        itemSubType = itemSubType or instantSubType,
    }
end

local function ResolveItem(objectiveName, requiredInfo)
    local query = requiredInfo and (requiredInfo.link or requiredInfo.itemID or requiredInfo.name) or nil
    local info = ReadItemInfo(query)
    if info then return info end

    info = ReadItemInfo(objectiveName)
    if info then return info end

    local itemID, name, link = ResolveFromCraftDatabase(objectiveName)
    if itemID then
        info = ReadItemInfo(link or itemID)
        if info then return info end
        return { itemID = itemID, name = name or objectiveName, link = link }
    end

    return nil
end

local function ItemClassID(name)
    if Enum and Enum.ItemClass and Enum.ItemClass[name] then return Enum.ItemClass[name] end
    local fallback = {
        Consumable = 0,
        Tradegoods = 7,
        Recipe = 9,
        Questitem = 12,
    }
    return fallback[name]
end

local function IsKnownAuctionQuestItem(info)
    if type(info) ~= "table" then return false end
    local classID = tonumber(info.classID or -1) or -1
    local questClass = ItemClassID("Questitem")
    if questClass and classID == questClass then return false end
    if info.isCraftingReagent == true then return true end
    local tradeClass = ItemClassID("Tradegoods")
    if tradeClass and classID == tradeClass then return true end
    return false
end

local function IsItemObjectiveType(objectiveType)
    objectiveType = tostring(objectiveType or ""):lower()
    return objectiveType == "item" or objectiveType == "" or objectiveType == "object"
end

local function AddEntry(entries, seen, info, quantity, questTitle)
    if type(info) ~= "table" then return end
    quantity = tonumber(quantity or 0) or 0
    if quantity <= 0 then return end

    local itemID = tonumber(info.itemID or 0) or 0
    local name = StripText(info.name or info.itemName or "")
    if itemID <= 0 and name == "" then return end

    local key = itemID > 0 and ("id:" .. tostring(itemID)) or ("name:" .. name:lower())
    local entry = seen[key]
    if not entry then
        entry = {
            itemID = itemID > 0 and itemID or nil,
            name = name ~= "" and name or info.name,
            link = info.link,
            texture = info.texture,
            quantity = 0,
            count = 0,
            orders = 0,
            rawNeed = 0,
            source = "PatronPal Quest",
            questTitles = {},
        }
        entries[#entries + 1] = entry
        seen[key] = entry
    elseif itemID > 0 and not entry.itemID then
        entry.itemID = itemID
        entry.link = entry.link or info.link
        entry.texture = entry.texture or info.texture
    end

    entry.quantity = entry.quantity + quantity
    entry.count = entry.quantity
    entry.rawNeed = entry.rawNeed + quantity
    entry.orders = entry.orders + 1
    if questTitle and questTitle ~= "" then
        entry.questTitles[#entry.questTitles + 1] = questTitle
    end
end

local function QuestTitle(questID)
    if C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
        local title = SafeCall(C_QuestLog.GetTitleForQuestID, questID)
        if title and title ~= "" then return title end
    end
    local questIndex = QuestIndexForID(questID)
    if questIndex and type(GetQuestLogTitle) == "function" then
        local title = SafeCall(GetQuestLogTitle, questIndex)
        if title and title ~= "" then return title end
    end
    return "Quest"
end

function CPP.BuildQuestAuctionBuyEntries()
    local entries, seen = {}, {}
    local questIDs = GetActiveQuestIDs()

    for _, questID in ipairs(questIDs) do
        local requiredByName = ReadQuestRequiredItems(questID)
        local title = QuestTitle(questID)
        local objectives = ReadQuestObjectives(questID)

        for _, objective in ipairs(objectives) do
            if objective.finished ~= true then
                local objectiveName, parsedFulfilled, parsedRequired = ParseObjectiveText(objective.text)
                local fulfilled = tonumber(objective.fulfilled or parsedFulfilled or 0) or 0
                local required = tonumber(objective.required or parsedRequired or 0) or 0
                local missing = required - fulfilled
                local objectiveType = tostring(objective.objectiveType or ""):lower()

                if objectiveName and missing > 0 and IsItemObjectiveType(objectiveType) then
                    local requiredInfo = requiredByName[NormalizeName(objectiveName) or ""]
                    local info = ResolveItem(objectiveName, requiredInfo)
                    if IsKnownAuctionQuestItem(info) then
                        if not info.name or info.name == "" then info.name = objectiveName end
                        AddEntry(entries, seen, info, missing, title)
                    end
                end
            end
        end
    end

    table.sort(entries, function(a, b)
        return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "")
    end)

    return entries, #questIDs
end

local function CopyBuyEntry(entry)
    local copy = {}
    if type(entry) == "table" then
        for key, value in pairs(entry) do copy[key] = value end
    end
    return copy
end

local function BuyEntriesMatch(left, right)
    if type(left) ~= "table" or type(right) ~= "table" then return false end
    local leftID = tonumber(left.itemID or left.itemId or 0) or 0
    local rightID = tonumber(right.itemID or right.itemId or 0) or 0
    if leftID > 0 and rightID > 0 then return leftID == rightID end
    local leftName = NormalizeName(left.name or left.itemName or left.item)
    local rightName = NormalizeName(right.name or right.itemName or right.item)
    return leftName ~= nil and rightName ~= nil and leftName == rightName
end

local function BuildAppendedBuyQueue(questEntries)
    local merged = {}
    local current = type(CCACHE_PeekAuctionBuyEntries) == "function" and CCACHE_PeekAuctionBuyEntries() or {}
    if type(current) == "table" then
        for _, entry in ipairs(current) do
            merged[#merged + 1] = CopyBuyEntry(entry)
        end
    end

    for _, incoming in ipairs(questEntries or {}) do
        local target
        for _, existing in ipairs(merged) do
            if BuyEntriesMatch(existing, incoming) then
                target = existing
                break
            end
        end

        if target then
            local added = tonumber(incoming.quantity or incoming.count or 0) or 0
            target.quantity = (tonumber(target.quantity or target.count or 0) or 0) + added
            target.count = target.quantity
            target.rawNeed = (tonumber(target.rawNeed or 0) or 0) + (tonumber(incoming.rawNeed or added) or added)
            target.capturedQuantity = (tonumber(target.capturedQuantity or target.quantity - added or 0) or 0) + added
            target.orders = (tonumber(target.orders or 0) or 0) + math.max(tonumber(incoming.orders or 0) or 0, 1)
            target.itemID = target.itemID or incoming.itemID
            target.link = target.link or incoming.link
            target.texture = target.texture or incoming.texture
        else
            merged[#merged + 1] = CopyBuyEntry(incoming)
        end
    end

    return merged, type(current) == "table" and #current or 0
end

local function GetTrackerAnchor()
    local tracker = _G.ObjectiveTrackerFrame or _G.ObjectiveTrackerFrameContainer or _G.QuestObjectiveTracker
    if tracker and tracker.GetObjectType then return tracker end
    return nil
end

local function EnsureButton()
    if button then return button end
    local parent = GetTrackerAnchor() or UIParent
    button = CreateFrame("Button", BUTTON_NAME, parent, "UIPanelButtonTemplate")
    button:SetSize(92, 18)
    button:SetText("Quest Buy")
    button:Hide()
    if button.SetFrameStrata then button:SetFrameStrata("HIGH") end
    if button.SetFrameLevel and parent.GetFrameLevel then button:SetFrameLevel((parent:GetFrameLevel() or 1) + 20) end

    button:SetScript("OnClick", function()
        local entries = CPP.BuildQuestAuctionBuyEntries and CPP.BuildQuestAuctionBuyEntries() or {}
        if #entries <= 0 then
            Print("No purchasable quest objective items were detected.")
            return
        end
        if type(CCACHE_StageAuctionBuyEntries) ~= "function" then
            Print("CraftCache Auction buy queue is unavailable.")
            return
        end
        local merged, existingCount = BuildAppendedBuyQueue(entries)
        local existingOrders = type(CCACHE_GetAuctionBuyOrderCount) == "function" and (tonumber(CCACHE_GetAuctionBuyOrderCount() or 0) or 0) or existingCount
        local staged = CCACHE_StageAuctionBuyEntries(merged, existingOrders + #entries, nil, true)
        if (tonumber(staged or 0) or 0) > 0 and CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
        if CCACHE_RequestOpenPanelRefresh then
            CCACHE_RequestOpenPanelRefresh(false, 0.05)
        elseif CCACHE_RefreshOpenPanel then
            CCACHE_RefreshOpenPanel()
        end
    end)

    button:SetScript("OnEnter", function(self)
        local entries = CPP.BuildQuestAuctionBuyEntries and CPP.BuildQuestAuctionBuyEntries() or {}
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("CraftCache Quest Buy", 1, 0.82, 0)
            GameTooltip:AddLine("Adds auction-buyable item objectives from your quest tracker to CraftCache Auction > Buy.", 1, 1, 1, true)
            if #entries > 0 then
                GameTooltip:AddLine(" ")
                for index, entry in ipairs(entries) do
                    if index > 6 then
                        GameTooltip:AddLine("...", 0.7, 0.7, 0.7)
                        break
                    end
                    GameTooltip:AddLine(tostring(entry.name or entry.itemID or "Item") .. " x" .. tostring(entry.quantity or 0), 0.7, 0.9, 1)
                end
            end
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    return button
end

local function AnchorButton()
    local b = EnsureButton()
    local tracker = GetTrackerAnchor()
    if tracker and b:GetParent() ~= tracker then
        b:SetParent(tracker)
    end
    b:ClearAllPoints()
    if tracker then
        b:SetPoint("TOPRIGHT", tracker, "TOPRIGHT", -34, -4)
    else
        b:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -220)
    end
end

local function UpdateButton()
    updateQueued = false
    local b = EnsureButton()
    AnchorButton()

    local tracker = GetTrackerAnchor()
    if CPP_IsEnabled and not CPP_IsEnabled() then
        b:Hide()
        return
    end
    if tracker and tracker.IsShown and not tracker:IsShown() then
        b:Hide()
        return
    end

    local entries = CPP.BuildQuestAuctionBuyEntries and CPP.BuildQuestAuctionBuyEntries() or {}
    if #entries > 0 and type(CCACHE_StageAuctionBuyEntries) == "function" then
        b:Show()
    else
        b:Hide()
    end
end

local function ScheduleUpdate()
    if updateQueued then return end
    updateQueued = true
    C_Timer.After(UPDATE_DELAY, UpdateButton)
end

function CPP_ScheduleQuestBuyButtonUpdate()
    ScheduleUpdate()
end

local function RegisterEventSafe(target, eventName)
    if target and type(target.RegisterEvent) == "function" then
        pcall(target.RegisterEvent, target, eventName)
    end
end

function CPP_StartQuestBuyButton()
    if frame then return end
    frame = CreateFrame("Frame")
    RegisterEventSafe(frame, "PLAYER_ENTERING_WORLD")
    RegisterEventSafe(frame, "QUEST_LOG_UPDATE")
    RegisterEventSafe(frame, "QUEST_ACCEPTED")
    RegisterEventSafe(frame, "QUEST_REMOVED")
    RegisterEventSafe(frame, "QUEST_WATCH_LIST_CHANGED")
    RegisterEventSafe(frame, "BAG_UPDATE_DELAYED")
    RegisterEventSafe(frame, "GET_ITEM_INFO_RECEIVED")
    frame:SetScript("OnEvent", ScheduleUpdate)
    EnsureButton()
    ScheduleUpdate()
end

local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function()
    CPP_StartQuestBuyButton()
end)
