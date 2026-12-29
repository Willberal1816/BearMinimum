local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

local moduleRegistered = false

frame:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" and not (isInitialLogin or isReloadingUi) then return end
    CBR_InitDB()

    if COS_UpgradeSmartCraftBriskReplyDefaults then
        COS_UpgradeSmartCraftBriskReplyDefaults(true)
    end

    BearMinimum = BearMinimum or {}
    BearMinimum.BriskReply = BearMinimum.BriskReply or {}

    BearMinimum.BriskReply.name = "BriskReply"
    BearMinimum.BriskReply.description = "...create pre-made whispers to reply faster"
    BearMinimum.BriskReply.icon = "Interface\\Icons\\INV_Letter_15"
    BearMinimum.BriskReply.build = function()
        if BearMinimum_OrderScout_OpenBriskReplyTab then
            BearMinimum_OrderScout_OpenBriskReplyTab()
        end
    end

    if not moduleRegistered and BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("BriskReply", BearMinimum.BriskReply)
        moduleRegistered = true
    end
end)
