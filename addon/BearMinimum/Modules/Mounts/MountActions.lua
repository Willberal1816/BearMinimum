-- BearMinimum: BearMinimum Mount Actions
-- Keybindable random, repair, and auction-house mount helpers.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local BearMinimum = BearMinimum
local MountActions = BearMinimum.MountActions or {}
BearMinimum.MountActions = MountActions

MountActions.title = "Mount Actions"
MountActions.description = "Adds keybindable random, repair, and auction-house mount actions."
MountActions.defaultEnabled = true
MountActions.initialized = MountActions.initialized or false

_G.BINDING_NAME_CLICK_BearMinimumRandomMountButton = "Random Mount"
_G.BINDING_NAME_CLICK_BearMinimumRepairMountButton = "Repair Mount"
_G.BINDING_NAME_CLICK_BearMinimumAuctionMountButton = "Auction House Mount"
_G["BINDING_NAME_CLICK BearMinimumRandomMountButton:LeftButton"] = "Random Mount"
_G["BINDING_NAME_CLICK BearMinimumRepairMountButton:LeftButton"] = "Repair Mount"
_G["BINDING_NAME_CLICK BearMinimumAuctionMountButton:LeftButton"] = "Auction House Mount"

local issecretvalue = _G.issecretvalue

local function GetMountActionsDB()
    local db = BM_DB and BM_DB()
    if not db then return nil end

    db.mountActions = db.mountActions or {}
    local madb = db.mountActions

    madb.randomMountUseAll = true

    return madb
end

function MountActions:GetDB()
    return GetMountActionsDB() or {}
end

function MountActions:UpdateVariables()
    self.variables = self.variables or {}
    self.variables.unitClass = select(2, UnitClass("player"))
    self.variables.unitRace = select(2, UnitRace("player"))
    return self.variables
end

local addon = setmetatable({}, {
    __index = function(_, key)
        if key == "db" then return MountActions:GetDB() end
        if key == "variables" then return MountActions:UpdateVariables() end
        return nil
    end,
})

local MAGIC_BROOM_ITEM_ID = 37011

local function hasMagicBroom()
    -- C_Container.GetItemCount is not a Retail API; use the supported item count.
    local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(MAGIC_BROOM_ITEM_ID, false, false, false)
    if count == nil and GetItemCount then count = GetItemCount(MAGIC_BROOM_ITEM_ID) end
    return type(count) == "number" and count > 0
end

local RANDOM_FAVORITE_SPELL_ID = 150544
local GHOST_WOLF_SPELL_ID = 2645
local SOAR_SPELL_ID = 369536
local HOVER_SPELL_ID = 358267
local REPAIR_MOUNT_SPELLS = { 457485, 122708, 61425, 61447 }
local AH_MOUNT_SPELLS = { 264058, 465235 }
local MOUNT_TYPE_CATEGORIES = {
	water = { 231, 254, 232, 407 },
	flying = { 247, 248, 398, 407, 424, 402 },
	ground = { 230, 241, 269, 284, 408, 412, 231 },
}
local MOUNT_TYPE_KNOWN = {}
for _, ids in pairs(MOUNT_TYPE_CATEGORIES) do
	for _, id in ipairs(ids) do
		MOUNT_TYPE_KNOWN[id] = true
	end
end

local SPECIAL_FLIGHT_AURA_IDS = {
	[424655] = true, -- Tindral Sageswift special-flight aura.
	[1235303] = true, -- Dimensius Harbinger's Embrace; best-supported flight-window signal.
}

local function hasSpecialFlightAura()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return false end
	if not C_UnitAuras or not C_UnitAuras.GetUnitAuras then return false end
	for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
		local auras = C_UnitAuras.GetUnitAuras("player", filter)
		if type(auras) == "table" then
			for i = 1, #auras do
				local spellID = auras[i] and auras[i].spellId
				if issecretvalue and issecretvalue(spellID) then spellID = nil end
				if spellID and SPECIAL_FLIGHT_AURA_IDS[spellID] then return true end
			end
		end
	end
	return false
end

local function isFlyableArea()
	local isFlyable = _G.IsFlyableArea
	if isFlyable and isFlyable() then return true end
	local isAdvanced = _G.IsAdvancedFlyableArea
	if isAdvanced and isAdvanced() then return true end
	return hasSpecialFlightAura()
end

local function isSwimming()
	if IsSubmerged and IsSubmerged() then return true end
	if IsSwimming and IsSwimming() then return true end
	return false
end

local function entryMatchesCategory(entry, category)
	if not category then return true end
	if category == "flying" and entry.isSteadyFlight then return true end
	local mountTypeID = entry.mountTypeID
	if not mountTypeID or not MOUNT_TYPE_KNOWN[mountTypeID] then return category == "ground" end
	local ids = MOUNT_TYPE_CATEGORIES[category]
	if not ids then return false end
	for i = 1, #ids do
		if ids[i] == mountTypeID then return true end
	end
	return false
end

local function isEntryUsable(entry)
	if not entry or not entry.mountID then return false end
	if C_MountJournal and C_MountJournal.GetMountUsabilityByID then
		local usable = C_MountJournal.GetMountUsabilityByID(entry.mountID, true)
		if usable ~= nil then return usable == true end
	end
	return entry.isUsable == true
end

local function pickRandomMount(entries, category)
	local count = 0
	local chosen
	for i = 1, #entries do
		local entry = entries[i]
		if entryMatchesCategory(entry, category) and isEntryUsable(entry) then
			count = count + 1
			if math.random(count) == 1 then chosen = entry.spellID end
		end
	end
	return chosen
end

local function pickRandomSkyridingMount(entries, requireUsable)
	local count = 0
	local chosen
	for i = 1, #entries do
		local entry = entries[i]
		if entryMatchesCategory(entry, "flying") and not entry.isSteadyFlight and (not requireUsable or isEntryUsable(entry)) then
			count = count + 1
			if math.random(count) == 1 then chosen = entry.spellID end
		end
	end
	return chosen
end

local function getMountIdFromSource(sourceID)
	if not sourceID then return nil, nil end
	if C_MountJournal then
		if C_MountJournal.GetMountFromSpell then
			local mountID = C_MountJournal.GetMountFromSpell(sourceID)
			if mountID then return mountID, "spell" end
		end
		if C_MountJournal.GetMountFromItem then
			local mountID = C_MountJournal.GetMountFromItem(sourceID)
			if mountID then return mountID, "item" end
		end
	end
	return nil, nil
end

local function isMountSpellUsable(spellID)
	if not spellID then return false end
	local mountID = getMountIdFromSource(spellID)
	if not mountID then return false end
	local _, _, _, _, isUsable, _, _, _, _, shouldHideOnChar, isCollected = C_MountJournal.GetMountInfoByID(mountID)
	if not isCollected or shouldHideOnChar then return false end
	if C_MountJournal.GetMountUsabilityByID then
		local usable = C_MountJournal.GetMountUsabilityByID(mountID, true)
		if usable ~= nil then isUsable = usable end
	end
	return isUsable == true
end

local function pickFirstUsable(spellList)
	for _, spellID in ipairs(spellList) do
		if isMountSpellUsable(spellID) then return spellID end
	end
	return nil
end

local function getMountedTargetSpellID()
	if not UnitExists("target") then return nil end
	if not C_MountJournal or not C_MountJournal.GetMountFromSpell then return nil end
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return nil end

	if C_UnitAuras and C_UnitAuras.GetUnitAuras then
		local auras = C_UnitAuras.GetUnitAuras("target", "HELPFUL")
		if type(auras) == "table" then
			for i = 1, #auras do
				local aura = auras[i]
				local spellID = aura and aura.spellId
				if issecretvalue and issecretvalue(spellID) then spellID = nil end
				if spellID and C_MountJournal.GetMountFromSpell(spellID) then return spellID end
			end
		end
	end

	return nil
end

local function getSpellNameByID(spellID)
	if not spellID then return nil end
	local name
	if C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(spellID) end
	if not name and GetSpellInfo then name = GetSpellInfo(spellID) end
	return name
end

local function isSpellKnown(spellID)
	if not spellID then return false end
	if C_SpellBook and C_SpellBook.IsSpellInSpellBook then return C_SpellBook.IsSpellInSpellBook(spellID, Enum.SpellBookSpellBank.Player, false) == true end
	return false
end

local function getDruidMoveFormMacro()
	local travelName = getSpellNameByID(783)
	local catName = getSpellNameByID(768)
	if not travelName and not catName then return nil end
	local travel = travelName or catName
	local cat = catName or travelName or ""
	if cat == "" then cat = travel end
	return "/dismount [mounted,noflying]\n/stopmacro [mounted]\n/cancelform\n/cast [swimming][outdoors] " .. travel .. "; [indoors] " .. cat .. "; " .. cat
end

local function isSpellOffCooldown(spellID)
  if not spellID then return false end
  if C_Spell and C_Spell.GetSpellCooldown then
    local info = C_Spell.GetSpellCooldown(spellID)
    if type(info) == "table" then
      local duration = info.duration
      local startTime = info.startTime
      if issecretvalue and (issecretvalue(duration) or issecretvalue(startTime)) then return false end
      if type(duration) == "number" and duration > 1.5 then return false end
      return true
    end
  elseif GetSpellCooldown then
    local startTime, duration = GetSpellCooldown(spellID)
    if issecretvalue and (issecretvalue(duration) or issecretvalue(startTime)) then return false end
    if type(duration) == "number" and duration > 1.5 then return false end
    return true
  end
  return false
end

local function canUseEvokerSoar()
  if addon.variables.unitClass ~= "EVOKER" then return false end
  if not isSpellKnown(SOAR_SPELL_ID) then return false end
  if isSwimming() then return false end
  if IsIndoors and IsIndoors() then return false end
  if not isFlyableArea() then return false end
  if not isSpellOffCooldown(SOAR_SPELL_ID) then return false end
  if C_Spell and C_Spell.IsSpellUsable then
    local usable = C_Spell.IsSpellUsable(SOAR_SPELL_ID)
    if issecretvalue and issecretvalue(usable) then usable = nil end
    if usable == false then return false end
  end
  return true
end

local function getEvokerHoverMacro()
  local hoverName = getSpellNameByID(HOVER_SPELL_ID)
  if not hoverName or hoverName == "" then return nil end
  return "/dismount [mounted,noflying]\n/stopmacro [mounted]\n/cast " .. hoverName
end

local appendRandomMountCombatMovementLines

local function buildEvokerSoarOrMountMacro(mountSpellID)
  local soarName = getSpellNameByID(SOAR_SPELL_ID)
  local mountName = getSpellNameByID(mountSpellID)
  if not soarName or soarName == "" then return buildRandomMountMacro(mountSpellID) end
  local lines = {}
  appendRandomMountCombatMovementLines(lines)
  if not mountName or mountName == "" then
    lines[#lines + 1] = "/cast " .. soarName
  else
    lines[#lines + 1] = "/cast [mod:ctrl] " .. mountName .. "; " .. soarName
  end
  return table.concat(lines, "\n")
end

local function getShamanGhostWolfMacro()
	local ghostName = getSpellNameByID(GHOST_WOLF_SPELL_ID)
	if not ghostName or ghostName == "" then return nil end
	return "/dismount [mounted,noflying]\n/stopmacro [mounted]\n/cancelform\n/cast " .. ghostName
end

appendRandomMountCombatMovementLines = function(lines)
	local classTag = addon.variables and addon.variables.unitClass
	if classTag == "SHAMAN" and isSpellKnown(GHOST_WOLF_SPELL_ID) then
		local ghostName = getSpellNameByID(GHOST_WOLF_SPELL_ID)
		if ghostName and ghostName ~= "" then
			lines[#lines + 1] = "/dismount [combat,mounted,noflying]"
			lines[#lines + 1] = "/stopmacro [combat,mounted]"
			lines[#lines + 1] = "/cancelform [combat]"
			lines[#lines + 1] = "/cast [combat,noflying] " .. ghostName
			lines[#lines + 1] = "/leavevehicle [combat]"
		end
	elseif classTag == "DRUID" then
		local travelName = getSpellNameByID(783)
		local catName = getSpellNameByID(768)
		if travelName or catName then
			local travel = travelName or catName
			local cat = catName or travelName or ""
			if cat == "" then cat = travel end
			lines[#lines + 1] = "/dismount [combat,mounted,noflying]"
			lines[#lines + 1] = "/stopmacro [combat,mounted]"
			lines[#lines + 1] = "/cancelform [combat]"
			lines[#lines + 1] = "/cast [combat,noflying,indoors] " .. cat .. "; [combat,noflying] " .. travel
			lines[#lines + 1] = "/leavevehicle [combat]"
          end
  elseif classTag == "EVOKER" and isSpellKnown(HOVER_SPELL_ID) then
          local hoverName = getSpellNameByID(HOVER_SPELL_ID)
          if hoverName and hoverName ~= "" then
                  lines[#lines + 1] = "/dismount [combat,mounted,noflying]"
                  lines[#lines + 1] = "/stopmacro [combat,mounted]"
                  lines[#lines + 1] = "/cast [combat,noflying] " .. hoverName
                  lines[#lines + 1] = "/leavevehicle [combat]"
          end
  end
end

local function buildMountMacro(spellID)
	local name = getSpellNameByID(spellID)
	if not name or name == "" then return nil end
	local lines = {}
	if addon.variables.unitClass == "DRUID" then lines[#lines + 1] = "/cancelform [nocombat]" end
	lines[#lines + 1] = "/cast " .. name
	return table.concat(lines, "\n")
end

local function buildRandomMountMacro(spellID)
	local name = getSpellNameByID(spellID)
	if not name or name == "" then return nil end
	local lines = {}
	local classTag = addon.variables and addon.variables.unitClass
  if classTag == "SHAMAN" then
    lines[#lines + 1] = "/dismount [combat,mounted,noflying]"
    lines[#lines + 1] = "/stopmacro [combat,mounted]"
    lines[#lines + 1] = "/cancelform [combat]"
    lines[#lines + 1] = "/cast " .. name
    appendRandomMountCombatMovementLines(lines)
  else
    appendRandomMountCombatMovementLines(lines)
    if classTag == "DRUID" then lines[#lines + 1] = "/cancelform [nocombat]" end
    lines[#lines + 1] = "/cast " .. name
  end
	return table.concat(lines, "\n")
end

local function buildDruidCombatMountMacro(skyridingSpellID)
	local travelName = getSpellNameByID(783)
	local catName = getSpellNameByID(768)
	if not travelName and not catName then return nil end
	local travel = travelName or catName
	local cat = catName or travelName or ""
	if cat == "" then cat = travel end
	local lines = {
		"/dismount [mounted,noflying]",
		"/stopmacro [mounted]",
		"/cancelform",
	}
	local mountName = getSpellNameByID(skyridingSpellID)
	if mountName and mountName ~= "" then lines[#lines + 1] = "/cast " .. mountName end
	lines[#lines + 1] = "/cast [indoors] " .. cat .. "; " .. travel
	lines[#lines + 1] = "/leavevehicle"
	return table.concat(lines, "\n")
end

local function summonMountBySource(sourceID)
	if not sourceID then return false end
	if C_MountJournal and C_MountJournal.SummonByID then
		local mountID = getMountIdFromSource(sourceID)
		if mountID then
			C_MountJournal.SummonByID(mountID)
			return true
		end
	end
	if CastSpellByID then
		CastSpellByID(sourceID)
		return true
	end
	return false
end

function MountActions:IsRandomAllEnabled() return addon.db and addon.db.randomMountUseAll == true end

function MountActions:MarkRandomCacheDirty() self.randomMountDirty = true end

function MountActions:BuildRandomMountCache(useAll)
	local list = {}
	if not C_MountJournal or not C_MountJournal.GetMountIDs then return list end
	local mountIDs = C_MountJournal.GetMountIDs()
	if type(mountIDs) ~= "table" then return list end
	for _, mountID in ipairs(mountIDs) do
		local _, spellID, _, _, isUsable, _, isFavorite, _, _, shouldHideOnChar, isCollected, _, isSteadyFlight = C_MountJournal.GetMountInfoByID(mountID)
		if isCollected and not shouldHideOnChar and spellID and (useAll or isFavorite) then
			local _, _, _, _, mountTypeID = C_MountJournal.GetMountInfoExtraByID(mountID)
			list[#list + 1] = {
				mountID = mountID,
				spellID = spellID,
				mountTypeID = mountTypeID,
				isSteadyFlight = isSteadyFlight == true,
				isUsable = isUsable == true,
			}
		end
	end
	return list
end

function MountActions:GetRandomSkyridingMountSpell(requireUsable)
	if self.randomMountDirty or not self.randomMountCache or self.randomMountCacheMode ~= "all" then
		self.randomMountCache = self:BuildRandomMountCache(true)
		self.randomMountCacheMode = "all"
		self.randomMountDirty = false
	end
	local list = self.randomMountCache
	if not list or #list == 0 then return nil end
	return pickRandomSkyridingMount(list, requireUsable == true)
end

function MountActions:GetRandomMountSpell()
	local useAll = self:IsRandomAllEnabled()
	local cacheMode = useAll and "all" or "favorites"
	if self.randomMountDirty or not self.randomMountCache or self.randomMountCacheMode ~= cacheMode then
		self.randomMountCache = self:BuildRandomMountCache(useAll)
		self.randomMountCacheMode = cacheMode
		self.randomMountDirty = false
	end
	local list = self.randomMountCache
	if not list or #list == 0 then return nil end
	local spellID
	if isSwimming() then
		spellID = pickRandomMount(list, "water")
		if not spellID and isFlyableArea() then spellID = pickRandomMount(list, "flying") end
		if not spellID then spellID = pickRandomMount(list, "ground") end
	elseif isFlyableArea() then
		spellID = pickRandomMount(list, "flying")
		if not spellID then spellID = pickRandomMount(list, "ground") end
	else
		spellID = pickRandomMount(list, "ground")
	end
	if not spellID then spellID = pickRandomMount(list) end
	return spellID
end

-- The Rider of the Apocalypse talent allows a DK with On a Paler Horse
-- to use a flying mount in outdoor combat on the observed Retail client.
-- Preload a collected flying candidate out of combat; the secure macro checks
-- combat, outdoors and talent at keypress without protected attribute writes.
local ON_A_PALER_HORSE_SPELL_ID = 444008

local function WithDeathKnightCombatMount(macro)
    if addon.variables.unitClass ~= "DEATHKNIGHT" or type(macro) ~= "string" then return macro end
    local flyingSpellID = MountActions:GetRandomSkyridingMountSpell(true)
        or MountActions:GetRandomSkyridingMountSpell(false)
    local flyingName = getSpellNameByID(flyingSpellID)
    if not flyingName or flyingName == "" then return macro end
    return "/cast [combat,outdoors,nomounted,known:" .. ON_A_PALER_HORSE_SPELL_ID .. "] "
        .. flyingName .. "\n/stopmacro [combat]\n" .. macro
end

local function SetButtonMacro(btn, macro)
    if InCombatLockdown and InCombatLockdown() then return end
    if btn._csttAction == "random" then
        macro = WithDeathKnightCombatMount(macro)
    end
    btn:SetAttribute("macrotext1", macro)
    btn:SetAttribute("macrotext", macro)
end

function MountActions:PrepareActionButton(btn)
	if InCombatLockdown and InCombatLockdown() then return end
	if not btn or not btn._csttAction then return end
	btn:SetAttribute("type1", "macro")
	btn:SetAttribute("type", "macro")
	local isMoving = IsPlayerMoving and IsPlayerMoving()
	local specialFlight = hasSpecialFlightAura()
	if btn._csttAction == "random" and addon.variables.unitClass == "DRUID" and IsMounted and IsMounted() and isMoving and not specialFlight and (isSpellKnown(783) or isSpellKnown(768)) then
		if not (IsFlying and IsFlying()) then
			local macro = getDruidMoveFormMacro()
			if macro then
				SetButtonMacro(btn, macro)
				return
			end
		end
	end
	if btn._csttAction == "random" and addon.variables.unitClass == "SHAMAN" and IsMounted and IsMounted() and isMoving and isSpellKnown(GHOST_WOLF_SPELL_ID) then
		if not (IsFlying and IsFlying()) then
			local macro = getShamanGhostWolfMacro()
			if macro then
				SetButtonMacro(btn, macro)
				return
			end
		end
	end
  if btn._csttAction == "random" and addon.variables.unitClass == "EVOKER" and IsMounted and IsMounted() and isMoving and not specialFlight and isSpellKnown(HOVER_SPELL_ID) then
          if not (IsFlying and IsFlying()) then
                  local macro = getEvokerHoverMacro()
                  if macro then
                          SetButtonMacro(btn, macro)
                          return
                  end
          end
  end
	if IsMounted and IsMounted() then
		SetButtonMacro(btn, "/dismount")
		return
	end

	if btn._csttAction == "random" then
        if hasMagicBroom() and not specialFlight then
            local macro = "/use item:" .. MAGIC_BROOM_ITEM_ID
            SetButtonMacro(btn, macro)
            return
        end
		if addon.variables.unitClass == "SHAMAN" and isMoving and isSpellKnown(GHOST_WOLF_SPELL_ID) then
			local macro = getShamanGhostWolfMacro()
			if macro then
				SetButtonMacro(btn, macro)
				return
			end
		end
		if addon.variables.unitClass == "DRUID" and isMoving and not specialFlight and (isSpellKnown(783) or isSpellKnown(768)) then
			local macro = getDruidMoveFormMacro()
			if macro then
				SetButtonMacro(btn, macro)
				return
			end
		end
          if addon.variables.unitClass == "EVOKER" and isMoving and not specialFlight and isSpellKnown(HOVER_SPELL_ID) then
                  local macro = getEvokerHoverMacro()
                  if macro then
                          SetButtonMacro(btn, macro)
                          return
                  end
          end
		local spellID
		if specialFlight then
			spellID = self:GetRandomSkyridingMountSpell(true) or self:GetRandomSkyridingMountSpell(false)
		else
			local targetSpellID = getMountedTargetSpellID()
			if targetSpellID and isMountSpellUsable(targetSpellID) then
				spellID = targetSpellID
			else
				spellID = self:GetRandomMountSpell()
			end
		end
		local macro
		if addon.variables.unitClass == "DRUID" then
			macro = buildMountMacro(spellID or RANDOM_FAVORITE_SPELL_ID)
		elseif addon.variables.unitClass == "EVOKER" and not specialFlight and canUseEvokerSoar() and not (IsControlKeyDown and IsControlKeyDown()) then
			macro = buildEvokerSoarOrMountMacro(spellID or RANDOM_FAVORITE_SPELL_ID)
		else
			macro = buildRandomMountMacro(spellID or RANDOM_FAVORITE_SPELL_ID)
		end
		SetButtonMacro(btn, macro)
	elseif btn._csttAction == "repair" then
		local spellID = pickFirstUsable(REPAIR_MOUNT_SPELLS)
		local macro = buildMountMacro(spellID)
		SetButtonMacro(btn, macro)
	elseif btn._csttAction == "ah" then
		local spellID = pickFirstUsable(AH_MOUNT_SPELLS)
		local macro = buildMountMacro(spellID)
		SetButtonMacro(btn, macro)
	end
end

function MountActions:HandleClick(btn, button, down)
	if button and button ~= "LeftButton" then return end
	if down == false then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if not btn or not btn._csttAction then return end

	if btn._csttAction == "random" then
		if IsMounted and IsMounted() then
			if C_MountJournal and C_MountJournal.Dismiss then
				C_MountJournal.Dismiss()
			elseif Dismount then
				Dismount()
			end
			return
		end
		if hasMagicBroom() then
            for bag = 0, 4 do
                local slots = C_Container.GetContainerNumSlots(bag)
                for slot = 1, slots do
                    if C_Container.GetContainerItemID(bag, slot) == MAGIC_BROOM_ITEM_ID then
                        C_Container.UseContainerItem(bag, slot)
                        return
                    end
                end
            end
        end
        local targetSpellID = getMountedTargetSpellID()
		if targetSpellID and isMountSpellUsable(targetSpellID) then
            summonMountBySource(targetSpellID)
			return
		end
		local spellID = self:GetRandomMountSpell()
		if spellID then
			summonMountBySource(spellID)
		else
			summonMountBySource(RANDOM_FAVORITE_SPELL_ID)
		end
	elseif btn._csttAction == "repair" then
		local spellID = pickFirstUsable(REPAIR_MOUNT_SPELLS)
		if spellID then summonMountBySource(spellID) end
	elseif btn._csttAction == "ah" then
		local spellID = pickFirstUsable(AH_MOUNT_SPELLS)
		if spellID then summonMountBySource(spellID) end
	end
end

function MountActions:RestoreDruidCombatMacro(btn)
	if InCombatLockdown and InCombatLockdown() then return end
	if not btn or btn._csttAction ~= "random" then return end
	local macro
  if addon.variables.unitClass == "DRUID" then
    macro = buildDruidCombatMountMacro(self:GetRandomSkyridingMountSpell(false))
  else
    macro = buildRandomMountMacro(self:GetRandomSkyridingMountSpell(false) or RANDOM_FAVORITE_SPELL_ID)
  end
  if not macro then return end
  SetButtonMacro(btn, macro)
end

function MountActions:EnsureButton(name, action)
	local btn = _G[name]
	if not btn then btn = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate") end
	btn:RegisterForClicks("AnyDown")
	btn:SetAttribute("type1", "macro")
	btn:SetAttribute("type", "macro")
	-- Force the action to trigger on key down regardless of ActionButtonUseKeyDown.
	btn:SetAttribute("pressAndHoldAction", true)
	btn._csttAction = action
	if action == "random" then
		local macro
		if addon.variables.unitClass == "DRUID" then
			macro = buildDruidCombatMountMacro(self:GetRandomSkyridingMountSpell(false))
		else
			macro = buildRandomMountMacro(self:GetRandomSkyridingMountSpell(false) or RANDOM_FAVORITE_SPELL_ID)
		end
		SetButtonMacro(btn, macro)
	end
	btn:SetScript("PreClick", function(self) MountActions:PrepareActionButton(self) end)
	btn:SetScript("PostClick", function(self) MountActions:RestoreDruidCombatMacro(self) end)
	return btn
end

function MountActions:Init()
	if BM_IsFeatureEnabled and not BM_IsFeatureEnabled("mountActions") then return end
	if self.initialized then return end
	self.initialized = true
	self:MarkRandomCacheDirty()
	self:EnsureButton("BearMinimumRandomMountButton", "random")
	self:EnsureButton("BearMinimumRepairMountButton", "repair")
	self:EnsureButton("BearMinimumAuctionMountButton", "ah")
end

local function handleMountEvents() MountActions:MarkRandomCacheDirty() end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("MOUNT_JOURNAL_SEARCH_UPDATED")
eventFrame:RegisterEvent("MOUNT_JOURNAL_USABILITY_CHANGED")
eventFrame:RegisterEvent("COMPANION_LEARNED")
eventFrame:RegisterEvent("COMPANION_UNLEARNED")
eventFrame:RegisterEvent("COMPANION_UPDATE")
eventFrame:SetScript("OnEvent", handleMountEvents)

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function() MountActions:Init() end)

function MountActions:Enable()
    self:UpdateVariables()
    self:Init()
end

function MountActions:Disable()
    -- Secure action buttons cannot be fully destroyed safely, especially around combat lockdown.
    -- Clearing their macro text is enough to make the feature inert when disabled.
    if InCombatLockdown and InCombatLockdown() then return end
    local buttons = {
        _G.BearMinimumRandomMountButton,
        _G.BearMinimumRepairMountButton,
        _G.BearMinimumAuctionMountButton,
    }
    for _, btn in ipairs(buttons) do
        if btn then
            btn:SetAttribute("macrotext1", nil)
            btn:SetAttribute("macrotext", nil)
        end
    end
end

function MountActions:BuildOptions()
    self:GetDB().randomMountUseAll = true
    return 0
end

