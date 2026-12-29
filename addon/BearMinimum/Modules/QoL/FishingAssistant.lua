-- FishingAssistant.lua: lightweight one-button fishing (Oversized Bobber, random bobber toy, cast, retrieve).
local TT = BearMinimum
local OVS = 202207
local COSMETICS = {142528,142529,142530,142531,142532,143662,147307,147308,147309,147310,147311,180993,237345,237346,237347}
local FISH_SPELL = 131474
local BINDING_COMMAND = "CLICK BearMinimumFishingAction:LeftButton"

local owner, action
local channeling = false

local function Plain(v)
    if (issecretvalue and issecretvalue(v)) or (canaccessvalue and not canaccessvalue(v)) then return nil end
    return v
end
local function Number(v)
    v = Plain(v)
    return type(v) == "number" and v or nil
end
local function Enabled()
    return not BM_IsEnabled or BM_IsEnabled()
end
local function Combat()
    return InCombatLockdown and InCombatLockdown()
end
local function Owned(id)
    return PlayerHasToy and Plain(PlayerHasToy(id)) == true
end
local function ToyUsable(id)
    if not Owned(id) then return false end
    if C_ToyBox and C_ToyBox.IsToyUsable then
        local ok, usable = pcall(C_ToyBox.IsToyUsable, id)
        if ok and Plain(usable) == false then return false end
    end
    if C_Item and C_Item.GetItemCooldown then
        local ok, start, duration = pcall(C_Item.GetItemCooldown, id)
        start, duration = Number(start), Number(duration)
        if ok and start and duration and start > 0 and duration > 1.5 then
            return false
        end
    end
    return true
end
local function AuraFor(id)
    if not C_UnitAuras or not C_UnitAuras.GetPlayerAuraBySpellID then return false end
    local spell
    if C_Item and C_Item.GetItemSpell then
        local _, s = C_Item.GetItemSpell(id)
        spell = Number(s)
    end
    local fallback = id == OVS and 397827 or id == 142529 and 231319 or nil
    local function read(s)
        if not s then return false end
        local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, s)
        if not ok or (issecretvalue and issecretvalue(a)) then return false end
        return a ~= nil
    end
    return read(spell) or (fallback ~= spell and read(fallback)) or false
end
local function AnyCosmeticActive()
    for _, id in ipairs(COSMETICS) do
        if AuraFor(id) then return true end
    end
    return false
end
local function PickRandomCosmetic()
    local pool = {}
    for _, id in ipairs(COSMETICS) do
        if ToyUsable(id) then pool[#pool + 1] = id end
    end
    if #pool == 0 then return nil end
    return pool[math.random(#pool)]
end
local function AssignedKeys()
    local keys = {}
    if GetBindingKey then
        local k1, k2 = GetBindingKey(BINDING_COMMAND)
        if k1 and k1 ~= "" then keys[#keys + 1] = k1 end
        if k2 and k2 ~= "" and k2 ~= k1 then keys[#keys + 1] = k2 end
    end
    return keys
end
local function ClearRetrieveBinding()
    if owner and not Combat() and ClearOverrideBindings then
        pcall(ClearOverrideBindings, owner)
    end
end
local function SetRetrieveBinding()
    if not owner or Combat() or not Enabled() or not SetOverrideBinding then return end
    ClearRetrieveBinding()
    for _, key in ipairs(AssignedKeys()) do
        pcall(SetOverrideBinding, owner, true, key, "INTERACTTARGET")
    end
end
local function Prepare(self)
    if Combat() or not self then return end
    self:SetAttribute("type", nil)
    self:SetAttribute("toy", nil)
    self:SetAttribute("spell", nil)
    self:SetAttribute("item", nil)
    if not Enabled() then return end

    if not AuraFor(OVS) and ToyUsable(OVS) then
        self:SetAttribute("type", "toy")
        self:SetAttribute("toy", OVS)
        return
    end
    if not AnyCosmeticActive() then
        local toyID = PickRandomCosmetic()
        if toyID then
            self:SetAttribute("type", "toy")
            self:SetAttribute("toy", toyID)
            return
        end
    end
    self:SetAttribute("type", "spell")
    self:SetAttribute("spell", FISH_SPELL)
end
local function Initialize()
    if action or Combat() then return end
    owner = CreateFrame("Frame", "BearMinimumFishingBindingOwner", UIParent, "SecureHandlerStateTemplate")
    action = CreateFrame("Button", "BearMinimumFishingAction", UIParent, "SecureActionButtonTemplate")
    action:RegisterForClicks("AnyUp", "AnyDown")
    action:SetScript("PreClick", Prepare)
    action:Hide()
    owner:SetFrameRef("fishingAction", action)
    owner:SetAttribute("_onstate-combat", [[ if newstate=="combat" then self:ClearBindings(); local b=self:GetFrameRef("fishingAction"); if b then b:SetAttribute("type",nil); b:SetAttribute("toy",nil); b:SetAttribute("spell",nil); b:SetAttribute("item",nil); b:Hide() end end ]])
    RegisterStateDriver(owner, "combat", "[combat] combat; nocombat")
end
function TT.ToggleFishingAssistant()
    -- Dock removed; one-button fishing works directly via your Fishing Assistant keybind.
    if TT and TT.Print then
        TT.Print("Fishing Assistant is one-button only now (Oversized Bobber -> random bobber -> Fishing -> retrieve).")
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
ev:SetScript("OnEvent", function(_, event, _, _, spellID)
    if event == "PLAYER_LOGIN" then
        Initialize()
        return
    end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_LOGOUT" then
        channeling = false
        ClearRetrieveBinding()
        return
    end
    if event == "UNIT_SPELLCAST_CHANNEL_START" and Number(spellID) == FISH_SPELL then
        channeling = true
        SetRetrieveBinding()
        return
    end
    if event == "UNIT_SPELLCAST_CHANNEL_STOP" and channeling then
        channeling = false
        ClearRetrieveBinding()
    end
end)
