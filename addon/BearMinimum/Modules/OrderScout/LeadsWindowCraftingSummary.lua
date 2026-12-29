-- BearMinimum OrderScout crafting summary UI helpers.
-- Keeps the CraftCache crafting summary focused without building every craft row.

local SUMMARY_NAME_WIDTH = 210
local SUMMARY_COUNT_WIDTH = 62
local SUMMARY_ORDER_WIDTH = 62
local SUMMARY_AVERAGE_WIDTH = 135
local SUMMARY_COMMISSION_WIDTH = 230
local ANALYTICS_LABEL_WIDTH = 118
local ANALYTICS_COLUMN_WIDTH = 84
local ANALYTICS_ICON_SIZE = 20
local ANALYTICS_ICON_GAP = 3
local ANALYTICS_MAX_PROFESSIONS = 8
local ANALYTICS_MAX_ITEMS = 1
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function CraftingSummaryTrim(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function CraftingSummaryKey(text)
    return CraftingSummaryTrim(text):lower():gsub("%s+", " ")
end


local COS_CRAFTING_BASE_PROFESSION_SEQUENCE = {
    "alchemy",
    "blacksmithing",
    "enchanting",
    "engineering",
    "inscription",
    "jewelcrafting",
    "leatherworking",
    "tailoring",
}

local COS_CRAFTING_BASE_PROFESSION_NAMES = {
    alchemy = "Alchemy",
    blacksmithing = "Blacksmithing",
    enchanting = "Enchanting",
    engineering = "Engineering",
    inscription = "Inscription",
    jewelcrafting = "Jewelcrafting",
    leatherworking = "Leatherworking",
    tailoring = "Tailoring",
}

local COS_CRAFTING_SUMMARY_EXCLUDED_PROFESSIONS = {
    cooking = true,
    fishing = true,
    archaeology = true,
    herbalism = true,
    mining = true,
    skinning = true,
}

local COS_CRAFTING_PROFESSION_ORDER = {
    alchemy = 10,
    blacksmithing = 20,
    enchanting = 30,
    engineering = 40,
    inscription = 50,
    jewelcrafting = 60,
    leatherworking = 70,
    tailoring = 80,
}

local function GetBaseProfessionKey(professionName)
    local key = CraftingSummaryKey(professionName)
    if key == "" then
        return ""
    end

    for _, baseKey in ipairs(COS_CRAFTING_BASE_PROFESSION_SEQUENCE) do
        if key == baseKey or key:find(baseKey, 1, true) then
            return baseKey
        end
    end

    return key
end

local function GetBaseProfessionName(professionName)
    local key = GetBaseProfessionKey(professionName)
    return COS_CRAFTING_BASE_PROFESSION_NAMES[key] or CraftingSummaryTrim(professionName)
end

local function GetCraftingSummaryCraftDatabase()
    return BearMinimum and BearMinimum.CraftDatabase or nil
end

local function GetProfessionAbbreviation(professionName)
    return GetBaseProfessionName(professionName)
end

local function GetColumnTooltipText(column)
    local text = CraftingSummaryTrim(column and column.professionName)
    local sourceName = CraftingSummaryTrim(column and column.sourceProfessionName)
    if sourceName ~= "" and sourceName ~= text then
        text = text .. "\n" .. sourceName
    end

    local crafterCount = tonumber(column and column.crafterCount) or 0
    local recipeCount = tonumber(column and column.recipeCount) or 0
    if crafterCount > 0 then
        text = text .. "\nPersonal crafters: " .. tostring(crafterCount)
    end
    if recipeCount > 0 then
        text = text .. "\nLearned recipes: " .. tostring(recipeCount)
    end
    return text
end

local function GetCurrentCharacterProfessionMap()
    local map = {}
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then
        return map
    end

    local prof1, prof2, archaeology, fishing, cooking = GetProfessions()
    local indexes = { prof1, prof2, archaeology, fishing, cooking }
    for _, index in ipairs(indexes) do
        if index then
            local name, _, _, _, _, _, skillLineID = GetProfessionInfo(index)
            local key = GetBaseProfessionKey(name)
            if key ~= "" and not COS_CRAFTING_SUMMARY_EXCLUDED_PROFESSIONS[key] then
                map[key] = {
                    key = key,
                    name = GetBaseProfessionName(name),
                    sourceName = CraftingSummaryTrim(name),
                    skillLineID = skillLineID,
                }
            end
        end
    end

    return map
end

local function GetCurrentCharacterProfession(column)
    local key = GetBaseProfessionKey(column and column.professionKey or column and column.professionName)
    if key == "" then
        return nil
    end

    return GetCurrentCharacterProfessionMap()[key]
end


local function OpenCraftingSummaryProfession(column)
    local currentProfession = GetCurrentCharacterProfession(column)
    if not currentProfession then
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage("BearMinimum cannot open professions in combat.", 1, 0.1, 0.1)
        end
        return
    end

    if ProfessionsFrame_LoadUI then
        pcall(ProfessionsFrame_LoadUI)
    elseif UIParentLoadAddOn then
        pcall(UIParentLoadAddOn, "Blizzard_Professions")
    end

    local skillLineID = tonumber(currentProfession.skillLineID)
    if skillLineID and C_TradeSkillUI and type(C_TradeSkillUI.OpenTradeSkill) == "function" then
        local ok = pcall(C_TradeSkillUI.OpenTradeSkill, skillLineID)
        if ok then
            return
        end
    end

    if type(CastSpellByName) == "function" then
        local spellName = currentProfession.sourceName ~= "" and currentProfession.sourceName or currentProfession.name
        local ok = pcall(CastSpellByName, spellName)
        if ok then
            return
        end
    end

    if ToggleProfessionsBook then
        pcall(ToggleProfessionsBook)
    elseif ProfessionsFrame and ProfessionsFrame.Show then
        ProfessionsFrame:Show()
    end
end

local function IsCraftingSummaryProfessionAllowed(professionName)
    local key = GetBaseProfessionKey(professionName)
    return key ~= "" and COS_CRAFTING_BASE_PROFESSION_NAMES[key] ~= nil and not COS_CRAFTING_SUMMARY_EXCLUDED_PROFESSIONS[key]
end

local function GetProfessionSortOrder(professionName)
    return COS_CRAFTING_PROFESSION_ORDER[GetBaseProfessionKey(professionName)] or 999
end
local function StyleSummaryHeaderOrFooter(row)
    if row and row.background and row.background.SetColorTexture then
        row.background:SetColorTexture(COS_NATIVE_TABLE_HEADER_R or 0.16, COS_NATIVE_TABLE_HEADER_G or 0.14, COS_NATIVE_TABLE_HEADER_B or 0.12, 0.98)
    end
end

local function AddSummaryDivider(row, anchor)
    if not row or not anchor then
        return
    end
    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 0, -1)
    line:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", 0, 1)
    line:SetWidth(1)
    line:SetColorTexture(COS_NATIVE_TABLE_BORDER_R or 0.32, COS_NATIVE_TABLE_BORDER_G or 0.30, COS_NATIVE_TABLE_BORDER_B or 0.27, 0.85)
end

local function CreateRightSummaryText(row, fontObject, rightInset, width, text)
    local font = row:CreateFontString(nil, "ARTWORK", fontObject)
    font:SetPoint("RIGHT", row, "RIGHT", rightInset or -26, 0)
    font:SetWidth(width)
    font:SetJustifyH("RIGHT")
    font:SetWordWrap(false)
    font:SetText(text or "")
    return font
end


local function CreateSummaryText(row, fontObject, leftPoint, width, text, justify)
    local font = row:CreateFontString(nil, "ARTWORK", fontObject)
    if type(leftPoint) == "table" then
        font:SetPoint("LEFT", leftPoint.anchor, leftPoint.relativePoint or "RIGHT", leftPoint.x or 0, leftPoint.y or 0)
    else
        font:SetPoint("LEFT", row, "LEFT", leftPoint or 10, 0)
    end
    if width then
        font:SetWidth(width)
    end
    font:SetJustifyH(justify or "LEFT")
    font:SetWordWrap(false)
    font:SetText(text or "")
    return font
end

local function CreateCraftingSummaryHeaderRow(parent, previousRow, createCardRow)
    local row = createCardRow(parent, previousRow, 24)
    StyleSummaryHeaderOrFooter(row)

    local crafter = CreateSummaryText(row, "GameFontNormalSmall", 10, SUMMARY_NAME_WIDTH, "Crafter")
    local crafts = CreateSummaryText(row, "GameFontNormalSmall", { anchor = crafter, x = 10 }, SUMMARY_COUNT_WIDTH, "Crafts", "CENTER")
    local orders = CreateSummaryText(row, "GameFontNormalSmall", { anchor = crafts, x = 10 }, SUMMARY_ORDER_WIDTH, "Orders", "CENTER")
    local average = CreateSummaryText(row, "GameFontNormalSmall", { anchor = orders, x = 10 }, SUMMARY_AVERAGE_WIDTH, "Avg. Commission", "RIGHT")
    CreateRightSummaryText(row, "GameFontNormalSmall", -26, SUMMARY_COMMISSION_WIDTH, "Commissions")

    AddSummaryDivider(row, crafter)
    AddSummaryDivider(row, crafts)
    AddSummaryDivider(row, orders)
    AddSummaryDivider(row, average)
    return row
end

local function CreateCraftingSummaryCrafterRow(parent, previousRow, createCardRow, summary)
    local row = createCardRow(parent, previousRow, 32)
    local count = tonumber(summary and summary.count) or 0
    local commission = tonumber(summary and summary.commission) or 0
    local average = count > 0 and (commission / count) or 0
    local hasCommission = summary and summary.hasCommission
    local orderCount = tonumber(summary and summary.orders) or 0

    local crafter = CreateSummaryText(row, "GameFontHighlightSmall", 10, SUMMARY_NAME_WIDTH, FormatCraftPlayerName(summary and summary.crafter, summary and summary.classToken))
    local crafts = CreateSummaryText(row, "GameFontHighlightSmall", { anchor = crafter, x = 10 }, SUMMARY_COUNT_WIDTH, tostring(count), "CENTER")
    local orders = CreateSummaryText(row, "GameFontHighlightSmall", { anchor = crafts, x = 10 }, SUMMARY_ORDER_WIDTH, tostring(orderCount), "CENTER")
    local avg = CreateSummaryText(row, "GameFontHighlightSmall", { anchor = orders, x = 10 }, SUMMARY_AVERAGE_WIDTH, COS_FormatCraftCommissionCopper and COS_FormatCraftCommissionCopper(average, hasCommission) or tostring(average), "RIGHT")

    CreateRightSummaryText(row, "GameFontHighlightSmall", -26, SUMMARY_COMMISSION_WIDTH, COS_FormatCraftCommissionCopper and COS_FormatCraftCommissionCopper(commission, hasCommission) or tostring(commission))

    AddSummaryDivider(row, crafter)
    AddSummaryDivider(row, crafts)
    AddSummaryDivider(row, orders)
    AddSummaryDivider(row, avg)
    return row
end

local function CreateCraftingSummaryFooterRow(parent, previousRow, createCardRow, summaryData)
    local row = createCardRow(parent, previousRow, 28)
    StyleSummaryHeaderOrFooter(row)

    local totalCrafts = tonumber(summaryData and summaryData.totalCrafts) or 0
    local totalOrders = tonumber(summaryData and summaryData.totalOrders) or 0
    local totalCommission = tonumber(summaryData and summaryData.totalCommission) or 0
    local hasCommission = summaryData and summaryData.hasCommission
    local average = totalCrafts > 0 and (totalCommission / totalCrafts) or 0

    local label = CreateSummaryText(row, "GameFontNormalSmall", 10, SUMMARY_NAME_WIDTH, "Total:")
    local crafts = CreateSummaryText(row, "GameFontNormalSmall", { anchor = label, x = 10 }, SUMMARY_COUNT_WIDTH, tostring(totalCrafts), "CENTER")
    local orders = CreateSummaryText(row, "GameFontNormalSmall", { anchor = crafts, x = 10 }, SUMMARY_ORDER_WIDTH, tostring(totalOrders), "CENTER")
    local avg = CreateSummaryText(row, "GameFontNormalSmall", { anchor = orders, x = 10 }, SUMMARY_AVERAGE_WIDTH, COS_FormatCraftCommissionCopper and COS_FormatCraftCommissionCopper(average, hasCommission) or tostring(average), "RIGHT")
    CreateRightSummaryText(row, "GameFontNormalSmall", -26, SUMMARY_COMMISSION_WIDTH, COS_FormatCraftCommissionCopper and COS_FormatCraftCommissionCopper(totalCommission, hasCommission) or tostring(totalCommission))

    AddSummaryDivider(row, label)
    AddSummaryDivider(row, crafts)
    AddSummaryDivider(row, orders)
    AddSummaryDivider(row, avg)
    return row
end

local function CreateCraftingSummaryTextRow(parent, previousRow, createCardRow, label, value)
    local row = createCardRow(parent, previousRow, 34)
    local title = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    title:SetPoint("LEFT", row, "LEFT", 10, 0)
    title:SetWidth(170)
    title:SetJustifyH("LEFT")
    title:SetText(label or "")

    local details = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    details:SetPoint("LEFT", title, "RIGHT", 10, 0)
    details:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    details:SetJustifyH("LEFT")
    details:SetWordWrap(false)
    details:SetText(value or "|cff808080No data yet|r")
    return row
end


local function CreateCraftingSummarySpacerRow(parent, previousRow, createCardRow, height)
    local row = createCardRow(parent, previousRow, height or 12)
    if row.background and row.background.SetColorTexture then
        row.background:SetColorTexture(0, 0, 0, 0)
    end
    return row
end

local function GetCraftingEntryLabel(entry)
    return CraftingSummaryTrim(entry and (entry.displayName or entry.itemName or entry.name or entry.recipeName or entry.professionName or entry.key))
end

local function GetCraftingEntryLink(entry)
    return CraftingSummaryTrim(entry and (entry.itemLink or entry.link or entry.recipeLink))
end

local function GetCraftingEntryIcon(entry)
    local icon
    local query = GetCraftingEntryLink(entry)
    local itemID = tonumber(entry and entry.itemID)

    if query ~= "" and GetItemInfoInstant then
        icon = select(5, GetItemInfoInstant(query))
    end
    if not icon and itemID and GetItemInfoInstant then
        icon = select(5, GetItemInfoInstant(itemID))
    end
    if not icon and C_Item and C_Item.GetItemIconByID then
        if itemID then
            icon = C_Item.GetItemIconByID(itemID)
        elseif query ~= "" then
            pcall(function()
                icon = C_Item.GetItemIconByID(query)
            end)
        end
    end

    return icon or UNKNOWN_ICON
end

local function AddCraftingIconTooltip(iconFrame, entry, rowLabel)
    iconFrame:EnableMouse(true)
    iconFrame:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local link = GetCraftingEntryLink(entry)
        local label = GetCraftingEntryLabel(entry)
        if link ~= "" and link:find("|H", 1, true) then
            GameTooltip:SetHyperlink(link)
        else
            GameTooltip:SetText(label ~= "" and label or "Crafting item")
        end
        if rowLabel and rowLabel ~= "" then
            GameTooltip:AddLine(rowLabel, 1, 0.82, 0, true)
        end
        local count = tonumber(entry and entry.count) or 0
        if count > 0 then
            GameTooltip:AddLine("Count: " .. tostring(count), 0.8, 0.8, 0.8, true)
        end
        local detail = CraftingSummaryTrim(entry and (entry.recommendationDetail or entry.focusReason or entry.detail))
        if detail ~= "" then
            GameTooltip:AddLine(detail, 0.8, 0.8, 0.8, true)
        end
        GameTooltip:Show()
    end)
    iconFrame:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
end

local function CreateCraftingItemIcon(parent, previousIcon, entry, rowLabel)
    local iconFrame = CreateFrame("Frame", nil, parent)
    iconFrame:SetSize(ANALYTICS_ICON_SIZE, ANALYTICS_ICON_SIZE)
    if previousIcon then
        iconFrame:SetPoint("LEFT", previousIcon, "RIGHT", ANALYTICS_ICON_GAP, 0)
    else
        iconFrame:SetPoint("CENTER", parent, "CENTER", 0, 0)
    end

    local texture = iconFrame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(iconFrame)
    texture:SetTexture(GetCraftingEntryIcon(entry))
    iconFrame.texture = texture

    local border = iconFrame:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", -5, 5)
    border:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", 5, -5)
    iconFrame.border = border

    local count = tonumber(entry and entry.count) or 0
    if count > 1 then
        local countText = iconFrame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        countText:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", 2, -1)
        countText:SetText(tostring(count))
    end

    AddCraftingIconTooltip(iconFrame, entry, rowLabel)
    return iconFrame
end

local function GetAnalyticsColumnWidth(row, columnCount)
    columnCount = math.max(1, tonumber(columnCount) or 1)
    local width = 0
    if row and row.GetWidth then
        width = tonumber(row:GetWidth()) or 0
    end
    if width <= 1 and row and row.GetParent and row:GetParent() and row:GetParent().GetWidth then
        width = tonumber(row:GetParent():GetWidth()) or 0
    end
    if width <= 1 then
        width = ANALYTICS_LABEL_WIDTH + (ANALYTICS_COLUMN_WIDTH * columnCount)
    end

    return math.max(64, math.floor((width - ANALYTICS_LABEL_WIDTH) / columnCount))
end

local function CreateAnalyticsCell(row, previousCell, columnWidth)
    local cell = CreateFrame("Frame", nil, row)
    columnWidth = tonumber(columnWidth) or ANALYTICS_COLUMN_WIDTH
    cell:SetSize(columnWidth, 26)
    if previousCell then
        cell:SetPoint("LEFT", previousCell, "RIGHT", 0, 0)
    else
        cell:SetPoint("LEFT", row, "LEFT", ANALYTICS_LABEL_WIDTH, 0)
    end
    return cell
end

local function CreateAnalyticsHeaderCell(row, previousCell, column, columnWidth)
    local cell = CreateAnalyticsCell(row, previousCell, columnWidth)
    local button = CreateFrame("Button", nil, cell)
    button:SetAllPoints(cell)

    local text = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    text:SetPoint("CENTER", button, "CENTER", 0, 0)
    text:SetWidth((tonumber(columnWidth) or ANALYTICS_COLUMN_WIDTH) - 5)
    text:SetJustifyH("CENTER")
    text:SetWordWrap(false)
    text:SetText(GetProfessionAbbreviation(column and column.professionName))
    button.text = text

    local currentProfession = GetCurrentCharacterProfession(column)
    if currentProfession then
        button:SetScript("OnClick", function()
            OpenCraftingSummaryProfession(column)
        end)
    end

    button:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(GetColumnTooltipText(column))
            if GameTooltipTextLeft1 then
                GameTooltipTextLeft1:SetTextColor(1, 0.82, 0)
            end
            if currentProfession then
                GameTooltip:AddLine("Click to open this profession.", 0.8, 0.8, 0.8, true)
            else
                GameTooltip:AddLine("Not learned on this character.", 0.55, 0.55, 0.55, true)
            end
            GameTooltip:Show()
        end
        if self.text and currentProfession then
            self.text:SetTextColor(1, 1, 1, 1)
        end
    end)
    button:SetScript("OnLeave", function(self)
        if GameTooltip then
            GameTooltip:Hide()
        end
        if self.text then
            self.text:SetTextColor(1, 0.82, 0, 1)
        end
    end)
    return cell
end

local function AddAnalyticsItemIcons(cell, entries, rowLabel)
    local previousIcon
    local shown = 0
    for _, entry in ipairs(entries or {}) do
        local label = GetCraftingEntryLabel(entry)
        if label ~= "" then
            previousIcon = CreateCraftingItemIcon(cell, previousIcon, entry, rowLabel)
            shown = shown + 1
            if shown >= ANALYTICS_MAX_ITEMS then
                break
            end
        end
    end

    if shown == 0 then
        local empty = cell:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        empty:SetPoint("CENTER", cell, "CENTER", 0, 0)
        empty:SetWidth((cell.GetWidth and cell:GetWidth() or ANALYTICS_COLUMN_WIDTH) - 4)
        empty:SetJustifyH("CENTER")
        empty:SetWordWrap(false)
        empty:SetText("—")
    end
end

local function CreateCraftingAnalyticsHeaderRow(parent, previousRow, createCardRow, columns)
    local row = createCardRow(parent, previousRow, 28)
    StyleSummaryHeaderOrFooter(row)

    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("LEFT", row, "LEFT", 10, 0)
    label:SetWidth(ANALYTICS_LABEL_WIDTH - 15)
    label:SetJustifyH("LEFT")
    label:SetText("Metric")

    local labelAnchor = CreateFrame("Frame", nil, row)
    labelAnchor:SetPoint("LEFT", row, "LEFT", 0, 0)
    labelAnchor:SetSize(ANALYTICS_LABEL_WIDTH, 1)
    AddSummaryDivider(row, labelAnchor)

    local columnWidth = GetAnalyticsColumnWidth(row, #(columns or {}))
    local previousCell
    for _, column in ipairs(columns or {}) do
        previousCell = CreateAnalyticsHeaderCell(row, previousCell, column, columnWidth)
        AddSummaryDivider(row, previousCell)
    end
    return row
end

local function CreateCraftingAnalyticsItemRow(parent, previousRow, createCardRow, rowLabel, columns, valueKey)
    local row = createCardRow(parent, previousRow, 34)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("LEFT", row, "LEFT", 10, 0)
    label:SetWidth(ANALYTICS_LABEL_WIDTH - 15)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(rowLabel)
    local labelAnchor = CreateFrame("Frame", nil, row)
    labelAnchor:SetPoint("LEFT", row, "LEFT", 0, 0)
    labelAnchor:SetSize(ANALYTICS_LABEL_WIDTH, 1)
    AddSummaryDivider(row, labelAnchor)

    local columnWidth = GetAnalyticsColumnWidth(row, #(columns or {}))
    local previousCell
    for _, column in ipairs(columns or {}) do
        local cell = CreateAnalyticsCell(row, previousCell, columnWidth)
        AddAnalyticsItemIcons(cell, column[valueKey], rowLabel)
        AddSummaryDivider(row, cell)
        previousCell = cell
    end
    return row
end


local function CreateCraftingAnalyticsTextRow(parent, previousRow, createCardRow, rowLabel, columns, valueKey)
    local row = createCardRow(parent, previousRow, 30)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("LEFT", row, "LEFT", 10, 0)
    label:SetWidth(ANALYTICS_LABEL_WIDTH - 15)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(rowLabel)
    local labelAnchor = CreateFrame("Frame", nil, row)
    labelAnchor:SetPoint("LEFT", row, "LEFT", 0, 0)
    labelAnchor:SetSize(ANALYTICS_LABEL_WIDTH, 1)
    AddSummaryDivider(row, labelAnchor)

    local columnWidth = GetAnalyticsColumnWidth(row, #(columns or {}))
    local previousCell
    for _, column in ipairs(columns or {}) do
        local cell = CreateAnalyticsCell(row, previousCell, columnWidth)
        AddSummaryDivider(row, cell)
        local text = cell:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        text:SetPoint("CENTER", cell, "CENTER", 0, 0)
        text:SetWidth(columnWidth - 4)
        text:SetJustifyH("CENTER")
        text:SetWordWrap(false)
        local value = column and column[valueKey]
        if value == nil or value == "" or value == 0 then
            text:SetText("|cff808080—|r")
        else
            text:SetText(tostring(value))
        end
        previousCell = cell
    end
    return row
end

local function FormatCraftingAnalyticsGoldTotal(copper, hasCommission)
    if not hasCommission then
        return "|cff808080—|r"
    end

    if BearMinimum and BearMinimum.FormatMoney then
        return BearMinimum.FormatMoney(copper, true)
    end

    return tostring(math.floor((tonumber(copper) or 0) + 0.5))
end

local function CreateCraftingAnalyticsMoneyFooterRow(parent, previousRow, createCardRow, columns)
    local row = createCardRow(parent, previousRow, 30)
    StyleSummaryHeaderOrFooter(row)

    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("LEFT", row, "LEFT", 10, 0)
    label:SetWidth(ANALYTICS_LABEL_WIDTH - 15)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText("Totals:")

    local labelAnchor = CreateFrame("Frame", nil, row)
    labelAnchor:SetPoint("LEFT", row, "LEFT", 0, 0)
    labelAnchor:SetSize(ANALYTICS_LABEL_WIDTH, 1)
    AddSummaryDivider(row, labelAnchor)

    local columnWidth = GetAnalyticsColumnWidth(row, #(columns or {}))
    local previousCell
    for _, column in ipairs(columns or {}) do
        local cell = CreateAnalyticsCell(row, previousCell, columnWidth)
        AddSummaryDivider(row, cell)
        local text = cell:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        text:SetPoint("CENTER", cell, "CENTER", 0, 0)
        text:SetWidth(columnWidth - 4)
        text:SetJustifyH("CENTER")
        text:SetWordWrap(false)

        local commission = tonumber(column and column.commission) or 0
        text:SetText(FormatCraftingAnalyticsGoldTotal(commission, column and column.hasCommission))
        previousCell = cell
    end
    return row
end




function COS_AddCraftingSummaryRows(parent, craftRows, createCardRow, summaryData)
    local headerRow = CreateCraftingSummaryHeaderRow(parent, nil, createCardRow)
    craftRows[#craftRows + 1] = headerRow
    local previousRow = headerRow

    local crafterRows = type(summaryData and summaryData.crafterRows) == "table" and summaryData.crafterRows or {}
    if #crafterRows == 0 then
        local row = CreateCraftingSummaryTextRow(parent, previousRow, createCardRow, "No crafts", "Completed personal crafting orders will summarize here.")
        craftRows[#craftRows + 1] = row
        return row
    end

    for _, summary in ipairs(crafterRows) do
        local row = CreateCraftingSummaryCrafterRow(parent, previousRow, createCardRow, summary)
        craftRows[#craftRows + 1] = row
        previousRow = row
    end

    local footer = CreateCraftingSummaryFooterRow(parent, previousRow, createCardRow, summaryData)
    craftRows[#craftRows + 1] = footer
    return footer
end

local function AddProfessionColumn(columns, seen, professionName, sourceRow)
    professionName = CraftingSummaryTrim(professionName)
    if professionName == "" or not IsCraftingSummaryProfessionAllowed(professionName) then
        return
    end

    local key = GetBaseProfessionKey(sourceRow and sourceRow.professionKey or professionName)
    if key == "" then
        key = GetBaseProfessionKey(professionName)
    end
    if key == "" then
        return
    end

    local existing = seen[key]
    if existing then
        existing.crafterCount = (tonumber(existing.crafterCount) or 0) + (tonumber(sourceRow and sourceRow.crafterCount) or 0)
        existing.recipeCount = (tonumber(existing.recipeCount) or 0) + (tonumber(sourceRow and sourceRow.recipeCount) or 0)
        existing.commission = (tonumber(existing.commission) or 0) + (tonumber(sourceRow and sourceRow.commission) or 0)
        existing.hasCommission = existing.hasCommission or sourceRow and sourceRow.hasCommission or false
        existing.skillLineID = existing.skillLineID or sourceRow and (sourceRow.skillLineID or sourceRow.professionSkillLineID)
        return
    end

    local column = {
        professionName = GetBaseProfessionName(professionName),
        sourceProfessionName = professionName,
        professionKey = key,
        skillLineID = sourceRow and (sourceRow.skillLineID or sourceRow.professionSkillLineID),
        crafterCount = tonumber(sourceRow and sourceRow.crafterCount) or 0,
        recipeCount = tonumber(sourceRow and sourceRow.recipeCount) or 0,
        craftedCount = 0,
        commission = tonumber(sourceRow and sourceRow.commission) or 0,
        hasCommission = sourceRow and sourceRow.hasCommission or false,
        requestCount = 0,
        recentCount = 0,
        craftedItems = {},
        requestItems = {},
        learnItems = {},
        recentItems = {},
    }
    seen[key] = column
    table.insert(columns, column)
end

local function GetAnalyticsRowProfession(row, cache)
    local profession = CraftingSummaryTrim(row and row.professionName)
    if profession ~= "" then
        return profession
    end

    local query = GetCraftingEntryLink(row)
    if query == "" then
        query = GetCraftingEntryLabel(row)
    end
    if query == "" then
        return ""
    end
    if cache[query] ~= nil then
        return cache[query]
    end

    local resolved = ""
    local craftDB = GetCraftingSummaryCraftDatabase()
    if craftDB and type(craftDB.FindProfessionForItemFast) == "function" then
        resolved = CraftingSummaryTrim(craftDB.FindProfessionForItemFast(query))
    end
    cache[query] = resolved
    return resolved
end

local function FindAnalyticsColumn(columns, professionKey)
    professionKey = GetBaseProfessionKey(professionKey)
    if professionKey == "" then
        return nil
    end
    for _, column in ipairs(columns or {}) do
        if column.professionKey == professionKey then
            return column
        end
    end
    return nil
end

local function AddAnalyticsRowsByProfession(columns, rows, valueKey, cache)
    for _, row in ipairs(rows or {}) do
        local profession = GetAnalyticsRowProfession(row, cache)
        local column = FindAnalyticsColumn(columns, profession)
        if column and #(column[valueKey] or {}) < ANALYTICS_MAX_ITEMS then
            table.insert(column[valueKey], row)
        end
    end
end

local function FindSummaryProfessionByKey(summaryData, professionKey)
    professionKey = GetBaseProfessionKey(professionKey)
    if professionKey == "" then
        return nil
    end

    local professionMap = type(summaryData and summaryData.professionItemMap) == "table" and summaryData.professionItemMap or {}
    if type(professionMap[professionKey]) == "table" then
        return professionMap[professionKey]
    end

    for key, row in pairs(professionMap) do
        if GetBaseProfessionKey(key) == professionKey or GetBaseProfessionKey(row and row.professionName) == professionKey then
            return row
        end
    end

    for _, row in ipairs(summaryData and summaryData.professionRows or {}) do
        if GetBaseProfessionKey(row and row.professionName) == professionKey then
            return row
        end
    end

    return nil
end

local function AddCraftedRowsByProfession(columns, summaryData)
    for _, column in ipairs(columns or {}) do
        local summary = FindSummaryProfessionByKey(summaryData, column.professionKey)
        if type(summary) == "table" then
            column.craftedCount = tonumber(summary.count) or 0
            column.commission = tonumber(summary.commission) or 0
            column.hasCommission = summary.hasCommission or false
            for _, row in ipairs(summary.itemRows or {}) do
                if #column.craftedItems >= ANALYTICS_MAX_ITEMS then
                    break
                end
                table.insert(column.craftedItems, row)
            end
        end
    end
end

local function AddRequestCountsByProfession(columns, analytics)
    for _, row in ipairs(analytics and analytics.professionRows or {}) do
        local column = FindAnalyticsColumn(columns, row.professionName or row.displayName or row.key)
        if column then
            column.requestCount = tonumber(row.count) or 0
            column.recentCount = tonumber(row.recent7DayCount) or tonumber(row.recent24HourCount) or 0
        end
    end
end

local function AddAnalyticsProfessionColumns(columns, seen, analytics)
    local cache = {}
    for _, row in ipairs(analytics and analytics.professionRows or {}) do
        AddProfessionColumn(columns, seen, row.professionName or row.displayName or row.key, row)
    end

    local sources = {
        analytics and analytics.itemRows,
        analytics and analytics.recentItemRows,
        analytics and analytics.coverageGapRows,
    }

    for _, rows in ipairs(sources) do
        for _, row in ipairs(rows or {}) do
            local profession = GetAnalyticsRowProfession(row, cache)
            if profession ~= "" then
                AddProfessionColumn(columns, seen, profession, {
                    professionKey = GetBaseProfessionKey(profession),
                })
            end
        end
    end
end


local function GetAnalyticsItemKey(entry)
    local label = GetCraftingEntryLabel(entry)
    if label ~= "" then
        return CraftingSummaryKey(label)
    end
    return CraftingSummaryKey(GetCraftingEntryLink(entry))
end

local function BuildAnalyticsItemProfessionMap(analytics)
    local map = {}
    local sources = {
        analytics and analytics.itemRows,
        analytics and analytics.recentItemRows,
        analytics and analytics.coverageGapRows,
    }

    for _, rows in ipairs(sources) do
        for _, row in ipairs(rows or {}) do
            local key = GetAnalyticsItemKey(row)
            local profession = CraftingSummaryTrim(row and row.professionName)
            if key ~= "" and profession ~= "" then
                map[key] = profession
            end
        end
    end

    return map
end

local function GetFallbackCraftProfession(entry, analyticsMap, cache)
    local itemKey = GetAnalyticsItemKey(entry)
    local profession = CraftingSummaryTrim(analyticsMap and analyticsMap[itemKey])
    if profession ~= "" then
        return profession
    end

    local query = GetCraftingEntryLink(entry)
    if query == "" then
        query = GetCraftingEntryLabel(entry)
    end
    if query == "" then
        return ""
    end
    if cache[query] ~= nil then
        return cache[query]
    end

    local resolved = ""
    local craftDB = GetCraftingSummaryCraftDatabase()
    if craftDB and type(craftDB.FindProfessionForItemFast) == "function" then
        resolved = CraftingSummaryTrim(craftDB.FindProfessionForItemFast(query))
    end
    cache[query] = resolved
    return resolved
end

local function SortColumnCraftedItems(column)
    table.sort(column.craftedItems or {}, function(a, b)
        local ac = tonumber(a and a.count) or 0
        local bc = tonumber(b and b.count) or 0
        if ac ~= bc then
            return ac > bc
        end
        return tostring(a and (a.itemName or a.name) or "") < tostring(b and (b.itemName or b.name) or "")
    end)
end

local function AddFallbackCraftedRowsByProfession(columns, summaryData, analytics)
    local needsFallback = false
    for _, column in ipairs(columns or {}) do
        column.bearMinimumUseFallbackCrafts = (tonumber(column.craftedCount) or 0) <= 0
        needsFallback = needsFallback or column.bearMinimumUseFallbackCrafts
    end
    if not needsFallback then
        return
    end

    local analyticsMap = BuildAnalyticsItemProfessionMap(analytics)
    local cache = {}
    for _, item in ipairs(summaryData and summaryData.itemRows or {}) do
        local profession = GetFallbackCraftProfession(item, analyticsMap, cache)
        local column = FindAnalyticsColumn(columns, profession)
        if column and column.bearMinimumUseFallbackCrafts then
            local count = tonumber(item and item.count) or 0
            column.craftedCount = (tonumber(column.craftedCount) or 0) + count
            if item and item.hasCommission then
                column.commission = (tonumber(column.commission) or 0) + (tonumber(item.commission) or 0)
                column.hasCommission = true
            end
            table.insert(column.craftedItems, item)
        end
    end

    for _, column in ipairs(columns or {}) do
        column.bearMinimumUseFallbackCrafts = nil
        SortColumnCraftedItems(column)
        while #column.craftedItems > ANALYTICS_MAX_ITEMS do
            table.remove(column.craftedItems)
        end
    end
end

local function AddBaseProfessionColumns(columns, seen)
    for _, key in ipairs(COS_CRAFTING_BASE_PROFESSION_SEQUENCE) do
        AddProfessionColumn(columns, seen, COS_CRAFTING_BASE_PROFESSION_NAMES[key], {
            professionKey = key,
        })
    end
end

local function BuildCraftingAnalyticsColumns(summaryData, analytics)
    local columns = {}
    local seen = {}

    AddBaseProfessionColumns(columns, seen)

    local craftDB = GetCraftingSummaryCraftDatabase()
    if craftDB and type(craftDB.GetStoredCraftingProfessionRows) == "function" then
        for _, row in ipairs(craftDB.GetStoredCraftingProfessionRows() or {}) do
            AddProfessionColumn(columns, seen, row.professionName, row)
            -- Keep merging stored profession rows; the final table is capped after sorting.
        end
    end

    for _, row in ipairs(summaryData and summaryData.professionRows or {}) do
        AddProfessionColumn(columns, seen, row.professionName, row)
    end

    for key, profession in pairs(GetCurrentCharacterProfessionMap()) do
        AddProfessionColumn(columns, seen, profession.name, {
            professionKey = key,
            skillLineID = profession.skillLineID,
            professionSkillLineID = profession.skillLineID,
            crafterCount = 1,
            recipeCount = 0,
        })
    end

    AddAnalyticsProfessionColumns(columns, seen, analytics)

    if #columns == 0 then
        return columns
    end

    table.sort(columns, function(a, b)
        local ao = GetProfessionSortOrder(a and a.professionName)
        local bo = GetProfessionSortOrder(b and b.professionName)
        if ao ~= bo then
            return ao < bo
        end
        return tostring(a and a.professionName or "") < tostring(b and b.professionName or "")
    end)

    local cache = {}
    AddCraftedRowsByProfession(columns, summaryData)
    AddFallbackCraftedRowsByProfession(columns, summaryData, analytics)
    AddRequestCountsByProfession(columns, analytics)
    AddAnalyticsRowsByProfession(columns, analytics and analytics.itemRows, "requestItems", cache)
    AddAnalyticsRowsByProfession(columns, analytics and analytics.coverageGapRows, "learnItems", cache)
    AddAnalyticsRowsByProfession(columns, analytics and analytics.recentItemRows, "recentItems", cache)

    while #columns > ANALYTICS_MAX_PROFESSIONS do
        table.remove(columns)
    end
    return columns
end

local function GetFastAnalyticsRecordProfession(record)
    local profession = CraftingSummaryTrim(record and (record.professionName or record.lastProfessionName))
    if profession ~= "" then
        return profession
    end
    return CraftingSummaryTrim(record and record.key)
end

local function CreateFastAnalyticsRow(key, record, rowType, professionName)
    record = type(record) == "table" and record or {}
    local displayName = CraftingSummaryTrim(record.displayName or record.itemName or record.recipeName or record.professionName or key)
    if displayName == "" then
        displayName = tostring(key or "")
    end

    return {
        key = key,
        type = rowType,
        displayName = displayName,
        itemName = record.itemName,
        itemLink = record.itemLink,
        itemID = record.itemID,
        recipeName = record.recipeName,
        recipeLink = record.recipeLink,
        recipeID = record.recipeID,
        professionName = professionName or GetFastAnalyticsRecordProfession(record),
        count = tonumber(record.count) or 0,
        lastSeenTime = tonumber(record.lastSeenTime) or 0,
        recent24HourCount = tonumber(record.recent24HourCount) or 0,
        recent7DayCount = tonumber(record.recent7DayCount) or 0,
        currentCharacterCount = tonumber(record.currentCharacterCount) or 0,
        altCrafterCount = tonumber(record.altCount) or tonumber(record.altCrafterCount) or 0,
        knownCrafterCount = tonumber(record.knownCrafterCount) or 0,
        noKnownCrafterCount = tonumber(record.noKnownCrafterCount) or 0,
        professionOnlyCount = tonumber(record.professionOnlyCount) or 0,
        unidentifiedCount = tonumber(record.unidentifiedRequestCount) or tonumber(record.unidentifiedCount) or 0,
    }
end

local function IsBetterFastAnalyticsItem(candidate, existing)
    if not existing then
        return true
    end

    local candidateCount = tonumber(candidate and candidate.count) or 0
    local existingCount = tonumber(existing and existing.count) or 0
    if candidateCount ~= existingCount then
        return candidateCount > existingCount
    end

    local candidateTime = tonumber(candidate and candidate.lastSeenTime) or 0
    local existingTime = tonumber(existing and existing.lastSeenTime) or 0
    if candidateTime ~= existingTime then
        return candidateTime > existingTime
    end

    return tostring(candidate and candidate.displayName or "") < tostring(existing and existing.displayName or "")
end

local function BuildFastCraftingOverviewAnalytics(limit)
    if not COS_GetCraftRequestStats then
        return nil
    end

    local stats = COS_GetCraftRequestStats() or {}
    local professionRows = {}
    local professionByKey = {}
    local bestItemByProfession = {}

    for key, record in pairs(stats.professionRequests or {}) do
        local professionName = GetFastAnalyticsRecordProfession(record)
        local professionKey = GetBaseProfessionKey(professionName)
        if professionKey ~= "" and IsCraftingSummaryProfessionAllowed(professionName) then
            local row = CreateFastAnalyticsRow(key, record, "profession", GetBaseProfessionName(professionName))
            professionByKey[professionKey] = row
            table.insert(professionRows, row)
        end
    end

    for key, record in pairs(stats.itemRequests or {}) do
        local professionName = GetFastAnalyticsRecordProfession(record)
        local professionKey = GetBaseProfessionKey(professionName)
        if professionKey ~= "" and IsCraftingSummaryProfessionAllowed(professionName) then
            local itemRow = CreateFastAnalyticsRow(key, record, "item", GetBaseProfessionName(professionName))
            local existing = bestItemByProfession[professionKey]
            if IsBetterFastAnalyticsItem(itemRow, existing) then
                bestItemByProfession[professionKey] = itemRow
            end

            if not professionByKey[professionKey] then
                local professionRow = CreateFastAnalyticsRow(professionKey, {
                    professionName = GetBaseProfessionName(professionName),
                    count = itemRow.count,
                    lastSeenTime = itemRow.lastSeenTime,
                }, "profession", GetBaseProfessionName(professionName))
                professionByKey[professionKey] = professionRow
                table.insert(professionRows, professionRow)
            end
        end
    end

    table.sort(professionRows, function(a, b)
        local ao = GetProfessionSortOrder(a and a.professionName)
        local bo = GetProfessionSortOrder(b and b.professionName)
        if ao ~= bo then
            return ao < bo
        end
        return tostring(a and a.professionName or "") < tostring(b and b.professionName or "")
    end)

    local itemRows = {}
    for _, key in ipairs(COS_CRAFTING_BASE_PROFESSION_SEQUENCE) do
        local row = bestItemByProfession[key]
        if row then
            table.insert(itemRows, row)
        end
    end

    limit = tonumber(limit) or 100
    while #itemRows > limit do
        table.remove(itemRows)
    end

    return {
        generatedAt = time and time() or 0,
        totalScans = tonumber(stats.totalScans) or 0,
        itemRows = itemRows,
        professionRows = professionRows,
        recentItemRows = {},
        coverageGapRows = {},
    }
end

function COS_AddCraftingAnalyticsRows(parent, craftRows, createCardRow, previousRow, summaryData)
    local spacer = CreateCraftingSummarySpacerRow(parent, previousRow, createCardRow, 14)
    craftRows[#craftRows + 1] = spacer
    previousRow = spacer

    local analytics = BuildFastCraftingOverviewAnalytics(ANALYTICS_MAX_PROFESSIONS)
    if not analytics and COS_GetAnalyticsData then
        analytics = COS_GetAnalyticsData(ANALYTICS_MAX_PROFESSIONS)
    end
    local columns = BuildCraftingAnalyticsColumns(summaryData, analytics)

    if #columns == 0 then
        local row = CreateCraftingSummaryTextRow(parent, previousRow, createCardRow, "No analytics", "OrderScout request data will summarize here once captured.")
        craftRows[#craftRows + 1] = row
        return row
    end

    local header = CreateCraftingAnalyticsHeaderRow(parent, previousRow, createCardRow, columns)
    craftRows[#craftRows + 1] = header
    previousRow = header

    local itemRows = {
        { "Top item crafted", "craftedItems" },
        { "Top requested item", "requestItems" },
    }

    for _, entry in ipairs(itemRows) do
        local row = CreateCraftingAnalyticsItemRow(parent, previousRow, createCardRow, entry[1], columns, entry[2])
        craftRows[#craftRows + 1] = row
        previousRow = row
    end

    local textRows = {
        { "Craft count", "craftedCount" },
        { "Requests seen", "requestCount" },
    }

    for _, entry in ipairs(textRows) do
        local row = CreateCraftingAnalyticsTextRow(parent, previousRow, createCardRow, entry[1], columns, entry[2])
        craftRows[#craftRows + 1] = row
        previousRow = row
    end

    local footer = CreateCraftingAnalyticsMoneyFooterRow(parent, previousRow, createCardRow, columns)
    craftRows[#craftRows + 1] = footer
    return footer
end

function COS_FormatCraftingTopList(rows, limit, labelField)
    rows = type(rows) == "table" and rows or {}
    limit = math.max(1, math.min(tonumber(limit) or 5, 10))

    local parts = {}
    for index, row in ipairs(rows) do
        if index > limit then
            break
        end

        local label = ""
        if labelField then
            label = CraftingSummaryTrim(row and row[labelField])
        end
        if label == "" then
            label = CraftingSummaryTrim(row and (row.recommendationTitle or row.itemLink or row.displayName or row.itemName or row.professionName or row.name or row.key))
        end
        label = label:gsub("^Coverage gap:%s*", ""):gsub("^Profession gap:%s*", "")
        if label ~= "" then
            local count = tonumber(row and row.count) or 0
            if count > 0 then
                table.insert(parts, tostring(index) .. ". " .. label .. " (" .. tostring(count) .. ")")
            else
                table.insert(parts, tostring(index) .. ". " .. label)
            end
        end
    end

    if #parts == 0 then
        return "|cff808080No data yet|r"
    end

    return table.concat(parts, "  |  ")
end
