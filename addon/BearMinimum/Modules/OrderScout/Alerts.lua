local bannerPool = {}
local activeBanners = {}
local lastSoundTime = 0

local BANNER_WIDTH = 440
local BANNER_HEIGHT = 64
local CRAFT_NEEDED_BANNER_WIDTH = 560
local CRAFT_NEEDED_BANNER_HEIGHT = 56
local BANNER_TOP_OFFSET = -112
local BANNER_GAP = 8
local MAX_ACTIVE_BANNERS = 5
local WHISPER_BANNER_DURATION_SECONDS = 12

local lastAttentionFlashTime = 0
local ATTENTION_FLASH_THROTTLE_SECONDS = 5

function COS_RequestClientAttention(reason)
    if COS_IsSocialStatusQuietMode and COS_IsSocialStatusQuietMode() then
        return false
    end

    local now = time and time() or 0
    if lastAttentionFlashTime > 0 and (now - lastAttentionFlashTime) < ATTENTION_FLASH_THROTTLE_SECONDS then
        return false
    end

    local flashed = false

    if FlashClientIcon then
        local ok = pcall(FlashClientIcon)
        flashed = ok or flashed
    end

    if not flashed and RequestUserAttention then
        local ok = pcall(RequestUserAttention)
        flashed = ok or flashed
    end

    if not flashed and C_UI and C_UI.RequestUserAttention then
        local ok = pcall(C_UI.RequestUserAttention)
        flashed = ok or flashed
    end

    if flashed then
        lastAttentionFlashTime = now
    end

    return flashed
end

local Trim = BearMinimum.Trim

local function NormalizeNameKey(name)
    return Trim(name):lower()
end

local function FormatWhisperPreview(message)
    local preview = tostring(message or "")
    preview = preview:gsub("|c%x%x%x%x%x%x%x%x", "")
    preview = preview:gsub("|r", "")
    preview = preview:gsub("|T.-|t", "")
    preview = preview:gsub("|A.-|a", "")
    preview = preview:gsub("%s+", " ")
    preview = Trim(preview)

    if preview == "" then
        return "New message received."
    end

    if #preview > 118 then
        preview = preview:sub(1, 115) .. "..."
    end

    return preview
end


local function OpenWhisperTo(name)
    name = Trim(name)
    if name == "" then
        return
    end

    if COS_OpenPrivateChatInBearMinimum and COS_OpenPrivateChatInBearMinimum(name, true) then
        return
    end
end

local function FindLeadByID(leadID)
    if not leadID then
        return nil
    end

    local profile = COS_ProfileDB and COS_ProfileDB() or nil
    local leads = profile and profile.matchedMessages or nil
    if type(leads) ~= "table" then
        return nil
    end

    for _, lead in ipairs(leads) do
        if type(lead) == "table" and lead.id == leadID then
            return lead
        end
    end

    return nil
end

function COS_OpenLeadReplyDraft(lead, fallbackSender)
    if type(lead) == "table" and COS_OpenWhisperDraftForLead then
        local preview = COS_OpenWhisperDraftForLead(lead)
        if type(preview) == "table" then
            return true
        end
    end

    fallbackSender = Trim(fallbackSender)
    if fallbackSender ~= "" then
        OpenWhisperTo(fallbackSender)
        BearMinimum.Print("OrderScout whisper draft opened without smart reply text: no message sent.")
        return true
    end

    return false
end

function COS_SendLeadAutoReply(leadID, sender)
    -- User-click entry point for lead-row/banner Smart Craft Reply Assist.
    -- This sends only from an explicit click and only when a craftable match is available.
    local lead = FindLeadByID(leadID)
    if type(lead) == "table" and COS_SendSmartCraftAutoReplyForLead then
        local result = COS_SendSmartCraftAutoReplyForLead(lead)
        return result == true or type(result) == "table"
    end

    BearMinimum.Print("OrderScout Smart Craft Reply Assist: no stored lead found; no whisper sent.")
    return false
end

COS_LeadSoundOptions = {
    { key = "NONE", label = "None" },
    { key = "PVP", label = "PvP Ping", soundKeys = { "PVP_THROUGH_QUEUE", "PVP_ENTER_QUEUE", "READY_CHECK", "IG_QUEST_LIST_OPEN" } },
    { key = "READY_CHECK", label = "Ready Check", soundKeys = { "READY_CHECK", "IG_MAINMENU_OPTION_CHECKBOX_ON", "IG_QUEST_LIST_OPEN" } },
    { key = "RAID_WARNING", label = "Raid Warning", soundKeys = { "RAID_WARNING", "RAID_BOSS_WHISPER_WARNING", "READY_CHECK" } },
    { key = "AUCTION", label = "Auction Open", soundKeys = { "AUCTION_WINDOW_OPEN", "IG_MAINMENU_OPEN", "IG_QUEST_LIST_OPEN" } },
    { key = "QUEST", label = "Quest Open", soundKeys = { "IG_QUEST_LIST_OPEN", "IG_MAINMENU_OPEN", "READY_CHECK" } },
}

function COS_GetLeadSoundOptions()
    return COS_LeadSoundOptions
end

function COS_GetLeadSoundOption(key)
    key = key or "PVP"

    for _, option in ipairs(COS_LeadSoundOptions) do
        if option.key == key then
            return option
        end
    end

    return COS_LeadSoundOptions[2]
end

function COS_GetLeadSoundLabel(key)
    local option = COS_GetLeadSoundOption(key)
    return option and option.label or "PvP Ping"
end

local function GetSoundIDFromOption(option)
    if not option or not option.soundKeys or not SOUNDKIT then
        return nil
    end

    for _, soundKey in ipairs(option.soundKeys) do
        if SOUNDKIT[soundKey] then
            return SOUNDKIT[soundKey]
        end
    end

    return nil
end

function COS_PreviewLeadSound(soundKey)
    soundKey = soundKey or "NONE"
    if soundKey == "NONE" then
        return false
    end

    local soundID = GetSoundIDFromOption(COS_GetLeadSoundOption(soundKey))
    if soundID and PlaySound then
        PlaySound(soundID, "Master")
        return true
    end

    return false
end

local function PlayLeadSound(profile, now)
    if not profile or not profile.playLeadSound then
        return
    end

    local soundKey = profile.leadSoundKey or "PVP"
    if soundKey == "NONE" then
        return
    end

    local throttle = tonumber(profile.leadSoundThrottleSeconds) or 5
    if throttle > 0 and lastSoundTime > 0 and (now - lastSoundTime) < throttle then
        return
    end

    local soundID = GetSoundIDFromOption(COS_GetLeadSoundOption(soundKey))
    if soundID and PlaySound then
        PlaySound(soundID, "Master")
        lastSoundTime = now
    end
end

local function RepositionBanners()
    local yOffset = 0

    for i = 1, #activeBanners do
        local frame = activeBanners[i]
        if frame and frame:IsShown() then
            frame:ClearAllPoints()
            frame:SetPoint("TOP", UIParent, "TOP", 0, BANNER_TOP_OFFSET - yOffset)
            yOffset = yOffset + ((frame.GetHeight and frame:GetHeight() or BANNER_HEIGHT) + BANNER_GAP)
        end
    end
end

local function RemoveActiveBanner(frame, dismissReadyTask)
    for i = #activeBanners, 1, -1 do
        if activeBanners[i] == frame then
            table.remove(activeBanners, i)
            break
        end
    end

    if frame then
        if dismissReadyTask and frame.bannerType == "craftNeeded" and Trim(frame.readyCraftTaskID) ~= "" and COS_DismissReadyCraftAlertTask then
            COS_DismissReadyCraftAlertTask(frame.readyCraftTaskID, "banner-dismissed")
        end

        frame:Hide()
        frame.leadID = nil
        frame.lead = nil
        frame.sender = nil
        frame.bannerType = nil
        frame.whisperName = nil
        frame.whisperKey = nil
        frame.readyCraftTaskID = nil
        frame.dismissToken = (frame.dismissToken or 0) + 1
    end

    RepositionBanners()
end

function COS_IsLeadBannerActive(leadID)
    if not leadID then
        return false
    end

    for _, frame in ipairs(activeBanners) do
        if frame and frame:IsShown() and frame.leadID == leadID then
            return true
        end
    end

    return false
end

function COS_IsReadyCraftTaskBannerActive(taskID)
    taskID = Trim(taskID)
    if taskID == "" then
        return false
    end

    for _, frame in ipairs(activeBanners) do
        if frame and frame:IsShown() and frame.bannerType == "craftNeeded" and frame.readyCraftTaskID == taskID then
            return true
        end
    end

    return false
end

local function FindActiveWhisperBanner(name)
    local key = NormalizeNameKey(name)
    if key == "" then
        return nil
    end

    for _, frame in ipairs(activeBanners) do
        if frame and frame:IsShown() and frame.bannerType == "whisper" and frame.whisperKey == key then
            return frame
        end
    end

    return nil
end

local function TrimActiveBanners()
    while #activeBanners > MAX_ACTIVE_BANNERS do
        RemoveActiveBanner(activeBanners[1])
    end
end

local function CreateBanner()
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Button", nil, UIParent, template)
    frame:SetSize(BANNER_WIDTH, BANNER_HEIGHT)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    frame:EnableMouse(true)
    frame.dismissToken = 0

    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        frame:SetBackdropColor(0.04, 0.05, 0.07, 0.94)
        frame:SetBackdropBorderColor(1, 0.82, 0, 1)
    end

    frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -9)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetText("Order Lead")

    frame.actionText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.actionText:SetPoint("LEFT", frame.title, "RIGHT", 10, -1)
    frame.actionText:SetPoint("RIGHT", frame, "RIGHT", -32, 0)
    frame.actionText:SetJustifyH("LEFT")
    frame.actionText:SetText("click to send reply")
    frame.actionText:SetTextColor(0.85, 0.85, 0.85, 1)

    frame.detail = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.detail:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -2)
    frame.detail:SetPoint("RIGHT", frame, "RIGHT", -32, 0)
    frame.detail:SetJustifyH("LEFT")
    frame.detail:SetWordWrap(false)

    frame.message = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.message:SetPoint("TOPLEFT", frame.detail, "BOTTOMLEFT", 0, -3)
    frame.message:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    frame.message:SetJustifyH("LEFT")
    frame.message:SetWordWrap(false)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetSize(22, 22)
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)
    frame.close:SetScript("OnClick", function()
        RemoveActiveBanner(frame, true)
    end)

    frame:SetScript("OnClick", function(self)
        if self.bannerType == "whisper" or self.bannerType == "craftNeeded" then
            local whisperName = self.whisperName or self.sender
            RemoveActiveBanner(self, self.bannerType == "craftNeeded")
            if Trim(whisperName) ~= "" then
                if BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper then
                    BearMinimum_OrderScout_OpenCustomerHistoryFromWhisper(whisperName)
                elseif BearMinimum_OrderScout_OpenCustomerHistory then
                    BearMinimum_OrderScout_OpenCustomerHistory(whisperName)
                elseif BearMinimum_OrderScout_OpenChatTab then
                    BearMinimum_OrderScout_OpenChatTab()
                end
            elseif BearMinimum_OrderScout_OpenChatTab then
                BearMinimum_OrderScout_OpenChatTab()
            end
            return
        end

        local sent = false
        if COS_SendLeadAutoReply then
            sent = COS_SendLeadAutoReply(self.leadID, self.sender) and true or false
        end
        if sent then
            RemoveActiveBanner(self)
        end
    end)
    return frame
end

local function AcquireBanner()
    for _, frame in ipairs(bannerPool) do
        if frame and not frame:IsShown() then
            return frame
        end
    end

    local frame = CreateBanner()
    table.insert(bannerPool, frame)
    return frame
end

local function ConfigureStandardBannerLayout(frame)
    if not frame then
        return
    end

    frame.title:ClearAllPoints()
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -9)
    frame.title:SetJustifyH("LEFT")
    if frame.title.SetJustifyV then
        frame.title:SetJustifyV("TOP")
    end
    if frame.title.SetWordWrap then
        frame.title:SetWordWrap(false)
    end

    frame.actionText:ClearAllPoints()
    frame.actionText:SetPoint("LEFT", frame.title, "RIGHT", 10, -1)
    frame.actionText:SetPoint("RIGHT", frame, "RIGHT", -32, 0)
    frame.actionText:SetJustifyH("LEFT")
    frame.actionText:Show()

    frame.detail:ClearAllPoints()
    frame.detail:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -2)
    frame.detail:SetPoint("RIGHT", frame, "RIGHT", -32, 0)
    frame.detail:SetJustifyH("LEFT")
    frame.detail:SetWordWrap(false)
    frame.detail:Show()

    frame.message:ClearAllPoints()
    frame.message:SetPoint("TOPLEFT", frame.detail, "BOTTOMLEFT", 0, -3)
    frame.message:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    frame.message:SetJustifyH("LEFT")
    frame.message:SetWordWrap(false)
    frame.message:Show()
end

local function ConfigureCraftNeededBannerLayout(frame)
    if not frame then
        return
    end

    frame.title:ClearAllPoints()
    frame.title:SetPoint("LEFT", frame, "LEFT", 16, 0)
    frame.title:SetPoint("RIGHT", frame, "RIGHT", -38, 0)
    frame.title:SetJustifyH("LEFT")
    if frame.title.SetJustifyV then
        frame.title:SetJustifyV("MIDDLE")
    end
    if frame.title.SetWordWrap then
        frame.title:SetWordWrap(false)
    end

    frame.actionText:SetText("")
    frame.actionText:Hide()
    frame.detail:SetText("")
    frame.detail:Hide()
    frame.message:SetText("")
    frame.message:Hide()
end


function COS_ShowWhisperAlert(customerName, message, record)
    -- CS-154: opening compact Whispers is the incoming-message notification.
    -- Keep this public API for Scanner callers, but retire only the whisper
    -- visual banner. Craft/order-ready banners below remain unchanged.
    return false
end

local function PlayCraftNeededSound()
    if not PlaySound or not SOUNDKIT then
        return
    end

    local soundID = SOUNDKIT.READY_CHECK or SOUNDKIT.RAID_WARNING or SOUNDKIT.TELL_MESSAGE
    if soundID then
        PlaySound(soundID, "Master")
    end
end

local function AppendUniqueText(values, seen, value)
    value = Trim(value)
    if value == "" then
        return
    end

    local key = value:lower()
    if seen[key] then
        return
    end

    seen[key] = true
    values[#values + 1] = value
end

local function BuildUniqueTextList(primary, list)
    local values = {}
    local seen = {}

    AppendUniqueText(values, seen, primary)
    if type(list) == "table" then
        for _, value in ipairs(list) do
            AppendUniqueText(values, seen, value)
        end
    end

    return table.concat(values, ", ")
end

local function StripColorEscapes(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    return text
end

local function BlizzardColorProfessionLabel(profession)
    profession = Trim(StripColorEscapes(profession))
    if profession == "" then
        profession = "Crafting"
    end

    return "|cffffd100" .. profession .. "|r"
end

local function BlizzardColorToonLabel(toon)
    toon = Trim(StripColorEscapes(toon))
    if toon == "" then
        toon = "Alt"
    end

    if COS_FormatPlayerNameWithClassColor then
        return COS_FormatPlayerNameWithClassColor(toon)
    end

    return "|cffffd100" .. toon .. "|r"
end

local function AppendUniqueColoredToonText(values, seen, value)
    value = Trim(StripColorEscapes(value))
    if value == "" then
        return
    end

    local function appendOne(name)
        name = Trim(name)
        if name == "" then
            return
        end

        local key = name:lower()
        if seen[key] then
            return
        end

        seen[key] = true
        values[#values + 1] = BlizzardColorToonLabel(name)
    end

    if value:find(",", 1, true) then
        for part in value:gmatch("[^,]+") do
            appendOne(part)
        end
    else
        appendOne(value)
    end
end

local function BuildUniqueColoredToonList(primary, list)
    local values = {}
    local seen = {}

    AppendUniqueColoredToonText(values, seen, primary)
    if type(list) == "table" then
        for _, value in ipairs(list) do
            AppendUniqueColoredToonText(values, seen, value)
        end
    end

    return table.concat(values, ", ")
end

local function ResolveCraftNeededProfessionLabel(options, info)
    local optionProfession = Trim(options.profession)
    local professions = type(info.professions) == "table" and info.professions or nil

    if optionProfession == "" and professions then
        local listed = BuildUniqueTextList(nil, professions)
        if listed ~= "" then
            return listed
        end
    end

    local label = optionProfession ~= "" and optionProfession or Trim(info.profession)
    if label == "" then
        label = "Crafting"
    end
    return label
end

local function ResolveCraftNeededToonLabel(options, info)
    local optionToon = Trim(options.toon)
    if optionToon ~= "" then
        return optionToon
    end

    local listed = BuildUniqueTextList(info.toon, type(info.toons) == "table" and info.toons or nil)
    if listed ~= "" then
        return listed
    end

    return "Alt"
end

local function ResolveCraftNeededColoredToonLabel(options, info)
    local optionToon = Trim(options.toon)
    if optionToon ~= "" then
        local coloredOption = BuildUniqueColoredToonList(optionToon)
        if coloredOption ~= "" then
            return coloredOption
        end
    end

    local listed = BuildUniqueColoredToonList(info.toon, type(info.toons) == "table" and info.toons or nil)
    if listed ~= "" then
        return listed
    end

    return BlizzardColorToonLabel(ResolveCraftNeededToonLabel(options, info))
end

local function BuildCraftNeededText(lead, alertType, options)
    options = type(options) == "table" and options or {}
    local info = COS_GetCraftNeededInfoForLead and COS_GetCraftNeededInfoForLead(lead) or nil
    info = type(info) == "table" and info or {}

    local profession = ResolveCraftNeededProfessionLabel(options, info)
    local professionText = BlizzardColorProfessionLabel(profession)
    local isCurrent = options.forceCurrent == true or alertType == "currentReady" or alertType == "currentOrder" or info.isCurrentCharacter == true

    if isCurrent then
        return "Order Received - " .. professionText, "", ""
    end

    return "Swap to " .. ResolveCraftNeededColoredToonLabel(options, info) .. " - " .. professionText, "", ""
end

function COS_ShowCraftNeededAlert(lead, alertType, options)
    if not COS_IsEnabled or not COS_IsEnabled() then
        return false
    end

    local frame = AcquireBanner()
    frame:SetSize(CRAFT_NEEDED_BANNER_WIDTH, CRAFT_NEEDED_BANNER_HEIGHT)
    ConfigureCraftNeededBannerLayout(frame)
    frame.dismissToken = (frame.dismissToken or 0) + 1

    frame.bannerType = "craftNeeded"
    frame.leadID = type(lead) == "table" and lead.id or nil
    frame.lead = type(lead) == "table" and lead or nil
    frame.readyCraftTaskID = Trim(options.readyCraftTaskID or (type(lead) == "table" and lead.readyCraftTaskID) or "")
    frame.sender = type(lead) == "table" and (lead.sender or "") or ""
    frame.whisperName = frame.sender
    frame.whisperKey = NormalizeNameKey(frame.sender)

    local title, detail, message = BuildCraftNeededText(lead, alertType, options)
    frame.title:SetText(title)
    frame.actionText:SetText("click to open Chat • X to dismiss")
    frame.detail:SetText(detail)
    frame.message:SetText(message)

    table.insert(activeBanners, frame)
    TrimActiveBanners()
    frame:Show()
    RepositionBanners()

    PlayCraftNeededSound()
    if COS_RequestClientAttention then
        COS_RequestClientAttention("craft-needed")
    end

    -- Craft-needed banners are actionable and easy to miss while alt-tabbed.
    -- Keep them visible until the player clicks the banner or closes it.
    return true
end

function COS_ShowLeadAlert(lead)
    if not lead or not COS_IsEnabled or not COS_IsEnabled() then
        return
    end

    if COS_BenchListPolicyCanNotify then
        local allowed = COS_BenchListPolicyCanNotify(lead.sender or lead.customerName or lead.name, {
            lead = lead,
            event = lead.event,
            channelName = lead.channel,
            channel = lead.channel,
            source = "lead_alert",
        })
        if not allowed then
            return
        end
    end

    local profile = COS_ProfileDB and COS_ProfileDB()
    if not profile then
        return
    end

    local now = time and time() or 0
    PlayLeadSound(profile, now)

    -- New leads are now handled through the smart minimap alert/click path instead
    -- of a competing clickable banner. Keep the sound option intact, but reserve
    -- large banners for craft-needed readiness events.
    if BearMinimum_UpdateMinimapUnreadAlert then
        BearMinimum_UpdateMinimapUnreadAlert(lead)
    end
end