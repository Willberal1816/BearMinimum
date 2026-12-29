-- BearMinimum: compact scroll-aware layout for native bag utility controls (CS-132).
-- Visual placement only: no scans, timers, pricing starts, or Blizzard layout hooks.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Layout = BearMinimum.CraftCache.NativeBagAuctionLayout or {}
BearMinimum.CraftCache.NativeBagAuctionLayout = Layout

local MAX_QUEUE_PREVIEW_ROWS = 3
local ROW_HEIGHT = 13
local SECTION_GAP = 4

local function SafeShown(frame)
    return frame and frame.IsShown and frame:IsShown() == true
end

local function FrameHeight(frame, fallback)
    if frame and frame.GetHeight then
        local value = tonumber(frame:GetHeight() or 0) or 0
        if value > 0 then return value end
    end
    return fallback or 0
end

local function PreviewRowCount(preview)
    local lines = preview and preview.tooltipLines
    if type(lines) ~= "table" then return 0 end
    return math.min(#lines, MAX_QUEUE_PREVIEW_ROWS)
end

local function SetPreviewVisible(preview, visible)
    if not preview then return end
    if visible then
        local rows = PreviewRowCount(preview)
        preview:SetHeight(math.max(ROW_HEIGHT, rows * ROW_HEIGHT))
        preview:Show()
    else
        preview:Hide()
    end
end

local function SetSectionVisible(button, skip, preview, visible)
    if button then if visible then button:Show() else button:Hide() end end
    if skip then if visible then skip:Show() else skip:Hide() end end
    SetPreviewVisible(preview, visible)
end

local function ContentFrame(panel)
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.GetUtilityContentFrame) == "function" then
        return nativeBags.GetUtilityContentFrame(panel)
    end
    return panel
end

local function FitSectionWidths(content, controls)
    if not content or type(controls) ~= "table" then return end
    local width = content.GetWidth and tonumber(content:GetWidth() or 0) or 0
    if width <= 0 then return end
    width = math.max(96, math.floor(width + 0.5))
    local skipWidth = math.min(52, math.max(44, math.floor((width * 0.34) + 0.5)))
    local actionWidth = math.max(48, width - SECTION_GAP - skipWidth)

    for _, button in ipairs({ controls.buy, controls.sell }) do
        if button and button.SetWidth then button:SetWidth(actionWidth) end
    end
    for _, button in ipairs({ controls.skipBuy, controls.skipSell }) do
        if button and button.SetWidth then button:SetWidth(skipWidth) end
    end
    for _, preview in ipairs({ controls.buyPreview, controls.sellPreview }) do
        if preview and preview.SetWidth then preview:SetWidth(width) end
    end
end

local function SetStatusGeometry(panel, controls, text)
    local visible = tostring(text or "") ~= ""
    if controls.status then
        controls.status:SetText(tostring(text or ""))
        controls.status:ClearAllPoints()
        controls.status:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -40)
        controls.status:SetPoint("RIGHT", panel, "RIGHT", -14, 0)
        if visible then controls.status:Show() else controls.status:Hide() end
    end
    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityStatusVisible) == "function" then
        nativeBags.SetUtilityStatusVisible(panel, visible)
    end
end

local function RuleControlsHeight(panel, content)
    local rules = panel and panel.BearMinimumRuleControls
    local frame = type(rules) == "table" and rules.frame or nil
    if not SafeShown(frame) then return 0, nil end

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    return FrameHeight(frame, 43), frame
end

local function DisenchantHeight(panel, content, after)
    local de = panel and panel.BearMinimumDisenchantControls
    if type(de) ~= "table" or not SafeShown(de.button) then return 0, after end

    de.button:ClearAllPoints()
    if after and SafeShown(after) then
        de.button:SetPoint("TOPLEFT", after, "BOTTOMLEFT", 0, -SECTION_GAP)
    else
        de.button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    end

    local height = FrameHeight(de.button, 24)
    if SafeShown(de.kp) then height = height + 3 + FrameHeight(de.kp, 15) end
    if SafeShown(de.preview) then height = height + 1 + FrameHeight(de.preview, 16) end
    return height, de.preview or de.kp or de.button
end

local function VendorControlsHeight(panel, content, after)
    local vendor = panel and panel.BearMinimumVendorControls
    local frame = type(vendor) == "table" and vendor.frame or nil
    if not SafeShown(frame) then return 0, after end

    frame:ClearAllPoints()
    if after and SafeShown(after) then
        frame:SetPoint("TOPLEFT", after, "BOTTOMLEFT", 0, -SECTION_GAP)
    else
        frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    end
    return FrameHeight(frame, 39), frame
end

local function AnchorSection(content, button, after)
    if not button then return end
    button:ClearAllPoints()
    if after and SafeShown(after) then
        button:SetPoint("TOPLEFT", after, "BOTTOMLEFT", 0, -SECTION_GAP)
    else
        button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    end
end

local function AnchorSkip(skip, button)
    if not skip or not button then return end
    skip:ClearAllPoints()
    skip:SetPoint("LEFT", button, "RIGHT", 4, 0)
end

local function AnchorPreview(preview, button)
    if not preview or not button then return end
    preview:ClearAllPoints()
    preview:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -SECTION_GAP)
end

function Layout.Apply(panel, controls, state)
    if not panel or type(controls) ~= "table" then return end
    state = type(state) == "table" and state or {}

    if panel.BearMinimumHint and panel.BearMinimumHint.Hide then panel.BearMinimumHint:Hide() end
    if controls.header then controls.header:Hide() end
    SetStatusGeometry(panel, controls, state.statusText)

    local ahOpen = state.ahOpen == true
    local hasBuy = ahOpen and (tonumber(state.buyCount or 0) or 0) > 0
    local hasSell = ahOpen and (tonumber(state.sellCount or 0) or 0) > 0
    SetSectionVisible(controls.buy, controls.skipBuy, controls.buyPreview, hasBuy)
    SetSectionVisible(controls.sell, controls.skipSell, controls.sellPreview, hasSell)

    local content = ContentFrame(panel)
    FitSectionWidths(content, controls)

    local used, previous = RuleControlsHeight(panel, content)

    local deHeight, deBottom = DisenchantHeight(panel, content, previous)
    if deHeight > 0 then
        if used > 0 then used = used + SECTION_GAP end
        used = used + deHeight
        previous = deBottom
    end

    local vendorHeight, vendorBottom = VendorControlsHeight(panel, content, previous)
    if vendorHeight > 0 then
        if used > 0 then used = used + SECTION_GAP end
        used = used + vendorHeight
        previous = vendorBottom
    end

    if hasBuy then
        AnchorSection(content, controls.buy, previous)
        AnchorSkip(controls.skipBuy, controls.buy)
        AnchorPreview(controls.buyPreview, controls.buy)
        if used > 0 then used = used + SECTION_GAP end
        used = used + FrameHeight(controls.buy, 22) + SECTION_GAP + FrameHeight(controls.buyPreview, ROW_HEIGHT)
        previous = controls.buyPreview
    end

    if hasSell then
        AnchorSection(content, controls.sell, previous)
        AnchorSkip(controls.skipSell, controls.sell)
        AnchorPreview(controls.sellPreview, controls.sell)
        if used > 0 then used = used + SECTION_GAP end
        used = used + FrameHeight(controls.sell, 22) + SECTION_GAP + FrameHeight(controls.sellPreview, ROW_HEIGHT)
    end

    local nativeBags = BearMinimum.CraftCache.NativeBags
    if type(nativeBags) == "table" and type(nativeBags.SetUtilityContentHeight) == "function" then
        nativeBags.SetUtilityContentHeight(panel, math.max(1, used + 4))
    end
end
