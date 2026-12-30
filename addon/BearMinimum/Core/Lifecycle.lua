-- Lifecycle.lua: single shared event frame for login, reload, and zone hooks.
-- Prevents new modules from creating redundant PLAYER_ENTERING_WORLD frames.

local loginCbs = {}
local loginOrReloadCbs = {}
local zoneCbs = {}
local loggedIn = false

local function runSafe(fn, ...)
    if type(fn) ~= "function" then return end
    pcall(fn, ...)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_LOGIN" then
        loggedIn = true
        for _, fn in ipairs(loginCbs) do runSafe(fn) end
        loginCbs = {}
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        if isInitialLogin or isReloadingUi then
            for _, fn in ipairs(loginOrReloadCbs) do
                runSafe(fn, isInitialLogin, isReloadingUi)
            end
        end
        for _, fn in ipairs(zoneCbs) do
            runSafe(fn, isInitialLogin, isReloadingUi)
        end
    end
end)

function BM_OnLogin(fn)
    if type(fn) ~= "function" then return end
    if loggedIn then
        runSafe(fn)
    else
        loginCbs[#loginCbs + 1] = fn
    end
end

function BM_OnLoginOrReload(fn)
    if type(fn) ~= "function" then return end
    loginOrReloadCbs[#loginOrReloadCbs + 1] = fn
end

function BM_OnZone(fn)
    if type(fn) ~= "function" then return end
    zoneCbs[#zoneCbs + 1] = fn
end

local function BM_UnpackSafeCall(ok, ...)
    if not ok or select("#", ...) == 0 then return nil end
    return ...
end

function BM_SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    return BM_UnpackSafeCall(pcall(fn, ...))
end

function BM_Trim(value)
    return (tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function BM_NormalizeItemText(name)
    local text = tostring(name or ""):lower()
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", " ")
    text = text:gsub("|A.-|a", " ")
    text = text:gsub("|H.-|h%[([^%]]+)%]|h", "%1")
    text = text:gsub("[%z\1-\31]", " ")
    text = text:gsub("%s+", " ")
    text = BM_Trim(text)
    return text ~= "" and text or nil
end

function BM_StripItemText(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", " ")
    text = text:gsub("|A.-|a", " ")
    text = text:gsub("|H.-|h%[([^%]]+)%]|h", "%1")
    text = text:gsub("[%z\1-\31]", " ")
    text = text:gsub("%s+", " ")
    text = BM_Trim(text)
    text = text:gsub("^[%-–—]%s*", "")
    return BM_Trim(text)
end

function BM_StripItemTextWithQuality(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", " ")
    text = text:gsub("|A.-|a", " ")
    text = text:gsub("|H.-|h%[([^%]]+)%]|h", "%1")
    text = text:gsub("[%z\1-\31]", " ")
    text = text:gsub("%s+", " ")
    text = BM_Trim(text)
    text = text:gsub("^[%-–—]%s*", "")
    text = text:gsub("%s*[◇◆♦◊⟡✦✧❖]+%s*$", "")
    return BM_Trim(text)
end
function BM_InCombat()
    return InCombatLockdown() == true
end

function BM_IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

function BM_SafeShown(frame)
    return frame ~= nil and type(frame.IsShown) == "function" and frame:IsShown() == true
end
function BM_IsEditModeOpen()
    local manager = _G.EditModeManagerFrame
    if not manager then return false end
    if type(manager.IsEditModeActive) == "function" then
        local ok, active = pcall(manager.IsEditModeActive, manager)
        if ok and active == true then return true end
    end
    if manager.editModeActive == true then return true end
    return type(manager.IsShown) == "function" and manager:IsShown() == true
end

function BM_PositiveInteger(value)
    value = tonumber(value)
    if value and value > 0 then return math.floor(value) end
    return nil
end

function BM_CleanName(name)
    name = BM_Trim(name)
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:gsub("^%s*Battle%.net:%s*", ""):gsub("^%s*BNet:%s*", "")
    name = name:gsub("%s+%-", "-"):gsub("%-%s+", "-")
    return BM_Trim(name)
end
function BM_Now()
    return time()
end

function BM_StripRealm(value)
    value = BM_Trim(value)
    return BM_Trim((value:gsub("%-.*$", "")))
end
