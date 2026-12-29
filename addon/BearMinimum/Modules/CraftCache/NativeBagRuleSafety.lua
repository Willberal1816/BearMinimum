-- BearMinimum: native-bag rule safety and BANK markers (CS-132 / CS-148).
-- Blizzard owns normal bag-item clicks and protected item-use behavior. BearMinimum does
-- not replace or invoke Blizzard item-button click handlers from addon code. BANK marker
-- presentation consumes NativeBagPresentation's single authoritative visible-item pass.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Safety = BearMinimum.CraftCache.NativeBagRuleSafety or {}
BearMinimum.CraftCache.NativeBagRuleSafety = Safety

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local BANK_COLOR = { 0.10, 0.46, 1.00, 1.00 }

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function EnsureBankMarker(button)
    if not button then return nil end
    if button.BearMinimumBankMarkerOverlay then return button.BearMinimumBankMarkerOverlay end
    if InCombat() then return nil end

    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:EnableMouse(false)
    if overlay.SetClipsChildren then overlay:SetClipsChildren(true) end
    if overlay.SetFrameLevel and button.GetFrameLevel then
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 13)
    end

    local marker = overlay:CreateTexture(nil, "OVERLAY")
    marker:SetTexture(WHITE_TEXTURE)
    marker:SetSize(16, 16)
    marker:SetPoint("CENTER", overlay, "TOPLEFT", 0, 0)
    if marker.SetRotation then marker:SetRotation(math.rad(45)) end
    if marker.SetColorTexture then
        marker:SetColorTexture(BANK_COLOR[1], BANK_COLOR[2], BANK_COLOR[3], BANK_COLOR[4])
    else
        marker:SetVertexColor(BANK_COLOR[1], BANK_COLOR[2], BANK_COLOR[3], BANK_COLOR[4])
    end

    overlay.Marker = marker
    overlay:Hide()
    button.BearMinimumBankMarkerOverlay = overlay
    return overlay
end

local function DecorateBankMarker(button, item)
    if not button then return end
    local show = type(item) == "table" and item.BearMinimumAction == "warband"
    local overlay = button.BearMinimumBankMarkerOverlay
    if show and not overlay then overlay = EnsureBankMarker(button) end
    if not overlay then return end
    if show then overlay:Show() else overlay:Hide() end
end

Safety.DecorateBankMarker = DecorateBankMarker

local nativeBags = BearMinimum.CraftCache.NativeBags
if type(nativeBags) == "table" and type(nativeBags.RegisterItemDecorator) == "function" then
    nativeBags.RegisterItemDecorator("bank", DecorateBankMarker)
end
