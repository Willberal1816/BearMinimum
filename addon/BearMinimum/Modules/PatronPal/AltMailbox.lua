local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- PatronPal Alt Mailbox
-- PatronPal-owned alt address book for Blizzard Mail. It remembers characters
-- seen on this account, shows them beside the mailbox, and fills Blizzard's
-- Send Mail recipient from a hardware click.

local eventFrame
local panel
local started = false

local function DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.PatronPal = BearMinimumDB.craft.PatronPal or {}

    local root = BearMinimumDB.craft.PatronPal
    root.altMailbox = root.altMailbox or {}
    local db = root.altMailbox

    if db.enabled == nil then db.enabled = true end
    if type(db.alts) ~= "table" then db.alts = {} end
    return db
end

local function IsEnabled()
    if CPP_IsEnabled and not CPP_IsEnabled() then
        return false
    end
    return DB().enabled ~= false
end

local function GetPlayerAltKey()
    local name, realm
    if UnitFullName then
        name, realm = UnitFullName("player")
    end
    name = name or (UnitName and UnitName("player"))
    realm = realm
        or (GetNormalizedRealmName and GetNormalizedRealmName())
        or (GetRealmName and GetRealmName())
        or ""
    if not name or name == "" then return nil end

    realm = tostring(realm or ""):gsub("%s+", "")
    return tostring(name) .. "-" .. realm, tostring(name), realm
end

local function GetClassColor(classFile)
    if not classFile or classFile == "" then return nil end
    if RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        return RAID_CLASS_COLORS[classFile]
    end
    if C_ClassColor and C_ClassColor.GetClassColor then
        return C_ClassColor.GetClassColor(classFile)
    end
    return nil
end

local function ColorizeName(name, classFile)
    name = tostring(name or "")
    local color = GetClassColor(classFile)
    if not color then return name end

    if color.GenerateHexColorMarkup then
        return color:GenerateHexColorMarkup() .. name .. "|r"
    end

    local r = math.floor(((color.r or 1) * 255) + 0.5)
    local g = math.floor(((color.g or 1) * 255) + 0.5)
    local b = math.floor(((color.b or 1) * 255) + 0.5)
    return string.format("|cff%02x%02x%02x%s|r", r, g, b, name)
end

local function GetAltDisplayText(alt)
    if not alt then return "" end
    local nameText = ColorizeName(alt.name, alt.classFile)
    if alt.realm and alt.realm ~= "" then
        return nameText .. " |cffead8a6- " .. tostring(alt.realm) .. "|r"
    end
    return nameText
end

local function AddCurrentAlt()
    -- The gold owner observes the same live GUID and captures class metadata.
    -- The legacy db.alts table is retained solely as a migration source.
    if type(CCACHE_RecordCurrentCharacterGold) == "function" then
        CCACHE_RecordCurrentCharacterGold()
    end
end

local function GetSortedAlts()
    local list = {}
    if type(CCACHE_GetTrackedCharacters) ~= "function" then return list end
    local records, currentKey = CCACHE_GetTrackedCharacters()
    if not currentKey then return list end
    for _, record in ipairs(records) do
        if record.key ~= currentKey and type(record.name) == "string" and record.name ~= "" then
            list[#list + 1] = {
                key = record.key,
                name = record.name,
                realm = tostring(record.realm or ""):gsub("%s+", ""),
                classFile = record.classFile,
            }
        end
    end

    table.sort(list, function(a, b)
        local aName = ((a.name or "") .. (a.realm or "")):lower()
        local bName = ((b.name or "") .. (b.realm or "")):lower()
        return aName < bName
    end)

    return list
end

local function GetSendMailNameBox()
    local candidates = {
        _G.SendMailNameEditBox,
        _G.SendMailFrame and _G.SendMailFrame.NameEditBox,
        _G.SendMailFrame and _G.SendMailFrame.nameEditBox,
        _G.SendMailFrame and _G.SendMailFrame.Recipient,
        _G.MailFrame and _G.MailFrame.SendMailFrame and _G.MailFrame.SendMailFrame.NameEditBox,
    }

    for _, box in ipairs(candidates) do
        if box and box.SetText then
            return box
        end
    end
end

local function GetSendMailSubjectBox()
    local candidates = {
        _G.SendMailSubjectEditBox,
        _G.SendMailFrame and _G.SendMailFrame.SubjectEditBox,
        _G.SendMailFrame and _G.SendMailFrame.subjectEditBox,
        _G.SendMailFrame and _G.SendMailFrame.Subject,
        _G.MailFrame and _G.MailFrame.SendMailFrame and _G.MailFrame.SendMailFrame.SubjectEditBox,
    }

    for _, box in ipairs(candidates) do
        if box and box.SetText then
            return box
        end
    end
end

local function ShowSendMailTab()
    if not (_G.MailFrame and _G.MailFrame:IsShown()) then return end

    if _G.MailFrameTab2 and _G.MailFrameTab2.Click then
        pcall(function()
            _G.MailFrameTab2:Click()
        end)
    elseif _G.MailFrameTab_OnClick and _G.MailFrameTab2 then
        pcall(_G.MailFrameTab_OnClick, _G.MailFrameTab2, 2)
    elseif PanelTemplates_SetTab then
        pcall(PanelTemplates_SetTab, _G.MailFrame, 2)
        if _G.InboxFrame and _G.InboxFrame.Hide then _G.InboxFrame:Hide() end
        if _G.OpenMailFrame and _G.OpenMailFrame.Hide then _G.OpenMailFrame:Hide() end
        if _G.SendMailFrame and _G.SendMailFrame.Show then _G.SendMailFrame:Show() end
    end
end

local function FillSendMailName(alt)
    if not alt or not alt.name then return end
    if type(CCACHE_IsTrackedMailRecipient) ~= "function" or not CCACHE_IsTrackedMailRecipient(alt.key) then return end

    local nameBox = GetSendMailNameBox()
    if not nameBox then return end

    local currentRealm = (GetNormalizedRealmName and GetNormalizedRealmName()) or ""
    local recipient = alt.name
    if alt.realm and alt.realm ~= "" and alt.realm ~= currentRealm then
        recipient = alt.name .. "-" .. alt.realm
    end

    nameBox:SetText(recipient)
    if nameBox.ClearFocus then nameBox:ClearFocus() end

    local subjectBox = GetSendMailSubjectBox()
    local _, currentName = GetPlayerAltKey()
    if subjectBox and currentName and currentName ~= "" then
        subjectBox:SetText("from your alt " .. currentName)
        if subjectBox.ClearFocus then subjectBox:ClearFocus() end
    end
end

local function HideTemplateChrome(frame)
    if not frame then return end
    if ButtonFrameTemplate_HidePortrait then
        ButtonFrameTemplate_HidePortrait(frame)
    end

    local name = frame.GetName and frame:GetName()
    local closeButton = frame.CloseButton or (name and _G[name .. "CloseButton"])
    if closeButton then
        closeButton:Hide()
        closeButton:EnableMouse(false)
    end
end

local function CreateAltRow(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetHeight(24)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints(button)
    button.bg:SetColorTexture(1, 1, 1, 0)

    button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
    button.highlight:SetAllPoints(button)
    button.highlight:SetColorTexture(1.0, 0.82, 0.0, 0.10)

    button.text = button:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    button.text:SetPoint("LEFT", button, "LEFT", 6, 0)
    button.text:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    button.text:SetJustifyH("LEFT")
    button.text:SetShadowOffset(1, -1)
    button.text:SetShadowColor(0, 0, 0, 0.95)

    local fontPath, fontSize = button.text:GetFont()
    if fontPath and fontSize then
        button.text:SetFont(fontPath, fontSize, "OUTLINE")
    end

    button:SetScript("OnEnter", function(self)
        self.bg:SetColorTexture(1.0, 0.82, 0.0, 0.08)
    end)
    button:SetScript("OnLeave", function(self)
        self.bg:SetColorTexture(1, 1, 1, 0)
    end)

    return button
end

local function EnsurePanel()
    if panel then return panel end

    local ok, created = pcall(CreateFrame, "Frame", "BearMinimumPatronPalAltMailboxPanel", UIParent, "ButtonFrameTemplateNoPortrait")
    if not ok or not created then
        created = CreateFrame("Frame", "BearMinimumPatronPalAltMailboxPanel", UIParent, "ButtonFrameTemplate")
    end
    panel = created
    panel:SetSize(240, 394)
    panel:SetClampedToScreen(true)
    panel:SetFrameStrata("LOW")
    panel:SetFrameLevel(80)
    panel:Hide()

    local nativeTitle = panel.TitleText or _G[panel:GetName() .. "TitleText"]
    if nativeTitle then
        nativeTitle:SetText("PatronPal Alt Mailbox")
        nativeTitle:SetTextColor(1, 0.82, 0, 1)
        nativeTitle:SetShadowColor(0, 0, 0, 1)
        nativeTitle:SetShadowOffset(1, -1)
    end
    HideTemplateChrome(panel)

    panel.body = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    panel.body:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -28)
    panel.body:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -8, 8)
    panel.body:SetBackdrop({
        bgFile = "Interface\\FrameGeneral\\UI-Background-Marble",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 128,
        edgeSize = 16,
        insets = { left = 5, right = 5, top = 5, bottom = 5 },
    })
    panel.body:SetBackdropColor(0.66, 0.66, 0.62, 1)
    panel.body:SetBackdropBorderColor(0.68, 0.68, 0.64, 0.95)

    panel.help = panel.body:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.help:SetPoint("TOPLEFT", panel.body, "TOPLEFT", 12, -10)
    panel.help:SetPoint("TOPRIGHT", panel.body, "TOPRIGHT", -12, -10)
    panel.help:SetJustifyH("LEFT")
    panel.help:SetText("Click name to send mail\nShift-Right-Click removes")
    panel.help:SetTextColor(1, 0.96, 0.86)
    panel.help:SetShadowOffset(1, -1)
    panel.help:SetShadowColor(0, 0, 0, 0.85)

    panel.listInset = CreateFrame("Frame", nil, panel.body, "BackdropTemplate")
    panel.listInset:SetPoint("TOPLEFT", panel.help, "BOTTOMLEFT", 0, -8)
    panel.listInset:SetPoint("BOTTOMRIGHT", panel.body, "BOTTOMRIGHT", -12, 14)
    panel.listInset:SetBackdrop({
        bgFile = "Interface\\Stationery\\StationeryTest1",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel.listInset:SetBackdropBorderColor(0.58, 0.58, 0.54, 0.95)

    panel.scroll = CreateFrame("ScrollFrame", nil, panel.listInset, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", panel.listInset, "TOPLEFT", 6, -6)
    panel.scroll:SetPoint("BOTTOMRIGHT", panel.listInset, "BOTTOMRIGHT", -28, 8)

    panel.scrollChild = CreateFrame("Frame", nil, panel.scroll)
    panel.scrollChild:SetSize(170, 1)
    panel.scroll:SetScrollChild(panel.scrollChild)

    panel.empty = panel.scrollChild:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    panel.empty:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 4, -4)
    panel.empty:SetPoint("RIGHT", panel.scrollChild, "RIGHT", -4, 0)
    panel.empty:SetJustifyH("LEFT")
    panel.empty:SetText("No saved alts yet.")

    panel.rows = {}
    return panel
end

local RefreshPanel

RefreshPanel = function()
    local currentPanel = EnsurePanel()
    local alts = GetSortedAlts()
    local contentWidth = math.max(170, currentPanel.scroll:GetWidth() - 12)
    local anchor

    for i, alt in ipairs(alts) do
        local row = currentPanel.rows[i]
        if not row then
            row = CreateAltRow(currentPanel.scrollChild)
            currentPanel.rows[i] = row
        end

        row.altData = alt
        row.text:SetText(GetAltDisplayText(alt))
        row:ClearAllPoints()
        row:SetWidth(contentWidth)
        if anchor then
            row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -3)
        else
            row:SetPoint("TOPLEFT", currentPanel.scrollChild, "TOPLEFT", 4, -4)
        end
        row:SetScript("OnClick", function(_, mouseButton)
            if mouseButton == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() then
                if type(CCACHE_SetGoldCharacterTracked) == "function" then
                    CCACHE_SetGoldCharacterTracked(alt.key, false)
                end
                return
            end

            if type(CCACHE_IsTrackedMailRecipient) ~= "function" or not CCACHE_IsTrackedMailRecipient(alt.key) then return end
            ShowSendMailTab()
            FillSendMailName(alt)
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    FillSendMailName(alt)
                end)
            end
        end)
        row:Show()
        anchor = row
    end

    for i = #alts + 1, #currentPanel.rows do
        currentPanel.rows[i]:Hide()
    end

    currentPanel.empty:SetShown(#alts == 0)
    local height = #alts == 0 and 36 or ((#alts * 27) + 8)
    currentPanel.scrollChild:SetSize(contentWidth, height)
end

-- Refresh only the already-visible mailbox after a shared inclusion change.
function CPP_RefreshSharedAltRoster()
    if panel and panel:IsShown() and _G.MailFrame and _G.MailFrame:IsShown()
        and not (InCombatLockdown and InCombatLockdown()) then
        RefreshPanel()
    end
end

local function AnchorPanel()
    if not panel or not (_G.MailFrame and _G.MailFrame:IsShown()) then return end
    panel:ClearAllPoints()
    panel:SetPoint("BOTTOMLEFT", _G.MailFrame, "BOTTOMRIGHT", -4, 0)
end

function CPP_UpdateAltMailboxVisibility()
    local currentPanel = EnsurePanel()
    local shouldShow = IsEnabled() and _G.MailFrame and _G.MailFrame:IsShown()
    if shouldShow then
        RefreshPanel()
        AnchorPanel()
        currentPanel:Show()
    else
        currentPanel:Hide()
    end
end

local function EnsureMailFrameHooks()
    if not (_G.MailFrame and _G.MailFrame.HookScript) then return end
    if _G.MailFrame._BearMinimumPatronPalAltMailboxHooked then return end

    _G.MailFrame._BearMinimumPatronPalAltMailboxHooked = true
    _G.MailFrame:HookScript("OnShow", CPP_UpdateAltMailboxVisibility)
    _G.MailFrame:HookScript("OnHide", CPP_UpdateAltMailboxVisibility)
end

function CPP_IsAltMailboxEnabled()
    return DB().enabled ~= false
end

function CPP_SetAltMailboxEnabled(enabled)
    DB().enabled = enabled == true
    CPP_UpdateAltMailboxVisibility()
end

function CPP_StartAltMailbox()
    if started then
        AddCurrentAlt()
        EnsureMailFrameHooks()
        CPP_UpdateAltMailboxVisibility()
        return
    end
    started = true

    DB()
    AddCurrentAlt()

    eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("MAIL_SHOW")
    eventFrame:RegisterEvent("MAIL_CLOSED")
    eventFrame:SetScript("OnEvent", function(_, event)
        if event == "MAIL_SHOW" then
            AddCurrentAlt()
            EnsureMailFrameHooks()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, CPP_UpdateAltMailboxVisibility)
            else
                CPP_UpdateAltMailboxVisibility()
            end
        elseif event == "MAIL_CLOSED" then
            CPP_UpdateAltMailboxVisibility()
        end
    end)

    EnsureMailFrameHooks()
    CPP_UpdateAltMailboxVisibility()
end
