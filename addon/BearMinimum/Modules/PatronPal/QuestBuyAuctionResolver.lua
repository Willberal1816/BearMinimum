local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

local BaseBuildQuestAuctionBuyEntries = CPP.BuildQuestAuctionBuyEntries
if type(BaseBuildQuestAuctionBuyEntries) ~= "function" then return end

local QUERY_TIMEOUT = 1.50
local QUERY_RECHECK = 0.05
local SEARCH_RETRY_DELAY = 0.10

local pending = {}
local pendingByName = {}
local active
local resolverScheduled = false
local batchHadImmediate = false
local batchHadConfirmed = false
local batchOpen = false

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
end

local SafeCall = BM_SafeCall

local Trim = BM_Trim

local StripText = BM_StripItemTextWithQuality

local function NormalizeName(name)
    name = StripText(name)
    if name == "" then return nil end
    return name:lower()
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

local function IsConfirmedItemObjective(objective)
    if type(objective) ~= "table" then return false end
    local enumItem = Enum and Enum.QuestObjectiveType and tonumber(Enum.QuestObjectiveType.Item) or nil

    local function Matches(value)
        if value == nil then return false end
        local numeric = tonumber(value)
        if numeric ~= nil then return numeric == (enumItem or 1) end
        return tostring(value):lower() == "item"
    end

    return Matches(objective.type) or Matches(objective.objectiveType)
end

local function GetActiveQuestIDs()
    local ids, seen = {}, {}
    if not (C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function") then
        return ids
    end

    local count = tonumber(SafeCall(C_QuestLog.GetNumQuestLogEntries) or 0) or 0
    for index = 1, count do
        local info = SafeCall(C_QuestLog.GetInfo, index)
        local questID = type(info) == "table" and tonumber(info.questID or 0) or 0
        if type(info) == "table" and not info.isHeader and questID > 0 and not seen[questID] then
            seen[questID] = true
            ids[#ids + 1] = questID
        end
    end
    return ids
end

local function QuestTitle(questID)
    if C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
        local title = SafeCall(C_QuestLog.GetTitleForQuestID, questID)
        if title and title ~= "" then return title end
    end
    return "Quest"
end

local function ReadQuestObjectives(questID)
    if not (C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function") then return {} end
    local objectives = SafeCall(C_QuestLog.GetQuestObjectives, questID)
    return type(objectives) == "table" and objectives or {}
end

local function BuildResolvedNameSet(entries)
    local set = {}
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        local name = NormalizeName(entry.name or entry.itemName or entry.item)
        if name then set[name] = true end
    end
    return set
end

local function CollectUnresolvedCandidates(resolvedEntries)
    local totals = {}
    local resolvedNames = BuildResolvedNameSet(resolvedEntries)

    for _, questID in ipairs(GetActiveQuestIDs()) do
        local title = QuestTitle(questID)
        for _, objective in ipairs(ReadQuestObjectives(questID)) do
            if type(objective) == "table" and objective.finished ~= true and IsConfirmedItemObjective(objective) then
                local name, parsedFulfilled, parsedRequired = ParseObjectiveText(objective.text)
                local fulfilled = tonumber(objective.numFulfilled or objective.fulfilled or parsedFulfilled or 0) or 0
                local required = tonumber(objective.numRequired or objective.required or parsedRequired or 0) or 0
                local missing = required - fulfilled
                local key = NormalizeName(name)
                if key and missing > 0 and not resolvedNames[key] then
                    local candidate = totals[key]
                    if not candidate then
                        candidate = { name = StripText(name), quantity = 0, questTitles = {} }
                        totals[key] = candidate
                    end
                    candidate.quantity = candidate.quantity + missing
                    candidate.questTitles[#candidate.questTitles + 1] = title
                end
            end
        end
    end

    local list = {}
    for _, candidate in pairs(totals) do list[#list + 1] = candidate end
    table.sort(list, function(a, b) return tostring(a.name or "") < tostring(b.name or "") end)
    return list
end

local function CopyEntry(entry)
    local copy = {}
    if type(entry) == "table" then
        for key, value in pairs(entry) do copy[key] = value end
    end
    return copy
end

local function EntriesMatch(left, right)
    if type(left) ~= "table" or type(right) ~= "table" then return false end
    local leftID = tonumber(left.itemID or left.itemId or 0) or 0
    local rightID = tonumber(right.itemID or right.itemId or 0) or 0
    if leftID > 0 and rightID > 0 then return leftID == rightID end
    local leftName = NormalizeName(left.name or left.itemName or left.item)
    local rightName = NormalizeName(right.name or right.itemName or right.item)
    return leftName ~= nil and rightName ~= nil and leftName == rightName
end

local function AppendToCraftCache(entries)
    if type(entries) ~= "table" or #entries <= 0 or type(CCACHE_StageAuctionBuyEntries) ~= "function" then return 0 end
    local merged = {}
    local current = type(CCACHE_PeekAuctionBuyEntries) == "function" and CCACHE_PeekAuctionBuyEntries() or {}
    if type(current) == "table" then
        for _, entry in ipairs(current) do merged[#merged + 1] = CopyEntry(entry) end
    end

    local addedCount = 0
    for _, incoming in ipairs(entries) do
        local target
        for _, existing in ipairs(merged) do
            if EntriesMatch(existing, incoming) then target = existing break end
        end

        local added = tonumber(incoming.quantity or incoming.count or 0) or 0
        if added > 0 then
            if target then
                target.quantity = (tonumber(target.quantity or target.count or 0) or 0) + added
                target.count = target.quantity
                target.rawNeed = (tonumber(target.rawNeed or 0) or 0) + (tonumber(incoming.rawNeed or added) or added)
                target.orders = (tonumber(target.orders or 0) or 0) + math.max(tonumber(incoming.orders or 0) or 0, 1)
                target.itemID = target.itemID or incoming.itemID
                target.link = target.link or incoming.link
                target.texture = target.texture or incoming.texture
            else
                merged[#merged + 1] = CopyEntry(incoming)
            end
            addedCount = addedCount + 1
        end
    end

    local existingOrders = type(CCACHE_GetAuctionBuyOrderCount) == "function" and (tonumber(CCACHE_GetAuctionBuyOrderCount() or 0) or 0) or (type(current) == "table" and #current or 0)
    CCACHE_StageAuctionBuyEntries(merged, existingOrders + addedCount, nil, true)

    local buyEntries = type(CCACHE_GetAuctionBuyEntries) == "function" and CCACHE_GetAuctionBuyEntries() or merged
    if type(CCACHE_EnsureAuctionPriceFirstScan) == "function" then SafeCall(CCACHE_EnsureAuctionPriceFirstScan, buyEntries) end
    if type(CCACHE_StartAuctionPriceFirstAutomation) == "function" then SafeCall(CCACHE_StartAuctionPriceFirstAutomation) end
    return addedCount
end

local function AuctionHouseVisible()
    if type(CCACHE_IsAuctionHouseVisible) == "function" then return CCACHE_IsAuctionHouseVisible() == true end
    local frame = _G.AuctionHouseFrame
    return frame and frame.IsShown and frame:IsShown() == true or false
end

local function PriceSorts()
    if Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price then
        return { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
    end
    return {}
end

local function TryAHCall(methodName, ...)
    if not C_AuctionHouse or type(C_AuctionHouse[methodName]) ~= "function" then return false end
    local ok = pcall(C_AuctionHouse[methodName], ...)
    return ok == true
end

local function SendBrowseSearch(name)
    if not name or name == "" then return false end
    local sorts = PriceSorts()
    if TryAHCall("SearchForItemKeys", name, sorts) then return true end
    local query = { searchString = name, sorts = sorts, filters = {}, itemClassFilters = {} }
    if TryAHCall("SendBrowseQuery", query) then return true end
    if TryAHCall("SendBrowseQuery", name, nil, nil, {}, sorts) then return true end
    if TryAHCall("SendBrowseQuery", name, 0, 0, {}, sorts) then return true end
    return false
end

local function CraftCacheScanBusy()
    if type(CCACHE_GetAuctionScanSearchSummary) ~= "function" then return false end
    local summary = SafeCall(CCACHE_GetAuctionScanSearchSummary)
    if type(summary) ~= "table" then return false end
    if type(summary.awaiting) == "table" then return true end
    return (tonumber(summary.remaining or 0) or 0) > 0 or (tonumber(summary.pending or 0) or 0) > 0
end

local function ItemIDFromKey(itemKey)
    if type(itemKey) ~= "table" then return nil end
    local itemID = tonumber(itemKey.itemID or itemKey.itemId or 0) or 0
    return itemID > 0 and itemID or nil
end

local function ItemNameFromResult(result, itemID, itemKey)
    if type(result) == "table" then
        local name = result.itemName or result.name
        if name and name ~= "" then return name end
    end

    if itemKey and C_AuctionHouse and type(C_AuctionHouse.GetItemKeyInfo) == "function" then
        local info = SafeCall(C_AuctionHouse.GetItemKeyInfo, itemKey)
        if type(info) == "table" then
            local name = info.itemName or info.name
            if name and name ~= "" then return name end
        end
    end

    if itemID and C_Item and type(C_Item.GetItemInfo) == "function" then
        local name = SafeCall(C_Item.GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    if itemID and type(GetItemInfo) == "function" then
        local name = SafeCall(GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    return nil
end

local function ItemDetails(itemID, fallbackName)
    local info = { itemID = itemID, name = fallbackName }
    local name, link, _, _, _, _, _, _, _, _, texture
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        name, link, _, _, _, _, _, _, _, _, texture = SafeCall(C_Item.GetItemInfo, itemID)
    elseif type(GetItemInfo) == "function" then
        name, link, _, _, _, _, _, _, _, _, texture = SafeCall(GetItemInfo, itemID)
    end
    info.name = name or fallbackName
    info.link = link
    info.texture = texture
    if not name and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then SafeCall(C_Item.RequestLoadItemDataByID, itemID) end
    return info
end

local function FindExactBrowseResult(candidate)
    if not (C_AuctionHouse and type(C_AuctionHouse.GetBrowseResults) == "function") then return nil end
    local results = SafeCall(C_AuctionHouse.GetBrowseResults)
    if type(results) ~= "table" then return nil end
    local wanted = NormalizeName(candidate and candidate.name)
    if not wanted then return nil end

    for _, result in ipairs(results) do
        if type(result) == "table" then
            local itemKey = result.itemKey
            local itemID = tonumber(result.itemID or 0) or ItemIDFromKey(itemKey)
            local name = ItemNameFromResult(result, itemID, itemKey)
            if itemID and NormalizeName(name) == wanted then
                return ItemDetails(itemID, name or candidate.name)
            end
        end
    end
    return nil
end

local function FinishBatchIfDone()
    if active or #pending > 0 then return end
    if batchOpen and not batchHadImmediate and not batchHadConfirmed then
        Print("No purchasable quest objective items were detected.")
    end
    batchOpen = false
    batchHadImmediate = false
    batchHadConfirmed = false
end

local StartResolver

local function ConfirmActive(info)
    local candidate = active
    if not candidate then return end
    active = nil
    pendingByName[NormalizeName(candidate.name) or ""] = nil

    local entry = {
        itemID = info.itemID,
        name = info.name or candidate.name,
        link = info.link,
        texture = info.texture,
        quantity = candidate.quantity,
        count = candidate.quantity,
        orders = math.max(#(candidate.questTitles or {}), 1),
        rawNeed = candidate.quantity,
        source = "PatronPal Quest",
        questTitles = candidate.questTitles,
    }
    if AppendToCraftCache({ entry }) > 0 then batchHadConfirmed = true end
    StartResolver(QUERY_RECHECK)
end

local function FailActive()
    local candidate = active
    if not candidate then return end
    active = nil
    pendingByName[NormalizeName(candidate.name) or ""] = nil
    StartResolver(QUERY_RECHECK)
end

local function CheckActive()
    resolverScheduled = false
    if not active then
        StartResolver(0)
        return
    end
    if not AuctionHouseVisible() then return end

    local info = FindExactBrowseResult(active)
    if info and tonumber(info.itemID or 0) and tonumber(info.itemID or 0) > 0 then
        ConfirmActive(info)
        return
    end

    local now = GetTime and GetTime() or 0
    if now >= (tonumber(active.deadline or 0) or 0) then
        FailActive()
        return
    end
    StartResolver(QUERY_RECHECK)
end

StartResolver = function(delay)
    if resolverScheduled then return end
    if not AuctionHouseVisible() then return end

    if active then
        resolverScheduled = true
        C_Timer.After(delay or QUERY_RECHECK, CheckActive)
        return
    end

    if #pending <= 0 then
        FinishBatchIfDone()
        return
    end

    if CraftCacheScanBusy() then
        resolverScheduled = true
        C_Timer.After(SEARCH_RETRY_DELAY, function() resolverScheduled = false; StartResolver(0) end)
        return
    end

    if C_AuctionHouse and type(C_AuctionHouse.IsThrottledMessageSystemReady) == "function" then
        local ready = SafeCall(C_AuctionHouse.IsThrottledMessageSystemReady)
        if ready == false then
            resolverScheduled = true
            C_Timer.After(SEARCH_RETRY_DELAY, function() resolverScheduled = false; StartResolver(0) end)
            return
        end
    end

    local candidate = table.remove(pending, 1)
    if not SendBrowseSearch(candidate.name) then
        pendingByName[NormalizeName(candidate.name) or ""] = nil
        StartResolver(SEARCH_RETRY_DELAY)
        return
    end

    local now = GetTime and GetTime() or 0
    candidate.deadline = now + QUERY_TIMEOUT
    active = candidate
    resolverScheduled = true
    C_Timer.After(QUERY_RECHECK, CheckActive)
end

local function EnqueueCandidates(candidates)
    local added = 0
    for _, candidate in ipairs(candidates or {}) do
        local key = NormalizeName(candidate.name)
        if key and not pendingByName[key] then
            pendingByName[key] = candidate
            pending[#pending + 1] = candidate
            added = added + 1
        end
    end
    return added
end

local function BuildResolverEntries()
    local entries, questCount = BaseBuildQuestAuctionBuyEntries()
    entries = type(entries) == "table" and entries or {}
    local unresolved = CollectUnresolvedCandidates(entries)
    for _, candidate in ipairs(unresolved) do
        entries[#entries + 1] = {
            name = candidate.name,
            quantity = candidate.quantity,
            count = candidate.quantity,
            source = "PatronPal Quest",
            unresolvedQuestObjective = true,
        }
    end
    table.sort(entries, function(a, b) return tostring(a.name or a.itemID or "") < tostring(b.name or b.itemID or "") end)
    return entries, questCount
end

CPP.BuildQuestAuctionResolverEntries = BuildResolverEntries

local function HandleQuestBuyClick()
    local resolvedEntries = BaseBuildQuestAuctionBuyEntries()
    resolvedEntries = type(resolvedEntries) == "table" and resolvedEntries or {}
    local unresolved = CollectUnresolvedCandidates(resolvedEntries)

    batchOpen = true
    batchHadImmediate = false
    batchHadConfirmed = false

    if #resolvedEntries > 0 and AppendToCraftCache(resolvedEntries) > 0 then batchHadImmediate = true end
    local unresolvedAdded = EnqueueCandidates(unresolved)

    if batchHadImmediate or unresolvedAdded > 0 then
        if CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
        if type(CCACHE_RequestOpenPanelRefresh) == "function" then
            CCACHE_RequestOpenPanelRefresh(false, 0.05)
        elseif type(CCACHE_RefreshOpenPanel) == "function" then
            CCACHE_RefreshOpenPanel()
        end
        StartResolver(0)
        return
    end

    batchOpen = false
    Print("No purchasable quest objective items were detected.")
end

local function InstallButtonHandler()
    local button = _G.BearMinimumQuestBuyButton
    if not button or type(button.SetScript) ~= "function" then return false end
    button:SetScript("OnClick", HandleQuestBuyClick)
    return true
end

local function ScheduleButtonHandler()
    if InstallButtonHandler() then return end
    C_Timer.After(0, InstallButtonHandler)
end

local frame = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "AUCTION_HOUSE_SHOW",
    "AUCTION_HOUSE_CLOSED",
    "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY",
}) do
    pcall(frame.RegisterEvent, frame, eventName)
end
frame:SetScript("OnEvent", function(_, eventName)
    if eventName == "PLAYER_LOGIN" or eventName == "PLAYER_ENTERING_WORLD" then
        ScheduleButtonHandler()
        return
    end
    if eventName == "AUCTION_HOUSE_CLOSED" then
        if active then
            table.insert(pending, 1, active)
            active = nil
        end
        resolverScheduled = false
        return
    end
    if eventName == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" and active then
        local info = FindExactBrowseResult(active)
        if info and tonumber(info.itemID or 0) and tonumber(info.itemID or 0) > 0 then ConfirmActive(info) return end
    end
    StartResolver(0)
end)

ScheduleButtonHandler()
if type(CPP_ScheduleQuestBuyButtonUpdate) == "function" then CPP_ScheduleQuestBuyButtonUpdate() end
