-- CS-109: keep BriskReply's Smart Craft Reply Assist layout readable at the live BearMinimum window size.
-- This file changes presentation only; saved replies, smart-role assignment, and send behavior remain owned elsewhere.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local BASE_SMART_ROW_HEIGHT = 214

local function FormatLeadAssignments(view)
    local status = view and view.smartCraftReturnStatus
    if not status or not status.GetText or not status.SetText then
        return
    end

    local text = status:GetText() or ""
    if text == "" then
        return
    end

    -- Keep each lead-assignment column legible instead of allowing one very long line to wrap unpredictably.
    text = text:gsub("  |cff808080•|r  |cffffd7a0Swap to Alt:|r", "\n|cffffd7a0Swap to Alt:|r")
    text = text:gsub("  |cff808080•|r  |cffffd7a0Close%-Out:|r", "\n|cffffd7a0Close-Out:|r")
    status:SetText(text)
end

local function EnsureDivider(view, key, row, orientation)
    if view[key] then
        return view[key]
    end

    local divider = row:CreateTexture(nil, "ARTWORK")
    divider:SetTexture("Interface\\Buttons\\WHITE8X8")
    divider:SetColorTexture(0.36, 0.31, 0.22, 0.72)
    if orientation == "vertical" then
        divider:SetWidth(1)
    else
        divider:SetHeight(1)
    end
    view[key] = divider
    return divider
end

local function ApplySharedReferenceWidth(view)
    if not (view and view.content) then
        return
    end

    local shell = _G[SHELL_NAME]
    if not (shell and view.GetParent and view:GetParent() == shell) then
        return
    end

    local content = view.content

    if view.bodyRow and view.headingRow then
        view.bodyRow:ClearAllPoints()
        view.bodyRow:SetPoint("TOPLEFT", view.headingRow, "BOTTOMLEFT", 0, -8)
        view.bodyRow:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end

    if view.smartCraftRow and view.bodyRow then
        view.smartCraftRow:ClearAllPoints()
        view.smartCraftRow:SetPoint("TOPLEFT", view.bodyRow, "BOTTOMLEFT", 0, -14)
        view.smartCraftRow:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end

    if view.replyList and view.smartCraftRow then
        view.replyList:ClearAllPoints()
        view.replyList:SetPoint("TOPLEFT", view.smartCraftRow, "BOTTOMLEFT", 0, -8)
        view.replyList:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    end
end

local function ApplySmartCraftLayout(view)
    if not view or not view.smartCraftRow then
        return 0
    end

    local row = view.smartCraftRow
    local desc = view.smartCraftDesc
    local outcomes = view.smartCraftFallbacks
    local automations = view.smartCraftAutomationDesc
    local craftAssignments = view.smartCraftFreshStatus
    local leadAssignments = view.smartCraftReturnStatus

    if not desc or not outcomes or not automations or not craftAssignments or not leadAssignments then
        return 0
    end

    FormatLeadAssignments(view)

    desc:ClearAllPoints()
    desc:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -34)
    desc:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -34)
    desc:SetJustifyH("LEFT")

    local descHeight = math.max(24, math.ceil(desc:GetStringHeight() or 0))
    local columnsTop = 34 + descHeight + 10

    outcomes:ClearAllPoints()
    outcomes:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -columnsTop)
    outcomes:SetPoint("RIGHT", row, "CENTER", -14, 0)
    outcomes:SetJustifyH("LEFT")
    outcomes:SetWordWrap(true)

    automations:ClearAllPoints()
    automations:SetPoint("TOPLEFT", row, "TOP", 14, -columnsTop)
    automations:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    automations:SetJustifyH("LEFT")
    automations:SetWordWrap(true)

    local columnsHeight = math.max(
        math.ceil(outcomes:GetStringHeight() or 0),
        math.ceil(automations:GetStringHeight() or 0),
        66
    )
    local sectionDividerY = columnsTop + columnsHeight + 12
    local assignmentsTop = sectionDividerY + 12

    local horizontalDivider = EnsureDivider(view, "CS109AssignmentDivider", row, "horizontal")
    horizontalDivider:ClearAllPoints()
    horizontalDivider:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -sectionDividerY)
    horizontalDivider:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -sectionDividerY)
    horizontalDivider:Show()

    craftAssignments:ClearAllPoints()
    craftAssignments:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -assignmentsTop)
    craftAssignments:SetPoint("RIGHT", row, "CENTER", -14, 0)
    craftAssignments:SetJustifyH("LEFT")
    craftAssignments:SetWordWrap(true)

    leadAssignments:ClearAllPoints()
    leadAssignments:SetPoint("TOPLEFT", row, "TOP", 14, -assignmentsTop)
    leadAssignments:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    leadAssignments:SetJustifyH("LEFT")
    leadAssignments:SetWordWrap(true)

    local assignmentHeight = math.max(
        math.ceil(craftAssignments:GetStringHeight() or 0),
        math.ceil(leadAssignments:GetStringHeight() or 0),
        54
    )
    local rowHeight = math.max(BASE_SMART_ROW_HEIGHT, assignmentsTop + assignmentHeight + 14)
    row:SetHeight(rowHeight)

    local verticalDivider = EnsureDivider(view, "CS109ColumnDivider", row, "vertical")
    verticalDivider:ClearAllPoints()
    verticalDivider:SetPoint("TOP", row, "TOP", 0, -columnsTop)
    verticalDivider:SetPoint("BOTTOM", row, "BOTTOM", 0, 12)
    verticalDivider:Show()

    return math.max(0, rowHeight - BASE_SMART_ROW_HEIGHT)
end

local function EnsureBriskReplyLayout()
    local shell = _G[SHELL_NAME]
    if not shell then return end

    local view = shell.BearMinimumBriskReplyView200
    if not view and type(BearMinimum_EnsureDirectBriskReplyView200) == "function" then
        view = BearMinimum_EnsureDirectBriskReplyView200()
    end
    if not view or not view.smartCraftRow then
        return
    end

    if not view.CS109RefreshWrapped and type(view.Refresh) == "function" then
        local originalRefresh = view.Refresh
        view.Refresh = function(...)
            originalRefresh(...)
            ApplySharedReferenceWidth(view)
            local extraHeight = ApplySmartCraftLayout(view)
            if view.content and extraHeight > 0 then
                local contentHeight = view.content:GetHeight() or 0
                view.content:SetHeight(contentHeight + extraHeight)
            end
        end
        view.CS109RefreshWrapped = true
        view.Refresh()
        return
    end

    ApplySharedReferenceWidth(view)
    ApplySmartCraftLayout(view)
end

function BearMinimum_ApplyBriskReplyLayout200()
    return EnsureBriskReplyLayout()
end

-- CS-174: the current navigation owner opens BriskReply through the direct page
-- builder, bypassing the retired LeadsWindow opener that this layout used to hook.
-- Install the hook after addon file loading so it binds to the durable builder.
local directBuilderHooked = false
local function InstallDirectBuilderHook()
    if directBuilderHooked then return true end
    if type(_G.BearMinimum_EnsureDirectBriskReplyView200) ~= "function" then return false end

    hooksecurefunc("BearMinimum_EnsureDirectBriskReplyView200", function()
        EnsureBriskReplyLayout()
    end)
    directBuilderHooked = true

    local shell = _G[SHELL_NAME]
    if shell and shell.BearMinimumBriskReplyView200 then
        EnsureBriskReplyLayout()
    end
    return true
end

C_Timer.After(0, InstallDirectBuilderHook)
