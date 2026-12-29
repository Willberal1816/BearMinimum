-- BearMinimum: Quest & Gossip Automation
-- Always-on BearMinimum quest/gossip quality-of-life behavior restored from governed provenance.
-- The main BearMinimum Enabled switch controls this feature. Hold Shift to bypass automation temporarily.

BearMinimum = BearMinimum or {}

local DialogQuesting = BearMinimum.DialogQuesting or {}
BearMinimum.DialogQuesting = DialogQuesting

local FEATURE_KEY = "questGossipAutomation"
local gossipQuestScanPending = false
local gossipClicked = {}

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function AutomationEnabled()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

-- (All Expansions): cosmetic zone-name labels for Engineering Wormhole gossip menus.
-- ScrollUtil's public post-initialization callback covers recycled rows with zero OnUpdate/polling/taint.
-- Verified: Draenor Wormhole Centrifuge (NPC 81205) + Dragon Isles Wyrmhole (exact NPC name/text match).
local wormholeNPCs = {
    -- Warlords of Draenor: Wormhole Centrifuge (toyID 112059, spell 163830) — VERIFIED NPC 81205
    [81205] = {
        ["A jagged landscape"] = "Spires of Arak",
        ["A reddish-orange forest"] = "Talador",
        ["Shadows..."] = "Shadowmoon Valley",
        ["Grassy plains"] = "Nagrand",
        ["Primal forest"] = "Gorgrond",
        ["Lava and snow"] = "Frostfire Ridge",
    },
    -- The War Within: Wormhole Generator: Khaz Algar (toyID 221966, spell 448126)
    -- Pending local verification of exact NPC ID and gossip strings for:
    --   Isle of Dorn, Ringing Deeps, Hallowfall, Azj-Kahet, Undermine
    -- Midnight (12.x): Wormhole Generator: Quel'Thalas (toyID 248485, spell 1247149)
    -- Pending local verification of exact NPC ID and gossip strings
    -- Shadowlands: Wormhole Generator: Shadowlands (toyID 172924, spell 324031)
    -- Pending local verification of exact NPC ID and gossip strings for:
    --   Oribos, Bastion, Maldraxxus, Ardenweald, Revendreth, The Maw, Korthia, Zereth Mortis
    -- Legion: Reaves Module: Wormhole Generator Mode (itemID 144341/132523, spell 200061)
    -- Pending local verification of exact NPC ID and gossip strings for:
    --   Azsuna, Val'sharah, Highmountain, Stormheim, Suramar, Broken Shore
    -- Wrath of the Lich King: Wormhole Generator: Northrend (toyID 48933, spell 67833)
    -- Pending local verification of exact NPC ID (destinations: Borean Tundra, Howling Fjord, Sholazar Basin, Icecrown, Storm Peaks, Underground...)
}

-- Exact-text lookup for unique wormhole gossip strings when NPC ID is not yet pinned.
-- Verified from live in-game Wyrmhole Generator: Dragon Isles screenshot (NPC name: "Wyrmhole").
local wormholeByExactText = {
    ["Carelessly leap into the portal, you daredevil."] = "Random Zone",
    ["Pray return to the Waking Shores."] = "Waking Shores",
    ["Clomp your hooves, imaginary or otherwise, as you walk through."] = "Ohn'ahran Plains",
    ["Ensure your arrival at the Azure Span through sheer force of will."] = "Azure Span",
    ["Audibly spell out \"Thaldraszus\" backwards before jumping through."] = "Thaldraszus",
    ["Disregard the word \"Forbidden\" and venture to the Reach."] = "Forbidden Reach",
    ["Flip the portal horizontally and dive into it."] = "Zaralek Cavern",
    ["Close your eyes and snore loudly."] = "Emerald Dream",
}
local wormholeByName = {
    ["Wyrmhole"] = wormholeByExactText,
}
local wormholeScrollBox
local function RelabelWormholeRow(frame)
    if not AutomationEnabled() or (InCombatLockdown and InCombatLockdown()) then return end
    if not (UnitGUID and C_GossipInfo and C_GossipInfo.GetOptions) then return end
    local wormholeZones
    local guid = UnitGUID("npc")
    if not IsSecret(guid) and type(guid) == "string" then
        local npcIDStr = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
        if npcIDStr then
            wormholeZones = wormholeNPCs[tonumber(npcIDStr)]
        end
    end
    if not wormholeZones and UnitName then
        local npcName = UnitName("npc")
        if not IsSecret(npcName) and type(npcName) == "string" then
            wormholeZones = wormholeByName[npcName]
        end
    end
    if not frame or not frame:IsObjectType("Button") or not frame:IsShown()
        or frame:IsProtected() then return end
    local original, rowID = frame:GetText(), frame:GetID()
    if IsSecret(original) or IsSecret(rowID) or type(original) ~= "string" or type(rowID) ~= "number" then return end
    local zone = (wormholeZones and wormholeZones[original]) or wormholeByExactText[original]
    if not zone then return end
    local options = C_GossipInfo.GetOptions()
    if IsSecret(options) or type(options) ~= "table" then return end
    for _, option in ipairs(options) do
        if not IsSecret(option) and type(option) == "table"
            and not IsSecret(option.name) and not IsSecret(option.orderIndex)
            and option.name == original and option.orderIndex == rowID then
            frame:SetText(zone)
            return
        end
    end
end

local function RefreshWormholeLabels()
    if not (GossipFrame and GossipFrame.GreetingPanel and ScrollUtil
        and type(ScrollUtil.AddInitializedFrameCallback) == "function") then return end
    local scrollBox = GossipFrame.GreetingPanel.ScrollBox
    if not scrollBox or not scrollBox.GetFrames then return end
    if wormholeScrollBox ~= scrollBox then
        ScrollUtil.AddInitializedFrameCallback(scrollBox, function(_, frame)
            RelabelWormholeRow(frame)
        end, DialogQuesting)
        wormholeScrollBox = scrollBox
    end
    -- The native GOSSIP_SHOW handler may already have populated the rows.
    for _, frame in ipairs(scrollBox:GetFrames() or {}) do
        RelabelWormholeRow(frame)
    end
end

local function ShiftBypassHeld()
    return IsShiftKeyDown and IsShiftKeyDown() == true
end

local function ShouldAutomate()
    return AutomationEnabled() and not ShiftBypassHeld()
end

local function SelectGossipOption(optionInfo)
    if not optionInfo or not C_GossipInfo then return false end

    if optionInfo.orderIndex and type(C_GossipInfo.SelectOptionByIndex) == "function" then
        local ok = pcall(C_GossipInfo.SelectOptionByIndex, optionInfo.orderIndex)
        return ok
    end

    if optionInfo.gossipOptionID and type(C_GossipInfo.SelectOption) == "function" then
        local ok = pcall(C_GossipInfo.SelectOption, optionInfo.gossipOptionID)
        return ok
    end

    return false
end

local function IsQuestLabeledGossipOption(optionInfo)
    if not optionInfo or optionInfo.flags == nil then return false end
    if not (FlagsUtil and type(FlagsUtil.IsSet) == "function"
        and Enum and Enum.GossipOptionRecFlags and Enum.GossipOptionRecFlags.QuestLabelPrepend) then
        return false
    end
    local ok, value = pcall(FlagsUtil.IsSet, optionInfo.flags, Enum.GossipOptionRecFlags.QuestLabelPrepend)
    return ok and value == true
end

local function SelectModernGossipQuest()
    if not ShouldAutomate() or not C_GossipInfo then return false end

    local activeQuests = type(C_GossipInfo.GetActiveQuests) == "function" and C_GossipInfo.GetActiveQuests() or nil
    for _, quest in ipairs(activeQuests or {}) do
        if quest and quest.questID and quest.isComplete and type(C_GossipInfo.SelectActiveQuest) == "function" then
            pcall(C_GossipInfo.SelectActiveQuest, quest.questID)
            return true
        end
    end

    local availableQuests = type(C_GossipInfo.GetAvailableQuests) == "function" and C_GossipInfo.GetAvailableQuests() or nil
    for _, quest in ipairs(availableQuests or {}) do
        if quest and quest.questID and type(C_GossipInfo.SelectAvailableQuest) == "function" then
            pcall(C_GossipInfo.SelectAvailableQuest, quest.questID)
            return true
        end
    end

    local options = type(C_GossipInfo.GetOptions) == "function" and C_GossipInfo.GetOptions() or nil
    if type(options) ~= "table" or #options == 0 then return false end

    local questOption
    local questOptionCount = 0
    for _, optionInfo in ipairs(options) do
        if IsQuestLabeledGossipOption(optionInfo) then
            questOption = optionInfo
            questOptionCount = questOptionCount + 1
        end
    end

    if questOptionCount == 1 and SelectGossipOption(questOption) then
        return true
    end

    if #options == 1 then
        local optionInfo = options[1]
        local clickKey = optionInfo and (optionInfo.gossipOptionID or optionInfo.orderIndex)
        clickKey = clickKey and tostring(clickKey) or nil
        if clickKey and not gossipClicked[clickKey] then
            gossipClicked[clickKey] = true
            return SelectGossipOption(optionInfo)
        end
    end

    return false
end

local function SelectLegacyGreetingQuest()
    if not ShouldAutomate() then return false end

    if GetNumActiveQuests and GetActiveTitle and SelectActiveQuest then
        local activeQuestCount = GetNumActiveQuests() or 0
        for index = 1, activeQuestCount do
            local _, _, isComplete = GetActiveTitle(index)
            if isComplete then
                pcall(SelectActiveQuest, index)
                return true
            end
        end

        -- A legacy Current Quests list can expose several selectable active rows before any row
        -- reports complete. Mirror Blizzard's row-click transition to seed the existing quest flow.
        if activeQuestCount > 1 then
            pcall(SelectActiveQuest, 1)
            return true
        end
    end

    if GetNumAvailableQuests and SelectAvailableQuest then
        for index = 1, (GetNumAvailableQuests() or 0) do
            pcall(SelectAvailableQuest, index)
            return true
        end
    end

    return false
end

local function ScanGossipQuests()
    gossipQuestScanPending = false
    if SelectModernGossipQuest() then return end
    SelectLegacyGreetingQuest()
end

local function QueueGossipQuestScan(delay)
    if gossipQuestScanPending then return end
    gossipQuestScanPending = true

    if C_Timer and C_Timer.After then
        C_Timer.After(delay or 0, ScanGossipQuests)
    else
        ScanGossipQuests()
    end
end

local function QuestRequiresProtectedCost()
    if type(GetQuestMoneyToGet) == "function" then
        local ok, amount = pcall(GetQuestMoneyToGet)
        if ok and not IsSecret(amount) and (tonumber(amount) or 0) > 0 then return true end
    end

    if type(GetNumQuestCurrencies) == "function" then
        local ok, count = pcall(GetNumQuestCurrencies)
        if ok and not IsSecret(count) and (tonumber(count) or 0) > 0 then return true end
    end

    return false
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "Quest & Gossip Automation",
        category = "General",
        displayOrder = 25,
        defaultEnabled = true,
        alwaysOn = true,
        description = "Automatically handles routine quest and gossip interactions while BearMinimum is enabled. Hold Shift to handle a conversation manually. Quests that require gold or currency are never turned in automatically.",
        optionText = "Quest gossip automation Shift manual gold currency protected turn in single reward",
    })
end

local questFrame = CreateFrame("Frame")
for _, event in ipairs({
    "GOSSIP_SHOW",
    "GOSSIP_CLOSED",
    "QUEST_GREETING",
    "QUEST_DETAIL",
    "QUEST_PROGRESS",
    "QUEST_COMPLETE",
    "QUEST_ACCEPTED",
    "QUEST_TURNED_IN",
}) do
    questFrame:RegisterEvent(event)
end

questFrame:SetScript("OnEvent", function(_, event)
    if event == "GOSSIP_CLOSED" then
        wipe(gossipClicked)
        gossipQuestScanPending = false
        return
    end

    if event == "GOSSIP_SHOW" then RefreshWormholeLabels() end
    if not ShouldAutomate() then return end

    if event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then
        QueueGossipQuestScan(0)
    elseif event == "QUEST_DETAIL" then
        if AcceptQuest then pcall(AcceptQuest) end
    elseif event == "QUEST_PROGRESS" then
        if IsQuestCompletable and IsQuestCompletable() and not QuestRequiresProtectedCost() and CompleteQuest then
            pcall(CompleteQuest)
        end
    elseif event == "QUEST_COMPLETE" then
        local choices = GetNumQuestChoices and (GetNumQuestChoices() or 0) or 0
        if choices == 1 and GetQuestReward then
            pcall(GetQuestReward, 1)
        elseif choices == 0 and GetQuestReward then
            pcall(GetQuestReward, 0)
        end
    elseif event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" then
        QueueGossipQuestScan(0.1)
    end
end)
