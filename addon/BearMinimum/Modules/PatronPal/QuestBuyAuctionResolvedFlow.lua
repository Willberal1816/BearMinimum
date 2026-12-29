BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = BearMinimum.PatronPal or {}

local CPP = BearMinimum.PatronPal
local QUERY_TIMEOUT = 1.50
local QUERY_RECHECK = 0.05
local SEARCH_RETRY_DELAY = 0.10
local NO_RESULT_EVENT_GRACE = 0.30
local SESSION_RESTORE_DELAY = 0.30

local pending = {}
local active
local resolverScheduled = false
local batchOpen = false
local batchHadConfirmed = false
local capturedQuestNames = {}
local restoreCapturedOnNextAuctionShow = false
local restoreScheduled = false

local SafeCall = BM_SafeCall

local Trim = BM_Trim

local NormalizeName = BM_NormalizeItemText

local function Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    end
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

local function ItemIDFromKey(itemKey)
    if type(itemKey) ~= "table" then return nil end
    local itemID = tonumber(itemKey.itemID or itemKey.itemId or 0) or 0
    return itemID > 0 and itemID or nil
end

local function LowestPositive(...)
    local lowest
    for index = 1, select("#", ...) do
        local value = tonumber(select(index, ...) or 0) or 0
        if value > 0 and (not lowest or value < lowest) then lowest = value end
    end
    return lowest
end

local function BrowseResultPrice(result)
    if type(result) ~= "table" then return nil end
    local unit = LowestPositive(result.unitPrice, result.minPrice, result.price)
    if unit then return unit end
    local buyout = tonumber(result.buyoutAmount or result.buyout or 0) or 0
    local quantity = tonumber(result.quantity or result.totalQuantity or 0) or 0
    if buyout > 0 and quantity > 1 then return math.floor((buyout / quantity) + 0.5) end
    if buyout > 0 then return buyout end
    return LowestPositive(result.minBid, result.bidAmount)
end

local function ResultName(result, itemID, itemKey)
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
    if itemID and itemID > 0 and C_Item and type(C_Item.GetItemInfo) == "function" then
        local name = SafeCall(C_Item.GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    if itemID and itemID > 0 and type(GetItemInfo) == "function" then
        local name = SafeCall(GetItemInfo, itemID)
        if name and name ~= "" then return name end
    end
    return nil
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
            local itemID = tonumber(result.itemID or 0) or 0
            if itemID <= 0 then itemID = ItemIDFromKey(itemKey) or 0 end
            local name = ResultName(result, itemID, itemKey)
            if itemID > 0 and NormalizeName(name) == wanted then
                local link, texture
                if C_Item and type(C_Item.GetItemInfo) == "function" then
                    local _, itemLink, _, _, _, _, _, _, _, itemTexture = SafeCall(C_Item.GetItemInfo, itemID)
                    link, texture = itemLink, itemTexture
                elseif type(GetItemInfo) == "function" then
                    local _, itemLink, _, _, _, _, _, _, _, itemTexture = SafeCall(GetItemInfo, itemID)
                    link, texture = itemLink, itemTexture
                end
                return {
                    itemID = itemID,
                    name = name or candidate.name,
                    link = link,
                    texture = texture,
                    price = BrowseResultPrice(result),
                }
            end
        end
    end
    return nil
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

local function RememberCapturedEntries(entries)
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        local key = NormalizeName(entry and (entry.name or entry.itemName or entry.item))
        if key then capturedQuestNames[key] = true end
    end
end

local function QueueContainsEntry(candidate)
    local current = type(CCACHE_PeekAuctionBuyEntries) == "function" and CCACHE_PeekAuctionBuyEntries() or {}
    for _, entry in ipairs(type(current) == "table" and current or {}) do
        if EntriesMatch(entry, candidate) then return true end
    end
    return false
end

local function PendingContainsName(name)
    local wanted = NormalizeName(name)
    if not wanted then return false end
    if active and NormalizeName(active.name) == wanted then return true end
    for _, candidate in ipairs(pending) do
        if NormalizeName(candidate and candidate.name) == wanted then return true end
    end
    return false
end

local function StageEntries(entries, price)
    if type(entries) ~= "table" or #entries <= 0 or type(CCACHE_StageAuctionBuyEntries) ~= "function" then return 0 end

    if price and price > 0 and type(CCACHE_SaveAuctionPrice) == "function" then
        for _, entry in ipairs(entries) do
            if type(entry) == "table" and tonumber(entry.itemID or 0) and tonumber(entry.itemID or 0) > 0 then
                SafeCall(CCACHE_SaveAuctionPrice, entry.itemID, entry.name, price, "Quest Buy exact AH result", { link = entry.link, sourceItem = entry })
            end
        end
    end

    local current = type(CCACHE_PeekAuctionBuyEntries) == "function" and CCACHE_PeekAuctionBuyEntries() or {}
    local merged = {}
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
    if addedCount > 0 then RememberCapturedEntries(entries) end

    local buyEntries = type(CCACHE_GetAuctionBuyEntries) == "function" and CCACHE_GetAuctionBuyEntries() or merged
    if type(CCACHE_EnsureAuctionPriceFirstScan) == "function" then SafeCall(CCACHE_EnsureAuctionPriceFirstScan, buyEntries) end
    if type(CCACHE_StartAuctionPriceFirstAutomation) == "function" then SafeCall(CCACHE_StartAuctionPriceFirstAutomation) end
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
    return addedCount
end

local function FinishBatchIfDone()
    if active or #pending > 0 then return end
    if batchOpen and not batchHadConfirmed then
        Print("No purchasable quest objective items were detected.")
    end
    batchOpen = false
    batchHadConfirmed = false
end

local StartResolver

local function ConfirmActive(info)
    local candidate = active
    if not candidate then return end
    active = nil
    local entry = {
        itemID = info.itemID,
        name = info.name or candidate.name,
        link = info.link,
        texture = info.texture,
        quantity = candidate.quantity,
        count = candidate.quantity,
        orders = math.max(tonumber(candidate.orders or 0) or 0, 1),
        rawNeed = candidate.quantity,
        source = "PatronPal Quest",
    }
    if StageEntries({ entry }, info.price) > 0 then batchHadConfirmed = true end
    StartResolver(QUERY_RECHECK)
end

local function FailActive()
    active = nil
    StartResolver(QUERY_RECHECK)
end

local function CheckActive()
    resolverScheduled = false
    if not active then StartResolver(0) return end
    if not AuctionHouseVisible() then return end

    local info = FindExactBrowseResult(active)
    if info then ConfirmActive(info) return end

    local now = GetTime and GetTime() or 0
    local deadline = tonumber(active.noResultDeadline or active.deadline or 0) or 0
    if now >= deadline then FailActive() return end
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
        StartResolver(SEARCH_RETRY_DELAY)
        return
    end

    candidate.deadline = (GetTime and GetTime() or 0) + QUERY_TIMEOUT
    candidate.noResultDeadline = nil
    active = candidate
    resolverScheduled = true
    C_Timer.After(delay or QUERY_RECHECK, CheckActive)
end

local function RestoreCapturedQuestEntries()
    restoreScheduled = false
    if not restoreCapturedOnNextAuctionShow or not AuctionHouseVisible() then return end
    restoreCapturedOnNextAuctionShow = false
    if not next(capturedQuestNames) then return end

    local BuildQuestEntries = CPP.BuildQuestAuctionResolverEntries or CPP.BuildQuestAuctionBuyEntries
    local entries = type(BuildQuestEntries) == "function" and BuildQuestEntries() or {}
    entries = type(entries) == "table" and entries or {}
    local stillActive = {}
    local immediate = {}

    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            local key = NormalizeName(entry.name or entry.itemName or entry.item)
            if key and capturedQuestNames[key] then
                stillActive[key] = true
                if not QueueContainsEntry(entry) then
                    if entry.unresolvedQuestObjective == true then
                        local quantity = tonumber(entry.quantity or entry.count or 0) or 0
                        if quantity > 0 and not PendingContainsName(entry.name or entry.itemName) then
                            pending[#pending + 1] = {
                                name = entry.name or entry.itemName,
                                quantity = quantity,
                                orders = tonumber(entry.orders or 1) or 1,
                            }
                        end
                    else
                        immediate[#immediate + 1] = entry
                    end
                end
            end
        end
    end

    for key in pairs(capturedQuestNames) do
        if not stillActive[key] then capturedQuestNames[key] = nil end
    end

    if #immediate > 0 then StageEntries(immediate) end
    if #pending > 0 then StartResolver(0) end
end

local function ScheduleCapturedQuestRestore()
    if restoreScheduled or not restoreCapturedOnNextAuctionShow then return end
    restoreScheduled = true
    C_Timer.After(SESSION_RESTORE_DELAY, RestoreCapturedQuestEntries)
end

local function HandleQuestBuyClick()
    pending = {}
    active = nil
    resolverScheduled = false
    batchOpen = true
    batchHadConfirmed = false

    local BuildQuestEntries = CPP.BuildQuestAuctionResolverEntries or CPP.BuildQuestAuctionBuyEntries
    local entries = type(BuildQuestEntries) == "function" and BuildQuestEntries() or {}
    entries = type(entries) == "table" and entries or {}

    local immediate = {}
    local seenPending = {}
    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            if entry.unresolvedQuestObjective == true then
                local key = NormalizeName(entry.name or entry.itemName)
                local quantity = tonumber(entry.quantity or entry.count or 0) or 0
                if key and quantity > 0 and not seenPending[key] then
                    seenPending[key] = true
                    pending[#pending + 1] = {
                        name = entry.name or entry.itemName,
                        quantity = quantity,
                        orders = tonumber(entry.orders or 1) or 1,
                    }
                end
            else
                immediate[#immediate + 1] = entry
            end
        end
    end

    if #immediate > 0 and StageEntries(immediate) > 0 then batchHadConfirmed = true end

    if batchHadConfirmed or #pending > 0 then
        if CPP.ShowItemsCapturedAuctionWarning then CPP.ShowItemsCapturedAuctionWarning() end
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

local function ScheduleButtonHandler(delay)
    if delay == nil and InstallButtonHandler() then return end
    C_Timer.After(delay or 0, InstallButtonHandler)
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
        ScheduleButtonHandler(0.05)
        return
    end
    if eventName == "AUCTION_HOUSE_CLOSED" then
        if active then table.insert(pending, 1, active) end
        active = nil
        resolverScheduled = false
        restoreScheduled = false
        if next(capturedQuestNames) then restoreCapturedOnNextAuctionShow = true end
        return
    end
    if eventName == "AUCTION_HOUSE_SHOW" then
        ScheduleCapturedQuestRestore()
        StartResolver(0)
        return
    end
    if eventName == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" and active then
        local info = FindExactBrowseResult(active)
        if info then ConfirmActive(info) return end
        local now = GetTime and GetTime() or 0
        local shortDeadline = now + NO_RESULT_EVENT_GRACE
        local currentDeadline = tonumber(active.deadline or 0) or 0
        if currentDeadline <= 0 or shortDeadline < currentDeadline then
            active.noResultDeadline = shortDeadline
        end
        StartResolver(QUERY_RECHECK)
        return
    end
    StartResolver(0)
end)

ScheduleButtonHandler()
