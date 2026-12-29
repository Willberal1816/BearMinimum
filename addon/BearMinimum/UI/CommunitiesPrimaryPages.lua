-- BearMinimum durable BenchList, Analytics, and Help page builders.
-- These pages expose construction/refresh APIs only. Navigation and page showing
-- are owned by CommunitiesNavigationController.lua.

local SHELL_NAME = "BearMinimumCommunitiesFrame"

local HELP_TEXT = table.concat({
    "|cffffd100BearMinimum|r brings its crafting, customer, chat, and inventory tools into one workflow. Some parts are visible in this window; others work quietly in the background so the visible tools have the information they need.",
    "",
    "|cffffd100Messages|r",
    "Your BearMinimum whisper workspace. It keeps customer conversations together, preserves customer communication history, supports normal item links, and gives you the compact or full-size messaging view with Friends and BriskReply access when space allows.",
    "",
    "|cffffd100OrderScout|r",
    "Crafting-request automation. Prospecting scans the channels you selected plus whispers for your OrderScout Scan Keywords/Phrases, then can create leads, alert you, and respond according to your BriskReply setup. Incoming Only disables channel scanning but continues whisper automation. Not Crafting disables OrderScout channel and whisper automation completely.",
    "",
    "|cffffd100SpamGuard|r",
    "Filters the chat channels you choose using your blocked keyword/phrase rules. It is separate from OrderScout lead matching, so you can keep noisy or unwanted channel text out of the way without changing your crafting-request keywords.",
    "",
    "|cffffd100BriskReply|r",
    "Stores reusable replies and powers Smart Craft Reply Assist. Saved replies are available for quick manual use, while the assigned Smart Craft templates let OrderScout use the right response for outcomes such as crafter found, no crafter found, send to an alt, follow-up, thank-you, and close-out flows.",
    "",
    "|cffffd100BenchList|r",
    "Manages customer and social boundaries. Search the list, then right-click an entry to work with its section, duration, reason, ignore behavior, or removal options. The search and column headings stay fixed while only the BenchList data scrolls.",
    "",
    "|cffffd100Analytics|r",
    "Summarizes the crafting-request signal OrderScout has collected. It shows request volume, requested items and professions, request sources, and craftability outcomes so you can see what players are asking for and where your crafting coverage is strongest or missing.",
    "",
    "|cffffd100CraftCache - behind the scenes|r",
    "BearMinimum's inventory and crafting-support layer. It tracks the bag/bank and item information other features rely on, handles item protection and rule routing, supports merchant/vendor behavior, and provides the auction/reagent and pricing services used by BearMinimum crafting workflows.",
    "",
    "|cffffd100PatronPal - behind the scenes|r",
    "Supports crafting-order workflows. It handles recipe eligibility, supplied-reagent logic, tracked quantities, reagent/buy queues, cost/source information, and alternate-character mailbox routing used by order-related BearMinimum features.",
    "",
    "|cffffd100Status controls|r",
    "Blizzard Status affects only your normal Blizzard presence and has no effect on OrderScout. Crafting Status alone controls OrderScout automation, and the same Crafting Status selection is shared between Messages and OrderScout.",
    "",
    "|cffffd100Navigation|r",
    "Ctrl+C or a left-click on the BearMinimum minimap button opens compact Messages. A right-click opens the full Messages window. Moving between Guild and Whispers keeps the corresponding window size, and Whispers always returns to Messages before you choose another BearMinimum section.",
    "",
    "|cffffd100Community & support|r",
    "Willbearal's Workshop is the shared home for BearMinimum and the other Willbearal addons. Click the blue Discord link in the BearMinimum title bar to open a copy box with the permanent Workshop invite ready to copy."
}, "\n")

local views = {}
local benchRows = {}
local analyticsRows = {}
local benchHooksInstalled = false

local Trim = BM_Trim

local function GetShell()
    return _G[SHELL_NAME]
end

local function SetRowBackground(row, alpha)
    if not row.background then
        local texture = row:CreateTexture(nil, "BACKGROUND")
        texture:SetAllPoints()
        row.background = texture
    end
    if COS_SetNativeTableListTexture then COS_SetNativeTableListTexture(row.background, alpha or 0.72)
    else row.background:SetColorTexture(0.06, 0.055, 0.045, alpha or 0.72) end
end

local function ClearRows(rows)
    for _, row in ipairs(rows) do
        row:Hide()
        row:SetParent(nil)
    end
    wipe(rows)
end

local function AnchorFullPage(view)
    local shell = GetShell()
    if not (shell and view) then return end
    view:ClearAllPoints()
    view:SetPoint("TOPLEFT", shell, "TOPLEFT", -1, -23)
    view:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -26, 28)
    if view.SetFrameLevel then view:SetFrameLevel((shell:GetFrameLevel() or 1) + 20) end
end

local function CreatePage(key)
    local shell = GetShell()
    if not shell then return nil end
    if views[key] then AnchorFullPage(views[key]); return views[key] end
    local view = CreateFrame("Frame", nil, shell)
    view.BearMinimumCS121View = true
    view.BearMinimumCS121Built = true
    view.BearMinimumWhispersViewKey133 = key
    AnchorFullPage(view)
    view:Hide()
    views[key] = view
    shell.BearMinimumPrimaryPages173 = shell.BearMinimumPrimaryPages173 or {}
    shell.BearMinimumPrimaryPages173[key] = view
    return view
end

local function CreateTableCell(row, text, width, previous, fillRight, fontObject)
    local cell = row:CreateFontString(nil, "ARTWORK", fontObject or "GameFontHighlightSmall")
    if previous then cell:SetPoint("LEFT", previous, "RIGHT", 0, 0)
    else cell:SetPoint("LEFT", row, "LEFT", 8, 0) end
    if fillRight then cell:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    else cell:SetWidth(width or 100) end
    cell:SetJustifyH("LEFT")
    cell:SetWordWrap(false)
    cell:SetText(text or "")
    return cell
end

local function EnsureBenchListView()
    local view = CreatePage("benchlist")
    if not view or view.BearMinimumPrimaryBenchBuilt173 then return view end
    view.BearMinimumPrimaryBenchBuilt173 = true

    local title = view:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", view, "TOPLEFT", 72, -14)
    title:SetText("BenchList")

    local description = view:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    description:SetPoint("TOPLEFT", view, "TOPLEFT", 14, -58)
    description:SetPoint("RIGHT", view, "RIGHT", -14, 0)
    description:SetJustifyH("LEFT")
    description:SetText("Manage social boundaries here. Right-click an entry for section, duration, reason, ignore, and removal actions.")

    local search = CreateFrame("EditBox", nil, view, "InputBoxTemplate")
    search:SetSize(250, 24)
    search:SetPoint("TOPLEFT", view, "TOPLEFT", 18, -82)
    search:SetAutoFocus(false)
    if search.SetTextInsets then search:SetTextInsets(8, 8, 0, 0) end
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local placeholder = search:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    placeholder:SetPoint("LEFT", search, "LEFT", 8, 0)
    placeholder:SetText("Search BenchList")

    local refresh = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    refresh:SetSize(82, 22)
    refresh:SetPoint("LEFT", search, "RIGHT", 10, 0)
    refresh:SetText("Refresh")

    local header = CreateFrame("Frame", nil, view)
    header:SetPoint("TOPLEFT", view, "TOPLEFT", 8, -114)
    header:SetPoint("RIGHT", view, "RIGHT", -8, 0)
    header:SetHeight(24)
    SetRowBackground(header, 0.52)
    local hName = CreateTableCell(header, "Name", 160)
    local hStatus = CreateTableCell(header, "Status", 130, hName)
    local hAdded = CreateTableCell(header, "Added", 92, hStatus)
    local hDuration = CreateTableCell(header, "Duration", 92, hAdded)
    local hExpires = CreateTableCell(header, "Expires", 92, hDuration)
    CreateTableCell(header, "Reason", nil, hExpires, true)

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -4, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local nextValue = self:GetVerticalScroll() - (delta * 38)
        local maxValue = self:GetVerticalScrollRange() or 0
        if nextValue < 0 then nextValue = 0 end
        if nextValue > maxValue then nextValue = maxValue end
        self:SetVerticalScroll(nextValue)
    end)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(740, 300)
    scroll:SetScrollChild(content)
    view.Content = content
    view.Scroll = scroll
    view.Search = search

    local function UpdateWidth()
        content:SetWidth(math.max(680, (view:GetWidth() or 760) - 30))
    end
    view:SetScript("OnSizeChanged", UpdateWidth)

    view.Refresh = function()
        ClearRows(benchRows)
        UpdateWidth()
        local query = Trim(search:GetText() or ""):lower()
        placeholder:SetShown(query == "")
        local records = COS_GetBenchListRecords and COS_GetBenchListRecords() or {}
        local filtered = {}
        for _, record in ipairs(records) do
            local haystack = table.concat({
                tostring(record.name or ""), tostring(record.statusText or ""), tostring(record.reason or ""),
                tostring(record.benchSectionLabel or ""), tostring(record.addedText or ""),
                tostring(record.durationText or ""), tostring(record.expiresText or ""),
            }, " "):lower()
            if query == "" or haystack:find(query, 1, true) then filtered[#filtered + 1] = record end
        end

        local sectionCounts = {}
        for _, record in ipairs(filtered) do
            local label = tostring(record.benchSectionLabel or "BenchList")
            sectionCounts[label] = (sectionCounts[label] or 0) + 1
        end

        local y = -1
        local priorSection
        if #filtered == 0 then
            local row = CreateFrame("Frame", nil, content)
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            row:SetPoint("RIGHT", content, "RIGHT", 0, 0)
            row:SetHeight(44)
            SetRowBackground(row, 0.60)
            local text = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            text:SetPoint("LEFT", row, "LEFT", 10, 0)
            text:SetText(#records == 0 and "No BenchList entries yet." or "No BenchList entries match that search.")
            benchRows[#benchRows + 1] = row
            y = y - 46
        else
            for _, record in ipairs(filtered) do
                local sectionLabel = tostring(record.benchSectionLabel or "BenchList")
                if sectionLabel ~= priorSection then
                    local section = CreateFrame("Frame", nil, content)
                    section:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                    section:SetPoint("RIGHT", content, "RIGHT", 0, 0)
                    section:SetHeight(26)
                    SetRowBackground(section, 0.62)
                    local label = section:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
                    label:SetPoint("LEFT", section, "LEFT", 10, 0)
                    label:SetText(sectionLabel .. " (" .. tostring(sectionCounts[sectionLabel] or 0) .. ")")
                    benchRows[#benchRows + 1] = section
                    y = y - 27
                    priorSection = sectionLabel
                end

                local row = CreateFrame("Button", nil, content)
                row:RegisterForClicks("RightButtonUp")
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                row:SetPoint("RIGHT", content, "RIGHT", 0, 0)
                row:SetHeight(32)
                SetRowBackground(row, 0.72)
                row:SetScript("OnEnter", function(self)
                    if COS_SetSocialRowVisual then COS_SetSocialRowVisual(self, "hover") end
                end)
                row:SetScript("OnLeave", function(self)
                    if COS_SetSocialRowVisual then COS_SetSocialRowVisual(self, nil) end
                    if GameTooltip then GameTooltip:Hide() end
                end)
                row:SetScript("OnClick", function(self, button)
                    if button == "RightButton" and COS_OpenPlayerContextMenu then
                        COS_OpenPlayerContextMenu(self, { name = record.name or "", record = record, source = "benchList" })
                    end
                end)

                local name = CreateTableCell(row, "|cffffd100" .. Trim(record.name) .. "|r", 160, nil, false, "GameFontNormalSmall")
                local status = CreateTableCell(row, tostring(record.benchSectionLabel or record.statusText or "BenchList"), 130, name)
                local added = CreateTableCell(row, tostring(record.addedText or ""), 92, status)
                local duration = CreateTableCell(row, tostring(record.durationText or "Indefinite"), 92, added)
                local expires = CreateTableCell(row, tostring(record.expiresText or "Never"), 92, duration)
                local reason = CreateTableCell(row, tostring(record.reason or ""), nil, expires, true)
                reason:SetTextColor(0.72, 0.72, 0.72, 1)
                benchRows[#benchRows + 1] = row
                y = y - 33
            end
        end
        content:SetHeight(math.max(300, (-y) + 8))
    end

    search:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(Trim(self:GetText() or "") == "")
        view.Refresh()
    end)
    refresh:SetScript("OnClick", view.Refresh)
    view.Refresh()
    return view
end

local function EnsureAnalyticsView()
    local view = CreatePage("analytics")
    if not view or view.BearMinimumPrimaryAnalyticsBuilt173 then return view end
    view.BearMinimumPrimaryAnalyticsBuilt173 = true

    local refresh = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    refresh:SetSize(86, 22)
    refresh:SetPoint("TOPRIGHT", view, "TOPRIGHT", -14, -54)
    refresh:SetText("Refresh")

    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", 8, -82)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -4, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local nextValue = self:GetVerticalScroll() - (delta * 42)
        local maxValue = self:GetVerticalScrollRange() or 0
        if nextValue < 0 then nextValue = 0 end
        if nextValue > maxValue then nextValue = maxValue end
        self:SetVerticalScroll(nextValue)
    end)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(790, 220)
    scroll:SetScrollChild(content)
    view.Content = content
    view.Scroll = scroll

    local function CreateAnalyticsCardRow(parent, previousRow, height)
        local row = CreateFrame("Frame", nil, parent)
        row:SetHeight(height or 30)
        row:SetPoint("LEFT", parent, "LEFT", 0, 0)
        row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
        if previousRow then row:SetPoint("TOP", previousRow, "BOTTOM", 0, -2)
        else row:SetPoint("TOP", parent, "TOP", 0, 0) end
        SetRowBackground(row, 0.72)
        return row
    end

    local function UpdateWidth()
        local usableWidth = scroll.GetWidth and tonumber(scroll:GetWidth()) or 0
        if usableWidth <= 1 then usableWidth = (view:GetWidth() or 820) - 58 end
        content:SetWidth(math.max(630, usableWidth - 2))
    end
    view:SetScript("OnSizeChanged", UpdateWidth)

    view.Refresh = function()
        ClearRows(analyticsRows)
        UpdateWidth()
        local crafts = type(GetCompletedCraftListSafe) == "function" and GetCompletedCraftListSafe() or {}
        local summaryData
        if type(COS_BuildCraftingSummary) == "function" then summaryData = COS_BuildCraftingSummary(crafts)
        else
            summaryData = {
                crafterRows = {}, professionRows = {}, professionItemMap = {}, itemRows = {},
                totalCrafts = 0, totalOrders = 0, totalCommission = 0, hasCommission = false,
            }
        end

        if type(COS_AddCraftingSummaryRows) ~= "function" or type(COS_AddCraftingAnalyticsRows) ~= "function" then
            local row = CreateAnalyticsCardRow(content, nil, 34)
            local text = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            text:SetPoint("LEFT", row, "LEFT", 10, 0)
            text:SetText("Analytics tables are unavailable.")
            analyticsRows[#analyticsRows + 1] = row
            content:SetHeight(38)
            return
        end

        local previousRow = COS_AddCraftingSummaryRows(content, analyticsRows, CreateAnalyticsCardRow, summaryData)
        COS_AddCraftingAnalyticsRows(content, analyticsRows, CreateAnalyticsCardRow, previousRow, summaryData)
        local totalHeight = 12
        for _, row in ipairs(analyticsRows) do
            if row and row.GetHeight then totalHeight = totalHeight + (row:GetHeight() or 0) + 1 end
        end
        content:SetHeight(math.max(420, totalHeight + 28))
    end

    refresh:SetScript("OnClick", view.Refresh)
    view.Refresh()
    return view
end

local settingsRows = {}
local settingsScrollContent
local settingsEmptyText
local settingsView

local function RefreshSettingsTab()
    if not settingsScrollContent or type(_G.BearMinimum_PopulateConfigurableOptions) ~= "function" then return end
    _G.BearMinimum_PopulateConfigurableOptions(settingsScrollContent, settingsRows, settingsEmptyText)
    local h = settingsScrollContent:GetHeight() or 300
    if settingsView then
        settingsView.BearMinimumSettingsHeight = h
        if settingsView.BearMinimumReferenceContent138 and settingsView.BearMinimumReferenceScroll138 then
            local vp = settingsView.BearMinimumReferenceScroll138:GetHeight() or 0
            settingsView.BearMinimumReferenceContent138:SetHeight(math.max(300, vp, h + 24))
        end
    end
end
_G.BearMinimum_RefreshSettingsTab = RefreshSettingsTab

local function EnsureHelpView()
    local view = CreatePage("help")
    if not view or view.BearMinimumPrimaryHelpBuilt173 then return view end
    view.BearMinimumPrimaryHelpBuilt173 = true
    settingsView = view

    local guideBtn = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    guideBtn:SetSize(148, 22)
    guideBtn:SetPoint("TOPLEFT", view, "TOPLEFT", 142, 42)
    guideBtn:SetFrameLevel((view:GetFrameLevel() or 1) + 5)
    guideBtn:SetText("View All Features")
    guideBtn:SetScript("OnClick", function()
        if type(_G.BearMinimum_OpenBearMinimumOptionsPanel) == "function" then
            _G.BearMinimum_OpenBearMinimumOptionsPanel()
        end
    end)

    -- Plain container (no second ScrollFrame); reparented into
    -- EnsureHelpScroll's modern MinimalScrollBar content frame.
    local parentTarget = view.BearMinimumReferenceContent138 or view
    settingsScrollContent = CreateFrame("Frame", nil, parentTarget)
    settingsScrollContent:SetPoint("TOPLEFT", parentTarget, "TOPLEFT", 12, -8)
    settingsScrollContent:SetPoint("RIGHT", parentTarget, "RIGHT", -12, 0)
    settingsScrollContent:SetHeight(300)
    view.BearMinimumSettingsContainer = settingsScrollContent

    settingsEmptyText = settingsScrollContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    settingsEmptyText:SetPoint("TOPLEFT", settingsScrollContent, "TOPLEFT", 12, -10)
    settingsEmptyText:SetText("No configurable settings available.")

    view:HookScript("OnShow", function()
        RefreshSettingsTab()
    end)
    RefreshSettingsTab()
    return view
end

function BearMinimum_OpenSettingsTab()
    if type(_G.BearMinimum_OrderScout_OpenLeadsWindow) == "function" then
        _G.BearMinimum_OrderScout_OpenLeadsWindow()
    end
    local function FindShell()
        local s = _G.BearMinimumCommunitiesWindowShell or _G.BearMinimumCommunitiesFrame
        if s and s.BearMinimumWhispersModuleTabs then return s end
        if _G.CommunitiesFrame and _G.CommunitiesFrame.BearMinimumWhispersModuleTabs then return _G.CommunitiesFrame end
        for _, v in pairs(_G) do
            if type(v) == "table" and v.BearMinimumWhispersModuleTabs and v.BearMinimumWhispersModuleTabs.help then
                return v
            end
        end
        return nil
    end
    local function SwitchToSettings(attemptsLeft)
        local shell = FindShell()
        if shell and shell.IsShown and shell:IsShown() then
            local tab = shell.BearMinimumWhispersModuleTabs and shell.BearMinimumWhispersModuleTabs.help
            if tab and tab.Click then
                tab:Click()
                return
            end
        end
        if attemptsLeft and attemptsLeft > 0 and C_Timer and C_Timer.After then
            C_Timer.After(0.05, function() SwitchToSettings(attemptsLeft - 1) end)
        end
    end
    SwitchToSettings(10)
end

local function RefreshBenchIfVisible()
    local view = views.benchlist
    if view and view.IsShown and view:IsShown() and type(view.Refresh) == "function" then view.Refresh() end
end

local function InstallBenchMutationHooks()
    if benchHooksInstalled or type(hooksecurefunc) ~= "function" then return end
    benchHooksInstalled = true
    for _, name in ipairs({
        "COS_BenchListClear", "COS_BenchListSetSilence", "COS_BenchListSetSilenceChannels",
        "COS_BenchListSetDoNotGroup", "COS_BenchListFullIgnore", "COS_BenchListSetDuration",
        "COS_BenchListSetReason",
    }) do
        if type(_G[name]) == "function" then hooksecurefunc(name, RefreshBenchIfVisible) end
    end
end

function BearMinimum_EnsurePrimaryWhispersPage(key)
    if key == "benchlist" then InstallBenchMutationHooks(); return EnsureBenchListView() end
    if key == "analytics" then return EnsureAnalyticsView() end
    if key == "help" then return EnsureHelpView() end
    return nil
end

function BearMinimum_GetPrimaryWhispersPage(key)
    return views[key] or (GetShell() and GetShell().BearMinimumPrimaryPages173 and GetShell().BearMinimumPrimaryPages173[key]) or nil
end

InstallBenchMutationHooks()
_G.BearMinimumPrimaryPagesActive = true
