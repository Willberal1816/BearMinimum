-- BearMinimum TT-046: character-safe Druid combat-mount preload selection.
-- MountActions intentionally preloads a skyriding mount for special encounter
-- flight windows where normal location usability can be false. Preserve that
-- behavior while excluding mounts whose Blizzard usability error explicitly
-- requires a different player class.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local MountActions = BearMinimum.MountActions
if not MountActions or type(MountActions.GetRandomSkyridingMountSpell) ~= "function" then return end

local originalGetRandomSkyridingMountSpell = MountActions.GetRandomSkyridingMountSpell
local FLYING_MOUNT_TYPES = {
    [247] = true,
    [248] = true,
    [398] = true,
    [407] = true,
    [424] = true,
    [402] = true,
}

local function ErrorRequiresDifferentClass(errorText, playerClass)
    if type(errorText) ~= "string" or errorText == "" or not playerClass then return false end

    local classTables = {
        _G.LOCALIZED_CLASS_NAMES_MALE,
        _G.LOCALIZED_CLASS_NAMES_FEMALE,
    }
    for _, classNames in ipairs(classTables) do
        if type(classNames) == "table" then
            for classTag, localizedName in pairs(classNames) do
                if classTag ~= playerClass and type(localizedName) == "string" and localizedName ~= ""
                    and errorText:find(localizedName, 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

local function IsCurrentCharacterClassSafe(entry, playerClass)
    if not entry or not entry.mountID then return false end
    if not C_MountJournal or not C_MountJournal.GetMountUsabilityByID then return true end

    -- Ignore only Blizzard's indoor check here. Other location/encounter errors
    -- are allowed because this path exists specifically to preload a secure
    -- macro before special encounter flight becomes available.
    local _, useError = C_MountJournal.GetMountUsabilityByID(entry.mountID, false)
    return not ErrorRequiresDifferentClass(useError, playerClass)
end

function MountActions:GetRandomSkyridingMountSpell(requireUsable)
    if requireUsable == true then
        return originalGetRandomSkyridingMountSpell(self, true)
    end

    if self.randomMountDirty or not self.randomMountCache or self.randomMountCacheMode ~= "all" then
        self.randomMountCache = self:BuildRandomMountCache(true)
        self.randomMountCacheMode = "all"
        self.randomMountDirty = false
    end

    local list = self.randomMountCache
    if not list or #list == 0 then return nil end

    local playerClass = select(2, UnitClass("player"))
    local count = 0
    local chosen
    for i = 1, #list do
        local entry = list[i]
        if entry and FLYING_MOUNT_TYPES[entry.mountTypeID] and not entry.isSteadyFlight
            and IsCurrentCharacterClassSafe(entry, playerClass) then
            count = count + 1
            if math.random(count) == 1 then chosen = entry.spellID end
        end
    end
    return chosen
end
