-- BearMinimum Focus nameplate healthbar presentation.
-- The Blizzard health fill stays a normal solid StatusBar texture; non-Solid choices
-- are BearMinimum-owned repeating accents clipped to the live fill region.

BearMinimum = BearMinimum or {}
BearMinimum.Nameplates = BearMinimum.Nameplates or {}

local Nameplates = BearMinimum.Nameplates
local Engine = Nameplates.Engine
if not (Engine and Engine.functions and type(Engine.functions.ApplyNameplateFocusHealthbarTexture) == "function") then
    return
end

local SOLID_TEXTURE = "Interface\\Buttons\\WHITE8x8"
local MAX_MOTIFS = 36
local VALID_STYLES = {
    SOLID = true,
    SLASH = true,
    DOUBLE_SLASH = true,
    CHEVRON = true,
    SEGMENTED = true,
}
local LEGACY_STYLE_MAP = {
    [SOLID_TEXTURE] = "SOLID",
    ["Interface\\TargetingFrame\\UI-StatusBar"] = "SOLID",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarSlash.tga"] = "SLASH",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarDoubleSlash.tga"] = "DOUBLE_SLASH",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarChevron.tga"] = "CHEVRON",
    ["Interface\\AddOns\\BearMinimum\\BearMinimum\\Nameplates\\Art\\FocusBarSegmented.tga"] = "SEGMENTED",
}

local originalApply = Engine.functions.ApplyNameplateFocusHealthbarTexture
local overlays = setmetatable({}, { __mode = "k" })

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function IsNameplateUnit(unit)
    return type(unit) == "string" and not IsSecret(unit) and unit:match("^nameplate%d+$") ~= nil
end

local function GetHealthBar(unitFrame)
    if type(unitFrame) ~= "table" or IsSecret(unitFrame) then return nil end
    local healthBar = unitFrame.healthBar or unitFrame.HealthBar
    if healthBar and type(healthBar.GetStatusBarTexture) == "function" then return healthBar end
    return nil
end

local function HideOverlay(healthBar)
    local overlay = overlays[healthBar]
    if overlay then overlay:Hide() end
end

local function NewLine(parent)
    if type(parent.CreateLine) ~= "function" then return nil end
    local line = parent:CreateLine(nil, "OVERLAY")
    line:SetThickness(1.2)
    line:SetColorTexture(0.02, 0.02, 0.02, 0.38)
    return line
end

local function NewMotif(parent)
    local motif = CreateFrame("Frame", nil, parent)
    motif:EnableMouse(false)
    motif.lines = { NewLine(motif), NewLine(motif) }
    motif:Hide()
    return motif
end

local function EnsureOverlay(healthBar)
    local overlay = overlays[healthBar]
    if overlay then return overlay end

    local fill = healthBar:GetStatusBarTexture()
    if not fill then return nil end

    overlay = CreateFrame("Frame", nil, healthBar)
    overlay:EnableMouse(false)
    overlay:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
    overlay:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
    if type(overlay.SetClipsChildren) == "function" then overlay:SetClipsChildren(true) end
    if type(healthBar.GetFrameLevel) == "function" then
        overlay:SetFrameLevel((healthBar:GetFrameLevel() or 0) + 5)
    end

    overlay.motifs = {}
    for index = 1, MAX_MOTIFS do
        overlay.motifs[index] = NewMotif(overlay)
    end

    overlays[healthBar] = overlay
    return overlay
end

local function ClearLine(line)
    if not line then return end
    line:ClearAllPoints()
    line:Hide()
end

local function ClearMotifs(overlay)
    if not overlay or not overlay.motifs then return end
    for _, motif in ipairs(overlay.motifs) do
        motif:ClearAllPoints()
        motif:Hide()
        for _, line in ipairs(motif.lines or {}) do ClearLine(line) end
    end
end

local function SetLine(line, startPoint, startX, startY, endPoint, endX, endY, thickness, alpha)
    if not line then return end
    line:ClearAllPoints()
    line:SetThickness(thickness or 1.2)
    line:SetColorTexture(0.02, 0.02, 0.02, alpha or 0.38)
    line:SetStartPoint(startPoint, line:GetParent(), startX, startY)
    line:SetEndPoint(endPoint, line:GetParent(), endX, endY)
    line:Show()
end

local function PlaceMotif(overlay, index, width)
    local motif = overlay.motifs and overlay.motifs[index]
    if not motif then return nil end
    motif:ClearAllPoints()
    motif:SetPoint("TOPLEFT", overlay, "TOPLEFT", (index - 1) * width, 0)
    motif:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", (index - 1) * width, 0)
    motif:SetWidth(width)
    motif:Show()
    return motif
end

local function ApplySlash(overlay)
    local spacing = 16
    for index = 1, MAX_MOTIFS do
        local motif = PlaceMotif(overlay, index, spacing)
        SetLine(motif and motif.lines[1], "BOTTOMLEFT", 2, 1, "TOPLEFT", 8, -1, 1.15, 0.34)
    end
end

local function ApplyDoubleSlash(overlay)
    local spacing = 22
    for index = 1, MAX_MOTIFS do
        local motif = PlaceMotif(overlay, index, spacing)
        SetLine(motif and motif.lines[1], "BOTTOMLEFT", 2, 1, "TOPLEFT", 8, -1, 1.1, 0.35)
        SetLine(motif and motif.lines[2], "BOTTOMLEFT", 7, 1, "TOPLEFT", 13, -1, 1.1, 0.35)
    end
end

local function ApplyChevron(overlay)
    local spacing = 22
    for index = 1, MAX_MOTIFS do
        local motif = PlaceMotif(overlay, index, spacing)
        SetLine(motif and motif.lines[1], "TOPLEFT", 3, -1, "LEFT", 12, 0, 1.1, 0.34)
        SetLine(motif and motif.lines[2], "LEFT", 12, 0, "BOTTOMLEFT", 3, 1, 1.1, 0.34)
    end
end

local function ApplySegmented(overlay)
    local spacing = 18
    for index = 1, MAX_MOTIFS do
        local motif = PlaceMotif(overlay, index, spacing)
        SetLine(motif and motif.lines[1], "TOPLEFT", spacing - 1, -1, "BOTTOMLEFT", spacing - 1, 1, 1.05, 0.30)
    end
end

local function ApplyOverlay(healthBar, style)
    if style == "SOLID" then
        HideOverlay(healthBar)
        return
    end

    local overlay = EnsureOverlay(healthBar)
    if not overlay then return end

    local fill = healthBar:GetStatusBarTexture()
    if fill then
        overlay:ClearAllPoints()
        overlay:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
        overlay:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
    end

    ClearMotifs(overlay)
    if style == "SLASH" then
        ApplySlash(overlay)
    elseif style == "DOUBLE_SLASH" then
        ApplyDoubleSlash(overlay)
    elseif style == "CHEVRON" then
        ApplyChevron(overlay)
    elseif style == "SEGMENTED" then
        ApplySegmented(overlay)
    end
    overlay:Show()
end

Engine.functions.ApplyNameplateFocusHealthbarTexture = function(unitFrame, unit)
    local db = Nameplates.GetDB and Nameplates.GetDB() or nil
    local savedStyle = db and db.nameplateFocusHealthbarTexture or "SOLID"
    local style = LEGACY_STYLE_MAP[savedStyle] or savedStyle
    if not VALID_STYLES[style] then style = "SOLID" end

    -- Reuse the established engine's exact focus/default capture and restoration path,
    -- but feed it only the plain solid StatusBar media. Decorative identity is owned
    -- entirely by the clipped repeating overlay below.
    if db then db.nameplateFocusHealthbarTexture = SOLID_TEXTURE end
    local ok, err = pcall(originalApply, unitFrame, unit)
    if db then db.nameplateFocusHealthbarTexture = savedStyle end
    if not ok then error(err) end

    local healthBar = GetHealthBar(unitFrame)
    if not healthBar then return end

    local isFocus = Nameplates.IsEnabled and Nameplates.IsEnabled()
        and IsNameplateUnit(unit)
        and type(UnitIsUnit) == "function"
        and UnitIsUnit(unit, "focus") == true

    if not isFocus then
        HideOverlay(healthBar)
        return
    end

    ApplyOverlay(healthBar, style)
end

-- Existing engine refresh/event paths resolve this function dynamically, so all
-- current Focus lifecycle coverage automatically uses the layered presentation.
