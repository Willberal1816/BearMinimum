-- CS-133 / BearMinimum 2.0.179
-- Final OrderScout behavior policy for the shared Communities shell.
--
-- The migrated OrderScout page uses the same real profile/state functions as the
-- retired window. Keep configured channel selection separate from the effective
-- scanner state imposed by Crafting Status, make handled-chat suppression follow
-- OrderScout on/off state instead of the retired test checkbox, and prevent the
-- broad legacy private-intent fallback from creating/sending automated replies.

local priorAddMatchedMessage = COS_AddMatchedMessage
local priorSendSmartCraftAutoReplyForLead = COS_SendSmartCraftAutoReplyForLead
local priorHandleCustomerReadyReply = COS_HandleCustomerReadyReply

local function GetProfile()
    if type(COS_ProfileDB) ~= "function" then return nil end
    local ok, profile = pcall(COS_ProfileDB)
    if ok and type(profile) == "table" then return profile end
    return nil
end

local function IsOrderScoutEnabled()
    return type(COS_IsEnabled) == "function" and COS_IsEnabled() == true
end

-- Configured channel selection is durable profile state. COS_IsChannelSelected
-- intentionally answers a different question after CommunitiesSplitStatusControls:
-- whether that channel is effectively scannable in the current Crafting Status.
function COS_IsOrderScoutChannelConfigured(channelName)
    local profile = GetProfile()
    return profile
        and type(profile.channels) == "table"
        and profile.channels[channelName] == true
        or false
end

function COS_SetOrderScoutChannelConfigured(channelName, selected)
    if type(COS_SetChannelSelected) == "function" then
        return COS_SetChannelSelected(channelName, selected == true)
    end

    local profile = GetProfile()
    if not (profile and type(profile.channels) == "table" and profile.channels[channelName] ~= nil) then
        return false
    end
    profile.channels[channelName] = selected == true
    return true
end

-- The independent visual-suppression switch was a temporary migration test.
-- When OrderScout is on, BearMinimum owns the handled whisper display; when it is
-- off, Blizzard chat is left visible. The old SavedVariables field is retained
-- only for backward data compatibility and no longer controls runtime behavior.
function COS_IsChatVisualSuppressionEnabled()
    return IsOrderScoutEnabled()
end

local function IsLegacySyntheticPrivateIntent(lead)
    return type(lead) == "table"
        and lead.privateWhisperAutoReply == true
        and tostring(lead.keyword or "") == "whisper craft request"
end

-- Private whisper automation now begins from the user's OrderScout Scan Keywords.
-- Existing requested-item/follow-up state remains valid after a keyword-triggered
-- conversation, but the old broad word-pattern fallback cannot create a lead.
if type(priorAddMatchedMessage) == "function" then
    function COS_AddMatchedMessage(lead, ...)
        if IsLegacySyntheticPrivateIntent(lead) then
            return nil
        end
        return priorAddMatchedMessage(lead, ...)
    end
end

-- The same guard must sit on the send boundary because the legacy scanner falls
-- back to its temporary lead object when a rejected private lead is not stored.
if type(priorSendSmartCraftAutoReplyForLead) == "function" then
    function COS_SendSmartCraftAutoReplyForLead(lead, ...)
        if IsLegacySyntheticPrivateIntent(lead) then
            return nil
        end
        return priorSendSmartCraftAutoReplyForLead(lead, ...)
    end
end

-- Ready-reply automation is OrderScout automation too. Passive message capture for
-- the Messages tab remains available, but Not Crafting cannot auto-handle a reply.
if type(priorHandleCustomerReadyReply) == "function" then
    function COS_HandleCustomerReadyReply(...)
        if not IsOrderScoutEnabled() then
            return false
        end
        return priorHandleCustomerReadyReply(...)
    end
end
