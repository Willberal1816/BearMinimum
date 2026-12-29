-- BearMinimum OrderScout leads window chrome helpers.
-- Split out of LeadsWindow.lua to keep the main file below Lua local-variable limits.

-- Blizzard-style window/table colors for BearMinimum surfaces.
COS_NATIVE_TABLE_HEADER_R, COS_NATIVE_TABLE_HEADER_G, COS_NATIVE_TABLE_HEADER_B = 40 / 255, 35 / 255, 31 / 255
COS_NATIVE_TABLE_LIST_R, COS_NATIVE_TABLE_LIST_G, COS_NATIVE_TABLE_LIST_B = 32 / 255, 30 / 255, 28 / 255
COS_NATIVE_TABLE_BORDER_R, COS_NATIVE_TABLE_BORDER_G, COS_NATIVE_TABLE_BORDER_B = 0.32, 0.30, 0.27
COS_WINDOW_NAME = "BearMinimumOrderScoutLeadsWindow"
COS_WINDOW_FALLBACK_LEFT = 16
COS_WINDOW_FALLBACK_TOP = -104
COS_WINDOW_PANEL_STRATA = "DIALOG"
COS_MAIN_WINDOW_WIDTH = 820
COS_MAIN_WINDOW_HEIGHT = 640
COS_MAIN_SCROLL_CONTENT_HEIGHT = 548
COS_CHAT_SHORTCUT_KEY = "CTRL-C"
COS_CHAT_SHORTCUT_BUTTON_NAME = "BearMinimumOpenChatsShortcutButton"
COS_MOVING_WINDOW_ALPHA = 0.30
COS_STATIONARY_WINDOW_ALPHA = 1.00

function COS_UpdateBearMinimumMovementAlpha(frameObject, moving)
    if not frameObject or not frameObject.SetAlpha then
        return
    end

    frameObject:SetAlpha(moving and COS_MOVING_WINDOW_ALPHA or COS_STATIONARY_WINDOW_ALPHA)
end

function COS_InstallBearMinimumMovementAlpha(frameObject)
    if not frameObject or frameObject.BearMinimumMovementAlphaDriver then
        return
    end

    local driver = CreateFrame("Frame", nil, frameObject)
    driver:RegisterEvent("PLAYER_STARTED_MOVING")
    driver:RegisterEvent("PLAYER_STOPPED_MOVING")
    driver:SetScript("OnEvent", function(_, eventName)
        COS_UpdateBearMinimumMovementAlpha(frameObject, eventName == "PLAYER_STARTED_MOVING")
    end)
    frameObject.BearMinimumMovementAlphaDriver = driver
    COS_UpdateBearMinimumMovementAlpha(frameObject)
end
local chatShortcutPending = false
local chatShortcutButton = CreateFrame("Button", COS_CHAT_SHORTCUT_BUTTON_NAME, UIParent)
chatShortcutButton:SetScript("OnClick", function()
    if BearMinimum_OrderScout_ToggleChatTab then
        BearMinimum_OrderScout_ToggleChatTab()
    end
end)
chatShortcutButton:Hide()

local chatShortcutEvents = CreateFrame("Frame")

local function COS_ApplyBearMinimumChatShortcut()
    if InCombatLockdown and InCombatLockdown() then
        chatShortcutPending = true
        return
    end

    -- Non-persistent override binding prevents PLAYER_LOGIN from wiping bindings-cache.wtf.
    if ClearOverrideBindings then
        ClearOverrideBindings(chatShortcutEvents)
    end
    if SetOverrideBindingClick then
        SetOverrideBindingClick(chatShortcutEvents, true, COS_CHAT_SHORTCUT_KEY, COS_CHAT_SHORTCUT_BUTTON_NAME, "LeftButton")
    end
    chatShortcutPending = false
end

chatShortcutEvents:RegisterEvent("PLAYER_LOGIN")
chatShortcutEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
chatShortcutEvents:SetScript("OnEvent", function(_, eventName)
    if eventName == "PLAYER_REGEN_ENABLED" and not chatShortcutPending then
        return
    end
    COS_ApplyBearMinimumChatShortcut()
end)

function COS_SetNativeTableListTexture(texture, alpha)
    if texture and texture.SetColorTexture then
        texture:SetColorTexture(COS_NATIVE_TABLE_LIST_R, COS_NATIVE_TABLE_LIST_G, COS_NATIVE_TABLE_LIST_B, alpha or 0.94)
    end
end

function COS_SetNativeTableHoverTexture(texture)
    if texture and texture.SetColorTexture then
        texture:SetColorTexture(0.09, 0.24, 0.43, 0.92)
    end
end

function COS_SetNativeTableSelectedTexture(texture)
    if texture and texture.SetColorTexture then
        texture:SetColorTexture(0.07, 0.20, 0.38, 0.96)
    end
end

function COS_SetNativeTableUnreadTexture(texture)
    if texture and texture.SetColorTexture then
        texture:SetColorTexture(0.20, 0.15, 0.05, 0.86)
    end
end

function COS_SetSocialRowVisual(row, state)
    local texture = row and row.background
    if not texture then
        return
    end
    if state == "hover" then
        COS_SetNativeTableHoverTexture(texture)
    elseif state == "selected" then
        COS_SetNativeTableSelectedTexture(texture)
    elseif state == "unread" then
        COS_SetNativeTableUnreadTexture(texture)
    else
        COS_SetNativeTableListTexture(texture, 0.72)
    end
end


function COS_RaiseBearMinimumWindow(frameObject)
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    if not frameObject then
        return
    end

    if frameObject.SetFrameStrata then
        frameObject:SetFrameStrata(COS_WINDOW_PANEL_STRATA)
    end

    if frameObject.SetToplevel then
        frameObject:SetToplevel(true)
    end

    if frameObject.Raise then
        frameObject:Raise()
    end

    if COS_RefreshWindowCloseButton then
        COS_RefreshWindowCloseButton(frameObject)
    end
    return true
end
function COS_RegisterBearMinimumUIPanel(frameObject)
    if not frameObject or frameObject.BearMinimumUIPanelRegistered then
        return
    end

    if not (UIPanelWindows and COS_WINDOW_NAME) then
        frameObject.BearMinimumUIPanelRegistered = false
        return
    end

    -- Let Blizzard's UIPanel manager place BearMinimum beside native panels
    -- such as Contacts instead of overlapping them. This matches the verified
    -- BearMinimum panel behavior and keeps BearMinimum feeling native.
    UIPanelWindows[COS_WINDOW_NAME] = {
        area = "left",
        pushable = 1,
        whileDead = 1,
    }

    if frameObject.SetAttribute then
        frameObject:SetAttribute("UIPanelLayout-defined", true)
        frameObject:SetAttribute("UIPanelLayout-enabled", true)
        frameObject:SetAttribute("UIPanelLayout-area", "left")
        frameObject:SetAttribute("UIPanelLayout-pushable", 1)
        frameObject:SetAttribute("UIPanelLayout-whileDead", true)
        frameObject:SetAttribute("UIPanelLayout-allowOtherPanels", nil)
    end

    if SetUIPanelAttribute then
        SetUIPanelAttribute(frameObject, "area", "left")
        SetUIPanelAttribute(frameObject, "pushable", 1)
        SetUIPanelAttribute(frameObject, "whileDead", 1)
        SetUIPanelAttribute(frameObject, "allowOtherPanels", nil)
    end

    frameObject.BearMinimumUIPanelRegistered = true
end

function COS_PositionBearMinimumFallback(frameObject)
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    if not frameObject then
        return
    end

    frameObject:ClearAllPoints()

    local characterFrame = _G and _G.CharacterFrame
    if characterFrame and characterFrame.GetPoint then
        local point, relativeTo, relativePoint, xOffset, yOffset = characterFrame:GetPoint(1)
        if point == "TOPLEFT" and relativeTo and relativePoint == "TOPLEFT" then
            frameObject:SetPoint("TOPLEFT", relativeTo, "TOPLEFT", xOffset or COS_WINDOW_FALLBACK_LEFT, yOffset or COS_WINDOW_FALLBACK_TOP)
            return
        end
    end

    frameObject:SetPoint("TOPLEFT", UIParent, "TOPLEFT", COS_WINDOW_FALLBACK_LEFT, COS_WINDOW_FALLBACK_TOP)
    return true
end

function COS_PositionBearMinimumAuctionHouseFallbackSoon(frameObject)
    if not frameObject then
        return
    end

    local function reposition()
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        if not (frameObject and frameObject.IsShown and frameObject:IsShown()) then
            return
        end
        if frameObject.BearMinimumAuctionHouseLifecycleActive ~= true then
            return
        end
        COS_PositionBearMinimumFallback(frameObject)
        COS_RaiseBearMinimumWindow(frameObject)
        if COS_RefreshWindowCloseButton then
            COS_RefreshWindowCloseButton(frameObject)
        end
    end

    reposition()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, reposition)
        C_Timer.After(0.05, reposition)
        C_Timer.After(0.2, reposition)
        C_Timer.After(0.6, reposition)
    end
end

local function COS_UpdateAddressBookLayoutSoon()
    if not BearMinimum_AddressBook_UpdateLayout then return end
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if BearMinimum_AddressBook_UpdateLayout then
                BearMinimum_AddressBook_UpdateLayout()
            end
        end)
    else
        BearMinimum_AddressBook_UpdateLayout()
    end
end

local function COS_RefreshBearMinimumWindowSoon(frameObject)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if frameObject and frameObject:IsShown() and COS_RefreshWindowCloseButton then
                COS_RefreshWindowCloseButton(frameObject)
            end
        end)
    end
end

function COS_ShowBearMinimumWindow(frameObject)
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    if not frameObject then
        return
    end

    COS_RegisterBearMinimumUIPanel(frameObject)

    if ShowUIPanel and UIPanelWindows and UIPanelWindows[COS_WINDOW_NAME] then
        ShowUIPanel(frameObject)
        if frameObject:IsShown() then
            COS_RaiseBearMinimumWindow(frameObject)
            COS_RefreshBearMinimumWindowSoon(frameObject)
            if frameObject.BearMinimumAuctionHouseLifecycleActive and COS_PositionBearMinimumAuctionHouseFallbackSoon then
                COS_PositionBearMinimumAuctionHouseFallbackSoon(frameObject)
            end
            COS_UpdateAddressBookLayoutSoon()
            return true
        end
    end

    COS_PositionBearMinimumFallback(frameObject)
    frameObject:Show()
    COS_RaiseBearMinimumWindow(frameObject)
    COS_RefreshBearMinimumWindowSoon(frameObject)
    if frameObject.BearMinimumAuctionHouseLifecycleActive and COS_PositionBearMinimumAuctionHouseFallbackSoon then
        COS_PositionBearMinimumAuctionHouseFallbackSoon(frameObject)
    end
    COS_UpdateAddressBookLayoutSoon()
    return true
end
function COS_HideBearMinimumWindow(frameObject)
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    if not frameObject then
        return
    end

    if HideUIPanel and UIPanelWindows and UIPanelWindows[COS_WINDOW_NAME] then
        HideUIPanel(frameObject)
    else
        frameObject:Hide()
    end
    COS_UpdateAddressBookLayoutSoon()
    return true
end


function COS_SetBearMinimumPortrait(frameObject)
    if not frameObject then
        return
    end

    local iconPath = "Interface\\AddOns\\BearMinimum\\Media\\BearMinimumIcon.png"
    local portrait = frameObject.portrait
    local frameName = frameObject.GetName and frameObject:GetName() or nil

    if not portrait and frameName then
        portrait = _G[frameName .. "Portrait"]
    end
    if not portrait and frameObject.PortraitContainer and frameObject.PortraitContainer.portrait then
        portrait = frameObject.PortraitContainer.portrait
    end

    if frameObject.PortraitContainer then
        frameObject.PortraitContainer:SetAlpha(1)
        frameObject.PortraitContainer:Show()
    end

    if portrait then
        portrait:SetAlpha(1)

        if not frameObject.BearMinimumPortraitBg then
            local bgParent = portrait:GetParent() or frameObject.PortraitContainer or frameObject
            local bg = bgParent:CreateTexture(nil, "ARTWORK", nil, -2)
            bg:SetColorTexture(0.065, 0.055, 0.045, 0.98)
            bg:SetAllPoints(portrait)

            if bg.AddMaskTexture and bgParent.CreateMaskTexture then
                local mask = bgParent:CreateMaskTexture(nil, "ARTWORK")
                mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                mask:SetAllPoints(bg)
                bg:AddMaskTexture(mask)
                frameObject.BearMinimumPortraitBgMask = mask
            else
                bg:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
                bg:SetVertexColor(0.065, 0.055, 0.045, 0.98)
            end

            frameObject.BearMinimumPortraitBg = bg
        else
            frameObject.BearMinimumPortraitBg:ClearAllPoints()
            frameObject.BearMinimumPortraitBg:SetAllPoints(portrait)
            if frameObject.BearMinimumPortraitBgMask then
                frameObject.BearMinimumPortraitBgMask:ClearAllPoints()
                frameObject.BearMinimumPortraitBgMask:SetAllPoints(frameObject.BearMinimumPortraitBg)
            end
        end
        frameObject.BearMinimumPortraitBg:Show()
        if frameObject.BearMinimumPortraitBgMask then
            frameObject.BearMinimumPortraitBgMask:Show()
        end

        if SetPortraitToTexture then
            local ok = pcall(SetPortraitToTexture, portrait, iconPath)
            if not ok then
                pcall(SetPortraitToTexture, frameObject, iconPath)
            end
        end

        if portrait.SetDrawLayer then
            portrait:SetDrawLayer("ARTWORK", 1)
        end
        portrait:SetTexture(iconPath)
        if portrait.SetTexCoord then
            portrait:SetTexCoord(0, 1, 0, 1)
        end
        portrait:Show()
    end
end


local function COS_PrepareWindowCloseButton(closeButton, targetFrame)
    if not closeButton or not targetFrame then
        return
    end

    closeButton:ClearAllPoints()
    closeButton:SetParent(targetFrame)
    closeButton:SetSize(32, 32)
    closeButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    closeButton:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    closeButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    closeButton:SetDisabledTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
    closeButton:SetPoint("TOPRIGHT", targetFrame, "TOPRIGHT", 4, 4)
    closeButton:SetFrameStrata(targetFrame:GetFrameStrata() or "DIALOG")
    closeButton:SetFrameLevel((targetFrame:GetFrameLevel() or 1) + 1000)
    closeButton:EnableMouse(true)
    if closeButton.Raise then
        closeButton:Raise()
    end
    closeButton:SetShown(targetFrame:IsShown())
end

function COS_RefreshWindowCloseButton(targetFrame)
    if targetFrame and targetFrame.BearMinimumCloseButton then
        COS_PrepareWindowCloseButton(targetFrame.BearMinimumCloseButton, targetFrame)
    end
end

function COS_EnsureWindowCloseButton(targetFrame, buttonName, onClick)
    if not targetFrame then
        return
    end

    if not targetFrame.BearMinimumCloseButton then
        local templateClose = targetFrame.CloseButton
            or targetFrame.closeButton
            or _G[((targetFrame.GetName and targetFrame:GetName()) or "") .. "CloseButton"]
        if templateClose then
            templateClose:Hide()
            templateClose:SetScript("OnClick", nil)
        end

        local closeButton = CreateFrame("Button", buttonName, targetFrame, "UIPanelCloseButton")
        closeButton:SetScript("OnClick", function()
            if onClick then
                onClick()
            else
                targetFrame:Hide()
            end
        end)

        closeButton:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(CLOSE or "Close")
                GameTooltip:Show()
            end
        end)
        closeButton:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)

        targetFrame.BearMinimumCloseButton = closeButton
        targetFrame.CloseButton = closeButton
        targetFrame.closeButton = closeButton

        targetFrame:HookScript("OnHide", function()
            if targetFrame.BearMinimumCloseButton then
                targetFrame.BearMinimumCloseButton:Hide()
            end
        end)

        targetFrame:HookScript("OnShow", function()
            COS_RefreshWindowCloseButton(targetFrame)
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    if targetFrame and targetFrame:IsShown() then
                        COS_RefreshWindowCloseButton(targetFrame)
                    end
                end)
            end
        end)
    end

    local templateClose = _G[((targetFrame.GetName and targetFrame:GetName()) or "") .. "CloseButton"]
    if templateClose and templateClose ~= targetFrame.BearMinimumCloseButton then
        templateClose:Hide()
        templateClose:SetScript("OnClick", nil)
    end

    COS_PrepareWindowCloseButton(targetFrame.BearMinimumCloseButton, targetFrame)
end
function COS_ApplyBlizzardWindowTemplate(frameObject)
    if not frameObject then
        return
    end

    COS_InstallBearMinimumMovementAlpha(frameObject)

    if frameObject.SetBackdropColor then
        frameObject:SetBackdropColor(0.090, 0.070, 0.050, 0.88)
    end
    if frameObject.SetBackdropBorderColor then
        frameObject:SetBackdropBorderColor(0.78, 0.58, 0.18, 1)
    end

    -- Keep the PortraitFrameTemplate shell, but use the accepted OrderScout portrait.
    COS_SetBearMinimumPortrait(frameObject)

    if not frameObject.BearMinimumMainInset then
        local inset = CreateFrame("Frame", nil, frameObject, "InsetFrameTemplate3")
        inset:SetFrameStrata(frameObject:GetFrameStrata())
        inset:SetFrameLevel(math.max(1, (frameObject:GetFrameLevel() or 1) - 1))
        frameObject.BearMinimumMainInset = inset

        local marble = inset:CreateTexture(nil, "BACKGROUND")
        marble:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", true, true)
        marble:SetVertexColor(0.36, 0.29, 0.20, 0.70)
        marble:SetHorizTile(true)
        marble:SetVertTile(true)
        marble:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4)
        marble:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -4, 4)
        frameObject.BearMinimumMainInsetBg = marble
    else
        frameObject.BearMinimumMainInset:SetParent(frameObject)
        frameObject.BearMinimumMainInset:SetFrameStrata(frameObject:GetFrameStrata())
        frameObject.BearMinimumMainInset:SetFrameLevel(math.max(1, (frameObject:GetFrameLevel() or 1) - 1))
    end

    frameObject.BearMinimumMainInset:ClearAllPoints()
    frameObject.BearMinimumMainInset:SetPoint("TOPLEFT", frameObject, "TOPLEFT", 11, -77)
    frameObject.BearMinimumMainInset:SetPoint("BOTTOMRIGHT", frameObject, "BOTTOMRIGHT", -13, 34)
    frameObject.BearMinimumMainInset:Show()

    -- Keep a Blizzard-style inset around the working area so each workspace reads
    -- more like a native panel instead of a flat dark rectangle.
    if not frameObject.BearMinimumContentPane then
        local pane = CreateFrame("Frame", nil, frameObject.BearMinimumMainInset, "InsetFrameTemplate3")
        pane:SetFrameStrata(frameObject:GetFrameStrata())
        pane:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 2)
        frameObject.BearMinimumContentPane = pane

        local paneBg = pane:CreateTexture(nil, "BACKGROUND")
        COS_SetNativeTableListTexture(paneBg, 0.93)
        paneBg:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -4)
        paneBg:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -4, 4)
        frameObject.BearMinimumContentPaneBg = paneBg
    else
        frameObject.BearMinimumContentPane:SetParent(frameObject.BearMinimumMainInset)
        frameObject.BearMinimumContentPane:SetFrameStrata(frameObject:GetFrameStrata())
        frameObject.BearMinimumContentPane:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 2)
    end

    frameObject.BearMinimumContentPane:ClearAllPoints()
    frameObject.BearMinimumContentPane:SetPoint("TOPLEFT", frameObject.BearMinimumMainInset, "TOPLEFT", 4, -8)
    frameObject.BearMinimumContentPane:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumMainInset, "BOTTOMRIGHT", -4, 6)
    frameObject.BearMinimumContentPane:Show()

    if frameObject.BearMinimumContentPaneBg then
        frameObject.BearMinimumContentPaneBg:ClearAllPoints()
        frameObject.BearMinimumContentPaneBg:SetPoint("TOPLEFT", frameObject.BearMinimumContentPane, "TOPLEFT", 4, -4)
        frameObject.BearMinimumContentPaneBg:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumContentPane, "BOTTOMRIGHT", -4, 4)
        COS_SetNativeTableListTexture(frameObject.BearMinimumContentPaneBg, 0.93)
        frameObject.BearMinimumContentPaneBg:SetAlpha(1)
        frameObject.BearMinimumContentPaneBg:Show()
    end

    if not frameObject.BearMinimumTabRailBg then
        local tabRail = frameObject:CreateTexture(nil, "BACKGROUND")
        tabRail:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumTabRailBg = tabRail

        local topLine = frameObject:CreateTexture(nil, "ARTWORK")
        topLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumTabRailTopLine = topLine

        local bottomLine = frameObject:CreateTexture(nil, "ARTWORK")
        bottomLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumTabRailBottomLine = bottomLine

        local footerLine = frameObject:CreateTexture(nil, "ARTWORK")
        footerLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumFooterLine = footerLine

        local bottomRail = frameObject:CreateTexture(nil, "BACKGROUND")
        bottomRail:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumBottomTabRailBg = bottomRail

        local bottomRailLine = frameObject:CreateTexture(nil, "ARTWORK")
        bottomRailLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        frameObject.BearMinimumBottomTabRailLine = bottomRailLine

        local topShelf = CreateFrame("Frame", nil, frameObject, "InsetFrameTemplate3")
        topShelf:SetFrameStrata(frameObject:GetFrameStrata())
        topShelf:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 1)
        frameObject.BearMinimumTopTabShelf = topShelf

        local topShelfBg = topShelf:CreateTexture(nil, "BACKGROUND")
        topShelfBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        topShelfBg:SetPoint("TOPLEFT", topShelf, "TOPLEFT", 4, -4)
        topShelfBg:SetPoint("BOTTOMRIGHT", topShelf, "BOTTOMRIGHT", -4, 4)
        frameObject.BearMinimumTopTabShelfBg = topShelfBg

        local bottomShelf = CreateFrame("Frame", nil, frameObject, "InsetFrameTemplate3")
        bottomShelf:SetFrameStrata(frameObject:GetFrameStrata())
        bottomShelf:SetFrameLevel((frameObject:GetFrameLevel() or 1) + 1)
        frameObject.BearMinimumBottomTabShelf = bottomShelf

        local bottomShelfBg = bottomShelf:CreateTexture(nil, "BACKGROUND")
        bottomShelfBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bottomShelfBg:SetPoint("TOPLEFT", bottomShelf, "TOPLEFT", 4, -4)
        bottomShelfBg:SetPoint("BOTTOMRIGHT", bottomShelf, "BOTTOMRIGHT", -4, 4)
        frameObject.BearMinimumBottomTabShelfBg = bottomShelfBg
    end

    if frameObject.BearMinimumTopTabShelf then
        frameObject.BearMinimumTopTabShelf:ClearAllPoints()
        frameObject.BearMinimumTopTabShelf:SetPoint("BOTTOMLEFT", frameObject.BearMinimumContentPane, "TOPLEFT", -1, -1)
        frameObject.BearMinimumTopTabShelf:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumContentPane, "TOPRIGHT", 1, -1)
        frameObject.BearMinimumTopTabShelf:SetHeight(30)
        frameObject.BearMinimumTopTabShelf:Show()
    end

    if frameObject.BearMinimumTopTabShelfBg then
        frameObject.BearMinimumTopTabShelfBg:SetColorTexture(0.050, 0.043, 0.036, 0.82)
        frameObject.BearMinimumTopTabShelfBg:Show()
    end

    frameObject.BearMinimumTabRailBg:ClearAllPoints()
    frameObject.BearMinimumTabRailBg:SetPoint("BOTTOMLEFT", frameObject.BearMinimumContentPane, "TOPLEFT", 0, 0)
    frameObject.BearMinimumTabRailBg:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumContentPane, "TOPRIGHT", 0, 0)
    frameObject.BearMinimumTabRailBg:SetHeight(28)
    frameObject.BearMinimumTabRailBg:SetColorTexture(0.060, 0.050, 0.040, 0.34)
    frameObject.BearMinimumTabRailBg:Show()

    frameObject.BearMinimumTabRailTopLine:ClearAllPoints()
    frameObject.BearMinimumTabRailTopLine:SetPoint("BOTTOMLEFT", frameObject.BearMinimumTabRailBg, "TOPLEFT", 0, 0)
    frameObject.BearMinimumTabRailTopLine:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumTabRailBg, "TOPRIGHT", 0, 0)
    frameObject.BearMinimumTabRailTopLine:SetHeight(1)
    frameObject.BearMinimumTabRailTopLine:SetColorTexture(0.80, 0.56, 0.16, 0.45)
    frameObject.BearMinimumTabRailTopLine:Show()

    frameObject.BearMinimumTabRailBottomLine:ClearAllPoints()
    frameObject.BearMinimumTabRailBottomLine:SetPoint("TOPLEFT", frameObject.BearMinimumContentPane, "TOPLEFT", 0, 0)
    frameObject.BearMinimumTabRailBottomLine:SetPoint("TOPRIGHT", frameObject.BearMinimumContentPane, "TOPRIGHT", 0, 0)
    frameObject.BearMinimumTabRailBottomLine:SetHeight(1)
    frameObject.BearMinimumTabRailBottomLine:SetColorTexture(0, 0, 0, 0.86)
    frameObject.BearMinimumTabRailBottomLine:Show()

    frameObject.BearMinimumFooterLine:ClearAllPoints()
    frameObject.BearMinimumFooterLine:SetPoint("BOTTOMLEFT", frameObject.BearMinimumContentPane, "BOTTOMLEFT", 0, 0)
    frameObject.BearMinimumFooterLine:SetPoint("BOTTOMRIGHT", frameObject.BearMinimumContentPane, "BOTTOMRIGHT", 0, 0)
    frameObject.BearMinimumFooterLine:SetHeight(1)
    frameObject.BearMinimumFooterLine:SetColorTexture(0.80, 0.56, 0.16, 0.34)
    frameObject.BearMinimumFooterLine:Show()

    if frameObject.BearMinimumBottomTabShelf then
        frameObject.BearMinimumBottomTabShelf:Hide()
    end
    if frameObject.BearMinimumBottomTabShelfBg then
        frameObject.BearMinimumBottomTabShelfBg:Hide()
    end
    if frameObject.BearMinimumBottomTabRailBg then
        frameObject.BearMinimumBottomTabRailBg:Hide()
    end
    if frameObject.BearMinimumBottomTabRailLine then
        frameObject.BearMinimumBottomTabRailLine:Hide()
    end
end

function COS_GetNativeScrollBar(scrollFrame)
    if not scrollFrame then
        return nil
    end

    local scrollName = scrollFrame.GetName and scrollFrame:GetName()
    return scrollFrame.ScrollBar
        or scrollFrame.Scrollbar
        or scrollFrame.scrollBar
        or (scrollName and _G[scrollName .. "ScrollBar"])
end

function COS_GetNativeScrollButton(scrollBar, scrollFrame, suffix, fieldName)
    if scrollBar then
        local button = scrollBar[fieldName]
            or scrollBar[suffix]
            or scrollBar[string.lower(suffix or "")]
        if button then
            return button
        end
    end

    local scrollName = scrollFrame and scrollFrame.GetName and scrollFrame:GetName()
    return scrollName and _G[scrollName .. "ScrollBar" .. suffix]
end

function COS_HideNativeScrollButton(button)
    if button then
        button:Hide()
        button:SetAlpha(0)
        button:EnableMouse(false)
    end
end

function COS_UpdateNativeScrollBarVisibility(scrollFrame, scrollBar)
    if not scrollFrame or not scrollBar then
        return
    end

    local range = scrollFrame.GetVerticalScrollRange and (scrollFrame:GetVerticalScrollRange() or 0) or 0
    local shouldShow = range > 0
    scrollBar:SetShown(shouldShow)
    if scrollBar.BearMinimumNativeTrack then
        scrollBar.BearMinimumNativeTrack:SetShown(shouldShow)
    end
end

function COS_UpdateStableScrollChildWidth(scrollFrame)
    if not scrollFrame then
        return
    end

    local child = scrollFrame.BearMinimumStableScrollChild
    if not child then
        return
    end

    local width = scrollFrame.BearMinimumStableScrollWidth or 0
    local currentWidth = scrollFrame.GetWidth and (scrollFrame:GetWidth() or 0) or 0
    local minWidth = scrollFrame.BearMinimumStableScrollMinWidth or 1

    -- Blizzard scroll frames can report a slightly different effective child width
    -- once the native scrollbar wakes up after the first mouse-wheel scroll. Keep
    -- the largest known width so right-anchored controls do not visibly jump.
    width = math.max(width, currentWidth, minWidth)
    if width < 1 then
        return
    end

    width = math.floor(width + 0.5)
    scrollFrame.BearMinimumStableScrollWidth = width
    child:SetWidth(width)
end

function COS_SetStableScrollChild(scrollFrame, child, minWidth)
    if not scrollFrame or not child then
        return
    end

    scrollFrame.BearMinimumStableScrollChild = child
    scrollFrame.BearMinimumStableScrollMinWidth = minWidth or child:GetWidth() or 1

    child:ClearAllPoints()
    child:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetScrollChild(child)
    COS_UpdateStableScrollChildWidth(scrollFrame)

    if not scrollFrame.BearMinimumStableScrollHooked then
        scrollFrame:HookScript("OnShow", COS_UpdateStableScrollChildWidth)
        scrollFrame:HookScript("OnSizeChanged", COS_UpdateStableScrollChildWidth)
        scrollFrame.BearMinimumStableScrollHooked = true
    end
end

function COS_StyleNativeScrollFrame(scrollFrame, ownerFrame, offsetX, topOffset, bottomOffset)
    if not scrollFrame then
        return
    end

    local scrollBar = COS_GetNativeScrollBar(scrollFrame)
    if not scrollBar then
        return
    end

    offsetX = offsetX or 2
    topOffset = topOffset or -2
    bottomOffset = bottomOffset or 2

    scrollBar:ClearAllPoints()
    scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", offsetX, topOffset)
    scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", offsetX, bottomOffset)
    scrollBar:SetWidth(10)

    if scrollBar.SetFrameStrata and ownerFrame and ownerFrame.GetFrameStrata then
        scrollBar:SetFrameStrata(ownerFrame:GetFrameStrata())
    end
    if scrollBar.SetFrameLevel then
        local ownerLevel = ownerFrame and ownerFrame.GetFrameLevel and ownerFrame:GetFrameLevel() or 1
        scrollBar:SetFrameLevel(ownerLevel + 28)
    end

    COS_HideNativeScrollButton(COS_GetNativeScrollButton(scrollBar, scrollFrame, "ScrollUpButton", "ScrollUpButton"))
    COS_HideNativeScrollButton(COS_GetNativeScrollButton(scrollBar, scrollFrame, "ScrollDownButton", "ScrollDownButton"))

    local thumb = scrollBar.ThumbTexture or scrollBar.thumbTexture
    if not thumb then
        local scrollName = scrollFrame.GetName and scrollFrame:GetName()
        thumb = scrollName and _G[scrollName .. "ScrollBarThumbTexture"]
    end
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
        if thumb.SetColorTexture then
            thumb:SetColorTexture(0.42, 0.42, 0.42, 0.82)
        end
        thumb:SetWidth(8)
        thumb:SetVertexColor(1, 1, 1, 1)
    end

    if not scrollBar.BearMinimumNativeTrack then
        local track = scrollBar:CreateTexture(nil, "BACKGROUND")
        track:SetTexture("Interface\\Buttons\\WHITE8X8")
        track:SetColorTexture(0.015, 0.015, 0.015, 0.55)
        scrollBar.BearMinimumNativeTrack = track
    end

    scrollBar.BearMinimumNativeTrack:ClearAllPoints()
    scrollBar.BearMinimumNativeTrack:SetPoint("TOP", scrollBar, "TOP", 0, 0)
    scrollBar.BearMinimumNativeTrack:SetPoint("BOTTOM", scrollBar, "BOTTOM", 0, 0)
    scrollBar.BearMinimumNativeTrack:SetWidth(4)

    if not scrollFrame.BearMinimumNativeScrollbarStyled then
        scrollFrame:HookScript("OnScrollRangeChanged", function(self)
            COS_UpdateNativeScrollBarVisibility(self, COS_GetNativeScrollBar(self))
        end)
        scrollFrame.BearMinimumNativeScrollbarStyled = true
    end

    COS_UpdateNativeScrollBarVisibility(scrollFrame, scrollBar)
end


function COS_StyleMainNavTab(button, selected)
    if not button then
        return
    end

    if PanelTemplates_TabResize then
        PanelTemplates_TabResize(button, 0)
    end

    if selected and PanelTemplates_SelectTab then
        PanelTemplates_SelectTab(button)
    elseif PanelTemplates_DeselectTab then
        PanelTemplates_DeselectTab(button)
    end

    if not button.BearMinimumSelectedGlow then
        local glow = button:CreateTexture(nil, "OVERLAY")
        glow:SetTexture("Interface\\Buttons\\UI-Panel-Tab-Highlight")
        glow:SetBlendMode("ADD")
        glow:SetPoint("TOPLEFT", button, "TOPLEFT", 6, -2)
        glow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -6, 2)
        glow:SetVertexColor(1, 0.82, 0, 0.55)
        button.BearMinimumSelectedGlow = glow
    end

    button.BearMinimumSelectedGlow:SetShown(selected and true or false)

    if not button.BearMinimumNativeTopLine then
        local topLine = button:CreateTexture(nil, "OVERLAY")
        topLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        topLine:SetPoint("TOPLEFT", button, "TOPLEFT", 12, -4)
        topLine:SetPoint("TOPRIGHT", button, "TOPRIGHT", -12, -4)
        topLine:SetHeight(1)
        button.BearMinimumNativeTopLine = topLine

        local shade = button:CreateTexture(nil, "BACKGROUND")
        shade:SetTexture("Interface\\Buttons\\WHITE8X8")
        shade:SetPoint("TOPLEFT", button, "TOPLEFT", 10, -6)
        shade:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -10, 5)
        button.BearMinimumNativeShade = shade
    end

    button.BearMinimumNativeTopLine:SetColorTexture(1, 0.82, 0, selected and 0.55 or 0.10)
    button.BearMinimumNativeTopLine:SetShown(true)
    button.BearMinimumNativeShade:SetColorTexture(0.16, 0.11, 0.04, selected and 0.16 or 0.03)
    button.BearMinimumNativeShade:SetShown(true)

    local textRegion = button:GetFontString()
    if textRegion then
        textRegion:ClearAllPoints()
        textRegion:SetPoint("CENTER", button, "CENTER", 0, selected and -2 or -3)
        textRegion:SetTextColor(1, 0.82, 0, 1)
        if textRegion.SetFontObject then
            textRegion:SetFontObject(GameFontNormalSmall)
        end
    end

    if button.SetNormalFontObject then
        button:SetNormalFontObject("GameFontNormalSmall")
    end
    if button.SetHighlightFontObject then
        button:SetHighlightFontObject("GameFontHighlightSmall")
    end
    if button.SetDisabledFontObject then
        button:SetDisabledFontObject("GameFontDisableSmall")
    end
end


function COS_StyleBottomNavTab(button, selected)
    if not button then
        return
    end

    COS_StyleMainNavTab(button, selected)

    if button.BearMinimumBottomAccent then
        button.BearMinimumBottomAccent:Hide()
    end
    if button.BearMinimumBottomFade then
        button.BearMinimumBottomFade:Hide()
    end
    if button.BearMinimumSelectedGlow then
        button.BearMinimumSelectedGlow:SetAlpha(selected and 0.28 or 0)
        button.BearMinimumSelectedGlow:SetShown(selected and true or false)
    end
    if button.BearMinimumNativeTopLine then
        button.BearMinimumNativeTopLine:SetColorTexture(1, 0.82, 0, selected and 0.42 or 0.08)
        button.BearMinimumNativeTopLine:Show()
    end
    if button.BearMinimumNativeShade then
        button.BearMinimumNativeShade:SetColorTexture(0.16, 0.11, 0.04, selected and 0.10 or 0.02)
        button.BearMinimumNativeShade:Show()
    end

    local textRegion = button:GetFontString()
    if textRegion then
        textRegion:ClearAllPoints()
        textRegion:SetPoint("CENTER", button, "CENTER", 0, selected and -2 or -3)
    end
end

function COS_EnsureInsetPanel(panel, keyPrefix, leftInset, topInset, rightInset, bottomInset)
    if not panel then
        return
    end

    keyPrefix = keyPrefix or "BearMinimumInsetPanel"
    local borderKey = keyPrefix .. "Border"
    local bgKey = keyPrefix .. "Bg"
    local border = panel[borderKey]

    if not border then
        border = CreateFrame("Frame", nil, panel, "InsetFrameTemplate3")
        border:SetFrameLevel(math.max(1, (panel:GetFrameLevel() or 1) - 1))
        border:SetFrameStrata(panel:GetFrameStrata())
        panel[borderKey] = border

        local bg = border:CreateTexture(nil, "BACKGROUND")
        COS_SetNativeTableListTexture(bg, 0.86)
        bg:SetPoint("TOPLEFT", border, "TOPLEFT", 4, -4)
        bg:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -4, 4)
        panel[bgKey] = bg
    end

    border:ClearAllPoints()
    border:SetPoint("TOPLEFT", panel, "TOPLEFT", leftInset or 0, topInset or 0)
    border:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", rightInset or 0, bottomInset or 0)
    border:Show()

    local bg = panel[bgKey]
    if bg then
        bg:ClearAllPoints()
        bg:SetPoint("TOPLEFT", border, "TOPLEFT", 4, -4)
        bg:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -4, 4)
        COS_SetNativeTableListTexture(bg, 0.86)
        bg:Show()
    end
end

function COS_EnsureChatSplitDivider(ownerFrame, leftPanel)
    if not ownerFrame or not leftPanel then
        return
    end

    if not ownerFrame.BearMinimumChatSplitDivider then
        local gold = ownerFrame:CreateTexture(nil, "ARTWORK")
        gold:SetTexture("Interface\\Buttons\\WHITE8X8")
        gold:SetWidth(1)
        gold:SetColorTexture(0.80, 0.56, 0.16, 0.26)
        ownerFrame.BearMinimumChatSplitDivider = gold

        local shadow = ownerFrame:CreateTexture(nil, "BACKGROUND")
        shadow:SetTexture("Interface\\Buttons\\WHITE8X8")
        shadow:SetWidth(1)
        shadow:SetColorTexture(0, 0, 0, 0.72)
        ownerFrame.BearMinimumChatSplitDividerShadow = shadow
    end

    ownerFrame.BearMinimumChatSplitDivider:ClearAllPoints()
    ownerFrame.BearMinimumChatSplitDivider:SetPoint("TOPLEFT", leftPanel, "TOPRIGHT", 3, -8)
    ownerFrame.BearMinimumChatSplitDivider:SetPoint("BOTTOMLEFT", leftPanel, "BOTTOMRIGHT", 3, 8)
    ownerFrame.BearMinimumChatSplitDivider:Show()

    if ownerFrame.BearMinimumChatSplitDividerShadow then
        ownerFrame.BearMinimumChatSplitDividerShadow:ClearAllPoints()
        ownerFrame.BearMinimumChatSplitDividerShadow:SetPoint("TOPLEFT", ownerFrame.BearMinimumChatSplitDivider, "TOPRIGHT", 1, 0)
        ownerFrame.BearMinimumChatSplitDividerShadow:SetPoint("BOTTOMLEFT", ownerFrame.BearMinimumChatSplitDivider, "BOTTOMRIGHT", 1, 0)
        ownerFrame.BearMinimumChatSplitDividerShadow:Show()
    end
end

function COS_HideChatSplitDivider(ownerFrame)
    if ownerFrame and ownerFrame.BearMinimumChatSplitDivider then
        ownerFrame.BearMinimumChatSplitDivider:Hide()
    end
    if ownerFrame and ownerFrame.BearMinimumChatSplitDividerShadow then
        ownerFrame.BearMinimumChatSplitDividerShadow:Hide()
    end
end

function COS_GetBottomTabWidth(tab, minimumWidth)
    local width = minimumWidth or 96
    local tabText = tab and tab.GetFontString and tab:GetFontString()
    if tabText and tabText.GetStringWidth then
        width = math.max(width, math.ceil((tabText:GetStringWidth() or 0) + 34))
    end
    return width
end
