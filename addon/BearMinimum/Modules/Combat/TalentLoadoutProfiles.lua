-- saved talent-loadout -> Default Gear Set mapping and one-shot transaction owner.
-- Gear moves only after the requested saved loadout is selected and Blizzard's active talents match it.
-- EQUIPMENT_SWAP_FINISHED is authoritative completion. After one completion, manual gear is user-owned.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Profiles = Runtime.TalentLoadoutProfiles or {}
Runtime.TalentLoadoutProfiles = Profiles

local PROFILE_SCHEMA_VERSION = 2
local CONFIRM_MAX_ATTEMPTS = 60
local CONFIRM_INTERVAL = 0.10

local pendingID
local pendingName
local switchGeneration = 0
local confirmationToken = 0
local completedGearGeneration = -1
local gearTransaction
local gearEventFrame

local SafeCall = BM_SafeCall

local function NormalizeID(value)
    if value == nil then return nil end
    return tonumber(value) or tostring(value)
end

local function SameID(a, b)
    if a == nil or b == nil then return a == b end
    return tostring(a) == tostring(b)
end

local function DiagnosticEvent(action, fields)
    local provider = BearMinimum.EnhancedDiagnostics
    if type(provider) == "table" and type(provider.Event) == "function" then
        provider:Event("TalentLoadoutProfiles", action, fields)
    end
end

local function Print(message)
    if BearMinimum and type(BearMinimum.Print) == "function" then
        BearMinimum.Print(message)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("BearMinimum: " .. tostring(message))
    end
end

local function GetStore()
    local root = BM_DB and BM_DB()
    if not root then return nil end
    root.talentLoadoutProfiles = root.talentLoadoutProfiles or {}
    local store = root.talentLoadoutProfiles
    store.schemaVersion = PROFILE_SCHEMA_VERSION
    store.profiles = store.profiles or {}
    return store
end

local function GetCurrentSpecID()
    if type(GetSpecialization) ~= "function" or type(GetSpecializationInfo) ~= "function" then return nil end
    local index = SafeCall(GetSpecialization)
    return type(index) == "number" and NormalizeID(SafeCall(GetSpecializationInfo, index)) or nil
end

local function GetLastSelectedSavedLoadoutID()
    local specID = GetCurrentSpecID()
    if specID == nil or not C_ClassTalents or type(C_ClassTalents.GetLastSelectedSavedConfigID) ~= "function" then return nil end
    return NormalizeID(SafeCall(C_ClassTalents.GetLastSelectedSavedConfigID, specID))
end

local function ActiveTalentsMatchLoadout(loadoutID)
    loadoutID = NormalizeID(loadoutID)
    if loadoutID == nil or not C_ClassTalents or type(C_ClassTalents.GetActiveConfigID) ~= "function" then return nil end

    local activeConfigID = NormalizeID(SafeCall(C_ClassTalents.GetActiveConfigID))
    if activeConfigID == nil then return nil end
    if SameID(activeConfigID, loadoutID) then return true end

    if not C_Traits or type(C_Traits.GenerateImportString) ~= "function" then return nil end
    local activeString = SafeCall(C_Traits.GenerateImportString, activeConfigID)
    local targetString = SafeCall(C_Traits.GenerateImportString, loadoutID)
    if type(activeString) ~= "string" or activeString == ""
        or type(targetString) ~= "string" or targetString == "" then return nil end
    return activeString == targetString
end

local function ProfileKey(loadoutID)
    loadoutID = NormalizeID(loadoutID)
    return loadoutID ~= nil and ("config:" .. tostring(loadoutID)) or nil
end

local function EnsureProfile(loadoutID)
    local store = GetStore()
    local key = ProfileKey(loadoutID)
    if not store or not key then return nil end
    local profile = store.profiles[key]
    if type(profile) ~= "table" then
        profile = { configID = NormalizeID(loadoutID) }
        store.profiles[key] = profile
    end
    profile.configID = NormalizeID(loadoutID)
    return profile
end

local function GetEquipmentSet(setID)
    setID = NormalizeID(setID)
    if setID == nil or not C_EquipmentSet
        or type(C_EquipmentSet.GetEquipmentSetIDs) ~= "function"
        or type(C_EquipmentSet.GetEquipmentSetInfo) ~= "function" then return nil end

    local ids = SafeCall(C_EquipmentSet.GetEquipmentSetIDs)
    if type(ids) ~= "table" then return nil end
    for _, candidate in ipairs(ids) do
        if SameID(candidate, setID) then
            local name, icon, returnedID, isEquipped = SafeCall(C_EquipmentSet.GetEquipmentSetInfo, candidate)
            if type(name) == "string" and name ~= "" then
                return {
                    id = NormalizeID(returnedID or candidate),
                    name = name,
                    icon = icon,
                    isEquipped = isEquipped == true,
                }
            end
        end
    end
    return nil
end

local function GetCurrentLoadouts()
    local loadouts = {}
    local specID = GetCurrentSpecID()
    if specID == nil or not C_ClassTalents or type(C_ClassTalents.GetConfigIDsBySpecID) ~= "function" then return loadouts end

    local ids = SafeCall(C_ClassTalents.GetConfigIDsBySpecID, specID)
    if type(ids) ~= "table" then return loadouts end
    for _, configID in ipairs(ids) do
        local info = C_Traits and type(C_Traits.GetConfigInfo) == "function" and SafeCall(C_Traits.GetConfigInfo, configID) or nil
        local name = type(info) == "table" and info.name or nil
        if type(name) == "string" and name ~= "" then
            loadouts[#loadouts + 1] = { id = NormalizeID(configID), name = name }
        end
    end
    table.sort(loadouts, function(a, b) return tostring(a.name):lower() < tostring(b.name):lower() end)
    return loadouts
end

local function CancelGearTransaction(reason)
    local txn = gearTransaction
    if not txn then return end
    DiagnosticEvent("DEFAULT_GEAR_TRANSACTION_CANCELLED", {
        generation = txn.generation,
        configID = txn.targetID,
        equipmentSetID = txn.setID,
        reason = tostring(reason or "unknown"),
    })
    gearTransaction = nil
end

local function CompleteGearTransaction(reason)
    local txn = gearTransaction
    if not txn then return end
    completedGearGeneration = txn.generation
    DiagnosticEvent("DEFAULT_GEAR_CONFIRMED", {
        generation = txn.generation,
        configID = txn.targetID,
        equipmentSetID = txn.setID,
        equipmentSetName = txn.setName,
        reason = tostring(reason or "equipment-swap-finished"),
    })
    gearTransaction = nil
end

local function FailGearTransaction(reason, message)
    local txn = gearTransaction
    if not txn then return end
    DiagnosticEvent("DEFAULT_GEAR_FAILED", {
        generation = txn.generation,
        configID = txn.targetID,
        equipmentSetID = txn.setID,
        equipmentSetName = txn.setName,
        reason = tostring(reason or "unknown"),
    })
    gearTransaction = nil
    if message then Print(message) end
end

local function TransactionStillMatches(txn)
    return txn ~= nil
        and gearTransaction == txn
        and txn.generation == switchGeneration
        and SameID(GetLastSelectedSavedLoadoutID(), txn.targetID)
        and ActiveTalentsMatchLoadout(txn.targetID) == true
end

local function GearRequestBlockReason(setID)
    if InCombatLockdown and InCombatLockdown() == true then return "combat" end
    if C_EquipmentSet and type(C_EquipmentSet.CanUseEquipmentSets) == "function"
        and SafeCall(C_EquipmentSet.CanUseEquipmentSets) == false then return "equipment-sets-unavailable" end
    if type(UnitCastingInfo) == "function" and UnitCastingInfo("player") ~= nil then return "casting" end
    if type(UnitChannelInfo) == "function" and UnitChannelInfo("player") ~= nil then return "channeling" end
    if C_EquipmentSet and type(C_EquipmentSet.EquipmentSetContainsLockedItems) == "function"
        and SafeCall(C_EquipmentSet.EquipmentSetContainsLockedItems, setID) == true then return "locked-items" end
    return nil
end

local AttemptGearTransaction

local function EnsureGearEventFrame()
    if gearEventFrame or type(CreateFrame) ~= "function" then return gearEventFrame end
    gearEventFrame = CreateFrame("Frame")
    for _, event in ipairs({
        "EQUIPMENT_SWAP_PENDING",
        "EQUIPMENT_SWAP_FINISHED",
        "EQUIPMENT_SETS_CHANGED",
        "ITEM_UNLOCKED",
        "PLAYER_REGEN_ENABLED",
        "SELECTED_LOADOUT_CHANGED",
        "UNIT_SPELLCAST_STOP",
        "UNIT_SPELLCAST_SUCCEEDED",
        "UNIT_SPELLCAST_FAILED",
        "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_CHANNEL_STOP",
    }) do
        gearEventFrame:RegisterEvent(event)
    end

    gearEventFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
        local txn = gearTransaction
        if not txn then return end

        if event == "SELECTED_LOADOUT_CHANGED" then
            if not TransactionStillMatches(txn) then CancelGearTransaction("target-changed") end
            return
        end

        if event == "EQUIPMENT_SWAP_PENDING" then
            if (txn.requestCount or 0) > 0 then txn.sawPending = true end
            return
        end

        if event == "EQUIPMENT_SWAP_FINISHED" then
            if (txn.requestCount or 0) < 1 and txn.sawPending ~= true then return end
            local result, setID = arg1, NormalizeID(arg2)
            if setID ~= nil and not SameID(setID, txn.setID) then return end
            if result == true then
                CompleteGearTransaction("equipment-swap-finished")
            else
                FailGearTransaction("equipment-swap-failed", "Default Gear Set failed to equip: " .. tostring(txn.setName))
            end
            return
        end

        if event == "EQUIPMENT_SETS_CHANGED" then
            local set = GetEquipmentSet(txn.setID)
            if set and set.isEquipped then CompleteGearTransaction("equipment-sets-changed") end
            return
        end

        if event == "PLAYER_REGEN_ENABLED" and txn.waitReason == "combat" then
            AttemptGearTransaction("PLAYER_REGEN_ENABLED")
            return
        end

        if event == "ITEM_UNLOCKED" and txn.waitReason == "locked-items" then
            AttemptGearTransaction("ITEM_UNLOCKED")
            return
        end

        if event:match("^UNIT_SPELLCAST") and arg1 == "player"
            and (txn.waitReason == "casting" or txn.waitReason == "channeling") then
            AttemptGearTransaction(event)
        end
    end)
    return gearEventFrame
end

AttemptGearTransaction = function(reason)
    local txn = gearTransaction
    if not txn then return end
    if not TransactionStillMatches(txn) then
        CancelGearTransaction("target-changed")
        return
    end

    local set = GetEquipmentSet(txn.setID)
    if not set then
        FailGearTransaction("missing-set", "The Default Gear Set mapped to this talent loadout no longer exists.")
        return
    end

    txn.setID = set.id
    txn.setName = set.name
    if set.isEquipped then
        CompleteGearTransaction("already-equipped")
        return
    end

    local blockReason = GearRequestBlockReason(set.id)
    if blockReason ~= nil then
        if blockReason == "equipment-sets-unavailable" then
            FailGearTransaction(blockReason, "Equipment sets are currently unavailable.")
            return
        end
        if txn.waitReason ~= blockReason then
            txn.waitReason = blockReason
            DiagnosticEvent("DEFAULT_GEAR_WAITING", {
                generation = txn.generation,
                configID = txn.targetID,
                equipmentSetID = txn.setID,
                reason = blockReason,
            })
        end
        return
    end

    txn.waitReason = nil
    txn.sawPending = false
    txn.requestCount = (txn.requestCount or 0) + 1
    if txn.requestCount > 1 then
        FailGearTransaction("duplicate-request-blocked")
        return
    end

    if not C_EquipmentSet or type(C_EquipmentSet.UseEquipmentSet) ~= "function" then
        FailGearTransaction("api-unavailable", "Equipment set API is unavailable.")
        return
    end

    local callOK, setWasEquipped = pcall(C_EquipmentSet.UseEquipmentSet, set.id)
    if gearTransaction ~= txn then return end

    DiagnosticEvent("DEFAULT_GEAR_REQUESTED", {
        generation = txn.generation,
        configID = txn.targetID,
        equipmentSetID = set.id,
        equipmentSetName = set.name,
        trigger = tostring(reason or "loadout-confirmed"),
        apiCallSucceeded = callOK,
        setWasEquipped = setWasEquipped == true,
        swapPendingObserved = txn.sawPending == true,
    })

    if not callOK then
        FailGearTransaction("api-call-failed", "Unable to equip Default Gear Set: " .. tostring(set.name))
        return
    end

    local after = GetEquipmentSet(set.id)
    if after and after.isEquipped then
        CompleteGearTransaction("api-return-confirmed")
        return
    end

    if setWasEquipped == true or txn.sawPending == true then
        txn.awaitingSwap = true
        return
    end

    local afterBlockReason = GearRequestBlockReason(set.id)
    if afterBlockReason == "combat" or afterBlockReason == "casting"
        or afterBlockReason == "channeling" or afterBlockReason == "locked-items" then
        -- State changed during the request. Retry once only when that exact blocker clears.
        txn.requestCount = 0
        txn.waitReason = afterBlockReason
        return
    end

    FailGearTransaction("api-returned-false", "Default Gear Set was not accepted by Blizzard: " .. tostring(set.name))
end

local function StartDefaultGearTransaction(generation, targetID)
    if generation ~= switchGeneration then return end
    CancelGearTransaction("superseded")

    local profile = EnsureProfile(targetID)
    local setID = profile and NormalizeID(profile.defaultEquipmentSetID) or nil
    if setID == nil then
        completedGearGeneration = generation
        DiagnosticEvent("DEFAULT_GEAR_SKIPPED", {
            generation = generation,
            configID = targetID,
            reason = "none-configured",
        })
        return
    end

    local set = GetEquipmentSet(setID)
    if not set then
        DiagnosticEvent("DEFAULT_GEAR_FAILED", {
            generation = generation,
            configID = targetID,
            equipmentSetID = setID,
            reason = "missing-set",
        })
        Print("The Default Gear Set mapped to this talent loadout no longer exists.")
        return
    end

    gearTransaction = {
        generation = generation,
        targetID = NormalizeID(targetID),
        setID = set.id,
        setName = set.name,
        requestCount = 0,
    }
    EnsureGearEventFrame()

    C_Timer.After(0, function()
        if gearTransaction and gearTransaction.generation == generation then
            AttemptGearTransaction("loadout-confirmed")
        end
    end)
end

local function ConfirmGeneration(token, generation, targetID, reason, attempt)
    if token ~= confirmationToken or generation ~= switchGeneration
        or pendingID == nil or not SameID(pendingID, targetID) then return end

    local selectedID = GetLastSelectedSavedLoadoutID()
    local talentsMatch = ActiveTalentsMatchLoadout(targetID)
    if SameID(selectedID, targetID) and talentsMatch == true then
        DiagnosticEvent("LOADOUT_SWITCH_CONFIRMED", {
            generation = generation,
            targetConfigID = targetID,
            selectedConfigID = selectedID,
            activeTalentsMatch = true,
            reason = tostring(reason or "active-talent-confirmed"),
        })
        pendingID = nil
        pendingName = nil
        StartDefaultGearTransaction(generation, targetID)
        return
    end

    attempt = tonumber(attempt) or 1
    if attempt >= CONFIRM_MAX_ATTEMPTS then
        DiagnosticEvent("LOADOUT_SWITCH_UNCONFIRMED", {
            generation = generation,
            targetConfigID = targetID,
            selectedConfigID = selectedID,
            activeTalentsMatch = talentsMatch,
            reason = tostring(reason or "bounded-active-talent-watch"),
        })
        pendingID = nil
        pendingName = nil
        return
    end

    C_Timer.After(CONFIRM_INTERVAL, function()
        ConfirmGeneration(token, generation, targetID, reason, attempt + 1)
    end)
end

local function StartConfirmationWatch(generation, targetID, reason)
    confirmationToken = confirmationToken + 1
    local token = confirmationToken
    C_Timer.After(0, function()
        ConfirmGeneration(token, generation, targetID, reason, 1)
    end)
end

function Profiles:GetCurrentLoadoutID()
    return GetLastSelectedSavedLoadoutID()
end

function Profiles:GetCurrentSpecID()
    return GetCurrentSpecID()
end

function Profiles:GetCurrentLoadouts()
    return GetCurrentLoadouts()
end

function Profiles:GetDefaultEquipmentSetID(loadoutID)
    local store = GetStore()
    local key = ProfileKey(loadoutID)
    local profile = store and key and store.profiles[key] or nil
    return type(profile) == "table" and NormalizeID(profile.defaultEquipmentSetID) or nil
end

function Profiles:SetDefaultEquipmentSetID(loadoutID, setID)
    local profile = EnsureProfile(loadoutID)
    if not profile then return false end
    profile.defaultEquipmentSetID = NormalizeID(setID)
    DiagnosticEvent("DEFAULT_GEAR_MAPPING_CHANGED", {
        configID = NormalizeID(loadoutID),
        equipmentSetID = profile.defaultEquipmentSetID,
        mapped = profile.defaultEquipmentSetID ~= nil,
    })
    return true
end

function Profiles:BeginRequestedSwitch(loadoutID, loadoutName)
    loadoutID = NormalizeID(loadoutID)
    if loadoutID == nil then return false end

    switchGeneration = switchGeneration + 1
    confirmationToken = confirmationToken + 1
    CancelGearTransaction("new-loadout-request")
    pendingID = loadoutID
    pendingName = tostring(loadoutName or "")

    DiagnosticEvent("LOADOUT_SWITCH_REQUESTED", {
        generation = switchGeneration,
        targetConfigID = pendingID,
        loadoutName = pendingName,
    })
    StartConfirmationWatch(switchGeneration, pendingID, "requested-switch-watch")
    return true
end

function Profiles:CancelRequestedSwitch(reason)
    if pendingID ~= nil then
        DiagnosticEvent("LOADOUT_SWITCH_CANCELLED", {
            generation = switchGeneration,
            targetConfigID = pendingID,
            reason = tostring(reason or "unknown"),
        })
    end
    confirmationToken = confirmationToken + 1
    pendingID = nil
    pendingName = nil
    CancelGearTransaction(reason or "loadout-switch-cancelled")
end

function Profiles:ConfirmRequestedSwitch(loadoutID, reason)
    local targetID = NormalizeID(loadoutID or pendingID)
    if targetID == nil or pendingID == nil or not SameID(targetID, pendingID) then return false end
    StartConfirmationWatch(switchGeneration, targetID, reason or "selected-loadout-signal")
    return true
end

function Profiles:GetDiagnosticState()
    local store = GetStore()
    local profileCount = 0
    if store and type(store.profiles) == "table" then
        for _ in pairs(store.profiles) do profileCount = profileCount + 1 end
    end
    return {
        schemaVersion = PROFILE_SCHEMA_VERSION,
        profileCount = profileCount,
        pendingConfigID = pendingID,
        requestedSwitchSignal = "PlayerContextMenu",
        selectedSavedLoadoutConfirmation = true,
        activeTalentStateConfirmation = true,
        boundedLoadoutConfirmation = true,
        defaultGearOneShot = true,
        defaultGearTransactionOwner = true,
        equipmentSwapCompletionEvent = true,
        gearTransactionActive = gearTransaction ~= nil,
        gearTransactionConfigID = gearTransaction and gearTransaction.targetID or nil,
        gearTransactionSetID = gearTransaction and gearTransaction.setID or nil,
        completedGearGeneration = completedGearGeneration,
        manualGearOverridePreserved = true,
        customItemsLoadoutScoped = false,
        idlePolling = false,
    }
end
