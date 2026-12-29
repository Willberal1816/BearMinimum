-- BearMinimum: CS-132 Banking/Gold migration for the Blizzard-native bag utility shell.
-- Reuses the existing CraftCache Ledger/gold backend while Blizzard keeps ownership of
-- bag, bank, money-frame, and normal item interactions. Native gold frames are observed
-- only through post-hooks; no Blizzard OnClick handler is replaced.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeBankControls or {}
BearMinimum.CraftCache.NativeBankControls = Controls

local SECTION_GAP = 4
local BANK_FRAME_HEIGHT = 128
local panelAttached
local layoutWrapped = false
local auctionAttachWrapped = false
local refreshPending = false
local combatRefreshPending = false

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

local function CombinedBag()
    return _G and _G.ContainerFrameCombinedBags or nil
end

local function ReagentBagID()
    if REAGENTBAG_CONTAINER ~= nil then return REAGENTBAG_CONTAINER end
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag ~= nil then return Enum.BagIndex.ReagentBag end
    return 5
end

local function UtilityAnchorVisible()
    local combined = CombinedBag()
    if not SafeShown(combined) then return false end
    if type(ContainerFrameUtil_EnumerateContainerFrames) ~= "function" then return true end

    local reagentID = ReagentBagID()
    for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
        if frame ~= combined and SafeShown(frame) then
            if type(frame.MatchesBagID) == "function" then
                local ok, matches = pcall(frame.MatchesBagID, frame, reagentID)
                if ok and matches == true then return true end
            end
            if frame.GetID then
                local ok, id = pcall(frame.GetID, frame)
                if ok and id == reagentID then return true end
            end
        end
    end
    return false
end

local function BankUtilityContextActive()
    return BankOpen() and UtilityAnchorVisible()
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

local function LedgerPreview()
    if type(CCACHE_GetLedgerPreview) ~= "function" then return nil end
    local ok, preview = pcall(CCACHE_GetLedgerPreview)
    return ok and type(preview) == "table" and preview or nil
end

local function SetButtonTooltip(button, title, body)
    if not button then return end
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title or "BearMinimum")
        if body and body ~= "" then GameTooltip:AddLine(body, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function SetButtonEnabled(button, enabled)
    if not button then return end
    if enabled then button:Enable() else button:Disable() end
end

local function RequestRefresh(delay)
    if refreshPending then return end
    refreshPending = true
    local function run()
        refreshPending = false
        Controls.Refresh()
    end
    C_Timer.After(tonumber(delay or 0) or 0, run)
end

local function EnsureControls(panel)
    if not panel then return false end
    if panel.BearMinimumBankControls then return true end
    if InCombat() then return false end

    if panel.EnableMouse then panel:EnableMouse(true) end
    local content = NativeContent(panel)
    if not content then return false end

    local frame = CreateFrame("Frame", nil, content)
    frame:SetSize(150, BANK_FRAME_HEIGHT)
    frame:EnableMouse(false)
    frame:Hide()

    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -1)
    header:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    header:SetJustifyH("LEFT")
    header:SetText("Banking")

    local summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -3)
    summary:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    summary:SetJustifyH("LEFT")
    summary:SetJustifyV("TOP")
    summary:SetWordWrap(false)
    summary:SetText("")

    local targetLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    targetLabel:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -5)
    targetLabel:SetText("Target")

    local target = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    target:SetAutoFocus(false)
    target:SetSize(78, 20)
    target:SetPoint("LEFT", targetLabel, "RIGHT", 5, 0)
    target:SetMaxLetters(18)

    local save = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    save:SetSize(42, 20)
    save:SetPoint("LEFT", target, "RIGHT", 4, 0)
    save:SetText("Save")
    SetButtonTooltip(save, "Save Gold Target", "Sets the character gold amount BearMinimum Ledger should keep. When a bank opens, the existing Ledger automation can deposit excess gold to or withdraw missing gold from the Warband Bank.")

    local balance = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    balance:SetHeight(22)
    balance:SetPoint("TOPLEFT", targetLabel, "BOTTOMLEFT", 0, -5)
    balance:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    balance:SetText("Balance Ledger")
    SetButtonTooltip(balance, "Balance Ledger", "Balances current character gold to the saved target using the Warband Bank. Blizzard's bank APIs remain the transfer owner.")

    local status = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    status:SetPoint("TOPLEFT", balance, "BOTTOMLEFT", 2, -4)
    status:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    status:SetJustifyH("LEFT")
    status:SetJustifyV("TOP")
    status:SetWordWrap(true)
    status:SetText("")

    frame.header = header
    frame.summary = summary
    frame.target = target
    frame.save = save
    frame.balance = balance
    frame.status = status
    frame.lastActionStatus = nil

    local function saveTarget()
        if type(CCACHE_SetLedgerTargetFromText) ~= "function" then
            frame.lastActionStatus = "Ledger target storage is unavailable."
            RequestRefresh(0)
            return
        end
        local ok, result, message = pcall(CCACHE_SetLedgerTargetFromText, target:GetText() or "")
        if not ok then
            frame.lastActionStatus = "Could not save the Ledger target."
        elseif result == true then
            frame.lastActionStatus = "Gold target saved."
            target:ClearFocus()
        else
            frame.lastActionStatus = tostring(message or "Enter a valid gold target such as 30000g.")
        end
        RequestRefresh(0)
    end

    save:SetScript("OnClick", saveTarget)
    target:SetScript("OnEnterPressed", saveTarget)
    target:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    balance:SetScript("OnClick", function()
        if type(CCACHE_BalanceLedger) ~= "function" then
            frame.lastActionStatus = "Ledger balancing is unavailable."
        else
            local ok, result, message = pcall(CCACHE_BalanceLedger)
            if not ok then
                frame.lastActionStatus = "Ledger transfer failed."
            else
                frame.lastActionStatus = tostring(message or (result == true and "Ledger balanced." or "Ledger is not ready to balance."))
            end
        end
        RequestRefresh(0.20)
    end)

    panel.BearMinimumBankControls = { frame = frame }
    return true
end

local function InstallPanelHideGuard(panel)
    if not panel or panel.BearMinimumBankHideGuard then return end
    if type(panel.Hide) ~= "function" then return end

    panel.BearMinimumBankHideGuard = true
    panel.BearMinimumBankOriginalHide = panel.Hide
    panel.Hide = function(self, ...)
        if BankUtilityContextActive() then return end
        return self.BearMinimumBankOriginalHide(self, ...)
    end
end

local function HideDisenchantSurfaces(panel)
    if not panel or InCombat() then return end
    local de = panel.BearMinimumDisenchantControls
    if type(de) == "table" then
        if de.button then de.button:Hide() end
        if de.kp then de.kp:Hide() end
        if de.preview then de.preview:Hide() end
    end
    if panel.BearMinimumDisenchantMarkButton then panel.BearMinimumDisenchantMarkButton:Hide() end
end

local function RestoreDisenchantSurfaces(panel)
    if not panel or InCombat() then return end
    local de = BearMinimum.CraftCache.NativeDisenchantControls
    if type(de) == "table" and type(de.Refresh) == "function" then
        pcall(de.Refresh, panel, true)
    end
    local ux = BearMinimum.CraftCache.NativeBagRuleUX
    if type(ux) == "table" and type(ux.RefreshToolbar) == "function" then
        pcall(ux.RefreshToolbar)
    end
end

local function AuctionState(panel)
    local auction = panel and panel.BearMinimumAuctionControls
    if type(auction) ~= "table" then
        return { ahOpen = false, buyCount = 0, sellCount = 0, statusText = "" }
    end
    local buyShown = auction.buy and SafeShown(auction.buy) or false
    local sellShown = auction.sell and SafeShown(auction.sell) or false
    local statusText = auction.status and auction.status.GetText and tostring(auction.status:GetText() or "") or ""
    return {
        ahOpen = buyShown or sellShown or statusText ~= "",
        buyCount = buyShown and 1 or 0,
        sellCount = sellShown and 1 or 0,
        statusText = statusText,
    }
end

local function Reflow(panel)
    if not panel then return end
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    local auction = panel.BearMinimumAuctionControls
    if type(layout) ~= "table" or type(layout.Apply) ~= "function" or type(auction) ~= "table" then return end
    layout.Apply(panel, auction, AuctionState(panel))
end

local function RuleFrame(panel)
    local rules = panel and panel.BearMinimumRuleControls
    local frame = type(rules) == "table" and rules.frame or nil
    return SafeShown(frame) and frame or nil
end

local function LayoutBankFrame(panel)
    if not panel or InCombat() then return end
    local controls = panel.BearMinimumBankControls
    local frame = type(controls) == "table" and controls.frame or nil
    if not SafeShown(frame) then return end
    local content = NativeContent(panel)
    if not content then return end

    local width = tonumber(content.GetWidth and content:GetWidth() or 0) or 0
    if width > 0 then frame:SetWidth(math.max(96, math.floor(width + 0.5))) end

    local previous = RuleFrame(panel)
    frame:ClearAllPoints()
    if previous then
        frame:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -SECTION_GAP)
    else
        frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    end

    local used = BANK_FRAME_HEIGHT
    if previous then
        used = (tonumber(previous.GetHeight and previous:GetHeight() or 43) or 43) + SECTION_GAP + BANK_FRAME_HEIGHT
    end
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityContentHeight) == "function" then
        nativeBags.SetUtilityContentHeight(panel, used + 4)
    end
end

local function InstallLayoutWrapper()
    if layoutWrapped then return end
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local originalApply = layout.Apply
    layout.Apply = function(panel, controls, state)
        if BankOpen() and not InCombat() then HideDisenchantSurfaces(panel) end
        originalApply(panel, controls, state)
        if BankOpen() and not InCombat() then
            HideDisenchantSurfaces(panel)
            LayoutBankFrame(panel)
        end
    end
    layoutWrapped = true
end

local function RefreshBankFrame(panel)
    if not panel or not EnsureControls(panel) then return end
    local controls = panel.BearMinimumBankControls
    local frame = controls and controls.frame
    if not frame then return end

    if not BankOpen() then
        frame:Hide()
        frame.lastActionStatus = nil
        RestoreDisenchantSurfaces(panel)
        Reflow(panel)
        return
    end

    HideDisenchantSurfaces(panel)
    local summary = GoldSummary()
    local preview = LedgerPreview()
    local currentMoney = summary and summary.current and tonumber(summary.current.money or 0) or (GetMoney and GetMoney() or 0)
    local totalMoney = summary and tonumber(summary.total or 0) or currentMoney
    local warbandKnown = summary and summary.hasWarband == true
    local warbandMoney = summary and tonumber(summary.warband or 0) or 0

    frame.summary:SetText(
        "Total: " .. MoneyText(totalMoney)
        .. "\nCurrent: " .. MoneyText(currentMoney)
        .. "\nWarband: " .. (warbandKnown and MoneyText(warbandMoney) or "not tracked yet")
    )

    if not frame.target:HasFocus() and type(CCACHE_GetLedgerTargetInputText) == "function" then
        local ok, text = pcall(CCACHE_GetLedgerTargetInputText)
        if ok then frame.target:SetText(tostring(text or "")) end
    end

    local balanceText = preview and tostring(preview.balanceText or "Balance Ledger") or "Balance Ledger"
    frame.balance:SetText(balanceText)
    SetButtonEnabled(frame.balance, preview and preview.balanceEnabled == true)
    frame.status:SetText(tostring(frame.lastActionStatus or (preview and preview.balanceStatus) or "Set a target to enable Ledger balancing."))

    frame:Show()
    if BankUtilityContextActive() and not SafeShown(panel) then panel:Show() end
    Reflow(panel)
end

function Controls.Refresh(panel)
    panel = panel or panelAttached or UtilityPanel()
    if not panel then return end
    if InCombat() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false
    InstallPanelHideGuard(panel)
    RefreshBankFrame(panel)
end

function Controls.Attach(panel)
    if not panel then return end
    panelAttached = panel
    InstallPanelHideGuard(panel)
    EnsureControls(panel)

    local bank = panel.BearMinimumBankControls
    if bank and not bank.lifecycleHooked and type(panel.HookScript) == "function" then
        panel:HookScript("OnShow", function(shownPanel) Controls.Refresh(shownPanel) end)
        bank.lifecycleHooked = true
    end

    Controls.Refresh(panel)
end

local function WrapAuctionAttachment()
    if auctionAttachWrapped then return end
    local auction = BearMinimum.CraftCache.NativeAuctionControls
    if type(auction) ~= "table" or type(auction.Attach) ~= "function" then return end
    local originalAttach = auction.Attach
    auction.Attach = function(panel, ...)
        local result = originalAttach(panel, ...)
        Controls.Attach(panel)
        return result
    end
    auctionAttachWrapped = true
end

local function ShowNativeGoldTooltip(owner)
    if type(CCACHE_ShowGoldTooltip) ~= "function" or not owner then return end
    pcall(CCACHE_ShowGoldTooltip, owner)
    if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == owner then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Other characters use their last recorded gold values.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end
end

local function HookMoneyFrame(frame)
    if not frame then return end
    for _, button in ipairs({ frame.GoldButton, frame.SilverButton, frame.CopperButton }) do
        if button and type(button.HookScript) == "function" and not button.BearMinimumGoldSummaryHook then
            button.BearMinimumGoldSummaryHook = true
            button:HookScript("OnEnter", function(self) ShowNativeGoldTooltip(self) end)
            button:HookScript("OnLeave", function()
                if GameTooltip then GameTooltip:Hide() end
            end)
        end
    end
end

local function InstallNativeGoldHooks()
    local combined = CombinedBag()
    HookMoneyFrame(combined and combined.MoneyFrame)

    local backpack = _G and _G.ContainerFrame1
    HookMoneyFrame(backpack and backpack.MoneyFrame)

    local bankFrame = _G and _G.BankFrame
    local bankPanel = bankFrame and bankFrame.BankPanel
    local bankMoneyFrame = bankPanel and bankPanel.MoneyFrame
    HookMoneyFrame(bankMoneyFrame and bankMoneyFrame.MoneyDisplay)
end

local function RefreshPresentation()
    InstallLayoutWrapper()
    WrapAuctionAttachment()
    InstallNativeGoldHooks()
    local panel = UtilityPanel()
    if panel then Controls.Attach(panel) end
end

RefreshPresentation()
RequestRefresh(0)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BANKFRAME_OPENED")
eventFrame:RegisterEvent("BANKFRAME_CLOSED")
eventFrame:RegisterEvent("PLAYER_MONEY")
eventFrame:RegisterEvent("ACCOUNT_MONEY")
eventFrame:RegisterEvent("BANK_TABS_CHANGED")
eventFrame:RegisterEvent("PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, eventName, addonName)
    if eventName == "ADDON_LOADED" and addonName ~= "BearMinimum" and addonName ~= "Blizzard_UIPanels_Game" then return end

    RefreshPresentation()
    if eventName == "PLAYER_REGEN_ENABLED" then
        if combatRefreshPending then RequestRefresh(0) end
        return
    end

    if eventName == "BANKFRAME_OPENED" or eventName == "BANKFRAME_CLOSED" then
        if type(CCACHE_RefreshNativeBagPresentation) == "function" then pcall(CCACHE_RefreshNativeBagPresentation) end
        RequestRefresh(eventName == "BANKFRAME_OPENED" and 0.05 or 0)
    elseif eventName == "PLAYER_MONEY" or eventName == "ACCOUNT_MONEY" or eventName == "BANK_TABS_CHANGED" or eventName == "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" then
        if BankOpen() then RequestRefresh(0.10) end
    else
        RequestRefresh(0)
    end
end)
