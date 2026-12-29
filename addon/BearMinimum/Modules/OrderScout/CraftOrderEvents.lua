local Trim = BearMinimum.Trim

local recentCraftLogBySignature = {}
local recentOrderReceivedBySignature = {}
local recentGenericPersonalOrderReceivedAt = 0

local function IsSecretValue(value)
    return type(_G.issecretvalue) == "function" and _G.issecretvalue(value)
end
local GetCurrentOpenCraftProfessionName

local function NormalizeSender(sender)
    return Trim(sender):lower()
end

local function StripChatMarkup(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("%s*[◆◇★☆✦✧♦◊❖✪✹✸]+%s*$", "")
    return Trim(text)
end

local function ExtractItemLink(text)
    return tostring(text or ""):match("(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h%[[^%]]+%]|h|r)")
end

local function ExtractItemName(itemText)
    local link = ExtractItemLink(itemText)
    if link then
        local linkedName = link:match("%[([^%]]+)%]")
        if linkedName and linkedName ~= "" then
            local cleanName = COS_CleanCraftedItemName and COS_CleanCraftedItemName(linkedName) or StripChatMarkup(linkedName)
            return cleanName, link
        end
    end

    local itemName = COS_CleanCraftedItemName and COS_CleanCraftedItemName(itemText) or StripChatMarkup(itemText)
    link = link or (COS_ResolveItemLinkFromName and COS_ResolveItemLinkFromName(itemName))
    return itemName, link
end

local function FormatMoneyAmount(copper)
    copper = tonumber(copper)
    if not copper then
        return ""
    end

    if BearMinimum and BearMinimum.FormatMoney then
        return BearMinimum.FormatMoney(copper, true)
    end

    copper = math.max(0, math.floor(copper + 0.5))
    if copper >= 10000 then
        return string.format("%dg", math.max(1, math.floor((copper / 10000) + 0.5)))
    end
    if copper >= 100 then
        return string.format("%ds", math.max(1, math.floor((copper / 100) + 0.5)))
    end
    return string.format("%dc", copper)
end

local function NormalizeCommissionForSignature(commission)
    return StripChatMarkup(commission):lower():gsub(",", ""):gsub("%s+", "")
end

local function NormalizeSystemCommissionText(commission)
    commission = StripChatMarkup(commission):gsub("[%s%.]+$", "")
    if commission == "" then
        return ""
    end

    if commission:match("^[%d,]+$") then
        return commission .. "g"
    end

    return commission
end

local function IsPersonalCraftingOrderType(orderTypeText)
    local orderTypeNumber = tonumber(orderTypeText)
    if orderTypeNumber and Enum and Enum.CraftingOrderType and orderTypeNumber == Enum.CraftingOrderType.Personal then
        return true
    end

    orderTypeText = Trim(orderTypeText):lower()
    if orderTypeText == "" then
        return true
    end

    return orderTypeText:find("personal", 1, true) ~= nil
end

local function CleanupRecentCraftLogs(now)
    for signature, timestampValue in pairs(recentCraftLogBySignature) do
        if (now - timestampValue) > 120 then
            recentCraftLogBySignature[signature] = nil
        end
    end
    for signature, timestampValue in pairs(recentOrderReceivedBySignature) do
        if (now - timestampValue) > 120 then
            recentOrderReceivedBySignature[signature] = nil
        end
    end
end

function BearMinimum_OrderScout_RecordPersonalCraftingOrderReceivedSystemMessage(message)
    if IsSecretValue(message) then
        return false
    end
    if COS_ShouldAcceptPersonalCraftOrders and not COS_ShouldAcceptPersonalCraftOrders() then
        return false
    end

    local text = StripChatMarkup(message)
    if text == "" then
        return false
    end

    local normalizedNotice = text:lower():gsub("%s+", " ")
    if normalizedNotice:match("^you have received a new personal crafting order%.?$") then
        local now = time and time() or 0
        if recentGenericPersonalOrderReceivedAt > 0 and (now - recentGenericPersonalOrderReceivedAt) < 5 then
            return true
        end

        recentGenericPersonalOrderReceivedAt = now
        if COS_ShowGenericPersonalCraftingOrderReceivedAlert then
            COS_ShowGenericPersonalCraftingOrderReceivedAlert(GetCurrentOpenCraftProfessionName and GetCurrentOpenCraftProfessionName() or nil)
        end
        return true
    end

    local itemText, customerName = text:match("^You have received a personal crafting order of (.-) from (.-)%.?$")
    if not itemText then
        itemText, customerName = text:match("^You have received a personal crafting order for (.-) from (.-)%.?$")
    end
    if not itemText then
        itemText, customerName = text:match("^You received a personal crafting order of (.-) from (.-)%.?$")
    end
    if not itemText then
        itemText, customerName = text:match("^You received a personal crafting order for (.-) from (.-)%.?$")
    end
    if not itemText then
        customerName, itemText = text:match("^(.-) has sent you a personal crafting order for (.-)%.?$")
    end
    if not itemText then
        customerName, itemText = text:match("^(.-) sent you a personal crafting order for (.-)%.?$")
    end
    if not itemText then
        customerName, itemText = text:match("^New personal crafting order from (.-):%s*(.-)%.?$")
    end
    if not itemText then
        customerName, itemText = text:match("^Personal crafting order from (.-):%s*(.-)%.?$")
    end

    customerName = Trim(customerName)
    itemText = Trim(itemText)
    if customerName == "" or itemText == "" then
        return false
    end

    local now = time and time() or 0
    CleanupRecentCraftLogs(now)

    local itemName, itemLink = ExtractItemName(itemText)
    local signature = NormalizeSender(customerName) .. "|" .. NormalizeCommissionForSignature(itemName ~= "" and itemName or itemText)
    if recentOrderReceivedBySignature[signature] and (now - recentOrderReceivedBySignature[signature]) < 30 then
        return true
    end

    recentOrderReceivedBySignature[signature] = now

    if COS_RecordReceivedCraftOrder then
        COS_RecordReceivedCraftOrder({
            customerName = customerName,
            itemName = itemName ~= "" and itemName or itemText,
            itemLink = itemLink,
            timestamp = now,
            source = "personal_crafting_order_received",
        })
    end

    if BearMinimum_OrderScout_RefreshCraftsView then
        if C_Timer and C_Timer.After then
            C_Timer.After(0.05, function()
                if BearMinimum_OrderScout_RefreshCraftsView then
                    BearMinimum_OrderScout_RefreshCraftsView()
                end
            end)
        else
            BearMinimum_OrderScout_RefreshCraftsView()
        end
    end

    if COS_ShowCurrentCharacterOrderReceivedAlert then
        COS_ShowCurrentCharacterOrderReceivedAlert(customerName, itemText, GetCurrentOpenCraftProfessionName and GetCurrentOpenCraftProfessionName() or nil)
    end

    return true
end


GetCurrentOpenCraftProfessionName = function()
    if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillLine) == "function" then
        local ok, name = pcall(C_TradeSkillUI.GetTradeSkillLine)
        if ok and type(name) == "string" and Trim(name) ~= "" then
            return Trim(name)
        end
    end

    if C_TradeSkillUI and type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
        local ok, info = pcall(C_TradeSkillUI.GetChildProfessionInfo)
        if ok and type(info) == "table" then
            local name = Trim(info.professionName or info.name or info.displayName)
            if name ~= "" then
                return name
            end
        end
    end

    return nil
end

local function RecordPersonalCraftingOrder(customerName, itemText, commission, source, quantityCrafted)
    customerName = Trim(customerName)
    if not itemText or customerName == "" or not COS_RecordCompletedCraft then
        return false
    end

    local now = time and time() or 0
    CleanupRecentCraftLogs(now)

    local itemName, itemLink = ExtractItemName(itemText)
    commission = NormalizeSystemCommissionText(commission)

    local resolvedCustomer = COS_ResolveCustomerName and COS_ResolveCustomerName(customerName) or customerName
    local signature = NormalizeSender(resolvedCustomer) .. "|" .. tostring(itemName) .. "|" .. NormalizeCommissionForSignature(commission)

    if recentCraftLogBySignature[signature] and (now - recentCraftLogBySignature[signature]) < 30 then
        return true
    end

    recentCraftLogBySignature[signature] = now

    local playerClass
    if UnitClass then
        local _, classToken = UnitClass("player")
        playerClass = classToken
    end

    local completedCraft = COS_RecordCompletedCraft({
        customerName = resolvedCustomer,
        customerClass = COS_GetCachedPlayerClass and COS_GetCachedPlayerClass(resolvedCustomer) or nil,
        itemName = itemName ~= "" and itemName or "Crafting order",
        itemLink = itemLink,
        commission = commission,
        timestamp = now,
        crafter = UnitName and UnitName("player") or nil,
        crafterClass = playerClass,
        profession = GetCurrentOpenCraftProfessionName(),
        source = source or "personal_crafting_order",
        quantity = tonumber(quantityCrafted) or nil,
    })

    local historyCustomerName = completedCraft and completedCraft.customerRecordName or resolvedCustomer
    if completedCraft and COS_SendCompletedCraftThankYouForExactLead then
        COS_SendCompletedCraftThankYouForExactLead(historyCustomerName, completedCraft)
    end

    if BearMinimum_OrderScout_RefreshContactsView then
        BearMinimum_OrderScout_RefreshContactsView()
    end
    if BearMinimum_OrderScout_RefreshCraftsView then
        BearMinimum_OrderScout_RefreshCraftsView()
        BearMinimum_OrderScout_RefreshCraftsView(resolvedCustomer)
        if historyCustomerName and historyCustomerName ~= resolvedCustomer then
            BearMinimum_OrderScout_RefreshCraftsView(historyCustomerName)
        end
    end
    if BearMinimum_OrderScout_RefreshCustomerHistoryView then
        BearMinimum_OrderScout_RefreshCustomerHistoryView(resolvedCustomer)
        if historyCustomerName and historyCustomerName ~= resolvedCustomer then
            BearMinimum_OrderScout_RefreshCustomerHistoryView(historyCustomerName)
        end
    end

    return true
end

function BearMinimum_OrderScout_RecordPersonalCraftingOrderFulfilledEvent(orderTypeString, itemNameString, playerNameString, tipAmount, quantityCrafted)
    if not IsPersonalCraftingOrderType(orderTypeString) then
        return false
    end

    local commission = FormatMoneyAmount(tipAmount)
    return RecordPersonalCraftingOrder(playerNameString, itemNameString, commission, "personal_crafting_order_event", quantityCrafted)
end

function BearMinimum_OrderScout_RecordPersonalCraftingOrderSystemMessage(message)
    if IsSecretValue(message) then
        return false
    end
    local text = tostring(message or "")
    local itemText, customerName, commission = text:match("^You have filled a personal crafting order of (.-) for (.-) and earned%s+a?%s*(.-)%.?$")
    if not itemText then
        itemText, customerName, commission = text:match("^You have completed a personal crafting order of (.-) for (.-) and earned%s+a?%s*(.-)%.?$")
    end
    if not itemText then
        itemText, customerName, commission = text:match("^You have fulfilled a personal crafting order of (.-) for (.-) and earned%s+a?%s*(.-)%.?$")
    end

    return RecordPersonalCraftingOrder(customerName, itemText, commission, "personal_crafting_order_system")
end
