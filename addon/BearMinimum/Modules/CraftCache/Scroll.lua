BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}
BearMinimum.CraftCache.Scroll = BearMinimum.CraftCache.Scroll or {}

local Scroll = BearMinimum.CraftCache.Scroll

local function GetNativeScrollBar(scrollFrame)
    if not scrollFrame then return nil end
    local scrollName = scrollFrame.GetName and scrollFrame:GetName()
    return scrollFrame.ScrollBar
        or scrollFrame.Scrollbar
        or scrollFrame.scrollBar
        or (scrollName and _G[scrollName .. "ScrollBar"])
end

local function GetNativeScrollButton(scrollBar, scrollFrame, suffix, fieldName)
    if scrollBar then
        local button = scrollBar[fieldName]
            or scrollBar[suffix]
            or scrollBar[string.lower(suffix or "")]
        if button then return button end
    end
    local scrollName = scrollFrame and scrollFrame.GetName and scrollFrame:GetName()
    return scrollName and _G[scrollName .. "ScrollBar" .. suffix]
end

local function HideNativeScrollButton(button)
    if not button then return end
    button:Hide()
    button:SetAlpha(0)
    button:EnableMouse(false)
end

local function UpdateNativeScrollBarVisibility(scrollFrame, scrollBar)
    if not scrollFrame or not scrollBar then return end
    local range = scrollFrame.GetVerticalScrollRange and (scrollFrame:GetVerticalScrollRange() or 0) or 0
    local visible = range > 0
    scrollBar:SetShown(visible)
    if scrollBar.CraftCacheNativeTrack then scrollBar.CraftCacheNativeTrack:SetShown(visible) end
end

local function UpdateStableScrollChildWidth(scrollFrame)
    if InCombatLockdown and InCombatLockdown() then
        if type(CCACHE_RequestOpenPanelRefresh) == "function" then
            CCACHE_RequestOpenPanelRefresh(true, 0.05)
        end
        return false
    end
    if not scrollFrame then return false end
    local child = scrollFrame.CraftCacheStableScrollChild
    if not child then return end
    local width = scrollFrame.CraftCacheStableScrollWidth or 0
    local currentWidth = scrollFrame.GetWidth and (scrollFrame:GetWidth() or 0) or 0
    local minWidth = scrollFrame.CraftCacheStableScrollMinWidth or 1
    width = math.max(width, currentWidth, minWidth)
    if width < 1 then return end
    width = math.floor(width + 0.5)
    scrollFrame.CraftCacheStableScrollWidth = width
    child:SetWidth(width)
    return true
end

local function SetStableScrollChild(scrollFrame, child, minWidth)
    if not scrollFrame or not child then return end
    scrollFrame.CraftCacheStableScrollChild = child
    scrollFrame.CraftCacheStableScrollMinWidth = minWidth or child:GetWidth() or 1
    child:ClearAllPoints()
    child:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetScrollChild(child)
    UpdateStableScrollChildWidth(scrollFrame)
    if not scrollFrame.CraftCacheStableScrollHooked then
        scrollFrame:HookScript("OnShow", UpdateStableScrollChildWidth)
        scrollFrame:HookScript("OnSizeChanged", UpdateStableScrollChildWidth)
        scrollFrame.CraftCacheStableScrollHooked = true
    end
end

local function StyleNativeScrollFrame(scrollFrame, ownerFrame, offsetX, topOffset, bottomOffset)
    if not scrollFrame then return end
    local scrollBar = GetNativeScrollBar(scrollFrame)
    if not scrollBar then return end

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

    HideNativeScrollButton(GetNativeScrollButton(scrollBar, scrollFrame, "ScrollUpButton", "ScrollUpButton"))
    HideNativeScrollButton(GetNativeScrollButton(scrollBar, scrollFrame, "ScrollDownButton", "ScrollDownButton"))

    local thumb = scrollBar.ThumbTexture or scrollBar.thumbTexture
    if not thumb then
        local scrollName = scrollFrame.GetName and scrollFrame:GetName()
        thumb = scrollName and _G[scrollName .. "ScrollBarThumbTexture"]
    end
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
        if thumb.SetColorTexture then thumb:SetColorTexture(0.42, 0.42, 0.42, 0.82) end
        thumb:SetWidth(8)
        thumb:SetVertexColor(1, 1, 1, 1)
    end

    if not scrollBar.CraftCacheNativeTrack then
        local track = scrollBar:CreateTexture(nil, "BACKGROUND")
        track:SetTexture("Interface\\Buttons\\WHITE8X8")
        track:SetColorTexture(0.015, 0.015, 0.015, 0.55)
        scrollBar.CraftCacheNativeTrack = track
    end
    scrollBar.CraftCacheNativeTrack:ClearAllPoints()
    scrollBar.CraftCacheNativeTrack:SetPoint("TOP", scrollBar, "TOP", 0, 0)
    scrollBar.CraftCacheNativeTrack:SetPoint("BOTTOM", scrollBar, "BOTTOM", 0, 0)
    scrollBar.CraftCacheNativeTrack:SetWidth(4)

    if not scrollFrame.CraftCacheNativeScrollbarStyled then
        scrollFrame:HookScript("OnScrollRangeChanged", function(self)
            UpdateNativeScrollBarVisibility(self, GetNativeScrollBar(self))
        end)
        scrollFrame.CraftCacheNativeScrollbarStyled = true
    end

    UpdateNativeScrollBarVisibility(scrollFrame, scrollBar)
end

Scroll.GetNativeScrollBar = GetNativeScrollBar
Scroll.SetStableScrollChild = SetStableScrollChild
Scroll.StyleNativeScrollFrame = StyleNativeScrollFrame
Scroll.UpdateNativeScrollBarVisibility = UpdateNativeScrollBarVisibility
