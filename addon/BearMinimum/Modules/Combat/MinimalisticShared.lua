-- MinimalisticShared.lua: shared helpers for Minimalistic unit/party/pet/castbar modules.
local BM = BearMinimum or {}
BearMinimum = BM

local S = {}
BM.MinimalisticShared = S

function S.IsCombat()
    return InCombatLockdown() == true
end

function S.IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

function S.SafeValue(object, methodName)
    local method = object and object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object)
    if not ok or S.IsSecret(value) then return nil end
    return value
end

function S.SafeObjectType(object, expected)
    return object ~= nil and S.SafeValue(object, "GetObjectType") == expected
end

function S.EnsurePingable(frame)
    if not frame or InCombatLockdown() or not PingableType_UnitFrameMixin then return end
    if type(frame.SetAttribute) == "function" then
        pcall(frame.SetAttribute, frame, "ping-receiver", true)
    end
    frame.IsPingable = true
    if type(frame.UpdatePingAttributes) ~= "function" then
        Mixin(frame, PingableType_UnitFrameMixin)
    end
    if type(frame.UpdatePingAttributes) == "function" then
        pcall(frame.UpdatePingAttributes, frame)
    end
end
