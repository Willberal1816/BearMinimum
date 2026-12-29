-- BearMinimum OrderScout active lead dedupe/compaction helpers.
-- Keeps active lead cleanup out of the main database module.

local PRIVATE_LEAD_HISTORY_CHANNELS = {
    ["whisper"] = true,
    ["bnet whisper"] = true,
}

local Trim = BM_Trim

local function StripSimpleChatMarkup(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    return Trim(text)
end

local function NormalizeCustomerKey(name)
    name = Trim(name)
    if name == "" then
        return ""
    end

    return name:lower()
end

local function NormalizeBaseCustomerKey(name)
    local key = NormalizeCustomerKey(name)
    if key == "" then
        return ""
    end

    return key:match("^([^%-]+)") or key
end

local function NormalizeMessageKey(message)
    return Trim(message):lower():gsub("%s+", " ")
end

local function GetLeadNormalizedSenderKey(lead)
    return NormalizeCustomerKey(type(lead) == "table" and lead.sender or "")
end

local function IsPrivateMatchedLead(lead)
    if type(lead) ~= "table" then
        return false
    end

    local channelKey = NormalizeMessageKey(lead.channel)
    return PRIVATE_LEAD_HISTORY_CHANNELS[channelKey] == true
        or lead.privateWhisperAutoReply == true
        or lead.conversationType == "character"
        or lead.conversationType == "bnet"
        or lead.replyTransport == "character"
        or lead.replyTransport == "bnet"
end

local function GetLeadResolvedCraftKey(lead)
    if type(lead) ~= "table" then
        return ""
    end

    local analysis = type(lead.craftAnalysis) == "table" and lead.craftAnalysis or nil
    local itemID = tonumber(analysis and (analysis.itemID or analysis.itemId) or lead.itemID or lead.itemId)
    if itemID and itemID > 0 then
        return "item:" .. tostring(itemID)
    end

    local label = analysis and (analysis.itemLink or analysis.itemName or analysis.query or analysis.recipeLink or analysis.recipeName)
    label = label or lead.itemLink or lead.itemName or lead.query or lead.recipeLink or lead.recipeName
    label = StripSimpleChatMarkup(label)
    label = label:gsub("^%[", ""):gsub("%]$", "")
    label = Trim(label:lower():gsub("%s+", " "))
    if label ~= "" then
        return "itemname:" .. label
    end

    local recipeID = tonumber(analysis and (analysis.recipeID or analysis.recipeId) or lead.recipeID or lead.recipeId)
    if recipeID and recipeID > 0 then
        return "recipe:" .. tostring(recipeID)
    end

    return ""
end

local function GetLeadMessageKey(lead)
    return NormalizeMessageKey(type(lead) == "table" and lead.message or "")
end

local function IsPrivateNoItemMatchedLead(lead)
    if not IsPrivateMatchedLead(lead) then
        return false
    end

    if lead.noItemIntentOnly == true or lead.craftAutoReplyRoleKey == "noItem" then
        return true
    end

    return GetLeadResolvedCraftKey(lead) == ""
end

local function AddMatchedLeadDedupeKey(keys, prefix, value)
    value = Trim(value)
    if value ~= "" then
        keys[#keys + 1] = prefix .. value
    end
end

local function GetMatchedLeadDedupeKeys(lead)
    local keys = {}
    local senderKey = GetLeadNormalizedSenderKey(lead)
    if senderKey == "" then
        return keys
    end

    local senderKeys = { senderKey }
    local baseKey = NormalizeBaseCustomerKey(type(lead) == "table" and lead.sender or "")
    if baseKey ~= "" and baseKey ~= senderKey then
        senderKeys[#senderKeys + 1] = baseKey
    end

    for _, key in ipairs(senderKeys) do
        AddMatchedLeadDedupeKey(keys, key .. "|line:", tostring(type(lead) == "table" and lead.chatLineID or ""))
        AddMatchedLeadDedupeKey(keys, key .. "|craft:", GetLeadResolvedCraftKey(lead))
        AddMatchedLeadDedupeKey(keys, key .. "|msg:", GetLeadMessageKey(lead))
    end
    return keys
end

local function MergeMatchedLead(existing, incoming)
    if type(existing) ~= "table" or type(incoming) ~= "table" then
        return existing
    end

    existing.lastActivityTime = math.max(tonumber(existing.lastActivityTime) or 0, tonumber(incoming.lastActivityTime) or tonumber(incoming.time) or 0)
    existing.lastCommunicationTime = math.max(tonumber(existing.lastCommunicationTime) or 0, tonumber(incoming.lastCommunicationTime) or tonumber(incoming.time) or 0)
    existing.responded = existing.responded or incoming.responded or false
    existing.respondedTime = tonumber(existing.respondedTime) or tonumber(incoming.respondedTime)
    existing.customerRepliedAfterLead = existing.customerRepliedAfterLead or incoming.customerRepliedAfterLead or false
    existing.craftAnalysis = existing.craftAnalysis or incoming.craftAnalysis
    existing.craftSuggestion = existing.craftSuggestion or incoming.craftSuggestion
    existing.chatLineID = existing.chatLineID or incoming.chatLineID
    existing.senderGUID = existing.senderGUID or incoming.senderGUID
    existing.senderClass = existing.senderClass or incoming.senderClass
    return existing
end

local function FindMatchedLeadByDedupeKey(profile, incoming)
    local incomingKeys = GetMatchedLeadDedupeKeys(incoming)
    if #incomingKeys == 0 then
        return nil
    end

    local incomingKeySet = {}
    for _, key in ipairs(incomingKeys) do
        incomingKeySet[key] = true
    end

    for _, lead in ipairs(profile.matchedMessages or {}) do
        for _, existingKey in ipairs(GetMatchedLeadDedupeKeys(lead)) do
            if incomingKeySet[existingKey] then
                return lead
            end
        end
    end

    return nil
end

function BearMinimum_OrderScout_CompactMatchedMessages(profile)
    if type(profile) ~= "table" or type(profile.matchedMessages) ~= "table" then
        return false
    end

    local changed = false
    local kept = {}
    local seen = {}
    for _, lead in ipairs(profile.matchedMessages) do
        local existing
        if IsPrivateNoItemMatchedLead(lead) then
            changed = true
        else
            local keys = GetMatchedLeadDedupeKeys(lead)
            for _, key in ipairs(keys) do
                existing = seen[key]
                if existing then
                    break
                end
            end

            if existing then
                MergeMatchedLead(existing, lead)
                changed = true
            else
                kept[#kept + 1] = lead
                for _, key in ipairs(keys) do
                    seen[key] = lead
                end
            end
        end
    end

    if not changed then
        return false
    end

    for i = #profile.matchedMessages, 1, -1 do
        profile.matchedMessages[i] = nil
    end
    for index, lead in ipairs(kept) do
        profile.matchedMessages[index] = lead
    end
    return true
end

function BearMinimum_OrderScout_CoalesceMatchedLead(profile, incoming)
    if type(profile) ~= "table" or type(profile.matchedMessages) ~= "table" or type(incoming) ~= "table" then
        return nil
    end

    if IsPrivateNoItemMatchedLead(incoming) then
        return false
    end

    local existing = FindMatchedLeadByDedupeKey(profile, incoming)
    if existing then
        return MergeMatchedLead(existing, incoming)
    end

    return nil
end
