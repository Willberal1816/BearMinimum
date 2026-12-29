-- BearMinimum Social quick-join helpers.
-- Keeps Blizzard quick-join state folded into the Social/Friends lane without polling.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local quickJoinCache = {
    revision = 0,
    builtAt = 0,
    byName = nil,
    byGuid = nil,
}

local QUICK_JOIN_CACHE_SECONDS = 2
local TOAST_FRAME_NAMES = {
    "QuickJoinToastButton",
    "QuickJoinToastFrame",
    "QuickJoinToastButtonToast",
}

local function NormalizeName(value)
    value = Trim(value):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    value = value:gsub("%-", "-")
    return value:lower()
end

local function StripRealm(value)
    value = Trim(value)
    return Trim((value:gsub("%-.*$", "")))
end

local BuildFullName

local function AddNameLookup(byName, value, info)
    local key = NormalizeName(value)
    if key ~= "" and not byName[key] then
        byName[key] = info
    end

    local shortKey = NormalizeName(StripRealm(value))
    if shortKey ~= "" and not byName[shortKey] then
        byName[shortKey] = info
    end
end

local function NormalizeGUID(value)
    return Trim(value):lower()
end

local function AddGuidLookup(byGuid, value, info)
    local key = NormalizeGUID(value)
    if key ~= "" and not byGuid[key] then
        byGuid[key] = info
    end
end

local function AddResolvedGuidNameLookup(byName, guid, joinInfo)
    guid = Trim(guid)
    if guid == "" then
        return
    end

    local values
    if type(GetPlayerInfoByGUID) == "function" then
        values = { pcall(GetPlayerInfoByGUID, guid) }
    elseif C_PlayerInfo and type(C_PlayerInfo.GetPlayerInfoByGUID) == "function" then
        values = { pcall(C_PlayerInfo.GetPlayerInfoByGUID, guid) }
    end
    if not values or not values[1] then
        return
    end

    local name, realm
    if type(values[2]) == "table" then
        local info = values[2]
        name = info.name or info.characterName or info.playerName
        realm = info.realmName or info.realm or info.normalizedRealmName
    else
        name = values[7] or values[6] or values[5]
        realm = values[8] or values[7]
        if type(values[6]) == "string" and Trim(values[6]) ~= "" then
            name = values[6]
            realm = values[7]
        end
    end

    local fullName = BuildFullName(name, realm)
    AddNameLookup(byName, fullName ~= "" and fullName or name, joinInfo)
end

local function PickTextFromTable(info, keys)
    if type(info) ~= "table" then
        return ""
    end
    for _, key in ipairs(keys) do
        local value = Trim(info[key])
        if value ~= "" then
            return value
        end
    end
    return ""
end

BuildFullName = function(name, realm)
    name = Trim(name)
    realm = Trim(realm)
    if name == "" then
        return ""
    end
    if name:find("-", 1, true) or realm == "" then
        return name
    end
    if COS_BuildPlayerFullName then
        return COS_BuildPlayerFullName(name, realm)
    end
    return name .. "-" .. realm
end

local function AddMemberLookup(byName, byGuid, member, joinInfo)
    if type(member) == "string" then
        if member:match("^Player%-") then
            AddGuidLookup(byGuid, member, joinInfo)
            AddResolvedGuidNameLookup(byName, member, joinInfo)
        else
            AddNameLookup(byName, member, joinInfo)
        end
        return
    end
    if type(member) ~= "table" then
        return
    end

    local guid = PickTextFromTable(member, {
        "guid",
        "playerGuid",
        "playerGUID",
        "characterGUID",
        "characterGuid",
        "wowGUID",
        "wowGuid",
    })
    if guid ~= "" then
        AddGuidLookup(byGuid, guid, joinInfo)
        AddResolvedGuidNameLookup(byName, guid, joinInfo)
    end

    local name = PickTextFromTable(member, {
        "name",
        "memberName",
        "playerName",
        "characterName",
        "toonName",
        "nameWithRealm",
        "fullName",
    })
    local realm = PickTextFromTable(member, {
        "realm",
        "realmName",
        "realmDisplayName",
        "normalizedRealmName",
    })
    local fullName = BuildFullName(name, realm)
    AddNameLookup(byName, fullName ~= "" and fullName or name, joinInfo)
end

local function AddMemberListLookup(byName, byGuid, members, joinInfo)
    if type(members) ~= "table" then
        return
    end
    for _, member in pairs(members) do
        AddMemberLookup(byName, byGuid, member, joinInfo)
    end
end

local function GetGroupValues(fnName, groupGUID)
    if not (C_SocialQueue and type(C_SocialQueue[fnName]) == "function") then
        return nil
    end
    local values = { pcall(C_SocialQueue[fnName], groupGUID) }
    if not values[1] then
        return nil
    end
    if type(values[2]) == "table" then
        return values[2]
    end
    return values
end

local function PickActivityFromTable(info, depth)
    if type(info) ~= "table" then
        return Trim(info)
    end
    depth = tonumber(depth) or 0

    local text = PickTextFromTable(info, {
        "activityName",
        "queueName",
        "name",
        "title",
        "dungeonName",
        "instanceName",
        "description",
        "fullName",
        "activityFullName",
    })
    if text ~= "" then
        return text
    end

    local lfgID = tonumber(info.lfgListID or info.searchResultID or info.resultID)
    if lfgID and C_LFGList and type(C_LFGList.GetSearchResultInfo) == "function" then
        local ok, result = pcall(C_LFGList.GetSearchResultInfo, lfgID)
        if ok and type(result) == "table" then
            text = PickTextFromTable(result, { "name", "activityName", "comment" })
            if text ~= "" then
                return text
            end
        end
    end

    if depth < 2 then
        for _, value in pairs(info) do
            if type(value) == "table" then
                text = PickActivityFromTable(value, depth + 1)
                if text ~= "" then
                    return text
                end
            end
        end
    end
    return ""
end

local function PickActivityFromQueue(queue)
    return PickActivityFromTable(queue, 0)
end

local function PickActivityText(groupInfo, queues)
    local text = PickTextFromTable(groupInfo, {
        "activityName",
        "queueName",
        "name",
        "title",
        "dungeonName",
        "instanceName",
        "comment",
        "description",
    })
    if text ~= "" then
        return text
    end

    if type(queues) == "table" then
        for _, queue in pairs(queues) do
            text = PickActivityFromQueue(queue)
            if text ~= "" then
                return text
            end
        end
    end
    return "Quick Join available"
end

local function AddGroupLookup(byName, byGuid, groupGUID)
    if Trim(groupGUID) == "" then
        return
    end

    local groupInfo = GetGroupValues("GetGroupInfo", groupGUID)
    local members = GetGroupValues("GetGroupMembers", groupGUID)
    local queues = GetGroupValues("GetGroupQueues", groupGUID)
    local joinInfo = {
        groupGUID = groupGUID,
        activityText = PickActivityText(groupInfo, queues),
    }

    AddMemberListLookup(byName, byGuid, members, joinInfo)
    AddMemberListLookup(byName, byGuid, groupInfo and (groupInfo.members or groupInfo.players or groupInfo.friends), joinInfo)
end

local function BuildQuickJoinLookup()
    local byName = {}
    local byGuid = {}
    if not (C_SocialQueue and type(C_SocialQueue.GetAllGroups) == "function") then
        return byName, byGuid
    end

    local ok, groups = pcall(C_SocialQueue.GetAllGroups)
    if not ok or type(groups) ~= "table" then
        return byName, byGuid
    end
    for _, groupGUID in pairs(groups) do
        AddGroupLookup(byName, byGuid, groupGUID)
    end
    return byName, byGuid
end

local function RefreshQuickJoinCache(force)
    local now = time and time() or 0
    if not force and quickJoinCache.byName and quickJoinCache.byGuid and now > 0 and (now - (quickJoinCache.builtAt or 0)) < QUICK_JOIN_CACHE_SECONDS then
        return quickJoinCache.byName, quickJoinCache.byGuid
    end

    quickJoinCache.byName, quickJoinCache.byGuid = BuildQuickJoinLookup()
    quickJoinCache.builtAt = now
    quickJoinCache.revision = (tonumber(quickJoinCache.revision) or 0) + 1
    return quickJoinCache.byName, quickJoinCache.byGuid
end

function COS_InvalidateSocialQuickJoin()
    quickJoinCache.byName = nil
    quickJoinCache.byGuid = nil
    quickJoinCache.builtAt = 0
    quickJoinCache.revision = (tonumber(quickJoinCache.revision) or 0) + 1
end

function COS_GetSocialQuickJoinRevision()
    RefreshQuickJoinCache(false)
    return tonumber(quickJoinCache.revision) or 0
end

function COS_ApplySocialQuickJoinToFriend(record)
    if type(record) ~= "table" then
        return record
    end

    local byName, byGuid = RefreshQuickJoinCache(false)
    local joinInfo = byGuid and (byGuid[NormalizeGUID(record.playerGUID)]
        or byGuid[NormalizeGUID(record.guid)]
        or byGuid[NormalizeGUID(record.characterGUID)]
        or byGuid[NormalizeGUID(record.activeToonGUID)])
    if not joinInfo and byName then
        joinInfo = byName[NormalizeName(record.name)]
            or byName[NormalizeName(record.activeToon)]
            or byName[NormalizeName(record.activeToonShort)]
            or byName[NormalizeName(record.displayName)]
            or byName[NormalizeName(record.bnetFullName)]
            or byName[NormalizeName(record.bnetDisplayName)]
    end

    record.joinable = joinInfo ~= nil
    record.joinGroupGUID = joinInfo and joinInfo.groupGUID or nil
    record.joinActivityText = joinInfo and joinInfo.activityText or nil

    if record.joinable == true and COS_BenchListPolicyCanGroup then
        local allowed = COS_BenchListPolicyCanGroup(record, { record = record, source = "quick_join_friend" })
        if not allowed then
            record.joinable = false
            record.joinGroupGUID = nil
            record.joinActivityText = "BenchList: Do Not Group"
        end
    end
    return record
end

function COS_ApplySocialQuickJoinToFriends(records)
    RefreshQuickJoinCache(false)
    for _, record in ipairs(records or {}) do
        COS_ApplySocialQuickJoinToFriend(record)
    end
end

local function GetPlayerRoleFlags()
    local role = "DAMAGER"
    if GetSpecialization and GetSpecializationRole then
        local spec = GetSpecialization()
        if spec then
            local ok, specRole = pcall(GetSpecializationRole, spec)
            if ok and specRole then
                role = specRole
            end
        end
    elseif UnitGroupRolesAssigned then
        local ok, unitRole = pcall(UnitGroupRolesAssigned, "player")
        if ok and unitRole and unitRole ~= "NONE" then
            role = unitRole
        end
    end

    return role == "TANK", role == "HEALER", role == "DAMAGER" or role == "NONE"
end


local function AddQuickJoinTooltipLine(tooltip, text, r, g, b, wrap)
    text = Trim(text)
    if text == "" or not (tooltip and tooltip.AddLine) then return end
    tooltip:AddLine(text, r or 0.75, g or 0.75, b or 0.75, wrap ~= false)
end

local function TooltipHasAnyLine(tooltip)
    if not (tooltip and tooltip.NumLines) then return true end
    local ok, lineCount = pcall(tooltip.NumLines, tooltip)
    return (not ok) or (tonumber(lineCount) or 0) > 0
end

local function GetSocialQueueGroupInfo(groupGUID)
    if not (C_SocialQueue and type(C_SocialQueue.GetGroupInfo) == "function") then
        return false, 0
    end
    local values = { pcall(C_SocialQueue.GetGroupInfo, groupGUID) }
    if not values[1] then return false, 0 end
    return values[2] and true or false, tonumber(values[3]) or 0
end

local function GetQuickJoinHeaderName(groupGUID, record)
    if type(SocialQueueUtil_GetHeaderName) == "function" then
        local ok, name = pcall(SocialQueueUtil_GetHeaderName, groupGUID)
        name = ok and Trim(name) or ""
        if name ~= "" then return name end
    end
    local name = Trim(record and (record.displayName or record.activeToon or record.name))
    return name ~= "" and name or "Quick Join"
end

local function HasRelationshipWithQuickJoinLeader(groupGUID)
    if type(SocialQueueUtil_HasRelationshipWithLeader) ~= "function" then return false end
    local ok, value = pcall(SocialQueueUtil_HasRelationshipWithLeader, groupGUID)
    return ok and value and true or false
end

local function TryBlizzardQuickJoinTooltip(tooltip, record, groupGUID)
    groupGUID = Trim(groupGUID)
    if groupGUID == "" or not (tooltip and type(SocialQueueUtil_SetTooltip) == "function") then
        return false
    end

    local queues = GetGroupValues("GetGroupQueues", groupGUID)
    if type(queues) ~= "table" or not queues[1] then return false end
    if tooltip.ClearLines then tooltip:ClearLines() end

    local headerName = GetQuickJoinHeaderName(groupGUID, record)
    local canJoin = GetSocialQueueGroupInfo(groupGUID)
    local hasRelationship = HasRelationshipWithQuickJoinLeader(groupGUID)
    local ok = pcall(SocialQueueUtil_SetTooltip, tooltip, headerName, queues, canJoin, hasRelationship)
    return ok and TooltipHasAnyLine(tooltip)
end

local function FindFirstNumber(info, keys, depth)
    if type(info) ~= "table" then return nil end
    for _, key in ipairs(keys) do
        local value = tonumber(info[key])
        if value then return value end
    end
    depth = tonumber(depth) or 0
    if depth >= 3 then return nil end
    for _, value in pairs(info) do
        if type(value) == "table" then
            local found = FindFirstNumber(value, keys, depth + 1)
            if found then return found end
        end
    end
    return nil
end

local function GetQueueDisplayName(queue)
    if type(queue) ~= "table" then return "" end
    if type(SocialQueueUtil_GetQueueName) == "function" and type(queue.queueData) == "table" then
        local ok, text = pcall(SocialQueueUtil_GetQueueName, queue.queueData)
        text = ok and Trim(text) or ""
        if text ~= "" then return text end
    end
    return PickActivityFromQueue(queue)
end

local function TryLFGListTooltip(tooltip, queues)
    if not (tooltip and type(LFGListUtil_SetSearchEntryTooltip) == "function" and type(queues) == "table") then
        return false
    end
    for _, queue in ipairs(queues) do
        local queueData = type(queue) == "table" and queue.queueData or nil
        local resultID = tonumber(queueData and queueData.lfgListID or queue and queue.lfgListID)
        if resultID and C_LFGList and type(C_LFGList.HasSearchResultInfo) == "function" then
            local okHas, hasInfo = pcall(C_LFGList.HasSearchResultInfo, resultID)
            if okHas and hasInfo then
                if tooltip.ClearLines then tooltip:ClearLines() end
                local ok = pcall(LFGListUtil_SetSearchEntryTooltip, tooltip, resultID, _G.LFG_LIST_UTIL_SUPPRESS_AUTO_ACCEPT_LINE)
                if ok and TooltipHasAnyLine(tooltip) then return true end
            end
        end
    end
    return false
end

local function GetRoleIcon(role)
    role = Trim(role):upper()
    if role == "DPS" or role == "DAMAGE" then role = "DAMAGER" end
    if role == "TANK" then return _G.INLINE_TANK_ICON or "Tank" end
    if role == "HEALER" or role == "HEAL" then return _G.INLINE_HEALER_ICON or "Healer" end
    if role == "DAMAGER" then return _G.INLINE_DAMAGER_ICON or "Damage" end
    return ""
end

local function AddFallbackAvailableRoles(tooltip, queues)
    local tank, healer, damage = false, false, false
    if type(queues) == "table" then
        for _, queue in pairs(queues) do
            if type(queue) == "table" then
                tank = tank or queue.needTank or FindFirstNumber(queue, { "needTank", "tank" }, 0) == 1
                healer = healer or queue.needHealer or FindFirstNumber(queue, { "needHealer", "healer" }, 0) == 1
                damage = damage or queue.needDamage or queue.needDamager or FindFirstNumber(queue, { "needDamage", "needDamager", "damage", "damager" }, 0) == 1
            end
        end
    end
    local parts = {}
    if tank then parts[#parts + 1] = GetRoleIcon("TANK") end
    if healer then parts[#parts + 1] = GetRoleIcon("HEALER") end
    if damage then parts[#parts + 1] = GetRoleIcon("DAMAGER") end
    if #parts > 0 then
        AddQuickJoinTooltipLine(tooltip, "Available Roles: " .. table.concat(parts, " "), 1, 0.82, 0, true)
    end
end

local function AddFallbackQuickJoinTooltipLines(tooltip, record, groupGUID)
    local queues = GetGroupValues("GetGroupQueues", groupGUID)
    if TryLFGListTooltip(tooltip, queues) then return end

    local title = Trim(record and record.joinActivityText or "")
    if title == "" then title = "Quick Join available" end
    tooltip:SetText(title, 1, 0.82, 0)

    if type(queues) == "table" then
        for _, queue in ipairs(queues) do
            local queueName = GetQueueDisplayName(queue)
            if queueName ~= "" and queueName ~= title then
                AddQuickJoinTooltipLine(tooltip, queueName, 0.75, 0.75, 0.75, true)
            end
        end
    end

    local members = GetGroupValues("GetGroupMembers", groupGUID)
    if type(members) == "table" and #members > 0 then
        AddQuickJoinTooltipLine(tooltip, "Members: " .. tostring(#members), 1, 0.82, 0, false)
    end
    AddFallbackAvailableRoles(tooltip, queues)
end

function COS_ShowSocialQuickJoinTooltip(owner, record)
    if not (GameTooltip and owner) then return false end
    local groupGUID = Trim(record and record.joinGroupGUID or "")
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_LEFT")
    if TryBlizzardQuickJoinTooltip(GameTooltip, record, groupGUID) then
        GameTooltip:Show()
        return true
    end
    if GameTooltip.ClearLines then GameTooltip:ClearLines() end
    AddFallbackQuickJoinTooltipLines(GameTooltip, record, groupGUID)
    GameTooltip:Show()
    return true
end

function COS_RequestSocialQuickJoin(record)
    local groupGUID = Trim(record and record.joinGroupGUID or "")
    if groupGUID == "" or not (C_SocialQueue and type(C_SocialQueue.RequestToJoin) == "function") then
        return false
    end

    if COS_BenchListPolicyCanGroup then
        local allowed = COS_BenchListPolicyCanGroup(record, { record = record, source = "quick_join_request" })
        if not allowed then
            return false
        end
    end

    local tank, healer, damager = GetPlayerRoleFlags()
    local ok = pcall(C_SocialQueue.RequestToJoin, groupGUID, tank, healer, damager)
    if ok then
        return true
    end
    ok = pcall(C_SocialQueue.RequestToJoin, groupGUID)
    return ok and true or false
end

function COS_SuppressBlizzardQuickJoinToasts()
    if InCombatLockdown and InCombatLockdown() then
        return
    end

    for _, frameName in ipairs(TOAST_FRAME_NAMES) do
        local frame = _G and _G[frameName]
        if frame and frame.Hide then
            if not frame.BearMinimumQuickJoinSuppressed and frame.HookScript then
                frame.BearMinimumQuickJoinSuppressed = true
                pcall(frame.HookScript, frame, "OnShow", function(self)
                    if self and self.Hide and not (InCombatLockdown and InCombatLockdown()) then
                        pcall(self.Hide, self)
                    end
                end)
            end
            if frame.IsShown and frame:IsShown() then
                pcall(frame.Hide, frame)
            end
        end
    end
end

local eventFrame = CreateFrame and CreateFrame("Frame") or nil
if eventFrame then
    pcall(eventFrame.RegisterEvent, eventFrame, "SOCIAL_QUEUE_UPDATE")
    pcall(eventFrame.RegisterEvent, eventFrame, "GROUP_ROSTER_UPDATE")
    eventFrame:SetScript("OnEvent", function()
        COS_InvalidateSocialQuickJoin()
        COS_SuppressBlizzardQuickJoinToasts()
        if COS_InvalidateFriendContactList then COS_InvalidateFriendContactList() end
        if COS_ScheduleFriendsModeRosterRefresh then COS_ScheduleFriendsModeRosterRefresh(0.15) end
    end)
end

if C_Timer and C_Timer.After then
    C_Timer.After(1.0, COS_SuppressBlizzardQuickJoinToasts)
    C_Timer.After(5.0, COS_SuppressBlizzardQuickJoinToasts)
else
    COS_SuppressBlizzardQuickJoinToasts()
end
