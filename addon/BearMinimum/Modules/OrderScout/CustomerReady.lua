-- OrderScout customer-ready reply parsing, alt swap alerts, and workflow diagnostics.
-- Split out of CraftResolver.lua to keep the resolver below Lua's local-variable limit.

local UNKNOWN = "Unknown"
local Trim = BearMinimum.Trim

local CUSTOMER_READY_REPLY_TEXTS = {
    ["send"] = true,
    ["send it"] = true,
    ["send order"] = true,
    ["send the order"] = true,
    ["order send"] = true,
    ["i send"] = true,
    ["i send it"] = true,
    ["i send order"] = true,
    ["i send the order"] = true,
    ["im send"] = true,
    ["i'm send"] = true,

    ["sending"] = true,
    ["sending it"] = true,
    ["sending order"] = true,
    ["sending the order"] = true,
    ["order sending"] = true,
    ["i sending"] = true,
    ["i am sending"] = true,
    ["im sending"] = true,
    ["i'm sending"] = true,
    ["i'm sending it"] = true,
    ["im sending it"] = true,

    ["sent"] = true,
    ["sent it"] = true,
    ["sent order"] = true,
    ["sent the order"] = true,
    ["order sent"] = true,
    ["i sent"] = true,
    ["i sent it"] = true,
    ["i sent order"] = true,
    ["i sent the order"] = true,
    ["ive sent"] = true,
    ["i've sent"] = true,
    ["ive sent it"] = true,
    ["i've sent it"] = true,
    ["its sent"] = true,
    ["it's sent"] = true,
    ["sent over"] = true,
    ["sent in"] = true,

    ["listing"] = true,
    ["listing it"] = true,
    ["listed"] = true,
    ["listed it"] = true,
    ["listed order"] = true,
    ["listed the order"] = true,
    ["order listed"] = true,
    ["i listed"] = true,
    ["i listed it"] = true,
    ["ive listed"] = true,
    ["i've listed"] = true,
    ["ive listed it"] = true,
    ["i've listed it"] = true,
    ["its listed"] = true,
    ["it's listed"] = true,

    ["submit"] = true,
    ["submit it"] = true,
    ["submitting"] = true,
    ["submitting it"] = true,
    ["submitted"] = true,
    ["submitted it"] = true,
    ["submitted order"] = true,
    ["submitted the order"] = true,
    ["order submitted"] = true,
    ["i submitted"] = true,
    ["i submitted it"] = true,

    ["done"] = true,
    ["all done"] = true,
    ["its done"] = true,
    ["it's done"] = true,
    ["im done"] = true,
    ["i'm done"] = true,
    ["finished"] = true,
    ["complete"] = true,
    ["completed"] = true,

    ["ready"] = true,
    ["ready now"] = true,
    ["im ready"] = true,
    ["i'm ready"] = true,
    ["i am ready"] = true,
    ["rdy"] = true,
    ["rdy now"] = true,
    ["im rdy"] = true,
    ["i'm rdy"] = true,
    ["i am rdy"] = true,
    ["all set"] = true,
}

local CUSTOMER_READY_REPLY_WORDS = {
    send = true,
    sending = true,
    sent = true,
    listing = true,
    listed = true,
    submit = true,
    submitting = true,
    submitted = true,
    done = true,
    finished = true,
    complete = true,
    completed = true,
    ready = true,
    rdy = true,
}

local CUSTOMER_READY_REPLY_ALLOWED_FILLERS = {
    ["a"] = true,
    ["all"] = true,
    ["already"] = true,
    ["am"] = true,
    ["i"] = true,
    ["im"] = true,
    ["i'm"] = true,
    ["in"] = true,
    ["is"] = true,
    ["it"] = true,
    ["it's"] = true,
    ["its"] = true,
    ["ive"] = true,
    ["i've"] = true,
    ["just"] = true,
    ["my"] = true,
    ["now"] = true,
    ["okay"] = true,
    ["ok"] = true,
    ["order"] = true,
    ["over"] = true,
    ["sir"] = true,
    ["maam"] = true,
    ["ma'am"] = true,
    ["ty"] = true,
    ["thx"] = true,
    ["thanks"] = true,
    ["thank"] = true,
    ["you"] = true,
    ["u"] = true,
    ["boss"] = true,
    ["mate"] = true,
    ["friend"] = true,
    ["bro"] = true,
    ["dude"] = true,
    ["set"] = true,
    ["the"] = true,
    ["this"] = true,
    ["yep"] = true,
    ["yes"] = true,
}

local CUSTOMER_READY_REPLY_BLOCKING_WORDS = {
    ["can"] = true,
    ["cant"] = true,
    ["can't"] = true,
    ["could"] = true,
    ["couldnt"] = true,
    ["couldn't"] = true,
    ["dont"] = true,
    ["don't"] = true,
    ["how"] = true,
    ["need"] = true,
    ["not"] = true,
    ["please"] = true,
    ["pls"] = true,
    ["should"] = true,
    ["wait"] = true,
    ["waiting"] = true,
    ["what"] = true,
    ["when"] = true,
    ["where"] = true,
    ["which"] = true,
    ["who"] = true,
    ["why"] = true,
    ["wont"] = true,
    ["won't"] = true,
    ["would"] = true,
}

local function NormalizeCustomerReadyReplyText(message)
    local original = COS_StripOutgoingChatEscapes(message):lower()
    original = original:gsub("[’`´]", "'")
    local text = original:gsub("[%c]", " ")
    text = text:gsub("[%[%]%(%){}\"“”]", " ")
    text = text:gsub("[%.,!;:]+", " ")
    text = text:gsub("%s+", " ")
    text = Trim(text)
    return text, original
end

local function IsCustomerReadyReplyTokenMatch(text)
    local words = {}
    for word in tostring(text or ""):gmatch("%S+") do
        table.insert(words, word)
    end

    if #words == 0 or #words > 8 then
        return false
    end

    local hasReadyWord = false
    for _, word in ipairs(words) do
        if CUSTOMER_READY_REPLY_BLOCKING_WORDS[word] then
            return false
        end
        if CUSTOMER_READY_REPLY_WORDS[word] then
            hasReadyWord = true
        end
    end

    if not hasReadyWord then
        return false
    end

    for _, word in ipairs(words) do
        if not CUSTOMER_READY_REPLY_WORDS[word] and not CUSTOMER_READY_REPLY_ALLOWED_FILLERS[word] then
            return false
        end
    end

    return true
end

local function GetCustomerReadyReplyBlockingPhrase(text)
    text = tostring(text or "")

    local phrases = {
        "not ready",
        "not rdy",
        "not sent",
        "not send",
        "not done",
        "dont",
        "don't",
        "cancel",
        "hold",
        "wait",
    }

    for _, phrase in ipairs(phrases) do
        if text:find(phrase, 1, true) then
            return phrase
        end
    end

    return nil
end

local function GetCustomerReadyReplyTokenDiagnostic(text)
    local words = {}
    for word in tostring(text or ""):gmatch("%S+") do
        table.insert(words, word)
    end

    if #words == 0 then
        return false, "no normalized words"
    end

    if #words > 8 then
        return false, "too many words for a safe ready reply"
    end

    local hasReadyWord = false
    for _, word in ipairs(words) do
        if CUSTOMER_READY_REPLY_BLOCKING_WORDS[word] then
            return false, "blocked word: " .. word
        end
        if CUSTOMER_READY_REPLY_WORDS[word] then
            hasReadyWord = true
        end
    end

    if not hasReadyWord then
        return false, "no ready/sent/done word found"
    end

    for _, word in ipairs(words) do
        if not CUSTOMER_READY_REPLY_WORDS[word] and not CUSTOMER_READY_REPLY_ALLOWED_FILLERS[word] then
            return false, "unexpected word: " .. word
        end
    end

    return true, "ready word with allowed filler words"
end

local function GetCustomerReadyReplyDiagnostic(message)
    local text, original = NormalizeCustomerReadyReplyText(message)
    local result = {
        message = tostring(message or ""),
        normalizedText = text,
        accepted = false,
        reason = "not evaluated",
    }

    if text == "" then
        result.reason = "empty after normalization"
        return result
    end

    if #text > 80 then
        result.reason = "too long for a safe ready reply"
        return result
    end

    if original:find("?", 1, true) then
        result.reason = "question mark present"
        return result
    end

    local blockingPhrase = GetCustomerReadyReplyBlockingPhrase(text)
    if blockingPhrase then
        result.reason = "blocked phrase: " .. blockingPhrase
        return result
    end

    if CUSTOMER_READY_REPLY_TEXTS[text] == true then
        result.accepted = true
        result.reason = "exact ready phrase"
        return result
    end

    local tokenAccepted, tokenReason = GetCustomerReadyReplyTokenDiagnostic(text)
    result.accepted = tokenAccepted and true or false
    result.reason = tokenReason or (result.accepted and "accepted" or "not accepted")
    return result
end

local function IsCustomerReadyReplyText(message)
    local text, original = NormalizeCustomerReadyReplyText(message)
    if text == "" or #text > 80 then
        return false
    end

    if original:find("?", 1, true) then
        return false
    end

    if GetCustomerReadyReplyBlockingPhrase(text) then
        return false
    end

    if CUSTOMER_READY_REPLY_TEXTS[text] == true or IsCustomerReadyReplyTokenMatch(text) then
        return true, text
    end

    return false, text
end

function COS_IsCustomerReadyReplyText(message)
    return IsCustomerReadyReplyText(message)
end

function COS_GetCustomerReadyReplyDiagnostic(message)
    return GetCustomerReadyReplyDiagnostic(message)
end

function COS_PrintCustomerReadyReplyDiagnostic(message)
    if not BearMinimum or type(BearMinimum.Print) ~= "function" then
        return
    end

    local diagnostic = GetCustomerReadyReplyDiagnostic(message)
    local status = diagnostic.accepted and "accepted" or "blocked"
    BearMinimum.Print("BearMinimum ready-word test: " .. status .. " - " .. diagnostic.reason)
    if diagnostic.normalizedText and diagnostic.normalizedText ~= "" then
        BearMinimum.Print("BearMinimum ready-word normalized text: " .. diagnostic.normalizedText)
    end
end

local function SortedReadyReplyKeys(source)
    local keys = {}
    if type(source) == "table" then
        for key in pairs(source) do
            table.insert(keys, tostring(key))
        end
    end

    table.sort(keys)
    return keys
end

local function JoinReadyReplyKeys(source, limit)
    local keys = SortedReadyReplyKeys(source)
    limit = tonumber(limit) or #keys

    local parts = {}
    for index = 1, math.min(#keys, limit) do
        table.insert(parts, keys[index])
    end

    local text = table.concat(parts, ", ")
    if #keys > limit then
        text = text .. ", +" .. tostring(#keys - limit) .. " more"
    end

    return text
end

function COS_PrintCustomerReadyReplyHelp()
    if not BearMinimum or type(BearMinimum.Print) ~= "function" then
        return
    end

    BearMinimum.Print("BearMinimum ready-word parser help:")
    BearMinimum.Print("Accepted ready words: " .. JoinReadyReplyKeys(CUSTOMER_READY_REPLY_WORDS))
    BearMinimum.Print("Allowed filler words: " .. JoinReadyReplyKeys(CUSTOMER_READY_REPLY_ALLOWED_FILLERS))
    BearMinimum.Print("Blocked safety words: " .. JoinReadyReplyKeys(CUSTOMER_READY_REPLY_BLOCKING_WORDS))
    BearMinimum.Print("Exact phrase examples: " .. JoinReadyReplyKeys(CUSTOMER_READY_REPLY_TEXTS, 18))
    BearMinimum.Print("Use /craftdb readytest <customer message> to test a phrase without a real lead.")
end

local function GetCraftNeededInfoForLead(lead)
    if type(lead) ~= "table" then
        return nil
    end

    local snapshot, suggestion = COS_OrderScout_EnsureLeadCraftabilitySnapshot(lead)
    if type(snapshot) ~= "table" then
        return nil
    end

    if (tonumber(snapshot.itemCandidateCount) or 0) <= 0 then
        return nil
    end

    if not snapshot.hasMatches or snapshot.craftable == false or snapshot.disabled == true then
        return nil
    end

    local variables = type(suggestion) == "table" and suggestion.variables or nil
    if type(variables) ~= "table" then
        variables = COS_OrderScout_BuildTemplateVariablesForSnapshot(snapshot, lead.sender)
    end

    local routes = COS_GetSnapshotItemRoutes(snapshot)
    local toons = COS_GetUniqueRouteValues(routes, "toon")
    local professions = COS_GetUniqueRouteValues(routes, "profession")

    local profession = Trim(variables.professions)
    if #professions == 1 then
        profession = professions[1]
    elseif #professions > 1 then
        profession = "multiple professions"
    elseif profession == "" then
        profession = Trim(snapshot.professionName)
    end
    if profession == "" then
        profession = "Crafting"
    end

    local toon = Trim(variables.toons)
    if #toons == 1 then
        toon = toons[1]
    elseif #toons > 1 then
        toon = "the listed characters"
    elseif toon == "" then
        toon = Trim(snapshot.characterName)
    end
    if toon == "" then
        toon = Trim(snapshot.characterKey)
    end
    if toon == "" and snapshot.bestMatchType == "current_character" then
        toon = COS_GetCurrentPlayerCharacterName()
    end

    local item = Trim(variables.items)
    if item == "" then
        item = COS_GetSnapshotItemDisplayLabel(snapshot)
    end
    if item == "" and #routes > 1 then
        item = "those items"
    end

    local hasAltRoute = false
    local hasCurrentCharacterRoute = false
    for _, route in ipairs(routes) do
        if route.isAlt then
            hasAltRoute = true
        end
        if route.isCurrentCharacter then
            hasCurrentCharacterRoute = true
        end
    end

    return {
        snapshot = snapshot,
        variables = variables,
        routes = routes,
        routeCount = #routes,
        toons = toons,
        toonCount = #toons,
        professions = professions,
        professionCount = #professions,
        routing = COS_BuildRouteInstructionText(snapshot),
        profession = profession,
        toon = toon,
        item = item,
        isCurrentCharacter = snapshot.bestMatchType == "current_character",
        isAlt = snapshot.bestMatchType == "alt",
        hasAltRoute = hasAltRoute,
        hasCurrentCharacterRoute = hasCurrentCharacterRoute,
        hasMultipleToons = #toons > 1,
        hasMultipleItems = #routes > 1,
    }
end

function COS_GetCraftNeededInfoForLead(lead)
    return GetCraftNeededInfoForLead(lead)
end

local CUSTOMER_ORDER_SENT_ACTIVATOR_WORDS = {
    done = true,
    sent = true,
    submitted = true,
    listed = true,
}

local function IsCustomerOrderSentActivatorText(message)
    local text = NormalizeCustomerReadyReplyText(message)
    if text == "" or GetCustomerReadyReplyBlockingPhrase(text) then
        return false
    end

    for word in text:gmatch("%S+") do
        if CUSTOMER_ORDER_SENT_ACTIVATOR_WORDS[word] then
            return true
        end
    end
    return false
end

local function RecordUnlinkedCustomerOrderSentActivator(customerName, readyText, options)
    if not COS_RecordCustomerOrderSentActivator then
        return
    end

    COS_RecordCustomerOrderSentActivator({
        customerName = customerName,
        timestamp = time and time() or 0,
        readyText = readyText,
        message = readyText,
        source = "customer_sent_activator_unlinked",
        conversationType = options and options.conversationType,
        replyTransport = options and options.replyTransport,
        bnSenderID = options and (options.bnSenderID or options.bnetAccountID),
    })
end

local function RecordCustomerOrderSentActivatorForLead(customerName, readyText, lead, info, options)
    if not COS_RecordCustomerOrderSentActivator or type(lead) ~= "table" or type(info) ~= "table" then
        RecordUnlinkedCustomerOrderSentActivator(customerName, readyText, options)
        return
    end

    local snapshot = type(info.snapshot) == "table" and info.snapshot or {}
    local itemName = Trim(info.item)
    if itemName == "" or itemName == "those items" then
        itemName = Trim(snapshot.itemName or snapshot.query or snapshot.recipeName)
    end

    COS_RecordCustomerOrderSentActivator({
        customerName = customerName,
        itemName = itemName,
        itemLink = snapshot.itemLink or snapshot.link,
        timestamp = time and time() or 0,
        leadID = lead.id,
        readyText = readyText,
        message = readyText,
        profession = Trim(info.profession) ~= "Crafting" and info.profession or snapshot.professionName,
        routeToon = info.toon,
        conversationType = options and options.conversationType,
        replyTransport = options and options.replyTransport,
        bnSenderID = options and (options.bnSenderID or options.bnetAccountID),
    })
end

local function LeadHasLinkedCraftItem(lead)
    if type(lead) ~= "table" then
        return false
    end

    if COS_MessageContainsItemHyperlink(lead.message) then
        return true
    end

    local snapshot = COS_OrderScout_EnsureLeadCraftabilitySnapshot(lead)
    return type(snapshot) == "table" and snapshot.hasLinkedItemCandidate == true
end

function COS_LeadHasLinkedCraftItem(lead)
    return LeadHasLinkedCraftItem(lead)
end

local CUSTOMER_DESTINATION_WORDS = {
    alt = true,
    char = true,
    character = true,
    crafter = true,
    order = true,
    send = true,
    sending = true,
    sent = true,
    listing = true,
    listed = true,
    should = true,
    toon = true,
    toons = true,
    who = true,
    where = true,
    which = true,
    you = true,
    u = true,
}

local CUSTOMER_DESTINATION_READY_WORDS = {
    send = true,
    sending = true,
    sent = true,
    listing = true,
    listed = true,
    submit = true,
    submitting = true,
    submitted = true,
}

local function NormalizeToonNameForMatch(text)
    text = COS_StripOutgoingChatEscapes(text):lower()
    text = text:gsub("[’`´]", "'")
    text = text:gsub("%-.*$", "")
    text = text:gsub("[^%w]+", "")
    return text
end

local function AddKnownToonName(names, value)
    value = NormalizeToonNameForMatch(value)
    if value ~= "" then
        names[value] = true
    end
end

local function BuildKnownToonNameLookup(correctToons)
    local names = {}
    if type(correctToons) == "table" then
        for _, correctToon in ipairs(correctToons) do
            AddKnownToonName(names, correctToon)
        end
    else
        AddKnownToonName(names, correctToons)
    end

    local db = COS_GetCraftDatabaseStore()
    local characters = type(db) == "table" and db.characters or nil
    if type(characters) == "table" then
        for characterKey, character in pairs(characters) do
            if type(character) == "table" then
                AddKnownToonName(names, character.name)
                AddKnownToonName(names, character.characterName)
                AddKnownToonName(names, characterKey)
            end

            local keyName = tostring(characterKey or ""):match("%s%-%s(.+)$")
            AddKnownToonName(names, keyName)
        end
    end

    return names
end

local function BuildMessageWordLookup(message)
    local words = {}
    local plain = COS_StripOutgoingChatEscapes(message):lower()
    plain = plain:gsub("[’`´]", "'")

    for token in plain:gmatch("[%w%-']+") do
        local normalized = NormalizeToonNameForMatch(token)
        if normalized ~= "" then
            words[normalized] = true
        end
    end

    return words
end

local function AnalyzeCustomerDestinationReply(message, info)
    local state = {
        action = nil,
        reason = "",
        readyText = nil,
        mentionedCorrectToon = false,
        mentionedCorrectToonCount = 0,
        correctToonCount = 0,
        mentionedWrongKnownToon = false,
    }

    if type(info) ~= "table" then
        return state
    end

    local correctToons = type(info.toons) == "table" and info.toons or {}
    if #correctToons == 0 then
        local fallbackToon = Trim(info.toon)
        if fallbackToon ~= "" then
            table.insert(correctToons, fallbackToon)
        end
    end
    if #correctToons == 0 then
        return state
    end

    local text, original = NormalizeCustomerReadyReplyText(message)
    if text == "" or #text > 120 then
        return state
    end

    local padded = " " .. text .. " "
    local hasQuestion = original:find("?", 1, true) ~= nil
    local hasToPhrase = padded:find(" to ", 1, true) ~= nil or text:match("^to%s+") ~= nil
    local hasReadyIntent = false
    local hasDestinationWord = false

    for word in text:gmatch("%S+") do
        if CUSTOMER_DESTINATION_READY_WORDS[word] then
            hasReadyIntent = true
        end
        if CUSTOMER_DESTINATION_WORDS[word] then
            hasDestinationWord = true
        end
    end

    local correctKeys = {}
    local messageWords = BuildMessageWordLookup(message)
    for _, correctToon in ipairs(correctToons) do
        local correctKey = NormalizeToonNameForMatch(correctToon)
        if correctKey ~= "" and not correctKeys[correctKey] then
            correctKeys[correctKey] = true
            state.correctToonCount = state.correctToonCount + 1
            if messageWords[correctKey] then
                state.mentionedCorrectToon = true
                state.mentionedCorrectToonCount = state.mentionedCorrectToonCount + 1
            end
        end
    end

    local knownToons = BuildKnownToonNameLookup(correctToons)
    for toonKey in pairs(knownToons) do
        if not correctKeys[toonKey] and messageWords[toonKey] then
            state.mentionedWrongKnownToon = true
            break
        end
    end

    if hasQuestion and (hasReadyIntent or hasToPhrase or hasDestinationWord or state.mentionedCorrectToon or state.mentionedWrongKnownToon) then
        state.action = "correct"
        state.reason = state.mentionedWrongKnownToon and "wrong-toon-question" or "destination-question"
        return state
    end

    if state.mentionedWrongKnownToon then
        state.action = "correct"
        state.reason = "wrong-toon-mentioned"
        return state
    end

    if hasReadyIntent and hasToPhrase and not state.mentionedCorrectToon then
        state.action = "correct"
        state.reason = "unknown-or-wrong-destination"
        return state
    end

    if hasReadyIntent and hasToPhrase and state.mentionedCorrectToon and not hasQuestion then
        if info.hasMultipleToons == true and state.mentionedCorrectToonCount < state.correctToonCount then
            state.action = "correct"
            state.reason = "partial-multi-toon-destination"
            return state
        end
        state.action = "ready"
        state.readyText = text
        state.reason = "sent-to-correct-toon"
        return state
    end

    return state
end

local function MarkLeadCustomerReadyHandled(lead, readyText)
    if type(lead) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.customerReadyHandledAt = now
    lead.customerReadyReplyAt = tonumber(lead.customerReadyReplyAt) or now
    lead.customerReadyText = Trim(readyText)
    lead.lastActivityTime = now
end

local function MarkLeadSwapToAltSent(lead, preview, readyText)
    if type(lead) ~= "table" or type(preview) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.swapToAltSentAt = now
    lead.swapToAltText = tostring(preview.renderedText or "")
    lead.swapToAltTemplateSource = tostring(preview.source or "")
    lead.customerReadyHandledAt = now
    lead.customerReadyReplyAt = tonumber(lead.customerReadyReplyAt) or now
    lead.customerReadyText = Trim(readyText)
    lead.lastActivityTime = now
    lead.lastCommunicationTime = now
    lead.lastCommunicationDirection = "out"
    lead.lastCommunicationMessage = tostring(preview.renderedText or "")
end

local function MarkLeadCorrectToonReminderSent(lead, preview, reason)
    if type(lead) ~= "table" or type(preview) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.correctToonReminderSentAt = now
    lead.correctToonReminderText = tostring(preview.renderedText or "")
    lead.correctToonReminderReason = Trim(reason)
    lead.lastActivityTime = now
    lead.lastCommunicationTime = now
    lead.lastCommunicationDirection = "out"
    lead.lastCommunicationMessage = tostring(preview.renderedText or "")
end

local function MarkLeadCraftNeededAlertShown(lead, alertType, readyText)
    if type(lead) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.craftNeededAlertShownAt = now
    lead.craftNeededAlertType = Trim(alertType)
    lead.craftNeededAlertReadyText = Trim(readyText)
    lead.lastActivityTime = now
end


local READY_CRAFT_ALERT_MAX_AGE_SECONDS = 12 * 60 * 60
local READY_CRAFT_ALERT_DISMISSED_RETENTION_SECONDS = 60 * 60
local READY_CRAFT_ALERT_RESHOW_THROTTLE_SECONDS = 8

local function GetReadyCraftAlertStore()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if type(profile) ~= "table" then
        return nil
    end

    if type(profile.readyCraftAlerts) ~= "table" then
        profile.readyCraftAlerts = {}
    end

    return profile.readyCraftAlerts
end

local function BuildReadyCraftAlertID(lead)
    if type(lead) == "table" and lead.id ~= nil then
        return "lead:" .. tostring(lead.id)
    end

    local sender = type(lead) == "table" and Trim(lead.sender) or ""
    local when = type(lead) == "table" and tonumber(lead.time) or nil
    if sender ~= "" and when and when > 0 then
        return "customer:" .. sender:lower() .. ":" .. tostring(math.floor(when))
    end

    return nil
end

local function PruneReadyCraftAlertTasks()
    local store = GetReadyCraftAlertStore()
    if type(store) ~= "table" then
        return 0
    end

    local now = time and time() or 0
    local removed = 0
    for taskID, task in pairs(store) do
        if type(task) ~= "table" then
            store[taskID] = nil
            removed = removed + 1
        else
            local createdAt = tonumber(task.createdAt) or tonumber(task.updatedAt) or 0
            local dismissedAt = tonumber(task.dismissedAt) or 0
            if dismissedAt > 0 and now > 0 and (now - dismissedAt) >= READY_CRAFT_ALERT_DISMISSED_RETENTION_SECONDS then
                store[taskID] = nil
                removed = removed + 1
            elseif createdAt > 0 and now > 0 and (now - createdAt) >= READY_CRAFT_ALERT_MAX_AGE_SECONDS then
                store[taskID] = nil
                removed = removed + 1
            end
        end
    end

    return removed
end

local function CopyCraftNeededInfoToReadyTask(task, info)
    if type(task) ~= "table" or type(info) ~= "table" then
        return
    end

    task.toon = Trim(info.toon)
    task.profession = Trim(info.profession)
    task.item = Trim(info.item)
    task.routing = Trim(info.routing)
    task.hasMultipleToons = info.hasMultipleToons == true
    task.hasAltRoute = info.hasAltRoute == true
    task.hasCurrentCharacterRoute = info.hasCurrentCharacterRoute == true
    task.isCurrentCharacter = info.isCurrentCharacter == true
    task.isAlt = info.isAlt == true
end

local function RecordReadyCraftAlertTaskForLead(lead, alertType, readyText)
    if type(lead) ~= "table" then
        return nil
    end

    local store = GetReadyCraftAlertStore()
    if type(store) ~= "table" then
        return nil
    end

    local taskID = BuildReadyCraftAlertID(lead)
    if not taskID then
        return nil
    end

    local now = time and time() or 0
    local task = type(store[taskID]) == "table" and store[taskID] or {}
    if not task.createdAt or task.createdAt <= 0 then
        task.createdAt = now
    end

    task.id = taskID
    task.leadID = lead.id
    task.sender = Trim(lead.sender)
    task.message = tostring(lead.message or "")
    task.channel = tostring(lead.channel or "")
    task.alertType = Trim(alertType)
    task.readyText = Trim(readyText)
    task.updatedAt = now
    task.dismissedAt = nil
    task.dismissedReason = nil
    task.readyCharacterKey = COS_GetOrderScoutCurrentCharacterKey and COS_GetOrderScoutCurrentCharacterKey() or nil

    local info = GetCraftNeededInfoForLead(lead)
    CopyCraftNeededInfoToReadyTask(task, info)

    store[taskID] = task
    lead.readyCraftTaskID = taskID

    PruneReadyCraftAlertTasks()
    return taskID
end

local function MarkReadyCraftAlertTaskShown(taskID, alertType, readyText, reason)
    taskID = Trim(taskID)
    if taskID == "" then
        return false
    end

    local store = GetReadyCraftAlertStore()
    local task = type(store) == "table" and store[taskID] or nil
    if type(task) ~= "table" then
        return false
    end

    local now = time and time() or 0
    task.lastShownAt = now
    task.lastShownReason = Trim(reason)
    task.lastShownAlertType = Trim(alertType)
    if Trim(readyText) ~= "" then
        task.readyText = Trim(readyText)
    end
    task.showCount = (tonumber(task.showCount) or 0) + 1
    task.updatedAt = now
    return true
end

function COS_DismissReadyCraftAlertTask(taskID, reason)
    taskID = Trim(taskID)
    if taskID == "" then
        return false
    end

    local store = GetReadyCraftAlertStore()
    local task = type(store) == "table" and store[taskID] or nil
    if type(task) ~= "table" then
        return false
    end

    local now = time and time() or 0
    task.dismissedAt = now
    task.dismissedReason = Trim(reason)
    task.updatedAt = now
    return true
end

local function BuildPseudoLeadForReadyTask(task)
    if type(task) ~= "table" then
        return nil
    end

    local pseudoLead = {
        id = task.leadID,
        sender = Trim(task.sender),
        message = tostring(task.message or task.item or ""),
        time = tonumber(task.createdAt) or tonumber(task.updatedAt) or (time and time() or 0),
        channel = Trim(task.channel),
        keyword = "ready craft task",
        readyCraftTaskID = task.id,
    }

    return pseudoLead
end

local function ResolveLeadForReadyCraftTask(task)
    if type(task) ~= "table" then
        return nil
    end

    local leadID = task.leadID
    local lead = leadID and COS_OrderScout_FindRecentLeadByID(leadID) or nil
    if type(lead) == "table" then
        return lead
    end

    local sender = Trim(task.sender)
    if sender ~= "" and COS_FindRecentLeadByExactSender then
        lead = COS_FindRecentLeadByExactSender(sender)
        if type(lead) == "table" then
            return lead
        end
    end

    return nil
end

local function ResolveReadyCraftAlertType(lead, task)
    local fallbackType = type(task) == "table" and Trim(task.alertType) or ""
    local info = type(lead) == "table" and GetCraftNeededInfoForLead(lead) or nil
    if type(info) == "table" then
        if info.isCurrentCharacter then
            return "currentReady", info
        end
        if info.isAlt or (info.hasMultipleToons and info.hasAltRoute) then
            return "swapToAlt", info
        end
    end

    if fallbackType ~= "" then
        return fallbackType, nil
    end

    return "swapToAlt", nil
end

local function ShowReadyCraftAlertTask(task, reason)
    if type(task) ~= "table" or not COS_ShowCraftNeededAlert then
        return false
    end

    local taskID = Trim(task.id)
    if taskID == "" then
        return false
    end

    local now = time and time() or 0
    if tonumber(task.dismissedAt) and tonumber(task.dismissedAt) > 0 then
        return false
    end

    if COS_IsReadyCraftTaskBannerActive and COS_IsReadyCraftTaskBannerActive(taskID) then
        return true
    end

    local lead = ResolveLeadForReadyCraftTask(task)
    if type(lead) ~= "table" then
        lead = BuildPseudoLeadForReadyTask(task)
    end
    if type(lead) ~= "table" then
        return false
    end

    local alertType, info = ResolveReadyCraftAlertType(lead, task)
    if type(info) == "table" then
        CopyCraftNeededInfoToReadyTask(task, info)
    end

    if alertType == "currentReady" then
        COS_DismissReadyCraftAlertTask(taskID, "current-character-awaiting-order")
        return false
    end

    if COS_IsLeadBannerActive and lead.id and COS_IsLeadBannerActive(lead.id) then
        return true
    end

    local lastShownAt = tonumber(task.lastShownAt) or 0
    if lastShownAt > 0 and now > 0 and (now - lastShownAt) < READY_CRAFT_ALERT_RESHOW_THROTTLE_SECONDS then
        return false
    end

    local options = {
        readyText = Trim(task.readyText),
        readyCraftTaskID = taskID,
        toon = Trim(task.toon),
        profession = Trim(task.profession),
        item = Trim(task.item),
        routing = Trim(task.routing),
        hasMultipleToons = task.hasMultipleToons == true,
        forceCurrent = alertType == "currentReady" or alertType == "currentOrder",
    }

    local shown = COS_ShowCraftNeededAlert(lead, alertType, options) and true or false
    if shown then
        MarkReadyCraftAlertTaskShown(taskID, alertType, task.readyText, reason)
        if type(lead) == "table" then
            MarkLeadCraftNeededAlertShown(lead, alertType, task.readyText)
        end
    end

    return shown
end

function COS_RecheckReadyCraftAlerts(reason)
    PruneReadyCraftAlertTasks()

    local store = GetReadyCraftAlertStore()
    if type(store) ~= "table" then
        return 0
    end

    local shown = 0
    for _, task in pairs(store) do
        if type(task) == "table" and not (tonumber(task.dismissedAt) and tonumber(task.dismissedAt) > 0) then
            if ShowReadyCraftAlertTask(task, reason or "recheck") then
                shown = shown + 1
            end
        end
    end

    return shown
end

local function FormatReadyCraftAlertTimestamp(timestampValue)
    timestampValue = tonumber(timestampValue)
    if not timestampValue or timestampValue <= 0 then
        return "unknown"
    end

    if date then
        return date("%m/%d %H:%M", timestampValue)
    end

    return tostring(math.floor(timestampValue))
end

local function FormatReadyCraftAlertAge(timestampValue)
    timestampValue = tonumber(timestampValue)
    if not timestampValue or timestampValue <= 0 then
        return "unknown age"
    end

    local now = time and time() or 0
    if now <= 0 or now < timestampValue then
        return "unknown age"
    end

    local seconds = now - timestampValue
    if seconds < 60 then
        return tostring(math.floor(seconds)) .. "s ago"
    end

    local minutes = math.floor(seconds / 60)
    if minutes < 60 then
        return tostring(minutes) .. "m ago"
    end

    local hours = math.floor(minutes / 60)
    if hours < 48 then
        return tostring(hours) .. "h ago"
    end

    local days = math.floor(hours / 24)
    return tostring(days) .. "d ago"
end

local function BuildReadyCraftAlertTaskRow(taskID, task)
    if type(task) ~= "table" then
        return nil
    end

    local dismissedAt = tonumber(task.dismissedAt) or 0
    local lastShownAt = tonumber(task.lastShownAt) or 0
    local updatedAt = tonumber(task.updatedAt) or tonumber(task.createdAt) or 0
    local alertType = Trim(task.alertType)
    if alertType == "" then
        alertType = Trim(task.lastShownAlertType)
    end
    if alertType == "" then
        alertType = "unknown"
    end

    local sender = Trim(task.sender)
    if sender == "" then
        sender = "unknown customer"
    end

    local item = Trim(task.item)
    local toon = Trim(task.toon)
    local profession = Trim(task.profession)
    local routing = Trim(task.routing)

    local detailParts = {}
    if item ~= "" then table.insert(detailParts, item) end
    if toon ~= "" then table.insert(detailParts, "toon " .. toon) end
    if profession ~= "" then table.insert(detailParts, profession) end
    if routing ~= "" and routing ~= item then table.insert(detailParts, routing) end

    local status = "active"
    if dismissedAt > 0 then
        status = "dismissed"
    elseif lastShownAt > 0 then
        status = "shown"
    end

    return {
        id = Trim(taskID) ~= "" and Trim(taskID) or Trim(task.id),
        leadID = task.leadID,
        sender = sender,
        alertType = alertType,
        status = status,
        item = item,
        toon = toon,
        profession = profession,
        routing = routing,
        detail = table.concat(detailParts, "; "),
        readyText = Trim(task.readyText),
        createdAt = tonumber(task.createdAt) or 0,
        updatedAt = updatedAt,
        lastShownAt = lastShownAt,
        lastShownReason = Trim(task.lastShownReason),
        showCount = tonumber(task.showCount) or 0,
        dismissedAt = dismissedAt,
        dismissedReason = Trim(task.dismissedReason),
        readyCharacterKey = Trim(task.readyCharacterKey),
        hasMultipleToons = task.hasMultipleToons == true,
        hasAltRoute = task.hasAltRoute == true,
        hasCurrentCharacterRoute = task.hasCurrentCharacterRoute == true,
    }
end

function COS_GetReadyCraftAlertDiagnostics(limit)
    PruneReadyCraftAlertTasks()

    limit = tonumber(limit) or 10
    if limit < 1 then limit = 10 end
    if limit > 25 then limit = 25 end

    local store = GetReadyCraftAlertStore()
    local rows = {}
    local summary = {
        total = 0,
        active = 0,
        dismissed = 0,
        currentReady = 0,
        swapToAlt = 0,
        currentOrder = 0,
        unknown = 0,
    }

    if type(store) ~= "table" then
        return { summary = summary, rows = rows }
    end

    for taskID, task in pairs(store) do
        local row = BuildReadyCraftAlertTaskRow(taskID, task)
        if row then
            summary.total = summary.total + 1
            if row.dismissedAt > 0 then
                summary.dismissed = summary.dismissed + 1
            else
                summary.active = summary.active + 1
            end

            if row.alertType == "currentReady" then
                summary.currentReady = summary.currentReady + 1
            elseif row.alertType == "swapToAlt" then
                summary.swapToAlt = summary.swapToAlt + 1
            elseif row.alertType == "currentOrder" then
                summary.currentOrder = summary.currentOrder + 1
            else
                summary.unknown = summary.unknown + 1
            end

            table.insert(rows, row)
        end
    end

    table.sort(rows, function(a, b)
        local aDismissed = (tonumber(a.dismissedAt) or 0) > 0
        local bDismissed = (tonumber(b.dismissedAt) or 0) > 0
        if aDismissed ~= bDismissed then
            return not aDismissed
        end

        local aTime = tonumber(a.updatedAt) or tonumber(a.createdAt) or 0
        local bTime = tonumber(b.updatedAt) or tonumber(b.createdAt) or 0
        if aTime ~= bTime then
            return aTime > bTime
        end

        return tostring(a.id) < tostring(b.id)
    end)

    while #rows > limit do
        table.remove(rows)
    end

    return {
        summary = summary,
        rows = rows,
        limit = limit,
        currentCharacterKey = COS_GetOrderScoutCurrentCharacterKey and COS_GetOrderScoutCurrentCharacterKey() or nil,
    }
end

function COS_PrintReadyCraftAlerts(limit)
    if not BearMinimum or type(BearMinimum.Print) ~= "function" then
        return
    end

    local data = COS_GetReadyCraftAlertDiagnostics(limit)
    local summary = type(data) == "table" and data.summary or nil
    local rows = type(data) == "table" and data.rows or {}

    BearMinimum.Print(
        "BearMinimum ready alerts: " ..
        tostring(summary and summary.active or 0) .. " active, " ..
        tostring(summary and summary.dismissed or 0) .. " dismissed, " ..
        tostring(summary and summary.total or 0) .. " total."
    )

    if type(data) == "table" and Trim(data.currentCharacterKey) ~= "" then
        BearMinimum.Print("BearMinimum ready alerts current character: " .. tostring(data.currentCharacterKey))
    end

    if #rows == 0 then
        BearMinimum.Print("BearMinimum ready alerts: no stored ready-craft alert tasks.")
        return
    end

    for index, row in ipairs(rows) do
        local statusText = row.status
        if row.dismissedAt > 0 then
            statusText = statusText .. " " .. FormatReadyCraftAlertAge(row.dismissedAt)
            if row.dismissedReason ~= "" then
                statusText = statusText .. " (" .. row.dismissedReason .. ")"
            end
        elseif row.lastShownAt > 0 then
            statusText = statusText .. "; last shown " .. FormatReadyCraftAlertAge(row.lastShownAt)
        elseif row.updatedAt > 0 then
            statusText = statusText .. "; updated " .. FormatReadyCraftAlertAge(row.updatedAt)
        end

        local line = tostring(index) .. ". " .. row.sender .. " - " .. row.alertType .. " - " .. statusText
        if row.detail ~= "" then
            line = line .. " - " .. row.detail
        end
        BearMinimum.Print(line)

        local meta = {}
        if row.readyText ~= "" then table.insert(meta, "ready text: " .. row.readyText) end
        if row.showCount > 0 then table.insert(meta, "shown " .. tostring(row.showCount) .. "x") end
        if row.createdAt > 0 then table.insert(meta, "created " .. FormatReadyCraftAlertTimestamp(row.createdAt)) end
        if row.lastShownReason ~= "" then table.insert(meta, "reason " .. row.lastShownReason) end
        if #meta > 0 then
            BearMinimum.Print("   " .. table.concat(meta, "; "))
        end
    end
end

local readyCraftAlertEventFrame = CreateFrame("Frame")
readyCraftAlertEventFrame:RegisterEvent("PLAYER_LOGIN")
readyCraftAlertEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
readyCraftAlertEventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0, function()
                if COS_RecheckReadyCraftAlerts then
                    COS_RecheckReadyCraftAlerts("login")
                end
            end)
        elseif COS_RecheckReadyCraftAlerts then
            COS_RecheckReadyCraftAlerts("login")
        end
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(1, function()
                if COS_RecheckReadyCraftAlerts then
                    COS_RecheckReadyCraftAlerts("entering-world")
                end
            end)
        elseif COS_RecheckReadyCraftAlerts then
            COS_RecheckReadyCraftAlerts("entering-world")
        end
    end
end)

local function ShowCustomerReadyCraftNeededAlert(lead, alertType, readyText, preview)
    if not COS_ShowCraftNeededAlert then
        return false
    end

    if alertType == "currentReady" then
        -- Do not banner from guessed ready text for the character we are on.
        -- The actual incoming personal-order system message is the authoritative
        -- signal and shows the currentOrder banner instead.
        return false
    end

    local taskID = RecordReadyCraftAlertTaskForLead(lead, alertType, readyText)

    local alertOptions = {
        readyText = readyText,
        readyCraftTaskID = taskID,
    }
    if alertType == "swapToAlt" then
        alertOptions.swapSent = type(preview) == "table"
    end

    local shown = COS_ShowCraftNeededAlert(lead, alertType, alertOptions) and true or false
    if shown then
        MarkLeadCraftNeededAlertShown(lead, alertType, readyText)
        MarkReadyCraftAlertTaskShown(taskID, alertType, readyText, "ready-reply")
    end

    return shown
end

local function GetReadyAlertTypeForCraftNeededInfo(info)
    if type(info) ~= "table" then
        return nil
    end

    -- Customer ready words like "sending" are only a hint. For crafts assigned
    -- to the current character, wait for the real personal-order received event
    -- before showing the large banner. Alt-route alerts still use ready words so
    -- the player knows to swap characters.
    if info.isCurrentCharacter then
        return nil
    end

    if info.isAlt or (info.hasMultipleToons and info.hasAltRoute) then
        return "swapToAlt"
    end

    return nil
end

local function TrySendSwapToAltForCustomerReady(lead, readyText)
    local preview = COS_SendLeadSwapToAlt(lead, { readyText = readyText })
    if preview == true or type(preview) == "table" then
        ShowCustomerReadyCraftNeededAlert(lead, "swapToAlt", readyText, preview)
        return true, preview
    end

    return false, preview
end

function COS_SendLeadCorrectToonReminder(leadOrID, options)
    options = type(options) == "table" and options or {}

    local lead = COS_OrderScout_ResolveLeadReference(leadOrID)
    if type(lead) ~= "table" then
        if not options.silent then
            BearMinimum.Print("OrderScout Send to Toon: no stored lead available.")
        end
        return nil
    end

    local info = GetCraftNeededInfoForLead(lead)
    if type(info) ~= "table" or Trim(info.toon) == "" then
        if not options.silent then
            BearMinimum.Print("OrderScout Send to Toon: no resolved crafting toon; no whisper sent.")
        end
        return nil
    end

    if COS_IsSmartCraftAutoReplyEnabled and not COS_IsSmartCraftAutoReplyEnabled() then
        if not options.silent then
            BearMinimum.Print("OrderScout Send to Toon: Smart Craft Reply Assist is disabled; no whisper sent.")
        end
        return nil
    end

    local heading = COS_OrderScout_GetSmartCraftReplyHeading("correctToon")
    if Trim(heading) == "" then
        if not options.silent then
            BearMinimum.Print("OrderScout Send to Toon: no BriskReply template assigned to Send to Toon.")
        end
        return nil
    end

    local preview, snapshot = COS_OrderScout_BuildWhisperPreviewForLead(lead, heading)
    if not COS_OrderScout_CanSendWhisperPreview(preview, snapshot) then
        return nil
    end

    -- Destination correction is a direct response to the customer's latest
    -- clarification/question, so allow it even if the first reply assist was
    -- just sent. The duplicate send guard below still prevents repeated
    -- identical correction whispers.
    local duplicateBlocked, remaining = COS_OrderScout_IsSmartAutoReplyCooldownBlocked(preview)
    if duplicateBlocked then
        BearMinimum.Print("OrderScout Send to Toon: duplicate send guard active; no whisper sent for " .. tostring(math.ceil(remaining or 0)) .. " more second(s).")
        return nil
    end

    if not COS_OrderScout_SendWhisperPreviewMessage(preview, lead, "OrderScout Send to Toon") then
        return nil
    end

    MarkLeadCorrectToonReminderSent(lead, preview, options.reason)
    COS_OrderScout_RecordSmartAutoReplyCooldown(preview)
    COS_OrderScout_RecordSmartAutoReplyGlobalThrottle(preview)
    COS_OrderScout_RecordOutgoingWhisperPreview(preview)

    COS_OrderScout_RefreshSmartCraftLeadViewsForPreview(preview)

    return preview
end

function COS_SendLeadSwapToAlt(leadOrID, options)
    options = type(options) == "table" and options or {}

    local lead = COS_OrderScout_ResolveLeadReference(leadOrID)
    if type(lead) ~= "table" then
        if not options.silent then
            BearMinimum.Print("OrderScout Swap to Alt: no stored lead available.")
        end
        return nil
    end

    local info = GetCraftNeededInfoForLead(lead)
    if type(info) ~= "table" or (not info.isAlt and not info.hasAltRoute) then
        if not options.silent then
            BearMinimum.Print("OrderScout Swap to Alt: this lead is not assigned to an alt; no whisper sent.")
        end
        return nil
    end

    if tonumber(lead.swapToAltSentAt) and tonumber(lead.swapToAltSentAt) > 0 then
        if not options.silent then
            BearMinimum.Print("OrderScout Swap to Alt: already sent for this lead; no duplicate whisper sent.")
        end
        return true
    end

    if COS_IsSmartCraftAutoReplyEnabled and not COS_IsSmartCraftAutoReplyEnabled() then
        if not options.silent then
            BearMinimum.Print("OrderScout Swap to Alt: Smart Craft Reply Assist is disabled; no whisper sent.")
        end
        return nil
    end

    local heading = COS_OrderScout_GetSmartCraftReplyHeading("swapToAlt")
    if Trim(heading) == "" then
        if not options.silent then
            BearMinimum.Print("OrderScout Swap to Alt: no BriskReply template assigned to Swap to Alt.")
        end
        return nil
    end

    local preview, snapshot = COS_OrderScout_BuildWhisperPreviewForLead(lead, heading)
    if not COS_OrderScout_CanSendWhisperPreview(preview, snapshot) then
        return nil
    end

    local throttleBlocked, throttleRemaining = COS_OrderScout_IsSmartAutoReplyGlobalThrottleBlocked()
    if throttleBlocked then
        return nil
    end

    local duplicateBlocked, remaining = COS_OrderScout_IsSmartAutoReplyCooldownBlocked(preview)
    if duplicateBlocked then
        BearMinimum.Print("OrderScout Swap to Alt: duplicate send guard active; no whisper sent for " .. tostring(math.ceil(remaining or 0)) .. " more second(s).")
        return nil
    end

    if not COS_OrderScout_SendWhisperPreviewMessage(preview, lead, "OrderScout Swap to Alt") then
        return nil
    end

    MarkLeadSwapToAltSent(lead, preview, options.readyText)
    COS_OrderScout_RecordSmartAutoReplyCooldown(preview)
    COS_OrderScout_RecordSmartAutoReplyGlobalThrottle(preview)
    COS_OrderScout_RecordOutgoingWhisperPreview(preview)

    COS_OrderScout_RefreshSmartCraftLeadViewsForPreview(preview)

    return preview
end

function COS_HandleCustomerReadyReply(customerName, message, options)
    customerName = Trim(customerName)
    local isActivatorText = IsCustomerOrderSentActivatorText(message)
    if customerName == "" or not COS_FindRecentLeadByExactSender then
        return false
    end

    local lead = COS_FindRecentLeadByExactSender(customerName)
    if type(lead) ~= "table" then
        if isActivatorText then
            RecordUnlinkedCustomerOrderSentActivator(customerName, Trim(message), options)
        end
        return false
    end

    local autoReplySentAt = tonumber(lead.craftAutoReplySentAt) or 0
    if autoReplySentAt <= 0 then
        if isActivatorText then
            local leadInfo = GetCraftNeededInfoForLead(lead)
            RecordCustomerOrderSentActivatorForLead(customerName, Trim(message), lead, leadInfo, options)
        end
        return false
    end

    local hasLinkedCraftItem = LeadHasLinkedCraftItem(lead)
    local isReady, readyText = IsCustomerReadyReplyText(message)
    if not hasLinkedCraftItem then
        if isActivatorText then
            RecordUnlinkedCustomerOrderSentActivator(customerName, readyText ~= "" and readyText or Trim(message), options)
        end
        return false, lead, isReady and "no-linked-item" or "not-linked-smart-lead"
    end

    local info = GetCraftNeededInfoForLead(lead)
    if type(info) ~= "table" then
        if isActivatorText then
            RecordUnlinkedCustomerOrderSentActivator(customerName, readyText ~= "" and readyText or Trim(message), options)
        end
        return false, lead, isReady and "no-craft-needed-info" or "not-craft-needed"
    end

    local destinationState = AnalyzeCustomerDestinationReply(message, info)
    if type(destinationState) == "table" and destinationState.action == "correct" then
        local preview = COS_SendLeadCorrectToonReminder(lead, {
            reason = destinationState.reason,
        })
        if preview == true or type(preview) == "table" then
            lead.customerDestinationQuestionAt = time and time() or 0
            lead.customerDestinationQuestionText = Trim(message)
            lead.customerDestinationQuestionReason = Trim(destinationState.reason)
            return true, lead, destinationState.reason or "correct-toon-reminder"
        end

        return false, lead, "correct-toon-not-sendable"
    end

    if not isReady and type(destinationState) == "table" and destinationState.action == "ready" then
        isReady = true
        readyText = Trim(destinationState.readyText)
        if readyText == "" then
            readyText = Trim(message)
        end
    end

    if not isReady then
        return false
    end

    local now = time and time() or 0
    local handledAt = tonumber(lead.customerReadyHandledAt) or 0
    if handledAt > autoReplySentAt then
        if isActivatorText then
            RecordCustomerOrderSentActivatorForLead(customerName, readyText ~= "" and readyText or Trim(message), lead, info, options)
        end

        local alertShownAt = tonumber(lead.craftNeededAlertShownAt) or 0
        if alertShownAt <= 0 or (now - alertShownAt) > 60 then
            local alertType = GetReadyAlertTypeForCraftNeededInfo(info)
            if alertType then
                ShowCustomerReadyCraftNeededAlert(lead, alertType, readyText)
            end
        end
        return true, lead, "already-handled"
    end

    lead.customerReadyReplyAt = now
    lead.customerReadyText = readyText
    if isActivatorText or IsCustomerOrderSentActivatorText(readyText) then
        RecordCustomerOrderSentActivatorForLead(customerName, readyText ~= "" and readyText or Trim(message), lead, info, options)
    end

    if info.isCurrentCharacter then
        MarkLeadCustomerReadyHandled(lead, readyText)
        return true, lead, "current-character-awaiting-order"
    end

    if info.hasMultipleToons and info.hasAltRoute then
        local swapSent = TrySendSwapToAltForCustomerReady(lead, readyText)
        if swapSent then
            return true, lead, "multi-toon-swap"
        end
    end

    if info.isAlt then
        local swapSent = TrySendSwapToAltForCustomerReady(lead, readyText)
        if swapSent then
            return true, lead, "swap-to-alt"
        end
    end

    return false, lead, "not-sendable"
end


local function GetRecentLeadByListIndex(index)
    index = tonumber(index) or 1
    if index < 1 then
        index = 1
    end

    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = type(profile) == "table" and profile.matchedMessages or nil
    if type(leads) ~= "table" then
        return nil
    end

    return leads[index]
end

local function ResolveLeadWorkflowDiagnosticReference(reference)
    reference = Trim(reference)
    local lowered = reference:lower()
    if reference == "" or lowered == "latest" or lowered == "last" then
        return GetRecentLeadByListIndex(1), "latest"
    end

    local hashIndex = lowered:match("^#(%d+)$") or lowered:match("^lead#?(%d+)$")
    local index = tonumber(hashIndex or reference)
    if index then
        return GetRecentLeadByListIndex(index), "#" .. tostring(index)
    end

    local lead = COS_OrderScout_FindRecentLeadByID(reference)
    if type(lead) == "table" then
        return lead, reference
    end

    return nil, reference
end

function COS_GetLeadWorkflowDiagnostic(leadReference, customerMessage)
    local lead, resolvedReference = ResolveLeadWorkflowDiagnosticReference(leadReference)
    local diagnostic = {
        leadReference = resolvedReference,
        message = tostring(customerMessage or ""),
        hasLead = type(lead) == "table",
        lead = lead,
        liveAutomationEligible = false,
        hasLinkedCraftItem = false,
        hasCraftNeededInfo = false,
        readyDiagnostic = COS_GetCustomerReadyReplyDiagnostic and COS_GetCustomerReadyReplyDiagnostic(customerMessage) or nil,
        destinationState = nil,
        action = "none",
        reason = "no lead",
    }

    if type(lead) ~= "table" then
        return diagnostic
    end

    diagnostic.leadID = lead.id
    diagnostic.sender = Trim(lead.sender)
    diagnostic.leadMessage = tostring(lead.message or "")
    diagnostic.autoReplySentAt = tonumber(lead.craftAutoReplySentAt) or 0
    diagnostic.liveAutomationEligible = diagnostic.autoReplySentAt > 0
    diagnostic.hasLinkedCraftItem = LeadHasLinkedCraftItem(lead) and true or false

    local info = GetCraftNeededInfoForLead(lead)
    diagnostic.info = info
    diagnostic.hasCraftNeededInfo = type(info) == "table"

    if not diagnostic.hasLinkedCraftItem then
        diagnostic.reason = "lead has no linked craft item"
        return diagnostic
    end

    if type(info) ~= "table" then
        diagnostic.reason = "lead has no craft-needed info"
        return diagnostic
    end

    diagnostic.item = Trim(info.item)
    diagnostic.toon = Trim(info.toon)
    diagnostic.profession = Trim(info.profession)
    diagnostic.routing = Trim(info.routing)
    diagnostic.isCurrentCharacter = info.isCurrentCharacter == true
    diagnostic.isAlt = info.isAlt == true
    diagnostic.hasMultipleToons = info.hasMultipleToons == true
    diagnostic.hasAltRoute = info.hasAltRoute == true

    local destinationState = AnalyzeCustomerDestinationReply(customerMessage, info)
    diagnostic.destinationState = destinationState
    if type(destinationState) == "table" and destinationState.action == "correct" then
        diagnostic.action = "sendCorrectToon"
        diagnostic.reason = Trim(destinationState.reason)
        return diagnostic
    end

    local readyAccepted, readyText = IsCustomerReadyReplyText(customerMessage)
    if not readyAccepted and type(destinationState) == "table" and destinationState.action == "ready" then
        readyAccepted = true
        readyText = Trim(destinationState.readyText)
        if readyText == "" then
            readyText = Trim(customerMessage)
        end
    end

    diagnostic.readyAccepted = readyAccepted and true or false
    diagnostic.readyText = Trim(readyText)

    if readyAccepted then
        local alertType = GetReadyAlertTypeForCraftNeededInfo(info)
        diagnostic.alertType = alertType
        if diagnostic.isCurrentCharacter then
            diagnostic.action = "waitForActualCurrentOrder"
            diagnostic.reason = "ready reply for current character craft; banner waits for actual personal order received"
        elseif alertType == "swapToAlt" then
            diagnostic.action = "sendSwapToAltAndShowBanner"
            diagnostic.reason = "ready reply for alt craft"
        else
            diagnostic.action = "readyNoAlert"
            diagnostic.reason = "ready reply but no current/alt alert type"
        end
        return diagnostic
    end

    diagnostic.reason = diagnostic.readyDiagnostic and diagnostic.readyDiagnostic.reason or "not a ready or destination-correction message"
    return diagnostic
end

function COS_PrintLeadWorkflowDiagnostic(leadReference, customerMessage)
    if not BearMinimum or type(BearMinimum.Print) ~= "function" then
        return
    end

    customerMessage = Trim(customerMessage)
    if customerMessage == "" then
        BearMinimum.Print("CraftDB workflow test usage: /craftdb workflowtest [lead#|latest] | <customer message>")
        BearMinimum.Print("Example: /craftdb workflowtest latest | ok who do I send to")
        BearMinimum.Print("Example: /craftdb workflowtest latest | done sir")
        return
    end

    local diagnostic = COS_GetLeadWorkflowDiagnostic(leadReference, customerMessage)
    BearMinimum.Print("BearMinimum workflow test: lead " .. tostring(diagnostic.leadReference or "latest") .. " / message: " .. customerMessage)
    BearMinimum.Print("Workflow test note: dry run only; no whispers sent and no banners shown.")

    if not diagnostic.hasLead then
        BearMinimum.Print("Workflow test result: no stored lead found for that reference.")
        return
    end

    local itemLabel = Trim(diagnostic.item)
    if itemLabel == "" then
        itemLabel = Trim(diagnostic.leadMessage)
    end
    if itemLabel == "" then
        itemLabel = UNKNOWN
    end
    BearMinimum.Print("Workflow test lead: " .. tostring(diagnostic.sender or UNKNOWN) .. " / " .. itemLabel)

    local routingLabel = Trim(diagnostic.routing)
    local toonLabel = Trim(diagnostic.toon)
    local professionLabel = Trim(diagnostic.profession)
    if routingLabel ~= "" then
        BearMinimum.Print("Workflow test routing: " .. routingLabel)
    elseif toonLabel ~= "" then
        BearMinimum.Print("Workflow test routing: " .. toonLabel .. (professionLabel ~= "" and " / " .. professionLabel or ""))
    end

    if diagnostic.liveAutomationEligible then
        BearMinimum.Print("Workflow test live eligibility: Smart Craft reply assist was sent for this lead.")
    else
        BearMinimum.Print("Workflow test live eligibility: no Smart Craft reply assist timestamp on this lead; live automation may not fire from the real handler.")
    end

    local readyDiagnostic = diagnostic.readyDiagnostic
    if type(readyDiagnostic) == "table" then
        BearMinimum.Print("Workflow test ready parser: " .. (readyDiagnostic.accepted and "accepted" or "blocked") .. " - " .. tostring(readyDiagnostic.reason or "unknown"))
    end

    local destinationState = diagnostic.destinationState
    if type(destinationState) == "table" and Trim(destinationState.action) ~= "" then
        BearMinimum.Print("Workflow test destination parser: " .. tostring(destinationState.action) .. " - " .. tostring(destinationState.reason or ""))
    else
        BearMinimum.Print("Workflow test destination parser: no correction action.")
    end

    if diagnostic.action == "sendCorrectToon" then
        BearMinimum.Print("Workflow test dry-run result: would send Send to Toon reply.")
    elseif diagnostic.action == "waitForActualCurrentOrder" then
        BearMinimum.Print("Workflow test dry-run result: would wait for the actual personal order received before showing the current-character banner.")
    elseif diagnostic.action == "sendSwapToAltAndShowBanner" then
        BearMinimum.Print("Workflow test dry-run result: would send Swap to Alt reply and show swap-needed banner.")
    elseif diagnostic.action == "readyNoAlert" then
        BearMinimum.Print("Workflow test dry-run result: ready reply detected, but no safe banner type was resolved.")
    else
        BearMinimum.Print("Workflow test dry-run result: no ready/correction automation would run - " .. tostring(diagnostic.reason or "not matched") .. ".")
    end

    if not diagnostic.liveAutomationEligible then
        BearMinimum.Print("Workflow test live-handler note: real incoming whispers still require a prior Smart Craft reply assist timestamp for that lead.")
    end
end

