-- BearMinimum: BearMinimum Tooltip Enhancements
-- Always-on player tooltip enhancements for BearMinimum General.

BearMinimum = BearMinimum or {}

local TooltipEnhancements = BearMinimum.TooltipEnhancements or {}
BearMinimum.TooltipEnhancements = TooltipEnhancements

local hooked
local mountCacheBySpellID
local mountCacheByName
local guildNoteCacheByName
local guildRosterRequested

local function BearMinimumEnabled()
    return not BM_IsEnabled or BM_IsEnabled() ~= false
end

local function SafeUnitCheck(unit)
    local ok, isUsable = pcall(function()
        if issecretvalue and issecretvalue(unit) then
            return false
        end
        if type(unit) ~= "string" or unit == "" then
            return false
        end
        if not UnitExists or not UnitIsPlayer then
            return false
        end
        return UnitExists(unit) == true and UnitIsPlayer(unit) == true
    end)

    return ok == true and isUsable == true
end

local function GetClassColor(unit)
    if not unit or not UnitIsPlayer or not UnitIsPlayer(unit) then return nil end

    local _, classFile = UnitClass(unit)
    if not classFile then return nil end

    local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    return colors and colors[classFile]
end

local function ColorTooltipName(tooltip, unit)
    if not tooltip or not unit then return end

    local color = GetClassColor(unit)
    if not color then return end

    local nameLine = _G[(tooltip:GetName() or "GameTooltip") .. "TextLeft1"]
    if nameLine and nameLine.SetTextColor then
        nameLine:SetTextColor(color.r or 1, color.g or 1, color.b or 1)
    end
end

local function BuildMountCache()
    if mountCacheBySpellID and mountCacheByName then return end

    mountCacheBySpellID = {}
    mountCacheByName = {}

    if not C_MountJournal or not C_MountJournal.GetMountIDs or not C_MountJournal.GetMountInfoByID then return end

    local okIDs, mountIDs = pcall(C_MountJournal.GetMountIDs)
    if not okIDs or type(mountIDs) ~= "table" then return end

    for _, mountID in ipairs(mountIDs) do
        local okInfo, name, spellID = pcall(C_MountJournal.GetMountInfoByID, mountID)
        if okInfo and name and name ~= "" then
            mountCacheByName[name:lower()] = name
            if spellID then
                mountCacheBySpellID[spellID] = name
            end
        end
    end
end

local function GetSpellName(spellID)
    if not spellID then return nil end

    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" and info.name and info.name ~= "" then
            return info.name
        end
    end

    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and name and name ~= "" then
            return name
        end
    end

    return nil
end

local function GetMountNameFromSpell(spellID)
    if not spellID then return nil end

    if C_MountJournal and C_MountJournal.GetMountFromSpell then
        local okMount, mountID = pcall(C_MountJournal.GetMountFromSpell, spellID)
        if okMount and mountID and C_MountJournal.GetMountInfoByID then
            local okInfo, name = pcall(C_MountJournal.GetMountInfoByID, mountID)
            if okInfo and name and name ~= "" then
                return name
            end
        end
    end

    BuildMountCache()

    if mountCacheBySpellID and mountCacheBySpellID[spellID] then
        return mountCacheBySpellID[spellID]
    end

    local spellName = GetSpellName(spellID)
    if spellName and mountCacheByName then
        return mountCacheByName[spellName:lower()]
    end

    return nil
end

local function GetMountNameFromAura(aura)
    if not aura then return nil end

    local spellID = aura.spellId or aura.spellID
    local mountName = GetMountNameFromSpell(spellID)
    if mountName then return mountName end

    local auraName = aura.name
    if auraName and auraName ~= "" then
        BuildMountCache()
        if mountCacheByName then
            return mountCacheByName[auraName:lower()]
        end
    end

    return nil
end

local function GetAuraData(unit, index)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, "HELPFUL")
        if ok then return aura end
    end

    if UnitAura then
        local name, _, _, _, _, _, _, _, _, spellID = UnitAura(unit, index, "HELPFUL")
        if name then
            return { name = name, spellId = spellID }
        end
    end

    return nil
end

local function FindMountFromForEachAura(unit)
    if not AuraUtil or not AuraUtil.ForEachAura then return nil end

    local found
    local ok = pcall(AuraUtil.ForEachAura, unit, "HELPFUL", nil, function(aura)
        found = GetMountNameFromAura(aura)
        return found ~= nil
    end, true)

    if ok and found then return found end
    return nil
end

local function FindMountFromIndexedAuras(unit)
    for index = 1, 160 do
        local aura = GetAuraData(unit, index)
        if not aura then break end

        local mountName = GetMountNameFromAura(aura)
        if mountName then
            return mountName
        end
    end

    return nil
end

local function GetMountName(unit)
    if not unit or not UnitIsPlayer or not UnitIsPlayer(unit) then return nil end

    -- Do not hard-gate on UnitIsMounted here. On some clients it only reports
    -- reliably for the player, while tooltip units still expose the mount aura.
    local mountName = FindMountFromForEachAura(unit)
    if mountName then return mountName end

    return FindMountFromIndexedAuras(unit)
end

local function GetMythicRating(unit)
    if not unit or not UnitIsPlayer or not UnitIsPlayer(unit) then return nil end
    if not C_PlayerInfo or not C_PlayerInfo.GetPlayerMythicPlusRatingSummary then return nil end

    local ok, summary = pcall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, unit)
    if not ok or type(summary) ~= "table" then return nil end

    local score = summary.currentSeasonScore or summary.mythicPlusRating or summary.rating
    score = tonumber(score)
    if not score or score <= 0 then return nil end

    return math.floor(score + 0.5)
end


local function NormalizePlayerName(name, realm)
    if type(name) ~= "string" or name == "" then return nil end

    local baseName, nameRealm = name:match("^([^%-]+)%-(.+)$")
    if baseName then
        name = baseName
        realm = nameRealm
    end

    if not realm or realm == "" then
        realm = GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName and GetRealmName() or nil
    end

    if realm then
        realm = tostring(realm):gsub("%s+", "")
    end

    if realm and realm ~= "" then
        return name:lower() .. "-" .. realm:lower()
    end

    return name:lower()
end

local function CacheGuildRoster()
    guildNoteCacheByName = {}

    if not IsInGuild or not IsInGuild() then return end
    if not GetNumGuildMembers or not GetGuildRosterInfo then return end

    local count = 0
    local okCount, numMembers = pcall(GetNumGuildMembers)
    if okCount then count = tonumber(numMembers) or 0 end

    for index = 1, count do
        local okInfo, name, _, _, _, _, _, note = pcall(GetGuildRosterInfo, index)
        if okInfo and name and note and note ~= "" then
            local key = NormalizePlayerName(name)
            if key then
                guildNoteCacheByName[key] = note
            end
        end
    end
end

local function RequestGuildRosterOnce()
    if guildRosterRequested then return end
    if not IsInGuild or not IsInGuild() then return end
    if GuildRoster then
        guildRosterRequested = true
        pcall(GuildRoster)
    end
end

local function GetGuildNoteByPlayerName(playerName)
    if not playerName or playerName == "" then return nil end
    if not IsInGuild or not IsInGuild() then return nil end

    if not guildNoteCacheByName then
        RequestGuildRosterOnce()
        CacheGuildRoster()
    end

    local key = NormalizePlayerName(playerName)
    local note = key and guildNoteCacheByName and guildNoteCacheByName[key]
    if note and note ~= "" then
        return note
    end

    return nil
end

function _G.BearMinimum_BearMinimum_GetGuildNoteByName(playerName)
    return GetGuildNoteByPlayerName(playerName)
end

local function GetGuildNote(unit)
    if not unit or not UnitIsPlayer or not UnitIsPlayer(unit) then return nil end
    if not IsInGuild or not IsInGuild() then return nil end
    if not UnitIsInMyGuild or not UnitIsInMyGuild(unit) then return nil end

    local name, realm = UnitName(unit)
    local fullName = name
    if realm and realm ~= "" then
        fullName = tostring(name or "") .. "-" .. tostring(realm)
    end
    return GetGuildNoteByPlayerName(fullName or name)
end

local function AddPlayerLines(tooltip, unit)
    if not tooltip or not unit then return end
    if not UnitIsPlayer or not UnitIsPlayer(unit) then return end

    local mountName = GetMountName(unit)
    if mountName then
        tooltip:AddLine("Mount: " .. mountName, 0.72, 0.88, 1.00, true)
    end

    local rating = GetMythicRating(unit)
    if rating then
        tooltip:AddLine("Mythic+ Rating: " .. tostring(rating), 1.00, 0.82, 0.00, true)
    end

    local guildNote = GetGuildNote(unit)
    if guildNote then
        tooltip:AddLine("Guild Note: " .. guildNote, 0.25, 1.00, 0.45, true)
    end
end

local function EnhanceTooltip(tooltip)
    if not BearMinimumEnabled() then return end
    if not tooltip or not tooltip.GetUnit then return end
    if tooltip._csTTTooltipEnhancing then return end

    tooltip._csTTTooltipEnhancing = true

    local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
    local usable = false
    if ok then
        usable = SafeUnitCheck(unit)
    end

    if usable then
        pcall(ColorTooltipName, tooltip, unit)
        pcall(AddPlayerLines, tooltip, unit)
        -- The owning tooltip lifecycle performs Show; do not re-enter it here.
    end

    tooltip._csTTTooltipEnhancing = false
end

function TooltipEnhancements:Enable()
    if hooked then return end
    hooked = true

    -- Do not hook TooltipDataProcessor here. On current Retail builds world-cursor
    -- tooltips can pass secret unit tokens through TooltipDataHandler, and any
    -- addon-side inspection of those values can taint/error.
    if GameTooltip and GameTooltip.HookScript and GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetUnit") then
        GameTooltip:HookScript("OnTooltipSetUnit", EnhanceTooltip)
    elseif hooksecurefunc and GameTooltip and GameTooltip.SetUnit then
        hooksecurefunc(GameTooltip, "SetUnit", function(tooltip)
            EnhanceTooltip(tooltip)
        end)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("GUILD_ROSTER_UPDATE")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        TooltipEnhancements:Enable()
        RequestGuildRosterOnce()
        CacheGuildRoster()
    elseif event == "GUILD_ROSTER_UPDATE" then
        CacheGuildRoster()
    end
end)
