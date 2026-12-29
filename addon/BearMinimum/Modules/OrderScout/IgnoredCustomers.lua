local Trim = BearMinimum.Trim

local function StripSimpleChatMarkup(text)
    if BearMinimum_OrderScout_StripSimpleChatMarkup then
        return BearMinimum_OrderScout_StripSimpleChatMarkup(text)
    end
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    return Trim(text)
end

local function NormalizeCustomerKey(name)
    if BearMinimum_OrderScout_NormalizeCustomerKey then
        return BearMinimum_OrderScout_NormalizeCustomerKey(name)
    end
    return Trim(name):lower()
end

local function NormalizeBaseCustomerKey(name)
    if BearMinimum_OrderScout_NormalizeBaseCustomerKey then
        return BearMinimum_OrderScout_NormalizeBaseCustomerKey(name)
    end
    local key = NormalizeCustomerKey(name)
    return key ~= "" and (key:match("^([^%-]+)") or key) or ""
end

local function ResolveStoredCustomerName(name)
    if BearMinimum_OrderScout_ResolveStoredCustomerName then
        return BearMinimum_OrderScout_ResolveStoredCustomerName(name)
    end
    return Trim(name)
end

local function COS_AddIgnoredAlias(aliases, value)
    value = StripSimpleChatMarkup(value)
    if value == "" then
        return
    end

    aliases[NormalizeCustomerKey(value)] = true
    aliases[NormalizeBaseCustomerKey(value)] = true

    local withoutBNet = value:gsub("^%s*Battle%.net:%s*", "")
    withoutBNet = withoutBNet:gsub("^%s*BNet:%s*", "")
    withoutBNet = Trim(withoutBNet)
    if withoutBNet ~= "" and withoutBNet ~= value then
        aliases[NormalizeCustomerKey(withoutBNet)] = true
        aliases[NormalizeBaseCustomerKey(withoutBNet)] = true
    end
end

local function COS_AddIgnoredRecordAliases(aliases, record)
    if type(record) ~= "table" then
        return
    end

    COS_AddIgnoredAlias(aliases, record.name)
    COS_AddIgnoredAlias(aliases, record.bnetDisplayName)
    COS_AddIgnoredAlias(aliases, record.bnetFullName)
    COS_AddIgnoredAlias(aliases, COS_BuildPlayerFullName(record.bnetCharacterName, record.bnetRealmName))
    if record.bnSenderID then
        aliases["bnetid:" .. tostring(record.bnSenderID)] = true
    end
end

local function COS_GetIgnoredAliases(name, extra)
    local aliases = {}
    name = ResolveStoredCustomerName(name)
    COS_AddIgnoredAlias(aliases, name)

    local record = COS_GetCustomerRecord(name)
    COS_AddIgnoredRecordAliases(aliases, record)

    if type(extra) == "table" then
        COS_AddIgnoredAlias(aliases, extra.name)
        COS_AddIgnoredAlias(aliases, extra.sender)
        COS_AddIgnoredAlias(aliases, extra.bnetDisplayName)
        COS_AddIgnoredAlias(aliases, extra.bnetFullName)
        COS_AddIgnoredAlias(aliases, COS_BuildPlayerFullName(extra.bnetCharacterName, extra.bnetRealmName))
        if extra.bnSenderID then
            aliases["bnetid:" .. tostring(extra.bnSenderID)] = true
        end
    end

    aliases[""] = nil
    return aliases, name
end

local function COS_IgnoredAliasesOverlap(leftAliases, rightAliases)
    for key in pairs(leftAliases or {}) do
        if key ~= "" and rightAliases and rightAliases[key] then
            return true
        end
    end

    return false
end

function COS_IsBearMinimumCustomerIgnored(name, extra)
    local profile = COS_ProfileDB()
    profile.ignoredPlayers = profile.ignoredPlayers or {}

    local aliases = COS_GetIgnoredAliases(name, extra)
    for _, entry in pairs(profile.ignoredPlayers) do
        if type(entry) == "table" and entry.ignored ~= false and COS_IgnoredAliasesOverlap(aliases, entry.aliases) then
            return true, entry
        end
    end

    return false, nil
end

function COS_SetBearMinimumCustomerIgnored(name, ignored, extra)
    local profile = COS_ProfileDB()
    profile.ignoredPlayers = profile.ignoredPlayers or {}

    local aliases, resolvedName = COS_GetIgnoredAliases(name, extra)
    local primaryKey = NormalizeCustomerKey(resolvedName)
    if primaryKey == "" then
        return false
    end

    if not ignored then
        for key, entry in pairs(profile.ignoredPlayers) do
            if type(entry) == "table" and COS_IgnoredAliasesOverlap(aliases, entry.aliases) then
                profile.ignoredPlayers[key] = nil
            end
        end
        return true
    end

    profile.ignoredPlayers[primaryKey] = {
        name = resolvedName,
        aliases = aliases,
        ignored = true,
        ignoredAt = time and time() or 0,
    }

    return true
end

function COS_PruneIgnoredCustomerLeads(name, extra)
    local profile = COS_ProfileDB()
    profile.matchedMessages = profile.matchedMessages or {}

    local aliases = COS_GetIgnoredAliases(name, extra)
    local removed = 0
    for index = #profile.matchedMessages, 1, -1 do
        local lead = profile.matchedMessages[index]
        local leadAliases = COS_GetIgnoredAliases(lead and lead.sender or "", lead)
        if COS_IgnoredAliasesOverlap(aliases, leadAliases) then
            table.remove(profile.matchedMessages, index)
            removed = removed + 1
        end
    end

    return removed
end

function COS_GetBearMinimumIgnoredCustomers()
    local profile = COS_ProfileDB()
    profile.ignoredPlayers = profile.ignoredPlayers or {}
    return profile.ignoredPlayers
end
