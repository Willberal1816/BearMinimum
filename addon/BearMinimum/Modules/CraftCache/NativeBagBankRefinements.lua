-- BearMinimum: bounded CS-132 Banking/Gold presentation refinement.
-- Keeps the verified 2.0.54 banking backend and native money-frame hooks, removes
-- duplicate tracked-currency rows from the aggregate gold tooltip, and makes the
-- bank-open utility shell exclusively mirror the established CraftCache money control:
-- one gold input, one Set Target / Deposit / Withdraw selector, and one Confirm action.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeBankControls or {}
BearMinimum.CraftCache.NativeBankControls = Controls

local BANK_FRAME_HEIGHT = 168
local CONTROL_GAP = 4
local INPUT_EDGE_INSET = 6
local panelAttached
local layoutWrapped = false
local ruleUXWrapped = false

local BANK_ACTIONS = {
    { key = "target", label = "Set Target" },
    { key = "deposit", label = "Deposit" },
    { key = "withdraw", label = "Withdraw" },
}

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function BankOpen()
    if type(CCACHE_IsBankOpen) ~= "function" then return false end
    local ok, open = pcall(CCACHE_IsBankOpen)
    return ok and open == true
end

local function UtilityPanel()
    return _G and _G.BearMinimumBagUtilityPanel or nil
end

local function NativeContent(panel)
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" then
        return nativeBags.GetUtilityContentFrame(panel)
    end
    return panel
end

local function MoneyText(copper)
    if type(CCACHE_FormatMoney) == "function" then
        local ok, text = pcall(CCACHE_FormatMoney, copper or 0)
        if ok and text then return tostring(text) end
    end
    copper = math.max(0, math.floor(tonumber(copper or 0) or 0))
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local coins = copper % 100
    if gold > 0 then return tostring(gold) .. "g " .. tostring(silver) .. "s " .. tostring(coins) .. "c" end
    if silver > 0 then return tostring(silver) .. "s " .. tostring(coins) .. "c" end
    return tostring(coins) .. "c"
end

local function GoldSummary()
    if type(CCACHE_GetGoldSummary) ~= "function" then return nil end
    local ok, summary = pcall(CCACHE_GetGoldSummary)
    return ok and type(summary) == "table" and summary or nil
end

local function AddGoldTooltipLine(label, value, known, r, g, b)
    if not GameTooltip then return end
    if known == false then
        GameTooltip:AddDoubleLine(label, "not tracked yet", r or 1, g or 0.82, b or 0, 0.7, 0.7, 0.7)
    else
        GameTooltip:AddDoubleLine(label, MoneyText(value or 0), r or 1, g or 0.82, b or 0, 1, 1, 1)
    end
end

-- Native bag/bank money hooks already call this public CraftCache tooltip function.
-- Keep the established aggregate-gold content but intentionally omit tracked currencies,
-- which Blizzard already renders directly beneath the bag money display.
function CCACHE_ShowGoldTooltip(owner)
    if not (GameTooltip and owner) then return end
    local summary = GoldSummary()
    if type(summary) ~= "table" then return end

    GameTooltip:SetOwner(owner, "ANCHOR_TOPRIGHT")
    GameTooltip:SetText("BearMinimum Gold", 1, 0.82, 0)
    AddGoldTooltipLine("Total Gold", summary.total, true, 1, 0.82, 0)
    AddGoldTooltipLine("Warband Bank", summary.warband, summary.hasWarband, 0.8, 0.9, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Toons", 1, 0.82, 0)
    for _, record in ipairs(summary.characters or {}) do
        local label = tostring(record.name or "Unknown") .. " - " .. tostring(record.realm or "")
        if record.key == summary.currentKey then label = label .. "  (current)" end
        local current = record.key == summary.currentKey
        AddGoldTooltipLine(
            label,
            record.money or 0,
            record.money ~= nil,
            current and 0.55 or 0.9,
            current and 1 or 0.9,
            current and 0.55 or 0.9
        )
    end
    GameTooltip:AddLine("Type /csgold to manage tracked characters.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function ActionLabel(key)
    key = tostring(key or "target")
    for _, action in ipairs(BANK_ACTIONS) do
        if action.key == key then return action.label end
    end
    return "Set Target"
end

local function NormalizeAction(key)
    key = tostring(key or "target")
    if key ~= "target" and key ~= "deposit" and key ~= "withdraw" then return "target" end
    return key
end

local function SetSelectorText(frame)
    if not frame or not frame.selector then return end
    local label = ActionLabel(frame.action)
    if frame.selector.BearMinimumUIDropDown and UIDropDownMenu_SetText then
        UIDropDownMenu_SetText(frame.selector, label)
    elseif frame.selector.SetText then
        frame.selector:SetText(label .. "  \226\150\190")
    end
end

local function PrintActionResult(ok, message)
    if CCACHE_Print then
        CCACHE_Print(message or (ok and "Bank gold action complete." or "Bank gold action failed."))
    end
    if BearMinimum_OrderScout_RefreshGoldTracker then
        pcall(BearMinimum_OrderScout_RefreshGoldTracker)
    end
end

local function RunMoneyAction(input, frame)
    if not frame then return end
    local action = NormalizeAction(frame.action)
    local amount = input and input.GetCopper and input:GetCopper() or 0
    local ok, message = false, "Bank gold action is unavailable."

    if action == "target" then
        if type(CCACHE_SetLedgerTargetFromText) == "function" then
            local callOK, result, detail = pcall(CCACHE_SetLedgerTargetFromText, tostring(amount or 0) .. "c")
            if callOK then
                ok, message = result == true, detail
            else
                ok, message = false, "Could not set the Ledger target."
            end
        end
        if ok then
            if input and input.SetCopper then input:SetCopper(0) end
            message = "Ledger target set."
            if BankOpen() and type(CCACHE_BalanceLedger) == "function" then
                local callOK, balanceOK, balanceMessage = pcall(CCACHE_BalanceLedger)
                if callOK then
                    message = balanceMessage or (balanceOK and "Ledger balanced." or message)
                end
            end
        end
    elseif action == "deposit" and type(CCACHE_DepositWarbandBankMoney) == "function" then
        local callOK, result, detail = pcall(CCACHE_DepositWarbandBankMoney, amount)
        if callOK then
            ok, message = result == true, detail
        else
            ok, message = false, "Warband Bank deposit failed."
        end
        if ok and input and input.SetCopper then input:SetCopper(0) end
    elseif action == "withdraw" and type(CCACHE_WithdrawWarbandBankMoney) == "function" then
        local callOK, result, detail = pcall(CCACHE_WithdrawWarbandBankMoney, amount)
        if callOK then
            ok, message = result == true, detail
        else
            ok, message = false, "Warband Bank withdrawal failed."
        end
        if ok and input and input.SetCopper then input:SetCopper(0) end
    end

    PrintActionResult(ok, message)
    local function refresh()
        if type(Controls.Refresh) == "function" then Controls.Refresh(panelAttached or UtilityPanel()) end
    end
    C_Timer.After(0.12, refresh)
end

local function CreateActionSelector(frame)
    if UIDropDownMenu_Initialize and UIDropDownMenu_SetWidth and UIDropDownMenu_SetText and UIDropDownMenu_AddButton then
        local dropdown = CreateFrame("Frame", nil, frame, "UIDropDownMenuTemplate")
        dropdown.BearMinimumUIDropDown = true
        UIDropDownMenu_Initialize(dropdown, function(_, level)
            if level ~= 1 then return end
            for _, action in ipairs(BANK_ACTIONS) do
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                info.text = action.label
                info.checked = NormalizeAction(frame.action) == action.key
                info.func = function()
                    frame.action = action.key
                    SetSelectorText(frame)
                    if CloseDropDownMenus then CloseDropDownMenus() end
                end
                UIDropDownMenu_AddButton(info, level)
            end
        end)
        frame.selector = dropdown
        SetSelectorText(frame)
        return dropdown
    end

    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetHeight(22)
    button:SetScript("OnClick", function()
        local current = NormalizeAction(frame.action)
        frame.action = current == "target" and "deposit" or (current == "deposit" and "withdraw" or "target")
        SetSelectorText(frame)
    end)
    frame.selector = button
    SetSelectorText(frame)
    return button
end

local function CreateRecapRow(frame, index, labelText)
    local row = CreateFrame("Frame", nil, frame)
    row:SetHeight(15)
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -20 - ((index - 1) * 15))
    row:SetPoint("RIGHT", frame, "RIGHT", -2, 0)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", row, "LEFT", 0, 0)
    label:SetText(labelText)

    local value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    value:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    value:SetPoint("LEFT", label, "RIGHT", 8, 0)
    value:SetJustifyH("RIGHT")
    value:SetWordWrap(false)
    value:SetText("--")

    return { frame = row, label = label, value = value }
end

local function EnsureRefinedFrame(panel)
    if not panel then return nil end
    if panel.BearMinimumBankRefinementFrame then return panel.BearMinimumBankRefinementFrame end
    if InCombat() then return nil end

    local content = NativeContent(panel)
    if not content then return nil end
    if panel.EnableMouse then panel:EnableMouse(true) end

    local frame = CreateFrame("Frame", nil, content)
    frame:SetSize(150, BANK_FRAME_HEIGHT)
    frame:EnableMouse(true)
    frame:Hide()
    frame.action = "target"

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -1)
    header:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    header:SetJustifyH("LEFT")
    header:SetText("Banking")
    frame.header = header

    frame.rows = {
        CreateRecapRow(frame, 1, "Total Gold"),
        CreateRecapRow(frame, 2, "Warband"),
        CreateRecapRow(frame, 3, "Other Toons"),
        CreateRecapRow(frame, 4, "Target"),
    }

    local ui = BearMinimum.CraftCache.UI
    local input
    if type(ui) == "table" and type(ui.CreateGoldOnlyInput) == "function" then
        input = ui.CreateGoldOnlyInput(frame, 0, function(self)
            RunMoneyAction(self:GetParent(), frame)
        end, 120)
    else
        input = CreateFrame("Frame", nil, frame)
        input:SetSize(120, 24)
        local box = CreateFrame("EditBox", nil, input, "InputBoxTemplate")
        box:SetPoint("LEFT", input, "LEFT", 0, 0)
        box:SetSize(100, 22)
        box:SetAutoFocus(false)
        if box.SetNumeric then box:SetNumeric(true) end
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        input.goldBox = box
        input.GetCopper = function(self) return (tonumber(self.goldBox:GetText() or 0) or 0) * 10000 end
        input.SetCopper = function(self, copper)
            local gold = math.floor(math.max(0, tonumber(copper or 0) or 0) / 10000)
            self.goldBox:SetText(gold > 0 and tostring(gold) or "")
        end
        box:SetScript("OnEnterPressed", function(self)
            RunMoneyAction(input, frame)
            self:ClearFocus()
        end)
    end
    input:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -84)
    if input.goldBox then
        input.goldBox:ClearAllPoints()
        input.goldBox:SetPoint("LEFT", input, "LEFT", INPUT_EDGE_INSET, 0)
    end
    frame.input = input

    local selector = CreateActionSelector(frame)
    selector:SetPoint("TOPLEFT", input, "BOTTOMLEFT", selector.BearMinimumUIDropDown and -16 or 0, -2)

    local confirm = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    confirm:SetHeight(22)
    confirm:SetText("Confirm")
    confirm:SetPoint("TOPLEFT", selector, "BOTTOMLEFT", selector.BearMinimumUIDropDown and 16 or 0, selector.BearMinimumUIDropDown and 2 or -CONTROL_GAP)
    confirm:SetScript("OnClick", function() RunMoneyAction(frame.input, frame) end)
    frame.confirm = confirm

    panel.BearMinimumBankRefinementFrame = frame
    return frame
end

local function HideControl(control)
    if control and control.Hide then control:Hide() end
end

local function HideNonBankSurfaces(panel)
    if not panel or InCombat() then return end

    local oldBank = panel.BearMinimumBankControls
    if type(oldBank) == "table" then HideControl(oldBank.frame) end

    local de = panel.BearMinimumDisenchantControls
    if type(de) == "table" then
        HideControl(de.button)
        HideControl(de.kp)
        HideControl(de.preview)
    end
    HideControl(panel.BearMinimumDisenchantMarkButton)

    local auction = panel.BearMinimumAuctionControls
    if type(auction) == "table" then
        for _, key in ipairs({ "header", "status", "buy", "skipBuy", "buyPreview", "sell", "skipSell", "sellPreview" }) do
            HideControl(auction[key])
        end
    end

    local vendor = panel.BearMinimumVendorControls
    if type(vendor) == "table" then HideControl(vendor.frame) end

    local rules = panel.BearMinimumRuleControls
    if type(rules) == "table" then HideControl(rules.frame) end

    HideControl(panel.BearMinimumCheckPricesButton)
    HideControl(panel.BearMinimumHint)
    panel.BearMinimumUtilityContentBottom = nil

    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityStatusVisible) == "function" then
        nativeBags.SetUtilityStatusVisible(panel, false)
    end
end

local function UpdateRecap(frame)
    if not frame then return end
    local summary = GoldSummary() or {}
    local currentKey = summary.currentKey
    local total = tonumber(summary.total or 0) or 0
    local warband = tonumber(summary.warband or 0) or 0
    local otherToons = 0

    for _, record in ipairs(type(summary.characters) == "table" and summary.characters or {}) do
        if type(record) == "table" and tostring(record.key or "") ~= tostring(currentKey or "") then
            otherToons = otherToons + (tonumber(record.money or 0) or 0)
        end
    end

    local target = type(CCACHE_GetLedgerTargetCopper) == "function" and CCACHE_GetLedgerTargetCopper() or nil
    local values = {
        MoneyText(total),
        summary.hasWarband == true and MoneyText(warband) or "--",
        MoneyText(otherToons),
        target and MoneyText(target) or "--",
    }

    for index, row in ipairs(frame.rows or {}) do
        if row.value then row.value:SetText(values[index] or "--") end
    end
    SetSelectorText(frame)
end

local function LayoutRefinedFrame(panel, frame)
    if not panel or not frame or InCombat() then return end
    local content = NativeContent(panel)
    if not content then return end

    local width = tonumber(content.GetWidth and content:GetWidth() or 0) or 0
    if width <= 0 then width = 150 end
    width = math.max(96, math.floor(width + 0.5))

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    frame:SetWidth(width)

    if frame.input then
        frame.input:SetWidth(width)
        if frame.input.goldBox and frame.input.goldBox.SetWidth then
            local iconAllowance = frame.input.goldBox.CraftCacheMoneyIcon and 14 or 0
            frame.input.goldBox:SetWidth(math.max(60, width - (INPUT_EDGE_INSET * 2) - iconAllowance))
        end
    end

    if frame.selector then
        if frame.selector.BearMinimumUIDropDown and UIDropDownMenu_SetWidth then
            frame.selector:SetWidth(width + 32)
            UIDropDownMenu_SetWidth(frame.selector, math.max(60, width - 36))
        elseif frame.selector.SetWidth then
            frame.selector:SetWidth(width)
        end
    end
    if frame.confirm then frame.confirm:SetWidth(width) end

    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityContentHeight) == "function" then
        nativeBags.SetUtilityContentHeight(panel, BANK_FRAME_HEIGHT + 4)
    end
end

local function ShowExclusiveBank(panel)
    if not panel or InCombat() then return end
    local frame = EnsureRefinedFrame(panel)
    if not frame then return end

    HideNonBankSurfaces(panel)
    UpdateRecap(frame)
    LayoutRefinedFrame(panel, frame)
    frame:Show()

    local combined = _G and _G.ContainerFrameCombinedBags
    if SafeShown(combined) and not SafeShown(panel) then panel:Show() end
end

local originalRefresh = Controls.Refresh
Controls.Refresh = function(panel, ...)
    panel = panel or panelAttached or UtilityPanel()
    if panel then panelAttached = panel end

    if BankOpen() and not InCombat() then
        ShowExclusiveBank(panel)
        return
    end

    if panel and panel.BearMinimumBankRefinementFrame then
        panel.BearMinimumBankRefinementFrame:Hide()
    end
    if type(originalRefresh) == "function" then
        return originalRefresh(panel, ...)
    end
end

local function InstallLayoutWrapper()
    if layoutWrapped then return end
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local priorApply = layout.Apply
    layout.Apply = function(panel, controls, state)
        if BankOpen() and not InCombat() then
            ShowExclusiveBank(panel)
            return
        end
        return priorApply(panel, controls, state)
    end
    layoutWrapped = true
end

local function InstallRuleUXWrapper()
    if ruleUXWrapped then return end
    local ux = BearMinimum.CraftCache.NativeBagRuleUX
    if type(ux) ~= "table" or type(ux.RefreshToolbar) ~= "function" then return end

    local priorRefresh = ux.RefreshToolbar
    ux.RefreshToolbar = function(...)
        local result = priorRefresh(...)
        if BankOpen() and not InCombat() then
            local panel = panelAttached or UtilityPanel()
            HideNonBankSurfaces(panel)
            local frame = panel and panel.BearMinimumBankRefinementFrame
            if frame then frame:Show() end
        end
        return result
    end
    ruleUXWrapped = true
end

InstallLayoutWrapper()
InstallRuleUXWrapper()

local existingPanel = UtilityPanel()
if existingPanel then
    panelAttached = existingPanel
    Controls.Refresh(existingPanel)
end
