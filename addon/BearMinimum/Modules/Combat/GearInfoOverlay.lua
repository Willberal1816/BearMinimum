-- BearMinimum: BearMinimum Gear Info Overlay
BearMinimum = BearMinimum or {}

local GearInfo = BearMinimum.GearInfoOverlay or {}
BearMinimum.GearInfoOverlay = GearInfo

local bagOverlays = setmetatable({}, { __mode = "k" })
local charOverlays = setmetatable({}, { __mode = "k" })
local hookedButtons = setmetatable({}, { __mode = "k" })
local refreshPending
local durabilityFrame

local CHARACTER_SLOTS = {
    "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "WristSlot",
    "HandsSlot", "WaistSlot", "LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot",
    "Trinket0Slot", "Trinket1Slot", "MainHandSlot", "SecondaryHandSlot",
}

local LEFT_SIDE_SLOTS = {
    HeadSlot = true, NeckSlot = true, ShoulderSlot = true, BackSlot = true,
    ChestSlot = true, WristSlot = true, HandsSlot = true,
}

local ENCHANT_SLOTS = {
    -- Current-season enchant slots. Slots not listed here can still show their
    -- equipped enchant name if one exists, but will not be marked missing.
    ChestSlot = true,
    LegsSlot = true,
    FeetSlot = true,
    Finger0Slot = true,
    Finger1Slot = true,
    MainHandSlot = true,
}

local LEGACY_ENCHANT_VISIBLE_SLOTS = {
    BackSlot = true,
    WristSlot = true,
}

local GEM_SLOTS = {
    HeadSlot = true, NeckSlot = true, ShoulderSlot = true, ChestSlot = true,
    WristSlot = true, HandsSlot = true, WaistSlot = true, LegsSlot = true,
    FeetSlot = true, Finger0Slot = true, Finger1Slot = true,
}

local EQUIP_LOC_WHITELIST = {
    INVTYPE_HEAD = true, INVTYPE_NECK = true, INVTYPE_SHOULDER = true,
    INVTYPE_BODY = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true,
    INVTYPE_WAIST = true, INVTYPE_LEGS = true, INVTYPE_FEET = true,
    INVTYPE_WRIST = true, INVTYPE_HAND = true, INVTYPE_FINGER = true,
    INVTYPE_TRINKET = true, INVTYPE_CLOAK = true, INVTYPE_WEAPON = true,
    INVTYPE_SHIELD = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND = true, INVTYPE_HOLDABLE = true, INVTYPE_RANGED = true,
    INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true,
}

local EMPTY_SOCKET_TEXTURE = "Interface\\ItemSocketingFrame\\UI-EmptySocket"

local ENCHANT_ITEM_LOOKUP = {
    ["arcane mastery"] = {
        display = "Arcane Mastery",
        realName = "Enchant Weapon - Arcane Mastery",
        itemID = 244031,
    },
    ["serpent form"] = {
        display = "Serpent Form",
        realName = "Enchant Weapon - Serpent Form",
    },
    ["silvermoon's alacrity"] = {
        display = "Silvermoon's Alacrity",
        itemID = 244015,
    },
    ["farstrider's hunt"] = {
        display = "Farstrider's Hunt",
        itemID = 244009,
    },
    ["mark of the worldsoul"] = {
        display = "Mark of the Worldsoul",
        itemID = 243977,
        realName = "Enchant Weapon - Mark of the Worldsoul",
    },
    ["stonebound artistry"] = {
        display = "Stonebound Artistry",
        realName = "Enchant Weapon - Stonebound Artistry",
    },
    ["authority of radiant power"] = {
        display = "Authority of Radiant Power",
        realName = "Enchant Weapon - Authority of Radiant Power",
    },
    ["authority of storms"] = {
        display = "Authority of Storms",
        realName = "Enchant Weapon - Authority of Storms",
    },
    ["authority of the depths"] = {
        display = "Authority of the Depths",
        realName = "Enchant Weapon - Authority of the Depths",
    },
    ["council's guile"] = {
        display = "Council's Guile",
        realName = "Enchant Chest - Council's Guile",
    },
    ["council's intellect"] = {
        display = "Council's Intellect",
        realName = "Enchant Chest - Council's Intellect",
    },
    ["council's might"] = {
        display = "Council's Might",
        realName = "Enchant Chest - Council's Might",
    },
}

local function BearMinimumOn()
    return not BM_IsEnabled or BM_IsEnabled() ~= false
end

local function VisibilityDB()
    local db = BM_DB and BM_DB()
    db = db and db.visibility
    return db and db.gearInfo
end

local function Opt(key)
    local db = VisibilityDB()
    return db and db[key] == true
end

local function AnyEnabled()
    local db = VisibilityDB()
    return db and (db.itemLevel or db.equipStatus or db.enchants or db.durability or db.gems)
end

local function ConfigureReadableFont(fs, size, r, g, b)
    if not fs then return end
    local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    fs:SetFont(fontPath, size or 11, "OUTLINE")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    if r then fs:SetTextColor(r, g, b) end
end

local function ConfigureBlizzardIconFont(fs, size)
    if not fs then return end
    if fs.SetFontObject then fs:SetFontObject(GameFontNormalSmall) end
    if fs.SetFont then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 10, "OUTLINE") end
end

local function GetQualityColorForLink(link)
    local quality
    if link and C_Item and C_Item.GetItemInfo then
        local ok, _name, _link, itemQuality = pcall(C_Item.GetItemInfo, link)
        if ok then quality = itemQuality end
    elseif link and GetItemInfo then
        local ok, _name, _link, itemQuality = pcall(GetItemInfo, link)
        if ok then quality = itemQuality end
    end

    if quality and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(quality)
        if r and g and b then return r, g, b end
    end

    return 1.0, 0.82, 0.0
end

local function GetItemInfoForLink(link)
    if not link then return nil end

    local itemID, itemLevel, equipLoc, classID, subClassID
    if C_Item and C_Item.GetItemInfo then
        _, _, _, itemLevel, _, _, _, _, equipLoc, _, _, classID, subClassID = C_Item.GetItemInfo(link)
    elseif GetItemInfo then
        _, _, _, itemLevel, _, _, _, _, equipLoc, _, _, classID, subClassID = GetItemInfo(link)
    end

    if C_Item and C_Item.GetItemInfoInstant then
        itemID, _, _, equipLoc, _, classID, subClassID = C_Item.GetItemInfoInstant(link)
    elseif GetItemInfoInstant then
        itemID, _, _, equipLoc, _, classID, subClassID = GetItemInfoInstant(link)
    end

    local detailedILvl
    if C_Item and C_Item.GetDetailedItemLevelInfo then
        detailedILvl = C_Item.GetDetailedItemLevelInfo(link)
    elseif GetDetailedItemLevelInfo then
        detailedILvl = GetDetailedItemLevelInfo(link)
    end

    return {
        itemID = itemID,
        itemLevel = detailedILvl or itemLevel,
        equipLoc = equipLoc,
        classID = classID,
        subClassID = subClassID,
    }
end

local function IsActualGearLink(link)
    if not link then return false end

    local equippable
    if C_Item and C_Item.IsEquippableItem then
        local ok, result = pcall(C_Item.IsEquippableItem, link)
        if ok then equippable = result end
    elseif IsEquippableItem then
        local ok, result = pcall(IsEquippableItem, link)
        if ok then equippable = result end
    end
    if equippable == false then return false end

    local info = GetItemInfoForLink(link)
    if not info then return false end

    local equipLoc = tostring(info.equipLoc or "")
    if equipLoc == "" then return false end
    if not EQUIP_LOC_WHITELIST[equipLoc] then return false end
    if equipLoc == "INVTYPE_PROFESSION_TOOL" or equipLoc == "INVTYPE_PROFESSION_GEAR" then return false end

    -- Hard gate: overlays are for real wearable gear only.
    -- This prevents consumables, tokens, reagents, tools, and misc items from showing ilvl/status text.
    local armorClassID = Enum and Enum.ItemClass and Enum.ItemClass.Armor
    local weaponClassID = Enum and Enum.ItemClass and Enum.ItemClass.Weapon
    if info.classID ~= armorClassID and info.classID ~= weaponClassID then
        return false
    end

    return true, info
end

local function GetTooltipDataForBag(bag, slot)
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
        if ok then return data end
    end
end

local function GetTooltipDataForInventorySlot(slotID)
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
        if ok then return data end
    end
end

local function TooltipTextFromData(data)
    local text = ""
    if data and data.lines then
        for _, line in ipairs(data.lines) do
            if line and line.leftText then
                text = text .. "\n" .. tostring(line.leftText)
            end
        end
    end
    return text
end

local function IsCraftedFromTooltipText(text)
    local lower = tostring(text or ""):lower()
    return lower:find("crafted", 1, true) ~= nil
end

local function BindStatusFromTooltipText(text)
    local lower = tostring(text or ""):lower()
    if IsCraftedFromTooltipText(text) then return "CR" end
    if lower:find("warbound", 1, true) or lower:find("warbound until equipped", 1, true) then return "WUE" end
    if lower:find("binds when equipped", 1, true) or lower:find("bind on equip", 1, true) then return "BoE" end
    if lower:find("binds when picked up", 1, true) or lower:find("bind on pickup", 1, true) then return "BoP" end
    if lower:find("soulbound", 1, true) then return "SB" end
    return ""
end

local function CountEmptySockets(text)
    local lower = tostring(text or ""):lower()
    local _, count = lower:gsub("empty socket", "")
    return count or 0
end

local function DurabilityPercentFromTooltip(text)
    local current, maximum = tostring(text or ""):match("Durability%s+(%d+)%s*/%s*(%d+)")
    current, maximum = tonumber(current), tonumber(maximum)
    if current and maximum and maximum > 0 then
        return current, maximum
    end
    return nil, nil
end

local function ParseItemString(link)
    if type(link) ~= "string" then return nil end
    local itemString = link:match("|Hitem:([^|]+)|h") or link:match("item:([^|]+)") or link:match("item:(.+)")
    if not itemString then return nil end
    local fields = {}
    for part in (itemString .. ":"):gmatch("(.-):") do
        fields[#fields + 1] = tonumber(part) or 0
    end
    return fields
end

local function IsGemItemID(itemID)
    if not itemID or itemID <= 0 then return false end
    local classID
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, c = C_Item.GetItemInfoInstant(itemID)
        classID = c
    elseif GetItemInfoInstant then
        local _, _, _, _, _, c = GetItemInfoInstant(itemID)
        classID = c
    end
    return classID == ((Enum and Enum.ItemClass and Enum.ItemClass.Gem) or 3)
end

local function GetGemIDsFromLink(link)
    local results = {}
    local fields = ParseItemString(link)
    if not fields then return results end
    for i = 3, 6 do
        local gemID = tonumber(fields[i]) or 0
        if gemID > 0 and IsGemItemID(gemID) then
            results[#results + 1] = gemID
        end
    end
    return results
end

local function GetEnchantIDFromLink(link)
    local fields = ParseItemString(link)
    if not fields then return 0 end
    return tonumber(fields[2]) or 0
end

local function GetItemLinkByID(itemID)
    if not itemID or itemID <= 0 then return nil end
    if C_Item and C_Item.GetItemLinkByID then
        local ok, link = pcall(C_Item.GetItemLinkByID, itemID)
        if ok and link then return link end
    end
    local link
    local ok, _, value = pcall(GetItemInfo, itemID)
    if ok then link = value end
    if link then return link end
    return "item:" .. tostring(itemID)
end

local function GetItemIconByID(itemID)
    if not itemID or itemID <= 0 then return EMPTY_SOCKET_TEXTURE end
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and icon then return icon end
    end
    local ok, _, _, _, _, _, _, _, _, _, icon = pcall(GetItemInfo, itemID)
    if ok and icon then return icon end
    return EMPTY_SOCKET_TEXTURE
end

local function GetSpellNameByID(spellID)
    if not spellID or spellID <= 0 then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and name and name ~= "" then return name end
    end
    if GetSpellInfo then
        local name = GetSpellInfo(spellID)
        if name and name ~= "" then return name end
    end
end


local function CleanEnchantLineText(text, keepIcon)
    text = tostring(text or "")
    if not keepIcon then
        text = text:gsub("%s?|A.-|a", "")
    end
    text = text:gsub("|cn.-:(.-)|r", "%1")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("^Enchanted:%s*", "")
    text = text:gsub("^Enchant:%s*", "")
    text = text:gsub("^Enchant%s+[^%-]+%-%s*", "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

local function StripEnchantDisplayRank(text)
    text = CleanEnchantLineText(text, false)
    text = text:gsub("%s*%*%s*$", "")
    text = text:gsub("%s*%(%d+%)%s*$", "")
    return text
end

local function NormalizeEnchantLookupName(text)
    text = StripEnchantDisplayRank(text)
    text = text:lower()
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

local function ResolveEnchantItemLookup(tooltipTitle)
    local key = NormalizeEnchantLookupName(tooltipTitle)
    return key and ENCHANT_ITEM_LOOKUP[key] or nil
end

local function ExtractEnchantLine(tooltipData)
    if not tooltipData or not tooltipData.lines then return nil, nil end
    for index, line in ipairs(tooltipData.lines) do
        local txt = line and line.leftText and tostring(line.leftText) or nil
        if txt and (txt:match("^Enchanted:%s*") or txt:match("^Enchant:%s*")) then
            return txt, index
        end
    end
    return nil, nil
end

local function ExtractEquippedEnchantStatLines(tooltipData, enchantLineIndex)
    local lines = {}
    if not tooltipData or not tooltipData.lines or not enchantLineIndex then return lines end

    for i = enchantLineIndex + 1, math.min(#tooltipData.lines, enchantLineIndex + 4) do
        local line = tooltipData.lines[i]
        local txt = line and line.leftText and tostring(line.leftText) or nil
        if txt then
            local clean = CleanEnchantLineText(txt, false)
            local lower = clean:lower()

            if clean == "" then
                if #lines > 0 then break end
            elseif lower:find("^durability") or lower:find("^requires") or lower:find("^sell price") or lower:find("^equipment sets") or lower:find("^unique") or lower:find("^item level") or lower:find("^quality") then
                if #lines > 0 then break end
            elseif clean:find("^%+") or lower:find("increasing ", 1, true) or lower:find("your spells", 1, true) or lower:find("your abilities", 1, true) or lower:find("have a chance", 1, true) then
                lines[#lines + 1] = clean
            elseif #lines > 0 then
                break
            end
        end
    end

    return lines
end

local function GetEnchantDisplayData(link, tooltipData)
    local rawLine, enchantLineIndex = ExtractEnchantLine(tooltipData)
    local tooltipTitle = rawLine and CleanEnchantLineText(rawLine, true) or nil
    local spellID = GetEnchantIDFromLink(link)

    if (not tooltipTitle or tooltipTitle == "") and spellID > 0 then
        tooltipTitle = CleanEnchantLineText(GetSpellNameByID(spellID) or "", true)
    end

    if tooltipTitle and tooltipTitle ~= "" then
        local lookup = ResolveEnchantItemLookup(tooltipTitle)
        local cleanDisplay = (lookup and lookup.display) or StripEnchantDisplayRank(tooltipTitle)
        local statLines = ExtractEquippedEnchantStatLines(tooltipData, enchantLineIndex)

        local tooltipDesc = (#statLines > 0 and table.concat(statLines, "\n")) or nil
        return cleanDisplay, tooltipTitle, tooltipDesc, spellID, lookup and lookup.itemID or nil, lookup and lookup.realName or nil, lookup and lookup.realName or nil
    end

    return nil, nil, nil, 0, nil, nil
end

local function GetBagSlotFromButton(button)
    if not button then return nil, nil end
    if button.GetItemLocation then
        local ok, location = pcall(button.GetItemLocation, button)
        if ok and location and location.GetBagAndSlot then
            local ok2, bag, slot = pcall(location.GetBagAndSlot, location)
            if ok2 and bag ~= nil and slot ~= nil then return bag, slot end
        end
    end
    return button.bagID or button.BagID or button.bag or button.containerID or button.ContainerID,
           button.slotID or button.SlotID or button.slot or button.itemSlot or button.ItemSlot
end

local function GetBagLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    elseif GetContainerItemLink then
        return GetContainerItemLink(bag, slot)
    end
end

local function CreateGemButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(14, 14)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetAllPoints()
    b.border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    b.link = nil
    b.empty = false
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.link then
            GameTooltip:SetHyperlink(self.link)
        elseif self.empty then
            GameTooltip:SetText("Empty gem socket")
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return b
end

local function SetTooltipFromEnchantRealName(tooltip, realName)
    if not tooltip or not realName or realName == "" then return false end
    local itemLink
    local ok, _, value = pcall(GetItemInfo, realName)
    if ok then itemLink = value end
    if itemLink then
        tooltip:SetHyperlink(itemLink)
        return true
    end
    return false
end

local function CreateTextTooltipButton(parent, fontSize, r, g, b)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(160, 16)
    btn.text = btn:CreateFontString(nil, "OVERLAY")
    btn.text:SetAllPoints()
    ConfigureReadableFont(btn.text, fontSize or 10, r or 1, g or 1, b or 1)
    btn.tooltipTitle = nil
    btn.tooltipDesc = nil
    btn.tooltipItemID = nil
    btn.tooltipRealName = nil
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        if not self.tooltipTitle and not self.tooltipDesc then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.tooltipItemID then
            GameTooltip:SetHyperlink("item:" .. tostring(self.tooltipItemID))
            GameTooltip:Show()
            return
        end
        if self.tooltipRealName and SetTooltipFromEnchantRealName(GameTooltip, self.tooltipRealName) then
            GameTooltip:Show()
            return
        end
        if self.tooltipTitle and self.tooltipTitle ~= "" then
            GameTooltip:SetText(self.tooltipTitle)
        end
        if self.tooltipDesc and self.tooltipDesc ~= "" then
            for line in tostring(self.tooltipDesc):gmatch("[^\n]+") do
                GameTooltip:AddLine(line, 0, 1, 0, true)
            end
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return btn
end

local function SetGemButtonState(button, gemID)
    if not button then return end
    if gemID and gemID > 0 then
        button.link = GetItemLinkByID(gemID)
        button.empty = false
        button.icon:SetTexture(GetItemIconByID(gemID))
        button:Show()
    else
        button.link = nil
        button.empty = true
        button.icon:SetTexture(EMPTY_SOCKET_TEXTURE)
        button:Show()
    end
end

local function HideGemButton(button)
    if not button then return end
    button.link = nil
    button.empty = false
    button:Hide()
end

local function SetEnchantButtonState(button, text, tooltipTitle, tooltipDesc, tooltipItemID, tooltipRealName)
    if not button then return end
    button.text:SetText(text or "")
    button.tooltipTitle = tooltipTitle
    button.tooltipDesc = tooltipDesc
    button.tooltipItemID = tooltipItemID
    button.tooltipRealName = tooltipRealName
    button:Show()
end

local function HideEnchantButton(button)
    if not button then return end
    button.text:SetText("")
    button.tooltipTitle = nil
    button.tooltipDesc = nil
    button.tooltipItemID = nil
    button.tooltipRealName = nil
    button:Hide()
end

local function EnsureBagOverlay(button)
    if not button then return nil end
    local overlay = bagOverlays[button]
    if overlay then return overlay end

    overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:SetFrameLevel((button:GetFrameLevel() or 1) + 12)

    overlay.top = overlay:CreateFontString(nil, "OVERLAY")
    overlay.top:SetPoint("TOP", overlay, "TOP", 0, -1)
    overlay.top:SetJustifyH("CENTER")
    ConfigureReadableFont(overlay.top, 12, 1.0, 0.92, 0.20)

    overlay.bottom = overlay:CreateFontString(nil, "OVERLAY")
    overlay.bottom:SetPoint("BOTTOM", overlay, "BOTTOM", 0, 1)
    overlay.bottom:SetJustifyH("CENTER")
    ConfigureReadableFont(overlay.bottom, 10, 0.35, 1.0, 0.35)

    bagOverlays[button] = overlay
    return overlay
end

local function EnsureCharOverlay(button, slotName)
    if not button then return nil end
    local overlay = charOverlays[button]
    if overlay then return overlay end

    overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:SetFrameLevel((button:GetFrameLevel() or 1) + 15)

    overlay.top = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    overlay.top:SetPoint("TOP", overlay, "TOP", 0, -1)
    overlay.top:SetJustifyH("CENTER")
    ConfigureBlizzardIconFont(overlay.top, 11)

    overlay.bottom = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    overlay.bottom:SetPoint("BOTTOM", overlay, "BOTTOM", 0, 1)
    overlay.bottom:SetJustifyH("CENTER")
    ConfigureBlizzardIconFont(overlay.bottom, 10)

    overlay.side = CreateFrame("Frame", nil, button:GetParent() or CharacterFrame)
    overlay.side:SetFrameLevel((button:GetFrameLevel() or 1) + 15)

    local isWeaponSlot = slotName == "MainHandSlot" or slotName == "SecondaryHandSlot"
    local isLeftSide = LEFT_SIDE_SLOTS[slotName] and not isWeaponSlot
    local isRightSide = (not LEFT_SIDE_SLOTS[slotName]) and not isWeaponSlot
    if isWeaponSlot then
        overlay.side:SetSize(180, 46)
        overlay.side:SetPoint("BOTTOMRIGHT", button, "BOTTOMLEFT", -4, -10)
    elseif isLeftSide then
        overlay.side:SetSize(220, 34)
        overlay.side:SetPoint("LEFT", button, "RIGHT", 6, 0)
    else
        overlay.side:SetSize(220, 34)
        overlay.side:SetPoint("RIGHT", button, "LEFT", -6, 0)
    end

    overlay.enchant = CreateTextTooltipButton(overlay.side, isRightSide and 9 or 10, 0.45, 0.85, 1.0)
    if isWeaponSlot then
        overlay.enchant:SetSize(180, 14)
        overlay.enchant:SetPoint("BOTTOMRIGHT", overlay.side, "BOTTOMRIGHT", 0, 0)
        overlay.enchant.text:SetJustifyH("RIGHT")
    elseif isLeftSide then
        overlay.enchant:SetSize(220, 14)
        overlay.enchant:SetPoint("TOPLEFT", overlay.side, "TOPLEFT", 0, 0)
        overlay.enchant.text:SetJustifyH("LEFT")
    else
        overlay.enchant:SetSize(220, 14)
        overlay.enchant:SetPoint("BOTTOMRIGHT", overlay.side, "BOTTOMRIGHT", 0, 0)
        overlay.enchant.text:SetJustifyH("RIGHT")
    end

    overlay.gemButtons = {}
    for i = 1, 3 do
        local gemButton = CreateGemButton(overlay.side)
        overlay.gemButtons[i] = gemButton
        if isWeaponSlot then
            if i == 1 then
                gemButton:SetPoint("BOTTOMRIGHT", overlay.enchant, "TOPRIGHT", 0, 2)
            else
                gemButton:SetPoint("RIGHT", overlay.gemButtons[i - 1], "LEFT", -2, 0)
            end
        elseif isLeftSide then
            if i == 1 then
                gemButton:SetPoint("TOPLEFT", overlay.enchant, "BOTTOMLEFT", 0, -2)
            else
                gemButton:SetPoint("LEFT", overlay.gemButtons[i - 1], "RIGHT", 2, 0)
            end
        else
            if i == 1 then
                gemButton:SetPoint("TOPRIGHT", overlay.side, "TOPRIGHT", 0, 0)
            else
                gemButton:SetPoint("RIGHT", overlay.gemButtons[i - 1], "LEFT", -2, 0)
            end
        end
    end

    charOverlays[button] = overlay
    return overlay
end

local function ClearBagOverlay(overlay)
    if not overlay then return end
    overlay.top:SetText("")
    overlay.bottom:SetText("")
    overlay:Hide()
end

local function ClearCharOverlay(overlay)
    if not overlay then return end
    overlay.top:SetText("")
    overlay.bottom:SetText("")
    HideEnchantButton(overlay.enchant)
    for _, b in ipairs(overlay.gemButtons or {}) do HideGemButton(b) end
    overlay:Hide()
    if overlay.side then overlay.side:Hide() end
end

local function ForEachBagButton(callback)
    if type(callback) ~= "function" then return end
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags.Items then
        for _, button in pairs(ContainerFrameCombinedBags.Items) do callback(button) end
    end
    local frames = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    if frames then
        for _, frame in ipairs(frames) do
            if frame and frame.Items then
                for _, button in pairs(frame.Items) do callback(button) end
            end
        end
    end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        local frame = _G["ContainerFrame" .. i]
        if frame and frame.Items then
            for _, button in pairs(frame.Items) do callback(button) end
        end
    end
end

local function RefreshBagButton(button)
    local overlay = EnsureBagOverlay(button)
    if not overlay then return end
    if not BearMinimumOn() or not AnyEnabled() then ClearBagOverlay(overlay) return end

    local bag, slot = GetBagSlotFromButton(button)
    local link = bag and slot and GetBagLink(bag, slot)
    local isGear, info = IsActualGearLink(link)
    if not isGear then ClearBagOverlay(overlay) return end

    local tooltipText = TooltipTextFromData(GetTooltipDataForBag(bag, slot))
    local anyText = false

    overlay.top:SetText("")
    overlay.bottom:SetText("")

    if Opt("itemLevel") and info and info.itemLevel then
        overlay.top:SetText(tostring(info.itemLevel))
        anyText = true
    end

    if Opt("equipStatus") then
        local status = BindStatusFromTooltipText(tooltipText)
        overlay.bottom:SetText(status)
        if status ~= "" then anyText = true end
    end

    overlay:SetShown(anyText)
end

local function RefreshBags()
    ForEachBagButton(RefreshBagButton)
end

local function EnsureDurabilityFrame()
    if durabilityFrame then return durabilityFrame end
    if not CharacterFrame then return nil end

    durabilityFrame = CreateFrame("Frame", nil, CharacterFrame)
    durabilityFrame:SetSize(92, 18)
    durabilityFrame:SetPoint("TOPLEFT", CharacterFrame, "TOPLEFT", 52, -33)
    durabilityFrame:SetFrameLevel((CharacterFrame:GetFrameLevel() or 1) + 20)

    durabilityFrame.icon = durabilityFrame:CreateTexture(nil, "ARTWORK")
    durabilityFrame.icon:SetSize(16, 16)
    durabilityFrame.icon:SetPoint("LEFT", durabilityFrame, "LEFT", 0, 0)
    durabilityFrame.icon:SetTexture("Interface\\Icons\\Trade_BlackSmithing")

    durabilityFrame.text = durabilityFrame:CreateFontString(nil, "OVERLAY")
    durabilityFrame.text:SetPoint("LEFT", durabilityFrame.icon, "RIGHT", 3, 0)
    ConfigureReadableFont(durabilityFrame.text, 11, 1.0, 0.92, 0.20)

    return durabilityFrame
end

local function RefreshDurabilitySummary()
    local frame = EnsureDurabilityFrame()
    if not frame then return end

    if not CharacterFrame or not CharacterFrame:IsShown() or not BearMinimumOn() or not Opt("durability") then
        frame:Hide()
        return
    end

    local totalCurrent, totalMax = 0, 0
    for _, slotName in ipairs(CHARACTER_SLOTS) do
        local slotID = GetInventorySlotInfo and GetInventorySlotInfo(slotName)
        local link = slotID and GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        if link then
            local text = TooltipTextFromData(GetTooltipDataForInventorySlot(slotID))
            local cur, max = DurabilityPercentFromTooltip(text)
            if cur and max then
                totalCurrent = totalCurrent + cur
                totalMax = totalMax + max
            end
        end
    end

    if totalMax > 0 then
        frame.text:SetText(tostring(math.floor((totalCurrent / totalMax) * 100 + 0.5)) .. "%")
        frame:Show()
    else
        frame:Hide()
    end
end

local function RefreshCharacter()
    if not CharacterFrame or not CharacterFrame:IsShown() then
        for _, overlay in pairs(charOverlays) do ClearCharOverlay(overlay) end
        if durabilityFrame then durabilityFrame:Hide() end
        return
    end

    for _, slotName in ipairs(CHARACTER_SLOTS) do
        local button = _G["Character" .. slotName]
        local overlay = EnsureCharOverlay(button, slotName)

        if overlay then
            overlay.top:SetText("")
            overlay.bottom:SetText("")
            HideEnchantButton(overlay.enchant)
            for _, b in ipairs(overlay.gemButtons or {}) do HideGemButton(b) end

            local slotID = GetInventorySlotInfo and GetInventorySlotInfo(slotName)
            local link = slotID and GetInventoryItemLink and GetInventoryItemLink("player", slotID)
            local isGear, info = IsActualGearLink(link)

            if BearMinimumOn() and AnyEnabled() and isGear then
                local tooltipData = GetTooltipDataForInventorySlot(slotID)
                local tooltipText = TooltipTextFromData(tooltipData)
                local anyCenterText = false
                local anySideText = false
                local qr, qg, qb = GetQualityColorForLink(link)
                overlay.top:SetTextColor(qr, qg, qb, 1)
                overlay.bottom:SetTextColor(qr, qg, qb, 1)

                if Opt("itemLevel") and info and info.itemLevel then
                    overlay.top:SetText(tostring(info.itemLevel))
                    anyCenterText = true
                end

                if Opt("equipStatus") then
                    local status = BindStatusFromTooltipText(tooltipText)
                    overlay.bottom:SetText(status)
                    if status ~= "" then anyCenterText = true end
                end

                if Opt("enchants") and (ENCHANT_SLOTS[slotName] or LEGACY_ENCHANT_VISIBLE_SLOTS[slotName]) then
                    local displayText, tooltipTitle, tooltipDesc, _, tooltipItemID, tooltipRealName = GetEnchantDisplayData(link, tooltipData)
                    if displayText and displayText ~= "" then
                        SetEnchantButtonState(overlay.enchant, displayText, tooltipTitle, tooltipDesc, tooltipItemID, tooltipRealName)
                        overlay.enchant.text:SetTextColor(0.35, 1.0, 0.35)
                        anySideText = true
                    elseif ENCHANT_SLOTS[slotName] then
                        SetEnchantButtonState(overlay.enchant, "Enchant missing", "Enchant missing", nil)
                        overlay.enchant.text:SetTextColor(1.0, 0.15, 0.35)
                        anySideText = true
                    end
                end

                if Opt("gems") and GEM_SLOTS[slotName] then
                    local gemIDs = GetGemIDsFromLink(link)
                    local emptySockets = CountEmptySockets(tooltipText)
                    local displayIndex = 1
                    for _, gemID in ipairs(gemIDs) do
                        if displayIndex <= 3 then
                            SetGemButtonState(overlay.gemButtons[displayIndex], gemID)
                            displayIndex = displayIndex + 1
                            anySideText = true
                        end
                    end
                    for _ = 1, emptySockets do
                        if displayIndex <= 3 then
                            SetGemButtonState(overlay.gemButtons[displayIndex], nil)
                            displayIndex = displayIndex + 1
                            anySideText = true
                        end
                    end
                end

                overlay:SetShown(anyCenterText)
                if overlay.side then overlay.side:SetShown(anySideText) end
            else
                ClearCharOverlay(overlay)
            end
        end
    end

    RefreshDurabilitySummary()
end

local function RefreshAll()
    RefreshBags()
    RefreshCharacter()
end

function CS_GearInfoOverlay_RefreshAll()
    RefreshAll()
end

local function ScheduleRefresh()
    if refreshPending then return end
    refreshPending = true
    local function Run()
        refreshPending = false
        RefreshAll()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.10, Run)
    else
        Run()
    end
end

local function HookBagButton(button)
    if not button or hookedButtons[button] then return end
    hookedButtons[button] = true
    button:HookScript("OnShow", ScheduleRefresh)
end

local function HookBags()
    ForEachBagButton(HookBagButton)
end

local function RegisterHooks()
    if GearInfo.hooked then return end
    GearInfo.hooked = true
    if hooksecurefunc then
        if ContainerFrame_Update then hooksecurefunc("ContainerFrame_Update", ScheduleRefresh) end
        if ContainerFrame_UpdateItems then hooksecurefunc("ContainerFrame_UpdateItems", ScheduleRefresh) end
        if PaperDollItemSlotButton_Update then hooksecurefunc("PaperDollItemSlotButton_Update", ScheduleRefresh) end
        if PaperDollFrame_UpdateStats then hooksecurefunc("PaperDollFrame_UpdateStats", ScheduleRefresh) end
    end
    for _, funcName in ipairs({ "ToggleAllBags", "OpenAllBags", "CloseAllBags", "ToggleBag", "OpenBag", "CloseBag", "ToggleBackpack", "OpenBackpack", "CloseBackpack", "ToggleCharacter" }) do
        if _G[funcName] and hooksecurefunc then hooksecurefunc(funcName, ScheduleRefresh) end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("BAG_UPDATE")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        RegisterHooks()
        HookBags()
        ScheduleRefresh()
    else
        HookBags()
        ScheduleRefresh()
    end
end)
