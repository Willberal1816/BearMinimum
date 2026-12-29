BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}
BearMinimum.CraftCache.UI = BearMinimum.CraftCache.UI or {}

local UI = BearMinimum.CraftCache.UI

local function SetTextColor(fontString, color)
    if not fontString then return end
    if color == "dim" then
        fontString:SetTextColor(0.72, 0.72, 0.72, 1)
    elseif color == "green" then
        fontString:SetTextColor(0.1, 1, 0.1, 1)
    elseif color == "red" then
        fontString:SetTextColor(1, 0.2, 0.2, 1)
    elseif color == "gold" then
        fontString:SetTextColor(1, 0.82, 0, 1)
    else
        fontString:SetTextColor(1, 1, 1, 1)
    end
end

local function ClearChildren(parent)
    if not parent then return end
    if parent.CraftCacheChildren then
        for _, child in ipairs(parent.CraftCacheChildren) do
            if child.Hide then child:Hide() end
            if child.SetParent then child:SetParent(nil) end
        end
    end
    parent.CraftCacheChildren = {}
end

local function TrackChild(parent, child)
    parent.CraftCacheChildren = parent.CraftCacheChildren or {}
    parent.CraftCacheChildren[#parent.CraftCacheChildren + 1] = child
    return child
end

local function CreateLabel(parent, text, template, color)
    local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall")
    label:SetText(text or "")
    label:SetJustifyH("LEFT")
    SetTextColor(label, color)
    return TrackChild(parent, label)
end

local function GetContentTextWidth(parent, fallback)
    local width = fallback or 560
    if parent and parent.GetWidth then
        local measured = tonumber(parent:GetWidth() or 0) or 0
        if measured > 80 then width = measured - 28 end
    end
    if width < 240 then width = 240 end
    if width > 900 then width = 900 end
    return width
end

local function WrapLabel(label, parent, fallback)
    if not label then return label end
    label:SetWidth(GetContentTextWidth(parent, fallback))
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    return label
end

local function CreateWrappedLabel(parent, text, template, color)
    return WrapLabel(CreateLabel(parent, text, template, color), parent)
end

local function CreateButton(parent, text, width, height, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 96, height or 24)
    button:SetText(text or "")
    if type(onClick) == "function" then button:SetScript("OnClick", onClick) end
    return TrackChild(parent, button)
end

local function MoneyInputNumber(text)
    text = tostring(text or ""):gsub(",", "")
    local value = tonumber(text) or 0
    if value < 0 then value = 0 end
    return math.floor(value)
end

local function CreateMoneyField(parent, width, iconTexture, onEnterPressed)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width or 58, 22)
    box:SetAutoFocus(false)
    if box.SetNumeric then box:SetNumeric(true) end
    if box.SetMaxLetters then box:SetMaxLetters(width and width > 50 and 9 or 2) end
    box:SetJustifyH("RIGHT")
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self)
        if type(onEnterPressed) == "function" then onEnterPressed(self) end
        self:ClearFocus()
    end)

    local icon = box:CreateTexture(nil, "ARTWORK")
    icon:SetSize(12, 12)
    icon:SetPoint("LEFT", box, "RIGHT", 2, 0)
    icon:SetTexture(iconTexture)
    box.CraftCacheMoneyIcon = icon
    return box
end

local function SetGoldOnlyInputCopper(frame, copper)
    if not frame or not frame.goldBox then return end
    copper = math.max(0, math.floor(tonumber(copper or 0) or 0))
    local gold = math.floor((copper + 5000) / 10000)
    frame.goldBox:SetText(gold > 0 and tostring(gold) or "")
end

local function GetGoldOnlyInputCopper(frame)
    if not frame or not frame.goldBox then return 0 end
    return MoneyInputNumber(frame.goldBox:GetText()) * 10000
end

local function CreateGoldOnlyInput(parent, initialCopper, onEnterPressed, width)
    local frame = CreateFrame("Frame", nil, parent)
    width = math.max(89, math.floor(tonumber(width or 89) or 89))
    frame:SetSize(width, 24)
    frame.goldBox = CreateMoneyField(frame, width - 14, "Interface\\MoneyFrame\\UI-GoldIcon", onEnterPressed)
    frame.goldBox:SetPoint("LEFT", frame, "LEFT", 0, 0)
    if frame.goldBox.SetTextInsets then frame.goldBox:SetTextInsets(4, 6, 0, 0) end
    frame.GetCopper = GetGoldOnlyInputCopper
    frame.SetCopper = SetGoldOnlyInputCopper
    SetGoldOnlyInputCopper(frame, initialCopper or 0)
    return TrackChild(parent, frame)
end

UI.SetTextColor = SetTextColor
UI.ClearChildren = ClearChildren
UI.TrackChild = TrackChild
UI.CreateLabel = CreateLabel
UI.WrapLabel = WrapLabel
UI.CreateWrappedLabel = CreateWrappedLabel
UI.GetContentTextWidth = GetContentTextWidth
UI.CreateButton = CreateButton
UI.CreateGoldOnlyInput = CreateGoldOnlyInput
