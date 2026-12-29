-- HideHelpTips.lua: globally suppress Blizzard yellow HelpTip callout boxes (taint-safe).
local function SuppressHelpTips()
    if HelpTip and HelpTip.framePool then
        pcall(HelpTip.framePool.ReleaseAll, HelpTip.framePool)
    end
end

if HelpTip then
    hooksecurefunc(HelpTip, "Show", function(self)
        if self and self.framePool then
            pcall(self.framePool.ReleaseAll, self.framePool)
        end
    end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(_, _, isInitialLogin, isReloadingUi)
    if isInitialLogin or isReloadingUi then SuppressHelpTips() end
end)
