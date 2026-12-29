-- keep unchanged inventory churn from redrawing the side-resource HUD.
-- Resource membership remains owned by AssistedCombatHUDResourceVisibility and rendering
-- remains owned by AssistedCombatHUDNativeControl. This gate suppresses only structural
-- refresh requests whose complete renderable presentation state has not changed.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Gate = Runtime.AssistedCombatHUDStableRefresh or {}
Runtime.AssistedCombatHUDStableRefresh = Gate

local installed = false
local originalRefresh
local originalDiagnosticState
local lastStructuralSignature
local pendingStructuralSignature
local suppressedUnchangedRefreshes = 0

local LANES = { "offensive", "defensive", "utility" }
local DEFAULT_UTILITY_WRAP = 12

local SafeCall = BM_SafeCall

local function ItemCount(itemID)
    itemID = tonumber(itemID)
    if not itemID or not C_Item or type(C_Item.GetItemCount) ~= "function" then return 0 end
    return tonumber(SafeCall(C_Item.GetItemCount, itemID, false, false, false, false)) or 0
end

local function GetViewerDB()
    local root = BM_DB and SafeCall(BM_DB)
    if type(root) ~= "table" or type(root.assistedCombatViewer) ~= "table" then return nil end
    return root.assistedCombatViewer
end

local function BuildRenderableSignature()
    local manager = Runtime.AssistedCombatHUDResourceVisibility
    if type(manager) ~= "table" or type(manager.GetRenderableResources) ~= "function" then return nil end

    local lanes = SafeCall(manager.GetRenderableResources, manager)
    if type(lanes) ~= "table" then return nil end

    local db = GetViewerDB()
    local wrap = db and tonumber(db.utilityWrapCount) or DEFAULT_UTILITY_WRAP
    wrap = math.max(1, math.floor((wrap or DEFAULT_UTILITY_WRAP) + 0.5))

    local parts = {
        "off=" .. tostring(not db or db.showCooldowns ~= false),
        "def=" .. tostring(not db or db.showDefensives ~= false),
        "util=" .. tostring(not db or db.showUtility ~= false),
        "wrap=" .. tostring(wrap),
    }

    for _, lane in ipairs(LANES) do
        local resources = type(lanes[lane]) == "table" and lanes[lane] or {}
        parts[#parts + 1] = lane .. "#" .. tostring(#resources)
        for _, resource in ipairs(resources) do
            if type(resource) == "table" then
                local token = tostring(resource.key or "") .. ":" .. tostring(resource.kind or "")
                if resource.kind == "spell" then
                    token = token
                        .. ":base=" .. tostring(resource.baseSpellID or 0)
                        .. ":spell=" .. tostring(resource.spellID or 0)
                        .. ":icon=" .. tostring(resource.icon or 0)
                elseif resource.kind == "item" then
                    token = token
                        .. ":item=" .. tostring(resource.itemID or 0)
                        .. ":slot=" .. tostring(resource.equipSlot or 0)
                        .. ":count=" .. tostring(ItemCount(resource.itemID))
                        .. ":icon=" .. tostring(resource.icon or 0)
                end
                parts[#parts + 1] = token
            end
        end
    end

    return table.concat(parts, "|")
end

local function SyncSignatureSoon()
    local function sync()
        local signature = BuildRenderableSignature()
        if signature then lastStructuralSignature = signature end
        pendingStructuralSignature = nil
    end

    C_Timer.After(0, sync)
end

local function Install()
    if installed then return true end
    local native = Runtime.AssistedCombatHUDNativeControl
    if type(native) ~= "table" or type(native.Refresh) ~= "function" then return false end

    installed = true
    originalRefresh = native.Refresh
    originalDiagnosticState = native.GetDiagnosticState

    native.Refresh = function(self, structural)
        if structural == true then
            local signature = BuildRenderableSignature()
            if signature and (signature == lastStructuralSignature or signature == pendingStructuralSignature) then
                suppressedUnchangedRefreshes = suppressedUnchangedRefreshes + 1
                return
            end
            pendingStructuralSignature = signature
        end

        originalRefresh(self, structural)
        SyncSignatureSoon()
    end

    native.GetDiagnosticState = function(self)
        local state = type(originalDiagnosticState) == "function" and SafeCall(originalDiagnosticState, self) or nil
        if type(state) ~= "table" then state = {} end
        state.stableStructuralRefreshGate = true
        state.suppressedUnchangedStructuralRefreshes = suppressedUnchangedRefreshes
        return state
    end

    return true
end

if not Install() and C_Timer and type(C_Timer.After) == "function" then
    C_Timer.After(0, Install)
end
