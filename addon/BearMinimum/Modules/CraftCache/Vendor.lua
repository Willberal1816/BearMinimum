-- BearMinimum: CraftCache vendor executor
-- Owns the verified CraftCache vendor repair and auto-sell behavior.

BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local Vendor = BearMinimum.CraftCache.Vendor or {}
BearMinimum.CraftCache.Vendor = Vendor

local sellQueue = {}
local sellIndex = 1
local deleteButton
local deletePreview
local statusText
local vendorPanel
local overlays = setmetatable({}, { __mode = "k" })
local selling


local VENDOR_TABLE_LIST_R, VENDOR_TABLE_LIST_G, VENDOR_TABLE_LIST_B = 32 / 255, 30 / 255, 28 / 255

local function Vendor_SetListTexture(texture, alpha)
    if texture and texture.SetColorTexture then
        texture:SetColorTexture(VENDOR_TABLE_LIST_R, VENDOR_TABLE_LIST_G, VENDOR_TABLE_LIST_B, alpha or 0.72)
    end
end

local function Vendor_GetScrollBar(scrollFrame)
    if not scrollFrame then return nil end
    return scrollFrame.ScrollBar
        or scrollFrame.Scrollbar
        or scrollFrame.scrollBar
        or (scrollFrame.GetName and scrollFrame:GetName() and _G[scrollFrame:GetName() .. "ScrollBar"])
end

local function Vendor_StyleScrollFrame(scrollFrame, parentFrame)
    local scrollBar = Vendor_GetScrollBar(scrollFrame)
    if not scrollBar then return end

    scrollBar:ClearAllPoints()
    scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 6, -2)
    scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 6, 2)
    scrollBar:SetWidth(10)

    local buttons = {
        scrollBar.ScrollUpButton, scrollBar.ScrollDownButton,
        scrollBar.ScrollUp, scrollBar.ScrollDown,
        scrollBar.UpButton, scrollBar.DownButton,
    }
    local scrollName = scrollFrame.GetName and scrollFrame:GetName()
    if scrollName then
        table.insert(buttons, _G[scrollName .. "ScrollBarScrollUpButton"])
        table.insert(buttons, _G[scrollName .. "ScrollBarScrollDownButton"])
    end
    for _, button in ipairs(buttons) do
        if button then button:Hide() button:EnableMouse(false) end
    end

    local thumb = scrollBar.ThumbTexture or scrollBar.thumbTexture
    if not thumb and scrollName then
        thumb = _G[scrollName .. "ScrollBarThumbTexture"]
    end
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
        if thumb.SetColorTexture then
            thumb:SetColorTexture(0.42, 0.42, 0.42, 0.82)
        end
        thumb:SetWidth(8)
    end
end

local function CraftCacheVendorEnabled()
    if CCACHE_IsEnabled then return CCACHE_IsEnabled() ~= false end
    return true
end

local function CraftCacheOwnsVendor()
    -- Vendor execution is CraftCache-owned, but the legacy vendor-panel takeover path is retired.
    -- Keep this explicit false guard because auto-sell/right-click vendor still depends on this helper.
    return false
end

local function ItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

local function ReadVendorPrice(info)
    if not info then return nil end
    local ref = info.hyperlink or info.itemID or ItemIDFromLink(info.hyperlink)
    local sellPrice
    if ref and C_Item and C_Item.GetItemInfo then
        sellPrice = select(11, C_Item.GetItemInfo(ref))
    end
    if sellPrice == nil and ref and GetItemInfo then
        sellPrice = select(11, GetItemInfo(ref))
    end
    if sellPrice == nil and info.itemID and ref ~= info.itemID and C_Item and C_Item.GetItemInfo then
        sellPrice = select(11, C_Item.GetItemInfo(info.itemID))
    end
    if sellPrice == nil and info.itemID and ref ~= info.itemID and GetItemInfo then
        sellPrice = select(11, GetItemInfo(info.itemID))
    end
    return sellPrice
end

local IsEquipmentSetAssignment

local function GetCraftCacheVendorRoute(info, bag, slot)
    if type(info) ~= "table" or not CCACHE_GetRecommendedRoute then return nil end
    local itemID = info.itemID or ItemIDFromLink(info.hyperlink)
    if not itemID then return nil end

    local item = {
        itemID = itemID,
        link = info.hyperlink,
        count = tonumber(info.stackCount or info.quantity or 1) or 1,
        quality = GetItemQuality and GetItemQuality(info) or info.quality,
        bag = bag,
        slot = slot,
        hasNoValue = info.hasNoValue == true,
        isBound = info.isBound == true,
    }

    local readPrice = ReadVendorPrice(info)
    if C_Item and C_Item.GetItemInfo then
        local ok, name, link, quality, itemLevel, _, className, subclassName, _, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(C_Item.GetItemInfo, info.hyperlink or itemID)
        if ok then
            item.name = name
            item.link = link or item.link
            item.quality = quality or item.quality
            item.itemLevel = itemLevel
            item.className = className
            item.subclassName = subclassName
            item.equipLoc = equipLoc
            item.texture = texture
            item.vendorPrice = tonumber(vendorPrice or readPrice or 0) or 0
            item.classID = classID
            item.subclassID = subclassID
            item.bindType = bindType
            item.expacID = expacID
            item.setID = setID
            item.isCraftingReagent = isCraftingReagent == true
        end
    elseif GetItemInfo then
        local ok, name, link, quality, itemLevel, _, className, subclassName, _, equipLoc, texture, vendorPrice, classID, subclassID, bindType, expacID, setID, isCraftingReagent = pcall(GetItemInfo, info.hyperlink or itemID)
        if ok then
            item.name = name
            item.link = link or item.link
            item.quality = quality or item.quality
            item.itemLevel = itemLevel
            item.className = className
            item.subclassName = subclassName
            item.equipLoc = equipLoc
            item.texture = texture
            item.vendorPrice = tonumber(vendorPrice or readPrice or 0) or 0
            item.classID = classID
            item.subclassID = subclassID
            item.bindType = bindType
            item.expacID = expacID
            item.setID = setID
            item.isCraftingReagent = isCraftingReagent == true
        end
    end
    item.vendorPrice = tonumber(item.vendorPrice or readPrice or 0) or 0
    item.totalVendorPrice = item.vendorPrice * item.count
    item.isEquipmentSetGear = IsEquipmentSetAssignment and IsEquipmentSetAssignment(bag, slot) == true or false
    local action = CCACHE_GetItemAction and CCACHE_GetItemAction(itemID, item) or nil
    item.groupKey = action == "sell" and "Sell" or nil

    local ok, route = pcall(CCACHE_GetRecommendedRoute, item)
    if ok then return route, item end
    return nil, item
end


local function GetBagItemInfo(bag, slot)
    if not C_Container or not C_Container.GetContainerItemInfo then return nil end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or not info.hyperlink or info.isLocked then return nil end
    return info
end

local function GetItemQuality(info)
    local quality = info and info.quality
    if quality == nil and info and info.hyperlink then
        if C_Item and C_Item.GetItemInfo then
            quality = select(3, C_Item.GetItemInfo(info.hyperlink))
        elseif GetItemInfo then
            quality = select(3, GetItemInfo(info.hyperlink))
        end
    end
    return quality
end

local function HasSellValue(info)
    if not info or info.hasNoValue then return false end

    local itemID = info.itemID or ItemIDFromLink(info.hyperlink)
    if not itemID then return false end

    local sellPrice = ReadVendorPrice(info)
    if sellPrice == nil then
        -- If item data is not loaded yet, allow Blizzard to decide at the vendor.
        return true
    end

    return tonumber(sellPrice) and tonumber(sellPrice) > 0
end

local function TooltipHasText(bag, slot, ...)
    local needles = { ... }
    local text = ""

    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
        if ok and data and data.lines then
            for _, line in ipairs(data.lines) do
                if line and line.leftText then
                    text = text .. "\n" .. tostring(line.leftText):lower()
                end
            end
        end
    end

    if text == "" and GameTooltip and GameTooltip.SetBagItem then
        local scanner = Vendor.scannerTooltip
        if not scanner then
            scanner = CreateFrame("GameTooltip", "BearMinimumVendorScannerTooltip", nil, "GameTooltipTemplate")
            scanner:SetOwner(UIParent, "ANCHOR_NONE")
            Vendor.scannerTooltip = scanner
        end

        scanner:ClearLines()
        local ok = pcall(scanner.SetBagItem, scanner, bag, slot)
        if ok then
            for i = 1, scanner:NumLines() do
                local left = _G["BearMinimumVendorScannerTooltipTextLeft" .. i]
                if left and left.GetText then
                    text = text .. "\n" .. tostring(left:GetText() or ""):lower()
                end
            end
        end
        scanner:Hide()
    end

    for _, needle in ipairs(needles) do
        if needle and text:find(tostring(needle):lower(), 1, true) then
            return true
        end
    end

    return false
end

IsEquipmentSetAssignment = function(bag, slot)
    return TooltipHasText(bag, slot, "equipment sets:")
end

local function IsSetItem(bag, slot)
    return TooltipHasText(
        bag,
        slot,
        "set:",
        "set (",
        "set bonus",
        "equipment sets:"
    )
end

local function IsBOEOrWarbound(bag, slot)
    return TooltipHasText(
        bag,
        slot,
        "binds when equipped",
        "bind on equip",
        "warbound",
        "warbound until equipped"
    )
end

local function IsCraftingToolOrProtectedItem(info, bag, slot)
    if not info then return false end

    local itemName, itemLink = nil, info.hyperlink
    local itemClass, itemSubClass, equipLoc, classID, subClassID, isCraftingReagent
    if C_Item and C_Item.GetItemInfo then
        itemName, itemLink, _, _, _, itemClass, itemSubClass, _, equipLoc, _, _, classID, subClassID, _, _, _, isCraftingReagent = C_Item.GetItemInfo(info.hyperlink or info.itemID)
    elseif GetItemInfo then
        itemName, itemLink, _, _, _, itemClass, itemSubClass, _, equipLoc, _, _, classID, subClassID, _, _, _, isCraftingReagent = GetItemInfo(info.hyperlink or info.itemID)
    end

    -- GetItemInfo can be delayed. GetItemInfoInstant gives class IDs immediately and is the source of truth here.
    if C_Item and C_Item.GetItemInfoInstant then
        local instantName, _, _, instantEquipLoc, _, instantClassID, instantSubClassID = C_Item.GetItemInfoInstant(info.hyperlink or info.itemID)
        itemName = itemName or instantName
        equipLoc = equipLoc or instantEquipLoc
        classID = classID or instantClassID
        subClassID = subClassID or instantSubClassID
    elseif GetItemInfoInstant then
        local instantName, _, _, instantEquipLoc, _, instantClassID, instantSubClassID = GetItemInfoInstant(info.hyperlink or info.itemID)
        itemName = itemName or instantName
        equipLoc = equipLoc or instantEquipLoc
        classID = classID or instantClassID
        subClassID = subClassID or instantSubClassID
    end

    local lowerName = tostring(itemName or itemLink or ""):lower()
    local lowerClass = tostring(itemClass or ""):lower()
    local lowerSubClass = tostring(itemSubClass or ""):lower()
    local lowerEquip = tostring(equipLoc or ""):lower()

    local professionClassID = Enum and Enum.ItemClass and Enum.ItemClass.Profession
    local tradegoodsClassID = Enum and Enum.ItemClass and (Enum.ItemClass.Tradeskill or Enum.ItemClass.Tradegoods)

    if isCraftingReagent then
        return true
    end
    if classID == professionClassID or classID == 19 then
        return true
    end
    -- Trade Goods / Tradeskill items are never automatic sell/highlight candidates.
    if classID == tradegoodsClassID or classID == 7 then
        return true
    end
    if lowerEquip == "invtype_profession_tool" or lowerEquip == "invtype_profession_gear" then
        return true
    end
    if lowerClass:find("profession", 1, true)
        or lowerClass:find("trade", 1, true)
        or lowerClass:find("tradeskill", 1, true)
        or lowerSubClass:find("profession", 1, true)
        or lowerSubClass:find("craft", 1, true)
        or lowerSubClass:find("herb", 1, true)
        or lowerSubClass:find("metal", 1, true)
        or lowerSubClass:find("stone", 1, true)
        or lowerSubClass:find("cloth", 1, true)
        or lowerSubClass:find("leather", 1, true)
        or lowerSubClass:find("elemental", 1, true)
        or lowerSubClass:find("enchant", 1, true)
        or lowerSubClass:find("jewelcraft", 1, true)
        or lowerSubClass:find("cooking", 1, true)
        or lowerSubClass:find("inscription", 1, true)
    then
        return true
    end

    if TooltipHasText and TooltipHasText(bag, slot,
        "crafting reagent",
        "optional crafting reagent",
        "reagent",
        "profession equipment",
        "profession tool",
        "crafting tool"
    ) then
        return true
    end

    if lowerName:find("hearthstone", 1, true)
        or lowerName:find("teleport", 1, true)
        or lowerName:find("portal", 1, true)
        or lowerName:find("wormhole", 1, true)
        or lowerName:find("transporter", 1, true)
        or lowerName:find("teleporter", 1, true)
        or lowerName:find("waystone", 1, true)
        or lowerName:find("mole machine", 1, true)
        or lowerName:find("dimensional ripper", 1, true)
        or lowerName:find("ultrasafe transporter", 1, true)
        or lowerName:find("wrap of unity", 1, true)
        or lowerName:find("shroud of cooperation", 1, true)
        or lowerName:find("cloak of coordination", 1, true)
    then
        return true
    end

    if TooltipHasText and TooltipHasText(bag, slot,
        "teleports",
        "teleport",
        "returns you to",
        "return you to",
        "portal",
        "wormhole",
        "transporter",
        "teleporter",
        "transport",
        "mole machine",
        "hearthstone"
    ) then
        return true
    end

    return false
end

local IsAutoSellCandidate


function IsAutoSellCandidate(bag, slot)
    if not CraftCacheVendorEnabled() or CraftCacheOwnsVendor() then return false end
    if bag == nil or slot == nil then return false end

    local info = GetBagItemInfo(bag, slot)
    if not info then return false end
    if not HasSellValue(info) then return false end

    local itemID = info.itemID or ItemIDFromLink(info.hyperlink)

    local route, routeItem = GetCraftCacheVendorRoute(info, bag, slot)
    if itemID and routeItem and CCACHE_IsProtected and CCACHE_IsProtected(itemID, routeItem) then
        return false
    end

    -- Independent sell-execution safeguard: never vendor unmarked WuE gear,
    -- even if some other route writer ever recommends VEND for the item.
    if routeItem and CCACHE_IsWarboundUntilEquipped
        and CCACHE_IsWarboundUntilEquipped(routeItem) then
        local action = CCACHE_GetItemAction and CCACHE_GetItemAction(itemID, routeItem)
        if action ~= "sell" then return false end
        return route == "VEND", info
    end

    -- Only CraftCache VEND routes may be sold by the vendor executor.
    -- SELL-marked items that resolve to AH or unresolved SELL must remain in bags for the AH/delete workflows.
    if itemID and route == "VEND" then
        return true, info
    end

    if IsSetItem and IsSetItem(bag, slot) then return false end

    -- Automatic rules are intentionally conservative:
    -- only gray-quality vendor trash is auto-sold/highlighted.
    if IsBOEOrWarbound and IsBOEOrWarbound(bag, slot) then return false end
    if IsCraftingToolOrProtectedItem(info, bag, slot) then return false end

    local quality = GetItemQuality(info)
    return quality ~= nil and quality == 0, info
end

local function ForEachSellContainerSlot(callback)
    if type(callback) ~= "function" then return end
    if not C_Container or not C_Container.GetContainerNumSlots then return end

    local firstBag = BACKPACK_CONTAINER or 0
    local lastBag = NUM_BAG_SLOTS or 4
    local seen = {}

    for bag = firstBag, lastBag do
        seen[bag] = true
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            callback(bag, slot)
        end
    end

    local reagentBag = REAGENTBAG_CONTAINER
        or (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag)
    if reagentBag ~= nil and not seen[reagentBag] then
        local slots = C_Container.GetContainerNumSlots(reagentBag) or 0
        for slot = 1, slots do
            callback(reagentBag, slot)
        end
    end
end

local function BuildSellQueue()
    wipe(sellQueue)
    sellIndex = 1

    if not CraftCacheVendorEnabled() or CraftCacheOwnsVendor() then return end

    ForEachSellContainerSlot(function(bag, slot)
        if IsAutoSellCandidate(bag, slot) then
            table.insert(sellQueue, { bag = bag, slot = slot })
        end
    end)
end


local function IsVendorReady()
    if not CraftCacheVendorEnabled() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if not MerchantFrame or not MerchantFrame:IsShown() then return false end
    if MerchantFrame.selectedTab and MerchantFrame.selectedTab ~= 1 then return false end
    if not C_Container or not C_Container.UseContainerItem then return false end
    return true
end

local function FinishSelling()
    selling = false
    BuildSellQueue()
    Vendor:RefreshVendorPanel()
    Vendor:RefreshHighlights()
end

local allowVendorSell
local RefreshSoon
local RefreshDeleteButton

local function SellBatch()
    if not allowVendorSell then return end
    if selling or not IsVendorReady() then return end

    BuildSellQueue()
    if #sellQueue == 0 then
        Vendor:RefreshVendorPanel()
        Vendor:RefreshHighlights()
        return
    end

    selling = true
    local function SellOne()
        if not IsVendorReady() then
            FinishSelling()
            return
        end

        local item
        while sellIndex <= #sellQueue and not item do
            local candidate = sellQueue[sellIndex]
            sellIndex = sellIndex + 1
            if candidate and IsAutoSellCandidate(candidate.bag, candidate.slot) then
                item = candidate
            end
        end

        if not item then
            FinishSelling()
            return
        end

        local okUse = pcall(C_Container.UseContainerItem, item.bag, item.slot)
        if not okUse then
            FinishSelling()
            return
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(0.25, SellOne)
        else
            SellOne()
        end
    end

    SellOne()
end

local function AutoRepair()
    if not CraftCacheVendorEnabled() then return end
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if not CanMerchantRepair or not CanMerchantRepair() then return end
    if not GetRepairAllCost or not RepairAllItems then return end

    local cost = GetRepairAllCost()
    if not cost or cost <= 0 then return end

    local useGuild = false
    if CanGuildBankRepair and CanGuildBankRepair() then
        local guildFunds = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney() or 0
        if guildFunds and guildFunds >= cost then
            useGuild = true
        end
    end

    RepairAllItems(useGuild)
end

function Vendor:RefreshHighlights()
    for _, overlay in pairs(overlays) do
        overlay:Hide()
    end
end

local PositionVendorButton

local function UpdateStatus()
    BuildSellQueue()
    if statusText then
        statusText:SetText("")
        statusText:Hide()
    end

    if RefreshDeleteButton then RefreshDeleteButton() end
end

function Vendor:RefreshVendorPanel()
    UpdateStatus()
end
RefreshDeleteButton = function()
    if deleteButton then deleteButton:Hide() end
    if deletePreview then deletePreview:Hide() end
end

local function EnsureVendorControls()
    if statusText or not MerchantFrame then return end

    statusText = MerchantFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    statusText:SetPoint("TOPLEFT", MerchantFrame, "TOPLEFT", 24, -58)
    statusText:SetPoint("RIGHT", MerchantFrame, "RIGHT", -32, 0)
    statusText:SetJustifyH("LEFT")
    statusText:SetText("")
    statusText:Hide()
end

RefreshSoon = function(delay)
    if C_Timer and C_Timer.After then
        C_Timer.After(delay or 0, function()
            if Vendor and Vendor.RefreshHighlights then Vendor:RefreshHighlights() end
            if Vendor and Vendor.RefreshVendorPanel then Vendor:RefreshVendorPanel() end
            if RefreshDeleteButton then RefreshDeleteButton() end
        end)
    else
        Vendor:RefreshHighlights()
        Vendor:RefreshVendorPanel()
        if RefreshDeleteButton then RefreshDeleteButton() end
    end
end

local function RegisterHooks()
    Vendor.hooked = true
end


local VENDOR_TABLE_HEADER_H = 24
local VENDOR_TABLE_CELL_PAD_X = 8
local VENDOR_TABLE_BORDER_OVERLAP = 1
local VENDOR_TABLE_VENDOR_W = 122
local VENDOR_TABLE_AH_W = 122
local VENDOR_TABLE_MIN_ITEM_W = 220
local VENDOR_TABLE_HEADER_R, VENDOR_TABLE_HEADER_G, VENDOR_TABLE_HEADER_B = 40 / 255, 35 / 255, 31 / 255
local VENDOR_TABLE_BORDER_R, VENDOR_TABLE_BORDER_G, VENDOR_TABLE_BORDER_B = 0.32, 0.30, 0.27

local function Vendor_StyleTableHeaderCell(cell)
    if not cell then return end
    if not cell.__BearMinimumVendorTableStyled then
        if cell.SetBackdrop then
            cell:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                tile = false,
                edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            cell:SetBackdropColor(VENDOR_TABLE_HEADER_R, VENDOR_TABLE_HEADER_G, VENDOR_TABLE_HEADER_B, 0.98)
            cell:SetBackdropBorderColor(VENDOR_TABLE_BORDER_R, VENDOR_TABLE_BORDER_G, VENDOR_TABLE_BORDER_B, 0.95)
        else
            cell.bg = cell:CreateTexture(nil, "BACKGROUND")
            cell.bg:SetAllPoints(cell)
            cell.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            cell.bg:SetColorTexture(VENDOR_TABLE_HEADER_R, VENDOR_TABLE_HEADER_G, VENDOR_TABLE_HEADER_B, 0.98)
        end

        local line = cell:CreateTexture(nil, "ARTWORK")
        line:SetTexture("Interface\\Buttons\\WHITE8X8")
        line:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 2, 0)
        line:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 0)
        line:SetHeight(1)
        line:SetColorTexture(0.015, 0.014, 0.013, 0.90)
        cell.bottomLine = line
        cell.__BearMinimumVendorTableStyled = true
    end

    if not cell.label then
        local label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", cell, "LEFT", VENDOR_TABLE_CELL_PAD_X, 0)
        label:SetPoint("RIGHT", cell, "RIGHT", -4, 0)
        label:SetJustifyH("LEFT")
        label:SetJustifyV("MIDDLE")
        label:SetWordWrap(false)
        label:SetTextColor(0.92, 0.92, 0.92, 1)
        cell.label = label
    end
end

local function Vendor_CreateTableHeaderCell(parent, text)
    local cell = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    cell:SetHeight(VENDOR_TABLE_HEADER_H)
    Vendor_StyleTableHeaderCell(cell)
    cell.label:SetText(text or "")
    return cell
end

local function Vendor_GetSearchPlaceholder(listName)
    if listName == "neverSellList" then
        return "Search Never Sell List"
    end
    return "Search Sell List"
end

local function Vendor_UpdateSearchBoxForList(frame)
    if not frame or not frame.searchBox then return end

    local listName = frame.activeList or "sellList"
    frame.searchText = frame.searchText or {}
    local placeholder = Vendor_GetSearchPlaceholder(listName)

    frame.__vendorSearchProgrammatic = true
    if BearMinimum_ApplyTextEntryStyle then
        BearMinimum_ApplyTextEntryStyle(frame.searchBox, placeholder, function()
            frame.searchText[frame.activeList or "sellList"] = ""
            Vendor:RefreshSellListWindow()
        end)
    elseif frame.searchBox.BearMinimumPlaceholder then
        frame.searchBox.BearMinimumPlaceholder:SetText(placeholder)
    end
    frame.searchBox:SetText(frame.searchText[listName] or "")
    frame.__vendorSearchProgrammatic = false
end

function Vendor:HandleCursorItemDrop()
    if ClearCursor then ClearCursor() end
    if vendorPanel and vendorPanel.dropIndicator then vendorPanel.dropIndicator:Hide() end
    return false
end

function Vendor:HandleActiveCursorItemDrop()
    local frame = vendorPanel
    return Vendor:HandleCursorItemDrop((frame and frame.activeList) or "sellList")
end

local function Vendor_CursorHasDroppableItem()
    if not (CursorHasItem and CursorHasItem()) then return false end
    local cursorType = GetCursorInfo and select(1, GetCursorInfo()) or nil
    return cursorType == "item"
end

local function Vendor_UpdateDropIndicator(frame)
    if not frame or not frame.dropIndicator then return end
    if not Vendor_CursorHasDroppableItem() then
        if frame.dropIndicator:IsShown() then frame.dropIndicator:Hide() end
        return
    end

    local overDropZone = false
    if MouseIsOver then
        overDropZone = (frame.tableHeader and MouseIsOver(frame.tableHeader))
            or (frame.scroll and MouseIsOver(frame.scroll))
            or (frame.content and MouseIsOver(frame.content))
    end

    local shouldShow = frame:IsShown() and Vendor_CursorHasDroppableItem() and overDropZone
    if shouldShow then
        local isNever = (frame.activeList == "neverSellList")
        if frame.dropIndicator.text then
            frame.dropIndicator.text:SetText(isNever and "Drop item here to add it to the Never Sell List" or "Drop item here to add it to the Sell List")
        end
        frame.dropIndicator:Show()
    else
        frame.dropIndicator:Hide()
    end
end

local function Vendor_GetTableWidth(frame)
    local width = frame and frame.scroll and frame.scroll.GetWidth and frame.scroll:GetWidth()
    if not width or width < 1 then
        width = frame and frame.GetWidth and frame:GetWidth()
    end
    return math.max(520, math.floor((width or 520) + 0.5))
end

local function Vendor_ApplyTableLayout(frame)
    if not frame or not frame.tableHeader then return end

    local width = Vendor_GetTableWidth(frame)
    local ahW = VENDOR_TABLE_AH_W
    local vendorW = VENDOR_TABLE_VENDOR_W
    local itemW = width - vendorW - ahW

    if itemW < VENDOR_TABLE_MIN_ITEM_W then
        itemW = VENDOR_TABLE_MIN_ITEM_W
        width = itemW + vendorW + ahW
    end

    frame.vendorTableWidth = width
    frame.vendorItemX = 0
    frame.vendorItemW = itemW
    frame.vendorPriceX = itemW
    frame.vendorPriceW = vendorW
    frame.vendorAHX = itemW + vendorW
    frame.vendorAHW = ahW

    frame.tableHeader:SetWidth(width)
    if frame.content then frame.content:SetWidth(width) end

    local cells = frame.tableHeaderCells
    if cells then
        local columns = {
            { x = frame.vendorItemX, w = frame.vendorItemW },
            { x = frame.vendorPriceX, w = frame.vendorPriceW },
            { x = frame.vendorAHX, w = frame.vendorAHW },
        }

        for index, cell in ipairs(cells) do
            local column = columns[index]
            if cell and column then
                local x = column.x
                local w = column.w
                if index > 1 then
                    x = x - VENDOR_TABLE_BORDER_OVERLAP
                    w = w + VENDOR_TABLE_BORDER_OVERLAP
                end
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT", frame.tableHeader, "TOPLEFT", x, 0)
                cell:SetSize(w, VENDOR_TABLE_HEADER_H)
            end
        end
    end
end

local function EnsureVendorPanelView(parent)
    if vendorPanel then
        if parent and vendorPanel:GetParent() ~= parent then
            vendorPanel:SetParent(parent)
            vendorPanel:ClearAllPoints()
            vendorPanel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
            vendorPanel:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        end
        return vendorPanel
    end

    if not parent then return nil end

    local frame = CreateFrame("Frame", "BearMinimumVendorPanel", parent, "BackdropTemplate")
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    frame:SetFrameStrata(parent.GetFrameStrata and parent:GetFrameStrata() or "DIALOG")
    frame:SetFrameLevel((parent.GetFrameLevel and parent:GetFrameLevel() or 1) + 20)
    frame:EnableMouse(true)
    frame.activeList = "sellList"

    frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -12)
    frame.title:SetPoint("RIGHT", frame, "RIGHT", -170, 0)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    frame.title:SetTextColor(1, 0.82, 0, 1)

    frame.summary = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.summary:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -18, -12)
    frame.summary:SetJustifyH("RIGHT")

    frame.searchText = { sellList = "", neverSellList = "" }
    frame.searchBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.searchBox:SetSize(210, 20)
    frame.searchBox:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 4)
    frame.searchBox:SetAutoFocus(false)
    frame.searchBox:SetMaxLetters(80)
    if frame.searchBox.SetFrameLevel and frame.GetFrameLevel then
        frame.searchBox:SetFrameLevel((frame:GetFrameLevel() or 1) + 40)
    end
    frame.searchBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    frame.searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    frame.searchBox:SetScript("OnTextChanged", function(self)
        if frame.__vendorSearchProgrammatic then return end
        frame.searchText = frame.searchText or {}
        frame.searchText[frame.activeList or "sellList"] = self:GetText() or ""
        Vendor:RefreshSellListWindow()
    end)
    if BearMinimum_ApplyTextEntryStyle then
        BearMinimum_ApplyTextEntryStyle(frame.searchBox, Vendor_GetSearchPlaceholder(frame.activeList), function()
            frame.searchText = frame.searchText or {}
            frame.searchText[frame.activeList or "sellList"] = ""
            Vendor:RefreshSellListWindow()
        end)
    end

    frame.help = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.help:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
    frame.help:SetPoint("RIGHT", frame, "RIGHT", -18, 0)
    frame.help:SetJustifyH("LEFT")

    frame.line = frame:CreateTexture(nil, "ARTWORK")
    frame.line:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.line:SetPoint("TOPLEFT", frame.help, "BOTTOMLEFT", 0, -12)
    frame.line:SetPoint("RIGHT", frame, "RIGHT", -18, 0)
    frame.line:SetHeight(1)
    frame.line:SetColorTexture(0.015, 0.014, 0.013, 0.88)

    frame.tableHeader = CreateFrame("Frame", nil, frame)
    frame.tableHeader:EnableMouse(true)
    frame.tableHeader:SetPoint("TOPLEFT", frame.line, "BOTTOMLEFT", 0, -10)
    frame.tableHeader:SetHeight(VENDOR_TABLE_HEADER_H)
    frame.tableHeader:SetScript("OnReceiveDrag", function()
        Vendor:HandleActiveCursorItemDrop()
    end)

    frame.tableHeaderCells = {
        Vendor_CreateTableHeaderCell(frame.tableHeader, "Item"),
        Vendor_CreateTableHeaderCell(frame.tableHeader, "Vendor Price"),
        Vendor_CreateTableHeaderCell(frame.tableHeader, "AH Price"),
    }

    frame.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", frame.tableHeader, "BOTTOMLEFT", 0, -1)
    frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, 14)
    frame.scroll:EnableMouseWheel(true)
    frame.scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 36
        local newValue = self:GetVerticalScroll() - (delta * step)
        local maxValue = self:GetVerticalScrollRange() or 0
        if newValue < 0 then newValue = 0 end
        if newValue > maxValue then newValue = maxValue end
        self:SetVerticalScroll(newValue)
    end)

    frame.scroll.listBackground = frame.scroll:CreateTexture(nil, "BACKGROUND", nil, -7)
    frame.scroll.listBackground:SetAllPoints(frame.scroll)
    Vendor_SetListTexture(frame.scroll.listBackground, 0.94)

    Vendor_StyleScrollFrame(frame.scroll, frame)

    frame.content = CreateFrame("Frame", nil, frame.scroll)
    frame.content:EnableMouse(true)
    frame.content:SetSize(780, 250)
    frame.content:ClearAllPoints()
    frame.content:SetPoint("TOPLEFT", frame.scroll, "TOPLEFT", 0, 0)
    frame.scroll:SetScrollChild(frame.content)

    frame.dropIndicator = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame.dropIndicator:SetPoint("TOPLEFT", frame.tableHeader, "TOPLEFT", 0, 0)
    frame.dropIndicator:SetPoint("BOTTOMRIGHT", frame.scroll, "BOTTOMRIGHT", -2, 2)
    frame.dropIndicator:SetFrameStrata(frame:GetFrameStrata())
    frame.dropIndicator:SetFrameLevel((frame:GetFrameLevel() or 1) + 60)
    frame.dropIndicator:EnableMouse(false)
    if frame.dropIndicator.SetBackdrop then
        frame.dropIndicator:SetBackdrop({
            bgFile = "Interface\Buttons\WHITE8X8",
            edgeFile = "Interface\Tooltips\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        frame.dropIndicator:SetBackdropColor(1.0, 0.82, 0.0, 0.10)
        frame.dropIndicator:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.85)
    end
    frame.dropIndicator.text = frame.dropIndicator:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.dropIndicator.text:SetPoint("CENTER", frame.dropIndicator, "CENTER", 0, 0)
    frame.dropIndicator.text:SetWidth(360)
    frame.dropIndicator.text:SetJustifyH("CENTER")
    frame.dropIndicator.text:SetTextColor(1, 0.82, 0, 1)
    frame.dropIndicator:Hide()

    frame:SetScript("OnReceiveDrag", function()
        Vendor:HandleActiveCursorItemDrop()
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and CursorHasItem and CursorHasItem() then
            Vendor:HandleActiveCursorItemDrop()
        end
    end)
    frame.scroll:SetScript("OnReceiveDrag", function()
        Vendor:HandleActiveCursorItemDrop()
    end)
    frame.content:SetScript("OnReceiveDrag", function()
        Vendor:HandleActiveCursorItemDrop()
    end)
    frame.content:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and CursorHasItem and CursorHasItem() then
            Vendor:HandleActiveCursorItemDrop()
        end
    end)

    frame.empty = frame.content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.empty:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 12, -10)

    frame:SetScript("OnSizeChanged", function(self)
        Vendor_ApplyTableLayout(self)
    end)
    frame:SetScript("OnUpdate", function(self)
        Vendor_UpdateDropIndicator(self)
    end)

    Vendor_ApplyTableLayout(frame)

    frame:Hide()
    vendorPanel = frame
    return frame
end

function Vendor:EnsureBearMinimumPanel(parent)
    return EnsureVendorPanelView(parent)
end

function Vendor:GetBearMinimumList()
    local frame = vendorPanel
    return (frame and frame.activeList) or "sellList"
end

function Vendor:SetBearMinimumList(listName)
    local frame = vendorPanel
    if not frame then return end
    frame.activeList = (listName == "neverSellList") and "neverSellList" or "sellList"
    Vendor_UpdateSearchBoxForList(frame)
    Vendor:RefreshSellListWindow()
end

function Vendor:ShowBearMinimumPanel()
    return nil
end

function Vendor:HideBearMinimumPanel()
    if vendorPanel then
        vendorPanel:Hide()
    end
end

function Vendor:RefreshSellListWindow()
end

local function OnEvent(_, event)
    if event == "MERCHANT_SHOW" then
        AutoRepair()
        EnsureVendorControls()
        BuildSellQueue()
        Vendor:RefreshVendorPanel()
        Vendor:RefreshHighlights()
        if RefreshDeleteButton then RefreshDeleteButton() end

        if C_Timer and C_Timer.After then
            C_Timer.After(0.75, function()
                if IsVendorReady and IsVendorReady() then
                    allowVendorSell = true
                    SellBatch()
                    allowVendorSell = false
                end
            end)
        elseif IsVendorReady and IsVendorReady() then
            allowVendorSell = true
            SellBatch()
            allowVendorSell = false
        end
    elseif event == "MERCHANT_CLOSED" then
        selling = false
        wipe(sellQueue)
        sellIndex = 1
        Vendor:RefreshVendorPanel()
        Vendor:RefreshHighlights()
        if deleteButton then deleteButton:Hide() end
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        RegisterHooks()
    else
        OnEvent(self, event)
    end
end)
