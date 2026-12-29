BearMinimum = BearMinimum or {}

local LFG = {}
local FEATURE_KEY = "lfg"

local frame
local hooked
local updateTicker
local LFG_REFRESH_FALLBACK_SECONDS = 5
local lastFormingScan = 0
local formingTextFrames = {}

local FORMING_TEXT = "Your Group is currently forming"
local formingScanActive = false
local hookedSearchEntries = setmetatable({}, { __mode = "k" })

-- FontString:GetText may return a protected string. Never branch
-- on or inspect the value until the secret/accessibility boundary passes.
local function IsFormingText(text)
    if type(issecretvalue) == "function" and issecretvalue(text) then return false end
    if type(canaccessvalue) == "function" and not canaccessvalue(text) then return false end
    if type(text) ~= "string" then return false end
    return text:find(FORMING_TEXT, 1, true) ~= nil
end

local function IsVisibleLFGRoot(root)
    return root and root.IsVisible and root:IsVisible()
end

local DESCRIPTION = "Streamlines Mythic+ group finder by showing party keystone details, hiding the group-forming banner, using your Dungeon Finder roles, enabling click-to-apply quick signup, supporting Shift+Left Click note entry, and sorting Mythic+ applicants by highest score."

local function IsOn()
    return BM_IsFeatureEnabled and BM_IsFeatureEnabled(FEATURE_KEY) == true
end

local function GetRoleSelections()
    local tank, healer, damage = false, false, false

    if C_LFGList and C_LFGList.GetRoles then
        local ok, lfgTank, lfgHealer, lfgDamage = pcall(C_LFGList.GetRoles)
        if ok then
            tank = lfgTank == true
            healer = lfgHealer == true
            damage = lfgDamage == true
        end
    end

    if not tank and not healer and not damage and GetLFGRoles then
        local _, lfgTank, lfgHealer, lfgDamage = GetLFGRoles()
        tank = lfgTank == true
        healer = lfgHealer == true
        damage = lfgDamage == true
    end

    if not tank and not healer and not damage then
        local role = GetSpecializationRole and GetSpecialization() and GetSpecializationRole(GetSpecialization())
        tank = role == "TANK"
        healer = role == "HEALER"
        damage = role == "DAMAGER"
    end

    return tank, healer, damage
end

-- exactly one direct application attempt from the native row's
-- actual LeftButton PreClick, before native selection refresh consumes the
-- hardware event. Never submit from a dialog, event, timer, or post-click.
local function ApplyToResultID(resultID)
    if not IsOn() or not C_LFGList or not C_LFGList.ApplyToGroup then return false end
    local tank, healer, damage = GetRoleSelections()
    if not tank and not healer and not damage then return false end
    -- No SetRoles, synthetic click, delayed retry, or forced dialog dismissal.
    return pcall(C_LFGList.ApplyToGroup, resultID, tank, healer, damage)
end

local function HandleRoleCheck()
    if not IsOn() then return end
    local tank, healer, damage = GetRoleSelections()

    if C_LFGList and C_LFGList.SetRoles then
        pcall(C_LFGList.SetRoles, tank, healer, damage)
    end

    if LFDRoleCheckPopup then
        if LFDRoleCheckPopupRoleButtonTank and LFDRoleCheckPopupRoleButtonTank.SetChecked then LFDRoleCheckPopupRoleButtonTank:SetChecked(tank) end
        if LFDRoleCheckPopupRoleButtonHealer and LFDRoleCheckPopupRoleButtonHealer.SetChecked then LFDRoleCheckPopupRoleButtonHealer:SetChecked(healer) end
        if LFDRoleCheckPopupRoleButtonDPS and LFDRoleCheckPopupRoleButtonDPS.SetChecked then LFDRoleCheckPopupRoleButtonDPS:SetChecked(damage) end
        local button = LFDRoleCheckPopupAcceptButton or LFDRoleCheckPopup.acceptButton
        if button and button:IsEnabled() and button.Click then C_Timer.After(0.05, function() if IsOn() and button:IsShown() and button:IsEnabled() then button:Click() end end) end
    end
end

local function ClearFormingText(fontString)
    if not fontString or not fontString.GetText or not fontString.SetText then return end
    local text = fontString:GetText()
    if IsFormingText(text) then
        fontString:SetText("")
    end
end

local function HideFormingText(root, forceScan)
    if not IsOn() then return end
    root = root or LFGListFrame
    if not IsVisibleLFGRoot(root) or formingScanActive then return end

    for i = #formingTextFrames, 1, -1 do
        local fontString = formingTextFrames[i]
        if fontString and fontString.GetText then
            ClearFormingText(fontString)
        else
            table.remove(formingTextFrames, i)
        end
    end

    local now = GetTime and GetTime() or 0
    if not forceScan and now > 0 and (now - lastFormingScan) < 5 then return end
    lastFormingScan = now
    formingScanActive = true

    local function scan(region)
        if not region then return end
        if region.GetText and region.SetText and region.GetObjectType and region:GetObjectType() == "FontString" then
            local text = region:GetText()
            if IsFormingText(text) then
                region:SetText("")
                table.insert(formingTextFrames, region)
            end
        end
        if region.GetRegions then
            local regions = { region:GetRegions() }
            for i = 1, #regions do scan(regions[i]) end
        end
        if region.GetChildren then
            local children = { region:GetChildren() }
            for i = 1, #children do scan(children[i]) end
        end
    end

    scan(root)
    formingScanActive = false
end

local function GetApplicantScore(applicantID)
    if not C_LFGList or not C_LFGList.GetApplicantInfo then return 0 end
    local info = C_LFGList.GetApplicantInfo(applicantID)
    if not info then return 0 end
    local members = info.numMembers or 1
    local best = 0
    for i = 1, members do
        local member = C_LFGList.GetApplicantMemberInfo and C_LFGList.GetApplicantMemberInfo(applicantID, i)
        if member then
            best = math.max(best, tonumber(member.overallDungeonScore or member.mythicPlusRating or member.dungeonScore or 0) or 0)
        end
    end
    return best
end

local function SortApplicants()
    if not IsOn() then return end
    local viewer = LFGListFrame and LFGListFrame.ApplicationViewer
    if not viewer then return end

    local list = viewer.applicants or viewer.Applicants or viewer.applicantIDs
    if type(list) == "table" then
        table.sort(list, function(a, b)
            local aID = type(a) == "table" and (a.applicantID or a.id) or a
            local bID = type(b) == "table" and (b.applicantID or b.id) or b
            return GetApplicantScore(aID) > GetApplicantScore(bID)
        end)
    end
end

local function GetClickedResult(entry, beforeSelection)
    local panel = LFGListFrame and LFGListFrame.SearchPanel
    if not entry or not panel then return nil end
    local resultID = entry.resultID
    if (issecretvalue and issecretvalue(resultID)) or (canaccessvalue and not canaccessvalue(resultID)) then return nil end
    if type(resultID) ~= "number" or resultID <= 0 then return nil end
    -- Quick signup runs before selection; note entry runs after native selection.
    local selected = panel.selectedResult
    if (issecretvalue and issecretvalue(selected)) or (canaccessvalue and not canaccessvalue(selected)) then return nil end
    if not beforeSelection and selected ~= resultID then return nil end
    -- Respect Blizzard's native availability/queue/application-limit gate.
    local signUp = panel.SignUpButton
    if not signUp or not signUp.IsEnabled then return nil end
    local ok, enabled = pcall(signUp.IsEnabled, signUp)
    if not ok or (issecretvalue and issecretvalue(enabled)) or (canaccessvalue and not canaccessvalue(enabled)) then return nil end
    if not enabled then
        -- Native UpdateButtonStatus exposes this reason only when selection
        -- is the sole missing prerequisite. Never enable a disabled button.
        if not beforeSelection or selected ~= nil then return nil end
        local tooltip = signUp.tooltip
        if (issecretvalue and issecretvalue(tooltip)) or (canaccessvalue and not canaccessvalue(tooltip)) then return nil end
        if type(tooltip) ~= "string" or tooltip ~= LFG_LIST_SELECT_A_SEARCH_RESULT then return nil end
    end
    if type(LFGListSearchPanelUtil_CanSelectResult) ~= "function" then return nil end
    local ok, canSelect = pcall(LFGListSearchPanelUtil_CanSelectResult, resultID)
    if not ok or (issecretvalue and issecretvalue(canSelect)) or (canaccessvalue and not canaccessvalue(canSelect)) or canSelect ~= true then return nil end
    return resultID, panel
end

local function OpenNativeNoteEditor(panel)
    -- Native dialog owns its roles, protected note, and confirmation button.
    if type(LFGListSearchPanel_SignUp) == "function" then
        LFGListSearchPanel_SignUp(panel)
    end
end

local function HandleSearchEntryPreClick(entry, mouseButton)
    if not IsOn() or mouseButton ~= "LeftButton" then return end
    if IsShiftKeyDown and IsShiftKeyDown() then return end
    local resultID = GetClickedResult(entry, true)
    if not resultID then return end
    ApplyToResultID(resultID)
end

local function HookSearchEntry(entry)
    if not entry or not entry.HookScript or hookedSearchEntries[entry] then return end
    entry:HookScript("PreClick", HandleSearchEntryPreClick)
    hookedSearchEntries[entry] = true
end

local function HandleSearchEntryClick(entry, mouseButton)
    if not IsOn() or mouseButton ~= "LeftButton" then return end
    if not (IsShiftKeyDown and IsShiftKeyDown()) then return end
    local resultID, panel = GetClickedResult(entry, false)
    if not resultID then return end
    OpenNativeNoteEditor(panel)
end

local function HookAll()
    if hooked then return end
    hooked = true

    if hooksecurefunc then
        -- Row updates attach one PreClick hook to each pooled entry.
        -- The post-click hook owns note entry only, never an application.
        if LFGListSearchEntry_Update then
            hooksecurefunc("LFGListSearchEntry_Update", HookSearchEntry)
        end
        if LFGListSearchEntry_OnClick then
            hooksecurefunc("LFGListSearchEntry_OnClick", HandleSearchEntryClick)
        end
        if LFGListApplicationViewer_UpdateApplicantList then
            hooksecurefunc("LFGListApplicationViewer_UpdateApplicantList", function() SortApplicants() end)
        end
        if LFGListApplicationViewer_UpdateResults then
            hooksecurefunc("LFGListApplicationViewer_UpdateResults", function() SortApplicants() end)
        end
    end

end

function LFG:Enable()
    HookAll()

    local function RefreshVisibleLFG()
        if not IsOn() then return end
        if IsVisibleLFGRoot(LFGListFrame) then
            HideFormingText()
        end
    end

    if not frame then
        frame = CreateFrame("Frame")
        frame:SetScript("OnEvent", function(_, event)
            if event == "LFG_ROLE_CHECK_SHOW" then
                HandleRoleCheck()
            else
                HideFormingText()
            end
        end)
    end

    frame:RegisterEvent("PLAYER_LOGIN")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("LFG_ROLE_CHECK_SHOW")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    frame:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED")
    frame:RegisterEvent("LFG_LIST_APPLICATION_STATUS_UPDATED")
    frame:RegisterEvent("LFG_LIST_APPLICANT_LIST_UPDATED")

    local function StartFallbackTicker()
        if updateTicker or not IsVisibleLFGRoot(LFGListFrame) then return end
        updateTicker = C_Timer.NewTicker(LFG_REFRESH_FALLBACK_SECONDS, function()
            if not IsOn() or not IsVisibleLFGRoot(LFGListFrame) then
                if updateTicker then updateTicker:Cancel(); updateTicker = nil end
                return
            end
            HideFormingText()
        end)
    end
    if LFGListFrame and not LFGListFrame._bmFallbackHooked then
        LFGListFrame._bmFallbackHooked = true
        LFGListFrame:HookScript("OnShow", StartFallbackTicker)
        LFGListFrame:HookScript("OnHide", function()
            if updateTicker then updateTicker:Cancel(); updateTicker = nil end
        end)
    end
    if updateTicker then updateTicker:Cancel(); updateTicker = nil end
    StartFallbackTicker()

    RefreshVisibleLFG()
end

function LFG:Disable()
    if frame then frame:UnregisterAllEvents() end
    if updateTicker then updateTicker:Cancel() end
    updateTicker = nil
end

if BM_RegisterFeature then
    BM_RegisterFeature(FEATURE_KEY, {
        name = "LFG",
        category = "Instances & LFG",
        description = DESCRIPTION,
        defaultEnabled = true,
        alwaysOn = true,
        alwaysOnGroup = "Always On",
        displayOrder = 20,
        enable = function() LFG:Enable() end,
        disable = function() LFG:Disable() end,
    })
end
