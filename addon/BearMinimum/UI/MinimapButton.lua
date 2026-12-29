local button
local dragging = false

local DEFAULT_ANGLE = 220
local BUTTON_SIZE = 31
local BORDER_SIZE = 53


local function Atan2(y, x)
    if math.atan2 then
        return math.atan2(y, x)
    end

    if x > 0 then
        return math.atan(y / x)
    elseif x < 0 and y >= 0 then
        return math.atan(y / x) + math.pi
    elseif x < 0 and y < 0 then
        return math.atan(y / x) - math.pi
    elseif x == 0 and y > 0 then
        return math.pi / 2
    elseif x == 0 and y < 0 then
        return -math.pi / 2
    end

    return 0
end

local function GetMinimapDB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.minimap = BearMinimumDB.craft.minimap or {}
    if BearMinimumDB.craft.minimap.angle == nil then
        BearMinimumDB.craft.minimap.angle = DEFAULT_ANGLE
    end
    return BearMinimumDB.craft.minimap
end

local blinkElapsed = 0
local blinkHasUnmessagedLead = false
local blinkUnreadWhisperCount = 0
local blinkOpenLeadCount = 0
local blinkRepliedLeadCount = 0
local lastMinimapHintLeadID
local minimapAutoReplyBatchActive = false
local MINIMAP_AUTO_REPLY_BATCH_INTERVAL_SECONDS = 2.1
local MATCHED_MESSAGE_PRUNE_INTERVAL_SECONDS = 5
local READY_ALERT_RECHECK_INTERVAL_SECONDS = 1
local lastMatchedMessagePruneAt = 0
local lastReadyAlertRecheckAt = 0
local UpdateDragPosition
local GetUnreadWhisperCount
local UpdateUnreadBadge
local GetLeadReplyCounts
local RefreshOpenBearMinimumChatIfVisible
local OpenBearMinimumChat
local GetUnreadChatTargetName
local GetLeadAlertState
local RefreshBlinkState
local ForceRefreshBlinkState
local RequestMinimapUnreadRefreshSoon
local UpdateMinimapButtonOnUpdateState
local ScheduleNextLeadExpirationRefresh
local MinimapButton_OnUpdate
local leadExpirationTimer
local leadExpirationTimerToken = 0
local scheduledLeadExpirationAt
local blinkStateRefreshScheduled = false
local minimapUnreadRefreshSoonScheduled = false
local minimapButtonOnUpdateActive = false
local minimapButtonAlphaIsIdle = true
local BLINK_STATE_REFRESH_DEBOUNCE_SECONDS = 0.20
local LEAD_ALERT_STATE_CACHE_SECONDS = 0.15
local MAX_TOOLTIP_ACTIVE_LEADS = 10
local leadAlertStateCache
local leadAlertStateCacheAt = 0
local lastBadgeOpenText
local lastBadgeOpenShown = false
local lastBadgeChatText
local lastBadgeChatShown = false

local function RecordMinimapBadgeCounterIfChanged(openShown, openText, chatShown, chatText)
    local changed = (lastBadgeOpenShown ~= openShown)
        or (lastBadgeOpenText ~= openText)
        or (lastBadgeChatShown ~= chatShown)
        or (lastBadgeChatText ~= chatText)

    lastBadgeOpenShown = openShown
    lastBadgeOpenText = openText
    lastBadgeChatShown = chatShown
    lastBadgeChatText = chatText

    if changed and BearMinimum_RecordPerfCounter then
        pcall(BearMinimum_RecordPerfCounter, "minimapUnreadRefreshes")
    end
end

local function InvalidateLeadAlertStateCache()
    leadAlertStateCache = nil
    leadAlertStateCacheAt = 0
end

local function PruneMatchedMessagesThrottled(force)
    if not COS_PruneMatchedMessages then
        return
    end

    local now = GetTime and GetTime() or 0
    if not force and lastMatchedMessagePruneAt > 0 and now > 0 and (now - lastMatchedMessagePruneAt) < MATCHED_MESSAGE_PRUNE_INTERVAL_SECONDS then
        return
    end

    lastMatchedMessagePruneAt = now
    pcall(COS_PruneMatchedMessages)
end

local function RecheckReadyCraftAlertsThrottled()
    if not COS_RecheckReadyCraftAlerts then
        return
    end

    local now = GetTime and GetTime() or 0
    if lastReadyAlertRecheckAt > 0 and now > 0 and (now - lastReadyAlertRecheckAt) < READY_ALERT_RECHECK_INTERVAL_SECONDS then
        return
    end

    lastReadyAlertRecheckAt = now
    COS_RecheckReadyCraftAlerts("minimap-click")
end

local function ReadLeadAlertState()
    local now = GetTime and GetTime() or 0
    if leadAlertStateCache and now > 0 and leadAlertStateCacheAt > 0 and (now - leadAlertStateCacheAt) < LEAD_ALERT_STATE_CACHE_SECONDS then
        return leadAlertStateCache
    end

    local state
    if not COS_ProfileDB then
        state = BearMinimum_BuildMinimapActiveLeadState(nil, MAX_TOOLTIP_ACTIVE_LEADS)
        leadAlertStateCache = state
        leadAlertStateCacheAt = now
        return state
    end

    PruneMatchedMessagesThrottled(false)

    local ok, profile = pcall(COS_ProfileDB)
    if ok and type(profile) == "table" then
        state = BearMinimum_BuildMinimapActiveLeadState(profile.matchedMessages, MAX_TOOLTIP_ACTIVE_LEADS)
    else
        state = BearMinimum_BuildMinimapActiveLeadState(nil, MAX_TOOLTIP_ACTIVE_LEADS)
    end

    leadAlertStateCache = state
    leadAlertStateCacheAt = now
    return state
end

GetLeadAlertState = function()
    return ReadLeadAlertState()
end

GetLeadReplyCounts = function()
    local state = GetLeadAlertState()
    return tonumber(state.openCount) or 0, tonumber(state.repliedCount) or 0
end

local function CollectUnrepliedLeadAutoReplyTargets()
    local targets = {}

    if not COS_ProfileDB then
        return targets
    end

    PruneMatchedMessagesThrottled(false)

    local ok, profile = pcall(COS_ProfileDB)
    if not ok or type(profile) ~= "table" or type(profile.matchedMessages) ~= "table" then
        return targets
    end

    local seenTargets = {}
    for _, lead in ipairs(profile.matchedMessages) do
        if type(lead) == "table" and not lead.responded and (tonumber(lead.craftAutoReplySentAt) or 0) <= 0 and lead.noItemIntentOnly ~= true then
            local roleKey = tostring(lead.craftAutoReplyRoleKey or lead.smartRoleKey or "")
            if roleKey ~= "noItem" then
                local key = BearMinimum_GetMinimapLeadDedupeKey and BearMinimum_GetMinimapLeadDedupeKey(lead) or tostring(lead.id or "")
                if key == "" then
                    key = tostring(lead.id or tostring(#targets + 1))
                end
                if not seenTargets[key] then
                    seenTargets[key] = true
                    targets[#targets + 1] = {
                        id = lead.id,
                        sender = lead.sender or "",
                        lead = lead,
                    }
                end
            end
        end
    end

    return targets
end

local function SendPendingLeadAutoRepliesFromMinimap()
    if minimapAutoReplyBatchActive then
        return 0
    end

    local targets = CollectUnrepliedLeadAutoReplyTargets()
    if #targets == 0 then
        return 0
    end

    if not COS_SendLeadAutoReply and not COS_SendSmartCraftAutoReplyForLead then
        return 0
    end

    minimapAutoReplyBatchActive = true

    local index = 1
    local sent = 0

    local function FinishBatch()
        minimapAutoReplyBatchActive = false
        InvalidateLeadAlertStateCache()
        if RefreshBlinkState then
            RefreshBlinkState()
        else
            local leadState = GetLeadAlertState()
            blinkHasUnmessagedLead = leadState.hasUnmessagedLead == true
            blinkUnreadWhisperCount = GetUnreadWhisperCount()
            blinkOpenLeadCount = tonumber(leadState.openCount) or 0
            blinkRepliedLeadCount = tonumber(leadState.repliedCount) or 0
            UpdateUnreadBadge(blinkOpenLeadCount, blinkRepliedLeadCount)
        end
        RefreshOpenBearMinimumChatIfVisible()
        if sent <= 0 then
            OpenBearMinimumChat()
        end
    end

    local function SendNext()
        while index <= #targets do
            local target = targets[index]
            index = index + 1

            local lead = target and target.lead
            if type(lead) == "table" and not lead.responded and (tonumber(lead.craftAutoReplySentAt) or 0) <= 0 then
                local ok, result
                if target.id and COS_SendLeadAutoReply then
                    ok, result = pcall(COS_SendLeadAutoReply, target.id, target.sender)
                elseif COS_SendSmartCraftAutoReplyForLead then
                    ok, result = pcall(COS_SendSmartCraftAutoReplyForLead, lead)
                else
                    ok, result = false, nil
                end

                if ok and (result == true or type(result) == "table") then
                    sent = sent + 1
                    RefreshOpenBearMinimumChatIfVisible(target.sender)
                end

                if index <= #targets and C_Timer and C_Timer.After then
                    C_Timer.After(MINIMAP_AUTO_REPLY_BATCH_INTERVAL_SECONDS, SendNext)
                else
                    FinishBatch()
                end
                return
            end
        end

        FinishBatch()
    end

    SendNext()
    return #targets
end

OpenBearMinimumChat = function()
    if BearMinimum_OrderScout_OpenChatTab then
        BearMinimum_OrderScout_OpenChatTab()
    elseif BearMinimum_OrderScout_OpenLeadsWindow then
        BearMinimum_OrderScout_OpenLeadsWindow()
    elseif BearMinimum_OrderScout_ToggleLeadsWindow then
        BearMinimum_OrderScout_ToggleLeadsWindow()
    end

    RequestMinimapUnreadRefreshSoon()
end

RefreshOpenBearMinimumChatIfVisible = function(customerName)
    if BearMinimum_OrderScout_RefreshOpenChatWorkspace then
        pcall(BearMinimum_OrderScout_RefreshOpenChatWorkspace, customerName)
    end
end

GetUnreadWhisperCount = function()
    if not COS_GetUnreadConversationCount then
        return 0
    end

    local ok, count = pcall(COS_GetUnreadConversationCount)
    if not ok then
        return 0
    end

    count = tonumber(count) or 0
    if count < 0 then
        return 0
    end

    return count
end

local function FormatUnreadWhisperCount(count)
    count = tonumber(count) or 0
    if count > 99 then
        return "99+"
    end
    return tostring(count)
end

UpdateUnreadBadge = function(openCount, repliedCount)
    if not button or not button.unreadBadge then
        return
    end

    if openCount == nil or repliedCount == nil then
        openCount, repliedCount = GetLeadReplyCounts()
    end
    openCount = tonumber(openCount) or tonumber(blinkOpenLeadCount) or 0
    repliedCount = tonumber(repliedCount) or 0
    blinkOpenLeadCount = openCount

    local openShown = openCount > 0
    local openText
    if openShown then
        openText = tostring(openCount) .. "/" .. tostring(repliedCount)
        if openCount > 99 or repliedCount > 99 then
            openText = "99+"
        end
        if button.unreadBadgeText and button.unreadBadgeText:GetText() ~= openText then
            button.unreadBadgeText:SetText(openText)
        end
        if not button.unreadBadge:IsShown() then
            button.unreadBadge:Show()
        end
    else
        if button.unreadBadge:IsShown() then
            button.unreadBadge:Hide()
        end
    end

    local chatCount = tonumber(blinkUnreadWhisperCount) or 0
    local chatShown = chatCount > 0
    local chatText
    if button.chatUnreadBadge then
        if chatShown then
            chatText = FormatUnreadWhisperCount(chatCount)
            if button.chatUnreadBadgeText and button.chatUnreadBadgeText:GetText() ~= chatText then
                button.chatUnreadBadgeText:SetText(chatText)
            end
            if not button.chatUnreadBadge:IsShown() then
                button.chatUnreadBadge:Show()
            end
        else
            if button.chatUnreadBadge:IsShown() then
                button.chatUnreadBadge:Hide()
            end
        end
    end

    RecordMinimapBadgeCounterIfChanged(openShown, openText, chatShown, chatText)
end

local function ResetMinimapButtonAlphaIfNeeded()
    if minimapButtonAlphaIsIdle then
        return
    end

    if button and button.icon then button.icon:SetAlpha(1) end
    if button and button.border then button.border:SetAlpha(1) end
    minimapButtonAlphaIsIdle = true
end

local function UpdateBlinkState(elapsed)
    if not button then
        return
    end

    blinkElapsed = blinkElapsed + (elapsed or 0)

    if blinkHasUnmessagedLead or blinkUnreadWhisperCount > 0 then
        local pulse = 0.35 + (0.65 * ((math.sin(blinkElapsed * 6) + 1) / 2))
        if button.icon then button.icon:SetAlpha(pulse) end
        if button.border then button.border:SetAlpha(pulse) end
        minimapButtonAlphaIsIdle = false
    else
        ResetMinimapButtonAlphaIfNeeded()
    end
end

MinimapButton_OnUpdate = function(_, elapsed)
    if dragging then
        UpdateDragPosition()
    end
    UpdateBlinkState(elapsed)
    if not dragging and not blinkHasUnmessagedLead and (tonumber(blinkUnreadWhisperCount) or 0) <= 0 then
        UpdateMinimapButtonOnUpdateState()
    end
end

UpdateMinimapButtonOnUpdateState = function()
    if not button then
        return
    end

    local shouldUpdate = dragging or blinkHasUnmessagedLead or (tonumber(blinkUnreadWhisperCount) or 0) > 0
    if shouldUpdate and not minimapButtonOnUpdateActive then
        button:SetScript("OnUpdate", MinimapButton_OnUpdate)
        minimapButtonOnUpdateActive = true
    elseif not shouldUpdate and minimapButtonOnUpdateActive then
        button:SetScript("OnUpdate", nil)
        minimapButtonOnUpdateActive = false
    end

    if not shouldUpdate then
        ResetMinimapButtonAlphaIfNeeded()
    end
end

RefreshBlinkState = function()
    if not button then
        return
    end

    local leadState = GetLeadAlertState()
    blinkHasUnmessagedLead = leadState.hasUnmessagedLead == true
    blinkUnreadWhisperCount = GetUnreadWhisperCount()
    blinkOpenLeadCount = tonumber(leadState.openCount) or 0
    blinkRepliedLeadCount = tonumber(leadState.repliedCount) or 0
    UpdateUnreadBadge(blinkOpenLeadCount, blinkRepliedLeadCount)
    UpdateMinimapButtonOnUpdateState()
    if ScheduleNextLeadExpirationRefresh then
        ScheduleNextLeadExpirationRefresh()
    end
end

ForceRefreshBlinkState = function()
    if not button then
        return false
    end

    blinkStateRefreshScheduled = false
    InvalidateLeadAlertStateCache()
    RefreshBlinkState()
    return true
end

function BearMinimum_RefreshMinimapUnreadAlertNow()
    return ForceRefreshBlinkState()
end

RequestMinimapUnreadRefreshSoon = function()
    if C_Timer and C_Timer.After then
        if minimapUnreadRefreshSoonScheduled then
            return
        end
        minimapUnreadRefreshSoonScheduled = true
        C_Timer.After(0.10, function()
            minimapUnreadRefreshSoonScheduled = false
            if ForceRefreshBlinkState then
                ForceRefreshBlinkState()
            end
        end)
    elseif ForceRefreshBlinkState then
        ForceRefreshBlinkState()
    end
end

GetUnreadChatTargetName = function()
    local unreadCount = GetUnreadWhisperCount()
    if unreadCount <= 0 and (tonumber(blinkUnreadWhisperCount) or 0) <= 0 then
        return nil
    end

    if not BearMinimum_OrderScout_GetUnreadChatTargetName then
        return nil
    end

    local ok, targetName = pcall(BearMinimum_OrderScout_GetUnreadChatTargetName)
    if not ok then
        return nil
    end

    targetName = tostring(targetName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if targetName == "" then
        return nil
    end

    return targetName
end

local function ScheduleBlinkStateRefresh()
    if not button then
        return false
    end
    if blinkStateRefreshScheduled then
        return false
    end
    if not C_Timer or not C_Timer.After then
        RefreshBlinkState()
        return true
    end

    blinkStateRefreshScheduled = true
    C_Timer.After(BLINK_STATE_REFRESH_DEBOUNCE_SECONDS, function()
        blinkStateRefreshScheduled = false
        RefreshBlinkState()
    end)
    return true
end


local function ApplyLeadAlertHint(lead)
    if not button then
        return false
    end

    InvalidateLeadAlertStateCache()
    blinkHasUnmessagedLead = true

    local leadID = type(lead) == "table" and lead.id or nil
    local alreadyReplied = type(lead) == "table" and (lead.responded or (tonumber(lead.craftAutoReplySentAt) or 0) > 0)
    if not alreadyReplied and leadID and leadID ~= lastMinimapHintLeadID then
        lastMinimapHintLeadID = leadID
        blinkOpenLeadCount = math.max(tonumber(blinkOpenLeadCount) or 0, 0) + 1
    elseif (tonumber(blinkOpenLeadCount) or 0) <= 0 then
        blinkOpenLeadCount = 1
    end

    UpdateUnreadBadge(blinkOpenLeadCount, blinkRepliedLeadCount)
    UpdateMinimapButtonOnUpdateState()
    return true
end

local function CancelLeadExpirationRefresh()
    leadExpirationTimerToken = leadExpirationTimerToken + 1
    local timerType = type(leadExpirationTimer)
    if (timerType == "table" or timerType == "userdata") and type(leadExpirationTimer.Cancel) == "function" then
        pcall(leadExpirationTimer.Cancel, leadExpirationTimer)
    end
    leadExpirationTimer = nil
    scheduledLeadExpirationAt = nil
end

ScheduleNextLeadExpirationRefresh = function()
    if not button or type(COS_GetNextMatchedMessageExpirationAt) ~= "function" then
        CancelLeadExpirationRefresh()
        return false
    end

    local ok, expirationAt = pcall(COS_GetNextMatchedMessageExpirationAt)
    expirationAt = ok and tonumber(expirationAt) or nil
    if not expirationAt or expirationAt <= 0 then
        CancelLeadExpirationRefresh()
        return false
    end

    if scheduledLeadExpirationAt and math.abs(scheduledLeadExpirationAt - expirationAt) < 0.01 and leadExpirationTimer then
        return true
    end

    local now = time and time() or 0
    if now <= 0 then
        CancelLeadExpirationRefresh()
        return false
    end

    CancelLeadExpirationRefresh()
    local delaySeconds = math.max(0.05, (expirationAt - now) + 0.05)
    leadExpirationTimerToken = leadExpirationTimerToken + 1
    local token = leadExpirationTimerToken
    scheduledLeadExpirationAt = expirationAt

    local function OnLeadExpiration()
        if token ~= leadExpirationTimerToken then
            return
        end

        leadExpirationTimer = nil
        scheduledLeadExpirationAt = nil
        PruneMatchedMessagesThrottled(true)
        if ForceRefreshBlinkState then
            ForceRefreshBlinkState()
        end
    end

    if C_Timer and type(C_Timer.NewTimer) == "function" then
        leadExpirationTimer = C_Timer.NewTimer(delaySeconds, OnLeadExpiration)
        return true
    end

    leadExpirationTimer = true
    C_Timer.After(delaySeconds, OnLeadExpiration)
    return true
end

function BearMinimum_UpdateMinimapUnreadAlert(lead)
    if type(lead) == "table" and ApplyLeadAlertHint(lead) then
        if ScheduleNextLeadExpirationRefresh then
            ScheduleNextLeadExpirationRefresh()
        end
        return true
    end

    return ScheduleBlinkStateRefresh()
end

local function PositionButton()
    if not button or not Minimap then
        return
    end

    local db = GetMinimapDB()
    local angle = math.rad(tonumber(db.angle) or DEFAULT_ANGLE)
    local radius = ((Minimap:GetWidth() or 140) / 2) + 10
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius

    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

UpdateDragPosition = function()
    if not button or not Minimap then
        return
    end

    local scale = UIParent and UIParent:GetEffectiveScale() or 1
    local cursorX, cursorY = GetCursorPosition()
    cursorX = cursorX / scale
    cursorY = cursorY / scale

    local centerX, centerY = Minimap:GetCenter()
    if not centerX or not centerY then
        return
    end

    local angle = math.deg(Atan2(cursorY - centerY, cursorX - centerX))
    GetMinimapDB().angle = angle
    PositionButton()
end

local function CreateButton()
    if button or not Minimap then
        return
    end

    button = CreateFrame("Button", "BearMinimumMinimapButton", Minimap)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:SetFrameStrata("MEDIUM")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    button:RegisterForDrag("LeftButton")
    button:EnableMouse(true)

    button.border = button:CreateTexture(nil, "BACKGROUND")
    button.border:SetSize(BORDER_SIZE, BORDER_SIZE)
    button.border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(21, 21)
    button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.icon:SetTexture("Interface\\AddOns\\BearMinimum\\Media\\BearMinimumIcon.png")
    button.icon:SetTexCoord(0.0, 1.0, 0.0, 1.0)
    if not button.iconMask then
        local mask = button:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(button.icon)
        button.icon:AddMaskTexture(mask)
        button.iconMask = mask
    end

    button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
    button.highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button.highlight:SetBlendMode("ADD")
    button.highlight:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    button.highlight:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)

    local badgeTemplate = BackdropTemplateMixin and "BackdropTemplate" or nil
    button.unreadBadge = CreateFrame("Frame", nil, button, badgeTemplate)
    button.unreadBadge:SetSize(28, 16)
    button.unreadBadge:SetPoint("TOPRIGHT", button, "TOPRIGHT", 9, 5)
    button.unreadBadge:SetFrameLevel((button:GetFrameLevel() or 1) + 8)
    if button.unreadBadge.SetBackdrop then
        button.unreadBadge:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 8,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        button.unreadBadge:SetBackdropColor(0.08, 0.05, 0.02, 0.92)
        button.unreadBadge:SetBackdropBorderColor(1, 0.82, 0, 0.95)
    end
    button.unreadBadgeText = button.unreadBadge:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    button.unreadBadgeText:SetPoint("CENTER", button.unreadBadge, "CENTER", 0, 0)
    button.unreadBadgeText:SetTextColor(1, 0.82, 0, 1)
    button.unreadBadgeText:SetText("0")
    button.unreadBadge:Hide()

    button.chatUnreadBadge = CreateFrame("Frame", nil, button, badgeTemplate)
    button.chatUnreadBadge:SetSize(20, 16)
    button.chatUnreadBadge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 6, -4)
    button.chatUnreadBadge:SetFrameLevel((button:GetFrameLevel() or 1) + 9)
    if button.chatUnreadBadge.SetBackdrop then
        button.chatUnreadBadge:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 8,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        button.chatUnreadBadge:SetBackdropColor(0.02, 0.05, 0.12, 0.92)
        button.chatUnreadBadge:SetBackdropBorderColor(0.25, 0.62, 1, 0.95)
    end
    button.chatUnreadBadgeText = button.chatUnreadBadge:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    button.chatUnreadBadgeText:SetPoint("CENTER", button.chatUnreadBadge, "CENTER", 0, 0)
    button.chatUnreadBadgeText:SetTextColor(0.5, 0.78, 1, 1)
    button.chatUnreadBadgeText:SetText("0")
    button.chatUnreadBadge:Hide()

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        blinkUnreadWhisperCount = GetUnreadWhisperCount()
        local leadState = GetLeadAlertState()
        blinkHasUnmessagedLead = leadState.hasUnmessagedLead == true
        blinkOpenLeadCount = tonumber(leadState.openCount) or 0
        blinkRepliedLeadCount = tonumber(leadState.repliedCount) or 0
        UpdateUnreadBadge(blinkOpenLeadCount, blinkRepliedLeadCount)

        BearMinimum_RenderMinimapActiveLeadsTooltip(GameTooltip, leadState)
        if _G.BearMinimum and type(_G.BearMinimum.ToggleFishingAssistant) == "function" then
            GameTooltip:AddLine("Middle-click: Fishing Assistant", 0.85, 0.85, 0.85)
            GameTooltip:Show()
        end
    end)

    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    button:SetScript("OnDragStart", function()
        dragging = true
        UpdateMinimapButtonOnUpdateState()
    end)

    button:SetScript("OnDragStop", function()
        UpdateDragPosition()
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                dragging = false
                UpdateMinimapButtonOnUpdateState()
            end)
        else
            dragging = false
            UpdateMinimapButtonOnUpdateState()
        end
    end)

    button:SetScript("OnClick", function(_, mouseButton)
        if dragging then
            return
        end

        if mouseButton == "LeftButton" then
            RecheckReadyCraftAlertsThrottled()
            local pendingReplies = SendPendingLeadAutoRepliesFromMinimap()
            if pendingReplies and pendingReplies > 0 then
                return
            end
            OpenBearMinimumChat()
            return
        end

        if mouseButton == "RightButton" then
            if BearMinimum_OrderScout_OpenSocialTab then
                BearMinimum_OrderScout_OpenSocialTab()
            end
        end

        if mouseButton == "MiddleButton" then
            local tt = _G.BearMinimum
            if tt and type(tt.ToggleFishingAssistant) == "function" then
                tt.ToggleFishingAssistant()
            end
        end
    end)

    PositionButton()
    BearMinimum_UpdateMinimapUnreadAlert()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", CreateButton)
