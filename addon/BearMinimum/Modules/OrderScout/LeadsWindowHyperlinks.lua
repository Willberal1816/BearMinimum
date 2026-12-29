-- BearMinimum OrderScout history hyperlink helpers.
-- Split out of LeadsWindow.lua to reduce top-level local pressure.

function ExtractFirstHyperlinkData(text)
    local value = tostring(text or "")
    local linkData, linkLabel = value:match("|H([^|]+)|h(.-)|h")
    if not linkData then
        return nil, nil, nil
    end

    return linkData, "|H" .. linkData .. "|h" .. (linkLabel or "") .. "|h", linkLabel
end

function IsItemHyperlink(linkData)
    return type(linkData) == "string" and linkData:match("^item:") ~= nil
end

function IsCensoredMessageHyperlink(linkData)
    return type(linkData) == "string" and linkData:match("^censoredmessage:%d+") ~= nil
end

function TextHasCensoredMessageHyperlink(text)
    return tostring(text or ""):find("|Hcensoredmessage:", 1, true) ~= nil
end

local revealedCensoredMessageTextByLineID = {}

local function GetCensoredMessageLineID(linkData)
    if not IsCensoredMessageHyperlink(linkData) then
        return nil
    end

    return tonumber(tostring(linkData):match("^censoredmessage:(%d+)"))
end

local function GetRevealedCensoredMessageText(linkData)
    local lineID = GetCensoredMessageLineID(linkData)
    if not lineID then
        return nil
    end

    local cached = revealedCensoredMessageTextByLineID[lineID]
    if type(cached) == "string" and cached ~= "" then
        return cached
    end

    if not C_ChatInfo
        or type(C_ChatInfo.IsChatLineCensored) ~= "function"
        or type(C_ChatInfo.GetChatLineText) ~= "function"
    then
        return nil
    end

    local censorOK, isCensored = pcall(C_ChatInfo.IsChatLineCensored, lineID)
    if not censorOK or isCensored == true then
        return nil
    end

    local textOK, revealedText = pcall(C_ChatInfo.GetChatLineText, lineID)
    if not textOK or type(revealedText) ~= "string" or revealedText == "" then
        return nil
    end

    revealedCensoredMessageTextByLineID[lineID] = revealedText
    return revealedText
end

local function StripVisibleChatMarkup(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|H[^|]+|h(.-)|h", "%1")
    return text
end

local function StripEmbeddedChatLinksForDisplay(text)
    text = tostring(text or "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|H[^|]+|h(.-)|h", "%1")
    return text
end

local function ClickCensoredMessageLink(owner, linkData, linkText, button)
    if not IsCensoredMessageHyperlink(linkData) then
        return false
    end

    button = button or "LeftButton"
    local fullLink = linkText
    if type(fullLink) ~= "string" or fullLink == "" or not fullLink:find("|H", 1, true) then
        fullLink = "|H" .. tostring(linkData) .. "|h[Show Message]|h"
    end

    -- Blizzard's default handler rewrites chat-frame lines; BearMinimum owns
    -- a separate saved history row. Honor the same user click but check the
    -- chat-line state itself rather than equating pcall success to a reveal.
    if type(SetItemRef) == "function" then
        pcall(SetItemRef, linkData, fullLink, button, DEFAULT_CHAT_FRAME)
    end
    local revealedText = GetRevealedCensoredMessageText(linkData)
    if revealedText then return true, revealedText end

    -- The native frame transformer may have no line to rewrite because
    -- BearMinimum suppresses native whisper rendering. Explicit uncensor is
    -- still initiated by this user's click, never by rendering/saving history.
    local lineID = GetCensoredMessageLineID(linkData)
    if lineID and C_ChatInfo and type(C_ChatInfo.UncensorChatLine) == "function" then
        pcall(C_ChatInfo.UncensorChatLine, lineID)
        revealedText = GetRevealedCensoredMessageText(linkData)
        if revealedText then return true, revealedText end
    end

    if BearMinimum and type(BearMinimum.Print) == "function" then
        BearMinimum.Print("Show Message: Blizzard cannot reveal this chat line. Its live message may no longer be available.")
    end
    return false, nil
end

function OpenBearMinimumHyperlinkRef(owner, linkData, linkText, button)
    if not linkData or linkData == "" then
        return false
    end

    if IsCensoredMessageHyperlink(linkData) then
        return ClickCensoredMessageLink(owner, linkData, linkText, button)
    end

    if IsModifiedClick and IsModifiedClick("CHATLINK") and COS_InsertActiveCustomerReplyLink then
        local fullLink = linkText
        if type(fullLink) ~= "string" or fullLink == "" or not fullLink:find("|H", 1, true) then
            fullLink = "|H" .. linkData .. "|h[" .. linkData .. "]|h"
        end
        if COS_InsertActiveCustomerReplyLink(fullLink) then
            return true
        end
    end

    if SetItemRef then
        local ok = pcall(SetItemRef, linkData, linkText or linkData, button or "LeftButton", owner or DEFAULT_CHAT_FRAME)
        if ok then
            return true
        end
    end

    if IsItemHyperlink(linkData) and ItemRefTooltip and ItemRefTooltip.SetHyperlink then
        ItemRefTooltip:SetOwner(UIParent, "ANCHOR_PRESERVE")
        ItemRefTooltip:SetHyperlink(linkData)
        ItemRefTooltip:Show()
        return true
    end

    return false
end

function ShowBearMinimumHyperlinkTooltip(owner, linkData)
    if not GameTooltip or not linkData or linkData == "" then
        return
    end

    if IsCensoredMessageHyperlink(linkData) then
        GameTooltip:SetOwner(owner, "ANCHOR_TOP")
        GameTooltip:SetText("Show Message")
        GameTooltip:AddLine("Click to reveal this censored Blizzard chat line.", 1, 1, 1, true)
        GameTooltip:Show()
        return
    end

    if not IsItemHyperlink(linkData) then
        return
    end

    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_LEFT")
    GameTooltip:SetHyperlink(linkData)
    GameTooltip:Show()
end

function CreateHoverOverlay(parent, leftRegion, rightRegion, onEnter, onLeave, onMouseUp)
    if not parent or not leftRegion then
        return nil
    end

    local overlay = CreateFrame("Button", nil, parent)
    overlay:SetFrameLevel((parent:GetFrameLevel() or 1) + 80)
    if overlay.SetFrameStrata and parent.GetFrameStrata then
        overlay:SetFrameStrata(parent:GetFrameStrata())
    end

    overlay:SetPoint("LEFT", leftRegion, "LEFT", 0, 0)
    overlay:SetPoint("RIGHT", rightRegion or leftRegion, "RIGHT", 0, 0)
    overlay:SetHeight(20)
    overlay:EnableMouse(true)
    if overlay.RegisterForClicks then
        overlay:RegisterForClicks("AnyUp")
    end

    if type(onEnter) == "function" then overlay:SetScript("OnEnter", onEnter) end
    if type(onLeave) == "function" then overlay:SetScript("OnLeave", onLeave) end
    if type(onMouseUp) == "function" then overlay:SetScript("OnMouseUp", onMouseUp) end

    return overlay
end

function CreateItemLinkOverlay(parent, leftRegion, rightRegion, text, onFallbackClick)
    local linkData, linkText, linkLabel = ExtractFirstHyperlinkData(text)
    if not linkData then
        return nil
    end

    local isCensoredLink = IsCensoredMessageHyperlink(linkData)
    local overlay = CreateHoverOverlay(parent, leftRegion, isCensoredLink and (rightRegion or leftRegion) or leftRegion,
        function(self)
            ShowBearMinimumHyperlinkTooltip(self, linkData)
        end,
        function()
            if GameTooltip then GameTooltip:Hide() end
        end,
        function(self, button)
            if button == "LeftButton" then
                if GameTooltip then GameTooltip:Hide() end
                OpenBearMinimumHyperlinkRef(self, linkData, linkText, button)
            elseif type(onFallbackClick) == "function" then
                onFallbackClick(self, button)
            end
        end
    )

    if overlay and leftRegion then
        if isCensoredLink then
            overlay:ClearAllPoints()
            overlay:SetPoint("TOPLEFT", leftRegion, "TOPLEFT", -2, 2)
            overlay:SetPoint("BOTTOMRIGHT", rightRegion or leftRegion, "BOTTOMRIGHT", 2, -2)
            overlay:SetHeight(math.max(20, math.ceil((leftRegion.GetStringHeight and leftRegion:GetStringHeight()) or 20) + 4))
            return overlay
        end

        local rawText = tostring(text or "")
        local prefixText = rawText:match("^(.-)|H[^|]+|h.-|h") or ""
        local function clean(value)
            value = tostring(value or "")
            value = value:gsub("|c%x%x%x%x%x%x%x%x", "")
            value = value:gsub("|r", "")
            value = value:gsub("|T.-|t", "")
            value = value:gsub("|A.-|a", "")
            value = value:gsub("|H[^|]+|h(.-)|h", "%1")
            return value
        end
        local measure = parent.BearMinimumLinkMeasure
        if not measure then
            measure = parent:CreateFontString(nil, "BACKGROUND", "GameFontHighlightSmall")
            measure:Hide()
            parent.BearMinimumLinkMeasure = measure
        end
        if leftRegion.GetFontObject and measure.SetFontObject then
            local fontObject = leftRegion:GetFontObject()
            if fontObject then measure:SetFontObject(fontObject) end
        end
        local function width(value)
            measure:SetText(clean(value))
            return math.ceil((measure.GetStringWidth and measure:GetStringWidth()) or 0)
        end
        local xOffset = width(prefixText)
        local linkWidth = math.max(12, width(linkLabel or linkText))
        overlay:ClearAllPoints()
        overlay:SetPoint("LEFT", leftRegion, "LEFT", xOffset, 0)
        overlay:SetWidth(linkWidth + 6)
        overlay:SetHeight(20)
    end

    return overlay
end

function CreateCensoredHistoryMessageFrame(parent, anchorRegion, row, messageText, rowHeight, rightInset)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", anchorRegion, "TOPRIGHT", 0, 0)
    frame:SetPoint("RIGHT", row, "RIGHT", tonumber(rightInset) or -12, 0)
    frame:SetHeight(math.max(20, tonumber(rowHeight) or 28))
    frame:EnableMouse(false)

    local linkData, linkText, linkLabel = ExtractFirstHyperlinkData(messageText)
    local revealedText = IsCensoredMessageHyperlink(linkData) and GetRevealedCensoredMessageText(linkData) or nil
    local cleanText = StripEmbeddedChatLinksForDisplay(revealedText or messageText)

    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.text:SetPoint("LEFT", frame, "LEFT", 0, 0)
    frame.text:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    frame.text:SetJustifyH("LEFT")
    if frame.text.SetJustifyV then frame.text:SetJustifyV("MIDDLE") end
    frame.text:SetWordWrap(false)
    frame.text:SetText(cleanText)

    if revealedText then
        CreateItemLinkOverlay(frame, frame.text, frame.text, revealedText)
        return frame
    end

    if IsCensoredMessageHyperlink(linkData) then
        local measure = frame.BearMinimumCensoredMeasure
        if not measure then
            measure = frame:CreateFontString(nil, "BACKGROUND", "GameFontHighlightSmall")
            measure:Hide()
            frame.BearMinimumCensoredMeasure = measure
        end

        local prefixText = tostring(messageText or ""):match("^(.-)|H[^|]+|h.-|h") or ""
        measure:SetText(StripVisibleChatMarkup(prefixText))
        local xOffset = math.ceil((measure.GetStringWidth and measure:GetStringWidth()) or 0)
        measure:SetText(StripVisibleChatMarkup(linkLabel or linkText or "Show Message"))
        local linkWidth = math.max(68, math.ceil((measure.GetStringWidth and measure:GetStringWidth()) or 68) + 8)

        local button = CreateFrame("Button", nil, frame)
        button:SetPoint("LEFT", frame, "LEFT", xOffset - 2, 0)
        button:SetSize(linkWidth, math.max(20, tonumber(rowHeight) or 28))
        button:RegisterForClicks("AnyUp")
        button:SetScript("OnEnter", function(self)
            ShowBearMinimumHyperlinkTooltip(self, linkData)
        end)
        button:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        button:SetScript("OnMouseUp", function(self, buttonName)
            if buttonName ~= "LeftButton" then return end
            if GameTooltip then GameTooltip:Hide() end
            local handled, newlyRevealedText = OpenBearMinimumHyperlinkRef(self, linkData, linkText, buttonName)
            if handled and type(newlyRevealedText) == "string" and newlyRevealedText ~= "" then
                frame.text:SetText(StripEmbeddedChatLinksForDisplay(newlyRevealedText))
                if frame.linkButton then
                    frame.linkButton:Hide()
                end
                CreateItemLinkOverlay(frame, frame.text, frame.text, newlyRevealedText)
            end
        end)
        frame.linkButton = button
    end

    return frame
end
