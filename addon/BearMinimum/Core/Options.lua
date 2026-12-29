local panel = CreateFrame("Frame")
panel:Hide()
panel.name = "BearMinimum"

local built = false
local guideRows = {}
local scrollContent

local CATEGORY_ORDER = {
    General = 1,
    Combat = 2,
    ["Unit Frames"] = 3,
    Nameplates = 4,
}

local function GetFeatureCategory(feature)
    return (feature and feature.category) or "General"
end

local function GetCategoryOrder(category)
    return CATEGORY_ORDER[category or "General"] or 99
end

local function GetCategoryLabel(category)
    if category == "General" then return "General & QoL" end
    return category or "General & QoL"
end

local function CreateCheck(parent, label)
    local check = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    check.Text:SetText(label or "")
    return check
end

local function ClearRowList(list)
    for _, row in ipairs(list) do
        row:Hide()
        row:ClearAllPoints()
        row:SetParent(nil)
    end
    wipe(list)
end

local function CloseBlizzardSettings()
    local sp = _G.SettingsPanel
    if sp and sp.IsShown and sp:IsShown() then
        if InCombatLockdown and InCombatLockdown() then return end
        if type(_G.HideUIPanel) == "function" then
            pcall(_G.HideUIPanel, sp)
        end
        if sp.IsShown and sp:IsShown() and sp.Hide then
            pcall(sp.Hide, sp)
        end
    elseif _G.InterfaceOptionsFrame and _G.InterfaceOptionsFrame.IsShown and _G.InterfaceOptionsFrame:IsShown() then
        if _G.InterfaceOptionsFrame.Hide then pcall(_G.InterfaceOptionsFrame.Hide, _G.InterfaceOptionsFrame) end
    end
end

local function OpenBearMinimumSettingsFromGuide()
    CloseBlizzardSettings()
    if type(_G.BearMinimum_OpenSettingsTab) == "function" then
        _G.BearMinimum_OpenSettingsTab()
    elseif type(_G.BearMinimum_OrderScout_OpenLeadsWindow) == "function" then
        _G.BearMinimum_OrderScout_OpenLeadsWindow()
    end
end

-- Reusable builder used by the BearMinimum window's Settings tab.
function BearMinimum_PopulateConfigurableOptions(targetContent, rowsList, emptyFontString)
    if not targetContent or not rowsList then return end
    ClearRowList(rowsList)

    local features = BM_GetSortedFeatures and BM_GetSortedFeatures() or {}
    local baselineInfo = BM_GetSortedBaselineInfo and BM_GetSortedBaselineInfo() or {}
    local displayItems = {}

    for _, feature in ipairs(features) do
        if feature.hideFromOptions ~= true and feature.alwaysOn ~= true then
            displayItems[#displayItems + 1] = { kind = "feature", category = GetFeatureCategory(feature), data = feature }
        end
    end
    for _, info in ipairs(baselineInfo) do
        if type(info.buildOptions) == "function" or type(info.openOptions) == "function" then
            displayItems[#displayItems + 1] = { kind = "baseline", category = GetFeatureCategory(info), data = info }
        end
    end

    table.sort(displayItems, function(a, b)
        if a.category ~= b.category then
            local ao, bo = GetCategoryOrder(a.category), GetCategoryOrder(b.category)
            if ao ~= bo then return ao < bo end
            return tostring(a.category):lower() < tostring(b.category):lower()
        end
        local ao = tonumber(a.data and a.data.displayOrder) or 1000
        local bo = tonumber(b.data and b.data.displayOrder) or 1000
        if ao ~= bo then return ao < bo end
        local an = a.data and (a.data.name or a.data.key) or ""
        local bn = b.data and (b.data.name or b.data.key) or ""
        return tostring(an):lower() < tostring(bn):lower()
    end)

    local anchor
    local lastCategory

    local function CreateCategoryHeader(category)
        local row = CreateFrame("Frame", nil, targetContent)
        row:SetHeight(24)
        if anchor then
            row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -14)
        else
            row:SetPoint("TOPLEFT", targetContent, "TOPLEFT", 0, -2)
        end
        row:SetPoint("RIGHT", targetContent, "RIGHT", -12, 0)

        local title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        title:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -1)
        title:SetText(GetCategoryLabel(category))
        title:SetTextColor(1.0, 0.82, 0.0)
        title:SetJustifyH("LEFT")

        local divider = row:CreateTexture(nil, "ARTWORK")
        divider:SetHeight(1)
        divider:SetTexture("Interface\\Buttons\\WHITE8X8")
        divider:SetColorTexture(0.78, 0.58, 0.18, 0.55)
        divider:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        divider:SetPoint("RIGHT", row, "RIGHT", 0, 0)

        table.insert(rowsList, row)
        anchor = row
    end

    for _, item in ipairs(displayItems) do
        local category = item.category or "General"
        if category ~= lastCategory then
            CreateCategoryHeader(category)
            lastCategory = category
        end

        local row = CreateFrame("Frame", nil, targetContent)
        row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
        row:SetPoint("RIGHT", targetContent, "RIGHT", -12, 0)

        if item.kind == "baseline" then
            local info = item.data
            local title = (info.name and info.name ~= "") and row:CreateFontString(nil, "ARTWORK", "GameFontNormal") or nil
            local yTop = 0
            if title then
                title:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -2)
                title:SetText(info.name)
                title:SetTextColor(1.0, 0.82, 0.0)
                yTop = 18
            end
            if type(info.buildOptions) == "function" then
                local optH = tonumber(info.buildOptions(row, yTop, math.max(460, (targetContent:GetWidth() or 520) - 20))) or 0
                row:SetHeight(math.max(24, yTop + optH + 6))
            elseif type(info.openOptions) == "function" then
                local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                btn:SetSize(150, 24)
                btn:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -(yTop + 2))
                btn:SetText(info.buttonText or "Options")
                btn:SetScript("OnClick", info.openOptions)
                row:SetHeight(yTop + 30)
            end
        else
            local feature = item.data
            if feature.optionsOnly == true then
                local extraHeight = 0
                if type(feature.buildOptions) == "function" then
                    extraHeight = tonumber(feature.buildOptions(row, nil, CreateCheck)) or 0
                end
                row:SetHeight(math.max(30, extraHeight + 4))
            else
                local check = CreateCheck(row, feature.name or feature.key or "Feature")
                check:SetPoint("TOPLEFT", row, "TOPLEFT", 4, 0)
                check:SetChecked(BM_IsFeatureSelected and BM_IsFeatureSelected(feature.key))
                check:SetScript("OnClick", function(self)
                    if BM_SetFeatureEnabled then
                        BM_SetFeatureEnabled(feature.key, self:GetChecked() == true)
                    end
                end)

                local desc = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                desc:SetPoint("TOPLEFT", check, "BOTTOMLEFT", 26, -1)
                desc:SetPoint("RIGHT", row, "RIGHT", -4, 0)
                desc:SetJustifyH("LEFT")
                desc:SetWordWrap(true)
                desc:SetText(feature.description or "")

                local descHeight = math.max(14, math.ceil(desc:GetStringHeight() or 14))
                local extraHeight = 0
                if type(feature.buildOptions) == "function" then
                    extraHeight = tonumber(feature.buildOptions(row, desc, CreateCheck)) or 0
                end
                row:SetHeight(math.max(40, 27 + descHeight) + extraHeight)
            end
        end

        table.insert(rowsList, row)
        anchor = row
    end

    if emptyFontString then
        emptyFontString:SetShown(#displayItems == 0)
    end

    local totalH = 12
    for _, row in ipairs(rowsList) do
        totalH = totalH + (row:GetHeight() or 40) + 3
    end
    targetContent:SetHeight(math.max(240, totalH))
end

local GUIDE_SECTIONS = {
    {
        title = "Always-On Gameplay Helpers",
        intro = "These run automatically while BearMinimum is enabled so you spend less time clicking through menus.",
        items = {
            { "Quest & Gossip Automation", "Accepts and turns in routine quests and gossip automatically. Hold Shift to handle a conversation yourself. Never turns in quests that cost gold or currency." },
            { "Automatic Repairs & Junk Selling", "Repairs your gear at vendors automatically and helps keep bags tidy." },
            { "Auto Open & Unpack", "Automatically opens routine reward crates, bags, and caches when safe." },
            { "Dungeon Keystone Helper", "Inserts your Mythic+ keystone automatically, closes bags when the key starts, shows +2/+3 chest timers, gives Pull and Ready Check buttons, and tracks battle rez charges." },
            { "LFG & Mythic+ Helper", "Streamlines Group Finder role checks and Mythic+ party info." },
            { "Assisted Combat Viewer", "Shows recommended ability cues and key combat status right where you need them." },
            { "Health Macro", "One smart survival press: stops casting, uses Recuperate out of combat, and falls back to healthstone or healing potion in combat." },
            { "Prey Hunt Progress", "Tracks your Prey hunt progress automatically." },
            { "Stance Bar Mouseover", "Lets you keep your stance bar tucked away until you mouse over it (configured in Blizzard Edit Mode)." },
            { "Clean UI Visibility", "Hides annoying clutter like talking heads, splash screens, event toasts, boss banners, and lets you skip cinematics automatically." },
            { "World Map Dungeon Portals", "Adds clickable dungeon teleport icons directly onto the World Map for portals you know." },
            { "Fishing Assistant", "One-button / middle-click fishing helper that automatically picks a random available supported lure without replacing an active temporary enchant." },
            { "Tooltip Enhancements", "Adds helpful mount, Mythic+ rating, and class-color details directly to player and item tooltips." },
            { "Diagnostics Bar", "Lightweight FPS, latency, CPU, error alert badge, and one-click Reload UI bar (toggled with your keybind)." },
        },
    },
    {
        title = "Window Tabs & Interactive Tools",
        intro = "Open the BearMinimum window (minimap icon) to use these tools side-by-side with your game.",
        items = {
            { "Messages", "Keeps all your crafting whispers organized in one compact, searchable chat window with item links, Friends list, and quick replies." },
            { "OrderScout", "Watches your chosen chat channels and whispers for crafting requests based on your keywords. Switch between Prospecting, Incoming Only, and Not Crafting from the top bar." },
            { "SpamGuard", "Filters noisy or unwanted phrases out of chat channels without changing your crafting-request keywords." },
            { "BriskReply", "Saves reusable reply templates for one-click whispers and smart crafting-order responses." },
            { "BenchList", "Tracks social boundaries, temporary ignores, reasons, and notes for players." },
            { "Analytics", "Shows what players are asking for most across professions and items so you know where demand is highest." },
            { "Mount Planner & Actions", "Plans smart legacy mount routes right on your World Map, with quick keybinds for Random, Repair, and Auction mounts." },
            { "Bags, Auction & Alt Mail", "Speeds up posting, undercutting, vendor selling, disenchanting, and mailing crafting reagents or orders to the right alt." },
            { "Nameplates", "Custom nameplate tweaks and focus highlights (customize in the BearMinimum Settings tab)." },
            { "Minimalistc & Focus Interrupt", "Optional compact Player/Party unit frames and a flashing interrupt alert for your focus target (toggle in the BearMinimum Settings tab)." },
            { "Social", "Extra social quality-of-life toggles (customize in the BearMinimum Settings tab)." },
            { "Waypoints (/way)", "Quick slash command for setting map waypoints." },
        },
    },
}

local function BuildGuidePanel()
    if built then return end
    built = true

    panel.BearMinimumHeaderCrumbTooltipText = "Close Blizzard Options and open BearMinimum Settings."
    panel.BearMinimumHeaderCrumbOnClick = OpenBearMinimumSettingsFromGuide

    -- Compact custom header: icon + title + Open Configurable Settings button on top
    local header = CreateFrame("Frame", nil, panel)
    header:SetHeight(44)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -12)
    header:SetPoint("RIGHT", panel, "RIGHT", -24, 0)

    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetPoint("LEFT", header, "LEFT", 0, 0)
    icon:SetTexture("Interface\\AddOns\\BearMinimum\\Media\\BearMinimumIcon.png")

    local titleText = header:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    titleText:SetPoint("LEFT", icon, "RIGHT", 10, 1)
    titleText:SetText("BearMinimum")
    titleText:SetTextColor(1.0, 0.82, 0.0)

    local openSettingsBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    openSettingsBtn:SetSize(195, 24)
    openSettingsBtn:SetPoint("LEFT", titleText, "RIGHT", 16, 0)
    openSettingsBtn:SetText("Open Configurable Settings")
    openSettingsBtn:SetScript("OnClick", OpenBearMinimumSettingsFromGuide)

    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetTexture("Interface\\Buttons\\WHITE8X8")
    divider:SetColorTexture(0.78, 0.58, 0.18, 0.45)
    divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 12)

    scrollContent = CreateFrame("Frame", nil, scroll)
    scrollContent:SetSize(560, 400)
    scroll:SetScrollChild(scrollContent)
    scrollContent:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    scrollContent:SetPoint("RIGHT", scroll, "RIGHT", 0, 0)

    local function UpdateWidth()
        local w = scroll:GetWidth()
        if w and w > 300 then scrollContent:SetWidth(w) end
    end
    scroll:SetScript("OnSizeChanged", UpdateWidth)
    scroll:SetScript("OnShow", UpdateWidth)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        UpdateWidth()
        local current = self:GetVerticalScroll() or 0
        local maxScroll = self:GetVerticalScrollRange() or 0
        if delta < 0 then
            self:SetVerticalScroll(math.min(maxScroll, current + 36))
        else
            self:SetVerticalScroll(math.max(0, current - 36))
        end
    end)

    ClearRowList(guideRows)
    local anchor
    local totalH = 12

    for _, section in ipairs(GUIDE_SECTIONS) do
        local headerRow = CreateFrame("Frame", nil, scrollContent)
        if anchor then
            headerRow:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
            totalH = totalH + 12
        else
            headerRow:SetPoint("TOPLEFT", scrollContent, "TOPLEFT", 0, -4)
            totalH = totalH + 4
        end
        headerRow:SetPoint("RIGHT", scrollContent, "RIGHT", -10, 0)

        local title = headerRow:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", headerRow, "TOPLEFT", 2, 0)
        title:SetText(section.title)
        title:SetTextColor(1.0, 0.82, 0.0)

        local divider = headerRow:CreateTexture(nil, "ARTWORK")
        divider:SetHeight(1)
        divider:SetTexture("Interface\\Buttons\\WHITE8X8")
        divider:SetColorTexture(0.78, 0.58, 0.18, 0.55)
        divider:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        divider:SetPoint("RIGHT", headerRow, "RIGHT", 0, 0)

        local intro = headerRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        intro:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -4)
        intro:SetPoint("RIGHT", headerRow, "RIGHT", 0, 0)
        intro:SetJustifyH("LEFT")
        intro:SetWordWrap(true)
        intro:SetText(section.intro or "")
        intro:SetTextColor(0.85, 0.85, 0.85)

        local h = 26 + math.max(14, math.ceil(intro:GetStringHeight() or 14)) + 6
        headerRow:SetHeight(h)
        table.insert(guideRows, headerRow)
        anchor = headerRow
        totalH = totalH + h

        for _, entry in ipairs(section.items) do
            local row = CreateFrame("Frame", nil, scrollContent)
            row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
            row:SetPoint("RIGHT", scrollContent, "RIGHT", -10, 0)

            local nameText = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            nameText:SetPoint("TOPLEFT", row, "TOPLEFT", 12, 0)
            nameText:SetText("- " .. entry[1])
            nameText:SetTextColor(0.35, 1.0, 0.35)

            local descText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            descText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 12, -2)
            descText:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            descText:SetJustifyH("LEFT")
            descText:SetWordWrap(true)
            descText:SetText(entry[2])

            local rh = 16 + math.max(14, math.ceil(descText:GetStringHeight() or 14)) + 4
            row:SetHeight(rh)
            table.insert(guideRows, row)
            anchor = row
            totalH = totalH + rh + 4
        end
    end

    scrollContent:SetHeight(math.max(400, totalH + 16))
end

function BearMinimum_RefreshBearMinimumOptions()
    if type(_G.BearMinimum_RefreshSettingsTab) == "function" then
        _G.BearMinimum_RefreshSettingsTab()
    end
end

local function RegisterBearMinimumSettingsCategory()
    if panel.BearMinimumBearMinimumSettingsRegistered then
        return panel.BearMinimumBearMinimumSettingsCategory
    end

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, "BearMinimum")
        Settings.RegisterAddOnCategory(category)
        panel.BearMinimumBearMinimumSettingsCategory = category
        panel.BearMinimumBearMinimumSettingsRegistered = true
        BearMinimum.BearMinimumCategory = category
        return category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        panel.BearMinimumBearMinimumSettingsCategory = panel
        panel.BearMinimumBearMinimumSettingsRegistered = true
        return panel
    end
    return nil
end

local function OpenBearMinimumSettingsCategory()
    if InCombatLockdown and InCombatLockdown() then
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00BearMinimum:|r Leave combat to open the Feature Guide in Blizzard Options.")
        end
        return false
    end
    local category = RegisterBearMinimumSettingsCategory()
    if Settings and Settings.OpenToCategory and category then
        local categoryID = (category.GetID and category:GetID()) or category.ID or category
        Settings.OpenToCategory(categoryID)
        return true
    end
    if InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
        return true
    end
    return false
end

function BearMinimum_OpenBearMinimumOptionsPanel()
    BuildGuidePanel()
    if not OpenBearMinimumSettingsCategory() then
        panel:Show()
    end
end

panel:SetScript("OnShow", function()
    BuildGuidePanel()
end)

RegisterBearMinimumSettingsCategory()
