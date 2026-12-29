-- BearMinimum: always-on Merchant quality-of-life automation.
-- Ordinary openable containers are automatic; protected item uses remain
-- behind a secure hardware-click action button.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local MerchantAutomation = Runtime.MerchantAutomation or {}
Runtime.MerchantAutomation = MerchantAutomation

local AUTO_OPEN_KEY = "merchantAutoOpen"
local AUTO_REPAIR_KEY = "merchantAutoRepair"
local ACTION_BUTTON_NAME = "BearMinimumMerchantItemActionButton"
local OPEN_DELAY = 0.15
local OPEN_SETTLE = 0.40
local TOOLTIP_SCAN_BUDGET = 6
local STUDY_SPELL_SEEDS = {
    393227,  -- Dragon Isles Blacksmithing Knowledge
    457720,  -- Khaz Algar Leatherworking Knowledge
    1282307, -- Midnight Mining Knowledge
}

-- Profession Treatises are Studying-family knowledge items, but each profession/era
-- can only complete its hidden weekly quest once. Keep completed Treatises out of the
-- secure Merchant Action rotation so a remaining stack never becomes a dead-end target.
local TREATISE_WEEKLY_QUEST_BY_ITEM = {
    -- Dragonflight / Draconic Treatises.
    [194697] = 74108, -- Alchemy
    [198454] = 74109, -- Blacksmithing
    [194702] = 74110, -- Enchanting
    [198510] = 74111, -- Engineering
    [194704] = 74107, -- Herbalism
    [194699] = 74105, -- Inscription
    [194703] = 74112, -- Jewelcrafting
    [194700] = 74113, -- Leatherworking
    [194708] = 74106, -- Mining
    [201023] = 74114, -- Skinning
    [194698] = 74115, -- Tailoring

    -- The War Within / Algari Treatises.
    [222546] = 83725, -- Alchemy
    [222554] = 83726, -- Blacksmithing
    [222550] = 83727, -- Enchanting
    [222621] = 83728, -- Engineering
    [222552] = 83729, -- Herbalism
    [222548] = 83730, -- Inscription
    [222551] = 83731, -- Jewelcrafting
    [222549] = 83732, -- Leatherworking
    [222553] = 83733, -- Mining
    [222649] = 83734, -- Skinning
    [222547] = 83735, -- Tailoring

    -- Midnight / Thalassian Treatises.
    [245755] = 95127, -- Alchemy
    [245763] = 95128, -- Blacksmithing
    [245759] = 95129, -- Enchanting
    [245809] = 95138, -- Engineering
    [245761] = 95130, -- Herbalism
    [245757] = 95131, -- Inscription
    [245760] = 95133, -- Jewelcrafting
    [245758] = 95134, -- Leatherworking
    [245762] = 95135, -- Mining
    [245828] = 95136, -- Skinning
    [245756] = 95137, -- Tailoring
}

local SECURE_ITEM_CONFIG = {
    [219191] = { chunk = 15, minStack = 15, checkRequirements = true },
    [246751] = true, [246752] = true, [246753] = true, [246754] = true,
    [246755] = true, [246756] = true, [263976] = true, [263977] = true,
    [268650] = { chunk = 5, minStack = 5 },
    [200285] = { checkRequirements = true }, [200287] = { checkRequirements = true },
    [200288] = { checkRequirements = true }, [200289] = { checkRequirements = true },
    [200452] = { checkRequirements = true }, [200453] = { checkRequirements = true },
    [200454] = { checkRequirements = true }, [200455] = { checkRequirements = true },
    [201921] = { checkRequirements = true }, [201922] = { checkRequirements = true },
    [201923] = { checkRequirements = true }, [201924] = { checkRequirements = true },
    [202091] = { checkRequirements = true }, [202092] = { checkRequirements = true },
    [202093] = { checkRequirements = true }, [202094] = { checkRequirements = true },
    [205365] = { checkRequirements = true }, [205342] = { checkRequirements = true },
    [205985] = { checkRequirements = true }, [210422] = { checkRequirements = true },
    [210419] = { checkRequirements = true }, [210420] = { checkRequirements = true },
    [210421] = { checkRequirements = true }, [211416] = { checkRequirements = true },
    [211417] = { checkRequirements = true }, [210423] = { checkRequirements = true },
    [249783] = true, [249780] = true, [249787] = true, [249788] = true,
    [249782] = true, [249785] = true, [249786] = true, [253756] = true,
    [249781] = true, [146897] = true, [146898] = true, [146899] = true,
    [146900] = true, [146901] = true, [146902] = true, [147361] = true,
    [152923] = true, [152922] = true, [268297] = true,
}

local PERMANENT_BLACKLIST = {
    [240175] = true,
    [259996] = true,
    [277124] = true,
    [278004] = true, [278005] = true, [278006] = true, [278007] = true,
    [278008] = true, [278009] = true, [278010] = true, [278011] = true,
    [278012] = true, [278013] = true, [278014] = true, [278015] = true,
}

local ITEM_CLASS = Enum and Enum.ItemClass
local MISC_SUBCLASS = Enum and Enum.ItemMiscellaneousSubclass
local TOOLTIP_CLASS_FILTER = {}
if ITEM_CLASS then
    if ITEM_CLASS.Consumable then TOOLTIP_CLASS_FILTER[ITEM_CLASS.Consumable] = true end
    if ITEM_CLASS.Container then TOOLTIP_CLASS_FILTER[ITEM_CLASS.Container] = true end
    if ITEM_CLASS.Miscellaneous then
        local allowed = {}
        if MISC_SUBCLASS then
            if MISC_SUBCLASS.Other then allowed[MISC_SUBCLASS.Other] = true end
            if MISC_SUBCLASS.Junk then allowed[MISC_SUBCLASS.Junk] = true end
            if MISC_SUBCLASS.Holiday then allowed[MISC_SUBCLASS.Holiday] = true end
            if MISC_SUBCLASS.Reagent then allowed[MISC_SUBCLASS.Reagent] = true end
        end
        TOOLTIP_CLASS_FILTER[ITEM_CLASS.Miscellaneous] = next(allowed) and allowed or true
    end
end

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function MasterEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function DiagnosticEvent(action, fields)
    local diagnostics = BearMinimum and BearMinimum.EnhancedDiagnostics
    if diagnostics and type(diagnostics.Event) == "function" then
        diagnostics:Event("MerchantAutomation", action, fields)
    end
end

local function PlayerUnavailable()
    return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") == true
end

local function MerchantOpen()
    return MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() or false
end

local function BankOpen()
    if C_Bank and C_Bank.AreAnyBankTypesViewable and C_Bank.AreAnyBankTypesViewable() then return true end
    if BankFrame and BankFrame.IsShown and BankFrame:IsShown() then return true end
    if GuildBankFrame and GuildBankFrame.IsShown and GuildBankFrame:IsShown() then return true end
    return false
end

local function ChallengeModeActive()
    return C_ChallengeMode and C_ChallengeMode.IsChallengeModeActive and C_ChallengeMode.IsChallengeModeActive() == true
end

local function AutoOpenBlocked()
    return not MasterEnabled() or InCombat() or PlayerUnavailable() or BankOpen() or MerchantOpen() or ChallengeModeActive()
end

local function GetBagInfo(bag, slot)
    if not C_Container or not C_Container.GetContainerItemInfo then return nil end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    return ok and type(info) == "table" and info or nil
end

local function GetItemClass(itemID)
    if not itemID or not C_Item or not C_Item.GetItemInfoInstant then return nil, nil end
    local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
    if not ok then return nil, nil end
    return classID, subclassID
end

local function GetItemCount(itemID)
    if not itemID or not C_Item or not C_Item.GetItemCount then return 0 end
    local ok, count = pcall(C_Item.GetItemCount, itemID, false, false, false, false)
    if not ok or IsSecret(count) then return 0 end
    return tonumber(count) or 0
end

local function GetBagTooltip(bag, slot)
    if not C_TooltipInfo or not C_TooltipInfo.GetBagItem then return nil end
    local ok, tooltip = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    return ok and tooltip or nil
end

local function HasUnmetUsageRequirement(bag, slot)
    local tooltip = GetBagTooltip(bag, slot)
    local lineType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.UsageRequirement or 43
    for _, line in ipairs(tooltip and tooltip.lines or {}) do
        if line and line.type == lineType then
            local color = line.leftColor
            local r = color and (color.r or color[1])
            local g = color and (color.g or color[2])
            local b = color and (color.b or color[3])
            if not IsSecret(r) and not IsSecret(g) and not IsSecret(b)
                and type(r) == "number" and type(g) == "number" and type(b) == "number"
                and r >= 0.9 and g <= 0.25 and b <= 0.25 then
                return true
            end
        end
    end
    return false
end

local function GetStudyingSpellNames()
    if MerchantAutomation.studyingSpellNames and next(MerchantAutomation.studyingSpellNames) then
        return MerchantAutomation.studyingSpellNames
    end

    local names = {}
    if C_Spell and C_Spell.GetSpellName then
        for _, spellID in ipairs(STUDY_SPELL_SEEDS) do
            local ok, name = pcall(C_Spell.GetSpellName, spellID)
            if ok and type(name) == "string" and name ~= "" and not IsSecret(name) then
                names[name] = true
            end
        end
    end

    if next(names) then MerchantAutomation.studyingSpellNames = names end
    return names
end

local function TreatiseAvailableThisWeek(itemID)
    local questID = TREATISE_WEEKLY_QUEST_BY_ITEM[itemID]
    if not questID then return true end
    if not C_QuestLog or type(C_QuestLog.IsQuestFlaggedCompleted) ~= "function" then return false end

    local ok, completed = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
    if not ok or IsSecret(completed) or type(completed) ~= "boolean" then return false end
    return completed ~= true
end

local function IsProfessionKnowledgeItem(bag, slot, itemID)
    if not itemID or not C_Item or not C_Item.GetItemSpell or not C_Item.IsUsableItem then return false end

    local okSpell, spellName, spellID = pcall(C_Item.GetItemSpell, itemID)
    if not okSpell or IsSecret(spellName) or IsSecret(spellID)
        or type(spellName) ~= "string" or spellName == "" or type(spellID) ~= "number" then
        return false
    end

    if not GetStudyingSpellNames()[spellName] then return false end
    if not TreatiseAvailableThisWeek(itemID) then return false end

    local okUsable, usable = pcall(C_Item.IsUsableItem, itemID)
    if not okUsable or IsSecret(usable) or usable ~= true then return false end

    return not HasUnmetUsageRequirement(bag, slot)
end

MerchantAutomation.openableCache = MerchantAutomation.openableCache or {}
MerchantAutomation.mountCache = MerchantAutomation.mountCache or {}

local function ShouldInspectTooltip(itemID)
    if not itemID or not ITEM_CLASS then return true end
    local classID, subclassID = GetItemClass(itemID)
    if not classID then return true end
    local rule = TOOLTIP_CLASS_FILTER[classID]
    if rule == true then return true end
    if type(rule) == "table" then
        if not next(rule) or not subclassID then return true end
        return rule[subclassID] == true
    end
    return false
end

local function IsTooltipOpenable(bag, slot, itemID, budget)
    local cached = MerchantAutomation.openableCache[itemID]
    if cached ~= nil then return cached == true end
    if not ITEM_OPENABLE or not ShouldInspectTooltip(itemID) then return false end
    if budget.remaining <= 0 then
        budget.exhausted = true
        return false
    end

    budget.remaining = budget.remaining - 1
    local tooltip = GetBagTooltip(bag, slot)
    for _, line in ipairs(tooltip and tooltip.lines or {}) do
        if line and line.leftText == ITEM_OPENABLE then
            MerchantAutomation.openableCache[itemID] = true
            return true
        end
    end
    MerchantAutomation.openableCache[itemID] = false
    return false
end

local function IsCollectibleMount(info, bag, slot)
    if not info or not info.itemID or not C_MountJournal or not C_MountJournal.GetMountFromItem then return false end

    local itemID = info.itemID
    local classID, subclassID = GetItemClass(itemID)
    local miscClassID = ITEM_CLASS and ITEM_CLASS.Miscellaneous
    local mountSubclassID = MISC_SUBCLASS and MISC_SUBCLASS.Mount
    if classID and subclassID and miscClassID and mountSubclassID
        and (classID ~= miscClassID or subclassID ~= mountSubclassID) then
        MerchantAutomation.mountCache[itemID] = false
        return false
    end

    local mountID = MerchantAutomation.mountCache[itemID]
    if mountID == false then return false end
    if not mountID then
        local ok, value = pcall(C_MountJournal.GetMountFromItem, itemID)
        mountID = ok and value or nil
        MerchantAutomation.mountCache[itemID] = mountID or false
    end
    if not mountID then return false end

    local collected = false
    if C_MountJournal.PlayerHasMount then
        local ok, value = pcall(C_MountJournal.PlayerHasMount, mountID)
        collected = ok and value == true
    elseif C_MountJournal.GetMountInfoByID then
        local ok, _, _, _, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetMountInfoByID, mountID)
        collected = ok and isCollected == true
    end

    return not collected and not HasUnmetUsageRequirement(bag, slot)
end

local function IsGenericSecureItem(itemID)
    local classID, subclassID = GetItemClass(itemID)
    local isWarboundToken = classID == 20 and subclassID == 0
    local isCurio = classID == 0 and (subclassID == 10 or subclassID == 11)
    return isWarboundToken or isCurio
end

local function BuildSecureEntry(bag, slot, info, config)
    if not info or not info.itemID then return nil end

    if type(config) == "table" then
        local chunk = tonumber(config.chunk) or tonumber(config.stackSize) or tonumber(config.minStack) or 1
        local minStack = tonumber(config.minStack) or chunk
        local total = GetItemCount(info.itemID)
        if chunk <= 0 or total < minStack then return nil end
        if config.checkRequirements == true and HasUnmetUsageRequirement(bag, slot) then return nil end
        return {
            bag = bag,
            slot = slot,
            itemID = info.itemID,
            icon = info.iconFileID,
            count = math.floor(total / chunk),
            link = info.hyperlink,
        }
    end

    if HasUnmetUsageRequirement(bag, slot) then return nil end
    return {
        bag = bag,
        slot = slot,
        itemID = info.itemID,
        icon = info.iconFileID,
        count = info.stackCount or 1,
        link = info.hyperlink,
    }
end

function MerchantAutomation:EnsureActionButton()
    if self.actionButton then return self.actionButton end

    local button = CreateFrame("Button", ACTION_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    button:SetSize(48, 48)
    button:SetPoint("CENTER", UIParent, "CENTER", 60, -200)
    button:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    button:SetAttribute("pressAndHoldAction", false)
    button:SetAttribute("*type*", nil)

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetTexture(134400)
    button.Icon = icon

    local normal = button:CreateTexture(nil, "ARTWORK")
    normal:SetAllPoints(button)
    normal:SetAtlas("UI-HUD-ActionBar-IconFrame")
    button:SetNormalTexture(normal)

    local highlight = button:CreateTexture(nil, "OVERLAY")
    highlight:SetAllPoints(button)
    highlight:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
    button:SetHighlightTexture(highlight)

    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
    button.Count = count

    button:SetScript("OnEnter", function(selfButton)
        local entry = selfButton.entry
        if not entry then return end
        GameTooltip:SetOwner(selfButton, "ANCHOR_LEFT")
        if entry.link then
            GameTooltip:SetHyperlink(entry.link)
        else
            GameTooltip:SetBagItem(entry.bag, entry.slot)
        end
        GameTooltip:AddLine("BearMinimum Merchant: click to use or unpack.", 0.4, 0.9, 0.4, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("PostClick", function()
        C_Timer.After(0.5, function() MerchantAutomation:QueueScan(0) end)
    end)

    if RegisterStateDriver then
        pcall(RegisterStateDriver, button, "visibility", "[combat][petbattle] hide; show")
    end

    button:Hide()
    self.actionButton = button
    return button
end

function MerchantAutomation:SetActionEntry(entry)
    local button = self:EnsureActionButton()
    if InCombat() then
        self.pendingEntry = entry or false
        return
    end

    button.entry = entry
    if not entry then
        button:SetAttribute("macrotext", nil)
        button:SetAttribute("*type*", nil)
        button.Icon:SetTexture(134400)
        button.Count:SetText("")
        button:Hide()
        self.pendingEntry = nil
        return
    end

    button.Icon:SetTexture(entry.icon or 134400)
    button.Count:SetText((entry.count or 1) > 1 and tostring(entry.count) or "")
    button:SetAttribute("*type*", "macro")
    button:SetAttribute("macrotext", ("/use %d %d"):format(entry.bag, entry.slot))
    button:Show()
    self.pendingEntry = nil
end

function MerchantAutomation:StopContainerActions()
    self.openBusy = false
    self:SetActionEntry(nil)
end

local function DidItemProgress(beforeItemID, beforeCount, afterInfo)
    if not beforeItemID then return false end
    if not afterInfo or afterInfo.itemID ~= beforeItemID then return true end
    return (tonumber(afterInfo.stackCount) or 1) < beforeCount
end

function MerchantAutomation:OpenSafeItems(items)
    if self.openBusy or type(items) ~= "table" or #items == 0 then return end
    self.openBusy = true
    local madeProgress = false

    local function OpenNext()
        if AutoOpenBlocked() then
            MerchantAutomation.openBusy = false
            return
        end

        local entry = table.remove(items, 1)
        if not entry then
            MerchantAutomation.openBusy = false
            if madeProgress then MerchantAutomation:QueueScan(0) end
            return
        end

        local before = GetBagInfo(entry.bag, entry.slot)
        if not before or before.itemID ~= entry.itemID or before.isLocked then
            OpenNext()
            return
        end

        local beforeCount = tonumber(before.stackCount) or 1
        C_Timer.After(OPEN_DELAY, function()
            if AutoOpenBlocked() then
                MerchantAutomation.openBusy = false
                return
            end

            local current = GetBagInfo(entry.bag, entry.slot)
            if not current or current.itemID ~= entry.itemID or current.isLocked then
                OpenNext()
                return
            end

            if C_Container and C_Container.UseContainerItem then
                pcall(C_Container.UseContainerItem, entry.bag, entry.slot)
            end

            C_Timer.After(OPEN_SETTLE, function()
                local after = GetBagInfo(entry.bag, entry.slot)
                if DidItemProgress(entry.itemID, beforeCount, after) then madeProgress = true end
                OpenNext()
            end)
        end)
    end

    OpenNext()
end

function MerchantAutomation:ScanBags()
    self.scanQueued = false
    if AutoOpenBlocked() then
        self:SetActionEntry(nil)
        return
    end
    if self.openBusy then return end
    if not C_Container or not C_Container.GetContainerNumSlots then return end

    local safeItems = {}
    local secureEntry
    local seenSecureItemIDs = {}
    local budget = { remaining = TOOLTIP_SCAN_BUDGET, exhausted = false }
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

    for bag = (BACKPACK_CONTAINER or 0), lastBag do
        local ok, slotCount = pcall(C_Container.GetContainerNumSlots, bag)
        slotCount = ok and tonumber(slotCount) or 0
        for slot = 1, slotCount do
            local info = GetBagInfo(bag, slot)
            if info and info.itemID and not info.isLocked and not PERMANENT_BLACKLIST[info.itemID] then
                local config = SECURE_ITEM_CONFIG[info.itemID]
                if config and not seenSecureItemIDs[info.itemID] then
                    seenSecureItemIDs[info.itemID] = true
                    secureEntry = secureEntry or BuildSecureEntry(bag, slot, info, config)
                elseif not config and IsProfessionKnowledgeItem(bag, slot, info.itemID) then
                    secureEntry = secureEntry or BuildSecureEntry(bag, slot, info, nil)
                elseif not config and IsCollectibleMount(info, bag, slot) then
                    secureEntry = secureEntry or BuildSecureEntry(bag, slot, info, nil)
                elseif not config and IsGenericSecureItem(info.itemID) then
                    secureEntry = secureEntry or BuildSecureEntry(bag, slot, info, nil)
                elseif not config and not HasUnmetUsageRequirement(bag, slot)
                    and (info.hasLoot == true or IsTooltipOpenable(bag, slot, info.itemID, budget)) then
                    safeItems[#safeItems + 1] = {
                        bag = bag,
                        slot = slot,
                        itemID = info.itemID,
                    }
                end
            end
        end
    end

    self:SetActionEntry(secureEntry)
    if #safeItems > 0 then
        self:OpenSafeItems(safeItems)
    elseif budget.exhausted then
        self:QueueScan(0.1)
    end
end

function MerchantAutomation:QueueScan(delay)
    if not MasterEnabled() then
        self:SetActionEntry(nil)
        return
    end
    if self.scanQueued then return end

    self.scanQueued = true
    C_Timer.After(tonumber(delay) or 0, function()
        MerchantAutomation:ScanBags()
    end)
end

function MerchantAutomation:RepairNow()
    if not MasterEnabled() then return end
    if not CanMerchantRepair or not CanMerchantRepair() then return end
    if not GetRepairAllCost or not RepairAllItems then return end

    local ok, cost = pcall(GetRepairAllCost)
    if not ok or IsSecret(cost) or type(cost) ~= "number" or cost <= 0 then return end

    DiagnosticEvent("REPAIR_REQUESTED")
    local repaired = pcall(RepairAllItems)
    if repaired and PlaySound and SOUNDKIT and SOUNDKIT.ITEM_REPAIR then
        pcall(PlaySound, SOUNDKIT.ITEM_REPAIR)
    end
end

function MerchantAutomation:QueueRepair()
    if self.repairQueued then return end
    self.repairQueued = true
    C_Timer.After(0, function()
        MerchantAutomation.repairQueued = nil
        MerchantAutomation:RepairNow()
        C_Timer.After(0.15, function() MerchantAutomation:RepairNow() end)
    end)
end

function MerchantAutomation:InstallMerchantHook()
    if self.merchantHooked or not MerchantFrame or not hooksecurefunc then return end
    hooksecurefunc(MerchantFrame, "Show", function()
        MerchantAutomation:QueueRepair()
    end)
    self.merchantHooked = true
end

function MerchantAutomation:Initialize()
    if self.initialized then return end
    self.initialized = true
    self:EnsureActionButton()
    self:InstallMerchantHook()
    self:QueueScan(0.25)
end

if BM_RegisterFeature then
    BM_RegisterFeature(AUTO_OPEN_KEY, {
        name = "Auto Open & Unpack",
        category = "General",
        displayOrder = 30,
        defaultEnabled = true,
        alwaysOn = true,
        alwaysOnGroup = "Merchant",
    })
    BM_RegisterFeature(AUTO_REPAIR_KEY, {
        name = "Automatic Repairs",
        category = "General",
        displayOrder = 31,
        defaultEnabled = true,
        alwaysOn = true,
        alwaysOnGroup = "Merchant",
    })
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "BAG_UPDATE_DELAYED",
    "LOOT_CLOSED",
    "PLAYER_REGEN_ENABLED",
    "MERCHANT_SHOW",
    "MERCHANT_CLOSED",
    "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED",
    "GUILDBANKFRAME_OPENED",
    "GUILDBANKFRAME_CLOSED",
    "CHALLENGE_MODE_START",
    "CHALLENGE_MODE_COMPLETED",
    "QUEST_LOG_UPDATE",
}) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        MerchantAutomation:Initialize()
        return
    end

    if not MerchantAutomation.initialized then MerchantAutomation:Initialize() end

    if event == "MERCHANT_SHOW" then
        MerchantAutomation:InstallMerchantHook()
        MerchantAutomation:SetActionEntry(nil)
        MerchantAutomation:QueueRepair()
        return
    end

    if event == "BANKFRAME_OPENED" or event == "GUILDBANKFRAME_OPENED" or event == "CHALLENGE_MODE_START" then
        MerchantAutomation:SetActionEntry(nil)
        return
    end

    if event == "PLAYER_REGEN_ENABLED" and MerchantAutomation.pendingEntry ~= nil then
        local pending = MerchantAutomation.pendingEntry
        MerchantAutomation.pendingEntry = nil
        MerchantAutomation:SetActionEntry(pending ~= false and pending or nil)
    end

    MerchantAutomation:QueueScan(event == "PLAYER_ENTERING_WORLD" and 0.25 or 0)
end)