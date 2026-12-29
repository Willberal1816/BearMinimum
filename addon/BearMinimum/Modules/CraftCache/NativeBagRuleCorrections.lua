-- BearMinimum: bounded CS-132 SELL presentation correction for Blizzard-native bags.
-- Every explicitly SELL-marked item receives the green SELL marker, including
-- delete-workflow items. CS-148 routes marker presentation through the single
-- NativeBagPresentation visible-item traversal/data builder.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Corrections = BearMinimum.CraftCache.NativeBagRuleCorrections or {}
BearMinimum.CraftCache.NativeBagRuleCorrections = Corrections

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local SELL_R, SELL_G, SELL_B, SELL_A = 0.12, 0.86, 0.22, 1.00

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function EnsureSellMarker(button)
    if not button then return nil end
    if button.BearMinimumExplicitSellMarker then return button.BearMinimumExplicitSellMarker end
    if InCombat() then return nil end

    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:EnableMouse(false)
    if overlay.SetClipsChildren then overlay:SetClipsChildren(true) end
    if overlay.SetFrameLevel and button.GetFrameLevel then
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 14)
    end

    local marker = overlay:CreateTexture(nil, "OVERLAY")
    marker:SetTexture(WHITE_TEXTURE)
    marker:SetSize(16, 16)
    marker:SetPoint("CENTER", overlay, "BOTTOMLEFT", 0, 0)
    if marker.SetRotation then marker:SetRotation(math.rad(45)) end
    if marker.SetColorTexture then
        marker:SetColorTexture(SELL_R, SELL_G, SELL_B, SELL_A)
    else
        marker:SetVertexColor(SELL_R, SELL_G, SELL_B, SELL_A)
    end

    overlay.Marker = marker
    overlay:Hide()
    button.BearMinimumExplicitSellMarker = overlay
    return overlay
end

local function DecorateSellMarker(button, item)
    if not button then return end
    local show = type(item) == "table"
        and item.BearMinimumAction == "sell"
        and item.BearMinimumProtected ~= true
    local overlay = button.BearMinimumExplicitSellMarker
    if show and not overlay then overlay = EnsureSellMarker(button) end
    if not overlay then return end
    if show then overlay:Show() else overlay:Hide() end
end

Corrections.DecorateSellMarker = DecorateSellMarker

local nativeBags = BearMinimum.CraftCache.NativeBags
if type(nativeBags) == "table" and type(nativeBags.RegisterItemDecorator) == "function" then
    nativeBags.RegisterItemDecorator("explicit-sell", DecorateSellMarker)
end

-- Compatibility surface retained for callers that explicitly request SELL marker refresh.
-- The actual work is owned by the central presentation pass.
function CCACHE_RefreshExplicitSellMarkers()
    if type(CCACHE_RefreshNativeBagPresentation) == "function" then
        return CCACHE_RefreshNativeBagPresentation()
    end
end
