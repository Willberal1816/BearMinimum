-- BearMinimum Messages durable transcript owner.
-- One visible row renderer owns the center transcript; the legacy ScrollingMessageFrame
-- remains hidden and has no click/hyperlink ownership.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local MIN_ROW_HEIGHT = 16
local transcript
local rows = {}

local Trim = BM_Trim

local function CleanName(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("^%[", ""):gsub("%]$", "")
    return Trim(text)
end

local function NormalizeClassToken(token)
    if COS_NormalizePlayerClassToken then return COS_NormalizePlayerClassToken(token) end
    token = Trim(token):upper():gsub("%s+", "")
    return token ~= "" and token or nil
end

local function ClassColorEscape(token)
    token = NormalizeClassToken(token)
    local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local color = token and colors and colors[token]
    if not color then return "|cffffd100" end
    return string.format("|cff%02x%02x%02x",
        math.floor(((color.r or 1) * 255) + 0.5),
        math.floor(((color.g or 1) * 255) + 0.5),
        math.floor(((color.b or 1) * 255) + 0.5))
end

local function SetChatFont(target)
    if not target then return end
    local source = DEFAULT_CHAT_FRAME
    if source and source.GetFont and target.SetFont then
        local font, size, flags = source:GetFont()
        if font and size then target:SetFont(font, size, flags or ""); return end
    end
    if ChatFontNormal and target.SetFontObject then target:SetFontObject(ChatFontNormal) end
end

local function FormatTimestamp(timestamp)
    timestamp = tonumber(timestamp) or 0
    return timestamp > 0 and date and date("%H:%M", timestamp) or ""
end

local function PlayerIdentity()
    local name, realm
    if UnitFullName then name, realm = UnitFullName("player") end
    if Trim(name) == "" and UnitName then name = UnitName("player") end
    if Trim(realm) == "" and GetNormalizedRealmName then realm = GetNormalizedRealmName() end
    if Trim(realm) == "" and GetRealmName then realm = GetRealmName() end
    name = CleanName(name); realm = Trim(realm):gsub("%s+", "")
    if name ~= "" and realm ~= "" and not name:find("-", 1, true) then name = name .. "-" .. realm end
    local classToken
    if UnitClass then local _, token = UnitClass("player"); classToken = token end
    return name ~= "" and name or "You", { name = name, classToken = classToken }
end

local function ResolveFriend(name, record)
    if record and COS_GetFriendContactRecordForCustomerRecord then
        local found = COS_GetFriendContactRecordForCustomerRecord(record)
        if found then return found end
    end
    return COS_GetFriendContactRecordByName and COS_GetFriendContactRecordByName(name) or nil
end

local function ResolveIncomingIdentity(customerName, customerRecord, event)
    local name = ""
    if COS_GetCustomerActionPlayerName then name = CleanName(COS_GetCustomerActionPlayerName(customerName, customerRecord, event)) end
    if name == "" and customerRecord and customerRecord.source == "bnet" and COS_GetBNetGameFullName then
        name = CleanName(COS_GetBNetGameFullName(customerRecord, event))
    end
    if name == "" then name = CleanName(event and (event.senderName or event.bnetFullName) or "") end
    if name == "" then name = CleanName(customerRecord and (customerRecord.activeToon or customerRecord.name) or customerName) end
    if name == "" then name = CleanName(customerName) end

    local classRecord = ResolveFriend(name, customerRecord) or customerRecord
    local token = NormalizeClassToken(event and (event.senderClass or event.bnetClass))
        or NormalizeClassToken(classRecord and (classRecord.classToken or classRecord.lastSenderClass or classRecord.bnetClass))
        or NormalizeClassToken(customerRecord and (customerRecord.classToken or customerRecord.lastSenderClass or customerRecord.bnetClass))
    if not token and COS_GetCachedPlayerClass then token = NormalizeClassToken(COS_GetCachedPlayerClass(name)) end
    return name ~= "" and name or "Unknown", classRecord or customerRecord, token
end

local function NormalizeHistoryChannel(value)
    return Trim(value):lower():gsub("%s+", " ")
end

local function IsPublicLeadContext(event)
    if type(event) ~= "table" or event.type ~= "lead" then return false end
    local channel = NormalizeHistoryChannel(event.channel)
    if channel == "whisper" or channel == "bnet whisper" then return false end
    if event.conversationType == "character" or event.conversationType == "bnet" then return false end
    if event.replyTransport == "character" or event.replyTransport == "bnet" then return false end
    return true
end

local function EnsureTranscript(shell)
    local pane = shell and shell.BearMinimumChatPane
    if not pane then return nil end
    if transcript and transcript.ParentPane == pane then return transcript end

    local frame = CreateFrame("ScrollFrame", "BearMinimumWhispersTranscript", pane)
    frame:SetAllPoints(pane)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(math.max(500, (pane:GetFrameLevel() or 1) + 3))
    frame:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    content:SetSize(1, 1)
    frame:SetScrollChild(content)

    local bar = CreateFrame("Frame", "BearMinimumWhispersTranscriptScrollBar", pane, "MinimalScrollBar")
    bar:SetFrameStrata("HIGH")
    bar:SetPoint("TOPLEFT", pane, "TOPRIGHT", 4, -3)
    bar:SetPoint("BOTTOMLEFT", pane, "BOTTOMRIGHT", 4, 2)

    frame:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        local current = self:GetVerticalScroll() or 0
        self:SetVerticalScroll(math.max(0, math.min(range, current - (delta * 30))))
    end)

    transcript = { Frame = frame, Content = content, ScrollBar = bar, ParentPane = pane }
    pane.BearMinimumWhispersTranscript = frame
    frame.Content = content
    frame.ScrollBar = bar
    if pane.MessageFrame then pane.MessageFrame:Hide() end
    if pane.ScrollBar then pane.ScrollBar:Hide() end
    return transcript
end

local function ConfigureHyperlinks(row)
    if row.BearMinimumMessagesHyperlinks then return end
    row.BearMinimumMessagesHyperlinks = true
    row:EnableMouse(true)
    if row.SetHyperlinksEnabled then row:SetHyperlinksEnabled(true) end
    row:SetScript("OnHyperlinkClick", function(self, link, text, button)
        -- Censored rows use the dedicated consent/report buttons below.
        if type(link) == "string" and link:match("^censoredmessage:") then return end
        if SetItemRef then SetItemRef(link, text, button, self) end
    end)
    row:SetScript("OnHyperlinkEnter", function(self, link)
        if not (GameTooltip and GameTooltip.SetOwner and GameTooltip.SetHyperlink) then return end
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        if pcall(GameTooltip.SetHyperlink, GameTooltip, tostring(link or "")) then GameTooltip:Show() end
    end)
    row:SetScript("OnHyperlinkLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function AcquireRow(index, parent)
    local row = rows[index]
    if row then row:SetParent(parent); row:Show(); return row end
    row = CreateFrame("Frame", nil, parent)
    row:SetHeight(MIN_ROW_HEIGHT)
    ConfigureHyperlinks(row)

    local message = row:CreateFontString(nil, "ARTWORK")
    message:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    message:SetJustifyH("LEFT"); message:SetJustifyV("TOP"); message:SetWordWrap(true); SetChatFont(message)
    row.Message = message

    local measure = row:CreateFontString(nil, "ARTWORK")
    measure:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    measure:SetJustifyH("LEFT"); measure:SetJustifyV("TOP"); measure:SetWordWrap(true); measure:SetAlpha(0); SetChatFont(measure)
    row.Measure = measure

    local widthMeasure = row:CreateFontString(nil, "ARTWORK")
    widthMeasure:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0); widthMeasure:SetWordWrap(false); widthMeasure:SetAlpha(0); SetChatFont(widthMeasure)
    row.WidthMeasure = widthMeasure

    local button = CreateFrame("Button", nil, row)
    button:RegisterForClicks("AnyUp"); button:EnableMouse(true); button:SetFrameLevel((row:GetFrameLevel() or 1) + 8)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(); highlight:SetColorTexture(1, 1, 1, 0.08); button:SetHighlightTexture(highlight)
    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "MiddleButton" then return end
        if mouseButton == "RightButton" and type(BearMinimum_OpenWhispersPlayerMenuDirect) == "function" then
            BearMinimum_OpenWhispersPlayerMenuDirect(self, self.BearMinimumContext)
        end
    end)
    row.NameButton = button

    local reveal = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    reveal:SetSize(110, 20)
    reveal:SetText("Show Message")
    reveal:SetScript("OnClick", function(self)
        local context = self:GetParent().CensoredContext
        if context and COS_RevealCensoredHistoryMessage
            and COS_RevealCensoredHistoryMessage(context.name, context.event) then
            BearMinimum_MessagesTranscript_Render(true)
        end
    end)
    reveal:Hide()
    row.RevealButton = reveal

    local report = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    report:SetSize(64, 20)
    report:SetScript("OnClick", function(self)
        local context = self:GetParent().CensoredContext
        if context and COS_ReportCensoredHistoryMessage then
            COS_ReportCensoredHistoryMessage(context.name, context.event, context.event.message)
        end
    end)
    report:SetText("Report")
    report:Hide()
    row.ReportButton = report

    rows[index] = row
    return row
end

local function HideUnused(used)
    for index = used + 1, #rows do rows[index]:Hide() end
end

local function MeasureHeight(row, width, text)
    row.Measure:SetWidth(width); SetChatFont(row.Measure); row.Measure:SetText(text)
    return math.max(MIN_ROW_HEIGHT, math.ceil((tonumber(row.Measure:GetStringHeight()) or MIN_ROW_HEIGHT) + 2))
end

local function LayoutRow(owner, row, y, event, name, record, classToken, message)
    local width = math.max(100, (owner.Frame:GetWidth() or 300) - 2)
    local timestamp = FormatTimestamp(event and event.timestamp)
    local timeText = timestamp ~= "" and ("[" .. timestamp .. "] ") or ""
    local display = CleanName(name); if display == "" then display = "Unknown" end
    local nameText = "[" .. display .. "]"
    local censored = event and (event.type == "whisper_in" or event.type == "lead")
        and TextHasCensoredMessageHyperlink and TextHasCensoredMessageHyperlink(message)
    local revealed = censored and COS_GetRevealedCensoredHistoryMessage and COS_GetRevealedCensoredHistoryMessage(event)
    local visibleMessage = revealed or message
    if censored and not revealed then
        -- The warning remains visible, but the old non-functional hyperlink
        -- is replaced by an actual user-clicked button below the text.
        visibleMessage = message:gsub("|Hcensoredmessage:%d+|h.-|h", "")
    end
    local body = "|cff00ff00" .. timeText .. "|r" .. ClassColorEscape(classToken) .. nameText .. "|r|cff00ff00: " .. tostring(visibleMessage or "") .. "|r"
    local messageHeight = MeasureHeight(row, width, body)
    local height = messageHeight + (censored and 24 or 0)
    row.CensoredContext = censored and { name = display, event = event } or nil
    row.RevealButton:Hide()
    row.ReportButton:Hide()
    if censored then
        if not revealed then
            row.RevealButton:ClearAllPoints(); row.RevealButton:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -messageHeight)
            row.RevealButton:Show()
        end
        row.ReportButton:ClearAllPoints(); row.ReportButton:SetPoint("TOPLEFT", row, "TOPLEFT", revealed and 0 or 114, -messageHeight)
        row.ReportButton:Show()
    end

    row.BearMinimumY = y
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", owner.Content, "TOPLEFT", 0, -y); row:SetSize(width, height)
    row.Message:ClearAllPoints(); row.Message:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0); row.Message:SetSize(width, messageHeight); SetChatFont(row.Message); row.Message:SetText(body)

    row.WidthMeasure:SetText(timeText); local timeWidth = tonumber(row.WidthMeasure:GetStringWidth()) or 0
    row.WidthMeasure:SetText(nameText); local nameWidth = math.max(12, (tonumber(row.WidthMeasure:GetStringWidth()) or 0) + 2)
    row.NameButton:Show(); row.NameButton:ClearAllPoints(); row.NameButton:SetPoint("TOPLEFT", row, "TOPLEFT", timeWidth, 0); row.NameButton:SetSize(nameWidth, MIN_ROW_HEIGHT)
    row.NameButton.BearMinimumContext = { name = display, record = record, event = event }
    return y + height
end

local function RenderSystem(owner, text)
    local row = AcquireRow(1, owner.Content)
    row.NameButton:Hide(); row.RevealButton:Hide(); row.ReportButton:Hide(); row.CensoredContext = nil; row.BearMinimumY = 0
    local width = math.max(100, (owner.Frame:GetWidth() or 300) - 2)
    local body = tostring(text or ""); local height = MeasureHeight(row, width, body)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", owner.Content, "TOPLEFT", 0, 0); row:SetSize(width, height)
    row.Message:ClearAllPoints(); row.Message:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0); row.Message:SetSize(width, height); row.Message:SetText(body)
    owner.Content:SetSize(width, math.max(height, owner.Frame:GetHeight() or height)); HideUnused(1)
end

local function BottomAlign(owner, used, contentHeight)
    local viewport = tonumber(owner.Frame:GetHeight()) or 0
    local offset = math.max(0, viewport - contentHeight)
    if offset > 0 then
        for index = 1, used do
            local row = rows[index]
            if row and row:IsShown() then
                row:ClearAllPoints(); row:SetPoint("TOPLEFT", owner.Content, "TOPLEFT", 0, -((row.BearMinimumY or 0) + offset))
            end
        end
    end
    return math.max(1, contentHeight, viewport)
end

function BearMinimum_MessagesTranscript_Render(preserveScroll)
    local shell = _G[SHELL_NAME]
    if not (shell and shell.IsShown and shell:IsShown() and shell.BearMinimumActiveWhispersView == "messages") then
        if transcript and transcript.Frame then transcript.Frame:Hide() end
        return false
    end
    local owner = EnsureTranscript(shell)
    if not owner then return false end
    local oldScroll = preserveScroll and owner.Frame:GetVerticalScroll() or nil
    local pane = shell.BearMinimumChatPane
    if pane.MessageFrame then pane.MessageFrame:Hide() end
    if pane.ScrollBar then pane.ScrollBar:Hide() end
    owner.Frame:Show(); if owner.ScrollBar then owner.ScrollBar:Show() end

    local customerName = Trim(shell.BearMinimumMessagesActiveCustomer or "")
    if customerName == "" then RenderSystem(owner, "No active whispers yet."); return true end

    local customer = COS_GetCustomerRecord and COS_GetCustomerRecord(customerName) or nil
    local history = COS_GetCustomerCommunicationHistory and COS_GetCustomerCommunicationHistory(customerName) or {}
    local selfName, selfRecord = PlayerIdentity()
    local selfClass = NormalizeClassToken(selfRecord.classToken)
    local used, y = 0, 0

    for _, event in ipairs(history or {}) do
        local publicLead = IsPublicLeadContext(event)
        if event and (publicLead or event.type == "whisper_in" or event.type == "whisper_out") then
            local message = tostring(event.message or "")
            if message ~= "" then
                used = used + 1
                local row = AcquireRow(used, owner.Content)
                if publicLead or event.type == "whisper_in" then
                    local name, record, token = ResolveIncomingIdentity(customerName, customer, event)
                    y = LayoutRow(owner, row, y, event, name, record, token, message)
                else
                    y = LayoutRow(owner, row, y, event, selfName, selfRecord, selfClass, message)
                end
            end
        end
    end

    if used == 0 then RenderSystem(owner, "No whisper history with " .. customerName .. "."); return true end
    HideUnused(used)
    local width = math.max(100, (owner.Frame:GetWidth() or 300) - 2)
    owner.Content:SetSize(width, BottomAlign(owner, used, y))

    local function ScrollLatest()
        if owner.Frame and owner.Frame:IsShown() then
            local range = owner.Frame:GetVerticalScrollRange() or 0
            owner.Frame:SetVerticalScroll(oldScroll and math.min(oldScroll, range) or range)
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, ScrollLatest) else ScrollLatest() end
    return true
end

function BearMinimum_MessagesTranscript_Hide()
    if transcript and transcript.Frame then transcript.Frame:Hide() end
    if transcript and transcript.ScrollBar then transcript.ScrollBar:Hide() end
end

_G.BearMinimumMessagesTranscriptActive = true
