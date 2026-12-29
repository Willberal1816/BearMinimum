-- CS-161 canonical post-upgrade minimap unread state.
-- Rebuilt from verified 12.1.0.4.1. Historical unread state is intentionally
-- not sequenced or inferred. Only a real new incoming whisper that actually
-- increments unreadWhisperCount becomes eligible for minimap unread routing.

local function CleanName(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function SameName(left, right)
    return CleanName(left):lower() == CleanName(right):lower()
end

local function GetProfile()
    if type(COS_ProfileDB) ~= "function" then
        return nil
    end
    local ok, profile = pcall(COS_ProfileDB)
    if not ok or type(profile) ~= "table" then
        return nil
    end
    profile.customerHistory = profile.customerHistory or {}
    return profile
end

local function GetRecord(name)
    if type(COS_GetCustomerRecord) ~= "function" then
        return nil
    end
    local ok, record = pcall(COS_GetCustomerRecord, name)
    if ok and type(record) == "table" then
        return record
    end
    return nil
end

local function IsHidden(record)
    if type(record) ~= "table" or type(COS_BenchListPolicyHidesFromOrderScout) ~= "function" then
        return false
    end
    local ok, hidden = pcall(COS_BenchListPolicyHidesFromOrderScout, record, {
        record = record,
        source = "minimap_unread_state",
    })
    return ok and hidden == true
end

local function NextUnreadSequence(profile)
    local nextSequence = math.floor(tonumber(profile.nextMinimapUnreadSequence) or 0) + 1
    profile.nextMinimapUnreadSequence = nextSequence
    return nextSequence
end

-- Extend the existing authoritative whisper write. A sequence is created only
-- when that write actually increased unreadWhisperCount, so duplicate events and
-- outgoing activity can never manufacture or reorder minimap unread ownership.
local OriginalRecordCustomerWhisper = COS_RecordCustomerWhisper
if type(OriginalRecordCustomerWhisper) == "function" then
    COS_RecordCustomerWhisper = function(customerName, message, direction, ...)
        local beforeRecord = direction == "in" and GetRecord(customerName) or nil
        local beforeUnread = tonumber(beforeRecord and beforeRecord.unreadWhisperCount) or 0

        local record = OriginalRecordCustomerWhisper(customerName, message, direction, ...)

        if direction == "in" and type(record) == "table" then
            local afterUnread = tonumber(record.unreadWhisperCount) or 0
            local delta = afterUnread - beforeUnread
            if delta > 0 then
                local profile = GetProfile()
                if profile then
                    record.minimapUnreadCount = (tonumber(record.minimapUnreadCount) or 0) + delta
                    record.minimapUnreadSequence = NextUnreadSequence(profile)
                end
            end
        end

        return record
    end
end

-- Keep canonical minimap state subordinate to the existing read-state owner.
-- Any normal/manual read of the conversation clears its minimap ownership too.
local OriginalMarkCustomerChatRead = COS_MarkCustomerChatRead
if type(OriginalMarkCustomerChatRead) == "function" then
    COS_MarkCustomerChatRead = function(name, ...)
        local record = GetRecord(name)
        local changed = OriginalMarkCustomerChatRead(name, ...)
        if record and (changed or (tonumber(record.unreadWhisperCount) or 0) <= 0) then
            record.minimapUnreadCount = nil
            record.minimapUnreadSequence = nil
        end
        return changed
    end
end

local function GetCanonicalUnreadRecord()
    local profile = GetProfile()
    if not profile then
        return nil
    end

    local bestRecord
    local bestSequence = -1
    for _, record in pairs(profile.customerHistory or {}) do
        if type(record) == "table"
            and (tonumber(record.unreadWhisperCount) or 0) > 0
            and (tonumber(record.minimapUnreadCount) or 0) > 0
            and not IsHidden(record)
        then
            local sequence = tonumber(record.minimapUnreadSequence) or 0
            if sequence > bestSequence then
                bestRecord = record
                bestSequence = sequence
            end
        end
    end

    return bestRecord
end

function BearMinimum_OrderScout_GetUnreadChatTargetName()
    local record = GetCanonicalUnreadRecord()
    return record and CleanName(record.name) or ""
end

local function GetNewestConversationName()
    local conversations = type(COS_GetCustomerConversationList) == "function" and COS_GetCustomerConversationList() or {}
    for _, record in ipairs(conversations or {}) do
        local name = type(record) == "table" and CleanName(record.name) or ""
        if name ~= "" and not IsHidden(record) then
            return name
        end
    end
    return ""
end

local function RefreshUnreadPresentation()
    if type(BearMinimum_OrderScout_RefreshChatBadges) == "function" then
        BearMinimum_OrderScout_RefreshChatBadges()
    end
    if type(BearMinimum_RefreshMinimapUnreadAlertNow) == "function" then
        BearMinimum_RefreshMinimapUnreadAlertNow()
    elseif type(BearMinimum_UpdateMinimapUnreadAlert) == "function" then
        BearMinimum_UpdateMinimapUnreadAlert()
    end
end

-- The compact/mini Whispers window is the authoritative presentation owner for
-- minimap right-click. Its exact selected conversation is stored on the shell as
-- BearMinimumMessagesActiveCustomer. Do not consult the retired/large LeadsWindow.
local function ExactCompactTargetIsOpen(targetName)
    local shell = _G.BearMinimumCommunitiesFrame
    if type(shell) ~= "table" then
        return false
    end
    if type(shell.IsShown) == "function" and not shell:IsShown() then
        return false
    end
    local activeView = shell.BearMinimumActiveWhispersView
    if activeView ~= nil and activeView ~= "messages" then
        return false
    end
    return SameName(shell.BearMinimumMessagesActiveCustomer, targetName)
end

local function CommitCanonicalRead(targetName, expectedSequence)
    if not ExactCompactTargetIsOpen(targetName) then
        return false
    end

    local record = GetRecord(targetName)
    if not record
        or (tonumber(record.unreadWhisperCount) or 0) <= 0
        or (tonumber(record.minimapUnreadCount) or 0) <= 0
        or (tonumber(record.minimapUnreadSequence) or 0) ~= (tonumber(expectedSequence) or -1)
    then
        return false
    end

    local changed = type(COS_MarkCustomerChatRead) == "function" and COS_MarkCustomerChatRead(targetName) or false
    if changed then
        RefreshUnreadPresentation()
        return true
    end
    return false
end

local function OpenExplicitConversation(targetName)
    local opener = BearMinimum_OrderScout_OpenChatTabExplicitUser or BearMinimum_OrderScout_OpenChatTab
    if type(opener) ~= "function" then
        return false
    end
    local result = opener(targetName)
    return result ~= false
end

function BearMinimum_OrderScout_OpenSocialTab()
    local record = GetCanonicalUnreadRecord()
    local targetName = record and CleanName(record.name) or ""
    local expectedSequence = record and (tonumber(record.minimapUnreadSequence) or 0) or 0

    if targetName == "" then
        local fallbackName = GetNewestConversationName()
        if fallbackName == "" then
            return false
        end
        return OpenExplicitConversation(fallbackName)
    end

    if not OpenExplicitConversation(targetName) then
        return false
    end

    -- The established compact opener is synchronous. Clear unread state only
    -- after that exact conversation is confirmed as the active mini-window chat.
    return CommitCanonicalRead(targetName, expectedSequence)
end
