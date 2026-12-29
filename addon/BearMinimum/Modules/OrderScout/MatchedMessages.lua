-- BearMinimum OrderScout matched lead persistence helpers.
-- Keeps lead storage/prune/responded operations out of the main database module.

local MAX_MATCHED_MESSAGES = 50
local DEFAULT_LEAD_EXPIRATION_SECONDS = 5 * 60
local RESPONDED_LEAD_EXPIRATION_SECONDS = 5 * 60
local MATCHED_MESSAGE_ADD_PRUNE_INTERVAL_SECONDS = 15

local leadSequence = 0
local lastMatchedMessageAddPruneAt = 0

local LEAD_EXPIRATION_VALUES = {
    [0] = true,
    [30] = true,
    [60] = true,
    [120] = true,
    [180] = true,
    [300] = true,
}

local Trim = BM_Trim

local function ResolveCustomerName(name)
    if COS_ResolveCustomerName then
        return COS_ResolveCustomerName(name)
    end

    return Trim(name)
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

local function LeadMatchesCustomerName(lead, name)
    if type(lead) ~= "table" then
        return false
    end

    local targetKey = NormalizeCustomerKey(name)
    local targetBaseKey = NormalizeBaseCustomerKey(name)
    if targetKey == "" and targetBaseKey == "" then
        return false
    end

    local candidates = {
        lead.sender,
        lead.customerName,
        lead.name,
        lead.sourceRecordName,
        lead.displayName,
        lead.bnetDisplayName,
        lead.bnetFullName,
        lead.bnetCharacterName,
    }

    if lead.bnetCharacterName and lead.bnetRealmName then
        candidates[#candidates + 1] = tostring(lead.bnetCharacterName) .. "-" .. tostring(lead.bnetRealmName)
    end

    for _, value in ipairs(candidates) do
        local valueKey = NormalizeCustomerKey(value)
        local valueBaseKey = NormalizeBaseCustomerKey(value)
        if valueKey ~= "" and (valueKey == targetKey or valueKey == targetBaseKey) then
            return true
        end
        if valueBaseKey ~= "" and (valueBaseKey == targetKey or valueBaseKey == targetBaseKey) then
            return true
        end
    end

    return false
end

function COS_RemoveMatchedMessagesForCustomer(name, options)
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local messages = profile and profile.matchedMessages or nil
    if type(messages) ~= "table" then
        return 0
    end

    local removed = 0
    for i = #messages, 1, -1 do
        if LeadMatchesCustomerName(messages[i], name) then
            table.remove(messages, i)
            removed = removed + 1
        end
    end

    if removed > 0 then
        if BearMinimum_UpdateMinimapUnreadAlert then
            BearMinimum_UpdateMinimapUnreadAlert()
        end
        if BearMinimum_OrderScout_RefreshChatBadges then
            BearMinimum_OrderScout_RefreshChatBadges()
        end
        if BearMinimum_OrderScout_RefreshContactsView then
            BearMinimum_OrderScout_RefreshContactsView()
        end
    end

    return removed
end

local function NewLeadID(timestamp)
    leadSequence = leadSequence + 1
    return tostring(timestamp or 0) .. ":" .. tostring(leadSequence)
end

local function ClampExpirationSeconds(seconds)
    seconds = tonumber(seconds) or 0
    if seconds < 0 then
        return 0
    end

    return seconds
end

local function NormalizeLeadExpirationSeconds(seconds)
    seconds = ClampExpirationSeconds(seconds)
    if LEAD_EXPIRATION_VALUES[seconds] then
        return seconds
    end

    return DEFAULT_LEAD_EXPIRATION_SECONDS
end

function COS_SetLeadExpirationSeconds(seconds)
    COS_ProfileDB().leadExpirationSeconds = NormalizeLeadExpirationSeconds(seconds)
end

function COS_PruneMatchedMessages(options)
    options = type(options) == "table" and options or {}
    local recheckKnownCrafters = options.recheckKnownCrafters == true
    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    local unrespondedExpiration = NormalizeLeadExpirationSeconds(profile.leadExpirationSeconds or DEFAULT_LEAD_EXPIRATION_SECONDS)

    local now = time and time() or 0
    if now <= 0 then
        return
    end

    for i = #profile.matchedMessages, 1, -1 do
        local lead = profile.matchedMessages[i]
        if lead and not lead.id then
            lead.id = NewLeadID(lead.time or now)
        end

        if lead and recheckKnownCrafters and not lead.keepWithoutKnownCrafter and COS_ShouldDiscardLeadWithoutKnownCrafter and COS_ShouldDiscardLeadWithoutKnownCrafter(lead) then
            table.remove(profile.matchedMessages, i)
        elseif lead and lead.responded then
            lead.respondedTime = tonumber(lead.respondedTime) or now
            local activityTime = tonumber(lead.lastActivityTime) or tonumber(lead.lastCommunicationTime) or tonumber(lead.respondedTime) or now
            if (now - activityTime) >= RESPONDED_LEAD_EXPIRATION_SECONDS then
                table.remove(profile.matchedMessages, i)
            end
        elseif lead and unrespondedExpiration > 0 then
            local activityTime = tonumber(lead.lastActivityTime) or tonumber(lead.lastCommunicationTime) or tonumber(lead.time) or 0
            if activityTime > 0 and (now - activityTime) >= unrespondedExpiration then
                table.remove(profile.matchedMessages, i)
            end
        end
    end

    if BearMinimum_OrderScout_CompactMatchedMessages then
        BearMinimum_OrderScout_CompactMatchedMessages(profile)
    end
end

function COS_GetNextMatchedMessageExpirationAt()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local messages = type(profile) == "table" and profile.matchedMessages or nil
    if type(messages) ~= "table" then
        return nil
    end

    local unrespondedExpiration = NormalizeLeadExpirationSeconds(profile.leadExpirationSeconds or DEFAULT_LEAD_EXPIRATION_SECONDS)
    local nextExpirationAt

    for _, lead in ipairs(messages) do
        if type(lead) == "table" then
            local expirationSeconds
            local activityTime

            if lead.responded then
                expirationSeconds = RESPONDED_LEAD_EXPIRATION_SECONDS
                activityTime = tonumber(lead.lastActivityTime)
                    or tonumber(lead.lastCommunicationTime)
                    or tonumber(lead.respondedTime)
                    or tonumber(lead.time)
                    or 0
            elseif unrespondedExpiration > 0 then
                expirationSeconds = unrespondedExpiration
                activityTime = tonumber(lead.lastActivityTime)
                    or tonumber(lead.lastCommunicationTime)
                    or tonumber(lead.time)
                    or 0
            end

            if expirationSeconds and activityTime and activityTime > 0 then
                local expirationAt = activityTime + expirationSeconds
                if not nextExpirationAt or expirationAt < nextExpirationAt then
                    nextExpirationAt = expirationAt
                end
            end
        end
    end

    return nextExpirationAt
end

function COS_AddMatchedMessage(messageData)
    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}
    profile.maxMatchedMessages = profile.maxMatchedMessages or MAX_MATCHED_MESSAGES

    messageData = messageData or {}
    messageData.time = messageData.time or (time and time() or 0)
    messageData.id = messageData.id or NewLeadID(messageData.time)
    messageData.responded = messageData.responded and true or false
    if messageData.previousCustomer == nil then
        messageData.previousCustomer = COS_IsPreviousCustomer(messageData.sender)
    else
        messageData.previousCustomer = messageData.previousCustomer and true or false
    end
    if messageData.sender and messageData.senderClass then
        COS_CachePlayerClass(messageData.sender, messageData.senderClass)
    end

    if COS_BenchListPolicyApplyLead then
        local policy = COS_BenchListPolicyApplyLead(messageData, { lead = messageData, event = messageData.event, channelName = messageData.channel, source = "matched_message" })
        if policy and policy.canCreateLead == false then
            return nil
        end
    end

    if not messageData.keepWithoutKnownCrafter and messageData.bearMinimumNoKnownCrafterChecked ~= true and COS_ShouldDiscardLeadWithoutKnownCrafter and COS_ShouldDiscardLeadWithoutKnownCrafter(messageData) then
        return nil
    end
    messageData.bearMinimumNoKnownCrafterChecked = nil

    local coalescedLead = BearMinimum_OrderScout_CoalesceMatchedLead and BearMinimum_OrderScout_CoalesceMatchedLead(profile, messageData) or nil
    if coalescedLead == false then
        return nil
    elseif coalescedLead then
        return coalescedLead
    end

    local now = tonumber(messageData.time) or (time and time() or 0)
    if lastMatchedMessageAddPruneAt <= 0 or now <= 0 or (now - lastMatchedMessageAddPruneAt) >= MATCHED_MESSAGE_ADD_PRUNE_INTERVAL_SECONDS then
        lastMatchedMessageAddPruneAt = now
        COS_PruneMatchedMessages()
    end
    table.insert(profile.matchedMessages, 1, messageData)

    while #profile.matchedMessages > profile.maxMatchedMessages do
        table.remove(profile.matchedMessages)
    end

    return messageData
end

function COS_MarkMatchedMessageResponded(leadID)
    if not leadID then
        return false
    end

    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    for i = #profile.matchedMessages, 1, -1 do
        local lead = profile.matchedMessages[i]
        if lead and lead.id == leadID then
            lead.responded = true
            lead.respondedTime = time and time() or 0
            lead.lastActivityTime = lead.respondedTime
            lead.lastCommunicationTime = lead.respondedTime
            lead.lastCommunicationDirection = "out"
            if COS_RecordCustomerContact then
                COS_RecordCustomerContact(lead)
            end
            return true
        end
    end

    return false
end

function COS_MarkMatchedMessagesForCustomerResponded(customerName)
    customerName = ResolveCustomerName(customerName)
    local customerKey = NormalizeCustomerKey(customerName)
    local customerBaseKey = NormalizeBaseCustomerKey(customerName)
    if customerKey == "" then
        return 0
    end

    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    local now = time and time() or 0
    local marked = 0
    for _, lead in ipairs(profile.matchedMessages) do
        local sender = lead and lead.sender or ""
        local senderKey = NormalizeCustomerKey(sender)
        local senderBaseKey = NormalizeBaseCustomerKey(sender)

        if senderKey == customerKey or (customerBaseKey ~= "" and senderBaseKey == customerBaseKey) then
            if not lead.responded then
                lead.responded = true
                lead.respondedTime = now
                lead.lastActivityTime = now
                lead.lastCommunicationTime = now
                lead.lastCommunicationDirection = "out"
                if COS_RecordCustomerContact then
                    COS_RecordCustomerContact(lead)
                end
            elseif not lead.respondedTime or lead.respondedTime <= 0 then
                lead.respondedTime = now
                lead.lastActivityTime = now
                lead.lastCommunicationTime = now
                lead.lastCommunicationDirection = "out"
            end
            marked = marked + 1
        end
    end

    return marked
end

function COS_FindRecentLeadByExactSender(customerName)
    customerName = ResolveCustomerName(customerName)
    local customerKey = NormalizeCustomerKey(customerName)
    if customerKey == "" then
        return nil
    end

    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    for _, lead in ipairs(profile.matchedMessages) do
        if lead and NormalizeCustomerKey(lead.sender) == customerKey then
            return lead
        end
    end

    -- Blizzard's completed-order system text can omit the realm for same-realm
    -- Personal Orders. Keep this conservative: only accept that shortened name
    -- when it resolves to exactly one stored lead.
    local customerBaseKey = NormalizeBaseCustomerKey(customerName)
    if customerBaseKey == "" then
        return nil
    end

    local matchedLead = nil
    local matchCount = 0
    for _, lead in ipairs(profile.matchedMessages) do
        if lead and NormalizeBaseCustomerKey(lead.sender) == customerBaseKey then
            matchedLead = lead
            matchCount = matchCount + 1
            if matchCount > 1 then
                return nil
            end
        end
    end

    return matchedLead
end

function COS_RemoveMatchedMessage(leadOrID)
    if not leadOrID then
        return false
    end

    local targetLead = type(leadOrID) == "table" and leadOrID or nil
    local targetID = targetLead and targetLead.id or leadOrID
    if targetID ~= nil then
        targetID = tostring(targetID)
    end

    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    for index = #profile.matchedMessages, 1, -1 do
        local lead = profile.matchedMessages[index]
        if lead and ((targetID and tostring(lead.id or "") == targetID) or (targetLead and lead == targetLead)) then
            table.remove(profile.matchedMessages, index)
            return true
        end
    end

    return false
end
