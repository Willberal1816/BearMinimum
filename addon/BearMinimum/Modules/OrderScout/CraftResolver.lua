-- OrderScout smart reply/workflow resolver.
-- Craftability, route text, and friend-status helpers live in smaller modules.

local UNKNOWN = "Unknown"
local Trim = BearMinimum.Trim
local BuildReplyTextForSnapshot
local function FormatKnownState(match)
    if not match then
        return "unknown"
    end

    if match.learnedKnown == true then
        return match.learned ~= false and "known" or "not known"
    end

    return "learned state unknown"
end

local function FormatCraftableState(match)
    if not match then
        return "unknown craftability"
    end

    if match.disabled == true then
        return "disabled"
    end

    if match.supportsQualities == true and tonumber(match.maxQuality or 0) > 1 then
        return match.craftable ~= false and "max-rank craftable" or "not max-rank craftable"
    end

    return match.craftable ~= false and "craftable" or "not currently craftable"
end

local function TruncateText(text, maxLength)
    text = Trim(text)
    maxLength = tonumber(maxLength) or 90

    if #text <= maxLength then
        return text
    end

    return text:sub(1, maxLength - 3) .. "..."
end

local function FormatToonRealmLabel(name, realm, key)
    name = Trim(name)
    realm = Trim(realm)
    key = Trim(key)

    if (name == "" or realm == "") and key ~= "" then
        local keyRealm, keyName = key:match("^%s*(.-)%s+%-%s+(.+)%s*$")
        if keyRealm and keyName then
            if realm == "" then realm = Trim(keyRealm) end
            if name == "" then name = Trim(keyName) end
        end
    end

    if name == "" then
        name = key
    end

    if name ~= "" and realm ~= "" and not name:find("-", 1, true) then
        return name .. "-" .. realm
    end

    return name
end

local function GetPlayerBNetTag()
    if type(BNGetInfo) == "function" then
        local results = { pcall(BNGetInfo) }
        if results[1] then
            for index = 2, #results do
                local value = Trim(results[index])
                if value:match("^.+#%d+$") then
                    return value
                end
            end

            for index = 2, #results do
                local value = Trim(results[index])
                if value ~= "" and not tonumber(value) then
                    return value
                end
            end
        end
    end

    return ""
end

local SMART_CRAFT_TEMPLATE_KEYS = { "items", "customer", "toons", "professions", "routing", "Routing", "craftreply", "Bnet", "bnet" }
local LEGACY_SMART_CRAFT_TEMPLATE_KEYS = { "item", "toon", "profession" }

local function ApplyLegacySmartCraftVariableAliases(variables, routes)
    if type(variables) ~= "table" then
        return
    end

    -- Hidden safety net only: these retired aliases are not shown in help or
    -- defaults, but older saved BriskReply bodies must never whisper literal
    -- {item}/{toon}/{profession} text.
    variables.item = variables.items
    variables.toon = variables.toons
    variables.profession = variables.professions

    if type(routes) == "table" and #routes == 1 then
        local route = routes[1]

        variables.item = Trim(route and (route.item or COS_GetRouteItemDisplayLabel(route)))
        if variables.item == "" then
            variables.item = variables.items
        end

        variables.toon = Trim(route and route.toon)
        if variables.toon == "" then
            variables.toon = variables.toons
        end

        variables.profession = Trim(route and route.profession)
        if variables.profession == "" then
            variables.profession = variables.professions
        end
    end
end

local function GetTemplateVariableValue(variables, key)
    if type(variables) ~= "table" then
        return ""
    end

    return Trim(variables[key])
end

local function BuildTemplateVariablesForSnapshot(snapshot, customerName)
    local variables = {
        items = "",
        customer = Trim(customerName),
        toons = "",
        professions = "",
        routing = "",
        Routing = "",
        craftreply = "",
        Bnet = GetPlayerBNetTag(),
        bnet = GetPlayerBNetTag(),
    }

    if type(snapshot) ~= "table" then
        ApplyLegacySmartCraftVariableAliases(variables)
        return variables
    end

    local routes = COS_GetSnapshotItemRoutes(snapshot)

    variables.items = COS_FormatRouteItemList(routes)
    if variables.items == "" then
        variables.items = COS_GetSnapshotItemDisplayLabel(snapshot)
    end
    if variables.items == "" and #routes > 1 then
        variables.items = "those items"
    end

    local professions = COS_GetUniqueRouteValues(routes, "profession")
    variables.professions = table.concat(professions, ", ")
    if variables.professions == "" then
        variables.professions = COS_StripOutgoingChatEscapes(snapshot.professionName)
    end

    local toons = COS_GetUniqueRouteValues(routes, "toon")
    variables.toons = table.concat(toons, ", ")
    if variables.toons == "" then
        local characterName = FormatToonRealmLabel(snapshot.characterName, snapshot.realm, snapshot.characterKey)
        characterName = COS_StripOutgoingChatEscapes(characterName)
        if characterName == "" and snapshot.bestMatchType == "current_character" then
            characterName = COS_GetCurrentPlayerCharacterName()
        end
        variables.toons = characterName
    end

    variables.routing = COS_BuildRouteInstructionText(snapshot)
    variables.Routing = variables.routing
    if BuildReplyTextForSnapshot then
        variables.craftreply = BuildReplyTextForSnapshot(snapshot)
    end

    ApplyLegacySmartCraftVariableAliases(variables, routes)
    return variables
end

local function FormatTemplateVariables(variables)
    if type(variables) ~= "table" then
        return "OrderScout reply variables: unavailable."
    end

    local parts = {}

    for _, key in ipairs(SMART_CRAFT_TEMPLATE_KEYS) do
        local value = GetTemplateVariableValue(variables, key)
        if value == "" then
            value = "(blank)"
        end

        table.insert(parts, "{" .. key .. "}=" .. value)
    end

    return "OrderScout reply variables: " .. table.concat(parts, ", ")
end

function COS_FormatSuggestedReplyVariables(suggestionOrVariables)
    if type(suggestionOrVariables) == "table" and type(suggestionOrVariables.variables) == "table" then
        return FormatTemplateVariables(suggestionOrVariables.variables)
    end

    return FormatTemplateVariables(suggestionOrVariables)
end


BuildReplyTextForSnapshot = function(snapshot)
    if type(snapshot) ~= "table" then
        return "I may be able to help, but I need to check the item first."
    end

    if tonumber(snapshot.itemCandidateCount) == 0 then
        return "I may be able to help, can you please link the item(s) that you need?"
    end

    local itemLabel = COS_GetSnapshotItemDisplayLabel(snapshot)
    if itemLabel == "" then
        itemLabel = "that item"
    end

    if not snapshot.hasMatches then
        return ""
    end

    if snapshot.craftable == false or snapshot.disabled == true then
        return ""
    end

    local routes = COS_GetSnapshotItemRoutes(snapshot)
    local toonValues = COS_GetUniqueRouteValues(routes, "toon")
    if #routes > 1 then
        local sendTo = table.concat(toonValues, ", ")
        if sendTo == "" then
            sendTo = "the right toon"
        end
        return "I can craft those! Send to " .. sendTo .. ". Let me know if you do."
    end

    if #routes == 1 then
        local routedToon = Trim(routes[1].toon)
        if routedToon ~= "" then
            return "I can craft that! Send to " .. routedToon .. ". Let me know if you do."
        end
    end

    local characterName = FormatToonRealmLabel(snapshot.characterName, snapshot.realm, snapshot.characterKey)
    if characterName == "" and snapshot.bestMatchType == "current_character" and UnitName then
        characterName = Trim(UnitName("player"))
    end
    if characterName == "" then
        characterName = snapshot.bestMatchType == "current_character" and "this character" or "an alt"
    end

    return "I can craft that! Send to " .. characterName .. ". Let me know if you do."
end

function COS_BuildSuggestedReplyForCraftabilitySnapshot(snapshot, customerName, message)
    local suggestion = {
        generatedAt = time and time() or 0,
        status = "manual_review",
        confidence = "low",
        text = BuildReplyTextForSnapshot(snapshot),
        variables = BuildTemplateVariablesForSnapshot(snapshot, customerName),
    }

    if type(snapshot) ~= "table" then
        suggestion.reason = "missing craftability snapshot"
        return suggestion
    end

    if tonumber(snapshot.itemCandidateCount) == 0 then
        suggestion.status = "need_item"
        suggestion.reason = "no item candidate detected"
        return suggestion
    end

    if not snapshot.hasMatches then
        suggestion.status = "cannot_craft"
        suggestion.confidence = "medium"
        suggestion.reason = "no stored crafter found"
        return suggestion
    end

    if snapshot.craftable == false or snapshot.disabled == true then
        suggestion.status = "manual_review"
        suggestion.confidence = "medium"
        suggestion.reason = "stored recipe is not currently craftable"
        return suggestion
    end

    if snapshot.bestMatchType == "current_character" then
        suggestion.status = "current_character"
        suggestion.confidence = snapshot.matchedByRecipeName and "medium" or "high"
        suggestion.reason = snapshot.matchedByRecipeName and "current character matched by recipe-name fallback" or "current character can craft detected item"
        return suggestion
    end

    suggestion.status = "alt"
    suggestion.confidence = snapshot.matchedByRecipeName and "medium" or "high"
    suggestion.reason = snapshot.matchedByRecipeName and "alt matched by recipe-name fallback" or "alt can craft detected item"
    return suggestion
end

function COS_BuildSuggestedReplyForMessage(message, customerName)
    local snapshot = COS_BuildCraftabilityLeadSnapshot(message)
    return COS_BuildSuggestedReplyForCraftabilitySnapshot(snapshot, customerName, message), snapshot
end

local function FormatSuggestedReply(suggestion)
    if type(suggestion) ~= "table" then
        return "OrderScout suggested reply: unavailable."
    end

    local status = Trim(suggestion.status)
    if status == "" then
        status = "manual_review"
    end

    local confidence = Trim(suggestion.confidence)
    if confidence == "" then
        confidence = "unknown"
    end

    local text = Trim(suggestion.text)
    if text == "" then
        text = "No suggested reply generated."
    end

    return "OrderScout suggested reply: [" .. status .. ", " .. confidence .. "] " .. text
end

function COS_FormatSuggestedReply(suggestion)
    return FormatSuggestedReply(suggestion)
end

function COS_PrintSuggestedReplyForMessage(message, customerName)
    local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(message, customerName)

    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(snapshot))
    BearMinimum.Print(FormatSuggestedReply(suggestion))
    BearMinimum.Print(FormatTemplateVariables(suggestion and suggestion.variables))

    if type(suggestion) == "table" and Trim(suggestion.reason) ~= "" then
        BearMinimum.Print("OrderScout suggested reply reason: " .. tostring(suggestion.reason) .. ".")
    end

    return suggestion, snapshot
end

function COS_PrintSuggestedReplyVariablesForMessage(message, customerName)
    local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(message, customerName)

    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(snapshot))
    BearMinimum.Print(FormatTemplateVariables(suggestion and suggestion.variables))

    return suggestion, snapshot
end


local function FormatDryRunRouteLine(route)
    if type(route) ~= "table" then
        return nil
    end

    local item = Trim(route.item)
    if item == "" then item = Trim(route.query) end
    if item == "" then item = UNKNOWN end

    local toon = Trim(route.toon)
    if toon == "" then toon = UNKNOWN end

    local profession = Trim(route.profession)
    if profession == "" then profession = UNKNOWN end

    local requirement = "max mats"
    local method = ""
    if type(route.maxRank) == "table" then
        method = Trim(route.maxRank.method)
    end
    local reason = Trim(route.maxRankReason)
    if method == "gold_star" then
        requirement = "max mats + Gold Star"
    elseif method == "concentration" then
        requirement = "max mats + " .. tostring(route.concentrationCost or (route.maxRank and route.maxRank.concentrationCost) or "?") .. " concentration"
    elseif method == "gold_star_concentration" then
        requirement = "max mats + Gold Star + " .. tostring(route.concentrationCost or (route.maxRank and route.maxRank.concentrationCost) or "?") .. " concentration"
    elseif reason ~= "" then
        requirement = reason
    end

    return tostring(item) .. " -> " .. tostring(toon) .. " / " .. tostring(profession) .. " / " .. tostring(requirement)
end

function COS_PrintSmartCraftReplyDryRun(message, customerName)
    local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(message, customerName)

    BearMinimum.Print("OrderScout replytest input: " .. tostring(message or ""))
    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(snapshot))

    local routes = COS_GetSnapshotItemRoutes(snapshot)
    if #routes == 0 then
        BearMinimum.Print("OrderScout replytest route: none.")
    else
        for _, route in ipairs(routes) do
            local line = FormatDryRunRouteLine(route)
            if line then
                BearMinimum.Print("OrderScout replytest route: " .. line .. ".")
            end
        end
    end

    local text = Trim(suggestion and suggestion.text)
    if text == "" then
        BearMinimum.Print("OrderScout replytest whisper: none.")
    else
        BearMinimum.Print("OrderScout replytest whisper: " .. text)
    end

    if type(suggestion) == "table" and Trim(suggestion.reason) ~= "" then
        BearMinimum.Print("OrderScout replytest reason: " .. tostring(suggestion.reason) .. ".")
    end

    return suggestion, snapshot
end


local function ExpandTemplateVariableSet(rendered, variables, keys)
    for _, key in ipairs(keys or {}) do
        local value = GetTemplateVariableValue(variables, key)
        rendered = rendered:gsub("{" .. key .. "}", function()
            return value
        end)
    end

    return rendered
end

local function ExpandReplyTemplate(template, variables)
    local rendered = tostring(template or "")
    variables = type(variables) == "table" and variables or {}

    rendered = ExpandTemplateVariableSet(rendered, variables, SMART_CRAFT_TEMPLATE_KEYS)
    rendered = ExpandTemplateVariableSet(rendered, variables, LEGACY_SMART_CRAFT_TEMPLATE_KEYS)

    return COS_StripOutgoingChatEscapes(rendered)
end

local function FindUnresolvedSmartCraftTemplateToken(text)
    text = tostring(text or "")
    if text == "" or not text:find("{", 1, true) then
        return nil
    end

    for _, key in ipairs(SMART_CRAFT_TEMPLATE_KEYS) do
        if text:find("{" .. key .. "}", 1, true) then
            return key
        end
    end

    for _, key in ipairs(LEGACY_SMART_CRAFT_TEMPLATE_KEYS) do
        if text:find("{" .. key .. "}", 1, true) then
            return key
        end
    end

    return nil
end

function COS_HasUnresolvedSmartCraftReplyToken(text)
    return FindUnresolvedSmartCraftTemplateToken(text) ~= nil
end

function COS_BuildTemplatePreviewForMessage(template, message, customerName)
    local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(message, customerName)
    local variables = suggestion and suggestion.variables or BuildTemplateVariablesForSnapshot(snapshot, customerName)

    return {
        generatedAt = time and time() or 0,
        template = tostring(template or ""),
        renderedText = ExpandReplyTemplate(template, variables),
        variables = variables,
        suggestion = suggestion,
        snapshot = snapshot,
    }
end

function COS_PrintTemplatePreviewForMessage(template, message, customerName)
    local preview = COS_BuildTemplatePreviewForMessage(template, message, customerName)

    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(preview.snapshot))
    BearMinimum.Print(FormatTemplateVariables(preview.variables))
    BearMinimum.Print("OrderScout template preview: " .. tostring(preview.renderedText or ""))

    return preview
end

local EnsureLeadCraftabilitySnapshot

local function TemplateShouldPreferSourceItemSnapshot(template)
    template = tostring(template or "")
    if template == "" or not template:find("{", 1, true) then
        return false
    end

    return template:find("{Routing}", 1, true)
        or template:find("{routing}", 1, true)
        or template:find("{craftreply}", 1, true)
        or template:find("{items}", 1, true)
        or template:find("{toons}", 1, true)
        or template:find("{professions}", 1, true)
        or template:find("{item}", 1, true)
        or template:find("{toon}", 1, true)
        or template:find("{profession}", 1, true)
end

local function BuildSourceMessageVariablesForTemplate(template, customerName, sourceMessage)
    if not TemplateShouldPreferSourceItemSnapshot(template) then
        return nil
    end

    sourceMessage = Trim(sourceMessage)
    if sourceMessage == "" then
        return nil
    end

    local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(sourceMessage, customerName)
    if type(snapshot) ~= "table" or tonumber(snapshot.itemCandidateCount or 0) <= 0 then
        return nil
    end

    local variables = suggestion and suggestion.variables
    if type(variables) ~= "table" then
        variables = BuildTemplateVariablesForSnapshot(snapshot, customerName)
    end

    return variables, snapshot, suggestion
end

function COS_RenderSmartCraftReplyTemplateForCustomer(template, customerName, sourceMessage)
    template = tostring(template or "")
    customerName = Trim(customerName)
    sourceMessage = Trim(sourceMessage)

    local variables = BuildSourceMessageVariablesForTemplate(template, customerName, sourceMessage)

    local lead = customerName ~= "" and COS_FindRecentLeadByExactSender and COS_FindRecentLeadByExactSender(customerName) or nil
    if type(variables) ~= "table" and type(lead) == "table" then
        EnsureLeadCraftabilitySnapshot(lead)
        variables = lead.craftSuggestion and lead.craftSuggestion.variables
        if type(variables) ~= "table" then
            variables = BuildTemplateVariablesForSnapshot(lead.craftAnalysis, lead.sender or customerName)
        end
    end

    if type(variables) ~= "table" and sourceMessage ~= "" then
        local suggestion, snapshot = COS_BuildSuggestedReplyForMessage(sourceMessage, customerName)
        variables = suggestion and suggestion.variables or BuildTemplateVariablesForSnapshot(snapshot, customerName)
    end

    if type(variables) ~= "table" then
        variables = BuildTemplateVariablesForSnapshot(nil, customerName)
    end

    return ExpandReplyTemplate(template, variables), variables
end





EnsureLeadCraftabilitySnapshot = function(lead)
    if type(lead) ~= "table" then
        return nil, nil
    end

    local currentCharacterKey = COS_GetOrderScoutCurrentCharacterKey and COS_GetOrderScoutCurrentCharacterKey() or nil
    if type(lead.craftAnalysis) ~= "table" or lead.craftAnalysisCharacterKey ~= currentCharacterKey then
        COS_AnalyzeLeadCraftability(lead)
    elseif type(lead.craftSuggestion) ~= "table" and COS_BuildSuggestedReplyForCraftabilitySnapshot then
        lead.craftSuggestion = COS_BuildSuggestedReplyForCraftabilitySnapshot(lead.craftAnalysis, lead.sender, lead.message)
    end

    return lead.craftAnalysis, lead.craftSuggestion
end

local function GetRecentLeadByIndex(leadIndex, contextLabel)
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = profile and profile.matchedMessages or nil
    contextLabel = Trim(contextLabel)
    if contextLabel == "" then
        contextLabel = "OrderScout lead"
    end

    leadIndex = tonumber(leadIndex)

    if type(leads) ~= "table" then
        BearMinimum.Print(contextLabel .. ": no active lead data found.")
        return nil, nil
    end

    if not leadIndex or leadIndex < 1 or leadIndex > #leads then
        BearMinimum.Print(contextLabel .. ": lead index must be between 1 and " .. tostring(#leads) .. ".")
        return nil, leads
    end

    local lead = leads[leadIndex]
    if type(lead) ~= "table" then
        BearMinimum.Print(contextLabel .. ": lead " .. tostring(leadIndex) .. " is unavailable.")
        return nil, leads
    end

    return lead, leads
end

function COS_PrintTemplatePreviewForRecentLead(leadIndex, template)
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = profile and profile.matchedMessages or nil

    leadIndex = tonumber(leadIndex)
    template = tostring(template or "")

    if type(leads) ~= "table" then
        BearMinimum.Print("OrderScout lead template preview: no active lead data found.")
        return nil
    end

    if not leadIndex or leadIndex < 1 or leadIndex > #leads then
        BearMinimum.Print("OrderScout lead template preview: lead index must be between 1 and " .. tostring(#leads) .. ".")
        return nil
    end

    if Trim(template) == "" then
        BearMinimum.Print("OrderScout lead template preview: no template provided.")
        return nil
    end

    local lead = leads[leadIndex]
    if type(lead) ~= "table" then
        BearMinimum.Print("OrderScout lead template preview: lead " .. tostring(leadIndex) .. " is unavailable.")
        return nil
    end

    EnsureLeadCraftabilitySnapshot(lead)

    local variables = lead.craftSuggestion and lead.craftSuggestion.variables
    if type(variables) ~= "table" then
        variables = BuildTemplateVariablesForSnapshot(lead.craftAnalysis, lead.sender)
    end

    local rendered = ExpandReplyTemplate(template, variables)
    lead.craftTemplatePreview = {
        generatedAt = time and time() or 0,
        template = template,
        renderedText = rendered,
    }

    local sender = Trim(lead.sender)
    if sender == "" then
        sender = UNKNOWN
    end

    local message = TruncateText(lead.message or "", 100)
    BearMinimum.Print("OrderScout lead template source: lead " .. tostring(leadIndex) .. " / " .. sender .. " / " .. tostring(lead.channel or UNKNOWN) .. " / " .. message)
    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(lead.craftAnalysis))
    BearMinimum.Print(FormatTemplateVariables(variables))
    BearMinimum.Print("OrderScout lead template preview: " .. tostring(rendered or ""))

    return lead.craftTemplatePreview, lead
end


local function FindBriskReplyTemplateByHeading(heading)
    heading = Trim(heading)
    if heading == "" then
        return nil
    end

    if type(CBR_DB) ~= "function" then
        return nil
    end

    local db = CBR_DB()
    local replies = db and db.replies or nil
    if type(replies) ~= "table" then
        return nil
    end

    local normalizedHeading = COS_NormalizeKey(heading)
    for _, reply in ipairs(replies) do
        if type(reply) == "table" and COS_NormalizeKey(reply.heading) == normalizedHeading then
            return reply
        end
    end

    return nil
end

local function PrintBriskReplyTemplateNotFound(heading)
    BearMinimum.Print("OrderScout BriskReply template preview: no BriskReply heading found for " .. tostring(Trim(heading)) .. ".")

    if type(CBR_DB) ~= "function" then
        BearMinimum.Print("OrderScout BriskReply template preview: BriskReply database is not available.")
        return
    end

    local replies = CBR_DB().replies or {}
    if type(replies) ~= "table" or #replies == 0 then
        BearMinimum.Print("OrderScout BriskReply template preview: no BriskReply templates are configured.")
        return
    end

    local headings = {}
    for index, reply in ipairs(replies) do
        if index > 8 then
            break
        end

        if type(reply) == "table" and Trim(reply.heading) ~= "" then
            headings[#headings + 1] = Trim(reply.heading)
        end
    end

    if #headings > 0 then
        BearMinimum.Print("OrderScout BriskReply headings: " .. table.concat(headings, ", ") .. ".")
    end
end


local function GetScannerBriskReplySettings()
    local db = COS_GetCraftDatabaseStore()
    if type(db) ~= "table" then
        return nil
    end

    if type(db.scanner) ~= "table" then
        db.scanner = {}
    end

    if type(db.scanner.briskReply) ~= "table" then
        db.scanner.briskReply = {}
    end

    return db.scanner.briskReply
end


local SMART_CRAFT_REPLY_ROLES = {
    { key = "craftFound", label = "Crafter Found" },
    { key = "noCrafter", label = "No Crafter Found" },
    { key = "noItem", label = "Need Item" },
    { key = "followUp", label = "Follow-Up" },
    { key = "correctToon", label = "Send to Toon" },
    { key = "swapToAlt", label = "Swap to Alt" },
    { key = "thankYou", label = "Thank You" },
    { key = "thankYouFriend", label = "Thank You Friend" },
    { key = "closeOutLead", label = "Close-Out Lead" },
}

local SMART_CRAFT_REPLY_ROLE_LOOKUP = {}
for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
    SMART_CRAFT_REPLY_ROLE_LOOKUP[role.key] = role
    SMART_CRAFT_REPLY_ROLE_LOOKUP[COS_NormalizeKey(role.key)] = role
    SMART_CRAFT_REPLY_ROLE_LOOKUP[COS_NormalizeKey(role.label)] = role
end
SMART_CRAFT_REPLY_ROLE_LOOKUP[COS_NormalizeKey("Send to Correct Toon")] = SMART_CRAFT_REPLY_ROLE_LOOKUP.correctToon
SMART_CRAFT_REPLY_ROLE_LOOKUP[COS_NormalizeKey("Send to Correct To")] = SMART_CRAFT_REPLY_ROLE_LOOKUP.correctToon

local function GetSmartCraftReplyRole(roleKey)
    roleKey = Trim(roleKey)
    return SMART_CRAFT_REPLY_ROLE_LOOKUP[roleKey] or SMART_CRAFT_REPLY_ROLE_LOOKUP[COS_NormalizeKey(roleKey)]
end

local function GetSmartCraftReplyTemplates()
    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        return nil
    end

    if type(settings.smartTemplates) ~= "table" then
        settings.smartTemplates = {}
    end

    return settings.smartTemplates, settings
end


function COS_IsSmartCraftAutoReplyEnabled()
    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        return true
    end

    return settings.smartAutoReplyEnabled ~= false
end

function COS_SetSmartCraftAutoReplyEnabled(value, silent)
    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: CraftDB storage is not available.")
        return false
    end

    settings.smartAutoReplyEnabled = value and true or false
    settings.updatedAt = time and time() or 0
    if not silent then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: click-to-send " .. (settings.smartAutoReplyEnabled and "enabled" or "disabled") .. ".")
    end
    return true
end

local function IsSameHeading(left, right)
    return COS_NormalizeKey(left) ~= "" and COS_NormalizeKey(left) == COS_NormalizeKey(right)
end

local function GetSmartCraftReplyHeading(roleKey)
    local role = GetSmartCraftReplyRole(roleKey)
    if not role then
        return ""
    end

    local templates = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        return ""
    end

    return Trim(templates[role.key])
end

local function GetSmartCraftReplyTemplate(roleKey)
    local heading = GetSmartCraftReplyHeading(roleKey)
    if heading == "" then
        return nil, ""
    end

    return FindBriskReplyTemplateByHeading(heading), heading
end

local function IsReturnLead(lead)
    if type(lead) ~= "table" then
        return false
    end

    -- Kept for legacy diagnostics; Smart Craft replies now use a simpler
    -- Crafter Found / No Crafter Found outcome model.
    if lead.privateWhisperAutoReply == true and lead.previousCustomer ~= nil then
        return lead.previousCustomer == true
    end

    return COS_IsPreviousCustomer and COS_IsPreviousCustomer(lead.sender) and true or false
end

local function GetSmartCraftReplyRoleKeyForLead(lead, snapshot)
    if type(snapshot) ~= "table" then
        return nil
    end

    if tonumber(snapshot.itemCandidateCount) == 0 then
        return "noItem"
    end

    if not snapshot.hasMatches then
        return nil
    end

    if snapshot.craftable == false or snapshot.disabled == true then
        return nil
    end

    return "craftFound"
end

local function GetSmartCraftReplyTemplateForLead(lead, snapshot)
    local roleKey = GetSmartCraftReplyRoleKeyForLead(lead, snapshot)
    local role = roleKey and GetSmartCraftReplyRole(roleKey) or nil
    if not role then
        return nil, "", nil, ""
    end

    local reply, heading = GetSmartCraftReplyTemplate(role.key)
    return reply, heading, role.key, role.label
end

local function GetSmartCraftAutoReplyLeadTypeLabel(lead)
    return IsReturnLead(lead) and "Return" or "Fresh"
end

local function ApplySmartCraftDecisionRole(decision, roleKey, fallbackHeading, fallbackReason)
    local role = roleKey and GetSmartCraftReplyRole(roleKey) or nil
    if not role then
        decision.reason = fallbackReason or "no Smart Craft Reply Assist role resolved"
        return decision
    end

    local reply, heading = GetSmartCraftReplyTemplate(role.key)
    decision.roleKey = role.key
    decision.roleLabel = role.label
    decision.heading = Trim(type(reply) == "table" and (reply.heading or heading) or heading)
    decision.templateFound = type(reply) == "table"
    decision.sendAllowed = true

    if decision.templateFound then
        decision.reason = "assigned BriskReply template"
    elseif decision.heading ~= "" then
        decision.reason = "assigned BriskReply heading is missing"
    else
        decision.fallback = true
        decision.heading = fallbackHeading or "Built-in smart craft suggestion"
        decision.reason = fallbackReason or "no assigned template; using built-in suggestion"
    end

    return decision
end

local function BuildSmartCraftAutoReplyDecision(lead, snapshot)
    local decision = {
        leadType = GetSmartCraftAutoReplyLeadTypeLabel(lead),
        roleKey = nil,
        roleLabel = "",
        heading = "",
        templateFound = false,
        fallback = false,
        sendAllowed = false,
        reason = "",
    }

    if type(snapshot) ~= "table" then
        decision.reason = "no craftability snapshot"
        return decision
    end

    local roleKey = GetSmartCraftReplyRoleKeyForLead(lead, snapshot)

    if tonumber(snapshot.itemCandidateCount) == 0 then
        return ApplySmartCraftDecisionRole(decision, roleKey, "Built-in Need Item fallback", "no item detected")
    end

    if not snapshot.hasMatches then
        decision.reason = "no stored max-rank craftable match"
        return decision
    end

    if snapshot.craftable == false or snapshot.disabled == true then
        decision.reason = snapshot.maxRankReason or "stored crafter is not max-rank craftable"
        return decision
    end

    if not roleKey then
        decision.reason = "no Smart Craft Reply Assist role resolved"
        return decision
    end

    return ApplySmartCraftDecisionRole(decision, roleKey, "Built-in craftable suggestion", "no assigned template; using built-in craftable suggestion")
end

local function FormatSmartCraftAutoReplyDecision(decision)
    if type(decision) ~= "table" then
        return "OrderScout Smart Craft Reply Assist decision: unavailable."
    end

    local label = Trim(decision.roleLabel)
    if label == "" then
        label = tostring(decision.leadType or "Fresh") .. " Lead"
    end

    local source = Trim(decision.heading)
    if source == "" then
        source = tostring(decision.reason or "none")
    end

    local state = decision.sendAllowed and "sendable" or "blocked"
    local reason = Trim(decision.reason)
    if reason ~= "" then
        reason = " / " .. reason
    end

    return "OrderScout Smart Craft Reply Assist decision: " .. label .. " / " .. source .. " / " .. state .. reason .. "."
end

function COS_FormatSmartCraftAutoReplyDecisionForLead(lead, snapshot)
    if type(snapshot) ~= "table" and type(lead) == "table" then
        snapshot = lead.craftAnalysis
    end

    return FormatSmartCraftAutoReplyDecision(BuildSmartCraftAutoReplyDecision(lead, snapshot))
end

function COS_GetSmartCraftReplyRoles()
    return SMART_CRAFT_REPLY_ROLES
end

function COS_GetSmartCraftReplyTemplateHeading(roleKey)
    local role = GetSmartCraftReplyRole(roleKey)
    if not role then
        return "", false, nil
    end

    local reply, heading = GetSmartCraftReplyTemplate(role.key)
    if type(reply) == "table" then
        return Trim(reply.heading or heading), true, role.label
    end

    return Trim(heading), false, role.label
end

function COS_GetSmartCraftReplyAssignmentForHeading(heading)
    heading = Trim(heading)
    if heading == "" then
        return nil, nil
    end

    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        local storedHeading = GetSmartCraftReplyHeading(role.key)
        if IsSameHeading(storedHeading, heading) then
            return role.key, role.label
        end
    end

    return nil, nil
end

function COS_IsSmartCraftReplyHeadingHiddenFromQuickSend(heading)
    -- Show every configured BriskReply in the BearMinimum Chat BriskReplies menu.
    -- Workflow-matched Smart Craft roles still drive automation, but manual sends should
    -- always have the full reply set available while defaults are being fine-tuned.
    return false
end

function COS_IsCloseOutLeadReplyHeading(heading)
    heading = Trim(heading)
    if heading == "" then
        return false
    end

    local closeOutHeading = GetSmartCraftReplyHeading("closeOutLead")
    return IsSameHeading(closeOutHeading, heading)
end

local function RefreshSmartCraftLeadViews(customerName)
    if BearMinimum_OrderScout_RefreshLeadsWindow then
        BearMinimum_OrderScout_RefreshLeadsWindow()
    end

    customerName = Trim(customerName)
    if customerName ~= "" and BearMinimum_OrderScout_RefreshCustomerHistoryView then
        BearMinimum_OrderScout_RefreshCustomerHistoryView(customerName)
    end
end

local function RefreshSmartCraftLeadViewsForPreview(preview)
    if type(preview) == "table" then
        RefreshSmartCraftLeadViews(preview.target)
    else
        RefreshSmartCraftLeadViews()
    end
end

function COS_HandleBriskReplySent(reply, playerName)
    if type(reply) ~= "table" or not COS_IsCloseOutLeadReplyHeading(reply.heading) then
        return false
    end

    playerName = Trim(playerName)
    if playerName == "" or not COS_FindRecentLeadByExactSender or not COS_RemoveMatchedMessage then
        return false
    end

    local lead = COS_FindRecentLeadByExactSender(playerName)
    if type(lead) ~= "table" then
        return false
    end

    local removed = COS_RemoveMatchedMessage(lead)
    if removed then
        RefreshSmartCraftLeadViews(playerName)
    end

    return removed
end

function COS_SetSmartCraftReplyTemplateHeading(roleKey, heading)
    local role = GetSmartCraftReplyRole(roleKey)
    if not role then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: unknown role " .. tostring(roleKey) .. ".")
        return false
    end

    heading = Trim(heading)
    if heading == "" then
        return COS_ClearSmartCraftReplyTemplateHeading(role.key)
    end

    local reply = FindBriskReplyTemplateByHeading(heading)
    if type(reply) ~= "table" then
        PrintBriskReplyTemplateNotFound(heading)
        return false
    end

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" or type(settings) ~= "table" then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: CraftDB storage is not available.")
        return false
    end

    templates[role.key] = Trim(reply.heading)
    settings.updatedAt = time and time() or 0
    BearMinimum.Print("OrderScout Smart Craft Reply Assist: " .. role.label .. " template set to " .. tostring(reply.heading) .. ".")
    return true
end

function COS_ClearSmartCraftReplyTemplateHeading(roleKey)
    local role = GetSmartCraftReplyRole(roleKey)
    if not role then
        return false
    end

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) == "table" then
        templates[role.key] = nil
    end
    if type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist: " .. role.label .. " template cleared.")
    return true
end

function COS_ClearSmartCraftReplyTemplateAssignmentsForHeading(heading)
    heading = Trim(heading)
    if heading == "" then
        return 0
    end

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        return 0
    end

    local cleared = 0
    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        if IsSameHeading(templates[role.key], heading) then
            templates[role.key] = nil
            cleared = cleared + 1
        end
    end

    if cleared > 0 and type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    return cleared
end

function COS_AssignSmartCraftReplyTemplateHeading(roleKey, heading)
    heading = Trim(heading)
    if heading == "" then
        return false
    end

    if Trim(roleKey) == "" then
        local cleared = COS_ClearSmartCraftReplyTemplateAssignmentsForHeading(heading)
        if cleared > 0 then
            BearMinimum.Print("OrderScout Smart Craft Reply Assist: " .. tostring(heading) .. " left unassigned for quick replies.")
        end
        return true
    end

    local role = GetSmartCraftReplyRole(roleKey)
    if not role then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: unknown role " .. tostring(roleKey) .. ".")
        return false
    end

    local reply = FindBriskReplyTemplateByHeading(heading)
    if type(reply) ~= "table" then
        PrintBriskReplyTemplateNotFound(heading)
        return false
    end

    COS_ClearSmartCraftReplyTemplateAssignmentsForHeading(reply.heading or heading)
    return COS_SetSmartCraftReplyTemplateHeading(role.key, reply.heading or heading)
end

function COS_RenameSmartCraftReplyTemplateHeading(oldHeading, newHeading)
    oldHeading = Trim(oldHeading)
    newHeading = Trim(newHeading)
    if oldHeading == "" or newHeading == "" then
        return 0
    end

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        return 0
    end

    local renamed = 0
    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        if IsSameHeading(templates[role.key], oldHeading) then
            templates[role.key] = newHeading
            renamed = renamed + 1
        end
    end

    if renamed > 0 and type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    return renamed
end

function COS_ClearAllSmartCraftReplyTemplateHeadings()
    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        return false
    end

    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        templates[role.key] = nil
    end

    if type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist: all lead templates cleared.")
    return true
end

local DEFAULT_SMART_CRAFT_BRISK_REPLIES = {
    {
        roleKey = "craftFound",
        heading = "Crafter Found",
        body = "{craftreply}",
    },
    {
        roleKey = "noCrafter",
        heading = "No Crafter Found",
        body = "Sorry, I am unable to craft that item!",
    },
    {
        roleKey = "noItem",
        heading = "Need Item",
        body = "I may be able to help, can you please link the item(s) that you need?",
    },
    {
        roleKey = "correctToon",
        heading = "Send to Toon",
        body = "{Routing}",
    },
    {
        roleKey = "swapToAlt",
        heading = "Swap to Alt",
        body = "Got it, swapping toons now.",
    },
    {
        roleKey = "followUp",
        heading = "Follow-Up",
        body = "Hi there, just checking, do you still need help crafting?",
    },
    {
        roleKey = "thankYou",
        heading = "Thank You",
        body = "Thanks again, hmu anytime! Bnet: {Bnet}",
    },
    {
        roleKey = "thankYouFriend",
        heading = "Thank You Friend",
        body = "Thanks again friend, hmu anytime!",
    },
    {
        roleKey = "closeOutLead",
        heading = "Close-Out Lead",
        body = "NP! Just wanted to make sure you were helped! Here in the future if you need me, {Bnet}",
    },
}

local SMART_CRAFT_DEFAULT_BODY_BY_ROLE = {}
for _, defaultReply in ipairs(DEFAULT_SMART_CRAFT_BRISK_REPLIES) do
    SMART_CRAFT_DEFAULT_BODY_BY_ROLE[defaultReply.roleKey] = defaultReply.body
end

local function NormalizeSmartCraftBodyForUpgrade(body)
    return tostring(body or ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
end

local LEGACY_SMART_CRAFT_DEFAULT_BODY_UPGRADES = {
    ["I may be able to help, but I need to know which item you need crafted."] = "I may be able to help, can you please link the item(s) that you need?",
    ["Got it, swapping now."] = "Got it, swapping toons now.",
    ["Got it, swapping to {toon} now for {profession}."] = "Got it, swapping toons now.",
    ["Got it, swapping to {toons} now for {professions}."] = "Got it, swapping toons now.",
    ["I do not currently have {items} listed as craftable on my characters."] = "Sorry, I am unable to craft that item!",
    ['Please send that crafting order to {toon}, then reply "done" once it is sent.'] = "{Routing}",
    ['Please send that crafting order to {toons}, then reply "done" once it is sent.'] = "{Routing}",
    ["{routing}"] = "{Routing}",
    ["I can craft that for you on {toon}. Let me know if you send please!"] = "{craftreply}",
    ["I can craft that for you on {toons}. Let me know if you send please!"] = "{craftreply}",
}

local function GetUpgradedSmartCraftDefaultBody(roleKey, body)
    local normalizedBody = NormalizeSmartCraftBodyForUpgrade(body)
    local upgradedBody = LEGACY_SMART_CRAFT_DEFAULT_BODY_UPGRADES[normalizedBody]
    if upgradedBody then
        return upgradedBody
    end

    if roleKey == "swapToAlt" and normalizedBody == "Got it, swapping to {toon} now for {profession}." then
        return SMART_CRAFT_DEFAULT_BODY_BY_ROLE.swapToAlt
    end

    return nil
end

local function FindBriskReplyByHeadingInsensitive(heading)
    if type(CBR_DB) ~= "function" then
        return nil
    end

    local db = CBR_DB()
    local replies = db and db.replies or nil
    if type(replies) ~= "table" then
        return nil
    end

    local normalizedHeading = COS_NormalizeKey(heading)
    for _, reply in ipairs(replies) do
        if type(reply) == "table" and COS_NormalizeKey(reply.heading) == normalizedHeading then
            return reply
        end
    end

    return nil
end

function COS_UpgradeSmartCraftBriskReplyDefaults(silent)
    if type(CBR_DB) ~= "function" then
        return 0
    end

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        return 0
    end

    local updated = 0

    local oldCorrectToonReply = FindBriskReplyByHeadingInsensitive("Send to Correct Toon") or FindBriskReplyByHeadingInsensitive("Send to Correct To")
    local newCorrectToonReply = FindBriskReplyByHeadingInsensitive("Send to Toon")
    if type(oldCorrectToonReply) == "table" and type(newCorrectToonReply) ~= "table" then
        oldCorrectToonReply.heading = "Send to Toon"
        templates.correctToon = "Send to Toon"
        updated = updated + 1
    elseif type(newCorrectToonReply) == "table" and (IsSameHeading(templates.correctToon, "Send to Correct Toon") or IsSameHeading(templates.correctToon, "Send to Correct To")) then
        templates.correctToon = "Send to Toon"
        updated = updated + 1
    end

    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        local heading = Trim(templates[role.key])
        if heading == "" then
            local defaultBody = SMART_CRAFT_DEFAULT_BODY_BY_ROLE[role.key]
            if defaultBody then
                for _, defaultReply in ipairs(DEFAULT_SMART_CRAFT_BRISK_REPLIES) do
                    if defaultReply.roleKey == role.key then
                        heading = defaultReply.heading
                        break
                    end
                end
            end
        end

        if heading ~= "" then
            local reply = FindBriskReplyByHeadingInsensitive(heading)
            if type(reply) == "table" then
                local upgradedBody = GetUpgradedSmartCraftDefaultBody(role.key, reply.body)
                if upgradedBody and NormalizeSmartCraftBodyForUpgrade(reply.body) ~= NormalizeSmartCraftBodyForUpgrade(upgradedBody) then
                    reply.body = upgradedBody
                    updated = updated + 1
                end
            end
        end
    end

    if updated > 0 and type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    if updated > 0 and not silent then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: " .. tostring(updated) .. " legacy default BriskReply template(s) updated.")
    end

    return updated
end

function COS_CreateDefaultSmartCraftBriskReplies()
    if type(CBR_DB) ~= "function" or type(CBR_AddReply) ~= "function" then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: BriskReply database is not available.")
        return false
    end

    local db = CBR_DB()
    db.replies = type(db.replies) == "table" and db.replies or {}

    local templates, settings = GetSmartCraftReplyTemplates()
    if type(templates) ~= "table" then
        BearMinimum.Print("OrderScout Smart Craft Reply Assist: CraftDB storage is not available.")
        return false
    end

    local created = 0
    local assigned = 0

    for _, defaultReply in ipairs(DEFAULT_SMART_CRAFT_BRISK_REPLIES) do
        local heading = CBR_LimitHeading and CBR_LimitHeading(defaultReply.heading) or Trim(defaultReply.heading)
        if heading ~= "" then
            local existing = FindBriskReplyByHeadingInsensitive(heading)
            if not existing then
                local ok = CBR_AddReply(heading, defaultReply.body)
                if ok then
                    created = created + 1
                end
            end

            if FindBriskReplyByHeadingInsensitive(heading) then
                templates[defaultReply.roleKey] = heading
                assigned = assigned + 1
            end
        end
    end

    local upgraded = COS_UpgradeSmartCraftBriskReplyDefaults and COS_UpgradeSmartCraftBriskReplyDefaults(true) or 0

    if type(settings) == "table" then
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist: " .. tostring(created) .. " default BriskReply template(s) created, " .. tostring(assigned) .. " role assignment(s) set, " .. tostring(upgraded) .. " legacy default template(s) updated.")
    return true
end

function COS_PrintSmartCraftReplyTemplates()
    BearMinimum.Print("OrderScout Smart Craft Reply Assist assignments:")

    for _, role in ipairs(SMART_CRAFT_REPLY_ROLES) do
        local heading, found = COS_GetSmartCraftReplyTemplateHeading(role.key)
        if heading == "" then
            BearMinimum.Print("- " .. role.label .. ": none")
        elseif found then
            BearMinimum.Print("- " .. role.label .. ": " .. heading)
        else
            BearMinimum.Print("- " .. role.label .. ": missing BriskReply heading " .. heading)
        end
    end
end

local function GetActiveBriskReplyHeading()
    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        return ""
    end

    return Trim(settings.heading)
end

local function GetActiveBriskReplyTemplate()
    local heading = GetActiveBriskReplyHeading()
    if heading == "" then
        return nil, ""
    end

    return FindBriskReplyTemplateByHeading(heading), heading
end

function COS_GetActiveBriskReplyTemplateHeading()
    local reply, heading = GetActiveBriskReplyTemplate()
    if type(reply) == "table" then
        return Trim(reply.heading or heading), true
    end

    return Trim(heading), false
end

function COS_SetActiveBriskReplyTemplateHeading(heading)
    heading = Trim(heading)
    if heading == "" then
        BearMinimum.Print("OrderScout active BriskReply template: usage is /craftdb briskset <BriskReply heading>.")
        return false
    end

    local reply = FindBriskReplyTemplateByHeading(heading)
    if type(reply) ~= "table" then
        PrintBriskReplyTemplateNotFound(heading)
        return false
    end

    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        BearMinimum.Print("OrderScout active BriskReply template: CraftDB storage is not available.")
        return false
    end

    settings.heading = Trim(reply.heading)
    settings.updatedAt = time and time() or 0
    BearMinimum.Print("OrderScout active BriskReply template set: " .. tostring(settings.heading) .. ".")
    return true
end

function COS_ClearActiveBriskReplyTemplateHeading()
    local settings = GetScannerBriskReplySettings()
    if type(settings) == "table" then
        settings.heading = nil
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout active BriskReply template cleared.")
    return true
end

function COS_PrintActiveBriskReplyTemplateHeading()
    local reply, heading = GetActiveBriskReplyTemplate()
    if heading == "" then
        BearMinimum.Print("OrderScout active BriskReply template: none set.")
        return nil
    end

    if type(reply) ~= "table" then
        BearMinimum.Print("OrderScout active BriskReply template: " .. tostring(heading) .. " is set but no matching BriskReply heading was found.")
        PrintBriskReplyTemplateNotFound(heading)
        return nil
    end

    BearMinimum.Print("OrderScout active BriskReply template: " .. tostring(reply.heading or heading) .. ".")
    return reply
end

function COS_PrintBriskReplyTemplatePreviewForMessage(heading, message, customerName)
    local reply = FindBriskReplyTemplateByHeading(heading)
    if type(reply) ~= "table" then
        PrintBriskReplyTemplateNotFound(heading)
        return nil
    end

    local template = Trim(reply.body)
    if template == "" then
        BearMinimum.Print("OrderScout BriskReply template preview: heading " .. tostring(reply.heading or heading) .. " has no body text.")
        return nil
    end

    BearMinimum.Print("OrderScout BriskReply template source: " .. tostring(reply.heading or heading) .. ".")
    local preview = COS_PrintTemplatePreviewForMessage(template, message, customerName)
    if type(preview) == "table" then
        preview.briskReplyHeading = reply.heading
    end

    return preview
end

function COS_PrintBriskReplyTemplatePreviewForRecentLead(leadIndex, heading)
    local reply = FindBriskReplyTemplateByHeading(heading)
    if type(reply) ~= "table" then
        PrintBriskReplyTemplateNotFound(heading)
        return nil
    end

    local template = Trim(reply.body)
    if template == "" then
        BearMinimum.Print("OrderScout BriskReply lead preview: heading " .. tostring(reply.heading or heading) .. " has no body text.")
        return nil
    end

    BearMinimum.Print("OrderScout BriskReply lead template source: " .. tostring(reply.heading or heading) .. ".")
    local preview, lead = COS_PrintTemplatePreviewForRecentLead(leadIndex, template)
    if type(preview) == "table" then
        preview.briskReplyHeading = reply.heading
    end

    return preview, lead
end



local function ResolveWhisperPreviewTemplate(heading, lead, snapshot)
    heading = Trim(heading)

    if heading ~= "" then
        local reply = FindBriskReplyTemplateByHeading(heading)
        if type(reply) ~= "table" then
            PrintBriskReplyTemplateNotFound(heading)
            return nil, nil
        end

        local body = Trim(reply.body)
        if body == "" then
            BearMinimum.Print("OrderScout whisper preview: BriskReply heading " .. tostring(reply.heading or heading) .. " has no body text.")
            return nil, nil
        end

        return body, "BriskReply " .. tostring(reply.heading or heading), nil, "Explicit BriskReply", Trim(reply.heading or heading), false
    end

    local smartReply, smartHeading, smartRoleKey, smartRoleLabel = GetSmartCraftReplyTemplateForLead(lead, snapshot)
    if type(smartReply) == "table" and Trim(smartReply.body) ~= "" then
        return Trim(smartReply.body), "Smart Craft Reply Assist " .. tostring(smartRoleLabel) .. " / " .. tostring(smartReply.heading or smartHeading), smartRoleKey, smartRoleLabel, Trim(smartReply.heading or smartHeading), false
    end

    local suggestion = type(lead) == "table" and lead.craftSuggestion or nil
    if type(suggestion) == "table" and Trim(suggestion.text) ~= "" then
        local decision = BuildSmartCraftAutoReplyDecision(lead, snapshot)
        return Trim(suggestion.text), "suggested reply", decision.roleKey, decision.roleLabel, Trim(decision.heading), decision.fallback == true
    end

    return nil, nil
end

local function BuildWhisperPreviewForLead(lead, heading, leadIndex)
    if type(lead) ~= "table" then
        return nil
    end

    local snapshot, suggestion = EnsureLeadCraftabilitySnapshot(lead)
    local template, templateSource, smartRoleKey, smartRoleLabel, smartTemplateHeading, smartFallback = ResolveWhisperPreviewTemplate(heading, lead, snapshot)
    if Trim(template) == "" then
        return nil
    end

    local variables = suggestion and suggestion.variables
    if type(variables) ~= "table" then
        variables = BuildTemplateVariablesForSnapshot(snapshot, lead.sender)
    end

    local rendered = ExpandReplyTemplate(template, variables)

    local sender = Trim(lead.sender)
    if sender == "" then
        sender = UNKNOWN
    end

    local channel = Trim(lead.channel)
    if channel == "" then
        channel = UNKNOWN
    end

    local message = TruncateText(lead.message or "", 100)
    local replyTransport = Trim(lead.replyTransport)
    if replyTransport == "" then
        replyTransport = "character"
    end

    local whisperCommand
    if replyTransport == "bnet" then
        whisperCommand = "Battle.net reply: " .. tostring(rendered or "")
    else
        whisperCommand = "/w " .. sender .. " " .. tostring(rendered or "")
    end

    local decision = BuildSmartCraftAutoReplyDecision(lead, snapshot)

    local preview = {
        generatedAt = time and time() or 0,
        leadIndex = tonumber(leadIndex),
        target = sender,
        channel = channel,
        source = templateSource,
        template = template,
        renderedText = rendered,
        whisperCommand = whisperCommand,
        variables = variables,
        snapshot = snapshot,
        message = message,
        smartLeadType = decision.leadType,
        smartRoleKey = smartRoleKey or decision.roleKey,
        smartRoleLabel = smartRoleLabel or decision.roleLabel,
        smartTemplateHeading = smartTemplateHeading or decision.heading,
        smartFallback = smartFallback or decision.fallback,
        smartDecision = decision,
        privateWhisperAutoReply = lead.privateWhisperAutoReply == true,
        replyTransport = replyTransport,
        conversationType = lead.conversationType,
        bnSenderID = lead.bnSenderID,
    }

    lead.craftWhisperPreview = preview
    lead.craftAutoReplyDecision = decision
    return preview, snapshot, variables
end

local function OpenBearMinimumChatDraft(preview)
    if type(preview) ~= "table" then
        return false
    end

    local target = Trim(preview.target)
    local text = tostring(preview.renderedText or "")
    if target == "" or Trim(text) == "" then
        return false
    end

    if BearMinimum_OrderScout_OpenCustomerHistoryWithDraft then
        return BearMinimum_OrderScout_OpenCustomerHistoryWithDraft(target, text) == true
    end

    if BearMinimum_OrderScout_OpenCustomerHistory then
        BearMinimum_OrderScout_OpenCustomerHistory(target)
        return true
    end

    return false
end

function COS_BuildWhisperPreviewForLead(lead, heading)
    return BuildWhisperPreviewForLead(lead, heading)
end

function COS_OpenWhisperDraftForLead(lead, heading)
    local preview = BuildWhisperPreviewForLead(lead, heading)
    if type(preview) ~= "table" or Trim(preview.whisperCommand) == "" then
        BearMinimum.Print("OrderScout whisper draft: no reply text available for this lead.")
        return nil
    end

    if OpenBearMinimumChatDraft(preview) then
        BearMinimum.Print("OrderScout whisper draft opened in BearMinimum Chat: no message sent.")
        BearMinimum.Print("OrderScout whisper draft target: " .. tostring(preview.target or UNKNOWN) .. ".")
        return preview
    end

    BearMinimum.Print("OrderScout whisper draft: unable to open BearMinimum Chat.")
    return nil
end

local AUTO_FOLLOW_UP_DELAY_SECONDS = 120
local AUTO_FOLLOW_UP_CHECK_INTERVAL_SECONDS = 5

local function CanSendWhisperPreview(preview, snapshot)
    if type(preview) ~= "table" then
        return false
    end

    local target = Trim(preview.target)
    if target == "" or target == UNKNOWN then
        return false
    end

    if Trim(preview.renderedText) == "" then
        return false
    end

    if FindUnresolvedSmartCraftTemplateToken(preview.renderedText) then
        return false
    end

    if type(snapshot) ~= "table" then
        return false
    end

    -- Safe built-in fallback for profession/keyword-only leads such as "LF LW".
    -- No item-specific current/alt logic is used here; the reply only asks for the item.
    if tonumber(snapshot.itemCandidateCount) == 0 then
        return true
    end

    if not snapshot.hasMatches then
        return false
    end

    if snapshot.craftable == false or snapshot.disabled == true or snapshot.maxRankCraftable ~= true then
        return false
    end

    return true
end

local function NormalizeOutgoingTextForCompare(text)
    return Trim(COS_StripOutgoingChatEscapes(text)):gsub("%s+", " ")
end

local function BuildHumanMultiToonCraftFoundMessages(preview, text)
    if type(preview) ~= "table" then
        return nil
    end

    if Trim(preview.smartRoleKey) ~= "craftFound" then
        return nil
    end

    local snapshot = preview.snapshot
    local groups = COS_GetMultiToonRouteGroups(snapshot)
    if not groups then
        return nil
    end

    -- Preserve customized Smart Craft bodies. This conversational split only
    -- replaces the built-in/default {craftreply} transport for multi-toon
    -- Crafter Found routing, where separate human-looking whispers are clearer.
    local template = Trim(preview.template)
    local expected = BuildReplyTextForSnapshot and BuildReplyTextForSnapshot(snapshot) or ""
    if template ~= "{craftreply}" and NormalizeOutgoingTextForCompare(text) ~= NormalizeOutgoingTextForCompare(expected) then
        return nil
    end

    local messages = { "I can craft those! Send to:" }
    for _, group in ipairs(groups) do
        COS_AppendHumanCraftRouteLines(messages, group.toon, group.items, COS_SAFE_OUTGOING_WHISPER_CHUNK_LENGTH)
    end
    table.insert(messages, "Let me know if you do.")

    if #messages <= 1 then
        return nil
    end

    return messages
end

local function BuildOutgoingWhisperMessagesForPreview(preview, text)
    local humanMessages = BuildHumanMultiToonCraftFoundMessages(preview, text)
    if humanMessages and #humanMessages > 1 then
        return humanMessages, "human-multi-toon"
    end

    local chunks = COS_SplitOutgoingWhisperText and COS_SplitOutgoingWhisperText(text) or { text }
    return chunks, "generic"
end

local function SendWhisperPreviewMessage(preview, lead, contextLabel)
    contextLabel = Trim(contextLabel)
    if contextLabel == "" then
        contextLabel = "OrderScout Smart Craft Reply Assist"
    end

    if type(preview) ~= "table" then
        BearMinimum.Print(contextLabel .. ": no reply preview available; no whisper sent.")
        return false
    end

    local text = tostring(preview.renderedText or "")
    if Trim(text) == "" then
        BearMinimum.Print(contextLabel .. ": rendered reply text is empty; no whisper sent.")
        return false
    end

    local unresolvedToken = FindUnresolvedSmartCraftTemplateToken(text)
    if unresolvedToken then
        BearMinimum.Print(contextLabel .. ": unresolved reply variable {" .. tostring(unresolvedToken) .. "}; no whisper sent.")
        return false
    end

    local chunks, splitMode = BuildOutgoingWhisperMessagesForPreview(preview, text)
    if #chunks == 0 then
        BearMinimum.Print(contextLabel .. ": rendered reply text is empty; no whisper sent.")
        return false
    end

    local transport = Trim(preview.replyTransport or (type(lead) == "table" and lead.replyTransport) or "character")
    if COS_BenchListPolicyCanAutoMessage then
        local targetName = Trim(preview.target or (type(lead) == "table" and lead.sender) or "")
        local policyChannelKey = transport == "bnet" and "BN_WHISPER" or "WHISPER"
        local allowed, reason = COS_BenchListPolicyCanAutoMessage(targetName, { lead = lead, preview = preview, source = "smart_reply", channelKey = policyChannelKey })
        if not allowed then
            BearMinimum.Print(contextLabel .. ": " .. (reason ~= "" and reason or "BenchList policy blocks automated messaging") .. "; no whisper sent.")
            return false
        end
    end
    local delaySeconds = COS_GetOutgoingWhisperChunkDelaySeconds and COS_GetOutgoingWhisperChunkDelaySeconds() or 1.15
    preview.renderedMessages = chunks

    local function SendBNetChunk(chunk)
        local bnetAccountID = tonumber(preview.bnSenderID or (type(lead) == "table" and lead.bnSenderID))
        if not bnetAccountID then
            BearMinimum.Print(contextLabel .. ": no Battle.net whisper target found; no whisper sent.")
            return false
        end

        if C_BattleNet and type(C_BattleNet.SendWhisper) == "function" then
            local ok, success = pcall(C_BattleNet.SendWhisper, bnetAccountID, chunk)
            if ok and success ~= false then
                return true
            end
        end

        if type(BNSendWhisper) == "function" then
            local ok, err = pcall(BNSendWhisper, bnetAccountID, chunk)
            if ok then
                return true
            end
            BearMinimum.Print(contextLabel .. ": Battle.net whisper failed - " .. tostring(err or "unknown error"))
            return false
        end

        BearMinimum.Print(contextLabel .. ": Battle.net whisper API is not available; no whisper sent.")
        return false
    end

    local function SendCharacterChunk(chunk)
        if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
            BearMinimum.Print(contextLabel .. ": whisper skipped while chat messaging is locked (PvP/instance).")
            return false
        end

        local ok, err = pcall(C_ChatInfo.SendChatMessage, chunk, "WHISPER", nil, Trim(preview.target))
        if not ok then
            BearMinimum.Print(contextLabel .. ": whisper failed - " .. tostring(err or "unknown error"))
            return false
        end
        return true
    end

    local sendChunk = transport == "bnet" and SendBNetChunk or SendCharacterChunk
    local firstSent = sendChunk(chunks[1])
    if not firstSent then
        return false
    end

    for index = 2, #chunks do
        local chunk = chunks[index]
        if C_Timer and C_Timer.After then
            C_Timer.After((index - 1) * delaySeconds, function()
                sendChunk(chunk)
            end)
        else
            sendChunk(chunk)
        end
    end

    if #chunks > 1 and splitMode ~= "human-multi-toon" then
        BearMinimum.Print(contextLabel .. ": long whisper split into " .. tostring(#chunks) .. " messages.")
    end

    return true
end

local SMART_AUTO_REPLY_COOLDOWN_SECONDS = 300
local SMART_AUTO_REPLY_COOLDOWN_RETENTION_SECONDS = 3600
local SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS = 2
local SMART_AUTO_REPLY_ITEM_FOLLOWUP_SECONDS = 600

local BuildSmartAutoReplyItemNameKey
local BuildSmartAutoReplyItemKey

local function RecordOutgoingWhisperPreview(preview)
    if type(preview) ~= "table" or not COS_RecordCustomerWhisper then
        return nil
    end

    local now = time and time() or 0
    local messages = type(preview.renderedMessages) == "table" and preview.renderedMessages or nil
    if not messages or #messages == 0 then
        messages = { tostring(preview.renderedText or "") }
    end

    local record
    for index, message in ipairs(messages) do
        record = COS_RecordCustomerWhisper(Trim(preview.target), tostring(message or ""), "out", now + ((index - 1) * 0.01), {
            conversationType = preview.conversationType,
            replyTransport = preview.replyTransport,
            bnSenderID = preview.bnSenderID,
            bnetDisplayName = preview.bnetDisplayName,
            bnetCharacterName = preview.bnetCharacterName,
            bnetRealmName = preview.bnetRealmName,
            bnetFullName = preview.bnetFullName,
            bnetGameAccountID = preview.bnetGameAccountID,
            bnetClass = preview.bnetClass or preview.bnetClassToken,
        })
    end

    if type(record) == "table" and preview.privateWhisperAutoReply == true then
        if preview.smartRoleKey == "noItem" then
            record.pendingCraftItemRequest = true
            record.pendingCraftItemRequestTime = now
            record.pendingCraftItemRequestMessage = tostring(preview.message or "")
        else
            record.pendingCraftItemRequest = nil
            record.pendingCraftItemRequestTime = nil
            record.pendingCraftItemRequestMessage = nil
            record.smartCraftItemFollowupAllowedUntil = now + SMART_AUTO_REPLY_ITEM_FOLLOWUP_SECONDS
            record.smartCraftItemFollowupLastItemKey = BuildSmartAutoReplyItemKey(preview)
            record.smartCraftItemFollowupLastItemNameKey = BuildSmartAutoReplyItemNameKey(preview)
            record.smartCraftItemFollowupLastMessage = tostring(preview.message or "")
        end
    end

    return record
end

local function MarkLeadAutoReplySent(lead, preview)
    if type(lead) ~= "table" or type(preview) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.craftAutoReplySentAt = now
    lead.craftAutoReplyTarget = Trim(preview.target)
    lead.craftAutoReplyText = tostring(preview.renderedText or "")
    lead.craftAutoReplyTemplateSource = tostring(preview.source or "")
    lead.craftAutoReplyLeadType = tostring(preview.smartLeadType or "")
    lead.craftAutoReplyRoleKey = tostring(preview.smartRoleKey or "")
    lead.craftAutoReplyRoleLabel = tostring(preview.smartRoleLabel or "")
    lead.craftAutoReplyTemplateHeading = tostring(preview.smartTemplateHeading or "")
    if lead.suppressAutoFollowUp == true or lead.privateWhisperAutoReply == true then
        lead.autoFollowUpDueAt = nil
        lead.autoFollowUpPending = false
        lead.autoFollowUpDelaySeconds = nil
    else
        lead.autoFollowUpDueAt = now + AUTO_FOLLOW_UP_DELAY_SECONDS
        lead.autoFollowUpPending = true
    end
    lead.lastActivityTime = now
    lead.lastCommunicationTime = now
    lead.lastCommunicationDirection = "out"
    lead.lastCommunicationMessage = tostring(preview.renderedText or "")

    if lead.id and COS_MarkMatchedMessageResponded then
        COS_MarkMatchedMessageResponded(lead.id)
    else
        lead.responded = true
        lead.respondedTime = now
        if COS_RecordCustomerContact then
            COS_RecordCustomerContact(lead)
        end
    end

    if lead.suppressAutoFollowUp ~= true and lead.privateWhisperAutoReply ~= true and COS_ScheduleLeadAutoFollowUpCheck then
        COS_ScheduleLeadAutoFollowUpCheck(lead)
    end
end


local function GetSmartAutoReplyCooldownStore()
    local settings = GetScannerBriskReplySettings()
    if type(settings) ~= "table" then
        return nil
    end

    if type(settings.smartAutoReplyCooldowns) ~= "table" then
        settings.smartAutoReplyCooldowns = {}
    end

    return settings.smartAutoReplyCooldowns, settings
end

local function GetPreviewPrimaryItemLabel(preview)
    if type(preview) ~= "table" or type(preview.variables) ~= "table" then
        return ""
    end

    local variables = preview.variables
    local itemLabel = Trim(variables.items)
    if itemLabel == "" then
        itemLabel = Trim(variables.item)
    end

    return itemLabel
end

BuildSmartAutoReplyItemNameKey = function(preview)
    if type(preview) ~= "table" then
        return ""
    end

    local snapshot = type(preview.snapshot) == "table" and preview.snapshot or nil
    local itemLabel = GetPreviewPrimaryItemLabel(preview)
    if itemLabel == "" and snapshot then
        itemLabel = Trim(snapshot.itemName)
    end
    if itemLabel == "" and snapshot then
        itemLabel = Trim(snapshot.query)
    end

    local nameKey = COS_NormalizeKey(COS_StripOutgoingChatEscapes(itemLabel))
    if nameKey ~= "" then
        return "name:" .. nameKey
    end

    return ""
end

BuildSmartAutoReplyItemKey = function(preview)
    if type(preview) ~= "table" then
        return ""
    end

    local snapshot = type(preview.snapshot) == "table" and preview.snapshot or nil
    if snapshot and tonumber(snapshot.itemID) then
        return "item:" .. tostring(tonumber(snapshot.itemID))
    end

    local nameKey = BuildSmartAutoReplyItemNameKey(preview)
    if nameKey ~= "" then
        return nameKey
    end

    if snapshot and tonumber(snapshot.itemCandidateCount) == 0 then
        local messageKey = COS_NormalizeKey(COS_StripOutgoingChatEscapes(preview.message))
        if messageKey ~= "" then
            return "noitem:" .. messageKey
        end
    end

    local messageKey = COS_NormalizeKey(COS_StripOutgoingChatEscapes(preview.message))
    if messageKey ~= "" then
        return "message:" .. messageKey
    end

    return ""
end

local function BuildSmartAutoReplyCooldownKey(preview)
    if type(preview) ~= "table" then
        return ""
    end

    local targetKey = COS_NormalizeKey(preview.target)
    if targetKey == "" then
        targetKey = "unknown"
    end

    local itemKey = BuildSmartAutoReplyItemKey(preview)
    if itemKey == "" then
        itemKey = "unknown-item"
    end

    local textKey = COS_NormalizeKey(preview.renderedText)
    if textKey == "" then
        textKey = "empty"
    end

    return targetKey .. "|" .. itemKey .. "|" .. textKey
end

local function CleanupSmartAutoReplyCooldowns(store, now)
    if type(store) ~= "table" then
        return
    end

    now = tonumber(now) or (time and time() or 0)

    for key, entry in pairs(store) do
        local sentAt = type(entry) == "table" and tonumber(entry.sentAt) or nil
        if not sentAt or sentAt <= 0 or (now - sentAt) > SMART_AUTO_REPLY_COOLDOWN_RETENTION_SECONDS then
            store[key] = nil
        end
    end
end

local function IsSmartAutoReplyCooldownBlocked(preview)
    local store = GetSmartAutoReplyCooldownStore()
    if type(store) ~= "table" then
        return false
    end

    local now = time and time() or 0
    CleanupSmartAutoReplyCooldowns(store, now)

    local key = BuildSmartAutoReplyCooldownKey(preview)
    if key == "" then
        return false
    end

    local entry = store[key]
    local sentAt = type(entry) == "table" and tonumber(entry.sentAt) or nil
    if sentAt and sentAt > 0 and (now - sentAt) <= SMART_AUTO_REPLY_COOLDOWN_SECONDS then
        local remaining = math.max(0, SMART_AUTO_REPLY_COOLDOWN_SECONDS - (now - sentAt))
        return true, remaining, entry
    end

    return false
end

local function RecordSmartAutoReplyCooldown(preview)
    local store = GetSmartAutoReplyCooldownStore()
    if type(store) ~= "table" then
        return
    end

    local key = BuildSmartAutoReplyCooldownKey(preview)
    if key == "" then
        return
    end

    local now = time and time() or 0
    CleanupSmartAutoReplyCooldowns(store, now)

    store[key] = {
        sentAt = now,
        target = Trim(preview.target),
        item = GetPreviewPrimaryItemLabel(preview),
        source = tostring(preview.source or ""),
        text = tostring(preview.renderedText or ""),
    }
end

function COS_PrintSmartCraftAutoReplyGuard()
    local store = GetSmartAutoReplyCooldownStore()
    local now = time and time() or 0
    local count = 0

    if type(store) == "table" then
        CleanupSmartAutoReplyCooldowns(store, now)
        for _, entry in pairs(store) do
            if type(entry) == "table" then
                count = count + 1
            end
        end
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist send guard: " .. tostring(count) .. " recent send(s), " .. tostring(SMART_AUTO_REPLY_COOLDOWN_SECONDS) .. " second duplicate cooldown.")
end

function COS_ClearSmartCraftAutoReplyGuard()
    local store, settings = GetSmartAutoReplyCooldownStore()
    if type(store) == "table" then
        wipe(store)
    end
    if type(settings) == "table" then
        settings.smartAutoReplyLastSendAt = nil
        settings.smartAutoReplyLastSendTarget = nil
        settings.smartAutoReplyLastSendItem = nil
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist send guard cleared.")
end

local function IsSmartAutoReplyGlobalThrottleBlocked()
    local _, settings = GetSmartAutoReplyCooldownStore()
    if type(settings) ~= "table" then
        return false
    end

    local lastSentAt = tonumber(settings.smartAutoReplyLastSendAt) or 0
    if lastSentAt <= 0 then
        return false
    end

    local now = time and time() or 0
    if (now - lastSentAt) < SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS then
        local remaining = math.max(0, SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS - (now - lastSentAt))
        return true, remaining
    end

    return false
end

local function RecordSmartAutoReplyGlobalThrottle(preview)
    local _, settings = GetSmartAutoReplyCooldownStore()
    if type(settings) ~= "table" then
        return
    end

    settings.smartAutoReplyLastSendAt = time and time() or 0
    settings.smartAutoReplyLastSendTarget = type(preview) == "table" and Trim(preview.target) or ""
    settings.smartAutoReplyLastSendItem = GetPreviewPrimaryItemLabel(preview)
    settings.updatedAt = settings.smartAutoReplyLastSendAt
end

function COS_PrintSmartCraftAutoReplyThrottle()
    local _, settings = GetSmartAutoReplyCooldownStore()
    local now = time and time() or 0
    local lastSentAt = type(settings) == "table" and tonumber(settings.smartAutoReplyLastSendAt) or nil

    if lastSentAt and lastSentAt > 0 then
        local elapsed = math.max(0, now - lastSentAt)
        local remaining = math.max(0, SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS - elapsed)
        BearMinimum.Print("OrderScout Smart Craft Reply Assist throttle: " .. tostring(SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS) .. " second global click-to-send throttle, " .. tostring(math.ceil(remaining)) .. " second(s) remaining.")
        return
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist throttle: " .. tostring(SMART_AUTO_REPLY_GLOBAL_THROTTLE_SECONDS) .. " second global click-to-send throttle, currently clear.")
end

function COS_ClearSmartCraftAutoReplyThrottle()
    local _, settings = GetSmartAutoReplyCooldownStore()
    if type(settings) == "table" then
        settings.smartAutoReplyLastSendAt = nil
        settings.smartAutoReplyLastSendTarget = nil
        settings.smartAutoReplyLastSendItem = nil
        settings.updatedAt = time and time() or 0
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist throttle cleared.")
end


local function FindRecentLeadByID(leadID)
    if not leadID then
        return nil
    end

    local db = nil
    if COS_ProfileDB then
        db = COS_ProfileDB()
    end
    if type(db) ~= "table" or type(db.matchedMessages) ~= "table" then
        return nil
    end

    for _, lead in ipairs(db.matchedMessages) do
        if lead and lead.id == leadID then
            return lead
        end
    end

    return nil
end

local function ResolveLeadReference(leadOrID)
    if type(leadOrID) == "table" then
        return leadOrID
    end

    return FindRecentLeadByID(leadOrID)
end

local function LeadHasCustomerReplyAfterAutoReply(lead)
    if type(lead) ~= "table" then
        return false
    end

    local autoReplySentAt = tonumber(lead.craftAutoReplySentAt) or 0
    if autoReplySentAt <= 0 then
        return false
    end

    local lastCustomerReplyTime = tonumber(lead.lastCustomerReplyTime) or 0
    if lastCustomerReplyTime > autoReplySentAt then
        return true
    end

    local lastCommunicationTime = tonumber(lead.lastCommunicationTime) or 0
    if lead.lastCommunicationDirection == "in" and lastCommunicationTime > autoReplySentAt then
        return true
    end

    -- Older saved rows may only have the boolean marker. Treat it as a real
    -- customer response unless the timestamp clearly predates the reply assist.
    if lead.customerRepliedAfterLead and (lastCustomerReplyTime <= 0 or lastCustomerReplyTime > autoReplySentAt) then
        return true
    end

    return false
end

local function CanSendAutomatedFollowUp(lead)
    if type(lead) ~= "table" then
        return false
    end

    if lead.suppressAutoFollowUp == true or lead.privateWhisperAutoReply == true then
        return false
    end

    if COS_BenchListPolicyCanAutoMessage then
        local policyChannelKey = Trim(lead.replyTransport or "") == "bnet" and "BN_WHISPER" or "WHISPER"
        local allowed = COS_BenchListPolicyCanAutoMessage(lead.sender, { lead = lead, source = "auto_follow_up", channelKey = policyChannelKey })
        if not allowed then
            return false
        end
    end

    if tonumber(lead.followUpSentAt) and tonumber(lead.followUpSentAt) > 0 then
        return false
    end

    if tonumber(lead.thankYouSentAt) and tonumber(lead.thankYouSentAt) > 0 then
        return false
    end

    local autoReplySentAt = tonumber(lead.craftAutoReplySentAt) or 0
    if autoReplySentAt <= 0 then
        return false
    end

    if LeadHasCustomerReplyAfterAutoReply(lead) then
        return false
    end

    return true
end

local autoFollowUpSchedulerStarted = false
local autoFollowUpSchedulerFrame = nil
local autoFollowUpSchedulerProcessing = false
local autoFollowUpSchedulerNextDueAt = nil
local autoFollowUpSchedulerToken = 0

local function GetRecentLeadListForAutoFollowUp()
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    if type(profile) ~= "table" or type(profile.matchedMessages) ~= "table" then
        return nil
    end

    return profile.matchedMessages
end

local function ProcessLeadAutoFollowUpDue(lead, scheduledDueAt)
    if type(lead) ~= "table" then
        return false
    end

    local dueAt = tonumber(lead.autoFollowUpDueAt) or 0
    if scheduledDueAt and dueAt ~= scheduledDueAt then
        return false
    end

    if lead.autoFollowUpPending ~= true or dueAt <= 0 then
        return false
    end

    local now = time and time() or 0
    if dueAt > now then
        return false
    end

    -- Preserve .71 duplicate/terminal behavior: once a scheduled check reaches
    -- its due time, the pending marker is consumed before the final guard check.
    lead.autoFollowUpPending = false

    if not CanSendAutomatedFollowUp(lead) then
        return false
    end

    if COS_SendLeadFollowUp then
        local preview = COS_SendLeadFollowUp(lead, { automated = true })
        if type(preview) == "table" then
            lead.autoFollowUpSentAt = time and time() or 0
            return true
        end
    end

    return false
end

local function ProcessLeadAutoFollowUpDueByID(leadID, scheduledDueAt)
    local currentLead = ResolveLeadReference(leadID)
    return ProcessLeadAutoFollowUpDue(currentLead, scheduledDueAt)
end

local function ProcessDueLeadAutoFollowUps()
    if autoFollowUpSchedulerProcessing then
        return 0
    end

    local leads = GetRecentLeadListForAutoFollowUp()
    if type(leads) ~= "table" then
        return 0
    end

    autoFollowUpSchedulerProcessing = true

    local processed = 0
    local now = time and time() or 0
    for _, lead in ipairs(leads) do
        if type(lead) == "table" and lead.autoFollowUpPending == true then
            local dueAt = tonumber(lead.autoFollowUpDueAt) or 0
            if dueAt > 0 and dueAt <= now then
                if ProcessLeadAutoFollowUpDue(lead) then
                    processed = processed + 1
                end
            end
        end
    end

    autoFollowUpSchedulerProcessing = false
    return processed
end

local function GetNextLeadAutoFollowUpDueAt()
    local leads = GetRecentLeadListForAutoFollowUp()
    if type(leads) ~= "table" then
        return nil
    end

    local nextDueAt = nil
    local now = time and time() or 0
    for _, lead in ipairs(leads) do
        if type(lead) == "table" and lead.autoFollowUpPending == true then
            local dueAt = tonumber(lead.autoFollowUpDueAt) or 0
            if dueAt > now and (not nextDueAt or dueAt < nextDueAt) then
                nextDueAt = dueAt
            end
        end
    end

    return nextDueAt
end

local function ScheduleNextLeadAutoFollowUpPass()
    if not C_Timer or type(C_Timer.After) ~= "function" then
        return false
    end

    local nextDueAt = GetNextLeadAutoFollowUpDueAt()
    if not nextDueAt then
        autoFollowUpSchedulerNextDueAt = nil
        autoFollowUpSchedulerToken = autoFollowUpSchedulerToken + 1
        return false
    end

    if autoFollowUpSchedulerNextDueAt and autoFollowUpSchedulerNextDueAt <= nextDueAt then
        return true
    end

    autoFollowUpSchedulerNextDueAt = nextDueAt
    autoFollowUpSchedulerToken = autoFollowUpSchedulerToken + 1
    local token = autoFollowUpSchedulerToken
    local now = time and time() or 0
    local delay = math.max(1, nextDueAt - now)

    C_Timer.After(delay, function()
        if token ~= autoFollowUpSchedulerToken then
            return
        end
        autoFollowUpSchedulerNextDueAt = nil
        ProcessDueLeadAutoFollowUps()
        ScheduleNextLeadAutoFollowUpPass()
    end)

    return true
end

local function RunAutoFollowUpSchedulerPass()
    ProcessDueLeadAutoFollowUps()
    ScheduleNextLeadAutoFollowUpPass()
end

local function EnsureLeadAutoFollowUpScheduler()
    if autoFollowUpSchedulerStarted then
        return
    end

    autoFollowUpSchedulerStarted = true

    if CreateFrame then
        autoFollowUpSchedulerFrame = CreateFrame("Frame")
        autoFollowUpSchedulerFrame.elapsed = 0
        autoFollowUpSchedulerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        autoFollowUpSchedulerFrame:RegisterEvent("PLAYER_LOGIN")
        autoFollowUpSchedulerFrame:RegisterEvent("CHAT_MSG_WHISPER")
        autoFollowUpSchedulerFrame:RegisterEvent("CHAT_MSG_BN_WHISPER")
        autoFollowUpSchedulerFrame:RegisterEvent("CHAT_MSG_SYSTEM")
        autoFollowUpSchedulerFrame:SetScript("OnEvent", RunAutoFollowUpSchedulerPass)
        if not C_Timer or type(C_Timer.After) ~= "function" then
            autoFollowUpSchedulerFrame:SetScript("OnUpdate", function(self, elapsed)
                self.elapsed = (self.elapsed or 0) + (tonumber(elapsed) or 0)
                if self.elapsed >= AUTO_FOLLOW_UP_CHECK_INTERVAL_SECONDS then
                    self.elapsed = 0
                    RunAutoFollowUpSchedulerPass()
                end
            end)
        end
    end

    C_Timer.After(0, RunAutoFollowUpSchedulerPass)
end

local function ScheduleLeadAutoFollowUpTimer(leadID, scheduledDueAt)
    if not leadID or not C_Timer or type(C_Timer.After) ~= "function" then
        return false
    end

    local now = time and time() or 0
    local delay = math.max(1, (tonumber(scheduledDueAt) or now) - now)
    C_Timer.After(delay, function()
        ProcessLeadAutoFollowUpDueByID(leadID, scheduledDueAt)
        ScheduleNextLeadAutoFollowUpPass()
    end)

    return true
end

function COS_ScheduleLeadAutoFollowUpCheck(lead)
    if type(lead) ~= "table" or not lead.id then
        return false
    end

    if lead.suppressAutoFollowUp == true or lead.privateWhisperAutoReply == true then
        lead.autoFollowUpPending = false
        lead.autoFollowUpDueAt = nil
        lead.autoFollowUpDelaySeconds = nil
        return false
    end

    local now = time and time() or 0
    local dueAt = tonumber(lead.autoFollowUpDueAt) or 0
    if dueAt <= now then
        dueAt = now + AUTO_FOLLOW_UP_DELAY_SECONDS
        lead.autoFollowUpDueAt = dueAt
    end

    lead.autoFollowUpPending = true
    lead.autoFollowUpDelaySeconds = AUTO_FOLLOW_UP_DELAY_SECONDS

    EnsureLeadAutoFollowUpScheduler()
    ScheduleLeadAutoFollowUpTimer(lead.id, dueAt)
    ScheduleNextLeadAutoFollowUpPass()

    return true
end

local function MarkLeadFollowUpSent(lead, preview)
    if type(lead) ~= "table" or type(preview) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.followUpSentAt = now
    lead.autoFollowUpPending = false
    lead.followUpText = tostring(preview.renderedText or "")
    lead.followUpTemplateSource = tostring(preview.source or "")
    lead.lastActivityTime = now
    lead.lastCommunicationTime = now
    lead.lastCommunicationDirection = "out"
    lead.lastCommunicationMessage = tostring(preview.renderedText or "")

    if not lead.responded then
        lead.responded = true
        lead.respondedTime = now
        if COS_RecordCustomerLead then
            COS_RecordCustomerLead(lead)
        end
    elseif not lead.respondedTime or tonumber(lead.respondedTime) <= 0 then
        lead.respondedTime = now
    end
end

function COS_SendLeadFollowUp(leadOrID, options)
    options = type(options) == "table" and options or {}

    local lead = ResolveLeadReference(leadOrID)
    if type(lead) ~= "table" then
        if not options.silent then
            BearMinimum.Print("OrderScout Follow-Up: no stored lead available.")
        end
        return nil
    end

    if tonumber(lead.followUpSentAt) and tonumber(lead.followUpSentAt) > 0 then
        if not options.silent then
            BearMinimum.Print("OrderScout Follow-Up: already sent for this lead; no duplicate whisper sent.")
        end
        return true
    end

    if options.automated and not CanSendAutomatedFollowUp(lead) then
        return nil
    end

    if COS_IsSmartCraftAutoReplyEnabled and not COS_IsSmartCraftAutoReplyEnabled() then
        if not options.silent then
            BearMinimum.Print("OrderScout Follow-Up: click-to-send is disabled; no whisper sent.")
        end
        return nil
    end

    local heading = GetSmartCraftReplyHeading("followUp")
    if Trim(heading) == "" then
        if not options.silent then
            BearMinimum.Print("OrderScout Follow-Up: no BriskReply template assigned to Follow-Up.")
        end
        return nil
    end

    local preview = BuildWhisperPreviewForLead(lead, heading)
    if type(preview) ~= "table" or Trim(preview.renderedText) == "" or Trim(preview.target) == "" then
        BearMinimum.Print("OrderScout Follow-Up: no reply text available for this lead.")
        return nil
    end

    local throttleBlocked, throttleRemaining = IsSmartAutoReplyGlobalThrottleBlocked()
    if throttleBlocked then
        return nil
    end

    local duplicateBlocked, remaining = IsSmartAutoReplyCooldownBlocked(preview)
    if duplicateBlocked then
        BearMinimum.Print("OrderScout Follow-Up: duplicate send guard active; no whisper sent for " .. tostring(math.ceil(remaining or 0)) .. " more second(s).")
        return nil
    end

    if not SendWhisperPreviewMessage(preview, lead, "OrderScout Follow-Up") then
        return nil
    end

    MarkLeadFollowUpSent(lead, preview)
    RecordSmartAutoReplyCooldown(preview)
    RecordSmartAutoReplyGlobalThrottle(preview)

    RecordOutgoingWhisperPreview(preview)

    RefreshSmartCraftLeadViewsForPreview(preview)

    return preview
end


local function GetThankYouRoleKeyForLead(lead)
    if COS_IsLeadCustomerFriend(lead) and GetSmartCraftReplyHeading("thankYouFriend") ~= "" then
        return "thankYouFriend"
    end

    return "thankYou"
end

local function MarkLeadThankYouSent(lead, preview)
    if type(lead) ~= "table" or type(preview) ~= "table" then
        return
    end

    local now = time and time() or 0
    lead.thankYouSentAt = now
    lead.thankYouText = tostring(preview.renderedText or "")
    lead.thankYouTemplateSource = tostring(preview.source or "")
    lead.lastActivityTime = now
    lead.lastCommunicationTime = now
    lead.lastCommunicationDirection = "out"
    lead.lastCommunicationMessage = tostring(preview.renderedText or "")
end

local function SendLeadThankYouCore(leadOrID, options)
    options = type(options) == "table" and options or {}

    local lead = ResolveLeadReference(leadOrID)
    if type(lead) ~= "table" then
        if not options.silentNoLead then
            BearMinimum.Print("OrderScout Thank You: no stored lead available.")
        end
        return nil
    end

    if not options.allowNoCustomerReceived and not (COS_HasCustomerReceivedMessage and COS_HasCustomerReceivedMessage(lead)) then
        BearMinimum.Print("OrderScout Thank You: customer has not sent a message yet; no whisper sent.")
        return nil
    end

    if COS_IsSmartCraftAutoReplyEnabled and not COS_IsSmartCraftAutoReplyEnabled() then
        BearMinimum.Print("OrderScout Thank You: click-to-send is disabled; no whisper sent.")
        return nil
    end

    local thankYouRoleKey = GetThankYouRoleKeyForLead(lead)
    local heading = GetSmartCraftReplyHeading(thankYouRoleKey)
    if Trim(heading) == "" and thankYouRoleKey ~= "thankYou" then
        heading = GetSmartCraftReplyHeading("thankYou")
        thankYouRoleKey = "thankYou"
    end
    if Trim(heading) == "" then
        BearMinimum.Print("OrderScout Thank You: no BriskReply template assigned to Thank You.")
        return nil
    end

    local preview = BuildWhisperPreviewForLead(lead, heading)
    if type(preview) ~= "table" or Trim(preview.renderedText) == "" or Trim(preview.target) == "" then
        BearMinimum.Print("OrderScout Thank You: no reply text available for this lead.")
        return nil
    end

    local throttleBlocked, throttleRemaining = IsSmartAutoReplyGlobalThrottleBlocked()
    if throttleBlocked then
        return nil
    end

    local duplicateBlocked, remaining = IsSmartAutoReplyCooldownBlocked(preview)
    if duplicateBlocked then
        BearMinimum.Print("OrderScout Thank You: duplicate send guard active; no whisper sent for " .. tostring(math.ceil(remaining or 0)) .. " more second(s).")
        return nil
    end

    if not SendWhisperPreviewMessage(preview, lead, "OrderScout Thank You") then
        return nil
    end

    MarkLeadThankYouSent(lead, preview)
    RecordSmartAutoReplyCooldown(preview)
    RecordSmartAutoReplyGlobalThrottle(preview)

    RecordOutgoingWhisperPreview(preview)

    if options.removeLeadOnSuccess and COS_RemoveMatchedMessage then
        COS_RemoveMatchedMessage(lead)
    end

    RefreshSmartCraftLeadViewsForPreview(preview)

    return preview
end

function COS_SendLeadThankYou(leadOrID)
    return SendLeadThankYouCore(leadOrID)
end

-- Lightweight exports for split OrderScout workflow modules. Keep these wrappers thin
-- so CraftResolver.lua can shed large feature sections without changing behavior.
function COS_OrderScout_EnsureLeadCraftabilitySnapshot(lead)
    return EnsureLeadCraftabilitySnapshot(lead)
end

function COS_OrderScout_BuildTemplateVariablesForSnapshot(snapshot, customerName)
    return BuildTemplateVariablesForSnapshot(snapshot, customerName)
end

function COS_OrderScout_BuildWhisperPreviewForLead(lead, heading, leadIndex)
    return BuildWhisperPreviewForLead(lead, heading, leadIndex)
end

function COS_OrderScout_CanSendWhisperPreview(preview, snapshot)
    return CanSendWhisperPreview(preview, snapshot)
end

function COS_OrderScout_SendWhisperPreviewMessage(preview, lead, contextLabel)
    return SendWhisperPreviewMessage(preview, lead, contextLabel)
end

function COS_OrderScout_IsSmartAutoReplyCooldownBlocked(preview)
    return IsSmartAutoReplyCooldownBlocked(preview)
end

function COS_OrderScout_IsSmartAutoReplyGlobalThrottleBlocked()
    return IsSmartAutoReplyGlobalThrottleBlocked()
end

function COS_OrderScout_RecordSmartAutoReplyCooldown(preview)
    return RecordSmartAutoReplyCooldown(preview)
end

function COS_OrderScout_RecordSmartAutoReplyGlobalThrottle(preview)
    return RecordSmartAutoReplyGlobalThrottle(preview)
end

function COS_OrderScout_RecordOutgoingWhisperPreview(preview)
    return RecordOutgoingWhisperPreview(preview)
end

function COS_OrderScout_RefreshSmartCraftLeadViewsForPreview(preview)
    return RefreshSmartCraftLeadViewsForPreview(preview)
end

function COS_OrderScout_ResolveLeadReference(leadOrID)
    return ResolveLeadReference(leadOrID)
end

function COS_OrderScout_FindRecentLeadByID(leadID)
    return FindRecentLeadByID(leadID)
end

function COS_OrderScout_GetSmartCraftReplyHeading(roleKey)
    return GetSmartCraftReplyHeading(roleKey)
end


function COS_TestCraftNeededBanner(kind, detail)
    if not BearMinimum or type(BearMinimum.Print) ~= "function" then
        return false
    end
    if not COS_ShowCraftNeededAlert then
        BearMinimum.Print("CraftDB testbanner: craft-needed banner system is not available.")
        return false
    end

    kind = Trim(kind):lower()
    detail = Trim(detail)
    if kind == "" then
        kind = "current"
    end

    local pseudoLead = {
        sender = "BearMinimum-Test",
        message = "BearMinimum Test Craft",
        time = time and time() or 0,
        channel = "BearMinimum Test",
        keyword = "test banner",
    }

    local alertType = "currentReady"
    local options = {
        readyText = "test",
        item = "BearMinimum Test Craft",
        profession = "Crafting",
    }

    if kind == "swap" or kind == "alt" or kind == "swaptoalt" then
        alertType = "swapToAlt"
        options.toon = detail ~= "" and detail or "Testalt"
    elseif kind == "order" or kind == "currentorder" then
        alertType = "currentOrder"
        options.forceCurrent = true
        options.item = "Personal Crafting Order"
        pseudoLead.message = "Personal Crafting Order"
    elseif kind == "current" or kind == "ready" or kind == "currentready" then
        alertType = "currentReady"
        options.forceCurrent = true
    else
        BearMinimum.Print("CraftDB testbanner: unknown banner type " .. tostring(kind) .. ". Use current, swap, or order. No banner shown.")
        return false
    end

    local shown = COS_ShowCraftNeededAlert(pseudoLead, alertType, options) and true or false
    BearMinimum.Print("CraftDB testbanner " .. tostring(kind) .. ": " .. (shown and "shown" or "not shown") .. ".")
    return shown
end

function COS_SendCompletedCraftThankYouForExactLead(customerName, craftData)
    customerName = Trim(customerName)
    if customerName == "" or not COS_FindRecentLeadByExactSender then
        return nil
    end

    local lead = COS_FindRecentLeadByExactSender(customerName)
    if type(lead) ~= "table" then
        return nil
    end

    local preview = SendLeadThankYouCore(lead, {
        allowNoCustomerReceived = true,
        removeLeadOnSuccess = true,
        silentNoLead = true,
    })

    return preview
end

function COS_SendSmartCraftAutoReplyForLead(lead, heading)
    if type(lead) ~= "table" then
        return nil
    end

    if COS_IsSmartCraftAutoReplyEnabled and not COS_IsSmartCraftAutoReplyEnabled() then
        return nil
    end

    if lead.responded then
        return true
    end

    if tonumber(lead.craftAutoReplySentAt) and tonumber(lead.craftAutoReplySentAt) > 0 then
        return true
    end

    local preview, snapshot = BuildWhisperPreviewForLead(lead, heading)
    if not CanSendWhisperPreview(preview, snapshot) then
        return nil
    end

    local throttleBlocked, throttleRemaining = IsSmartAutoReplyGlobalThrottleBlocked()
    if throttleBlocked then
        return nil
    end

    local duplicateBlocked, remaining = IsSmartAutoReplyCooldownBlocked(preview)
    if duplicateBlocked then
        return nil
    end

    if not SendWhisperPreviewMessage(preview, lead, "OrderScout Smart Craft Reply Assist") then
        return nil
    end

    MarkLeadAutoReplySent(lead, preview)
    RecordSmartAutoReplyCooldown(preview)
    RecordSmartAutoReplyGlobalThrottle(preview)

    RecordOutgoingWhisperPreview(preview)

    RefreshSmartCraftLeadViewsForPreview(preview)

    return preview
end

function COS_PrintSmartCraftAutoReplyDecisionForRecentLead(leadIndex)
    local lead = GetRecentLeadByIndex(leadIndex, "OrderScout Smart Craft Reply Assist decision")
    if type(lead) ~= "table" then
        return nil
    end

    local snapshot = EnsureLeadCraftabilitySnapshot(lead)
    local decision = BuildSmartCraftAutoReplyDecision(lead, snapshot)

    local sender = Trim(lead.sender)
    if sender == "" then
        sender = UNKNOWN
    end

    local message = TruncateText(lead.message or "", 100)
    BearMinimum.Print("OrderScout Smart Craft Reply Assist source: lead " .. tostring(leadIndex) .. " / " .. sender .. " / " .. tostring(lead.channel or UNKNOWN) .. " / " .. message)
    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(snapshot))
    BearMinimum.Print(FormatSmartCraftAutoReplyDecision(decision))

    return decision, lead
end

function COS_PrintWhisperPreviewForRecentLead(leadIndex, heading)
    local lead = GetRecentLeadByIndex(leadIndex, "OrderScout whisper preview")
    if type(lead) ~= "table" then
        return nil
    end

    local preview, snapshot, variables = BuildWhisperPreviewForLead(lead, heading, leadIndex)
    if type(preview) ~= "table" then
        BearMinimum.Print("OrderScout whisper preview: no BriskReply template or suggested reply is available for lead " .. tostring(leadIndex) .. ".")
        return nil
    end

    BearMinimum.Print("OrderScout whisper preview: no message sent.")
    BearMinimum.Print("OrderScout whisper source: lead " .. tostring(leadIndex) .. " / " .. tostring(preview.target or UNKNOWN) .. " / " .. tostring(preview.channel or UNKNOWN) .. " / " .. tostring(preview.message or ""))
    BearMinimum.Print("OrderScout whisper template: " .. tostring(preview.source or UNKNOWN) .. ".")
    BearMinimum.Print(FormatSmartCraftAutoReplyDecision(preview.smartDecision))
    BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(snapshot))
    BearMinimum.Print(FormatTemplateVariables(variables))
    BearMinimum.Print("OrderScout whisper text preview: " .. tostring(preview.renderedText or ""))
    BearMinimum.Print("OrderScout whisper command preview: " .. tostring(preview.whisperCommand or ""))

    return preview, lead
end

function COS_FormatCraftabilityLeadSnapshot(snapshot)
    if type(snapshot) ~= "table" then
        return "OrderScout lead craftability: not analyzed."
    end

    if tonumber(snapshot.itemCandidateCount) == 0 then
        return "OrderScout lead craftability: no item candidate detected."
    end

    if not snapshot.hasMatches then
        local query = Trim(snapshot.query)
        if query == "" then
            query = "detected item candidate"
        end

        return "OrderScout lead craftability: no stored crafter found for " .. query .. "."
    end

    local ownerLabel = snapshot.bestMatchType == "current_character" and "current character" or "alt"
    local factionLabel = Trim(snapshot.factionName or snapshot.faction)
    if factionLabel ~= "" then
        ownerLabel = ownerLabel .. ", " .. factionLabel
    end

    local itemLabel = COS_GetSnapshotItemDisplayLabel(snapshot)
    if itemLabel == "" then
        itemLabel = UNKNOWN
    end

    local match = {
        learnedKnown = snapshot.learnedKnown == true,
        learned = snapshot.learned ~= false,
        craftable = snapshot.craftable ~= false,
        disabled = snapshot.disabled == true,
        supportsQualities = snapshot.supportsQualities,
        maxQuality = snapshot.maxQuality,
    }

    local matchSourceLabel = snapshot.matchedByRecipeName and " / recipe-name fallback" or ""

    return "OrderScout lead craftability: " .. tostring(itemLabel) .. " - " .. tostring(snapshot.characterKey or UNKNOWN) .. " (" .. ownerLabel .. ") / " .. tostring(snapshot.professionName or UNKNOWN) .. " / recipe " .. tostring(snapshot.recipeID or UNKNOWN) .. " / " .. FormatCraftableState(match) .. " / " .. FormatKnownState(match) .. matchSourceLabel .. "."
end

function COS_PrintRecentLeadCraftability(limit)
    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = profile and profile.matchedMessages or nil

    if type(leads) ~= "table" then
        BearMinimum.Print("OrderScout lead craftability: no active lead data found.")
        return
    end

    limit = tonumber(limit) or 5
    if limit < 1 then
        limit = 5
    end
    if limit > 20 then
        limit = 20
    end

    BearMinimum.Print("OrderScout lead craftability snapshots: " .. tostring(#leads) .. " stored lead(s), showing up to " .. tostring(limit) .. ".")

    if #leads == 0 then
        BearMinimum.Print("OrderScout lead craftability: no active leads to inspect.")
        return
    end

    local shown = 0
    for index, lead in ipairs(leads) do
        if shown >= limit then
            break
        end

        if type(lead) == "table" then
            shown = shown + 1
            local sender = Trim(lead.sender)
            if sender == "" then
                sender = UNKNOWN
            end

            EnsureLeadCraftabilitySnapshot(lead)
            local message = TruncateText(lead.message or "", 100)
            BearMinimum.Print("OrderScout lead " .. tostring(index) .. ": " .. sender .. " / " .. tostring(lead.channel or UNKNOWN) .. " / " .. message)
            BearMinimum.Print(COS_FormatCraftabilityLeadSnapshot(lead.craftAnalysis))
            BearMinimum.Print(FormatSmartCraftAutoReplyDecision(BuildSmartCraftAutoReplyDecision(lead, lead.craftAnalysis)))
            if COS_FormatSuggestedReply and type(lead.craftSuggestion) == "table" then
                BearMinimum.Print(COS_FormatSuggestedReply(lead.craftSuggestion))
                BearMinimum.Print(COS_FormatSuggestedReplyVariables(lead.craftSuggestion))
            end

            local smartReply, smartHeading, _, smartRoleLabel = GetSmartCraftReplyTemplateForLead(lead, lead.craftAnalysis)
            if Trim(smartHeading) ~= "" and type(smartReply) ~= "table" then
                BearMinimum.Print("OrderScout Smart Craft Reply Assist preview [" .. tostring(smartRoleLabel or UNKNOWN) .. "]: missing BriskReply heading " .. tostring(smartHeading) .. ".")
            elseif type(smartReply) == "table" and Trim(smartReply.body) ~= "" then
                local variables = lead.craftSuggestion and lead.craftSuggestion.variables
                if type(variables) ~= "table" then
                    variables = BuildTemplateVariablesForSnapshot(lead.craftAnalysis, lead.sender)
                end

                local rendered = ExpandReplyTemplate(smartReply.body, variables)
                BearMinimum.Print("OrderScout Smart Craft Reply Assist preview [" .. tostring(smartRoleLabel or UNKNOWN) .. " / " .. tostring(smartReply.heading or smartHeading) .. "]: " .. tostring(rendered or ""))
            end
        end
    end
end

function COS_FormatCraftabilityResolution(resolution)
    if type(resolution) ~= "table" then
        return "OrderScout craftability: unavailable."
    end

    if resolution.status == "no_query" then
        return "OrderScout craftability: no item query provided."
    end

    if not resolution.hasMatches then
        return "OrderScout craftability: no stored crafter found for " .. tostring(resolution.query or UNKNOWN) .. "."
    end

    local bestMatch = resolution.bestMatch
    local ownerLabel = resolution.bestMatchType == "current_character" and "current character" or "alt"
    local characterLabel = bestMatch and bestMatch.characterKey or UNKNOWN
    local professionLabel = bestMatch and bestMatch.professionName or UNKNOWN
    local itemLabel = bestMatch and COS_GetSnapshotItemDisplayLabel({ itemName = bestMatch.itemName, query = resolution.query, recipeName = bestMatch.recipeName, itemLink = bestMatch.itemLink, recipeLink = bestMatch.recipeLink }) or COS_CleanItemDisplayLabel(resolution.query) or UNKNOWN
    if Trim(itemLabel) == "" then
        itemLabel = UNKNOWN
    end
    local recipeLabel = bestMatch and bestMatch.recipeID or UNKNOWN

    local factionLabel = Trim(bestMatch and (bestMatch.factionName or bestMatch.faction))
    if factionLabel ~= "" then
        ownerLabel = ownerLabel .. ", " .. factionLabel
    end
    local matchSourceLabel = bestMatch and bestMatch.matchedByRecipeName and " / recipe-name fallback" or ""

    return "OrderScout craftability: " .. tostring(itemLabel) .. " - " .. tostring(characterLabel) .. " (" .. ownerLabel .. ") / " .. tostring(professionLabel) .. " / recipe " .. tostring(recipeLabel) .. " / " .. FormatCraftableState(bestMatch) .. " / " .. FormatKnownState(bestMatch) .. matchSourceLabel .. "."
end

function COS_PrintCraftabilityResolution(itemQuery)
    local resolution = COS_ResolveCraftabilityForItem(itemQuery)

    BearMinimum.Print("OrderScout craftability lookup: " .. Trim(itemQuery) .. " - " .. tostring(resolution.crafterCount or 0) .. " crafter(s), " .. tostring(resolution.itemMatches or 0) .. " item match(es), " .. tostring(resolution.recipeNameMatches or 0) .. " recipe-name match(es).")
    BearMinimum.Print(COS_FormatCraftabilityResolution(resolution))

    if resolution.hasMatches and type(resolution.matches) == "table" then
        for _, match in ipairs(resolution.matches) do
            local ownerLabel = match.isCurrentCharacter and "current character" or "alt"
            local factionLabel = Trim(match.factionName or match.faction)
            if factionLabel ~= "" then
                ownerLabel = ownerLabel .. ", " .. factionLabel
            end
            local matchSourceLabel = match.matchedByRecipeName and " / recipe-name fallback" or ""
            local matchItemLabel = COS_GetSnapshotItemDisplayLabel({ itemName = match.itemName, query = itemQuery, recipeName = match.recipeName, itemLink = match.itemLink, recipeLink = match.recipeLink })
            if matchItemLabel == "" then
                matchItemLabel = UNKNOWN
            end
            BearMinimum.Print("OrderScout craftability match: " .. tostring(match.characterKey or UNKNOWN) .. " (" .. ownerLabel .. ") / " .. tostring(match.professionName or UNKNOWN) .. " / " .. tostring(matchItemLabel) .. " / recipe " .. tostring(match.recipeID or UNKNOWN) .. matchSourceLabel .. ".")
        end
    end

    return resolution
end

EnsureLeadAutoFollowUpScheduler()
