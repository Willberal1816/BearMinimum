local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function()
    CSG_InitDB()

    BearMinimum = BearMinimum or {}
    BearMinimum.SpamGuard = BearMinimum.SpamGuard or {}

    BearMinimum.SpamGuard.name = "SpamGuard"
    BearMinimum.SpamGuard.description = "...protect your chat from spam"
    BearMinimum.SpamGuard.icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
    BearMinimum.SpamGuard.build = function()
        if BearMinimum_OrderScout_OpenSpamGuardTab then
            BearMinimum_OrderScout_OpenSpamGuardTab()
        end
    end


    if BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("SpamGuard", BearMinimum.SpamGuard)
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", BearMinimum_SpamGuard_Filter)
end)
