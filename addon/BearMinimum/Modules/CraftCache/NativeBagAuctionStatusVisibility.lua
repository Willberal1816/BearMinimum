-- CS-149 / BearMinimum 2.0.267
-- Keep the synchronized auction title-bar status readable without changing
-- auction state, price-scan ownership, or transaction semantics.

BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local layout = BearMinimum.CraftCache.NativeBagAuctionLayout
if type(layout) == "table"
    and type(layout.Apply) == "function"
    and not layout.BearMinimumCS149StatusVisibility267 then
    local baseApply = layout.Apply
    layout.Apply = function(panel, controls, state)
        local result = baseApply(panel, controls, state)
        local status = controls and controls.status
        if status then
            if status.SetTextColor then status:SetTextColor(1, 1, 1, 1) end
            if status.SetShadowColor then status:SetShadowColor(0, 0, 0, 1) end
            if status.SetShadowOffset then status:SetShadowOffset(1, -1) end
        end
        return result
    end
    layout.BearMinimumCS149StatusVisibility267 = true
end
