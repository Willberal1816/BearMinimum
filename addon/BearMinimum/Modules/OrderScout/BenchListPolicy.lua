-- BearMinimum BenchList policy bridge.
-- Lets OrderScout ask BenchList for social boundaries before surfacing leads,
-- alerts, outgoing messages, or group-related actions.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local POLICY_LABELS = {
    silence = "Silenced",
    doNotGroup = "Craft Only / Do Not Group",
    fullIgnore = "Full Ignore",
}

local POLICY_COLORS = {
    silence = "ffffd100",
    doNotGroup = "ffff5a4d",
    fullIgnore = "ffff2020",
}

local function CleanName(name)
    name = Trim(name)
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:gsub("^%s*Battle%.net:%s*", ""):gsub("^%s*BNet:%s*", "")
    name = name:gsub("%s+%-", "-"):gsub("%-%s+", "-")
    return Trim(name)
end

local function AddAlias(aliases, value)
    value = CleanName(value)
    if value ~= "" then
        aliases[#aliases + 1] = value
        local short = Trim(value:gsub("%-.*$", ""))
        if short ~= "" and short ~= value then
            aliases[#aliases + 1] = short
        end
    end
end

local function AddRecordAliases(aliases, record)
    if type(record) ~= "table" then return end
    AddAlias(aliases, record.name)
    AddAlias(aliases, record.displayName)
    AddAlias(aliases, record.activeToon)
    AddAlias(aliases, record.activeToonShort)
    AddAlias(aliases, record.bnetDisplayName)
    AddAlias(aliases, record.bnetFullName)
    AddAlias(aliases, record.bnetCharacterName)
    AddAlias(aliases, record.customerName)
    if Trim(record.bnetCharacterName or "") ~= "" and Trim(record.bnetRealmName or "") ~= "" then
        AddAlias(aliases, tostring(record.bnetCharacterName) .. "-" .. tostring(record.bnetRealmName))
    end
end

local function ResolveEntry(subject, extra)
    local aliases = {}
    if type(subject) == "table" then
        AddRecordAliases(aliases, subject)
    else
        AddAlias(aliases, subject)
    end
    AddRecordAliases(aliases, extra)

    if type(extra) == "table" and type(extra.record) == "table" then
        AddRecordAliases(aliases, extra.record)
    end
    if type(extra) == "table" and type(extra.lead) == "table" then
        AddRecordAliases(aliases, extra.lead)
    end

    if COS_BenchListGetEntry then
        for _, alias in ipairs(aliases) do
            local entry = COS_BenchListGetEntry(alias)
            if type(entry) == "table" then
                return entry, alias
            end
        end
    end
    return nil, aliases[1] or ""
end

local function ChannelKeyFromText(value)
    value = Trim(value):lower():gsub("%s+", "")
    if value == "" then return "" end
    if value:find("trade", 1, true) then return "TRADE" end
    if value:find("services", 1, true) then return "SERVICES" end
    if value:find("general", 1, true) then return "GENERAL" end
    if value:find("say", 1, true) then return "SAY" end
    if value:find("yell", 1, true) then return "YELL" end
    if value:find("emote", 1, true) then return "EMOTE" end
    if value:find("whisper", 1, true) then return "WHISPER" end
    if value:find("party", 1, true) then return "PARTY" end
    if value:find("raid", 1, true) then return "RAID" end
    if value:find("instance", 1, true) then return "INSTANCE" end
    if value:find("guild", 1, true) then return "GUILD" end
    if value:find("officer", 1, true) then return "OFFICER" end
    return value:upper()
end

local function ChannelKeyFromEvent(event, channelName)
    event = tostring(event or "")
    if event == "CHAT_MSG_SAY" then return "SAY" end
    if event == "CHAT_MSG_YELL" then return "YELL" end
    if event == "CHAT_MSG_EMOTE" or event == "CHAT_MSG_TEXT_EMOTE" then return "EMOTE" end
    if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then return "WHISPER" end
    if event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" then return "BN_WHISPER" end
    if event == "CHAT_MSG_GUILD" then return "GUILD" end
    if event == "CHAT_MSG_OFFICER" then return "OFFICER" end
    if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_PARTY_LEADER" then return "PARTY" end
    if event == "CHAT_MSG_RAID" or event == "CHAT_MSG_RAID_LEADER" or event == "CHAT_MSG_RAID_WARNING" then return "RAID" end
    if event == "CHAT_MSG_INSTANCE_CHAT" or event == "CHAT_MSG_INSTANCE_CHAT_LEADER" then return "INSTANCE" end
    if event == "CHAT_MSG_CHANNEL" then return ChannelKeyFromText(channelName) ~= "" and ChannelKeyFromText(channelName) or "CUSTOM" end
    return ChannelKeyFromText(channelName)
end

local function ChannelsAllow(channels, channelKey)
    channels = type(channels) == "table" and channels or nil
    if not channels then return true end
    if channels.ALL then return true end
    channelKey = Trim(channelKey)
    if channelKey ~= "" and channels[channelKey] then return true end
    return false
end

local function SilenceApplies(entry, options)
    if not (entry and entry.levels and entry.levels.silence) then
        return false
    end
    options = type(options) == "table" and options or {}
    local channelKey = Trim(options.channelKey or "")
    if channelKey == "" then
        channelKey = ChannelKeyFromEvent(options.event, options.channelName or options.channel)
    end
    if channelKey == "" then
        return true
    end
    return ChannelsAllow(entry.silenceChannels, channelKey)
end

local function BuildPolicy(subject, options)
    options = type(options) == "table" and options or {}
    local entry, matchedName = ResolveEntry(subject, options)
    local levels = entry and entry.levels or nil
    local policy = {
        entry = entry,
        matchedName = matchedName,
        isBenchListed = entry ~= nil,
        isSilenced = levels and levels.silence == true or false,
        silenceApplies = SilenceApplies(entry, options),
        doNotGroup = levels and levels.doNotGroup == true or false,
        fullIgnore = levels and levels.fullIgnore == true or false,
        reason = entry and Trim(entry.reason or "") or "",
    }

    if policy.fullIgnore then
        policy.primary = "fullIgnore"
    elseif policy.silenceApplies then
        policy.primary = "silence"
    elseif policy.isSilenced then
        policy.primary = "silence"
    elseif policy.doNotGroup then
        policy.primary = "doNotGroup"
    else
        policy.primary = ""
    end
    policy.label = POLICY_LABELS[policy.primary] or ""
    policy.color = POLICY_COLORS[policy.primary] or "ffffffff"
    policy.canCreateLead = not policy.fullIgnore and not policy.silenceApplies
    policy.canNotify = not policy.fullIgnore and not policy.silenceApplies
    policy.canAutoMessage = not policy.fullIgnore and not policy.silenceApplies
    policy.canMessage = not policy.fullIgnore and not policy.silenceApplies
    policy.canGroup = not policy.fullIgnore and not policy.doNotGroup
    policy.hideFromActiveOrderScout = policy.fullIgnore or policy.isSilenced
    return policy
end

local function PolicyBlockReason(policy, action)
    if not policy or not policy.isBenchListed then return "" end
    if policy.fullIgnore then
        return "BenchList Full Ignore blocks OrderScout " .. tostring(action or "action")
    end
    if policy.silenceApplies then
        return "BenchList Silence blocks OrderScout " .. tostring(action or "action")
    end
    return ""
end

function COS_GetBenchListPolicy(subject, options)
    return BuildPolicy(subject, options)
end

function COS_BenchListPolicyBlocksLead(subject, options)
    local policy = BuildPolicy(subject, options)
    if policy.canCreateLead then
        return false, "", policy
    end
    return true, PolicyBlockReason(policy, "lead surfacing"), policy
end

function COS_BenchListPolicyBlocksIncomingWhisper(subject, options)
    options = type(options) == "table" and options or {}
    options.channelKey = options.channelKey or (options.event == "CHAT_MSG_BN_WHISPER" and "BN_WHISPER" or "WHISPER")
    local policy = BuildPolicy(subject, options)
    if not policy.fullIgnore and not policy.silenceApplies then
        return false, "", policy
    end
    return true, PolicyBlockReason(policy, "incoming whisper"), policy
end

function COS_BenchListPolicyCanMessage(subject, options)
    local policy = BuildPolicy(subject, options)
    if policy.canMessage then
        return true, "", policy
    end
    return false, PolicyBlockReason(policy, "messaging"), policy
end

function COS_BenchListPolicyCanAutoMessage(subject, options)
    local policy = BuildPolicy(subject, options)
    if policy.canAutoMessage then
        return true, "", policy
    end
    return false, PolicyBlockReason(policy, "automated messaging"), policy
end

function COS_BenchListPolicyCanNotify(subject, options)
    local policy = BuildPolicy(subject, options)
    if policy.canNotify then
        return true, "", policy
    end
    return false, PolicyBlockReason(policy, "notification"), policy
end

function COS_BenchListPolicyCanGroup(subject, options)
    local policy = BuildPolicy(subject, options)
    if policy.canGroup then
        return true, "", policy
    end
    if policy.fullIgnore then
        return false, PolicyBlockReason(policy, "grouping"), policy
    end
    return false, "BenchList Do Not Group blocks grouping", policy
end

function COS_BenchListPolicyHidesFromOrderScout(subject, options)
    local policy = BuildPolicy(subject, options)
    return policy.hideFromActiveOrderScout == true, policy
end

function COS_BenchListPolicyApplyLead(lead, options)
    if type(lead) ~= "table" then return nil end
    options = type(options) == "table" and options or {}
    options.lead = lead
    local policy = BuildPolicy(lead.sender or lead.name, options)
    if policy.isBenchListed then
        lead.benchListPolicy = policy.primary
        lead.benchListPolicyLabel = policy.label
        lead.benchListPolicyReason = policy.reason
    end
    return policy
end

function COS_BenchListPolicyGetBadgeText(subject, options)
    local policy = BuildPolicy(subject, options)
    if not policy.isBenchListed or policy.label == "" then return "" end
    return "|c" .. policy.color .. policy.label .. "|r"
end

function COS_BenchListPolicyFormatSummary(subject, options)
    local policy = BuildPolicy(subject, options)
    if not policy.isBenchListed or policy.label == "" then return "" end
    local text = "BenchList: |c" .. policy.color .. policy.label .. "|r"
    if policy.reason ~= "" then
        text = text .. " — " .. policy.reason
    end
    return text
end
