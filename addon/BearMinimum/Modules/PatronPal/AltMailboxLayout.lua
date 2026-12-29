-- CS-145 / BearMinimum 2.0.225
-- Final retirement of the historical LeadsWindow positioning dependency from
-- PatronPal's current Alt Address Book. The Address Book remains a standalone
-- panel beside Blizzard's MailFrame and no longer attempts to move/raise any
-- obsolete BearMinimum outer window.

local PANEL_NAME = "BearMinimumPatronPalAltMailboxPanel"
local BaseUpdateAltMailboxVisibility = CPP_UpdateAltMailboxVisibility

local function GetAddressBookPanel()
    return _G and _G[PANEL_NAME] or nil
end

local function SetAddressBookTitle(panel)
    if not panel then return end

    local title = panel.TitleText or (_G and _G[PANEL_NAME .. "TitleText"])
    if title and title.SetText then
        title:SetText("Alt Address Book")
    end
end

local function RaiseAddressBookPanel(panel)
    if not panel then return end

    if panel.GetParent and panel:GetParent() ~= UIParent and panel.SetParent then
        panel:SetParent(UIParent)
    end
    if panel.SetFrameStrata then
        panel:SetFrameStrata("LOW")
    end

    local level = 80
    if panel.SetFrameLevel then panel:SetFrameLevel(level) end
    if panel.body and panel.body.SetFrameLevel then panel.body:SetFrameLevel(level + 1) end
    if panel.listInset and panel.listInset.SetFrameLevel then panel.listInset:SetFrameLevel(level + 2) end
    if panel.scroll and panel.scroll.SetFrameLevel then panel.scroll:SetFrameLevel(level + 3) end
    if panel.scrollChild and panel.scrollChild.SetFrameLevel then panel.scrollChild:SetFrameLevel(level + 4) end
end

local function ApplyAddressBookLayout()
    local panel = GetAddressBookPanel()
    if not panel then return end

    SetAddressBookTitle(panel)
    RaiseAddressBookPanel(panel)

    if _G.MailFrame and _G.MailFrame:IsShown() and panel:IsShown() then
        panel:ClearAllPoints()
        panel:SetPoint("BOTTOMLEFT", _G.MailFrame, "BOTTOMRIGHT", -4, 0)
    end
end

function CPP_UpdateAltMailboxVisibility()
    if BaseUpdateAltMailboxVisibility then
        BaseUpdateAltMailboxVisibility()
    end
    ApplyAddressBookLayout()
end

function BearMinimum_AddressBook_UpdateLayout()
    CPP_UpdateAltMailboxVisibility()
end

_G.BearMinimumAltAddressBookLegacyWindowRetired225Active = true
