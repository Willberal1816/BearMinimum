-- sole active build-context -> Default Gear Set runtime transaction owner.
-- The verified 1.7.203 selected-saved-loadout contract remains authoritative for loadout switches.
-- 12.1.0.1.40 extends that same one-shot transaction to specialization changes by reconciling the
-- newly active specialization's already-selected saved loadout after Blizzard confirms the spec change.
-- Manual gear changes after each one-shot context transition remain user-owned.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Correction = Runtime.TT080RuntimeCorrections or {}
Runtime.TT080RuntimeCorrections = Correction

local CONFIRM_MAX_ATTEMPTS = 60
local CONFIRM_INTERVAL = 0.10

local installed = false
local originalDiagnosticState
local requestGeneration = 0
local watchToken = 0
local pendingTargetID
local pendingName
local gearTransaction
local gearEventFrame
local specializationWatchToken = 0
local lastObservedSpecID
local AttemptGearTransaction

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
        provider:Event("TT080RuntimeCorrections", action, fields)
    end
end

local function Print(message)
    if BearMinimum and type(BearMinimum.Print) == "function" then
        BearMinimum.Print(message)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("BearMinimum: " .. tostring(message))
    end
end

local function GetProfiles()
    local profiles = Runtime.TalentLoadoutProfiles
    return type(profiles) == "table" and profiles or nil
end

local function GetCurrentLoadoutID()
    local profiles = GetProfiles()
    if not profiles or type(profiles.GetCurrentLoadoutID) ~= "function" then return nil end
    return NormalizeID(SafeCall(profiles.GetCurrentLoadoutID, profiles))
end

local function GetCurrentSpecID()
    local profiles = GetProfiles()
    if not profiles or type(profiles.GetCurrentSpecID) ~= "function" then return nil end
    return NormalizeID(SafeCall(profiles.GetCurrentSpecID, profiles))
end

local function GetMappedSetID(loadoutID)
    local profiles = GetProfiles()
    if not profiles or type(profiles.GetDefaultEquipmentSetID) ~= "function" then return nil end
    return NormalizeID(SafeCall(profiles.GetDefaultEquipmentSetID, profiles, loadoutID))
end

local function ResolveEquipmentSet(setID)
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
        and txn.generation == requestGeneration
        and SameID(GetCurrentLoadoutID(), txn.targetID)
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
            local set = ResolveEquipmentSet(txn.setID)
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

    local set = ResolveEquipmentSet(txn.setID)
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

    local after = ResolveEquipmentSet(set.id)
    if after and after.isEquipped then
        CompleteGearTransaction("api-return-confirmed")
        return
    end

    if setWasEquipped == true or txn.sawPending == true then
        txn.awaitingSwap = true
        C_Timer.After(0.25, function()
            if gearTransaction ~= txn then return end
            local settled = ResolveEquipmentSet(txn.setID)
            if settled and settled.isEquipped then
                CompleteGearTransaction("bounded-post-request-confirmation")
            else
                FailGearTransaction("swap-completion-missing", "Default Gear Set did not finish equipping: " .. tostring(txn.setName))
            end
        end)
        return
    end

    local afterBlockReason = GearRequestBlockReason(set.id)
    if afterBlockReason == "combat" or afterBlockReason == "casting"
        or afterBlockReason == "channeling" or afterBlockReason == "locked-items" then
        txn.requestCount = 0
        txn.waitReason = afterBlockReason
        return
    end

    FailGearTransaction("api-returned-false", "Default Gear Set was not accepted by Blizzard: " .. tostring(set.name))
end

local function StartGearTransaction(generation, targetID)
    if generation ~= requestGeneration then return end
    CancelGearTransaction("superseded")

    local setID = GetMappedSetID(targetID)
    if setID == nil then
        DiagnosticEvent("DEFAULT_GEAR_SKIPPED", {
            generation = generation,
            configID = targetID,
            reason = "none-configured",
        })
        return
    end

    local set = ResolveEquipmentSet(setID)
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
            AttemptGearTransaction("selected-loadout-confirmed")
        end
    end)
end

local function WatchRequestedLoadout(token, generation, targetID, reason, attempt)
    if token ~= watchToken or generation ~= requestGeneration
        or pendingTargetID == nil or not SameID(pendingTargetID, targetID) then return end

    local selectedID = GetCurrentLoadoutID()
    if SameID(selectedID, targetID) then
        DiagnosticEvent("LOADOUT_SWITCH_CONFIRMED", {
            generation = generation,
            targetConfigID = targetID,
            selectedConfigID = selectedID,
            reason = tostring(reason or "selected-loadout-watch"),
        })
        pendingTargetID = nil
        pendingName = nil
        StartGearTransaction(generation, targetID)
        return
    end

    attempt = tonumber(attempt) or 1
    if attempt >= CONFIRM_MAX_ATTEMPTS then
        DiagnosticEvent("LOADOUT_SWITCH_UNCONFIRMED", {
            generation = generation,
            targetConfigID = targetID,
            selectedConfigID = selectedID,
            reason = tostring(reason or "bounded-selected-loadout-watch"),
        })
        pendingTargetID = nil
        pendingName = nil
        return
    end

    C_Timer.After(CONFIRM_INTERVAL, function()
        WatchRequestedLoadout(token, generation, targetID, reason, attempt + 1)
    end)
end

local function StartLoadoutWatch(generation, targetID, reason)
    watchToken = watchToken + 1
    local token = watchToken
    C_Timer.After(0, function()
        WatchRequestedLoadout(token, generation, targetID, reason, 1)
    end)
end

local function WatchSpecializationLoadout(token, previousSpecID, reason, attempt)
    if token ~= specializationWatchToken then return end

    local currentSpecID = GetCurrentSpecID()
    if currentSpecID ~= nil and previousSpecID ~= nil and SameID(currentSpecID, previousSpecID) then
        return
    end

    local targetID = currentSpecID ~= nil and GetCurrentLoadoutID() or nil
    if currentSpecID ~= nil and targetID ~= nil then
        lastObservedSpecID = currentSpecID
        requestGeneration = requestGeneration + 1
        watchToken = watchToken + 1
        CancelGearTransaction("specialization-changed")
        pendingTargetID = nil
        pendingName = nil

        DiagnosticEvent("SPECIALIZATION_GEAR_CONTEXT_CONFIRMED", {
            generation = requestGeneration,
            specializationID = currentSpecID,
            targetConfigID = targetID,
            reason = tostring(reason or "active-player-specialization-changed"),
        })
        StartGearTransaction(requestGeneration, targetID)
        return
    end

    attempt = tonumber(attempt) or 1
    if attempt >= CONFIRM_MAX_ATTEMPTS then
        DiagnosticEvent("SPECIALIZATION_GEAR_CONTEXT_UNCONFIRMED", {
            generation = requestGeneration,
            specializationID = currentSpecID,
            reason = tostring(reason or "bounded-specialization-watch"),
        })
        return
    end

    C_Timer.After(CONFIRM_INTERVAL, function()
        WatchSpecializationLoadout(token, previousSpecID, reason, attempt + 1)
    end)
end

local function StartSpecializationWatch(reason)
    specializationWatchToken = specializationWatchToken + 1
    local token = specializationWatchToken
    local previousSpecID = lastObservedSpecID
    C_Timer.After(0, function()
        WatchSpecializationLoadout(token, previousSpecID, reason, 1)
    end)
end

local function InstallOwner()
    if installed then return true end
    local profiles = GetProfiles()
    if not profiles then return false end

    originalDiagnosticState = profiles.GetDiagnosticState
    if lastObservedSpecID == nil then lastObservedSpecID = GetCurrentSpecID() end

    profiles.BeginRequestedSwitch = function(_, loadoutID, loadoutName)
        loadoutID = NormalizeID(loadoutID)
        if loadoutID == nil then return false end

        requestGeneration = requestGeneration + 1
        watchToken = watchToken + 1
        CancelGearTransaction("new-loadout-request")
        pendingTargetID = loadoutID
        pendingName = tostring(loadoutName or "")

        DiagnosticEvent("LOADOUT_SWITCH_REQUESTED", {
            generation = requestGeneration,
            targetConfigID = pendingTargetID,
            loadoutName = pendingName,
        })
        StartLoadoutWatch(requestGeneration, pendingTargetID, "requested-switch-watch")
        return true
    end

    profiles.CancelRequestedSwitch = function(_, reason)
        if pendingTargetID ~= nil then
            DiagnosticEvent("LOADOUT_SWITCH_CANCELLED", {
                generation = requestGeneration,
                targetConfigID = pendingTargetID,
                reason = tostring(reason or "unknown"),
            })
        end
        watchToken = watchToken + 1
        pendingTargetID = nil
        pendingName = nil
        CancelGearTransaction(reason or "loadout-switch-cancelled")
    end

    profiles.ConfirmRequestedSwitch = function(_, loadoutID, reason)
        local targetID = NormalizeID(loadoutID or pendingTargetID)
        if targetID == nil or pendingTargetID == nil or not SameID(targetID, pendingTargetID) then return false end
        StartLoadoutWatch(requestGeneration, targetID, reason or "selected-loadout-signal")
        return true
    end

    profiles.GetDiagnosticState = function(self)
        local state = type(originalDiagnosticState) == "function" and SafeCall(originalDiagnosticState, self) or nil
        if type(state) ~= "table" then state = {} end
        state.pendingConfigID = pendingTargetID
        state.selectedSavedLoadoutConfirmation = true
        state.activeTalentStateConfirmation = false
        state.boundedLoadoutConfirmation = true
        state.defaultGearOneShot = true
        state.defaultGearTransactionOwner = false
        state.defaultGearTransactionOwnerName = "TT080RuntimeCorrections"
        state.gearTransactionActive = gearTransaction ~= nil
        state.gearTransactionConfigID = gearTransaction and gearTransaction.targetID or nil
        state.gearTransactionSetID = gearTransaction and gearTransaction.setID or nil
        state.manualGearOverridePreserved = true
        state.specializationGearReconcile = true
        state.specializationWatchEvent = "ACTIVE_PLAYER_SPECIALIZATION_CHANGED"
        return state
    end

    installed = true
    DiagnosticEvent("LOADOUT_GEAR_OWNER_INSTALLED", {
        selectedSavedLoadoutPrimary = true,
        strictActiveImportStringGate = false,
        equipmentSwapCompletionEvent = true,
        specializationGearReconcile = true,
    })
    return true
end

function Correction:Refresh()
    return InstallOwner()
end

function Correction:GetDiagnosticState()
    return {
        loadoutGearOwner = true,
        loadoutGearOwnerName = "TT080RuntimeCorrections",
        strictActiveImportStringGate = false,
        selectedSavedLoadoutPrimary = true,
        membershipOwner = "AssistedCombatHUDResourceVisibility",
        boundedLoadoutConfirmation = true,
        equipmentSetReturnVerified = true,
        equipmentSwapCompletionEvent = true,
        explicitResourceTracking = true,
        gearTransactionActive = gearTransaction ~= nil,
        specializationGearReconcile = true,
        specializationWatchEvent = "ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
        idlePolling = false,
    }
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "ADDON_LOADED",
    "ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
}) do
    eventFrame:RegisterEvent(event)
end
eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "BearMinimum" then return end
    InstallOwner()
    if event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" then
        StartSpecializationWatch(event)
    end
end)

InstallOwner()
C_Timer.After(0.20, InstallOwner)
