BearMinimum = BearMinimum or {}
BearMinimum.Nameplates = BearMinimum.Nameplates or {}

local Nameplates = BearMinimum.Nameplates

function Nameplates.IsEnabled()
    local db = Nameplates.GetDB and Nameplates.GetDB()
    return not db or db.enabled ~= false
end

function Nameplates.SetEnabled(enabled)
    local db = Nameplates.GetDB and Nameplates.GetDB()
    if db then db.enabled = enabled == true end
    if enabled then
        if Nameplates.Init then Nameplates.Init() end
        if Nameplates.RefreshAll then Nameplates.RefreshAll() end
    end
    if BearMinimum_RefreshNameplatesOptions then BearMinimum_RefreshNameplatesOptions() end
end

local function BuildNameplatesInline(parent)
    if Nameplates.BuildInlineOptions then
        return Nameplates.BuildInlineOptions(parent)
    end
    return 0
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    if Nameplates.InitDB then Nameplates.InitDB() end
    if Nameplates.Init then Nameplates.Init() end

    Nameplates.name = "Nameplates"
    Nameplates.description = "BearMinimum user interface nameplate options."
    Nameplates.icon = "Interface\\Icons\\INV_Misc_Eye_01"

    if BM_RegisterBaselineInfo then
        BM_RegisterBaselineInfo("uiNameplates", {
            name = "",
            category = "Nameplates",
            displayOrder = 40,
            description = "",
            badge = false,
            noBackground = true,
            optionText = "Added Icon above mobs required for Quests Elite Anchor on Mobs Double Arrow Brackets on Target Nameplate Focus Focus healthbar texture Solid Slash Double Slash Chevron Segmented Focus marker Mob Colors Boss Mini-boss Caster Melee Neutral Trivial Tank mode Threat warning Threat lost Apply Refresh",
            buildOptions = BuildNameplatesInline,
        })
    end
end)

-- mount-hunt nameplate visibility, independent of diagnostic UI.
-- Only player map IDs 249 (Cataclysm Uldum) and 1355 (Nazjatar) opt in.
do
    local visibilityFrame = CreateFrame("Frame")
    local function readable(value)
        return type(issecretvalue) ~= "function" or not issecretvalue(value)
    end

    local function applyVisibility(self)
        if type(BM_IsEnabled) == "function" and not BM_IsEnabled() then
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        if type(InCombatLockdown) ~= "function" then return end
        local combatOK, locked = pcall(InCombatLockdown)
        if not combatOK or not readable(locked) or type(locked) ~= "boolean" then return end
        if locked then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if not C_Map or type(C_Map.GetBestMapForUnit) ~= "function" or not C_CVar
            or type(C_CVar.GetCVarBool) ~= "function" or type(C_CVar.SetCVar) ~= "function" then return end
        local mapOK, mapID = pcall(C_Map.GetBestMapForUnit, "player")
        if not mapOK or not readable(mapID) or type(mapID) ~= "number" then return end
        local huntZone = mapID == 249 or mapID == 1355

        local function setIfChanged(name, desired)
            local ok, current = pcall(C_CVar.GetCVarBool, name)
            if ok and readable(current) and type(current) == "boolean" and current ~= desired then
                pcall(C_CVar.SetCVar, name, desired and "1" or "0")
            end
        end

        if huntZone then
            setIfChanged("nameplateShowAll", true)
            setIfChanged("nameplateShowEnemies", true)
        end
        setIfChanged("nameplateShowFriendlyNpcs", huntZone)
    end

    visibilityFrame:RegisterEvent("PLAYER_LOGIN")
    visibilityFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    visibilityFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    visibilityFrame:RegisterEvent("ZONE_CHANGED")
    visibilityFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
    visibilityFrame:SetScript("OnEvent", applyVisibility)
end
