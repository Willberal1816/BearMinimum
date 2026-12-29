BearMinimum = BearMinimum or {}

local BearMinimum = BearMinimum

local MODULE_NAME = "BearMinimum"
local MODULE_ICON = "Interface\\Icons\\INV_Gizmo_02"

local FEATURE_POLICIES = {}

local BUILT_IN_INFO = {
    name = "Built-In Features",
    category = "General",
    description = "",
    lines = {},
    badge = false,
    displayOrder = -100,
}
local builtInEntries = {}

local function RebuildBuiltInLines()
    local sorted = {}
    for _, entry in ipairs(builtInEntries) do
        sorted[#sorted + 1] = entry
    end
    table.sort(sorted, function(a, b)
        local ao = tonumber(a.displayOrder) or 1000
        local bo = tonumber(b.displayOrder) or 1000
        if ao ~= bo then return ao < bo end
        return tostring(a.name or a.key or ""):lower() < tostring(b.name or b.key or ""):lower()
    end)

    local buckets = {}
    local bucketOrder = {}
    for _, entry in ipairs(sorted) do
        local group = entry.group
        local grouped = type(group) == "string" and group ~= "" and group ~= "Always On"
        local bucketKey = grouped and ("group:" .. group) or ("feature:" .. tostring(entry.key))
        local bucket = buckets[bucketKey]
        if not bucket then
            bucket = { group = grouped and group or nil, names = {} }
            buckets[bucketKey] = bucket
            bucketOrder[#bucketOrder + 1] = bucketKey
        end
        bucket.names[#bucket.names + 1] = entry.name or entry.key or "Feature"
    end

    local lines = {}
    for _, bucketKey in ipairs(bucketOrder) do
        local bucket = buckets[bucketKey]
        if bucket.group then
            lines[#lines + 1] = bucket.group .. " — " .. table.concat(bucket.names, "; ")
        elseif bucket.names[1] then
            lines[#lines + 1] = bucket.names[1]
        end
    end
    BUILT_IN_INFO.lines = lines

    if BearMinimum_RefreshBearMinimumOptions then
        BearMinimum_RefreshBearMinimumOptions()
    end
end

local function RegisterBuiltInFeature(feature)
    if not feature or not feature.key then return end
    for _, entry in ipairs(builtInEntries) do
        if entry.key == feature.key then
            entry.name = feature.name
            entry.group = feature.alwaysOnGroup
            entry.displayOrder = feature.displayOrder
            RebuildBuiltInLines()
            return
        end
    end
    builtInEntries[#builtInEntries + 1] = {
        key = feature.key,
        name = feature.name,
        group = feature.alwaysOnGroup,
        displayOrder = feature.displayOrder,
    }
    RebuildBuiltInLines()
end

BearMinimum.features = BearMinimum.features or {}
BearMinimum.featureOrder = BearMinimum.featureOrder or {}
BearMinimum.baselineInfo = BearMinimum.baselineInfo or {}
BearMinimum.baselineInfoOrder = BearMinimum.baselineInfoOrder or {}
BearMinimum.diagnosticSuppressedFeatures = BearMinimum.diagnosticSuppressedFeatures or {}

local function NormalizeKey(key)
    if key == nil then return "" end
    return tostring(key):gsub("^%s+", ""):gsub("%s+$", "")
end

local function EnsureFeatureDB(key, defaultEnabled)
    local db = BM_DB and BM_DB()
    if not db then return nil end

    db.features = db.features or {}
    db.features[key] = db.features[key] or {}

    if db.features[key].enabled == nil then
        db.features[key].enabled = defaultEnabled == true
    end

    return db.features[key]
end

function BM_RegisterFeature(key, feature)
    key = NormalizeKey(key)
    if key == "" then return nil end

    feature = feature or {}
    feature.key = key
    feature.name = feature.name or key
    feature.description = feature.description or ""
    feature.defaultEnabled = feature.defaultEnabled == true

    local policy = FEATURE_POLICIES[key]
    if policy then
        if policy.name then feature.name = policy.name end
        if policy.description ~= nil then feature.description = policy.description end
        if policy.alwaysOn == true then
            feature.alwaysOn = true
            feature.alwaysOnGroup = policy.alwaysOnGroup
            feature.displayOrder = policy.displayOrder or feature.displayOrder
            feature.defaultEnabled = true
        end
    end

    if feature.alwaysOn == true then
        feature.alwaysOnGroup = feature.alwaysOnGroup or "Always On"
        feature.description = ""
        feature.hideFromOptions = true
        RegisterBuiltInFeature(feature)
    end

    BearMinimum.features[key] = feature

    local exists = false
    for _, existingKey in ipairs(BearMinimum.featureOrder) do
        if existingKey == key then
            exists = true
            break
        end
    end
    if not exists then
        table.insert(BearMinimum.featureOrder, key)
    end

    local featureDB = EnsureFeatureDB(key, feature.defaultEnabled)
    if feature.alwaysOn == true and featureDB then featureDB.enabled = true end

    if BM_RefreshFeatureState then
        BM_RefreshFeatureState(key)
    end

    return feature
end

function BM_GetFeature(key)
    return BearMinimum.features and BearMinimum.features[key]
end

function BM_RegisterBaselineInfo(key, info)
    key = NormalizeKey(key)
    if key == "" then return nil end

    info = info or {}
    info.key = key
    info.name = info.name or key
    info.category = info.category or "General"
    info.description = info.description or ""
    info.lines = info.lines or {}
    if info.badge ~= false then info.description = "" end

    BearMinimum.baselineInfo[key] = info

    local exists = false
    for _, existingKey in ipairs(BearMinimum.baselineInfoOrder) do
        if existingKey == key then
            exists = true
            break
        end
    end
    if not exists then
        table.insert(BearMinimum.baselineInfoOrder, key)
    end

    if BearMinimum_RefreshBearMinimumOptions then
        BearMinimum_RefreshBearMinimumOptions()
    end

    return info
end

BM_RegisterBaselineInfo("builtInFeatures", BUILT_IN_INFO)

function BM_GetSortedBaselineInfo()
    local list = {}

    for _, key in ipairs(BearMinimum.baselineInfoOrder or {}) do
        local info = BearMinimum.baselineInfo and BearMinimum.baselineInfo[key]
        if info then
            table.insert(list, info)
        end
    end

    table.sort(list, function(a, b)
        local ac = a.category or "General"
        local bc = b.category or "General"
        if ac ~= bc then
            if ac == "General" then return true end
            if bc == "General" then return false end
            return ac:lower() < bc:lower()
        end
        return (a.name or a.key or ""):lower() < (b.name or b.key or ""):lower()
    end)

    return list
end

function BM_GetSortedFeatures()
    local list = {}

    for _, key in ipairs(BearMinimum.featureOrder or {}) do
        local feature = BearMinimum.features and BearMinimum.features[key]
        if feature then
            table.insert(list, feature)
        end
    end

    table.sort(list, function(a, b)
        local ac = a.category or "General"
        local bc = b.category or "General"
        if ac ~= bc then
            if ac == "General" then return true end
            if bc == "General" then return false end
            return ac:lower() < bc:lower()
        end
        return (a.name or a.key or ""):lower() < (b.name or b.key or ""):lower()
    end)

    return list
end

function BM_IsEnabled()
    local db = BM_DB and BM_DB()
    return not db or db.enabled ~= false
end

function BM_SetEnabled(enabled)
    local db = BM_DB and BM_DB()
    if db then db.enabled = enabled == true end
    if enabled ~= true and BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Clear() end

    if BM_RefreshAllFeatures then
        BM_RefreshAllFeatures()
    end

    if BearMinimum_RefreshBearMinimumOptions then
        BearMinimum_RefreshBearMinimumOptions()
    end
end

function BM_IsFeatureSelected(key)
    local db = BM_DB and BM_DB()
    if not db or not db.features then return false end

    local featureDB = db.features[key]
    return featureDB and featureDB.enabled == true
end

function BM_IsFeatureEnabled(key)
    if BearMinimum.diagnosticSuppressedFeatures
        and BearMinimum.diagnosticSuppressedFeatures[key] == true then
        return false
    end
    if BM_IsEnabled and not BM_IsEnabled() then return false end
    return BM_IsFeatureSelected(key)
end

function BM_SetDiagnosticFeatureSuppressed(key, suppressed)
    key = NormalizeKey(key)
    if key == "" then return end

    BearMinimum.diagnosticSuppressedFeatures = BearMinimum.diagnosticSuppressedFeatures or {}
    if suppressed == true then
        BearMinimum.diagnosticSuppressedFeatures[key] = true
    else
        BearMinimum.diagnosticSuppressedFeatures[key] = nil
    end

    if BM_RefreshFeatureState then
        BM_RefreshFeatureState(key)
    end
end

function BM_SetFeatureEnabled(key, enabled)
    key = NormalizeKey(key)
    if key == "" then return end

    local feature = BM_GetFeature(key)
    if feature and feature.alwaysOn == true then enabled = true end
    local featureDB = EnsureFeatureDB(key, feature and feature.defaultEnabled)
    if not featureDB then return end

    featureDB.enabled = enabled == true

    if BM_RefreshFeatureState then
        BM_RefreshFeatureState(key)
    end

    if BearMinimum_RefreshBearMinimumOptions then
        BearMinimum_RefreshBearMinimumOptions()
    end
end

function BM_RefreshFeatureState(key)
    local feature = BM_GetFeature(key)
    if not feature then return end

    local shouldEnable = BM_IsFeatureEnabled(key)

    if shouldEnable and not feature.active then
        feature.active = true
        if type(feature.enable) == "function" then
            feature.enable(feature)
        end
    elseif (not shouldEnable) and feature.active then
        feature.active = false
        if type(feature.disable) == "function" then
            feature.disable(feature)
        end
    end
end

function BM_RefreshAllFeatures()
    for _, key in ipairs(BearMinimum.featureOrder or {}) do
        BM_RefreshFeatureState(key)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    if BM_InitDB then BM_InitDB() end

    BearMinimum.name = MODULE_NAME
    BearMinimum.description = "...basic quality-of-life improvements for the game"
    BearMinimum.isEnabled = BM_IsEnabled
    BearMinimum.setEnabled = BM_SetEnabled
    BearMinimum.icon = MODULE_ICON
    BearMinimum.build = BearMinimum_OpenBearMinimumOptionsPanel

    if BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("BearMinimum", BearMinimum)
    end

    if BM_RefreshAllFeatures then
        BM_RefreshAllFeatures()
    end
end)
