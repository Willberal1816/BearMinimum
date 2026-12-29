-- BearMinimum OrderScout customer-reply link insertion helpers.
-- Keeps Blizzard-style link handling out of LeadsWindow.lua so the main window file stays light.

local activeReplyBox
local lastReplyBox
local originalChatEditInsertLink
local originalHandleModifiedItemClick
local chatLinkHookInstalled
local modifiedClickHookInstalled
local lastInsertedLink
local lastInsertedAt = 0

local function GetTimeSafe()
    if GetTime then
        return GetTime()
    end
    return 0
end

local function IsLinkText(text)
    return type(text) == "string" and text ~= "" and text:find("|H", 1, true) ~= nil
end


local function IsReplyBoxVisible(box)
    if not box or not box.GetText or not box.Insert then
        return false
    end
    if box.IsShown and not box:IsShown() then
        return false
    end
    local parent = box.GetParent and box:GetParent() or nil
    if parent and parent.IsShown and not parent:IsShown() then
        return false
    end
    return true
end

local function IsBlizzardChatEditBox(frame)
    if not frame then
        return false
    end
    for i = 1, NUM_CHAT_WINDOWS or 0 do
        if frame == _G["ChatFrame" .. i .. "EditBox"] then
            return true
        end
    end
    return frame == (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
end

local function IsOtherTextInputFocused(box)
    local focused = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() or nil
    if not focused or focused == box then
        return false
    end

    -- If the player deliberately has Blizzard chat focused, keep Blizzard chat as
    -- the link target instead of stealing the link into BearMinimum.
    if IsBlizzardChatEditBox(focused) then
        return true
    end

    -- Do not steal links from another active edit box such as a profession search field.
    if focused.GetText and focused.SetText then
        return true
    end

    return false
end

local function GetTargetReplyBox(allowUnfocused)
    if IsReplyBoxVisible(activeReplyBox) and (not activeReplyBox.HasFocus or activeReplyBox:HasFocus()) then
        return activeReplyBox
    end

    if not allowUnfocused then
        return nil
    end

    if IsReplyBoxVisible(lastReplyBox) and not IsOtherTextInputFocused(lastReplyBox) then
        return lastReplyBox
    end

    return nil
end

local function InsertReplyLink(box, text)
    if not IsLinkText(text) or not IsReplyBoxVisible(box) then
        return false
    end

    box:Insert(text)
    lastInsertedLink = text
    lastInsertedAt = GetTimeSafe()
    return true
end

function COS_InsertActiveCustomerReplyLink(text)
    return InsertReplyLink(GetTargetReplyBox(true), text)
end

local function RecentlyInserted(text)
    return IsLinkText(text) and text == lastInsertedLink and (GetTimeSafe() - lastInsertedAt) < 0.20
end

local function InstallChatLinkHook()
    if chatLinkHookInstalled then
        return
    end
    chatLinkHookInstalled = true

    originalChatEditInsertLink = ChatEdit_InsertLink
    ChatEdit_InsertLink = function(text, ...)
        if COS_InsertActiveCustomerReplyLink(text) then
            return true
        end
        if originalChatEditInsertLink then
            return originalChatEditInsertLink(text, ...)
        end
        return false
    end
end

local function InstallModifiedClickHook()
    if modifiedClickHookInstalled then
        return
    end
    modifiedClickHookInstalled = true

    originalHandleModifiedItemClick = HandleModifiedItemClick
    HandleModifiedItemClick = function(link, ...)
        local inserted = false
        if IsModifiedClick and IsModifiedClick("CHATLINK") and IsLinkText(link) then
            inserted = COS_InsertActiveCustomerReplyLink(link)
        end

        if inserted then
            return true
        end

        if originalHandleModifiedItemClick then
            local result = originalHandleModifiedItemClick(link, ...)
            if IsModifiedClick and IsModifiedClick("CHATLINK") and IsLinkText(link) and not RecentlyInserted(link) then
                COS_InsertActiveCustomerReplyLink(link)
            end
            return result
        end

        return false
    end
end

local function GetSpellCursorLink(spellID)
    if not spellID then
        return nil
    end

    if C_Spell and type(C_Spell.GetSpellLink) == "function" then
        local ok, link = pcall(C_Spell.GetSpellLink, spellID)
        if ok and IsLinkText(link) then
            return link
        end
    end

    if GetSpellLink then
        local ok, link = pcall(GetSpellLink, spellID)
        if ok and IsLinkText(link) then
            return link
        end
    end

    return nil
end

local function GetCursorLink()
    if not GetCursorInfo then
        return nil
    end

    local cursorType, first, second = GetCursorInfo()
    if cursorType == "item" and IsLinkText(second) then
        return second
    end
    if cursorType == "spell" then
        return GetSpellCursorLink(first or second)
    end

    return nil
end

local function InsertCursorLink(box)
    local link = GetCursorLink()
    if not InsertReplyLink(box, link) then
        return false
    end
    if ClearCursor then
        ClearCursor()
    end
    return true
end

function COS_EnableCustomerReplyBoxItemLinks(replyBox)
    if not replyBox then
        return
    end

    InstallChatLinkHook()
    InstallModifiedClickHook()

    if replyBox.SetHyperlinksEnabled then
        replyBox:SetHyperlinksEnabled(true)
    end
    if replyBox.EnableMouse then
        replyBox:EnableMouse(true)
    end

    lastReplyBox = replyBox

    if replyBox.HookScript then
        replyBox:HookScript("OnEditFocusGained", function(self)
            activeReplyBox = self
            lastReplyBox = self
        end)
        replyBox:HookScript("OnEditFocusLost", function(self)
            if activeReplyBox == self then
                activeReplyBox = nil
            end
            lastReplyBox = self
        end)
        replyBox:HookScript("OnMouseDown", function(self)
            activeReplyBox = self
            lastReplyBox = self
        end)
        replyBox:HookScript("OnMouseUp", function(self)
            activeReplyBox = self
            lastReplyBox = self
            InsertCursorLink(self)
        end)
        replyBox:HookScript("OnReceiveDrag", function(self)
            activeReplyBox = self
            lastReplyBox = self
            InsertCursorLink(self)
        end)
    end
end
