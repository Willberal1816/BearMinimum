local panel = CreateFrame("Frame")
panel:Hide()
panel.name = "BearMinimum"

local controls = {}
local Nameplates = BearMinimum.Nameplates

local function DB() return Nameplates.GetDB and Nameplates.GetDB() or {} end
local function AddControl(frame) table.insert(controls, frame); return frame end

local FOCUS_TEXTURE_OPTIONS = {
    { value = "SOLID", text = "Solid" },
    { value = "SLASH", text = "Slash" },
    { value = "DOUBLE_SLASH", text = "Double Slash" },
    { value = "CHEVRON", text = "Chevron" },
    { value = "SEGMENTED", text = "Segmented" },
}

local FOCUS_MARKER_OPTIONS = {
    { value = 1, text = "Star" },
    { value = 2, text = "Circle" },
    { value = 3, text = "Diamond" },
    { value = 4, text = "Triangle" },
    { value = 5, text = "Moon" },
    { value = 6, text = "Square" },
    { value = 7, text = "Cross" },
    { value = 8, text = "Skull" },
}

local NAMEPLATE_BASELINE_LINES = {
    "Added Icon above mobs required for Quests",
    "Elite Anchor on Mobs",
    "Double Arrow Brackets on Target Nameplate",
}

local function FindOption(options, value)
    for _, option in ipairs(options) do
        if option.value == value then return option end
    end
    return options[1]
end

local function SetAnyValue(key, value)
    if type(value) == "boolean" then
        if Nameplates.SetBool then Nameplates.SetBool(key, value) else DB()[key] = value end
    else
        if Nameplates.SetValue then Nameplates.SetValue(key, value) else DB()[key] = value end
    end
end

local function CreateSection(parent, label, y)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    frame:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    frame:SetHeight(18)

    local fs = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    fs:SetPoint("LEFT", frame, "LEFT", 10, 0)
    fs:SetText(label)
    fs:SetTextColor(1.0, 0.82, 0.0)

    local line = frame:CreateTexture(nil, "BACKGROUND")
    line:SetTexture("Interface\\Buttons\\WHITE8x8")
    line:SetVertexColor(0.72, 0.56, 0.18, 0.30)
    line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 0)
    line:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    line:SetHeight(1)
    return frame
end

local function CreateBulletList(parent, lines, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y)
    fs:SetPoint("RIGHT", parent, "RIGHT", -8, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    fs:SetSpacing(1)

    local body = {}
    for _, line in ipairs(lines or {}) do
        body[#body + 1] = "|cffc8c8c8•|r " .. tostring(line)
    end
    fs:SetText(table.concat(body, "\n"))

    return math.max(#body * 14, math.ceil(fs:GetStringHeight() or (#body * 14)))
end

local function CreateDropdown(parent, label, key, options, x, y, width, onChange)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(label)

    local dd = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", -16, -2)
    dd.key = key
    dd.options = options
    dd.width = width or 190
    dd.onChange = onChange
    UIDropDownMenu_SetWidth(dd, dd.width)
    UIDropDownMenu_Initialize(dd, function(self, level)
        for _, option in ipairs(options) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.text
            info.value = option.value
            info.func = function()
                UIDropDownMenu_SetSelectedValue(dd, option.value)
                UIDropDownMenu_SetText(dd, option.text)
                if onChange then
                    onChange(option.value)
                else
                    SetAnyValue(key, option.value)
                end
                if key == "nameplateFocusHealthbarTexture" and Nameplates.RefreshAll then
                    Nameplates.RefreshAll()
                end
                if panel.Refresh then panel.Refresh() end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    AddControl(dd)
    return dd
end

local function NormalizeColor(color)
    if type(color) ~= "table" then return { r = 1, g = 1, b = 1, a = 1 } end
    return {
        r = tonumber(color.r) or 1,
        g = tonumber(color.g) or 1,
        b = tonumber(color.b) or 1,
        a = tonumber(color.a) or 1,
    }
end

local function RefreshColorButton(button)
    local color = NormalizeColor(DB()[button.key])
    button.swatch:SetColorTexture(color.r, color.g, color.b, color.a)
end

local function StyleBearMinimumButton(button, width, height)
    if not button then return button end
    button:SetSize(width or 150, height or 24)
    if button.SetNormalFontObject then button:SetNormalFontObject(GameFontNormalSmall) end
    if button.SetHighlightFontObject then button:SetHighlightFontObject(GameFontHighlightSmall) end
    return button
end

local function OpenColorPicker(button)
    local key = button.key
    local original = NormalizeColor(DB()[key])

    local function apply()
        local r, g, bColor = ColorPickerFrame:GetColorRGB()
        local a = ColorPickerFrame:GetColorAlpha() or original.a or 1
        DB()[key] = { r = r, g = g, b = bColor, a = a }
        RefreshColorButton(button)
        if Nameplates.RefreshAll then Nameplates.RefreshAll() end
    end

    local function cancel(previous)
        if type(previous) == "table" then
            DB()[key] = { r = previous.r, g = previous.g, b = previous.b, a = previous.a }
            RefreshColorButton(button)
            if Nameplates.RefreshAll then Nameplates.RefreshAll() end
        end
    end

    ColorPickerFrame:SetupColorPickerAndShow({
        r = original.r,
        g = original.g,
        b = original.b,
        opacity = original.a,
        hasOpacity = true,
        swatchFunc = apply,
        opacityFunc = apply,
        cancelFunc = cancel,
        previousValues = original,
    })
end

local function CreateColorButton(parent, label, key, x, y)
    local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
    row:SetSize(258, 22)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    row.key = key
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    if row.SetBackdrop then
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        row:SetBackdropColor(0.035, 0.035, 0.035, 0.22)
        row:SetBackdropBorderColor(0.72, 0.56, 0.22, 0.35)
    end

    row.swatch = row:CreateTexture(nil, "ARTWORK")
    row.swatch:SetSize(16, 16)
    row.swatch:SetPoint("LEFT", row, "LEFT", 7, 0)

    local border = row:CreateTexture(nil, "BACKGROUND")
    border:SetTexture("Interface\\Buttons\\WHITE8x8")
    border:SetColorTexture(0.9, 0.76, 0.35, 0.55)
    border:SetPoint("TOPLEFT", row.swatch, "TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", row.swatch, "BOTTOMRIGHT", 1, -1)

    row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.label:SetPoint("LEFT", row.swatch, "RIGHT", 8, 0)
    row.label:SetWidth(112)
    row.label:SetJustifyH("LEFT")
    row.label:SetText(label)

    row.pick = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    StyleBearMinimumButton(row.pick, 62, 19)
    row.pick:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.pick:SetText("Select")
    row.pick:SetScript("OnClick", function() OpenColorPicker(row) end)

    row:SetScript("OnClick", function(self) OpenColorPicker(self) end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(label, 1, 0.82, 0)
        GameTooltip:AddLine("Choose this Nameplates color.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)

    AddControl(row)
    return row
end

local function CreateButton(parent, label, x, y, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    StyleBearMinimumButton(b, 150, 23)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
end

local function BuildNameplatesControls(parent)
    local x1, x2 = 14, 306
    local y = -2

    local bulletHeight = CreateBulletList(parent, NAMEPLATE_BASELINE_LINES, y)
    y = y - bulletHeight - 9

    CreateSection(parent, "Focus", y)
    y = y - 22
    CreateDropdown(parent, "Focus healthbar texture", "nameplateFocusHealthbarTexture", FOCUS_TEXTURE_OPTIONS, x1, y, 210)
    CreateDropdown(parent, "Focus marker", "focusTargetMarker", FOCUS_MARKER_OPTIONS, x2, y, 210, function(value)
        if BM_FocusMarker_SetMarker then BM_FocusMarker_SetMarker(value) end
    end)
    y = y - 55

    CreateSection(parent, "Mob Colors", y)
    y = y - 22

    local function AddColorRow(leftLabel, leftKey, rightLabel, rightKey)
        if leftLabel then CreateColorButton(parent, leftLabel, leftKey, x1, y) end
        if rightLabel then CreateColorButton(parent, rightLabel, rightKey, x2, y) end
        y = y - 25
    end

    AddColorRow("Boss", "nameplateMobColorBoss", "Trivial", "nameplateMobColorTrivial")
    AddColorRow("Mini-boss", "nameplateMobColorMiniboss", "Tank mode", "nameplateMobColorTankMode")
    AddColorRow("Caster", "nameplateMobColorCaster", "Threat warning", "nameplateMobColorThreatWarning")
    AddColorRow("Melee", "nameplateMobColorMelee", "Threat lost", "nameplateMobColorThreatLost")
    AddColorRow("Neutral", "nameplateMobColorNeutral", nil, nil)

    y = y - 4
    CreateButton(parent, "Apply / Refresh", x1, y, function()
        if Nameplates.RefreshAll then Nameplates.RefreshAll() end
        if panel.Refresh then panel.Refresh() end
    end)
    y = y - 27

    return math.abs(y) + 8
end

function Nameplates.BuildInlineOptions(parent)
    if not parent then return 0 end

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -4)
    holder:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
    holder:SetHeight(360)

    local height = BuildNameplatesControls(holder)
    holder:SetHeight(height)
    if panel.Refresh then panel.Refresh() end
    return height + 4
end

function panel.Refresh()
    local db = DB()
    for _, control in ipairs(controls) do
        if control.options and control.key then
            local currentValue = db[control.key]
            if control.key == "focusTargetMarker" and BM_FocusMarker_GetMarker then
                currentValue = BM_FocusMarker_GetMarker()
            end
            local option = FindOption(control.options, currentValue)
            UIDropDownMenu_SetSelectedValue(control, option.value)
            UIDropDownMenu_SetText(control, option.text)
        elseif control.swatch and control.key then
            RefreshColorButton(control)
        end
    end

    if panel.BearMinimumUpdateModuleStatus then panel.BearMinimumUpdateModuleStatus() end
end

function BearMinimum_RefreshNameplatesOptions()
    if panel.Refresh then panel.Refresh() end
end

-- Nameplates is embedded directly in BearMinimum options.
-- Do not register or open this as a standalone BearMinimum module page.
