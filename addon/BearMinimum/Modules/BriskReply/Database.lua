BearMinimumDB.craft = BearMinimumDB.craft or {}
BearMinimumDB.craft.BriskReply = BearMinimumDB.craft.BriskReply or {}

CBR_HEADING_MAX_LENGTH = 18

local MIGRATION_VERSION = 1
local defaults = {
    version = 1,
    enabled = true,
    replies = {},
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = dst[k] or {}
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local initializedDB

function CBR_DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.BriskReply = BearMinimumDB.craft.BriskReply or {}
    return BearMinimumDB.craft.BriskReply
end

local function EnsureRuntimeShape(db)
    if db.enabled == nil then db.enabled = true end
    if type(db.replies) ~= "table" then db.replies = {} end
    if db.version == nil then db.version = 1 end
end

local function RunMigrations(db)
    local version = tonumber(db.migrationVersion) or 0
    if version < 1 then
        CopyDefaults(defaults, db)
        EnsureRuntimeShape(db)
        db.version = 1
        db.migrationVersion = 1
        version = 1
    end
    return version
end

function CBR_Normalize(text)
    return BearMinimum.Trim(text)
end

function CBR_GetHeadingMaxLength()
    return CBR_HEADING_MAX_LENGTH or 18
end

function CBR_LimitHeading(text)
    local heading = CBR_Normalize(text)
    local limit = CBR_GetHeadingMaxLength()
    if heading:len() > limit then
        heading = heading:sub(1, limit)
    end
    return heading
end

function CBR_DisplayHeading(text)
    local heading = CBR_Normalize(text)
    local limit = CBR_GetHeadingMaxLength()
    if heading:len() > limit then
        return heading:sub(1, math.max(1, limit - 3)) .. "..."
    end
    return heading ~= "" and heading or "Reply"
end

function CBR_InitDB()
    local db = CBR_DB()
    if initializedDB ~= db then
        RunMigrations(db)
        EnsureRuntimeShape(db)
        initializedDB = db
    end
    return db
end

function CBR_IsEnabled()
    return CBR_DB().enabled ~= false
end

function CBR_SetEnabled(enabled)
    CBR_DB().enabled = enabled == true
end

function CBR_AddReply(heading, body)
    heading = CBR_LimitHeading and CBR_LimitHeading(heading) or CBR_Normalize(heading)
    body = CBR_Normalize(body)

    if heading == "" then
        return false, "empty_heading"
    end

    if body == "" then
        return false, "empty_body"
    end

    for _, reply in ipairs(CBR_DB().replies or {}) do
        if reply.heading and reply.heading:lower() == heading:lower() then
            return false, "duplicate"
        end
    end

    table.insert(CBR_DB().replies, {
        heading = heading,
        body = body,
    })

    table.sort(CBR_DB().replies, function(a, b)
        return (a.heading or ""):lower() < (b.heading or ""):lower()
    end)

    return true
end

function CBR_RemoveReply(heading)
    heading = CBR_Normalize(heading)

    for i = #CBR_DB().replies, 1, -1 do
        local reply = CBR_DB().replies[i]

        if reply.heading and reply.heading:lower() == heading:lower() then
            table.remove(CBR_DB().replies, i)
            return true
        end
    end

    return false
end

function CBR_SendReplyToPlayer(reply, playerName)
    playerName = CBR_Normalize(playerName)

    if playerName == "" or not reply or not reply.body or reply.body == "" then
        return false
    end

    if COS_HasUnresolvedSmartCraftReplyToken and COS_HasUnresolvedSmartCraftReplyToken(reply.body) then
        if COS_SendHistoryReply and COS_SendHistoryReply(playerName, reply.body) then
            if COS_HandleBriskReplySent then
                COS_HandleBriskReplySent(reply, playerName)
            end
            return true
        end

        if BearMinimum and BearMinimum.Print then
            BearMinimum.Print("BriskReply: smart reply template could not be resolved, so no whisper was sent.")
        end
        return false
    end

    SendChatMessage(reply.body, "WHISPER", nil, playerName)

    if COS_HandleBriskReplySent then
        COS_HandleBriskReplySent(reply, playerName)
    end

    return true
end
