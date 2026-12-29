-- keep the automatic Dungeon Finder role-check flow visually silent.
-- LFG.lua remains the functional owner for role selection and automatic acceptance.
-- This presentation shim makes the Blizzard role-check popup transparent during
-- that short automatic path, then restores it promptly if automation does not
-- complete so the native manual fallback is never stranded or hidden.

local FEATURE_KEY = "lfg"
local FALLBACK_RESTORE_SECONDS = 0.25

local function IsOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function RestorePopup()
    local popup = LFDRoleCheckPopup
    if popup and popup.SetAlpha then
        popup:SetAlpha(1)
    end
end

local function SuppressAutomaticRoleCheckFlash()
    if not IsOn() then
        RestorePopup()
        return
    end

    local popup = LFDRoleCheckPopup
    if not popup or not popup.SetAlpha then return end

    -- Do not hide the frame: LFG.lua's existing automatic accept path still needs
    -- Blizzard's live role-check controls to remain shown/usable internally.
    popup:SetAlpha(0)

    if C_Timer and C_Timer.After then
        C_Timer.After(FALLBACK_RESTORE_SECONDS, function()
            -- Successful automatic acceptance has already hidden the popup. If it
            -- did not complete, restore native visibility so the player can act.
            RestorePopup()
        end)
    else
        RestorePopup()
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("LFG_ROLE_CHECK_SHOW")
eventFrame:RegisterEvent("LFG_ROLE_CHECK_HIDE")
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "LFG_ROLE_CHECK_SHOW" then
        SuppressAutomaticRoleCheckFlash()
    elseif event == "LFG_ROLE_CHECK_HIDE" then
        RestorePopup()
    end
end)
