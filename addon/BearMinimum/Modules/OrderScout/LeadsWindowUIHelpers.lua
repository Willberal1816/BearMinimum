-- BearMinimum OrderScout reusable leads-window UI helpers.
-- Split out of LeadsWindow.lua to reduce top-level local pressure.

function COS_ClearGenericRows(rows)
    for _, row in ipairs(rows or {}) do
        if row then
            row:Hide()
            row:SetParent(nil)
        end
    end
    if rows then wipe(rows) end
end



function COS_CreateOptionStatusHeader(parent, titleText, descText, onClick)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -12)
    check.Text:SetText((titleText or "") .. ": Disabled")
    check.Text:SetJustifyH("LEFT")
    check:SetScript("OnClick", function(self)
        if onClick then onClick(self:GetChecked() and true or false) end
    end)

    local desc = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    desc:SetPoint("TOPLEFT", check.Text, "BOTTOMLEFT", 0, -8)
    desc:SetWidth(COS_MAIN_WINDOW_WIDTH - 120)
    desc:SetJustifyH("LEFT")
    desc:SetText(descText or "")

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -12)
    line:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
    line:SetHeight(1)
    line:SetColorTexture(0.015, 0.014, 0.013, 0.88)
    return check, desc, line
end

function COS_SetOptionStatusHeader(check, titleText, enabled)
    if not check then return end
    enabled = enabled and true or false
    check:SetChecked(enabled)
    if check.Text then
        check.Text:SetText((titleText or "") .. ": " .. (enabled and "Enabled" or "Disabled"))
        if enabled then
            check.Text:SetTextColor(0.1, 1.0, 0.1, 1)
        else
            check.Text:SetTextColor(1.0, 0.15, 0.15, 1)
        end
    end
end


function COS_CreateSmallButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 96, height or 24)
    button:SetText(text or "")
    return button
end
