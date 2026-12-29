-- BearMinimum: curated player-facing Core Features presentation.
-- Current owners register their final product state directly; this file only curates labels.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum

local INTERNAL_LINES = {
    ["Stance Bar Mouseover Performance"] = true,
}

local REPLACEMENTS = {
    ["Dungeon Keystone Helper"] = "Mythic+ Keystone Helper — keystone insertion, pull countdowns/auto-start, +2/+3 timers, and combat-resurrection tracking",
    ["LFG"] = "Group Finder — faster signup and role handling across raids, custom groups, PvP, Mythic+, and other listings",
    ["Prey Hunt Progress"] = "Prey Hunt Progress — moves Prey Hunt progress and relevant hunt alerts into the Blizzard Objective Tracker while suppressing the large center-screen Prey widget",
}

local CORE_LINES = {
    "Health Macro — stops casting, uses Recuperate out of combat, then healthstone/potion in combat",
    "Bags Bar — hidden",
    "Micro Menu — hidden; Blizzard's queue/dungeon eye remains available when shown",
    "Talking Head — suppressed",
    "Event Toast Frame — the entire Blizzard center-screen Event Toast frame is visually suppressed",
    "Skip Cinematics — cinematics and movies are automatically skipped",
    "Loot Toasts — shows Blizzard-style loot toasts for legendary-quality items, mounts, and toys; normal loot remains in chat and the toast anchor stays movable in Edit Mode",
    "Gear Overlay — show item level on gear",
    "Gear Overlay — show equip status (BoE / BoP / WUE / SB)",
    "Gear Overlay — show enchantments equipped/missing",
    "Gear Overlay — show durability status",
    "Gear Overlay — show gems equipped/missing",
}

local MANAGED_LINES = {
    ["Health Macro"] = true,
    ["Visibility"] = true,
}
for _, line in ipairs(CORE_LINES) do
    MANAGED_LINES[line] = true
end

local function ApplyPresentation()

    local info = Runtime.baselineInfo and Runtime.baselineInfo.builtInFeatures
    if info then
        -- The category header is the only visible "Core Features" heading.
        info.name = ""
        info.category = "General"
        info.badge = false

        local cleaned = {}
        local seen = {}
        for _, line in ipairs(info.lines or {}) do
            local presented = REPLACEMENTS[line] or line
            if not INTERNAL_LINES[line] and not INTERNAL_LINES[presented]
                and not MANAGED_LINES[line] and not MANAGED_LINES[presented]
                and not seen[presented] then
                cleaned[#cleaned + 1] = presented
                seen[presented] = true
            end
        end
        for _, line in ipairs(CORE_LINES) do
            if not seen[line] then
                cleaned[#cleaned + 1] = line
                seen[line] = true
            end
        end
        info.lines = cleaned
    end

    local groupFinder = BM_GetFeature and BM_GetFeature("lfg")
    if groupFinder then groupFinder.name = "Group Finder" end

    local keystone = BM_GetFeature and BM_GetFeature("dungeonKeystoneHelper")
    if keystone then keystone.name = "Mythic+ Keystone Helper" end

    if BearMinimum_RefreshBearMinimumOptions then
        BearMinimum_RefreshBearMinimumOptions()
    end
end

ApplyPresentation()

local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", ApplyPresentation)
end
