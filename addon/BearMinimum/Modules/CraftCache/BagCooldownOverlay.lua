BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local eventFrame = CreateFrame("Frame")
local managedTiles = setmetatable({}, { __mode = "k" })
local hookedPanel
local syncPending = false

local function ClearCooldown(cooldown)
    if not cooldown then return end
    if cooldown.Clear then
        cooldown:Clear()
    elseif cooldown.SetCooldown then
        cooldown:SetCooldown(0, 0)
    end
    cooldown:Hide()
end

local function EnsureCooldown(tile)
    if not tile then return nil end
    local cooldown = tile.CraftCacheBagCooldown
    if cooldown then return cooldown end

    cooldown = CreateFrame("Cooldown", nil, tile, "CooldownFrameTemplate")
    cooldown:SetSize(36, 36)
    cooldown:SetPoint("CENTER", tile, "CENTER", 0, 0)
    cooldown:SetFrameLevel((tile:GetFrameLevel() or 0) + 8)
    cooldown:EnableMouse(false)
    if cooldown.SetDrawEdge then cooldown:SetDrawEdge(true) end
    if cooldown.SetDrawSwipe then cooldown:SetDrawSwipe(true) end
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(false) end
    cooldown:Hide()

    tile.CraftCacheBagCooldown = cooldown
    managedTiles[tile] = true
    return cooldown
end

local function ReadBagSlot(tile)
    if not tile or type(tile.GetAttribute) ~= "function" then return nil, nil end
    local okBag, bag = pcall(tile.GetAttribute, tile, "bag")
    local okSlot, slot = pcall(tile.GetAttribute, tile, "slot")
    bag = okBag and tonumber(bag) or nil
    slot = okSlot and tonumber(slot) or nil
    if bag == nil or slot == nil then return nil, nil end
    return bag, slot
end

local function RefreshTileCooldown(tile)
    local bag, slot = ReadBagSlot(tile)
    if bag == nil or slot == nil then return false end

    local cooldown = EnsureCooldown(tile)
    if not cooldown then return true end

    if not C_Container or type(C_Container.GetContainerItemCooldown) ~= "function" then
        ClearCooldown(cooldown)
        return true
    end

    local ok, startTime, duration, enabled, modRate = pcall(C_Container.GetContainerItemCooldown, bag, slot)
    startTime = ok and tonumber(startTime) or 0
    duration = ok and tonumber(duration) or 0
    modRate = ok and tonumber(modRate) or 1
    if not ok or duration <= 0 or enabled == false or enabled == 0 then
        ClearCooldown(cooldown)
        return true
    end

    if cooldown.SetCooldown then
        cooldown:SetCooldown(startTime or 0, duration, modRate and modRate > 0 and modRate or 1)
        cooldown:Show()
    else
        ClearCooldown(cooldown)
    end
    return true
end

local function ScanFrame(frame)
    if not frame then return end
    RefreshTileCooldown(frame)
    if type(frame.GetChildren) ~= "function" then return end
    local children = { frame:GetChildren() }
    for _, child in ipairs(children) do
        ScanFrame(child)
    end
end

local function RefreshManagedTiles()
    for tile in pairs(managedTiles) do
        if tile and tile.IsShown and tile:IsShown() then
            RefreshTileCooldown(tile)
        elseif tile and tile.CraftCacheBagCooldown then
            ClearCooldown(tile.CraftCacheBagCooldown)
        end
    end
end

local function ScheduleSync()
    if syncPending then return end
    syncPending = true

    local function RunSync()
        syncPending = false
        local panel = CCACHE_GetBearMinimumPanel and CCACHE_GetBearMinimumPanel() or nil
        if not panel then
            RefreshManagedTiles()
            return
        end

        if hookedPanel ~= panel then
            hookedPanel = panel
            if panel.HookScript then panel:HookScript("OnShow", ScheduleSync) end
            if hooksecurefunc and type(panel.CraftCacheRefresh) == "function" then
                hooksecurefunc(panel, "CraftCacheRefresh", ScheduleSync)
            end
        end

        if panel.IsShown and panel:IsShown() then ScanFrame(panel) end
        RefreshManagedTiles()
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, RunSync)
    else
        RunSync()
    end
end

if hooksecurefunc then
    if type(CCACHE_ShowBearMinimumPanel) == "function" then hooksecurefunc("CCACHE_ShowBearMinimumPanel", ScheduleSync) end
    if type(CCACHE_RefreshOpenPanel) == "function" then hooksecurefunc("CCACHE_RefreshOpenPanel", ScheduleSync) end
    if type(BearMinimum_CraftCache_Open) == "function" then hooksecurefunc("BearMinimum_CraftCache_Open", ScheduleSync) end
end

eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_COOLDOWN")
eventFrame:SetScript("OnEvent", ScheduleSync)
