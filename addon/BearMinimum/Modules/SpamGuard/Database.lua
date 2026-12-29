BearMinimumDB.craft = BearMinimumDB.craft or {}
BearMinimumDB.craft.SpamGuard = BearMinimumDB.craft.SpamGuard or {}

CSG_ChannelNames = {
    "Trade",
    "Services",
    "General",
    "LookingForGroup",
}

local MIGRATION_VERSION = 1
local defaults = {
    version = 1,
    enabled = false,
    addChannels = {
        Trade = false,
        Services = false,
        General = false,
        LookingForGroup = false,
    },
    keywords = {},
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

function CSG_DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.SpamGuard = BearMinimumDB.craft.SpamGuard or {}
    return BearMinimumDB.craft.SpamGuard
end

function CSG_CopyChannelDefaults(channels)
    channels = channels or {}

    for _, channelName in ipairs(CSG_ChannelNames) do
        if channels[channelName] == nil then
            channels[channelName] = false
        end
    end

    return channels
end

local function CSG_AnyChannelSelected(channels)
    for _, channelName in ipairs(CSG_ChannelNames) do
        if channels and channels[channelName] then
            return true
        end
    end

    return false
end

local function NormalizeKeywords(db)
    local normalized = {}

    for _, item in ipairs(db.keywords or {}) do
        if type(item) == "table" and item.text then
            item.channels = CSG_CopyChannelDefaults(item.channels or {})
            table.insert(normalized, item)
        end
    end

    db.keywords = normalized

    table.sort(db.keywords, function(a, b)
        return (a.text or ""):lower() < (b.text or ""):lower()
    end)
end

local function EnsureRuntimeShape(db)
    if db.enabled == nil then db.enabled = false end
    db.addChannels = CSG_CopyChannelDefaults(type(db.addChannels) == "table" and db.addChannels or {})
    if type(db.keywords) ~= "table" then db.keywords = {} end
    if db.version == nil then db.version = 1 end
end

local function RunMigrations(db)
    local version = tonumber(db.migrationVersion) or 0
    if version < 1 then
        CopyDefaults(defaults, db)
        EnsureRuntimeShape(db)
        NormalizeKeywords(db)
        db.version = 1
        db.migrationVersion = 1
        version = 1
    end
    return version
end

function CSG_IsEnabled()
    return CSG_DB().enabled == true
end

function CSG_SetEnabled(enabled)
    CSG_DB().enabled = enabled == true
    if CSG_MarkKeywordCacheDirty then CSG_MarkKeywordCacheDirty() end
end

function CSG_InitDB()
    local db = CSG_DB()
    if initializedDB ~= db then
        RunMigrations(db)
        EnsureRuntimeShape(db)
        initializedDB = db
    end

    -- Cache state is session-only and must be invalidated at initialization even
    -- when no persisted migration is required.
    if CSG_MarkKeywordCacheDirty then
        CSG_MarkKeywordCacheDirty()
    end

    return db
end

function CSG_NormalizeKeyword(keyword)
    if keyword == nil then
        return ""
    end

    return tostring(keyword):gsub("^%s+", ""):gsub("%s+$", "")
end

function CSG_AddKeyword(keyword, channels)
    local db = CSG_DB()
    keyword = CSG_NormalizeKeyword(keyword)
    channels = CSG_CopyChannelDefaults(channels or {})

    if keyword == "" then
        return false, "empty"
    end

    if not CSG_AnyChannelSelected(channels) then
        return false, "no_channels"
    end

    for _, existing in ipairs(db.keywords or {}) do
        if existing.text and existing.text:lower() == keyword:lower() then
            return false, "duplicate"
        end
    end

    table.insert(db.keywords, {
        text = keyword,
        channels = channels,
    })

    table.sort(db.keywords, function(a, b)
        return (a.text or ""):lower() < (b.text or ""):lower()
    end)

    if CSG_MarkKeywordCacheDirty then
        CSG_MarkKeywordCacheDirty()
    end

    return true
end

function CSG_RemoveKeyword(keyword)
    local db = CSG_DB()
    keyword = CSG_NormalizeKeyword(keyword)

    for i = #db.keywords, 1, -1 do
        local item = db.keywords[i]

        if item.text and item.text:lower() == keyword:lower() then
            table.remove(db.keywords, i)
            if CSG_MarkKeywordCacheDirty then
                CSG_MarkKeywordCacheDirty()
            end
            return true
        end
    end

    return false
end

function CSG_GetKeywordText(item)
    return type(item) == "table" and (item.text or "") or ""
end

function CSG_GetKeywordChannels(item)
    if type(item) == "table" then
        item.channels = CSG_CopyChannelDefaults(item.channels or {})
        return item.channels
    end

    return CSG_CopyChannelDefaults({})
end
