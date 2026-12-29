-- single ownership decision for the legacy standalone combat-resurrection UI.
-- When the always-on Assisted Combat Viewer is enabled for a class with a native
-- battle resurrection, the HUD owns that presentation and the legacy tracker/mover
-- must remain hidden. No SavedVariables are changed and no polling is introduced.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Ownership = Runtime.CombatResurrectionOwnership or {}
Runtime.CombatResurrectionOwnership = Ownership

local HUD_FEATURE_KEY = "assistedCombatViewer"

local BATTLE_RES_CLASSES = {
    DRUID = true,
    DEATHKNIGHT = true,
    PALADIN = true,
    WARLOCK = true,
}

function Ownership:HUDOwnsBattleResPresentation()
    if type(BM_IsFeatureEnabled) ~= "function" then return false end

    local okEnabled, enabled = pcall(BM_IsFeatureEnabled, HUD_FEATURE_KEY)
    if not okEnabled or enabled ~= true then return false end

    if type(UnitClass) ~= "function" then return false end
    local okClass, _, classFile = pcall(UnitClass, "player")
    return okClass and BATTLE_RES_CLASSES[classFile] == true or false
end

function Ownership:GetDiagnosticState()
    local _, classFile
    if type(UnitClass) == "function" then
        _, classFile = UnitClass("player")
    end

    return {
        hudOwnsBattleResPresentation = self:HUDOwnsBattleResPresentation(),
        playerClass = classFile,
        eventDriven = true,
        idlePolling = false,
        savedTrackerSettingMutated = false,
    }
end
