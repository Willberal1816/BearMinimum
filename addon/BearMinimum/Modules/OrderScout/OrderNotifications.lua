-- OrderScout current-character crafting order notifications.
-- Kept outside CraftResolver to avoid adding top-level local pressure to that large resolver file.

local Trim = BearMinimum.Trim

local PERSONAL_ORDER_PROFESSION_HINT_SECONDS = 8

local state = {
    recentCurrentOrderBannerShownAt = 0,
    recentSpecificCurrentOrderBannerShownAt = 0,
    pendingGenericCurrentOrderToken = 0,
    personalOrderCounts = {},
    personalOrderCountsInitialized = false,
    recentPersonalOrderProfession = nil,
    recentPersonalOrderProfessionAt = 0,
}

local function NowSeconds()
    return time and time() or 0
end

local function ReadPersonalOrderCounts()
    if not C_CraftingOrders or type(C_CraftingOrders.GetPersonalOrdersInfo) ~= "function" then
        return nil
    end

    local ok, infos = pcall(C_CraftingOrders.GetPersonalOrdersInfo)
    if not ok or type(infos) ~= "table" then
        return nil
    end

    local counts = {}
    local names = {}
    local activeProfessions = {}

    for _, info in ipairs(infos) do
        if type(info) == "table" then
            local profession = tonumber(info.profession)
            local professionName = Trim(info.professionName)
            local key = profession and tostring(profession) or professionName:lower()
            if key ~= "" then
                local count = math.max(0, tonumber(info.numPersonalOrders) or 0)
                counts[key] = count
                names[key] = professionName
                if count > 0 and professionName ~= "" then
                    activeProfessions[#activeProfessions + 1] = professionName
                end
            end
        end
    end

    return counts, names, activeProfessions
end

local function RefreshPersonalOrderProfessionHint(allowSingleActiveFallback)
    local counts, names, activeProfessions = ReadPersonalOrderCounts()
    if not counts then
        return nil
    end

    local increasedProfessions = {}
    if state.personalOrderCountsInitialized then
        for key, count in pairs(counts) do
            local previousCount = tonumber(state.personalOrderCounts[key] or 0) or 0
            if count > previousCount and Trim(names[key]) ~= "" then
                increasedProfessions[#increasedProfessions + 1] = names[key]
            end
        end
    end

    state.personalOrderCounts = counts
    state.personalOrderCountsInitialized = true

    local resolvedProfession
    if #increasedProfessions == 1 then
        resolvedProfession = increasedProfessions[1]
    elseif allowSingleActiveFallback and #activeProfessions == 1 then
        resolvedProfession = activeProfessions[1]
    end

    if Trim(resolvedProfession) ~= "" then
        state.recentPersonalOrderProfession = resolvedProfession
        state.recentPersonalOrderProfessionAt = NowSeconds()
    end

    return resolvedProfession
end

local function ResolvePersonalOrderProfession(professionName)
    professionName = Trim(professionName)
    if professionName ~= "" then
        return professionName
    end

    RefreshPersonalOrderProfessionHint(true)

    local recentProfession = Trim(state.recentPersonalOrderProfession)
    local now = NowSeconds()
    if recentProfession ~= ""
        and state.recentPersonalOrderProfessionAt > 0
        and (now - state.recentPersonalOrderProfessionAt) <= PERSONAL_ORDER_PROFESSION_HINT_SECONDS
    then
        return recentProfession
    end

    return nil
end

local function ShowCurrentOrderBanner(pseudoLead, options)
    if not COS_ShowCraftNeededAlert then
        return false
    end

    local now = NowSeconds()
    if state.recentCurrentOrderBannerShownAt > 0 and (now - state.recentCurrentOrderBannerShownAt) < 8 then
        return true
    end

    local shown = COS_ShowCraftNeededAlert(pseudoLead, "currentOrder", options) and true or false
    if shown then
        state.recentCurrentOrderBannerShownAt = now
    end

    return shown
end

function COS_ShowCurrentCharacterOrderReceivedAlert(customerName, itemText, professionName)
    local pseudoLead = {
        sender = Trim(customerName),
        message = tostring(itemText or ""),
        time = NowSeconds(),
        channel = "Crafting Order",
        keyword = "personal order received",
    }

    if COS_AnalyzeLeadCraftability then
        COS_AnalyzeLeadCraftability(pseudoLead)
    end

    local shown = ShowCurrentOrderBanner(pseudoLead, {
        forceCurrent = true,
        profession = ResolvePersonalOrderProfession(professionName),
    })
    if shown then
        state.recentSpecificCurrentOrderBannerShownAt = NowSeconds()
    end

    return shown
end

function COS_ShowGenericPersonalCraftingOrderReceivedAlert(professionName)
    state.pendingGenericCurrentOrderToken = state.pendingGenericCurrentOrderToken + 1
    local token = state.pendingGenericCurrentOrderToken
    local requestedAt = NowSeconds()

    -- Capture an already-updated count snapshot immediately, then resolve again
    -- when the delayed fallback is actually shown. Blizzard may deliver the
    -- count event and generic system message in either order.
    RefreshPersonalOrderProfessionHint(true)

    local function ShowFallbackIfStillNeeded()
        if token ~= state.pendingGenericCurrentOrderToken then
            return
        end

        local now = NowSeconds()
        if state.recentSpecificCurrentOrderBannerShownAt > 0 and (now - state.recentSpecificCurrentOrderBannerShownAt) < 8 then
            return
        end
        if state.recentCurrentOrderBannerShownAt > 0 and (now - state.recentCurrentOrderBannerShownAt) < 8 then
            return
        end

        local pseudoLead = {
            sender = "Crafting Order",
            message = "Personal Crafting Order",
            time = requestedAt,
            channel = "Crafting Order",
            keyword = "personal order received",
        }

        ShowCurrentOrderBanner(pseudoLead, {
            forceCurrent = true,
            item = "Personal Crafting Order",
            profession = ResolvePersonalOrderProfession(professionName) or "Crafting",
        })
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(1.25, ShowFallbackIfStillNeeded)
    else
        ShowFallbackIfStillNeeded()
    end

    return true
end

local personalOrderCountFrame = CreateFrame and CreateFrame("Frame")
if personalOrderCountFrame then
    personalOrderCountFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    personalOrderCountFrame:RegisterEvent("CRAFTINGORDERS_UPDATE_PERSONAL_ORDER_COUNTS")
    personalOrderCountFrame:SetScript("OnEvent", function()
        RefreshPersonalOrderProfessionHint(false)
    end)
end
