-- BearMinimum: own the visible utility-shell title in the native header container.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local installed = false
local eventFrame

local function InstallOwnedTitle()
    if installed then return true end

    local panel = _G and _G.BearMinimumBagUtilityPanel or nil
    if not panel then return false end

    local titleContainer = panel.TitleContainer
    local nativeTitle = titleContainer and titleContainer.TitleText or panel.TitleText
    local titleParent = nativeTitle and nativeTitle.GetParent and nativeTitle:GetParent() or titleContainer or panel
    if not titleParent or type(titleParent.CreateFontString) ~= "function" then return false end

    local owned = panel.BearMinimumOwnedTitleText
    if not owned then
        -- Create the replacement in the same child frame that renders Blizzard's
        -- native title. Child-frame artwork renders above the panel background,
        -- while remaining independent of Blizzard's TitleText positioning.
        owned = titleParent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        if not owned then return false end

        if nativeTitle and type(nativeTitle.GetFontObject) == "function" and type(owned.SetFontObject) == "function" then
            local fontObject = nativeTitle:GetFontObject()
            if fontObject then owned:SetFontObject(fontObject) end
        end
        if nativeTitle and type(nativeTitle.GetTextColor) == "function" and type(owned.SetTextColor) == "function" then
            local r, g, b, a = nativeTitle:GetTextColor()
            if r ~= nil then owned:SetTextColor(r, g, b, a or 1) end
        end
        if type(owned.SetDrawLayer) == "function" then owned:SetDrawLayer("OVERLAY", 7) end

        owned:ClearAllPoints()
        owned:SetPoint("CENTER", titleParent, "CENTER", 0, 0)
        if type(owned.SetJustifyH) == "function" then owned:SetJustifyH("CENTER") end
        if type(owned.SetJustifyV) == "function" then owned:SetJustifyV("MIDDLE") end
        owned:SetText("BearMinimum")
        panel.BearMinimumOwnedTitleText = owned
    end

    owned:Show()

    -- Only hide Blizzard's title after the owned title has been created and shown,
    -- so a failed replacement can never leave the header blank.
    if nativeTitle then
        if type(nativeTitle.SetText) == "function" then nativeTitle:SetText("") end
        if type(nativeTitle.SetAlpha) == "function" then nativeTitle:SetAlpha(0) end
    end

    installed = true
    if eventFrame then
        eventFrame:UnregisterAllEvents()
        eventFrame:SetScript("OnEvent", nil)
    end
    return true
end

local function BootstrapOwnedTitle()
    if InstallOwnedTitle() then return end
    C_Timer.After(0, InstallOwnedTitle)
end

-- The utility panel is created lazily. This refresh hook and the bootstrap events
-- only wait for that one creation; Auction House transitions never reposition the
-- owned title once it exists.
if type(hooksecurefunc) == "function" and type(CCACHE_RefreshNativeBagPresentation) == "function" then
    hooksecurefunc("CCACHE_RefreshNativeBagPresentation", BootstrapOwnedTitle)
end

eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" and not (isInitialLogin or isReloadingUi) then return end
    BootstrapOwnedTitle()
end)

BootstrapOwnedTitle()
