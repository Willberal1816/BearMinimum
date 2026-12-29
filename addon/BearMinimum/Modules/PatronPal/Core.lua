BearMinimumDB.craft = BearMinimumDB.craft or {}
BearMinimumDB.craft.PatronPal = BearMinimumDB.craft.PatronPal or {}

function CPP_DB()
    BearMinimumDB.craft = BearMinimumDB.craft or {}
    BearMinimumDB.craft.PatronPal = BearMinimumDB.craft.PatronPal or {}
    if BearMinimumDB.craft.PatronPal.enabled == nil then BearMinimumDB.craft.PatronPal.enabled = true end
    return BearMinimumDB.craft.PatronPal
end

function CPP_IsEnabled()
    return CPP_DB().enabled ~= false
end

function CPP_SetEnabled(enabled)
    CPP_DB().enabled = enabled == true
    if CPP_ScheduleUpdate then CPP_ScheduleUpdate() end
    if CPP_UpdateAltMailboxVisibility then CPP_UpdateAltMailboxVisibility() end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function()
    CPP_DB()
    BearMinimum = BearMinimum or {}
    BearMinimum.PatronPal = BearMinimum.PatronPal or {}

    BearMinimum.PatronPal.name = "PatronPal"
    BearMinimum.PatronPal.description = "Enhances Patron Orders and Place Crafting Orders with missing-reagent costs while CraftCache takes over auction prep."
    BearMinimum.PatronPal.icon = "Interface\\Icons\\INV_Scroll_03"

    if BearMinimum.RegisterModule then
        BearMinimum:RegisterModule("PatronPal", BearMinimum.PatronPal)
    end

    if CPP_StartAltMailbox then
        CPP_StartAltMailbox()
    end

    if CPP_StartCostColumn then
        CPP_StartCostColumn()
    end
end)