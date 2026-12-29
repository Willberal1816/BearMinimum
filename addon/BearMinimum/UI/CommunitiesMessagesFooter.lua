-- BearMinimum durable Messages footer presentation owner.
-- Owns construction of the full-size Messages footer controls only. NavigationSupport
-- owns the BriskReplies click/menu behavior; NavigationController owns visibility.

local SHELL_NAME = "BearMinimumCommunitiesFrame"
local footerControls

local function OpenAddFriend()
    if type(AddFriendFrame_Show) ~= "function" and C_AddOns and type(C_AddOns.LoadAddOn) == "function" then
        pcall(C_AddOns.LoadAddOn, "Blizzard_FriendsFrame")
    end

    if type(AddFriendFrame_Show) == "function" then
        AddFriendFrame_Show()
        return
    end

    local nativeButton = _G.FriendsFrameAddFriendButton
    if nativeButton and type(nativeButton.Click) == "function" then
        nativeButton:Click()
    end
end

local function CreateFooterButton(shell, name, text, onClick)
    local button = CreateFrame("Button", name, shell, "UIPanelButtonTemplate")
    button:SetSize(130, 20)
    button:SetFrameLevel((shell:GetFrameLevel() or 1) + 190)
    button:SetText(text)
    if type(onClick) == "function" then button:SetScript("OnClick", onClick) end
    return button
end

function BearMinimum_EnsureMessagesFooter(shell)
    shell = shell or _G[SHELL_NAME]
    if not shell then return nil end
    if footerControls then
        shell.BearMinimumWhispersFooterControls = footerControls
        return footerControls
    end

    local addFriend = CreateFooterButton(
        shell,
        "BearMinimumCommunitiesAddFriendButton",
        "Add Friend",
        OpenAddFriend
    )
    addFriend:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -5, 5)

    local briskReply = CreateFooterButton(
        shell,
        "BearMinimumCommunitiesBriskReplyButton",
        "BriskReplies",
        nil
    )
    briskReply:SetPoint("RIGHT", addFriend, "LEFT", -2, 0)

    footerControls = {
        briskReply = briskReply,
        addFriend = addFriend,
    }
    shell.BearMinimumWhispersFooterControls = footerControls
    return footerControls
end

_G.BearMinimumMessagesFooterActive = true
