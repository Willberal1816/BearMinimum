-- BearMinimum Dungeon Portal Data
-- BearMinimum-owned teleport data provider restored from the authorized migration snapshot.

BearMinimum = BearMinimum or {}

local Data = BearMinimum.DungeonPortalData or {}
BearMinimum.DungeonPortalData = Data

local HOME = _G.HOME or "Home"
local CLASS = _G.CLASS or "Class"
local RACIAL_TRAITS_TOOLTIP = _G.RACIAL_TRAITS_TOOLTIP or "Racial"
local GARRISON_LOCATION_TOOLTIP = _G.GARRISON_LOCATION_TOOLTIP or "Garrison"
local DELVE_LABEL = _G.DELVE_LABEL or "Delve"
local CHALLENGES = _G.CHALLENGES or "Mythic+ Season"
local FACTION_ALLIANCE = _G.FACTION_ALLIANCE or "Alliance"
local FACTION_HORDE = _G.FACTION_HORDE or "Horde"
local EXPANSION_NAME0 = _G.EXPANSION_NAME0 or "Classic"
local EXPANSION_NAME1 = _G.EXPANSION_NAME1 or "The Burning Crusade"
local EXPANSION_NAME2 = _G.EXPANSION_NAME2 or "Wrath of the Lich King"
local EXPANSION_NAME3 = _G.EXPANSION_NAME3 or "Cataclysm"
local EXPANSION_NAME4 = _G.EXPANSION_NAME4 or "Mists of Pandaria"
local EXPANSION_NAME5 = _G.EXPANSION_NAME5 or "Warlords of Draenor"
local EXPANSION_NAME6 = _G.EXPANSION_NAME6 or "Legion"
local EXPANSION_NAME7 = _G.EXPANSION_NAME7 or "Battle for Azeroth"
local EXPANSION_NAME8 = _G.EXPANSION_NAME8 or "Shadowlands"
local EXPANSION_NAME9 = _G.EXPANSION_NAME9 or "Dragonflight"
local EXPANSION_NAME10 = _G.EXPANSION_NAME10 or "The War Within"
local EXPANSION_NAME11 = _G.EXPANSION_NAME11 or "Midnight"
local FAVORITES = _G.FAVORITES or "Favorites"
local faction = select(2, UnitFactionGroup("player"))
local toyUsableCache = {}
local toyUsableCacheTime = {}
local TOY_USABLE_CACHE_TTL = 2
local RANDOM_HS_ID = 999999

local Teleports = BearMinimum.Teleports or {}
Data.portalCompendium = Teleports.portalCompendium or {}
Data.hearthstoneID = Teleports.hearthstoneID or Teleports.hearthstones or {}
Data.hearthstones = Data.hearthstoneID
Data.challengeMapID = Teleports.challengeMapID or {}

local hearthstoneID = Data.hearthstoneID
if type(hearthstoneID) ~= "table" or #hearthstoneID == 0 then
    hearthstoneID = {
        { isItem = true, icon = 134414, id = 6948, spellID = 8690 }, -- Default Hearthstone fallback.
    }
end
local runtimePortalCompendium

local function CopyTable(source, seen)
    if type(source) ~= "table" then return source end
    seen = seen or {}
    if seen[source] then return seen[source] end

    local copy = {}
    seen[source] = copy
    for key, value in pairs(source) do
        copy[CopyTable(key, seen)] = CopyTable(value, seen)
    end
    return copy
end

local function GetRuntimePortalCompendium()
    if runtimePortalCompendium then return runtimePortalCompendium end
    runtimePortalCompendium = CopyTable(Data.portalCompendium or {}) or {}
    Data.runtimePortalCompendium = runtimePortalCompendium
    return runtimePortalCompendium
end

local INCLUDE_CURRENT_SEASON = true

local function GetFeatureDB()
    local db = BM_DB and BM_DB()
    if not db then return {} end
    db.worldMapDungeonPortals = db.worldMapDungeonPortals or {}
    local featureDB = db.worldMapDungeonPortals
    if featureDB.showFavorites == nil then featureDB.showFavorites = true end
    return featureDB
end

local function FirstOwnedItemID(itemID)
    if type(itemID) == "table" then
        for _, id in ipairs(itemID) do
            if C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) > 0 then return id end
        end
        return itemID[1]
    end
    return itemID
end

local function IsSpellKnown(spellID)
    if not spellID or not C_SpellBook then return false end
    if C_SpellBook.IsSpellInSpellBook then
        local ok, known = pcall(C_SpellBook.IsSpellInSpellBook, spellID, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player, false)
        if ok then return known == true end
        ok, known = pcall(C_SpellBook.IsSpellInSpellBook, spellID)
        if ok then return known == true end
    end
    if C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player)
        if ok then return known == true end
    end
    return false
end

local function IsToyUsable(id)
    if not id then return false end
    local now = GetTime and GetTime() or 0
    if toyUsableCache[id] ~= nil and (now == 0 or ((now - (toyUsableCacheTime[id] or 0)) <= TOY_USABLE_CACHE_TTL)) then
        return toyUsableCache[id]
    end
    local usable = PlayerHasToy and PlayerHasToy(id) == true
    if usable and C_TooltipInfo and C_TooltipInfo.GetToyByItemID then
        local tipData = C_TooltipInfo.GetToyByItemID(id)
        local lines = tipData and tipData.lines
        if lines then
            for i = 1, #lines do
                local line = lines[i]
                if line and line.type == 23 then
                    local color = line.leftColor
                    usable = color and color.r == 1 and color.g == 1 and color.b == 1 or false
                    break
                end
            end
        end
    end
    toyUsableCache[id] = usable
    toyUsableCacheTime[id] = now
    return usable
end

function Data:InvalidateCaches()
    wipe(toyUsableCache)
    wipe(toyUsableCacheTime)
end

local function CheckEngineering()
    if not GetProfessions or not GetProfessionInfo then return false end
    for _, profIndex in ipairs({ GetProfessions() }) do
        if profIndex and profIndex > 0 then
            local _, _, _, _, _, _, skillLine = GetProfessionInfo(profIndex)
            if skillLine == 202 then return true end
        end
    end
    return false
end

local GNOMISH = 20219
local GOBLIN = 20222
local function GetEngineeringBranch()
    if not C_SpellBook then return false, false end
    local gnomish = IsSpellKnown(GNOMISH)
    local goblin = IsSpellKnown(GOBLIN)
    return gnomish, goblin
end

local function GetPlayerBasics()
    local _, classTag = UnitClass("player")
    local _, raceTag = UnitRace("player")
    local role = GetSpecializationRole and GetSpecialization() and GetSpecializationRole(GetSpecialization()) or nil
    return classTag, raceTag, role
end

local function CachedMapName(id)
    if not id then return nil end
    local db = GetFeatureDB()
    db.nameCache = db.nameCache or {}
    local key = tostring(id)
    if db.nameCache[key] and db.nameCache[key] ~= "" then return db.nameCache[key] end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    local name = info and info.name
    if name and name ~= "" then db.nameCache[key] = name end
    return name
end

local function ResolveDisplayText(data)
    if not data then return "" end
    if type(data.modern) == "string" and data.modern ~= "" then return data.modern end
    if type(data.zoneID) == "number" then
        local n = CachedMapName(data.zoneID)
        if n and n ~= "" then return n end
    end
    if type(data.mapID) == "table" then
        for _, v in pairs(data.mapID) do
            if type(v) == "table" and type(v.zoneID) == "number" then
                local n = CachedMapName(v.zoneID)
                if n and n ~= "" then return n end
            end
        end
    end
    return data.text or "Portal"
end

local function GetIcon(data, spellID, itemID)
    if data.icon or data.iconID then return data.icon or data.iconID end
    if data.isItem and itemID and C_Item and C_Item.GetItemInfoInstant then
        local _, _, icon = C_Item.GetItemInfoInstant(itemID)
        if icon then return icon end
    elseif data.isToy and data.toyID and C_ToyBox and C_ToyBox.GetToyInfo then
        local _, _, icon = C_ToyBox.GetToyInfo(data.toyID)
        if icon then return icon end
    elseif spellID and C_Spell and C_Spell.GetSpellInfo then
        local si = C_Spell.GetSpellInfo(spellID)
        if si and si.iconID then return si.iconID end
    end
    return 136243
end

local function AddMapIDAlias(target, mapID, cId)
    if type(mapID) == "number" and mapID > 0 then
        target[mapID] = cId
    elseif type(mapID) == "table" then
        if type(mapID.mapID) == "number" and mapID.mapID > 0 then
            target[mapID.mapID] = cId
        else
            for _, value in pairs(mapID) do AddMapIDAlias(target, value, cId) end
        end
    end
end

local function PassesBasicFilters(data, playerMapID, parentMapID, classTag, raceTag, hasEngineering, hasGnomish, hasGoblin, timerunnerID)
    if data.isGnomish and not hasGnomish then return false end
    if data.isGoblin and not hasGoblin then return false end
    if data.faction and data.faction ~= faction then return false end
    if data.isEngineering and not hasEngineering then return false end
    if data.isClassTP and classTag ~= data.isClassTP then return false end
    if data.isRaceTP and raceTag ~= data.isRaceTP then return false end
    if data.isMagePortal and classTag ~= "MAGE" then return false end
    if data.timerunnerID and data.timerunnerID ~= timerunnerID then return false end
    if data.map then
        if type(data.map) == "number" and data.map ~= playerMapID and data.map ~= parentMapID then return false end
        if type(data.map) == "table" and not data.map[playerMapID] and not data.map[parentMapID] then return false end
    end
    return true
end

local function EntryKnown(data, spellID, itemID, hasEngineering, specOk)
    if data.isItem then
        local id = itemID or FirstOwnedItemID(data.itemID)
        return id and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) > 0 or false
    end
    if data.isToy or data.isHearthstone then
        return data.toyID and IsToyUsable(data.toyID) or false
    end
    if data.toyID and hasEngineering and specOk then return IsToyUsable(data.toyID) end
    return IsSpellKnown(spellID)
end

local function InsertEntry(list, spellID, data, itemID, known, favorite)
    table.insert(list, {
        spellID = spellID,
        text = ResolveDisplayText(data),
        iconID = GetIcon(data, spellID, itemID),
        isKnown = known,
        isToy = data.isToy or false,
        toyID = data.toyID or false,
        isItem = data.isItem or false,
        itemID = itemID or data.itemID or false,
        isClassTP = data.isClassTP or false,
        isMagePortal = data.isMagePortal or false,
        equipSlot = data.equipSlot,
        isFavorite = favorite == true,
        locID = data.locID,
        x = data.x,
        y = data.y,
    })
end

function Data:SetRandomHearthstone()
    local portalCompendium = GetRuntimePortalCompendium()
    local home = portalCompendium[9999]
    if not home then
        home = { headline = HOME, spells = {} }
        portalCompendium[9999] = home
    end
    home.spells = home.spells or {}
    home.ignoreTimerunner = true

    local chosen
    for _, hs in ipairs(hearthstoneID) do
        if hs.isItem and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(hs.id) > 0 then
            chosen = hs
            break
        elseif hs.isToy and IsToyUsable(hs.id) then
            chosen = hs
            break
        end
    end
    chosen = chosen or hearthstoneID[1]
    home.spells[RANDOM_HS_ID] = {
        text = "HS",
        isItem = chosen.isItem or false,
        itemID = chosen.id,
        isToy = chosen.isToy or false,
        toyID = chosen.id,
        isHearthstone = true,
        icon = chosen.icon,
    }
end

local function SortEntries(list)
    table.sort(list, function(a, b)
        local at, bt = a.text or "", b.text or ""
        if at ~= bt then return at < bt end
        if (a.isClassTP and true or false) ~= (b.isClassTP and true or false) then return a.isClassTP and true or false end
        if (a.isMagePortal and true or false) ~= (b.isMagePortal and true or false) then return not a.isMagePortal end
        return (a.spellID or 0) < (b.spellID or 0)
    end)
end

function Data:BuildTeleportCompendiumSections()
    self:SetRandomHearthstone()
    local featureDB = GetFeatureDB()
    local classTag, raceTag = GetPlayerBasics()
    local hasEngineering = CheckEngineering()
    local hasGnomish, hasGoblin = false, false
    if hasEngineering then hasGnomish, hasGoblin = GetEngineeringBranch() end
    local playerMapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local parentMapID
    local mapInfo = playerMapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(playerMapID)
    if mapInfo and mapInfo.parentMapID then parentMapID = mapInfo.parentMapID end
    local timerunnerID = _G.PlayerGetTimerunningSeasonID and _G.PlayerGetTimerunningSeasonID() or nil
    local favorites = featureDB.favorites or {}

    local working = {}
    local favoriteSpells = {}
    for key, section in pairs(GetRuntimePortalCompendium() or {}) do
        if (timerunnerID ~= nil and timerunnerID == section.timerunner) or timerunnerID == nil or section.ignoreTimerunner then
            local newSpells = {}
            for spellID, data in pairs(section.spells or {}) do
                if favorites[spellID] and featureDB.showFavorites then
                    favoriteSpells[spellID] = data
                else
                    newSpells[spellID] = data
                end
            end
            working[key] = { headline = section.headline, spells = newSpells }
        end
    end
    if next(favoriteSpells) then working[10000] = { headline = FAVORITES, spells = favoriteSpells } end
    if working[10] then
        working[9999] = working[9999] or { headline = HOME, spells = {} }
        for spellID, data in pairs(working[10].spells or {}) do
            working[9999].spells[spellID] = working[9999].spells[spellID] or data
        end
        working[10] = nil
    end

    local order = {}
    for key in pairs(working) do table.insert(order, key) end
    table.sort(order, function(a, b) return a > b end)

    local out = {}
    for _, key in ipairs(order) do
        local section = working[key]
        local list = {}
        for spellID, data in pairs(section.spells or {}) do
            local specOk = not ((data.isGnomish and not hasGnomish) or (data.isGoblin and not hasGoblin))
            if PassesBasicFilters(data, playerMapID, parentMapID, classTag, raceTag, hasEngineering, hasGnomish, hasGoblin, timerunnerID) then
                if data.isItem and type(data.itemID) == "table" then
                    local ids = data.itemID
                    if data.classItemID and classTag then ids = data.classItemID[classTag] and { data.classItemID[classTag] } or {} end
                    for _, itemID in ipairs(ids) do
                        local known = EntryKnown(data, spellID, itemID, hasEngineering, specOk)
                        if known then
                            InsertEntry(list, spellID, data, itemID, known, favorites[spellID])
                        end
                    end
                else
                    local itemID = data.isItem and FirstOwnedItemID(data.itemID) or nil
                    local known = EntryKnown(data, spellID, itemID, hasEngineering, specOk)
                    if known then
                        InsertEntry(list, spellID, data, itemID, known, favorites[spellID])
                    end
                end
            end
        end
        SortEntries(list)
        if #list > 0 then table.insert(out, { title = section.headline or "Portals", items = list }) end
    end
    return out
end

function Data:BuildCurrentSeasonTeleportSection()
    local active = {}
    if C_ChallengeMode and C_ChallengeMode.GetMapTable then
        for _, id in ipairs(C_ChallengeMode.GetMapTable() or {}) do active[id] = true end
    end
    if not next(active) then return nil end
    local all = self:BuildTeleportCompendiumSections()
    local list = {}
    for _, section in ipairs(all) do
        for _, entry in ipairs(section.items or {}) do
            local source = nil
            for _, compSection in pairs(GetRuntimePortalCompendium() or {}) do
                source = compSection.spells and compSection.spells[entry.spellID]
                if source then break end
            end
            if source and source.cId then
                for cid in pairs(source.cId) do
                    if active[cid] then table.insert(list, entry) break end
                end
            end
        end
    end
    SortEntries(list)
    return { title = CHALLENGES, items = list }
end

local function Provider()
    local sections = {}
    local db = GetFeatureDB()
    local compendiumSections = Data:BuildTeleportCompendiumSections()
    local favoriteSections = {}
    local otherSections = {}

    for _, section in ipairs(compendiumSections) do
        if section and section.title == FAVORITES then
            favoriteSections[#favoriteSections + 1] = section
        else
            otherSections[#otherSections + 1] = section
        end
    end

    -- Favorites should always be the first visible category in the Teleports panel.
    for _, section in ipairs(favoriteSections) do
        table.insert(sections, section)
    end

    if INCLUDE_CURRENT_SEASON then
        local season = Data:BuildCurrentSeasonTeleportSection()
        if season and season.items and #season.items > 0 then table.insert(sections, season) end
    end

    for _, section in ipairs(otherSections) do
        table.insert(sections, section)
    end
    return sections
end

if CSTT_RegisterDungeonPortalSectionsProvider then
    CSTT_RegisterDungeonPortalSectionsProvider(Provider)
else
    C_Timer.After(1, function()
        if CSTT_RegisterDungeonPortalSectionsProvider then CSTT_RegisterDungeonPortalSectionsProvider(Provider) end
    end)
end
