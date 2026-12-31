-- LiteDiagnostics.lua: ultra-lightweight BearMinimum diagnostics bar (zero OnUpdate).
local ADDON_NAME = ...
local MAX_ERRORS = 20
local MAX_BLOCKED = 25

local errors = {}
local blockedLog = {}
local unreadErrors = 0
local blockedCount = 0
local lastBlocked = nil
local origErrorHandler = nil

local function DiagDB()
    if type(BearMinimumDiagDB) ~= "table" then BearMinimumDiagDB = {} end
    if type(BearMinimumDiagDB.errors) ~= "table" then BearMinimumDiagDB.errors = {} end
    if type(BearMinimumDiagDB.blocked) ~= "table" then BearMinimumDiagDB.blocked = {} end
    if type(BearMinimumDiagDB.blockedCount) ~= "number" then BearMinimumDiagDB.blockedCount = 0 end
    while #BearMinimumDiagDB.errors > MAX_ERRORS do
        table.remove(BearMinimumDiagDB.errors, 1)
    end
    while #BearMinimumDiagDB.blocked > MAX_BLOCKED do
        table.remove(BearMinimumDiagDB.blocked, 1)
    end
    return BearMinimumDiagDB
end

local function SyncFromDiagDB()
    local db = DiagDB()
    errors = db.errors
    blockedLog = db.blocked
    blockedCount = db.blockedCount
    lastBlocked = db.lastBlocked
end

local function Round(v)
    return math.floor((tonumber(v) or 0) + 0.5)
end

local function GetVersion()
    if C_AddOns and type(C_AddOns.GetAddOnMetadata) == "function" then
        local v = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
        if type(v) == "string" and v ~= "" then return v end
    end
    return "?"
end

local function SafeProfilerPct(metric)
    if not (C_AddOnProfiler and C_AddOnProfiler.IsEnabled and C_AddOnProfiler.GetOverallMetric and C_AddOnProfiler.GetApplicationMetric) then
        return nil
    end
    local okEn, en = pcall(C_AddOnProfiler.IsEnabled)
    if not okEn or not en or not metric then return nil end
    local okO, ov = pcall(C_AddOnProfiler.GetOverallMetric, metric)
    local okA, ap = pcall(C_AddOnProfiler.GetApplicationMetric, metric)
    ov = okO and tonumber(ov) or nil
    ap = okA and tonumber(ap) or nil
    if not ov or not ap or ap <= 0 then return nil end
    return (ov / ap) * 100
end

local function IsTaintLogOn()
    if type(GetCVar) ~= "function" then return false end
    local v = tonumber(GetCVar("taintLog") or "0") or 0
    return v >= 1
end

-- Status bar (matches old PerformanceHUD look & ObjectiveTracker anchor)
local bar = CreateFrame("Button", "BearMinimumLiteDiagBar", UIParent)
bar:SetSize(250, 20)
bar:SetFrameStrata("MEDIUM")
bar:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -42, -245)

local bg = bar:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(bar)
bg:SetColorTexture(0.20, 0.16, 0.28, 0.70)

local topLine = bar:CreateTexture(nil, "ARTWORK")
topLine:SetHeight(1)
topLine:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
topLine:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
topLine:SetColorTexture(0.84, 0.65, 0.10, 0.95)

local botLine = bar:CreateTexture(nil, "ARTWORK")
botLine:SetHeight(1)
botLine:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
botLine:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
botLine:SetColorTexture(0.84, 0.65, 0.10, 0.95)

local hl = bar:CreateTexture(nil, "HIGHLIGHT")
hl:SetAllPoints(bar)
hl:SetColorTexture(1, 1, 1, 0.08)

local fpsText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
fpsText:SetPoint("LEFT", bar, "LEFT", 8, 0)

local homeText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
homeText:SetPoint("CENTER", bar, "CENTER", 0, 0)

local worldText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
worldText:SetPoint("RIGHT", bar, "RIGHT", -8, 0)

-- Red alert badge (popup icon)
local badge = CreateFrame("Button", "BearMinimumLiteDiagBadge", bar)
badge:SetSize(18, 18)
badge:SetPoint("RIGHT", bar, "LEFT", -4, 0)
badge:Hide()

local badgeBg = badge:CreateTexture(nil, "BACKGROUND", nil, 0)
badgeBg:SetAllPoints(badge)
badgeBg:SetColorTexture(0.82, 0.10, 0.10, 0.95)

local badgeBorder = badge:CreateTexture(nil, "BACKGROUND", nil, -1)
badgeBorder:SetPoint("TOPLEFT", -1, 1)
badgeBorder:SetPoint("BOTTOMRIGHT", 1, -1)
badgeBorder:SetColorTexture(1.0, 0.72, 0.05, 0.95)

local badgeText = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
badgeText:SetPoint("CENTER", 0, 0)
badgeText:SetText("!")

local badgePulse = badge:CreateAnimationGroup()
badgePulse:SetLooping("BOUNCE")
local badgeAlpha = badgePulse:CreateAnimation("Alpha")
badgeAlpha:SetFromAlpha(1.0)
badgeAlpha:SetToAlpha(0.25)
badgeAlpha:SetDuration(0.6)
badgeAlpha:SetSmoothing("IN_OUT")

-- Compact popup panel
local panel = CreateFrame("Frame", "BearMinimumLiteDiagPanel", UIParent, "BasicFrameTemplateWithInset")
panel:SetSize(258, 136)
panel:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -2)
panel:SetFrameStrata("DIALOG")
panel:Hide()
if panel.TitleText then
    panel.TitleText:SetText("BearMinimum")
end

local verText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
verText:SetPoint("TOP", panel, "TOP", 0, -32)
verText:SetText(GetVersion())

local cText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cText:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -54)
cText:SetText("C: --")

local aText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
aText:SetPoint("TOP", panel, "TOP", 0, -54)
aText:SetText("A: --")

local pText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pText:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -54)
pText:SetText("P: --")

local function ShowCpuBreakdownTooltip(owner)
    if not (GameTooltip and C_AddOnProfiler and C_AddOnProfiler.IsEnabled) then return end
    local okEn, en = pcall(C_AddOnProfiler.IsEnabled)
    if not (okEn and en) then return end
    local m = Enum and Enum.AddOnProfilerMetric
    local getAddOn = C_AddOnProfiler.GetAddOnMetric
    local getApp = C_AddOnProfiler.GetApplicationMetric
    local getCount = (C_AddOns and C_AddOns.GetNumAddOns) or _G.GetNumAddOns
    local getInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    if not (m and getAddOn and getApp and getCount and getInfo and isLoaded) then return end

    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("AddOn CPU Breakdown (Top 3)", 1, 0.82, 0)

    local function AddMetric(label, metric, fmt)
        local okA, app = pcall(getApp, metric)
        local denom = (okA and type(app) == "number" and app > 0) and app or nil
        if not denom then return end
        local list = {}
        local n = getCount() or 0
        for i = 1, n do
            local name = getInfo(i)
            if name and isLoaded(name) then
                local okV, val = pcall(getAddOn, name, metric)
                if okV and type(val) == "number" and val > 0 then
                    list[#list + 1] = { name = name, pct = (val / denom) * 100, ms = val }
                end
            end
        end
        table.sort(list, function(x, y) return x.pct > y.pct end)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(label, 0.9, 0.9, 0.9)
        if #list == 0 then
            GameTooltip:AddLine("  (none)", 0.6, 0.6, 0.6)
        else
            for i = 1, math.min(3, #list) do
                local item = list[i]
                local r, g, b = 0.85, 0.85, 0.85
                if item.name == "BearMinimum" then r, g, b = 0.35, 1.0, 0.35 end
                GameTooltip:AddDoubleLine("  " .. item.name, string.format(fmt .. " (%.1f ms)", item.pct, item.ms), r, g, b, r, g, b)
            end
        end
    end

    AddMetric("Recent (C):", m.RecentAverageTime, "%.1f%%")
    AddMetric("Average (A):", m.SessionAverageTime, "%.1f%%")
    AddMetric("Peak spike (P):", m.PeakTime, "%.0f%%")
    GameTooltip:Show()
end

local cpuHover = CreateFrame("Frame", nil, cText:GetParent())
cpuHover:SetPoint("TOPLEFT", cText, "TOPLEFT", -4, 4)
cpuHover:SetPoint("BOTTOMRIGHT", pText, "BOTTOMRIGHT", 4, -4)
cpuHover:EnableMouse(true)
cpuHover:SetScript("OnEnter", ShowCpuBreakdownTooltip)
cpuHover:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

local taintStatus = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
taintStatus:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -74)
taintStatus:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -74)
taintStatus:SetJustifyH("CENTER")
taintStatus:SetText("")

local taintBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
taintBtn:SetSize(140, 20)
taintBtn:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 10, 34)
taintBtn:SetText("Enable taintLog (2)")
taintBtn:Hide()

local reloadBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
reloadBtn:SetSize(228, 22)
reloadBtn:SetPoint("BOTTOM", panel, "BOTTOM", 0, 12)
reloadBtn:SetText("Reload UI")
reloadBtn:SetScript("OnClick", function() ReloadUI() end)

-- Lightweight copy window for Lua errors & taint status
local errWin = CreateFrame("Frame", "BearMinimumLiteDiagErrors", UIParent)
errWin:SetSize(480, 280)
errWin:SetPoint("CENTER")
errWin:SetFrameStrata("FULLSCREEN_DIALOG")
errWin:SetMovable(true)
errWin:EnableMouse(true)
errWin:RegisterForDrag("LeftButton")
errWin:SetScript("OnDragStart", errWin.StartMoving)
errWin:SetScript("OnDragStop", errWin.StopMovingOrSizing)
errWin:Hide()

local eBg = errWin:CreateTexture(nil, "BACKGROUND", nil, 0)
eBg:SetAllPoints(errWin)
eBg:SetColorTexture(0.03, 0.03, 0.04, 0.97)

local eBorder = errWin:CreateTexture(nil, "BACKGROUND", nil, -1)
eBorder:SetPoint("TOPLEFT", -1, 1)
eBorder:SetPoint("BOTTOMRIGHT", 1, -1)
eBorder:SetColorTexture(0.82, 0.12, 0.12, 0.95)

local eTitle = errWin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
eTitle:SetPoint("TOPLEFT", 12, -10)
eTitle:SetText("BearMinimum Errors (Ctrl+A, Ctrl+C)")

local eClose = CreateFrame("Button", nil, errWin, "UIPanelCloseButton")
eClose:SetPoint("TOPRIGHT", -2, -2)

local scroll = CreateFrame("ScrollFrame", nil, errWin, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 12, -34)
scroll:SetPoint("BOTTOMRIGHT", -32, 42)

local editBox = CreateFrame("EditBox", nil, scroll)
editBox:SetMultiLine(true)
editBox:SetAutoFocus(false)
editBox:SetFontObject(GameFontHighlightSmall)
editBox:SetWidth(426)
editBox:SetScript("OnEscapePressed", function() errWin:Hide() end)
scroll:SetScrollChild(editBox)

local eTaintBtn = CreateFrame("Button", nil, errWin, "UIPanelButtonTemplate")
eTaintBtn:SetSize(145, 22)
eTaintBtn:SetPoint("BOTTOMLEFT", 12, 10)
eTaintBtn:SetText("Enable taintLog (2)")

local eClearBtn = CreateFrame("Button", nil, errWin, "UIPanelButtonTemplate")
eClearBtn:SetSize(75, 22)
eClearBtn:SetPoint("BOTTOMRIGHT", -12, 10)
eClearBtn:SetText("Clear")

local function RefreshBadge()
    local total = unreadErrors + (blockedCount > 0 and 1 or 0)
    if total > 0 then
        badgeText:SetText(unreadErrors > 0 and tostring(math.min(99, unreadErrors)) or "!")
        badge:Show()
        if not badgePulse:IsPlaying() then badgePulse:Play() end
    else
        if badgePulse:IsPlaying() then badgePulse:Stop() end
        badge:SetAlpha(1)
        badge:Hide()
    end
end

local lastTaintKey
local function RefreshTaintUI()
    local taintOn = IsTaintLogOn()
    local key = tostring(blockedCount) .. ":" .. (taintOn and "1" or "0")
    if key == lastTaintKey then return end
    lastTaintKey = key
    if blockedCount == 0 then
        panel:SetHeight(136)
        taintStatus:SetText("")
        taintBtn:Hide()
        eTaintBtn:Hide()
        return
    end
    if taintOn then
        panel:SetHeight(154)
        taintStatus:SetText(string.format("Blocked x%d (taintLog ON)", blockedCount))
        taintStatus:SetTextColor(1.0, 0.82, 0.10)
        taintBtn:Hide()
        eTaintBtn:Hide()
    else
        panel:SetHeight(172)
        taintStatus:SetText(string.format("Blocked x%d: taintLog OFF", blockedCount))
        taintStatus:SetTextColor(1.0, 0.25, 0.25)
        taintBtn:Show()
        eTaintBtn:Show()
    end
end

local function EnableTaintLog()
    if type(SetCVar) == "function" then
        pcall(SetCVar, "taintLog", "2")
    end
    RefreshTaintUI()
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00BearMinimum:|r taintLog set to 2. Reload or restart WoW so Logs\\taint.log starts recording.")
    end
end

taintBtn:SetScript("OnClick", EnableTaintLog)
eTaintBtn:SetScript("OnClick", EnableTaintLog)

local function SafeDiagText(v)
    if v == nil then return "" end
    if (issecretvalue and issecretvalue(v)) or (canaccessvalue and not canaccessvalue(v)) then
        return "<secret value>"
    end
    local ok, s = pcall(tostring, v)
    if not ok then return "<unprintable>" end
    if (issecretvalue and issecretvalue(s)) or (canaccessvalue and not canaccessvalue(s)) then
        return "<secret value>"
    end
    return s
end

local function BuildErrorText()
    local out = {}
    out[#out + 1] = string.format("BearMinimum %s | Lua Errors: %d | Action Blocked: %d | taintLog: %s",
        GetVersion(), #errors, blockedCount, IsTaintLogOn() and "ON" or "OFF")
    if blockedCount > 0 and lastBlocked then
        out[#out + 1] = "Last blocked: " .. SafeDiagText(lastBlocked)
        if not IsTaintLogOn() then
            out[#out + 1] = "ACTION NEEDED: Click 'Enable taintLog (2)', reload/restart WoW, then check Logs\\taint.log."
        else
            out[#out + 1] = "Note: taintLog is ON — check _retail_\\Logs\\taint.log after /reload or exiting WoW."
        end
    end
    out[#out + 1] = ""
    for i = #errors, 1, -1 do
        local e = errors[i]
        out[#out + 1] = string.format("[%d] (x%d) %s\n%s\n", i, e.count, SafeDiagText(e.msg), SafeDiagText(e.stack))
    end
    return table.concat(out, "\n")
end

local function OpenErrors()
    unreadErrors = 0
    RefreshBadge()
    RefreshTaintUI()
    editBox:SetText(BuildErrorText())
    errWin:Show()
    editBox:SetFocus()
    editBox:HighlightText()
end

eClearBtn:SetScript("OnClick", function()
    local db = DiagDB()
    wipe(db.errors)
    wipe(db.blocked)
    db.blockedCount = 0
    db.lastBlocked = nil
    errors = db.errors
    blockedLog = db.blocked
    unreadErrors = 0
    blockedCount = 0
    lastBlocked = nil
    RefreshBadge()
    RefreshTaintUI()
    editBox:SetText("")
end)

badge:SetScript("OnClick", OpenErrors)
badge:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(string.format("Errors: %d | Blocked: %d (click to copy)", #errors, blockedCount))
    GameTooltip:Show()
end)
badge:SetScript("OnLeave", function() GameTooltip:Hide() end)

bar:SetScript("OnClick", function()
    if panel:IsShown() then panel:Hide() else panel:Show() end
end)

local function AnchorBar()
    local tracker = _G.ObjectiveTrackerFrame or _G.ObjectiveTracker or _G.WatchFrame
    if tracker and tracker.GetObjectType then
        local w = math.floor(tonumber(tracker:GetWidth()) or 250)
        if w < 240 then w = 240 elseif w > 300 then w = 300 end
        bar:ClearAllPoints()
        bar:SetWidth(w)
        bar:SetPoint("BOTTOMLEFT", tracker, "TOPLEFT", 0, -1)
    else
        bar:ClearAllPoints()
        bar:SetWidth(250)
        bar:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -42, -245)
    end
    panel:SetWidth(bar:GetWidth())
    reloadBtn:SetWidth(bar:GetWidth() - 20)
end

local function Tick()
    local fps = Round(type(GetFramerate) == "function" and GetFramerate() or 0)
    local h, w = 0, 0
    if type(GetNetStats) == "function" then
        local _, _, lh, lw = GetNetStats()
        h, w = Round(lh), Round(lw)
    end
    fpsText:SetText(string.format("FPS %d", fps))
    homeText:SetText(string.format("H %d ms", h))
    worldText:SetText(string.format("W %d ms", w))

    if fps >= 55 then fpsText:SetTextColor(0.12, 1.0, 0.0)
    elseif fps >= 40 then fpsText:SetTextColor(1.0, 0.82, 0.0)
    else fpsText:SetTextColor(1.0, 0.25, 0.25) end

    if h <= 75 then homeText:SetTextColor(0.12, 1.0, 0.0)
    elseif h <= 150 then homeText:SetTextColor(1.0, 0.82, 0.0)
    else homeText:SetTextColor(1.0, 0.25, 0.25) end

    if w <= 75 then worldText:SetTextColor(0.12, 1.0, 0.0)
    elseif w <= 150 then worldText:SetTextColor(1.0, 0.82, 0.0)
    else worldText:SetTextColor(1.0, 0.25, 0.25) end

    if panel:IsShown() then
        local m = Enum and Enum.AddOnProfilerMetric
        local c = m and SafeProfilerPct(m.RecentAverageTime)
        local a = m and SafeProfilerPct(m.SessionAverageTime)
        local p = m and SafeProfilerPct(m.PeakTime)
        cText:SetText(c and string.format("C: %.1f%%", c) or "C: --")
        aText:SetText(a and string.format("A: %.0f%%", a) or "A: --")
        pText:SetText(p and string.format("P: %.0f%%", p) or "P: --")
        local taintKey = tostring(#errors) .. ":" .. tostring(blockedCount) .. ":1"
        if panel._lastTickTaintKey ~= taintKey then
            panel._lastTickTaintKey = taintKey
            RefreshTaintUI()
        end
    else
        panel._lastTickTaintKey = nil
    end
end

-- Capture & suppress Lua error popups cleanly
local function CaptureError(msg)
    local db = DiagDB()
    errors = db.errors
    msg = SafeDiagText(msg or "unknown error")
    local stack = SafeDiagText(debugstack and debugstack(3, 40, 0) or "")
    for _, e in ipairs(errors) do
        if e.msg == msg then
            e.count = (e.count or 1) + 1
            e.t = time and time() or 0
            unreadErrors = unreadErrors + 1
            RefreshBadge()
            return
        end
    end
    if #errors >= MAX_ERRORS then table.remove(errors, 1) end
    errors[#errors + 1] = { msg = msg, stack = stack, count = 1, t = time and time() or 0 }
    unreadErrors = unreadErrors + 1
    RefreshBadge()
end

local inErrorHandler = false
if type(geterrorhandler) == "function" and type(seterrorhandler) == "function" then
    origErrorHandler = geterrorhandler()
    seterrorhandler(function(msg)
        if inErrorHandler then return end
        inErrorHandler = true
        pcall(CaptureError, msg)
        inErrorHandler = false
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ADDON_ACTION_BLOCKED")
ev:RegisterEvent("ADDON_ACTION_FORBIDDEN")
ev:SetScript("OnEvent", function(_, event, addon, fn)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local db = DiagDB()
        blockedLog = db.blocked
        blockedCount = (db.blockedCount or 0) + 1
        db.blockedCount = blockedCount
        local combat = (InCombatLockdown and InCombatLockdown()) and "in combat" or "out of combat"
        local fnStr = SafeDiagText(fn)
        local entry = string.format("%s | %s | %s (%s)", event, SafeDiagText(addon), fnStr, combat)
        if fnStr == "UNKNOWN()" or fnStr == "UNKNOWN" then
            local ok, stack = pcall(debugstack, 2, 25, 0)
            if ok and type(stack) == "string" and stack ~= "" then
                entry = entry .. "\nStack:\n" .. SafeDiagText(stack):gsub("\n+$", "")
            end
        end
        lastBlocked = entry
        db.lastBlocked = entry
        if #blockedLog >= MAX_BLOCKED then table.remove(blockedLog, 1) end
        blockedLog[#blockedLog + 1] = { text = entry, t = time and time() or 0 }
        RefreshBadge()
        if panel:IsShown() then RefreshTaintUI() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        if event == "PLAYER_LOGIN" then
            SyncFromDiagDB()
            RefreshBadge()
            RefreshTaintUI()
        end
        if event == "PLAYER_ENTERING_WORLD" and not (addon or fn) then return end
        verText:SetText(GetVersion())
        AnchorBar()
        Tick()
    end
end)

local diagTicker = nil
local function ShouldTickDiag()
    return (bar and bar:IsShown()) or (panel and panel:IsShown())
end
local function StopDiagTicker()
    if diagTicker then diagTicker:Cancel(); diagTicker = nil end
end
local function StartDiagTicker()
    if diagTicker or not ShouldTickDiag() then return end
    diagTicker = C_Timer.NewTicker(2.0, function()
        if not ShouldTickDiag() then
            StopDiagTicker()
            return
        end
        Tick()
    end)
end
bar:HookScript("OnShow", StartDiagTicker)
bar:HookScript("OnHide", function() if not ShouldTickDiag() then StopDiagTicker() end end)
panel:HookScript("OnShow", StartDiagTicker)
panel:HookScript("OnHide", function() if not ShouldTickDiag() then StopDiagTicker() end end)
StartDiagTicker()


_G["BINDING_NAME_BEARMINIMUM_TOGGLE_DIAGNOSTICS"] = "Toggle Diagnostics Panel"
function BearMinimumLiteDiag_Toggle()
    if panel:IsShown() then panel:Hide() else panel:Show() end
end
