-- BearMinimum OrderScout lead/status list helpers.
-- Split out of LeadsWindow.lua to reduce top-level local pressure.

function FormatDuration(seconds)
    seconds = tonumber(seconds) or 0
    if seconds < 0 then seconds = 0 end

    if seconds < 60 then
        return tostring(math.floor(seconds)) .. "s"
    end

    if seconds < 3600 then
        return tostring(math.floor(seconds / 60)) .. "m"
    end

    return tostring(math.floor(seconds / 3600)) .. "h " .. tostring(math.floor((seconds % 3600) / 60)) .. "m"
end

function GetLatestCustomerCommunicationAfterLead(item)
    if type(item) ~= "table" or not COS_GetCustomerRecord then
        return nil
    end

    local customerName = item.sender or item.customer or item.name or ""
    local record = COS_GetCustomerRecord(customerName)
    local threshold = tonumber(item.time) or 0
    local latest = tonumber(item.lastCommunicationTime) or 0
    local direction = item.lastCommunicationDirection
    local message = item.lastCommunicationMessage

    if latest <= threshold then
        latest = 0
        direction = nil
        message = nil
    end

    if record and type(record.history) == "table" then
        for _, event in ipairs(record.history) do
            local eventTime = tonumber(event and event.timestamp) or 0
            if event and (event.type == "whisper_in" or event.type == "whisper_out") and eventTime > threshold and eventTime >= latest then
                latest = eventTime
                direction = event.type == "whisper_out" and "out" or "in"
                message = tostring(event.message or "")
            end
        end
    end

    if latest > 0 then
        return {
            timestamp = latest,
            direction = direction == "out" and "out" or "in",
            message = message,
        }
    end

    return nil
end

function FormatLeadStatus(item)
    local now = time and time() or 0
    local queuedFor = now > 0 and item and item.time and (now - item.time) or 0
    local queueText = "|cffffd100Queued " .. FormatDuration(queuedFor) .. "|r"

    local customerText = ""
    if item and COS_IsPreviousCustomer and COS_IsPreviousCustomer(item.sender) then
        customerText = "  |cff808080•|r  |cff9fd7ffPrevious customer|r"
        item.previousCustomer = true
    elseif item then
        item.previousCustomer = false
    end

    local latestCommunication = GetLatestCustomerCommunicationAfterLead(item)
    if latestCommunication and latestCommunication.timestamp then
        local ago = now > 0 and (now - latestCommunication.timestamp) or 0
        if latestCommunication.direction == "out" then
            return queueText .. customerText .. "  |cff808080•|r  |cff40ff40Message sent " .. FormatDuration(ago) .. " ago|r"
        end

        return queueText .. customerText .. "  |cff808080•|r  |cff9fd7ffMessage received " .. FormatDuration(ago) .. " ago|r"
    end

    if item and item.responded then
        local respondedAgo = now > 0 and item.respondedTime and (now - item.respondedTime) or 0
        return queueText .. customerText .. "  |cff808080•|r  |cff40ff40Message sent " .. FormatDuration(respondedAgo) .. " ago|r"
    end

    return queueText .. customerText .. "  |cff808080•|r  |cffff7070No message sent|r"
end

function HighlightMatchedKeywordInLeadText(message, keyword)
    local text = tostring(message or "")
    local key = tostring(keyword or "")
    if text == "" or key == "" then
        return text
    end

    local lowerText = string.lower(text)
    local lowerKey = string.lower(key)
    local pieces = {}
    local cursor = 1

    while cursor <= #text do
        local startIndex, endIndex = string.find(lowerText, lowerKey, cursor, true)
        if not startIndex then
            table.insert(pieces, string.sub(text, cursor))
            break
        end

        if startIndex > cursor then
            table.insert(pieces, string.sub(text, cursor, startIndex - 1))
        end

        table.insert(pieces, "|cffffd200" .. string.sub(text, startIndex, endIndex) .. "|r")
        cursor = endIndex + 1
    end

    return table.concat(pieces)
end



function GetCustomerHistoryListSafe()
    if COS_GetCustomerHistoryList then
        return COS_GetCustomerHistoryList()
    end

    return {}
end

function CustomerMatchesContactsSearch(record, query)
    query = string.lower(tostring(query or ""))
    if query == "" then
        return true
    end

    local name = tostring(record and record.name or "")
    local baseName = name:match("^([^%-]+)") or name
    local customName = COS_GetContactDisplayNameOverride and COS_GetContactDisplayNameOverride(record or name) or ""
    local bnetDisplayName = record and COS_GetBNetDisplayName(record, nil, name) or ""
    local bnetFullName = record and COS_GetBNetGameFullName(record, nil) or ""
    local badges = COS_GetContactBadgeList and table.concat(COS_GetContactBadgeList(record or name), " ") or ""
    local haystack = string.lower(table.concat({
        name,
        baseName,
        customName,
        bnetDisplayName,
        bnetFullName,
        tostring(record and record.displayName or ""),
        tostring(record and record.bnetDisplayName or ""),
        tostring(record and record.bnetFullName or ""),
        tostring(record and record.bnetAccountName or ""),
        tostring(record and record.battleTag or ""),
        tostring(record and record.blizzardNote or ""),
        tostring(record and record.sourceLabel or ""),
        tostring(record and record.activeToon or ""),
        tostring(record and record.activeToonShort or ""),
        tostring(record and record.friendActivityText or ""),
        tostring(record and record.joinActivityText or ""),
        badges,
    }, " "))

    return string.find(haystack, query, 1, true) ~= nil
end
