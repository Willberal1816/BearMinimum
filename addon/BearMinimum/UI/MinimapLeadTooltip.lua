local DEFAULT_MAX_ACTIVE_LEADS = 10

local function TrimText(value)
    value = tostring(value or "")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    return value
end

local function StripTooltipMarkup(value)
    value = TrimText(value)
    if value == "" then
        return ""
    end

    if COS_CleanCraftedItemName then
        local ok, cleaned = pcall(COS_CleanCraftedItemName, value)
        if ok and TrimText(cleaned) ~= "" then
            return TrimText(cleaned)
        end
    end

    if COS_CleanItemDisplayLabel then
        local ok, cleaned = pcall(COS_CleanItemDisplayLabel, value)
        if ok and TrimText(cleaned) ~= "" then
            return TrimText(cleaned)
        end
    end

    if COS_StripSimpleChatMarkup then
        local ok, cleaned = pcall(COS_StripSimpleChatMarkup, value)
        if ok and TrimText(cleaned) ~= "" then
            return TrimText(cleaned)
        end
    end

    value = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    value = value:gsub("|H.-|h%[(.-)%]|h", "%1")
    value = value:gsub("|H.-|h(.-)|h", "%1")
    value = value:gsub("|T.-|t", ""):gsub("|A.-|a", "")
    return TrimText(value)
end

local BASE_PROFESSION_NAMES = {
    alchemy = "Alchemy",
    blacksmithing = "Blacksmithing",
    enchanting = "Enchanting",
    engineering = "Engineering",
    inscription = "Inscription",
    jewelcrafting = "Jewelcrafting",
    leatherworking = "Leatherworking",
    tailoring = "Tailoring",
}

local function GetBaseProfessionName(professionName)
    local name = StripTooltipMarkup(professionName)
    local key = name:lower():gsub("%s+", " ")
    if key == "" then
        return ""
    end

    for baseKey, baseName in pairs(BASE_PROFESSION_NAMES) do
        if key == baseKey or key:find(baseKey, 1, true) then
            return baseName
        end
    end

    return name
end

local function GetLeadAnalysis(lead)
    return type(lead) == "table" and type(lead.craftAnalysis) == "table" and lead.craftAnalysis or nil
end

local function ExtractLeadProfession(lead)
    local analysis = GetLeadAnalysis(lead)
    return GetBaseProfessionName(analysis and analysis.professionName or lead and (lead.professionName or lead.profession))
end

local function ExtractLeadItem(lead)
    if type(lead) ~= "table" then
        return ""
    end

    local analysis = GetLeadAnalysis(lead)
    if analysis and COS_GetSnapshotItemDisplayLabel then
        local ok, label = pcall(COS_GetSnapshotItemDisplayLabel, analysis)
        label = ok and StripTooltipMarkup(label) or ""
        if label ~= "" then
            return label
        end
    end

    local label = analysis and (analysis.itemName or analysis.query or analysis.recipeName)
    label = label or lead.itemName or lead.itemLink or lead.recipeName or lead.recipeLink or lead.query

    if (not label or TrimText(label) == "") and type(lead.message) == "string" then
        label = lead.message:match("|H.-|h%[(.-)%]|h") or lead.message:match("%[(.-)%]")
    end

    return StripTooltipMarkup(label)
end

local function IsLeadReplied(lead)
    return type(lead) == "table" and (lead.responded or (tonumber(lead.craftAutoReplySentAt) or 0) > 0)
end

local function ExtractLeadCustomerName(lead)
    if type(lead) ~= "table" then
        return ""
    end

    local name = StripTooltipMarkup(lead.sender or lead.customerName or lead.name or "")
    if name == "" then
        return ""
    end

    local shortName = name:match("^([^%-]+)%-.+$")
    return shortName or name
end

local function NormalizeEntryKey(value)
    return StripTooltipMarkup(value):lower():gsub("%s+", " ")
end

local function ExtractLeadItemKey(lead, itemLabel)
    local analysis = GetLeadAnalysis(lead)
    local itemID = tonumber(analysis and (analysis.itemID or analysis.itemId) or lead and (lead.itemID or lead.itemId))
    if itemID and itemID > 0 then
        return "item:" .. tostring(itemID)
    end

    local itemKey = NormalizeEntryKey(itemLabel)
    if itemKey ~= "" then
        return "itemname:" .. itemKey
    end

    local recipeID = tonumber(analysis and (analysis.recipeID or analysis.recipeId) or lead and (lead.recipeID or lead.recipeId))
    if recipeID and recipeID > 0 then
        return "recipe:" .. tostring(recipeID)
    end

    local messageKey = NormalizeEntryKey(lead and lead.message or "")
    if messageKey ~= "" then
        return "msg:" .. messageKey
    end

    return ""
end

local function ShouldHideLeadFromActiveState(lead)
    if type(lead) ~= "table" then
        return false
    end

    if COS_BenchListPolicyHidesFromOrderScout then
        local hidden = COS_BenchListPolicyHidesFromOrderScout(lead.sender or lead.customerName or lead.name, {
            lead = lead,
            event = lead.event,
            channelName = lead.channel,
            channel = lead.channel,
            source = "minimap_active_leads",
        })
        if hidden then
            return true
        end
    end

    return false
end

local function BuildLeadEntry(lead)
    local customerName = ExtractLeadCustomerName(lead)
    local itemLabel = ExtractLeadItem(lead)
    local professionName = ExtractLeadProfession(lead)
    local detail = itemLabel

    if itemLabel ~= "" and professionName ~= "" and itemLabel ~= professionName then
        detail = itemLabel .. " (" .. professionName .. ")"
    elseif professionName ~= "" then
        detail = professionName
    elseif detail == "" then
        detail = "Craft request"
    end

    local label = detail
    if customerName ~= "" and detail ~= "" then
        label = customerName .. " - " .. detail
    elseif customerName ~= "" then
        label = customerName
    end

    local customerKey = NormalizeEntryKey(customerName)
    local itemKey = ExtractLeadItemKey(lead, itemLabel)
    local key = customerKey ~= "" and itemKey ~= "" and (customerKey .. "|" .. itemKey) or NormalizeEntryKey(label)

    return {
        key = key,
        label = label,
        replied = IsLeadReplied(lead),
    }
end

function BearMinimum_GetMinimapLeadDedupeKey(lead)
    local entry = BuildLeadEntry(lead)
    return entry and entry.key or ""
end

function BearMinimum_BuildMinimapActiveLeadState(matchedMessages, maxEntries)
    local state = {
        hasUnmessagedLead = false,
        openCount = 0,
        repliedCount = 0,
        activeLeadEntries = {},
        hiddenActiveLeadCount = 0,
    }

    if type(matchedMessages) ~= "table" then
        return state
    end

    local uniqueEntries = {}
    local seenEntries = {}
    for _, lead in ipairs(matchedMessages) do
        if type(lead) == "table" then
            if ShouldHideLeadFromActiveState(lead) then
                -- BenchList-silenced/full-ignore leads are intentionally omitted, not counted as hidden overflow.
            else
                local entry = BuildLeadEntry(lead)
                local existing = seenEntries[entry.key]
                if existing then
                    existing.replied = existing.replied and entry.replied
                else
                    uniqueEntries[#uniqueEntries + 1] = entry
                    seenEntries[entry.key] = entry
                end
            end
        end
    end

    maxEntries = tonumber(maxEntries) or DEFAULT_MAX_ACTIVE_LEADS
    for index, entry in ipairs(uniqueEntries) do
        state.openCount = state.openCount + 1
        if entry.replied then
            state.repliedCount = state.repliedCount + 1
        else
            state.hasUnmessagedLead = true
        end

        if index <= maxEntries then
            state.activeLeadEntries[#state.activeLeadEntries + 1] = entry
        else
            state.hiddenActiveLeadCount = state.hiddenActiveLeadCount + 1
        end
    end

    return state
end

function BearMinimum_RenderMinimapActiveLeadsTooltip(tooltip, leadState)
    if not tooltip then
        return
    end

    tooltip:AddLine("Active Leads", 1, 0.82, 0)

    local entries = type(leadState) == "table" and type(leadState.activeLeadEntries) == "table" and leadState.activeLeadEntries or nil
    if entries and #entries > 0 then
        for _, entry in ipairs(entries) do
            local label = type(entry) == "table" and entry.label or tostring(entry or "")
            if type(entry) == "table" and entry.replied then
                tooltip:AddLine(label, 0.25, 1, 0.25, true)
            else
                tooltip:AddLine(label, 1, 0.25, 0.25, true)
            end
        end

        local hidden = tonumber(leadState.hiddenActiveLeadCount) or 0
        if hidden > 0 then
            tooltip:AddLine("... " .. tostring(hidden) .. " more", 0.72, 0.72, 0.72)
        end
    else
        tooltip:AddLine("No active leads", 0.72, 0.72, 0.72)
    end

    tooltip:Show()
end
