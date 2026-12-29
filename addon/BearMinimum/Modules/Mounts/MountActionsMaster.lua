-- BearMinimum: BearMinimum Mount Actions master lifecycle
-- Mount Actions has no individual option; it follows the BearMinimum master only.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local MountActions = BearMinimum.MountActions
if not MountActions then return end

local originalPrepareActionButton = MountActions.PrepareActionButton

function MountActions:PrepareActionButton(btn)
    if BM_IsEnabled and not BM_IsEnabled() then return end
    return originalPrepareActionButton(self, btn)
end

function MountActions:Init()
    if BM_IsEnabled and not BM_IsEnabled() then return end
    if InCombatLockdown and InCombatLockdown() then
        self.pendingMasterRefresh = true
        return
    end

    local firstInitialization = not self.initialized
    self.initialized = true
    self.pendingMasterRefresh = nil
    self:UpdateVariables()

    if firstInitialization then self:MarkRandomCacheDirty() end

    self:EnsureButton("BearMinimumRandomMountButton", "random")
    self:EnsureButton("BearMinimumRepairMountButton", "repair")
    self:EnsureButton("BearMinimumAuctionMountButton", "ah")
end

function MountActions:RefreshMasterState()
    if InCombatLockdown and InCombatLockdown() then
        self.pendingMasterRefresh = true
        return
    end

    self.pendingMasterRefresh = nil
    if BM_IsEnabled and BM_IsEnabled() then
        self:Enable()
    else
        self:Disable()
    end
end

if hooksecurefunc and BM_SetEnabled then
    hooksecurefunc("BM_SetEnabled", function()
        MountActions:RefreshMasterState()
    end)
end

local lifecycleFrame = CreateFrame("Frame")
lifecycleFrame:RegisterEvent("PLAYER_LOGIN")
lifecycleFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
lifecycleFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not MountActions.pendingMasterRefresh then return end
    MountActions:RefreshMasterState()
end)
