-- BearMinimum: Disenchant queue control for the Blizzard-native bag utility panel (CS-132).
-- Reuses the established CraftCache Disenchant queue and secure click behavior.
-- No bag scanning occurs while the utility panel is closed.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Controls = BearMinimum.CraftCache.NativeDisenchantControls or {}
BearMinimum.CraftCache.NativeDisenchantControls = Controls

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local BUTTON_WIDTH = 150
local BUTTON_HEIGHT = 24
local KP_HEIGHT = 15
local PREVIEW_HEIGHT = 16
local READINESS_RETRY_SECONDS = 0.75
local panelAttached
local combatRefreshPending = false

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function PlayerHasEnchanting(forceRefresh)
    if type(CCACHE_PlayerHasEnchanting) ~= "function" then return false end
    local ok, value = pcall(CCACHE_PlayerHasEnchanting, forceRefresh == true)
    return ok and value == true
end

local function ReadQueuePreview()
    if type(CCACHE_GetDisenchantQueuePreview) ~= "function" then
        return { count = 0, next = nil, items = {} }
    end
    local ok, preview = pcall(CCACHE_GetDisenchantQueuePreview)
    if not ok or type(preview) ~= "table" then
        return { count = 0, next = nil, items = {} }
    end
    preview.items = type(preview.items) == "table" and preview.items or {}
    preview.count = tonumber(preview.count or #preview.items) or 0
    if preview.count < 0 then preview.count = 0 end
    return preview
end

local function ReadKPText()
    local panelData = BearMinimum.CraftCache.PanelData
    if type(panelData) == "table" and type(panelData.EnchantingKPText) == "function" then
        local ok, text = pcall(panelData.EnchantingKPText)
        if ok and text and text ~= "" then return tostring(text) end
    end
    if type(CCACHE_GetEnchantingKPText) == "function" then
        local ok, text = pcall(CCACHE_GetEnchantingKPText)
        if ok and text and text ~= "" then return tostring(text) end
    end
    return ""
end

local function ItemName(item)
    if type(item) ~= "table" then return "Unknown item" end
    local name = tostring(item.name or "")
    if name == "" and type(item.link) == "string" then
        name = item.link:match("%[(.-)%]") or ""
    end
    if name == "" then
        local itemID = tonumber(item.itemID or 0) or 0
        name = itemID > 0 and ("Item " .. tostring(itemID)) or "Unknown item"
    end
    return name
end

local function Truncate(text, limit)
    text = tostring(text or "")
    limit = tonumber(limit or 28) or 28
    if #text <= limit then return text end
    return text:sub(1, math.max(1, limit - 3)) .. "..."
end

local function AddBorder(button)
    if not button or button.BearMinimumDEBorder then return end
    local pieces = {}

    local top = button:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    top:SetHeight(1)
    pieces[#pieces + 1] = top

    local bottom = button:CreateTexture(nil, "BORDER")
    bottom:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(1)
    pieces[#pieces + 1] = bottom

    local left = button:CreateTexture(nil, "BORDER")
    left:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    left:SetWidth(1)
    pieces[#pieces + 1] = left

    local right = button:CreateTexture(nil, "BORDER")
    right:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    right:SetWidth(1)
    pieces[#pieces + 1] = right

    for _, piece in ipairs(pieces) do
        piece:SetTexture(WHITE_TEXTURE)
        if piece.SetColorTexture then piece:SetColorTexture(0.70, 0.58, 0.18, 0.75) end
    end
    button.BearMinimumDEBorder = pieces
end

local function SetButtonEnabled(button, enabled)
    if not button then return end
    if enabled then
        button:Enable()
        if button.BearMinimumDEBackground and button.BearMinimumDEBackground.SetColorTexture then
            button.BearMinimumDEBackground:SetColorTexture(0.13, 0.10, 0.02, 0.82)
        end
        if button.BearMinimumDELabel then button.BearMinimumDELabel:SetTextColor(1, 0.82, 0, 1) end
    else
        button:Disable()
        if button.BearMinimumDEBackground and button.BearMinimumDEBackground.SetColorTexture then
            button.BearMinimumDEBackground:SetColorTexture(0.08, 0.08, 0.08, 0.55)
        end
        if button.BearMinimumDELabel then button.BearMinimumDELabel:SetTextColor(0.55, 0.55, 0.55, 1) end
    end
end

local function FitControlWidths(panel, controls)
    if not panel or type(controls) ~= "table" then return end
    local nativeBags = BearMinimum.CraftCache.NativeBags
    local content = type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" and nativeBags.GetUtilityContentFrame(panel) or nil
    local width = content and content.GetWidth and tonumber(content:GetWidth() or 0) or 0
    if width <= 0 then width = BUTTON_WIDTH end
    width = math.max(96, math.floor(width + 0.5))
    if controls.button and controls.button.SetWidth then controls.button:SetWidth(width) end
    if controls.kp and controls.kp.SetWidth then controls.kp:SetWidth(width) end
    if controls.preview and controls.preview.SetWidth then controls.preview:SetWidth(width) end
end

local function ReflowAuctionControls(panel)
    if not panel then return end
    local auction = panel.BearMinimumAuctionControls
    local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
    if type(auction) ~= "table" or type(layout) ~= "table" or type(layout.Apply) ~= "function" then return end

    local buyShown = auction.buy and SafeShown(auction.buy) or false
    local sellShown = auction.sell and SafeShown(auction.sell) or false
    local statusText = auction.status and auction.status.GetText and tostring(auction.status:GetText() or "") or ""
    layout.Apply(panel, auction, {
        ahOpen = buyShown or sellShown or statusText ~= "",
        buyCount = buyShown and 1 or 0,
        sellCount = sellShown and 1 or 0,
        statusText = statusText,
    })
end

local function EnsureControls(panel)
    if not panel then return false end
    if panel.BearMinimumDisenchantControls then return true end
    if InCombatLockdown and InCombatLockdown() then return false end

    if panel.EnableMouse then panel:EnableMouse(true) end
    local nativeBags = BearMinimum.CraftCache.NativeBags
    local content = type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" and nativeBags.GetUtilityContentFrame(panel) or panel

    local button = CreateFrame("Button", nil, content, "SecureActionButtonTemplate")
    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
    button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("*macrotext1", "")
    button:RegisterForClicks((GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and "LeftButtonDown" or "LeftButtonUp")
    button:EnableMouse(true)
    button:Hide()

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(button)
    bg:SetTexture(WHITE_TEXTURE)
    if bg.SetColorTexture then bg:SetColorTexture(0.13, 0.10, 0.02, 0.82) end
    button.BearMinimumDEBackground = bg
    AddBorder(button)

    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER", button, "CENTER", 0, 0)
    label:SetText("Disenchant")
    label:SetTextColor(1, 0.82, 0, 1)
    button.BearMinimumDELabel = label

    local kp = CreateFrame("Frame", nil, content)
    kp:SetSize(BUTTON_WIDTH, KP_HEIGHT)
    kp:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -3)
    kp:EnableMouse(false)
    kp:Hide()

    local kpText = kp:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    kpText:SetPoint("LEFT", kp, "LEFT", 2, 0)
    kpText:SetPoint("RIGHT", kp, "RIGHT", -2, 0)
    kpText:SetJustifyH("LEFT")
    kpText:SetWordWrap(false)
    kpText:SetTextColor(0.86, 0.74, 0.42, 1)
    kp.BearMinimumDEText = kpText

    local preview = CreateFrame("Frame", nil, content)
    preview:SetSize(BUTTON_WIDTH, PREVIEW_HEIGHT)
    preview:SetPoint("TOPLEFT", kp, "BOTTOMLEFT", 0, -1)
    preview:EnableMouse(false)
    preview:Hide()

    local previewText = preview:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    previewText:SetPoint("LEFT", preview, "LEFT", 2, 0)
    previewText:SetPoint("RIGHT", preview, "RIGHT", -2, 0)
    previewText:SetJustifyH("LEFT")
    previewText:SetWordWrap(false)
    preview.BearMinimumDEText = previewText

    button:SetScript("PreClick", function(self, mouseButton)
        if type(CCACHE_PreClickDisenchant) == "function" then
            CCACHE_PreClickDisenchant(self, mouseButton)
        end
    end)
    button:SetScript("PostClick", function(self, mouseButton)
        if type(CCACHE_PostClickDisenchant) == "function" then
            CCACHE_PostClickDisenchant(self, mouseButton)
        end
        if mouseButton == "LeftButton" then
            local function refresh()
                if SafeShown(panel) then Controls.Refresh(panel) end
            end
            C_Timer.After(0.70, refresh)
        end
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("BearMinimum Disenchant")
        GameTooltip:AddLine("Disenchants the next item already routed to DE by CraftCache.", 1, 1, 1, true)
        local current = self.BearMinimumDENextItem
        if type(current) == "table" then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Next: " .. ItemName(current), 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    panel.BearMinimumDisenchantControls = {
        button = button,
        kp = kp,
        preview = preview,
    }
    return true
end

local function ScheduleReadinessRetry(panel, controls)
    if not controls or controls.readinessRetryDone or controls.readinessRetryPending then return end
    controls.readinessRetryPending = true

    local function run()
        controls.readinessRetryPending = false
        controls.readinessRetryDone = true
        if SafeShown(panel) then Controls.Refresh(panel, true) end
    end

    C_Timer.After(READINESS_RETRY_SECONDS, run)
end

function Controls.Refresh(panel, forceProfessionRefresh)
    panel = panel or panelAttached or (_G and _G.BearMinimumBagUtilityPanel)
    if not SafeShown(panel) then return end
    if InCombatLockdown and InCombatLockdown() then
        combatRefreshPending = true
        return
    end
    combatRefreshPending = false
    if not EnsureControls(panel) then return end

    local controls = panel.BearMinimumDisenchantControls
    FitControlWidths(panel, controls)
    local hasEnchanting = PlayerHasEnchanting(forceProfessionRefresh)
    local queue = hasEnchanting and ReadQueuePreview() or { count = 0, next = nil, items = {} }
    local count = tonumber(queue.count or 0) or 0
    local visible = count > 0 and type(queue.next) == "table"

    if visible then
        controls.button.BearMinimumDENextItem = queue.next
        controls.button.BearMinimumDELabel:SetText("Disenchant (" .. tostring(count) .. ")")
        local kpText = ReadKPText()
        controls.kp.BearMinimumDEText:SetText(kpText ~= "" and kpText or "Enchanting KP: --/--")
        controls.preview.BearMinimumDEText:SetText(Truncate("Next: " .. ItemName(queue.next), 30))
        SetButtonEnabled(controls.button, not (InCombatLockdown and InCombatLockdown()))
        controls.button:Show()
        controls.kp:Show()
        controls.preview:Show()
        controls.readinessRetryDone = true
        panel.BearMinimumUtilityContentBottom = controls.preview
    else
        controls.button.BearMinimumDENextItem = nil
        controls.button:Hide()
        controls.kp:Hide()
        controls.preview:Hide()
        if panel.BearMinimumUtilityContentBottom == controls.preview or panel.BearMinimumUtilityContentBottom == controls.kp or panel.BearMinimumUtilityContentBottom == controls.button then
            panel.BearMinimumUtilityContentBottom = nil
        end
        ScheduleReadinessRetry(panel, controls)
    end

    ReflowAuctionControls(panel)
end

function Controls.Attach(panel)
    if not panel then return end
    panelAttached = panel
    if not EnsureControls(panel) then return end

    local controls = panel.BearMinimumDisenchantControls
    if not controls.lifecycleHooked and type(panel.HookScript) == "function" then
        panel:HookScript("OnShow", function(shownPanel)
            Controls.Refresh(shownPanel)
        end)
        controls.lifecycleHooked = true
    end

    if SafeShown(panel) then Controls.Refresh(panel) end
end

local function WrapAuctionAttachment()
    local auctionControls = BearMinimum.CraftCache.NativeAuctionControls
    if type(auctionControls) ~= "table" or type(auctionControls.Attach) ~= "function" then return end
    if auctionControls.BearMinimumDisenchantAttachWrapped then return end

    local originalAttach = auctionControls.Attach
    auctionControls.Attach = function(panel)
        originalAttach(panel)
        Controls.Attach(panel)
    end
    auctionControls.BearMinimumDisenchantAttachWrapped = true
end

WrapAuctionAttachment()

local existingPanel = _G and _G.BearMinimumBagUtilityPanel
if existingPanel then Controls.Attach(existingPanel) end

local combatEventFrame = CreateFrame("Frame")
combatEventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatEventFrame:SetScript("OnEvent", function()
    if combatRefreshPending and SafeShown(panelAttached) then
        Controls.Refresh(panelAttached, true)
    end
end)
