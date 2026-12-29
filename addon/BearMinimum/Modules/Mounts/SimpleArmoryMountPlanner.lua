-- TT-126: Simple Armory mount-route import, independent BearMinimum implementation.
-- Historical MRP was consulted for the published TEXT FORMAT only. No MRP code
-- or licensed assets are embedded here. No Blizzard frame or map is hooked.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}
local Planner = BearMinimum.SimpleArmoryMountPlanner or {}
BearMinimum.SimpleArmoryMountPlanner = Planner

local MAX_INPUT = 65000
local MAX_STEPS = 600
local MAX_REWARDS = 900
local MAX_TEXT = 380
local collectedCache
local lastEncounterKey
local pendingEncounter
local portalState
local function Secret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) or false
end
local function Clean(text)
    if type(text) ~= "string" then return "" end
    return (text:gsub("\r", ""):gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function Short(text)
    text = Clean(text)
    return text:sub(1, MAX_TEXT)
end
local function Key(text)
    return Clean(text):lower():gsub("[%s%p]+", " ")
end
local function PlayerKey()
    local name, realm
    if type(UnitFullName) == "function" then
        name, realm = UnitFullName("player")
    else
        name = UnitName and UnitName("player")
        realm = GetRealmName and GetRealmName()
    end
    if Secret(name) or type(name) ~= "string" or name == "" then return nil end
    if Secret(realm) or type(realm) ~= "string" or realm == "" then
        realm = (GetRealmName and GetRealmName()) or ""
    end
    if Secret(realm) then return nil end
    return tostring(realm) .. "/" .. name
end
-- .45 could mistake later numbered travel rows for boss/mount rewards.
-- Repair obvious bad rows non-destructively on first load so re-import is not
-- mandatory. Keep the old data as a one-time recovery copy.
local function RecoverStoredTravelRows(route)
    if route.travelRowsRepaired then return end
    route.travelRowsRepaired = true
    local newSteps, repaired = {}, false
    local oldSteps = route.steps
    local recoverySteps = {}
    for _, step in ipairs(oldSteps or {}) do
        local original = step.rewards or {}
        local originalRewards = {}
        for i, reward in ipairs(original) do
            originalRewards[i] = {source=reward.source,mount=reward.mount,note=reward.note}
        end
        recoverySteps[#recoverySteps+1] = {
            sourceNumber=step.sourceNumber,action=step.action,
            rewards=originalRewards,notes=step.notes,waypoint=step.waypoint
        }
        local kept, add = {}, {}
        for _, reward in ipairs(original) do
            local value = Clean(reward.mount)
            local stepNo, action = value:match("^(%d+)%s+(.+)$")
            if not stepNo and type(reward.source) == "string" then
                local n = Clean(reward.source):match("^(%d+)$")
                if n then stepNo, action = n, value end
            end
            local verb = action and action:lower()
            local isTravel = verb and (verb:match("^hearthstone%s") or verb:match("^portal%s")
                or verb:match("^fly%s") or verb:match("^walk%s") or verb:match("^run%s")
                or verb:match("^take%s") or verb:match("^teleport%s") or verb:match("^kill%s"))
            if isTravel then
                add[#add+1] = {sourceNumber=tonumber(stepNo), action=Short(action), rewards={}, notes={}}
                repaired = true
            else
                kept[#kept+1] = reward
            end
        end
        if #kept ~= #original then step.rewards = kept end
        newSteps[#newSteps+1] = step
        for _, extra in ipairs(add) do newSteps[#newSteps+1] = extra end
    end
    if repaired then
        route.preRepairBackup = {
            steps = recoverySteps, current = route.current,
            completed = route.completed, skipped = route.skipped
        }
        route.steps = newSteps
    end
end


-- Correct previously imported numbered travel instructions that were stored as
-- mount rewards. Preserve every prior step's completion, skipped status, and
-- boss evidence by remapping indices. Retain the original route for recovery.
local function NumberedTravelReward(reward)
    if type(reward) ~= "table" then return nil end
    local value = Clean(reward.mount)
    local source, note = Clean(reward.source), Clean(reward.note)
    local number, action = value:match("^(%d+)%s+(.+)$")
    if not number and source:match("^%d+$") then
        number, action = source, value
    end
    if not number and value:match("^%d+$") then
        number, action = value, note
        note = ""
    end
    local verb = action and action:lower()
    if not verb or not (verb:match("^use%s") or verb:match("^hearthstone%s")
        or verb:match("^portal%s") or verb:match("^fly%s")
        or verb:match("^walk%s") or verb:match("^run%s")
        or verb:match("^take%s") or verb:match("^teleport%s")
        or verb:match("^kill%s") or verb:match("^flightpath%s"))
    then return nil end
    return tonumber(number), Short(action), Short(note)
end
local function RepairMisplacedTravelV47(route)
    if route.misplacedTravelV47Repaired then return end
    local original = route.steps
    local repaired, changed, oldToNew = {}, false, {}
    for index, step in ipairs(original) do
        local cleanStep, kept, extra = {}, {}, {}
        for key, value in pairs(step) do cleanStep[key] = value end
        for _, reward in ipairs(step.rewards or {}) do
            local stepNumber, action, instructionNote = NumberedTravelReward(reward)
            if stepNumber then
                changed = true
                local alreadyExists = false
                for _, other in ipairs(original) do
                    if other.sourceNumber == stepNumber
                        and Key(other.action) == Key(action) then
                        alreadyExists = true
                        break
                    end
                end
                if not alreadyExists then
                    extra[#extra+1] = {
                        sourceNumber = stepNumber, action = action,
                        notes = instructionNote ~= "" and {instructionNote} or {},
                        rewards = {},
                    }
                end
            else
                kept[#kept+1] = reward
            end
        end
        cleanStep.rewards = kept
        oldToNew[index] = #repaired + 1
        repaired[#repaired+1] = cleanStep
        table.sort(extra, function(a, b) return a.sourceNumber < b.sourceNumber end)
        for _, newStep in ipairs(extra) do
            repaired[#repaired+1] = newStep
        end
    end
    route.misplacedTravelV47Repaired = true
    if not changed then return end
    local done, skipped, bosses = {}, {}, {}
    for oldIndex, newIndex in pairs(oldToNew) do
        if route.completed[oldIndex] then done[newIndex] = true end
        if route.skipped[oldIndex] then skipped[newIndex] = true end
        if route.killedBosses and route.killedBosses[oldIndex] then
            bosses[newIndex] = route.killedBosses[oldIndex]
        end
    end
    route.preV47TravelRepair = {
        steps = original, current = route.current,
        completed = route.completed, skipped = route.skipped,
        killedBosses = route.killedBosses,
    }
    route.steps = repaired
    route.current = oldToNew[route.current] or route.current
    route.completed, route.skipped, route.killedBosses = done, skipped, bosses
end


-- The character's SavedVariables survive /reload, logout and login. Reset
-- epochs come from the game server (not local calendar day assumptions).
-- If the API is unavailable, never erase or advance a saved progression.
local function NextResetEpoch(kind)
    local calendar=C_DateAndTime
    local getter=calendar and calendar[kind=="weekly"
        and "GetSecondsUntilWeeklyReset" or "GetSecondsUntilDailyReset"]
    if type(getter)~="function" or type(time)~="function" then return nil end
    local ok,seconds=pcall(getter)
    if not ok or Secret(seconds) or type(seconds)~="number"
        or seconds<=0 or seconds>8*86400 then return nil end
    return time()+math.floor(seconds)
end
local function IsExplicitDailyFarm(step)
    if type(step)~="table" or type(step.action)~="string"
        or not step.action:lower():find("(dungeon)",1,true) then return false end
    local notes=table.concat(step.notes or {}," "):lower()
    for _,reward in ipairs(step.rewards or {}) do
        notes=notes.." "..tostring(reward.note or ""):lower()
    end
    return notes:find("heroic only",1,true)~=nil
        and notes:find("normal and heroic",1,true)==nil
end
local function RefreshResetCycles(route)
    local weekly=NextResetEpoch("weekly")
    if weekly then
        local before=tonumber(route.weeklyResetAt)
        if before and weekly>before+3600 then
            -- Keep a single prior-week recovery record, without touching
            -- mount ownership, imported route or any Blizzard save file.
            route.previousWeek={
                completed=route.completed,skipped=route.skipped,
                killedBosses=route.killedBosses,
                resetAt=before,
            }
            route.completed,route.skipped,route.killedBosses={},{},{}
            route.current=#route.steps>0 and 1 or 0
            route.waypointAttemptedTarget=nil
            -- Preserve the addon's former waypoint signature; it can replace
            -- that same waypoint on the next target, but never a user pin.
            route.difficultyAttempted=nil
        end
        route.weeklyResetAt=weekly
    end
    local daily=NextResetEpoch("daily")
    if daily then
        local before=tonumber(route.dailyResetAt)
        -- Only explicitly heroic-only dungeon targets reset daily; other
        -- difficulty lockouts are governed by observed Blizzard save data.
        if before and daily>before+3600 then
            for index,step in ipairs(route.steps or {}) do
                if IsExplicitDailyFarm(step) then
                    route.completed[index]=nil
                    route.skipped[index]=nil
                    if type(route.killedBosses)=="table" then route.killedBosses[index]=nil end
                    if route.current>#route.steps or route.current>index then route.current=index end
                end
            end
        end
        route.dailyResetAt=daily
    end
end

local function Store()
    if type(BM_DB) ~= "function" then return nil end
    local root = BM_DB()
    if type(root) ~= "table" then return nil end
    root.simpleArmoryRoutes = root.simpleArmoryRoutes or {}
    local key = PlayerKey()
    if not key then return nil end
    local route = root.simpleArmoryRoutes[key]
    if type(route) ~= "table" then
        route = {steps = {}, current = 0, completed = {}, skipped = {}}
        root.simpleArmoryRoutes[key] = route
    end
    if type(route.steps) ~= "table" then route.steps = {} end
    if type(route.completed) ~= "table" then route.completed = {} end
    if type(route.skipped) ~= "table" then route.skipped = {} end
    route.current = tonumber(route.current) or 0
    RecoverStoredTravelRows(route)
    RepairMisplacedTravelV47(route)
    RefreshResetCycles(route)
    return route
end
function Planner:GetRoute() return Store() end

-- Preserve the route's original numbered sequence, including compound actions.
-- Split only when BOTH sides are recognizable travel/farming commands.
local function IsCommand(text)
    local lower = Clean(text):lower()
    for _, prefix in ipairs({
        "run", "kill", "use", "fly to", "walk to", "portal to",
        "take the portal to", "take the teleporter to", "teleport to",
        "hearthstone to", "flightpath to", "blimp to", "set hearthstone",
    }) do
        if lower:sub(1, #prefix + 1) == prefix .. " " then return true end
    end
    return false
end
local function Actions(action)
    local pending = {Short(action)}
    -- Split only at boundaries where BOTH sides begin recognized route commands.
    -- Revisit each resulting part, so original routes such as
    -- "Hearthstone ... and Portal ... and then take the teleporter ..."
    -- become three ordered stops; "Normal and Heroic" is never split.
    local function Normalize(part)
        return Short(Clean(part):gsub("^[Tt][Hh][Ee][Nn]%s+", ""))
    end
    local index = 1
    while index <= #pending do
        local part = pending[index]
        local lower = part:lower()
        local left, right
        for _, marker in ipairs({", then ", " and "}) do
            local from = 1
            while true do
                local i, j = lower:find(marker, from, true)
                if not i then break end
                local before = Normalize(part:sub(1, i - 1))
                local after = Normalize(part:sub(j + 1))
                if IsCommand(before) and IsCommand(after) then
                    left, right = before, after
                    break
                end
                from = j + 1
            end
            if left then break end
        end
        if left and #pending < 12 then
            pending[index] = left
            table.insert(pending, index + 1, right)
        else
            index = index + 1
        end
    end
    local result = {}
    for _, part in ipairs(pending) do
        part = Normalize(part)
        if part ~= "" then result[#result + 1] = part end
    end
    return result
end

local function ParseText(source)
    if type(source) ~= "string" or #source == 0 then return nil, "Paste a Simple Armory Mount Planner route first." end
    if #source > MAX_INPUT then return nil, "The route is too large (65,000 characters maximum)." end
    local blocks, active, rewardTotal = {}, nil, 0
    local pendingNumber
    local sourceURL
    local sawNumbers = false
    for line in (source .. "\n"):gmatch("(.-)\n") do
        line = line:gsub("\r", "")
        local clean = Clean(line)
        if clean:match("^https?://[Ww][Ww][Ww]%.simplearmory%.com/") or clean:match("^https?://simplearmory%.com/") then
            sourceURL = Short(clean)
        elseif clean:match("^%d+%s*/%s*%d+%s*%(")
            or clean:match("^#%s*[Ss]tep") then
            -- Browser table headers and collection totals are not route steps.
        else
            -- Some browsers paste a numbered cell on its own line; others add
            -- zero-width separators or separate columns with tabs/spaces.
            local index, action = line:match("^%s*(%d+)[%s%.%)%-]+(.+)")
            if not index then
                index, action = clean:match("^(%d+)[%s%.%)%-]+(.+)")
            end
            if not index and pendingNumber and IsCommand(clean) then
                index, action = pendingNumber, clean
            end
            if clean:match("^%d+$") then
                pendingNumber = clean
            elseif index and action and IsCommand(Clean(action)) then
                action = Short(action)
                if #blocks >= MAX_STEPS then return nil, "Route exceeds 600 numbered steps." end
                active = {number = tonumber(index), action = action, rewards = {}, notes = {}}
                blocks[#blocks+1] = active
                sawNumbers = true
                pendingNumber = nil
            elseif active and clean ~= "" and not clean:match("^#") then
                -- A malformed row such as "- TAB 4 TAB Hearthstone to X"
                -- must never be displayed or counted as a mount reward.
                local cellNo, cellAction = clean:match("(%d+)%s+(.+)$")
                if cellNo and IsCommand(Clean(cellAction))
                    and (clean:match("^[-—]%s+") or clean:match("^%d+%s+")) then
                    if #blocks >= MAX_STEPS then return nil, "Route exceeds 600 numbered steps." end
                    active = {number=tonumber(cellNo),action=Short(cellAction),rewards={},notes={}}
                    blocks[#blocks+1] = active
                    sawNumbers = true
                else
                    local boss, mount, rewardNote
                    boss, mount, rewardNote = line:match("^%s*([^\t]+)\t+([^\t]+)\t*(.*)$")
                    if not boss then boss, mount = line:match("^%s*(.-)%s%s+([^%s].+)$") end
                    boss, mount = Short(boss), Short(mount)
                    local numberedMount = mount:match("^%d+%s+(.+)$")
                    local invalidReward = (numberedMount and IsCommand(numberedMount))
                        or IsCommand(mount) or IsCommand(boss)
                    if boss ~= "" and mount ~= "" and not invalidReward
                        and not boss:match("^%d+") and boss ~= "—" and boss ~= "-" then
                        if rewardTotal >= MAX_REWARDS then return nil, "Route contains too many mount rewards." end
                        active.rewards[#active.rewards+1] = {source=boss,mount=mount,note=Short(rewardNote)}
                        rewardTotal = rewardTotal + 1
                    elseif not invalidReward then
                        local lastReward = active.rewards[#active.rewards]
                        if lastReward then
                            lastReward.note = Short((lastReward.note ~= "" and lastReward.note .. " " or "") .. clean)
                        else
                            active.notes[#active.notes+1] = Short(clean)
                        end
                    end
                end
            end
        end
    end
    if not sawNumbers then
        return nil, "No numbered route steps found. Copy the whole Simple Armory Mount Planner table, not just the URL."
    end
    local steps = {}
    for _, block in ipairs(blocks) do
        local actions = Actions(block.action)
        if #actions == 0 then actions = {block.action} end
        for index, action in ipairs(actions) do
            if #steps >= MAX_STEPS then return nil, "Expanded route exceeds 600 steps." end
            local entry = {
                sourceNumber = block.number,
                action = action,
                notes = {},
                rewards = {},
            }
            -- Notes and rewards belong to the LAST command in a combined action:
            -- "Hearthstone and Run Dungeon" should not mark a mount at Hearthstone.
            if index == #actions then
                entry.notes = block.notes
                entry.rewards = block.rewards
            end
            steps[#steps + 1] = entry
        end
    end
    return {sourceURL = sourceURL, steps = steps}
end
function Planner:Parse(source) return ParseText(source) end

-- Identity is semantic, not an imported row number. A refreshed copy of a
-- Simple Armory route may reorder or renumber travel while retaining farms.
-- Preserve only matching target occurrences, not stale status by index.
local function StableStepIdentity(step)
    if type(step)~="table" then return "" end
    local rewards={}
    for _,reward in ipairs(step.rewards or {}) do
        rewards[#rewards+1]=Key(reward.source).."/"..Key(reward.mount)
    end
    table.sort(rewards)
    return Key(step.action).."|"..table.concat(rewards,";")
end
local function PreserveMatchingProgress(route,newSteps)
    local previousSteps=route.steps or {}
    local buckets={}
    for i,step in ipairs(previousSteps) do
        local key=StableStepIdentity(step)
        buckets[key]=buckets[key] or {}
        buckets[key][#buckets[key]+1]=i
    end
    local used,newCompleted,newSkipped,newBosses={}, {},{},{}
    local newCurrent
    for index,step in ipairs(newSteps) do
        local key=StableStepIdentity(step)
        local oldPositions=buckets[key] or {}
        local nth=(used[key] or 0)+1
        used[key]=nth
        local oldIndex=oldPositions[nth]
        if oldIndex then
            local oldStep=previousSteps[oldIndex]
            if oldStep and type(oldStep.waypoint)=="table"
                and type(step.waypoint)~="table" then
                -- Keep custom per-target pins on a fresh weekly import.
                step.waypoint=oldStep.waypoint
            end
            if route.completed[oldIndex] then newCompleted[index]=true end
            if route.skipped[oldIndex] then newSkipped[index]=true end
            if route.killedBosses and route.killedBosses[oldIndex] then
                newBosses[index]=route.killedBosses[oldIndex]
            end
            if oldIndex==route.current then newCurrent=index end
        end
    end
    if not newCurrent then
        for i=1,#newSteps do
            if not newCompleted[i] and not newSkipped[i] then newCurrent=i break end
        end
    end
    return newCompleted,newSkipped,newBosses,newCurrent or (#newSteps>0 and 1 or 0)
end

function Planner:Import(source)
    local parsed, err = ParseText(source)
    if not parsed then return false, err end
    local route = Store()
    if not route then return false, "Player route storage isn't available yet." end
    -- Repair the freshly parsed route before identity matching so the same
    -- semantic steps can be compared to previously migrated stored rows.
    local newRoute={steps=parsed.steps,completed={},skipped={}}
    RecoverStoredTravelRows(newRoute)
    RepairMisplacedTravelV47(newRoute)
    local oldCompleted,oldSkipped,oldBosses,oldCurrent=
        PreserveMatchingProgress(route,newRoute.steps)
    if #route.steps>0 then
        route.preReimportBackup={
            steps=route.steps,current=route.current,completed=route.completed,
            skipped=route.skipped,killedBosses=route.killedBosses,
            sourceURL=route.sourceURL,importedAt=route.importedAt,
        }
    end
    route.steps=newRoute.steps
    route.sourceURL=parsed.sourceURL
    route.current=oldCurrent
    route.completed,route.skipped=oldCompleted,oldSkipped
    route.killedBosses=oldBosses
    route.importedAt=time and time() or 0
    route.travelRowsRepaired=true
    route.misplacedTravelV47Repaired=true
    route.waypointAttemptedTarget=nil
    -- Keep autoWaypoint signature for safe repinning on reimport.
    collectedCache = nil
    if self.NotifyChanged then self:NotifyChanged() end
    return true, #route.steps
end

function Planner:Select(index)
    local route = Store()
    if not route or #route.steps == 0 then return end
    local n = tonumber(index)
    if not n then return end
    route.current = math.max(1, math.min(#route.steps, math.floor(n)))
    if self.NotifyChanged then self:NotifyChanged() end
end
function Planner:Move(delta) self:Select(((self:GetRoute() or {}).current or 1) + delta) end
function Planner:Mark(state)
    local route = Store()
    if not route or route.current < 1 or not route.steps[route.current] then return end
    local i = route.current
    route.completed[i] = state == "done" or nil
    route.skipped[i] = state == "skip" or nil
    local nextIndex = i + 1
    while nextIndex <= #route.steps and (route.completed[nextIndex] or route.skipped[nextIndex]) do
        nextIndex = nextIndex + 1
    end
    if nextIndex <= #route.steps then route.current = nextIndex end
    if self.NotifyChanged then self:NotifyChanged() end
end
function Planner:ResetProgress()
    local route = Store()
    if not route then return end
    route.completed, route.skipped, route.current = {}, {}, #route.steps > 0 and 1 or 0
    route.killedBosses = {}
    route.difficultyAttempted = nil
    route.waypointAttemptedTarget = nil
    if self.NotifyChanged then self:NotifyChanged() end
end
function Planner:SetCustomWaypoint(index, mapID, x, y)
    local route = Store()
    local step = route and route.steps[tonumber(index) or 0]
    mapID, x, y = tonumber(mapID), tonumber(x), tonumber(y)
    if not step then return false, "Select a route step first." end
    if not mapID or mapID < 1 or mapID > 50000 or not x or not y
        or x < 0 or x > 100 or y < 0 or y > 100 then
        return false, "Use a valid map ID and coordinates from 0 to 100."
    end
    step.waypoint = {mapID = math.floor(mapID), x = x, y = y, kind = "custom"}
    if self.NotifyChanged then self:NotifyChanged() end
    return true
end
function Planner:GetProgress()
    local route = Store()
    if not route then return 0, 0, 0 end
    local done, skipped = 0, 0
    for i = 1, #route.steps do
        if route.completed[i] then done = done + 1
        elseif route.skipped[i] then skipped = skipped + 1 end
    end
    return done, skipped, #route.steps
end

local function UpdateCollection()
    collectedCache = {}
    local journal = C_MountJournal
    if not journal or not journal.GetMountIDs or not journal.GetMountInfoByID then return end
    local ok, ids = pcall(journal.GetMountIDs)
    if not ok or type(ids) ~= "table" then return end
    for _, id in ipairs(ids) do
        if not Secret(id) and type(id) == "number" then
            local success, name, _, _, _, _, _, _, _, _, _, owned =
                pcall(journal.GetMountInfoByID, id)
            if success and not Secret(name) and type(name) == "string"
                and not Secret(owned) and owned == true then
                collectedCache[Key(name)] = true
            end
        end
    end
end
function Planner:IsMountCollected(name)
    if collectedCache == nil then UpdateCollection() end
    return collectedCache[Key(name)] == true
end
function Planner:GetCollectionCount(step)
    local total, owned = 0, 0
    for _, reward in ipairs((step and step.rewards) or {}) do
        total = total + 1
        if self:IsMountCollected(reward.mount) then owned = owned + 1 end
    end
    return owned, total
end

-- Independent, small source list for precise entrances. All other route entries
-- retain their original destination text; no invented coordinates are shown.
local destinations = {
    -- Entrance waypoints for every farm in Ryan's current 25-target import.
    -- Source-verified zone map coordinates. These describe entrance locations,
    -- never assert that an owned teleport lands at the entrance itself.
    ["dragon soul"] = {71, 61.7, 51.8, "Tanaris (Caverns of Time)"},
    ["freehold"] = {895, 77.1, 82.9, "Tiragarde Sound"},
    ["king s rest"] = {862, 37.74, 39.48, "Zuldazar"},
    ["mechagon junkyard"] = {1462, 73.6, 36.0, "Mechagon Island"},
    ["amirdrassil the dream s hope"] = {2200, 26.94, 31.55, "Emerald Dream"},
    ["nerub ar palace"] = {2213, 35.18, 72.18, "City of Threads (Azj-Kahet)"},
    ["liberation of undermine"] = {2346, 41.51, 48.80, "Undermine"},
    ["manaforge omega"] = {2339, 41.8, 21.0, "K'aresh"},
    ["march on quel danas"] = {2424, 52.6, 87.5, "Isle of Quel'Danas"},
    ["sporefall"] = {2413, 73.7, 66.5, "Harandar"},
    ["altar of fangs"] = {2509, 47.2, 67.6, "Vaults of Atal'Utek"},
    ["the venomous abyss"] = {2509, 47.2, 21.7, "Vaults of Atal'Utek"},
    ["vortex pinnacle"] = {249, 76.75, 84.44, "Uldum"},
    ["throne of the four winds"] = {249, 38.42, 80.58, "Uldum"},
    ["icecrown citadel"] = {118, 53.59, 87.12, "Icecrown"},
    ["onyxia"] = {70, 52.15, 75.95, "Dustwallow Marsh"},
    ["firelands"] = {198, 46.75, 78.65, "Mount Hyjal"},
    ["karazhan"] = {42, 46.99, 75.05, "Deadwind Pass"},
    ["ulduar"] = {120, 41.59, 17.44, "The Storm Peaks"},
    ["sethekk halls"] = {108, 44.47, 65.33, "Terokkar Forest"},
    ["tempest keep"] = {109, 73.4, 63.89, "Netherstorm"},
    ["utgarde pinnacle"] = {117, 57.22, 46.7, "Howling Fjord"},
    ["obsidian sanctum"] = {115, 59.95, 56.87, "Dragonblight"},
    ["eye of eternity"] = {114, 27.55, 26.65, "Borean Tundra"},
    ["blackrock foundry"] = {543, 51.67, 26.8, "Gorgrond"},
    ["hellfire citadel"] = {534, 46.87, 52.91, "Tanaan Jungle"},
    ["throne of thunder"] = {504, 63.67, 31.91, "Isle of Thunder"},
    -- Verified approximate Rukhmar patrol / spawn area.
    ["rukhmar"] = {542, 37.0, 39.2, "Spires of Arak"},
    -- Sanctum of Domination has seven distinct dungeon UI floor maps. These
    -- are physical player locations, not a map-view selection or a waypoint.
    ["sanctum of domination"] = {{1998, 1999, 2000, 2001, 2002, 2003, 2004},
        69.7, 32.0, "The Maw", 1543},
    ["tomb of sargeras"] = {646, 64.03, 21.29, "Broken Shore"},
    ["nighthold"] = {680, 43.31, 62.28, "Suramar"},
    ["dawn of the infinites"] = {2025, 61.15, 84.67, "Thaldraszus"},
    ["amirdrassil"] = {2200, 26.94, 31.55, "Emerald Dream"},
    ["sha of anger"] = {379, 54.55, 63.35, "Kun-Lai Summit"},
    ["galleon"] = {376, 71.36, 64.14, "Valley of the Four Winds"},
    ["nalak"] = {504, 60.31, 37.68, "Isle of Thunder"},
    ["oondasta"] = {507, 49.87, 54.42, "Isle of Giants"},
}
-- Bridge named raid targets to the teleport registry's already-verified map
-- and entrance coordinates. Keep that registry as the coordinate authority;
-- a mount route target does not need the raid teleport to be owned.
local registryRaidTargets = {
    ["sepulcher of the first ones"] = {sectionID=100, spellID=373192, zone="Zereth Mortis"},
}
local function RegistryRaidDestination(key)
    local binding = key and registryRaidTargets[key]
    local compendium = BearMinimum.Teleports and BearMinimum.Teleports.portalCompendium
    local section = binding and compendium and compendium[binding.sectionID]
    local entry = section and section.spells and section.spells[binding.spellID]
    if not entry or entry.isRaid ~= true
        or type(entry.zoneID) ~= "number" or type(entry.locID) ~= "number"
        or type(entry.x) ~= "number" or type(entry.y) ~= "number"
        or entry.x < 0 or entry.x > 1 or entry.y < 0 or entry.y > 1 then
        return nil
    end
    return {
        mapID=entry.zoneID,
        waypointMapID=entry.locID,
        x=entry.x * 100, y=entry.y * 100,
        zone=binding.zone,
        kind="entrance",
    }
end

-- Resolve any named raid/dungeon through the same verified teleport registry
-- already used by the World Map panel. Raid and dungeon pins use the entry's
-- landing-zone locID; the instance zoneID is retained for arrival detection.
local function SafeMapName(mapID)
    if type(mapID) ~= "number" or Secret(mapID)
        or not C_Map or type(C_Map.GetMapInfo) ~= "function" then return nil end
    local ok, data = pcall(C_Map.GetMapInfo, mapID)
    if not ok or type(data) ~= "table" or Secret(data.name)
        or type(data.name) ~= "string" then return nil end
    return data.name
end
local function RegistryDestinationForName(name, desiredKind)
    local registry = BearMinimum.Teleports and BearMinimum.Teleports.portalCompendium
    if type(registry) ~= "table" then return nil end
    local best, bestSpell
    for _, section in pairs(registry) do
        if type(section) == "table" and type(section.spells) == "table" then
            for spellID, entry in pairs(section.spells) do
                if type(entry) == "table" and type(entry.zoneID) == "number"
                    and type(entry.locID) == "number"
                    and type(entry.x) == "number" and type(entry.y) == "number"
                    and entry.x >= 0 and entry.x <= 1
                    and entry.y >= 0 and entry.y <= 1
                    and not Secret(entry.zoneID) and not Secret(entry.locID)
                    and not Secret(entry.x) and not Secret(entry.y) then
                    local mapName = SafeMapName(entry.zoneID)
                    local kindMatch = desiredKind ~= "Raid" or entry.isRaid == true
                    if kindMatch and mapName and Key(mapName) == name then
                        if not best or (type(spellID) == "number"
                        and type(bestSpell) == "number" and spellID < bestSpell) then
                            best, bestSpell = entry, spellID
                        end
                    end
                end
            end
        end
    end
    if not best then return nil end
    return {
        mapID=best.zoneID, waypointMapID=best.locID,
        x=best.x*100, y=best.y*100,
        zone=SafeMapName(best.locID),
        kind="entrance",
    }
end
-- Use client map hierarchy to derive an expansion instead of maintaining
-- separate name tables for every imported destination. A name is retained
-- only when Blizzard's own map ancestry makes the conclusion unambiguous.
local mapExpansions = {
    ["outland"]="The Burning Crusade", ["northrend"]="Wrath of the Lich King",
    ["pandaria"]="Mists of Pandaria", ["draenor"]="Warlords of Draenor",
    ["broken isles"]="Legion", ["kul tiras"]="Battle for Azeroth",
    ["zandalar"]="Battle for Azeroth", ["the shadowlands"]="Shadowlands",
    ["dragon isles"]="Dragonflight", ["khaz algar"]="The War Within",
    ["quel thalas"]="Midnight", ["quel'thalas"]="Midnight",
    -- Eastern Kingdoms/Kalimdor include raids from later expansions; do
    -- not infer Classic from geography alone without known target metadata.
}
local function ExpansionFromMap(mapID)
    if type(mapID) ~= "number" or Secret(mapID)
        or not C_Map or not C_Map.GetMapInfo then return nil end
    local seen={}
    for _=1,15 do
        if type(mapID) ~= "number" or seen[mapID] or mapID<=0 then break end
        seen[mapID]=true
        local ok, info=pcall(C_Map.GetMapInfo,mapID)
        if not ok or type(info) ~= "table"
            or Secret(info.name) or Secret(info.parentMapID) then break end
        local name=type(info.name)=="string" and Key(info.name) or nil
        if name and mapExpansions[name] then return mapExpansions[name] end
        mapID=info.parentMapID
    end
    return nil
end
-- Compare actual world positions when both teleport landing and destination
-- resolve to the same physical world instance. Never compare unrelated map
-- coordinate systems or claim a distance for an inter-expansion wormhole.
local function WorldPosition(mapID, x, y)
    if type(mapID) ~= "number" or type(x) ~= "number" or type(y) ~= "number"
        or Secret(mapID) or Secret(x) or Secret(y)
        or not C_Map or type(C_Map.GetWorldPosFromMapPos) ~= "function" then return end
    -- This API requires a Vector2DMixin; a plain Lua {x,y} table is
    -- not accepted reliably and silently disables geographic ranking.
    if type(CreateVector2D) ~= "function" then return end
    local made, mapPoint = pcall(CreateVector2D, x/100, y/100)
    if not made or not mapPoint then return end
    local ok, continent, position = pcall(C_Map.GetWorldPosFromMapPos,
        mapID, mapPoint)
    if not ok or Secret(continent) or type(continent)~="number"
        or type(position)~="table" or Secret(position.x) or Secret(position.y)
        or type(position.x)~="number" or type(position.y)~="number" then return end
    return continent, position.x, position.y
end


-- Legacy instances without teleport registry coordinates can still have a
-- verified zone/map identity in Blizzard's map tree. This fallback supplies
-- the zone/expansion only: NEVER fake an entrance pin.
local mapRoots={12,13,101,113,424,572,619,875,876,1550,1978,2274,2437,2393}
local namedMapCache={}
local function NamedMapDestination(key)
    if not key or not C_Map or type(C_Map.GetMapChildrenInfo)~="function" then return end
    if namedMapCache[key] then return namedMapCache[key] end
    for _,root in ipairs(mapRoots) do
        local ok,maps=pcall(C_Map.GetMapChildrenInfo,root,nil,true)
        if ok and type(maps)=="table" then
            for _,info in ipairs(maps) do
                if type(info)=="table" and not Secret(info.name)
                    and not Secret(info.mapID)
                    and type(info.name)=="string" and Key(info.name)==key
                    and type(info.mapID)=="number" then
                    local zoneID=info.parentMapID
                    local zoneName=SafeMapName(zoneID)
                    if zoneName then
                        local result={mapID=info.mapID,zone=zoneName,kind="zone"}
                        namedMapCache[key]=result
                        return result
                    end
                end
            end
        end
    end
end

local function ActionTarget(action)
    local clean = Clean(action)
    local prefix, target = clean:match("^(%a+)%s+(.+)$")
    if not prefix then return nil end
    local lower = clean:lower()
    if lower:find("^run ") then target = clean:sub(5)
    elseif lower:find("^kill ") then target = clean:sub(6)
    elseif lower:find("^use ") then target = clean:sub(5)
    else return nil end
    target = target:gsub("%s*%([Rr]aid%)$", ""):gsub("%s*%([Dd]ungeon%)$", "")
    target = target:gsub("%s*%([Ww]orld [Bb]oss%)$", "")
    target = target:gsub(" on both Normal and Heroic$", "")
    return Key(target)
end
function Planner:GetDestination(step)
    if not step then return nil end
    if type(step.waypoint) == "table" then return step.waypoint end
    local lookup = ActionTarget(step.action)
    if lookup == "battle of dazar alor" then
        -- The instance has different verified portals by faction; do not
        -- send a Horde character to Boralus or an Alliance player to Zuldazar.
        local faction = type(UnitFactionGroup) == "function" and UnitFactionGroup("player")
        if Secret(faction) then return nil end
        if faction == "Alliance" then
            return {mapID=1161,x=70.5,y=35.4,zone="Boralus Harbor",kind="entrance"}
        elseif faction == "Horde" then
            return {mapID=862,x=38.8,y=2.4,zone="Zuldazar",kind="entrance"}
        end
        return nil
    end
    local value = lookup and destinations[lookup]
    if value then
        return {mapID=value[1],x=value[2],y=value[3],zone=value[4],
            waypointMapID=value[5],
            kind=(type(value[2]) == "number" and type(value[3]) == "number") and "entrance" or "zone"}
    end
    local knownRaid = RegistryRaidDestination(lookup)
    if knownRaid then return knownRaid end
    local action = Clean(step.action):lower()
    local desiredKind = action:find("(raid)",1,true) and "Raid" or "Dungeon"
    if not lookup then return nil end
    return RegistryDestinationForName(lookup, desiredKind)
        or NamedMapDestination(lookup)
end

-- A route-wide audit exposes unresolved destinations without requiring the
-- player to navigate each target manually. It is read-only and bounded.
function Planner:GetDestinationCoverage()
    local route=Store()
    local stats={total=0,zone=0,waypoint=0,missing={}}
    if not route then return stats end
    for _,step in ipairs(route.steps) do
        if type(step.action)=="string"
            and (step.action:lower():match("^run%s")
                or step.action:lower():match("^kill%s")
                or #(step.rewards or {})>0) then
            stats.total=stats.total+1
            local destination=self:GetDestination(step)
            local zone=destination and type(destination.zone)=="string"
                and destination.zone~=""
            if zone then stats.zone=stats.zone+1 end
            if zone and type(destination.x)=="number"
                and type(destination.y)=="number"
                and type(destination.waypointMapID or destination.mapID)=="number" then
                stats.waypoint=stats.waypoint+1
            else
                stats.missing[#stats.missing+1]=Clean(step.action)
            end
        end
    end
    return stats
end

function Planner:Navigate(index)
    local route = Store()
    local step = route and route.steps[tonumber(index) or route.current]
    if not step then return false, "No active route step." end
    local pointData = self:GetDestination(step)
    if not pointData then
        return false, "No verified coordinates for this step. Use its destination text or assign a waypoint."
    end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        return false, "Wait until combat ends to set a waypoint."
    end
    if not C_Map or not C_Map.SetUserWaypoint or not UiMapPoint or not UiMapPoint.CreateFromCoordinates then
        return false, "Blizzard waypoints are unavailable."
    end
    local mapID, x, y = pointData.waypointMapID or pointData.mapID, pointData.x, pointData.y
    if type(x) ~= "number" or type(y) ~= "number" or type(mapID) ~= "number" then
        return false, "This stop has a verified zone, but no verified waypoint coordinates."
    end
    if Secret(mapID) or Secret(x) or Secret(y)
        or x < 0 or x > 100 or y < 0 or y > 100 then
        return false, "Waypoint coordinates are invalid or restricted."
    end
    if C_Map.CanSetUserWaypointOnMap then
        local okMap, allowed = pcall(C_Map.CanSetUserWaypointOnMap, mapID)
        if not okMap or not allowed then return false, "This map cannot accept a waypoint." end
    end
    local ok, point = pcall(UiMapPoint.CreateFromCoordinates, mapID, x/100, y/100)
    if not ok or not point then return false, "This map doesn't support that waypoint." end
    local success, placed = pcall(C_Map.SetUserWaypoint, point)
    if not success or placed == false then return false, "World of Warcraft refused to set that waypoint." end
    if C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    end
    return true, string.format("Waypoint set: %s (%.1f, %.1f).", pointData.zone or tostring(mapID), x, y)
end

-- Destination-aware guidance: use the existing Teleports provider, which already
-- knows the player's class, profession, toy ownership, specialization and items.
-- Exact destination-zone matches replace obsolete "hearthstone -> portal" legs.
local function IsInDestination(mapID)
    if type(mapID) ~= "number" and type(mapID) ~= "table" then return false end
    if not C_Map or not C_Map.GetBestMapForUnit then return false end
    local current = C_Map.GetBestMapForUnit("player")
    for _ = 1, 8 do
        if Secret(current) or type(current) ~= "number" or current < 1 then return false end
        if type(mapID) == "number" then
            if current == mapID then return true end
        else
            -- Read-only comparison against the validated raid floor IDs.
            -- Never advance from WorldMapFrame's merely selected map.
            for _, requiredID in ipairs(mapID) do
                if current == requiredID then return true end
            end
        end
        local info = C_Map.GetMapInfo and C_Map.GetMapInfo(current)
        current = info and info.parentMapID
    end
    return false
end
local function IsFarmingAction(step)
    if not step or type(step.action) ~= "string" then return false end
    local verb = step.action:lower()
    return verb:match("^run%s") ~= nil or verb:match("^kill%s") ~= nil
        or #((step.rewards or {})) > 0
end
-- Expose only a read-only summary of the saved import. Do not call Store(),
-- advance old progress, reset counters or change the saved route here.
local targetMetadata = {
    -- Keep a complete, verified classification for each destination in the
    -- character's imported farm set; the generic map ancestry resolver
    -- supports other farm targets and later weekly imported routes.
    ["dragon soul"] = {"Cataclysm", "Raid"},
    ["battle of dazar alor"] = {"Battle for Azeroth", "Raid"},
    ["freehold"] = {"Battle for Azeroth", "Dungeon"},
    ["king s rest"] = {"Battle for Azeroth", "Dungeon"},
    ["mechagon junkyard"] = {"Battle for Azeroth", "Dungeon"},
    ["amirdrassil the dream s hope"] = {"Dragonflight", "Raid"},
    ["nerub ar palace"] = {"The War Within", "Raid"},
    ["liberation of undermine"] = {"The War Within", "Raid"},
    ["manaforge omega"] = {"The War Within", "Raid"},
    ["march on quel danas"] = {"Midnight", "Raid"},
    ["sporefall"] = {"Midnight", "Raid"},
    ["altar of fangs"] = {"Midnight", "Dungeon"},
    ["the venomous abyss"] = {"Midnight", "Raid"},
    ["vortex pinnacle"] = {"Cataclysm", "Dungeon"},
    ["throne of the four winds"] = {"Cataclysm", "Raid"},
    ["icecrown citadel"] = {"Wrath of the Lich King", "Raid"},
    ["onyxia"] = {"Classic", "Raid"},
    ["firelands"] = {"Cataclysm", "Raid"},
    ["karazhan"] = {"The Burning Crusade", "Raid"},
    ["ulduar"] = {"Wrath of the Lich King", "Raid"},
    ["sethekk halls"] = {"The Burning Crusade", "Dungeon"},
    ["tempest keep"] = {"The Burning Crusade", "Raid"},
    ["utgarde pinnacle"] = {"Wrath of the Lich King", "Dungeon"},
    ["obsidian sanctum"] = {"Wrath of the Lich King", "Raid"},
    ["eye of eternity"] = {"Wrath of the Lich King", "Raid"},
    ["blackrock foundry"] = {"Warlords of Draenor", "Raid"},
    ["hellfire citadel"] = {"Warlords of Draenor", "Raid"},
    ["throne of thunder"] = {"Mists of Pandaria", "Raid"},
    ["rukhmar"] = {"Warlords of Draenor", "World Boss"},
    ["sanctum of domination"] = {"Shadowlands", "Raid"},
    ["sepulcher of the first ones"] = {"Shadowlands", "Raid"},
    ["tomb of sargeras"] = {"Legion", "Raid"},
    ["nighthold"] = {"Legion", "Raid"},
    ["dawn of the infinites"] = {"Dragonflight", "Dungeon"},
    ["amirdrassil"] = {"Dragonflight", "Raid"},
    ["sha of anger"] = {"Mists of Pandaria", "World Boss"},
    ["galleon"] = {"Mists of Pandaria", "World Boss"},
    ["nalak"] = {"Mists of Pandaria", "World Boss"},
    ["oondasta"] = {"Mists of Pandaria", "World Boss"},
}
function Planner:GetImportedFarmRows()
    local root=type(BM_DB)=="function" and BM_DB()
    local key=PlayerKey()
    local route=type(root)=="table" and type(root.simpleArmoryRoutes)=="table" and key and root.simpleArmoryRoutes[key]
    local rows={}
    if type(route)~="table" or type(route.steps)~="table" then return rows end
    for _,step in ipairs(route.steps) do
        if IsFarmingAction(step) then
            local target=ActionTarget(step.action)
            local metadata=targetMetadata[target]
            local mounts={}
            for _,reward in ipairs(step.rewards or {}) do
                if type(reward.mount)=="string" and reward.mount~="" then mounts[#mounts+1]=reward.mount end
            end
            local destination=self:GetDestination(step)
            rows[#rows+1]={key=target,action=Clean(step.action),expansion=metadata and metadata[1],mounts=mounts,
                mapID=destination and destination.mapID}
        end
    end
    return rows
end
function Planner:FindNextFarm(index)
    local route = Store()
    if not route then return nil end
    for i = index or route.current, #route.steps do
        local step = route.steps[i]
        if IsFarmingAction(step) then return i, step, self:GetDestination(step) end
    end
    return nil
end

-- Imported route may contain a named Oribos portal before the next farm.
-- A known engineering wormhole can replace that hub detour without
-- claiming it will automatically choose a destination.
local function FindOribosTransit(index)
    local route = Store()
    if not route then return nil end
    for i = index, math.min(#route.steps, index + 8) do
        local step = route.steps[i]
        if not step or IsFarmingAction(step) then break end
        local action = Clean(step.action):lower()
        -- Old saved imports may retain both commands in one action:
        -- "Hearthstone to Stormwind and Portal to Oribos".
        if action:find("portal to oribos", 1, true)
            or action:find("teleport to oribos", 1, true) then
            return i
        end
    end
    return nil
end

local function AvailableTeleportTo(mapID, exactSpellID)
    if type(mapID) ~= "number" and type(exactSpellID) ~= "number" then return nil end
    local owner = BearMinimum.WorldMapDungeonPortals
    local provider = owner and owner.entriesProvider
    if type(provider) ~= "function" then return nil end
    local ok, sections = pcall(provider)
    if not ok or type(sections) ~= "table" then return nil end
    local chosen, score
    for _, section in ipairs(sections) do
        for _, entry in ipairs(section.items or {}) do
            local auto = BearMinimum.AutomaticMountPlanner
            if exactSpellID == nil and auto and auto:PreferredShadowlandsWormholeLabel(entry, mapID) then
                return entry
            end
            if entry.isKnown == true and entry.disabled ~= true
                and not Secret(entry.locID) and not Secret(entry.spellID)
                and ((mapID ~= nil and entry.locID == mapID)
                    or (exactSpellID ~= nil and entry.spellID == exactSpellID)) then
                local hasToy = entry.isToy and type(entry.toyID) == "number"
                local hasItem = entry.isItem and type(entry.itemID) == "number"
                local hasSpell = not entry.isToy and not entry.isItem
                    and type(entry.spellID) == "number"
                if hasToy or hasItem or hasSpell then
                    -- An exact-region Engineering toy beats an indirect hub,
                    -- but never infer a geographic route for other destinations.
                    local priority = hasToy and 3 or hasSpell and 2 or 1
                    if entry.spellID == 36890 then priority = 10 end
                    if not score or priority > score then chosen, score = entry, priority end
                end
            end
        end
    end
    return chosen
end

function Planner:GetCurrentPlan()
    local route = Store()
    if not route then return nil end
    local index = route.current
    local step = route.steps[index]
    if not step then return nil end
    local farmIndex, farm, location = self:FindNextFarm(index)
    local isThere = location and IsInDestination(location.mapID)
    local teleport, travelPhase, travelIndex
    local oribosIndex = FindOribosTransit(index)
    -- Already at the actual raid destination takes precedence over any
    -- intermediate transport suggestion, even an owned wormhole.
    if not isThere and oribosIndex and (not farmIndex or oribosIndex < farmIndex) then
        local inOribos = IsInDestination(1670)
        -- Owned Wormhole Generator: Shadowlands (toy 172924; spell 324031).
        -- The player must choose Oribos from the summoned wormhole menu.
        local wormhole = not inOribos and AvailableTeleportTo(nil, 324031)
        if inOribos or wormhole then
            location = {mapID = 1670, zone = "Oribos", kind = "zone"}
            isThere = inOribos
            travelIndex = oribosIndex
            teleport = wormhole
            if wormhole then travelPhase = "oribos_wormhole" end
        end
    end
    if location and not isThere and not teleport then
        -- Prefer a known direct teleport into the destination region.
        teleport = AvailableTeleportTo(location.mapID)
        -- Druids can reach Karazhan through Dreamwalk's Emerald Dreamway
        -- Duskwood exit. The Duskwood portal is an in-world click, not a
        -- castable teleport: guide it explicitly, never fabricate an action.
        if not teleport and location.mapID == 42 then
            local class
            if type(UnitClass) == "function" then
                local ok, _, token = pcall(UnitClass, "player")
                if ok and not Secret(token) then class = token end
            end
            if class == "DRUID" then
                if IsInDestination(715) then
                    travelPhase = "dreamway_duskwood_portal"
                elseif IsInDestination(47) then
                    travelPhase = "duskwood_to_deadwind"
                else
                    teleport = AvailableTeleportTo(nil, 193753)
                    if teleport then travelPhase = "druid_dreamwalk" end
                end
            end
        end
    end
    return {
        index = index, step = step, farmIndex = farmIndex,
        farm = farm, destination = location,
        arrived = isThere == true, teleport = teleport,
        travelPhase = travelPhase, travelIndex = travelIndex,
    }
end


-- The importer retains the original numbered route and its saved completion,
-- while the presentation groups transport legs beneath the next farming goal.
-- No metadata is inferred from unknown coordinates or incomplete route text.
local wormholesByExpansion = {
    ["Shadowlands"] = 324031, -- The player chooses a zone; no auto-destination.
    ["Warlords of Draenor"] = 163830,
    ["Dragonflight"] = 386379,
    ["The War Within"] = 448126,
    ["Midnight"] = 1247149, -- Wormhole Generator: Quel'Thalas; menu options vary.
}
-- Engineering toys that create gossip portals don't expose the available
-- destination menu to Lua before the player opens it. Recommend only named,
-- documented destination regions, conditional on the choice being present.
-- Keep the engineering spell IDs from the shared TeleportRegistry authoritative.
local engineeringWormholeNames = {
    ["Shadowlands"] = "Wormhole Generator: Shadowlands",
    ["Warlords of Draenor"] = "Wormhole Centrifuge",
    ["Dragonflight"] = "Wyrmhole Generator: Dragon Isles",
    ["The War Within"] = "Wormhole Generator: Khaz Algar",
    ["Midnight"] = "Wormhole Generator: Quel'Thalas",
}
local wormholeSelectableZones = {
    ["Shadowlands"] = {
        "Zereth Mortis", "The Maw", "Korthia", "Bastion",
        "Maldraxxus", "Ardenweald", "Revendreth", "Oribos",
    },
    ["Dragonflight"] = {
        "Emerald Dream", "Zaralek Cavern", "Forbidden Reach",
        "Thaldraszus", "Azure Span", "Ohn'ahran Plains", "Waking Shores",
    },
    ["The War Within"] = {
        "Undermine", "Azj-Kahet", "Hallowfall", "Ringing Deeps", "Isle of Dorn",
    },
    ["Midnight"] = {
        "Zul'Aman", "Harandar", "Voidstorm", "Eversong Woods",
    },
}
local function WormholeMenuDestination(expansion, destination)
    local options = wormholeSelectableZones[expansion]
    if not options or not destination then return nil end
    local function MatchName(name)
        if type(name) ~= "string" or Secret(name) then return nil end
        local normalized = Key(name)
        for _, option in ipairs(options) do
            local candidate = Key(option)
            if normalized == candidate
                or normalized:find(candidate, 1, true) ~= nil then
                return option
            end
        end
    end
    local choice = MatchName(destination.zone)
    if choice then return choice end
    local mapID = destination.waypointMapID or destination.mapID
    local visited = {}
    -- For a raid in a nested city/subzone, use the containing travel zone;
    -- never invent a portal option from the raid/expansion name alone.
    for _ = 1, 12 do
        if type(mapID) ~= "number" or Secret(mapID)
            or visited[mapID] or not C_Map
            or type(C_Map.GetMapInfo) ~= "function" then break end
        visited[mapID] = true
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        if not ok or type(info) ~= "table"
            or Secret(info.name) or Secret(info.parentMapID) then break end
        choice = MatchName(info.name)
        if choice then return choice end
        mapID = info.parentMapID
    end
    return nil
end
local function WormholeTravelLabel(expansion, destination)
    local device = engineeringWormholeNames[expansion] or "Engineering wormhole"
    local choice = WormholeMenuDestination(expansion, destination)
    if choice == "Emerald Dream" and expansion == "Dragonflight" then
        return device .. ' (Emerald Dream: "Close your eyes and snore loudly", if available)', true
    end
    if choice then
        return device .. " (choose " .. choice .. " if available)", true
    end
    return device .. " (no verified destination choice; arrival may be random)", false
end
local function CurrentWaypointMatches(point, mapID, x, y)
    if type(point) ~= "table" or type(point.position) ~= "table" then return false end
    if Secret(point.uiMapID) or Secret(point.position.x) or Secret(point.position.y) then return false end
    return point.uiMapID == mapID
        and math.abs((point.position.x or -1) - x / 100) < 0.0005
        and math.abs((point.position.y or -1) - y / 100) < 0.0005
end


-- Read, never mutate, the character's current Blizzard saved lockouts.
-- No saved record means "not reported", not proof that the boss is available.
-- Difficulty-specific raid locks are informational unless the imported
-- mount notes explicitly mandate that exact difficulty.
local function SavedLockoutSummary(name,kind,bosses)
    if type(name)~="string" then return nil end
    if kind=="World Boss" and type(GetNumSavedWorldBosses)=="function"
        and type(GetSavedWorldBossInfo)=="function" then
        local ok,count=pcall(GetNumSavedWorldBosses)
        if ok and not Secret(count) and type(count)=="number" then
            for i=1,math.min(count,100) do
                local got,bossName,_,reset=pcall(GetSavedWorldBossInfo,i)
                if got and not Secret(bossName) and not Secret(reset)
                    and type(bossName)=="string" and type(reset)=="number"
                    and reset>0 and Key(bossName)==Key(name) then
                    return "World boss loot locked until reset"
                end
            end
        end
    end
    if (kind~="Raid" and kind~="Dungeon")
        or type(GetNumSavedInstances)~="function"
        or type(GetSavedInstanceInfo)~="function"
        or type(GetSavedInstanceEncounterInfo)~="function" then return nil end
    local ok,count=pcall(GetNumSavedInstances)
    if not ok or Secret(count) or type(count)~="number" then return nil end
    for i=1,math.min(count,150) do
        local success,instanceName,_,reset,difficultyID,locked,_,_,isRaid,
            _,difficultyName,encounters=pcall(GetSavedInstanceInfo,i)
        if success and not Secret(instanceName) and not Secret(reset)
            and not Secret(locked) and not Secret(difficultyName)
            and type(instanceName)=="string" and Key(instanceName)==Key(name)
            and type(reset)=="number" and reset>0 and locked==true
            and not Secret(encounters) and type(encounters)=="number" then
            local available={}
            for j=1,math.min(encounters,35) do
                local got,bossName,_,killed=pcall(GetSavedInstanceEncounterInfo,i,j)
                if got and not Secret(bossName) and not Secret(killed)
                    and type(bossName)=="string" and killed==true then
                    available[Key(bossName)]=true
                end
            end
            local matched,total=0,0
            for _,boss in ipairs(bosses or {}) do
                total=total+1
                if available[Key(boss)] then matched=matched+1 end
            end
            if matched>0 then
                return string.format("%d/%d target boss(es) defeated in %s lockout",
                    matched,total,type(difficultyName)=="string" and difficultyName or "saved")
            end
        end
    end
    return nil
end

function Planner:GetTargetOverview()
    local route = Store()
    if not route then return nil end
    local farmIndex, farm, destination = self:FindNextFarm(route.current)
    if not farmIndex or not farm then return nil end
    local key = ActionTarget(farm.action)
    local metadata = targetMetadata[key]
    local inferredExpansion = destination and ExpansionFromMap(destination.waypointMapID or destination.mapID)
    local expansion = metadata and metadata[1] or inferredExpansion
    local action = Clean(farm.action)
    local name = action:gsub("^[Rr]un%s+", ""):gsub("^[Kk]ill%s+", "")
        :gsub("%s*%([Rr]aid%)$", ""):gsub("%s*%([Dd]ungeon%)$", "")
        :gsub("%s*%([Ww]orld [Bb]oss%)$", "")
        :gsub(" on both Normal and Heroic$", "")
    local kind = metadata and metadata[2]
        or action:match("%(([Rr]aid)%)") and "Raid"
        or action:match("%(([Dd]ungeon)%)") and "Dungeon"
        or action:match("%(([Ww]orld [Bb]oss)%)") and "World Boss"
        or "Target"
    local bosses, seen = {}, {}
    for _, reward in ipairs(farm.rewards or {}) do
        local boss = Clean(reward.source)
        if boss ~= "" and boss ~= "-" and boss ~= "—"
            and not seen[Key(boss)] then
            bosses[#bosses+1], seen[Key(boss)] = boss, true
        end
    end
    if #bosses == 0 and kind == "World Boss" then bosses[1] = name end
    local arrived = destination and IsInDestination(destination.mapID) == true
    local destinationMap = destination and (destination.waypointMapID or destination.mapID)
    -- Lua logical operators collapse multiple return values. Retain all
    -- three coordinates from the guarded world-position conversion.
    local worldID, worldX, worldY
    if destination then
        worldID, worldX, worldY = WorldPosition(destinationMap, destination.x, destination.y)
    end
    local teleport, teleportLabel
    if destination and not arrived then
        local owner = BearMinimum.WorldMapDungeonPortals
        local provider = owner and owner.entriesProvider
        if type(provider) == "function" then
            local ok, sections = pcall(provider)
            if ok and type(sections) == "table" then
                local selectedScore
                local mapID = destination.waypointMapID or destination.mapID
                for _, section in ipairs(sections) do
                    for _, entry in ipairs(section.items or {}) do
                        if entry.isKnown == true and entry.disabled ~= true
                            and not Secret(entry.locID) and not Secret(entry.spellID)
                            and not Secret(entry.x) and not Secret(entry.y) then
                            local valid = (entry.isToy and type(entry.toyID) == "number")
                                or (entry.isItem and type(entry.itemID) == "number")
                                or (not entry.isToy and not entry.isItem
                                    and type(entry.spellID) == "number")
                            local score, label
                            local auto = BearMinimum.AutomaticMountPlanner
                            local preferred = valid and auto and auto:PreferredShadowlandsWormholeLabel(entry, mapID)
                            if preferred then
                                score, label = 30000, preferred
                            elseif valid and type(mapID) == "number" and entry.locID == mapID then
                                -- On the same map, choose the closest known landing
                                -- coordinate. Never compare raw X/Y across maps.
                                score = 20000
                                if type(entry.x) == "number" and type(entry.y) == "number"
                                    and type(destination.x) == "number" and type(destination.y) == "number" then
                                    local dx = entry.x - destination.x / 100
                                    local dy = entry.y - destination.y / 100
                                    score = score - math.sqrt(dx * dx + dy * dy) * 100
                                end
                                label = entry.text or "Known teleport"
                                if key == "sepulcher of the first ones"
                                    and entry.spellID == 373192 then
                                    label = "Sepulcher of the First Ones raid teleport"
                                end
                            elseif valid and worldID and type(entry.locID)=="number"
                                and type(entry.x)=="number" and type(entry.y)=="number" then
                                local landingID, landingX, landingY=WorldPosition(
                                    entry.locID, entry.x*100, entry.y*100)
                                if landingID==worldID
                                    and type(worldX)=="number" and type(worldY)=="number"
                                    and type(landingX)=="number" and type(landingY)=="number" then
                                    local dx,dy=landingX-worldX,landingY-worldY
                                    score=15000-math.sqrt(dx*dx+dy*dy)/100
                                    label=entry.text or "Nearby owned teleport"
                                end
                            end
                            if not score and valid and expansion
                                and entry.spellID == wormholesByExpansion[expansion] then
                                -- Prefer a named selectable portal destination over a
                                -- generic expansion-level random wormhole. Only the
                                -- owned toy is verified by the provider: Blizzard does
                                -- not expose its unlocked gossip menu to the planner.
                                local namedChoice
                                label, namedChoice = WormholeTravelLabel(expansion, destination)
                                score = namedChoice and 100 or 10
                            end
                            if score and (not selectedScore or score > selectedScore) then
                                teleport, teleportLabel, selectedScore = entry, label, score
                            end
                        end
                    end
                end
            end
        end
    end
    return {
        index = farmIndex, step = farm, destination = destination,
        expansion = expansion,
        kind = kind, name = name, bosses = bosses,
        arrived = arrived, teleport = teleport, teleportLabel = teleportLabel,
        lockout = SavedLockoutSummary(name,kind,bosses),
    }
end

-- Present manual controls at the same level as the grouped farming target.
-- The original route rows and their completion evidence are retained.
function Planner:MoveTarget(direction)
    local route = Store()
    if not route then return end
    local currentIndex = self:FindNextFarm(route.current)
    if not currentIndex then return end
    local targetIndex
    if direction > 0 then
        targetIndex = self:FindNextFarm(currentIndex + 1)
    elseif direction < 0 then
        for i = currentIndex - 1, 1, -1 do
            if IsFarmingAction(route.steps[i]) then targetIndex = i break end
        end
    end
    if not targetIndex then return end
    route.current = targetIndex
    if self.NotifyChanged then self:NotifyChanged() end
end
function Planner:MarkTarget(state)
    if state ~= "done" and state ~= "skip" then return end
    local route = Store()
    if not route then return end
    local farmIndex = self:FindNextFarm(route.current)
    if not farmIndex then return end
    for i = route.current, farmIndex - 1 do
        if not IsFarmingAction(route.steps[i]) then route.completed[i] = true end
    end
    if state == "done" then
        route.completed[farmIndex] = true
        route.skipped[farmIndex] = nil
    else
        route.skipped[farmIndex] = true
        route.completed[farmIndex] = nil
    end
    local nextIndex = self:FindNextFarm(farmIndex + 1)
    route.current = nextIndex or (#route.steps + 1)
    if self.NotifyChanged then self:NotifyChanged() end
end

-- Auto-place only when no personal waypoint conflicts. A manual pin button
-- can explicitly replace an existing personal waypoint if Ryan chooses.
function Planner:SyncTargetWaypoint(target)
    if not target or target.arrived or not target.destination then return end
    local point = target.destination
    local mapID = point.waypointMapID or point.mapID
    if type(mapID) ~= "number" or type(point.x) ~= "number"
        or type(point.y) ~= "number" then return end
    if not C_Map or not C_Map.GetUserWaypoint or not C_Map.SetUserWaypoint then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
    local route = Store()
    if not route then return end
    if route.waypointAttemptedTarget == target.index then return end
    local ok, existing = pcall(C_Map.GetUserWaypoint)
    if not ok or Secret(existing) then return end
    if existing and not CurrentWaypointMatches(existing, mapID, point.x, point.y) then
        local mine = route.autoWaypoint
        if not mine or not CurrentWaypointMatches(existing, mine.mapID, mine.x, mine.y) then
            return -- Respect a manually placed waypoint.
        end
    end
    local success = self:Navigate(target.index)
    if success then
        route.waypointAttemptedTarget = target.index
        route.autoWaypoint = {mapID = mapID, x = point.x, y = point.y}
    end
end

-- An exact-region arrival can replace prior travel-only instructions, but
-- never marks the farming boss completed. This works after a click or any
-- other means of getting to the same zone.
function Planner:OnZoneArrival()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
    local plan = self:GetCurrentPlan()
    if not plan or not plan.arrived then return end
    local route = Store()
    if plan.travelIndex and plan.travelIndex >= plan.index then
        -- Arrival in Oribos completes the obsolete hub/portal travel legs,
        -- but never advances over a farming encounter.
        for i = plan.index, plan.travelIndex do
            if IsFarmingAction(route.steps[i]) then return end
        end
        for i = plan.index, plan.travelIndex do route.completed[i] = true end
        route.current = plan.travelIndex + 1
    elseif plan.farmIndex and plan.index < plan.farmIndex then
        for i = plan.index, plan.farmIndex - 1 do
            if not IsFarmingAction(route.steps[i]) then route.completed[i] = true end
        end
        route.current = plan.farmIndex
    else
        return
    end
    if self.NotifyChanged then self:NotifyChanged() end
end

local function BossMatches(a, b)
    local left, right = Key(a), Key(b)
    return #right >= 5 and #left >= 5
        and (left == right or left:find(right, 1, true) ~= nil
            or right:find(left, 1, true) ~= nil)
end
function Planner:OnBossDefeated(encounterID, encounterName)
    if Secret(encounterID) or Secret(encounterName)
        or type(encounterName) ~= "string" then return end
    local stamp = type(GetTime) == "function" and GetTime() or 0
    local eventKey = tostring(encounterID) .. ":" .. encounterName
    if lastEncounterKey == eventKey and stamp > 0
        and stamp - (self.lastEncounterTime or 0) < 3 then return end
    lastEncounterKey, self.lastEncounterTime = eventKey, stamp
    local route = Store()
    if not route then return end
    local farmIndex, step = self:FindNextFarm(route.current)
    if not farmIndex or not IsFarmingAction(step) then return end
    local wanted = {}
    for _, reward in ipairs(step.rewards or {}) do
        local name = reward.source
        if type(name) == "string" and #Clean(name) > 4
            and Key(name) ~= "trash " and Key(name) ~= "unknown " then
            wanted[Key(name)] = name
        end
    end
    if not next(wanted) then
        local target = step.action:match("^[Kk]ill%s+(.+)")
        if target and #target > 4 then wanted[Key(target)] = target end
    end
    if not next(wanted) then return end
    route.killedBosses = type(route.killedBosses) == "table" and route.killedBosses or {}
    local progress = route.killedBosses[farmIndex] or {}
    local matched = false
    for id, bossName in pairs(wanted) do
        if BossMatches(encounterName, bossName) then progress[id], matched = true, true end
    end
    if not matched then return end
    route.killedBosses[farmIndex] = progress
    for id in pairs(wanted) do if not progress[id] then return end end
    -- If the instance map didn't inherit its outer-zone mapID, arrival alone
    -- may not have advanced travel instructions. A matching successful boss
    -- event is authoritative: complete only the intervening travel actions.
    if farmIndex > route.current then
        for i = route.current, farmIndex - 1 do
            if not IsFarmingAction(route.steps[i]) then route.completed[i] = true end
        end
        route.current = farmIndex
    end
    -- The boss is defeated whether or not the mount dropped. Advance only on
    -- a supported, matching encounter. Defer secure UI changes through combat.
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        pendingEncounter = farmIndex
    else
        self:Mark("done")
    end
end

-- Apply only a route's EXPLICIT mount-specific difficulty notes, and only
-- while outside any instance/combat. Never guess requirements by expansion.
local function RequiredDifficulty(step)
    if not step then return nil end
    local notes = table.concat(step.notes or {}, " "):lower()
    for _, reward in ipairs(step.rewards or {}) do
        notes = notes .. " " .. tostring(reward.note or ""):lower()
    end
    local action = (step.action or ""):lower()
    local isRaid = action:find("(raid)", 1, true)
    local isDungeon = action:find("(dungeon)", 1, true)
    if not (isRaid or isDungeon) then return nil end
    local exact25 = notes:find("heroic 25 only", 1, true)
        or notes:find("25 heroic only", 1, true)
        or notes:find("25-player heroic", 1, true)
    if isRaid and exact25 then return "raid", 6 end
    if notes:find("mythic only", 1, true) then
        return isRaid and "raid" or "dungeon", isRaid and 16 or 23
    end
    if notes:find("heroic only", 1, true)
        and not notes:find("normal and heroic", 1, true) then
        return isRaid and "raid" or "dungeon", isRaid and 15 or 2
    end
    return nil
end
function Planner:ApplyRequiredDifficulty()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
    local plan = self:GetCurrentPlan()
    if not plan or not plan.farm then return end
    local kind, required = RequiredDifficulty(plan.farm)
    if not required then return end
    local inInstance, instanceType
    if type(IsInInstance) == "function" then
        inInstance, instanceType = IsInInstance()
    end
    if inInstance == true or (instanceType and instanceType ~= "none") then return end
    if IsInGroup and IsInGroup() and UnitIsGroupLeader
        and not UnitIsGroupLeader("player") then return end
    local getter, setter
    if kind == "raid" then
        getter, setter = GetRaidDifficultyID, SetRaidDifficultyID
    else
        getter, setter = GetDungeonDifficultyID, SetDungeonDifficultyID
    end
    if type(getter) ~= "function" or type(setter) ~= "function" then return end
    local ok, present = pcall(getter)
    if not ok or Secret(present) or type(present) ~= "number" then return end
    if present == required then return end
    -- No repeating failed difficulty mutations every event.
    local route = Store()
    local key = tostring(plan.farmIndex) .. ":" .. required
    if route.difficultyAttempted == key then return end
    route.difficultyAttempted = key
    pcall(setter, required)
end

-- A boss kill can be missed when encounter events are restricted, secret,
-- or the UI reloads between the kill and post-combat processing. Blizzard's
-- saved-instance encounter list is the authoritative recovery evidence.
-- Never complete a target based on corpse visibility, zone arrival, or a
-- lockout from the wrong difficulty.
function Planner:ReconcileCurrentFarmLockout()
    if type(InCombatLockdown)=="function" and InCombatLockdown() then return false end
    if type(GetNumSavedInstances)~="function"
        or type(GetSavedInstanceInfo)~="function"
        or type(GetSavedInstanceEncounterInfo)~="function" then return false end
    local route=Store()
    if not route then return false end
    local farmIndex,step=self:FindNextFarm(route.current)
    if not farmIndex or not IsFarmingAction(step) then return false end
    local action=Clean(step.action)
    local kind=action:lower():find("(raid)",1,true) and "raid"
        or action:lower():find("(dungeon)",1,true) and "dungeon"
    if not kind then return false end
    local instanceName=action:gsub("^[Rr]un%s+","")
        :gsub("%s*%([Rr]aid%)$","")
        :gsub("%s*%([Dd]ungeon%)$","")
        :gsub(" on both Normal and Heroic$","")
    local requiredKind,requiredDifficulty=RequiredDifficulty(step)
    if requiredKind and requiredKind~=kind then return false end
    local wanted={}
    for _,reward in ipairs(step.rewards or {}) do
        if type(reward.source)=="string" and not Secret(reward.source)
            and #Clean(reward.source)>=5 then
            wanted[Key(reward.source)]=reward.source
        end
    end
    if not next(wanted) then return false end
    local ok,count=pcall(GetNumSavedInstances)
    if not ok or Secret(count) or type(count)~="number" then return false end
    for i=1,math.min(count,150) do
        local got,name,_,reset,difficultyID,locked,_,_,isRaid,_,_,encounterCount =
            pcall(GetSavedInstanceInfo,i)
        if got and not Secret(name) and not Secret(reset)
            and not Secret(difficultyID) and not Secret(locked)
            and not Secret(isRaid) and not Secret(encounterCount)
            and type(name)=="string" and Key(name)==Key(instanceName)
            and type(reset)=="number" and reset>0 and locked==true
            and isRaid==(kind=="raid")
            and (not requiredDifficulty or difficultyID==requiredDifficulty)
            and type(encounterCount)=="number" then
            local killed={}
            for j=1,math.min(encounterCount,35) do
                local found,bossName,_,dead=pcall(GetSavedInstanceEncounterInfo,i,j)
                if found and not Secret(bossName) and not Secret(dead)
                    and type(bossName)=="string" and dead==true then
                    for key,wantedName in pairs(wanted) do
                        if BossMatches(bossName,wantedName) then killed[key]=true end
                    end
                end
            end
            local allKilled=true
            for key in pairs(wanted) do
                if not killed[key] then allKilled=false break end
            end
            if allKilled then
                route.killedBosses=type(route.killedBosses)=="table"
                    and route.killedBosses or {}
                route.killedBosses[farmIndex]=killed
                -- MarkTarget only advances the matched active target and
                -- preserves all imported progress and skipped statuses.
                if farmIndex>route.current then
                    for k=route.current,farmIndex-1 do
                        if not IsFarmingAction(route.steps[k]) then
                            route.completed[k]=true
                        end
                    end
                    route.current=farmIndex
                end
                self:MarkTarget("done")
                return true
            end
        end
    end
    return false
end

function Planner:Print(message)
    if BearMinimum.Print then
        BearMinimum.Print(message)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff98Mount Planner:|r " .. tostring(message))
    end
end
local events = CreateFrame("Frame")
for _, event in ipairs({
    "COMPANION_LEARNED", "COMPANION_UNLEARNED",
    "BOSS_KILL", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "TOYS_UPDATED",
    "UPDATE_INSTANCE_INFO",
}) do events:RegisterEvent(event) end
-- ENCOUNTER_END is subject to addon restrictions on some 12.x builds;
-- never make module loading depend on permission to subscribe to it.
pcall(events.RegisterEvent, events, "ENCOUNTER_END")
events:SetScript("OnEvent", function(_, event, ...)
    local automatic=BearMinimum.AutomaticMountPlanner
    if automatic and automatic:IsEnabled() then
        pendingEncounter=nil
        return -- Automatic owner observes only its visible route; never mutate the manual route.
    end
    if event == "ENCOUNTER_END" then
        local encounterID, encounterName, _, _, success = ...
        if not Secret(success) and success == 1 then
            Planner:OnBossDefeated(encounterID, encounterName)
        end
    elseif event == "BOSS_KILL" then
        local encounterID, encounterName = ...
        Planner:OnBossDefeated(encounterID, encounterName)
    elseif event == "PLAYER_REGEN_ENABLED" then
        local route = Store()
        if route and pendingEncounter == route.current then
            pendingEncounter = nil
            Planner:Mark("done")
        end
        if type(RequestRaidInfo)=="function" then pcall(RequestRaidInfo) end
        Planner:ReconcileCurrentFarmLockout()
        Planner:OnZoneArrival()
        Planner:ApplyRequiredDifficulty()
        if Planner.NotifyChanged then Planner:NotifyChanged() end
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
        if type(RequestRaidInfo)=="function"
            and (not InCombatLockdown or not InCombatLockdown()) then
            pcall(RequestRaidInfo)
        end
        Planner:ReconcileCurrentFarmLockout()
        Planner:OnZoneArrival()
        Planner:ApplyRequiredDifficulty()
        if Planner.NotifyChanged then Planner:NotifyChanged() end
    elseif event == "UPDATE_INSTANCE_INFO" then
        Planner:ReconcileCurrentFarmLockout()
        if Planner.NotifyChanged then Planner:NotifyChanged() end
    elseif event == "SPELLS_CHANGED" or event == "TOYS_UPDATED" then
        if Planner.NotifyChanged then Planner:NotifyChanged() end
    else
        collectedCache = nil
        if Planner.NotifyChanged then Planner:NotifyChanged() end
    end
end)
