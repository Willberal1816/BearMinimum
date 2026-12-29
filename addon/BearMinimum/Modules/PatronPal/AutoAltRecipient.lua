local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- PatronPal Auto Alt Recipient - stepwise rebuild.
-- Default diagnostics do not write to Blizzard's To: field.
-- /ppauto fill performs a controlled one-time write only when CraftDB has
-- exactly one safe exact-match candidate for the visible order item.

local UNKNOWN = "Unknown"
local Trim = BearMinimum.Trim

local function Normalize(text)
    return Trim(text):lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("[%[%]]", ""):gsub("%s+", " ")
end

local function Print(message)
    if BearMinimum and BearMinimum.Print then
        BearMinimum.Print(message, "|cff00ccffPatronPal:|r ")
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffPatronPal:|r " .. tostring(message))
    elseif print then
        print("PatronPal: " .. tostring(message))
    end
end

local function PrintWarning(message)
    message = tostring(message or "")
    if message == "" then
        return
    end

    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff3030PatronPal: " .. message .. "|r")
    else
        Print(message)
    end

    if UIErrorsFrame and type(UIErrorsFrame.AddMessage) == "function" then
        UIErrorsFrame:AddMessage(message, 1, 0.1, 0.1, 1.0)
    end
end

local function RootFrame()
    return _G.ProfessionsCustomerOrdersFrame
end

local function SafeShown(frame)
    if type(frame) ~= "table" or type(frame.IsShown) ~= "function" then
        return false
    end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function SafeVisible(frame)
    if type(frame) ~= "table" or type(frame.IsVisible) ~= "function" then
        return false
    end
    local ok, visible = pcall(frame.IsVisible, frame)
    return ok and visible == true
end

local function GetFrameText(frame)
    if type(frame) ~= "table" or type(frame.GetText) ~= "function" then
        return ""
    end
    local ok, text = pcall(frame.GetText, frame)
    if ok and type(text) == "string" then
        return text
    end
    return ""
end


local cachedRecipientBox = nil

local function Lower(text)
    return Trim(text):lower()
end

local function SafeEnabled(frame)
    if type(frame) ~= "table" then
        return false
    end
    if type(frame.IsEnabled) == "function" then
        local ok, enabled = pcall(frame.IsEnabled, frame)
        if ok then
            return enabled == true or enabled == 1
        end
    end
    return true
end

local function GetFrameName(frame)
    if type(frame) ~= "table" then
        return ""
    end
    if type(frame.GetName) == "function" then
        local ok, name = pcall(frame.GetName, frame)
        if ok and type(name) == "string" then
            return name
        end
    end
    return ""
end

local function SafeFramePoint(frame, methodName)
    if type(frame) ~= "table" or type(frame[methodName]) ~= "function" then
        return nil
    end

    local ok, value = pcall(frame[methodName], frame)
    if ok and type(value) == "number" then
        return value
    end

    return nil
end

local function FrameBounds(frame)
    return SafeFramePoint(frame, "GetLeft"),
        SafeFramePoint(frame, "GetRight"),
        SafeFramePoint(frame, "GetTop"),
        SafeFramePoint(frame, "GetBottom")
end

local function AppendText(parts, value)
    value = Trim(value)
    if value ~= "" then
        table.insert(parts, value)
    end
end

local function CollectNearbyText(frame)
    local parts = {}

    local function AddRegions(owner)
        if type(owner) ~= "table" or type(owner.GetRegions) ~= "function" then
            return
        end

        local regions = { owner:GetRegions() }
        for _, region in ipairs(regions) do
            AppendText(parts, GetFrameText(region))
        end
    end

    AppendText(parts, GetFrameName(frame))
    AddRegions(frame)

    local parent = frame and type(frame.GetParent) == "function" and frame:GetParent() or nil
    if parent then
        AppendText(parts, GetFrameName(parent))
        AddRegions(parent)

        local grandparent = type(parent.GetParent) == "function" and parent:GetParent() or nil
        if grandparent then
            AppendText(parts, GetFrameName(grandparent))
            AddRegions(grandparent)
        end
    end

    if type(frame) == "table" then
        local commonTextObjects = {
            frame.Label,
            frame.label,
            frame.Text,
            frame.text,
            frame.Title,
            frame.title,
            frame.Instructions,
            frame.instructions,
            frame.Placeholder,
            frame.placeholder,
        }
        for _, object in pairs(commonTextObjects) do
            AppendText(parts, GetFrameText(object))
        end
    end

    return table.concat(parts, " ")
end

local function LooksLikeEditBox(frame)
    if type(frame) ~= "table" then
        return false
    end

    if type(frame.GetObjectType) == "function" then
        local ok, objectType = pcall(frame.GetObjectType, frame)
        if ok and objectType == "EditBox" then
            return type(frame.GetText) == "function"
        end
    end

    return type(frame.GetText) == "function"
        and (type(frame.SetCursorPosition) == "function" or type(frame.HighlightText) == "function" or type(frame.Insert) == "function")
end

local function TextLooksLikeRecipientLabel(text)
    local normalized = Lower(text):gsub(":", "")
    return normalized == "to"
        or normalized == "recipient"
        or normalized == "player name"
        or normalized == "character name"
        or normalized == "order recipient"
end

local function FindNearbyRecipientLabel(root, box)
    if type(root) ~= "table" or type(box) ~= "table" then
        return false
    end

    local boxLeft, boxRight, boxTop, boxBottom = FrameBounds(box)
    if not boxLeft or not boxRight or not boxTop or not boxBottom then
        return false
    end

    local visited = {}
    local scanned = 0

    local function CheckRegion(region)
        if type(region) ~= "table" or type(region.GetText) ~= "function" then
            return false
        end

        local text = GetFrameText(region)
        if not TextLooksLikeRecipientLabel(text) then
            return false
        end

        local labelLeft, labelRight, labelTop, labelBottom = FrameBounds(region)
        if not labelLeft or not labelRight or not labelTop or not labelBottom then
            return false
        end

        local verticalOverlap = labelBottom <= boxTop + 8 and labelTop >= boxBottom - 8
        local toLeft = labelRight <= boxLeft + 6 and labelRight >= boxLeft - 130
        local closeAbove = labelBottom >= boxTop and labelBottom <= boxTop + 30 and labelLeft <= boxRight and labelRight >= boxLeft

        return (verticalOverlap and toLeft) or closeAbove
    end

    local function ScanRegions(owner)
        if type(owner) ~= "table" or type(owner.GetRegions) ~= "function" then
            return false
        end

        local regions = { owner:GetRegions() }
        for _, region in ipairs(regions) do
            if CheckRegion(region) then
                return true
            end
        end

        return false
    end

    local function Walk(frame, depth)
        if scanned > 520 or depth > 8 or type(frame) ~= "table" or visited[frame] then
            return false
        end
        visited[frame] = true
        scanned = scanned + 1

        if ScanRegions(frame) then
            return true
        end

        if type(frame.GetChildren) == "function" then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                if Walk(child, depth + 1) then
                    return true
                end
            end
        end

        return false
    end

    return Walk(root, 1)
end

local function ScoreByFramePosition(root, box)
    if type(root) ~= "table" or type(box) ~= "table" then
        return 0
    end

    local rootLeft, rootRight, rootTop, rootBottom = FrameBounds(root)
    local boxLeft, boxRight, boxTop, boxBottom = FrameBounds(box)
    if not rootLeft or not rootRight or not rootTop or not rootBottom or not boxLeft or not boxRight or not boxTop or not boxBottom then
        return 0
    end

    local rootWidth = math.max((rootRight - rootLeft), 1)
    local rootHeight = math.max((rootTop - rootBottom), 1)
    local boxCenterX = ((boxLeft + boxRight) / 2 - rootLeft) / rootWidth
    local boxCenterYFromTop = (rootTop - ((boxTop + boxBottom) / 2)) / rootHeight
    local boxHeight = math.abs(boxTop - boxBottom)

    local score = 0
    if boxCenterX > 0.62 then
        score = score + 55
    end
    if boxCenterYFromTop > 0.13 and boxCenterYFromTop < 0.32 then
        score = score + 45
    end
    if boxHeight > 8 and boxHeight < 34 then
        score = score + 25
    elseif boxHeight >= 58 then
        score = score - 120
    end

    return score
end

local function ScoreRecipientEditBox(root, box)
    local context = Lower(CollectNearbyText(box))
    local score = ScoreByFramePosition(root, box)

    if context:find("recipient", 1, true) then score = score + 100 end
    if context:find("player name", 1, true) then score = score + 90 end
    if context:find("character name", 1, true) then score = score + 80 end
    if context:find("order recipient", 1, true) then score = score + 80 end
    if context:find("personal", 1, true) then score = score + 35 end
    if context:find("customer", 1, true) then score = score + 20 end
    if context:find("crafter", 1, true) then score = score + 20 end
    if context:find("name", 1, true) then score = score + 30 end
    if FindNearbyRecipientLabel(root, box) then score = score + 220 end

    if context:find("search", 1, true) then score = score - 120 end
    if context:find("filter", 1, true) then score = score - 80 end
    if context:find("quantity", 1, true) then score = score - 90 end
    if context:find("amount", 1, true) then score = score - 70 end
    if context:find("commission", 1, true) then score = score - 100 end
    if context:find("tip", 1, true) then score = score - 80 end
    if context:find("note", 1, true) then score = score - 80 end
    if context:find("message", 1, true) then score = score - 60 end
    if context:find("duration", 1, true) then score = score - 60 end

    return score
end

local function FindRecipientEditBox(root)
    if type(root) ~= "table" then
        return nil, 0
    end

    if LooksLikeEditBox(cachedRecipientBox) and SafeVisible(cachedRecipientBox) and SafeEnabled(cachedRecipientBox) then
        local cachedScore = ScoreRecipientEditBox(root, cachedRecipientBox)
        if cachedScore >= 75 then
            return cachedRecipientBox, cachedScore
        end
    end

    local explicitCandidates = {
        root.RecipientEditBox,
        root.recipientEditBox,
        root.NameEditBox,
        root.nameEditBox,
        root.Recipient,
        root.recipient,
        root.OrderRecipient,
        root.orderRecipient,
        root.PlayerNameEditBox,
        root.playerNameEditBox,
        root.CreateOrderPage and root.CreateOrderPage.RecipientEditBox,
        root.CreateOrderPage and root.CreateOrderPage.NameEditBox,
        root.CreateOrderPage and root.CreateOrderPage.OrderRecipient,
        root.OrderForm and root.OrderForm.RecipientEditBox,
        root.OrderForm and root.OrderForm.NameEditBox,
        root.OrderForm and root.OrderForm.OrderRecipient,
        root.OrderForm and root.OrderForm.ToEditBox,
        root.OrderForm and root.OrderForm.ToNameEditBox,
        root.OrderForm and root.OrderForm.CustomerNameEditBox,
        root.OrderForm and root.OrderForm.OrderTargetEditBox,
        root.OrderForm and root.OrderForm.OrderTarget,
        root.OrderForm and root.OrderForm.Recipient and root.OrderForm.Recipient.EditBox,
        root.OrderForm and root.OrderForm.To and root.OrderForm.To.EditBox,
        root.Form and root.Form.RecipientEditBox,
        root.Form and root.Form.NameEditBox,
        root.Form and root.Form.ToEditBox,
        root.Form and root.Form.OrderTargetEditBox,
        root.CustomerOrderForm and root.CustomerOrderForm.RecipientEditBox,
        root.CustomerOrderForm and root.CustomerOrderForm.NameEditBox,
        root.CustomerOrderForm and root.CustomerOrderForm.ToEditBox,
        root.CustomerOrderForm and root.CustomerOrderForm.OrderTargetEditBox,
        root.OrderView and root.OrderView.OrderForm and root.OrderView.OrderForm.RecipientEditBox,
        root.OrderView and root.OrderView.OrderForm and root.OrderView.OrderForm.NameEditBox,
        root.OrderView and root.OrderView.OrderForm and root.OrderView.OrderForm.ToEditBox,
        root.OrderView and root.OrderView.OrderForm and root.OrderView.OrderForm.OrderTargetEditBox,
    }

    local bestBox
    local bestScore = -999

    local function Consider(box, bonus)
        if not LooksLikeEditBox(box) or not SafeVisible(box) or not SafeEnabled(box) then
            return
        end

        local score = ScoreRecipientEditBox(root, box) + (bonus or 0)
        if score > bestScore then
            bestBox = box
            bestScore = score
        end
    end

    for _, box in pairs(explicitCandidates) do
        Consider(box, 80)
    end

    local visited = {}
    local scanned = 0

    local function Walk(frame, depth)
        if scanned > 420 or depth > 7 or type(frame) ~= "table" or visited[frame] then
            return
        end
        visited[frame] = true
        scanned = scanned + 1

        Consider(frame, 0)

        if type(frame.GetChildren) == "function" then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                Walk(child, depth + 1)
            end
        end

        pcall(function()
            for key, child in pairs(frame) do
                if type(child) == "table" and type(key) ~= "function" then
                    local keyText = tostring(key):lower()
                    if keyText ~= "__index" and keyText ~= "parent" and keyText ~= "owner" and not keyText:find("pool", 1, true) then
                        Walk(child, depth + 1)
                    end
                end
            end
        end)
    end

    Walk(root, 1)

    if bestBox and bestScore >= 75 then
        cachedRecipientBox = bestBox
        return bestBox, bestScore
    end

    return nil, bestScore
end

local function FormatFieldText(text)
    text = Trim(text)
    if text == "" then
        return "<empty>"
    end
    return '"' .. text .. '"'
end

local PROFESSION_NAMES = {
    "Alchemy",
    "Blacksmithing",
    "Cooking",
    "Enchanting",
    "Engineering",
    "Fishing",
    "Herbalism",
    "Inscription",
    "Jewelcrafting",
    "Leatherworking",
    "Mining",
    "Skinning",
    "Tailoring",
}

local function CollectVisibleProfessionLabels(root)
    local found = {}
    local foundOrder = {}
    local visited = {}
    local scanned = 0

    local function AddProfessionFromText(text)
        local normalized = Normalize(text)
        if normalized == "" then
            return
        end

        for _, professionName in ipairs(PROFESSION_NAMES) do
            local key = Normalize(professionName)
            if normalized:find(key, 1, true) and not found[professionName] then
                found[professionName] = true
                table.insert(foundOrder, professionName)
            end
        end
    end

    local function ScanRegions(frame)
        if type(frame) ~= "table" or type(frame.GetRegions) ~= "function" then
            return
        end

        local regions = { frame:GetRegions() }
        for _, region in ipairs(regions) do
            if SafeVisible(region) then
                AddProfessionFromText(GetFrameText(region))
            end
        end
    end

    local function Walk(frame, depth)
        if scanned > 420 or depth > 7 or type(frame) ~= "table" or visited[frame] then
            return
        end
        visited[frame] = true
        scanned = scanned + 1

        if SafeVisible(frame) then
            AddProfessionFromText(GetFrameText(frame))
            ScanRegions(frame)
        end

        if type(frame.GetChildren) == "function" then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                Walk(child, depth + 1)
            end
        end
    end

    Walk(root, 1)
    return foundOrder
end

local function JoinList(values)
    if type(values) ~= "table" or #values == 0 then
        return "not detected"
    end
    return table.concat(values, ", ")
end


local function TextContainsAny(text, fragments)
    local normalized = Normalize(text)
    for _, fragment in ipairs(fragments) do
        if normalized:find(Normalize(fragment), 1, true) then
            return true
        end
    end
    return false
end

local ITEM_TEXT_EXCLUDES = {
    "back",
    "create shopping list",
    "track recipe",
    "provide reagents",
    "provide optional reagents",
    "optional reagents",
    "reagents value",
    "use best quality reagents",
    "personal order",
    "minimum quality",
    "note to crafter",
    "enter message here",
    "commission",
    "duration",
    "posting fee",
    "total price",
    "place order",
    "my orders",
    "none",
    "hours",
    "spark",
}

local function TextLooksLikeProfessionSubtitle(text)
    local normalized = Normalize(text)
    if normalized == "" then
        return false
    end

    for _, professionName in ipairs(PROFESSION_NAMES) do
        local profession = Normalize(professionName)
        if normalized == profession or normalized == (profession .. " recipe") then
            return true
        end
    end

    return normalized:match(" recipe$") ~= nil
end

local function TextLooksLikeVisibleItemName(text)
    text = Trim(text)
    if text == "" or text == UNKNOWN then
        return false
    end

    local normalized = Normalize(text)
    if normalized == "" or #normalized < 3 then
        return false
    end

    if TextLooksLikeProfessionSubtitle(text) then
        return false
    end

    if TextContainsAny(text, ITEM_TEXT_EXCLUDES) then
        return false
    end

    if normalized:find("^%d+%s*/", 1, false) or normalized:find("%d+%s*/%s*%d+") then
        return false
    end

    if normalized:find("gold", 1, true) or normalized:find("silver", 1, true) or normalized:find("copper", 1, true) then
        return false
    end

    return normalized:find("%a") ~= nil
end

local function ScoreVisibleItemText(root, region, text)
    if not TextLooksLikeVisibleItemName(text) then
        return -999
    end

    local rootLeft, rootRight, rootTop, rootBottom = FrameBounds(root)
    local left, right, top, bottom = FrameBounds(region)
    if not rootLeft or not rootRight or not rootTop or not rootBottom or not left or not right or not top or not bottom then
        return -999
    end

    local rootWidth = math.max(rootRight - rootLeft, 1)
    local rootHeight = math.max(rootTop - rootBottom, 1)
    local centerX = (((left + right) / 2) - rootLeft) / rootWidth
    local centerY = (rootTop - ((top + bottom) / 2)) / rootHeight
    local textWidth = math.abs(right - left)

    local score = 0
    if centerX >= 0.06 and centerX <= 0.56 then
        score = score + 120
    elseif centerX <= 0.70 then
        score = score + 40
    else
        score = score - 160
    end

    if centerY >= 0.09 and centerY <= 0.25 then
        score = score + 140
    elseif centerY <= 0.34 then
        score = score + 40
    else
        score = score - 120
    end

    if textWidth >= 30 and textWidth <= 360 then
        score = score + 30
    end

    if not Normalize(text):find("%d") then
        score = score + 20
    end

    return score
end

local function ResolveVisibleOrderItem(root)
    if type(root) ~= "table" then
        return nil
    end

    local bestText
    local bestScore = -999
    local visited = {}
    local scanned = 0

    local function Consider(region)
        if not SafeVisible(region) then
            return
        end

        local text = GetFrameText(region)
        local score = ScoreVisibleItemText(root, region, text)
        if score > bestScore then
            bestScore = score
            bestText = Trim(text)
        end
    end

    local function ScanRegions(frame)
        if type(frame) ~= "table" or type(frame.GetRegions) ~= "function" then
            return
        end

        local regions = { frame:GetRegions() }
        for _, region in ipairs(regions) do
            Consider(region)
        end
    end

    local function Walk(frame, depth)
        if scanned > 520 or depth > 8 or type(frame) ~= "table" or visited[frame] then
            return
        end
        visited[frame] = true
        scanned = scanned + 1

        if SafeVisible(frame) then
            Consider(frame)
            ScanRegions(frame)
        end

        if type(frame.GetChildren) == "function" then
            local children = { frame:GetChildren() }
            for _, child in ipairs(children) do
                Walk(child, depth + 1)
            end
        end
    end

    Walk(root, 1)

    if bestText and bestScore >= 120 then
        return {
            itemName = bestText,
            itemSource = "visible item card",
            itemScore = bestScore,
        }
    end

    return nil
end

local function CurrentCharacterKey()
    if CSCD_GetCurrentCharacterKey then
        return CSCD_GetCurrentCharacterKey()
    end

    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if craftDB and type(craftDB.GetCurrentCharacterKey) == "function" then
        return craftDB.GetCurrentCharacterKey()
    end

    return nil
end

local function ResolveWithCraftDB(query)
    query = Trim(query)
    if query == "" then
        return nil
    end

    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if craftDB and type(craftDB.ResolveCraftabilityForItem) == "function" then
        local ok, resolution = pcall(craftDB.ResolveCraftabilityForItem, query)
        if ok and type(resolution) == "table" then
            return resolution
        end
    end

    local finder = nil
    if CSCD and type(CSCD.FindCraftersForItem) == "function" then
        finder = CSCD.FindCraftersForItem
    elseif craftDB and type(craftDB.FindCraftersForItem) == "function" then
        finder = craftDB.FindCraftersForItem
    end

    if not finder then
        return {
            query = query,
            status = "craftdb_unavailable",
            hasMatches = false,
            matches = {},
            crafterCount = 0,
            itemMatches = 0,
            recipeNameMatches = 0,
        }
    end

    local ok, results, meta = pcall(finder, query)
    if not ok or type(results) ~= "table" then
        return {
            query = query,
            status = "lookup_failed",
            hasMatches = false,
            matches = {},
            crafterCount = 0,
            itemMatches = 0,
            recipeNameMatches = 0,
        }
    end

    return {
        query = query,
        status = #results > 0 and "matched" or "not_found",
        hasMatches = #results > 0,
        matches = results,
        crafterCount = #results,
        itemMatches = tonumber(meta and meta.itemMatches) or 0,
        recipeNameMatches = tonumber(meta and meta.recipeNameMatches) or 0,
        bestMatch = results[1],
    }
end

local GetSelectedOrderSelection

local function FormatMatch(match)
    if type(match) ~= "table" then
        return UNKNOWN
    end

    local characterKey = Trim(match.characterKey)
    if characterKey == "" then
        local name = Trim(match.characterName)
        local realm = Trim(match.realm)
        characterKey = name ~= "" and (realm ~= "" and (name .. "-" .. realm) or name) or UNKNOWN
    end

    local flags = {}
    if match.learnedKnown == true then
        table.insert(flags, match.learned ~= false and "known" or "not known")
    else
        table.insert(flags, "learned unknown")
    end

    if match.disabled == true then
        table.insert(flags, "disabled")
    else
        table.insert(flags, match.craftable ~= false and "craftable" or "not craftable")
    end

    if match.matchedByRecipeName == true then
        table.insert(flags, "recipe-name fallback")
    else
        table.insert(flags, "item match")
    end

    local currentKey = CurrentCharacterKey()
    if currentKey and match.characterKey == currentKey then
        table.insert(flags, "current character")
    else
        table.insert(flags, "alt")
    end

    return characterKey
        .. " / " .. tostring(match.professionName or UNKNOWN)
        .. " / " .. tostring(match.itemName or match.recipeName or UNKNOWN)
        .. " / recipe " .. tostring(match.recipeID or UNKNOWN)
        .. " / " .. table.concat(flags, ", ")
end


local function ProfessionMatchesVisible(matchProfession, visibleProfessions)
    if type(visibleProfessions) ~= "table" or #visibleProfessions == 0 then
        return true
    end

    local normalizedMatchProfession = Normalize(matchProfession)
    if normalizedMatchProfession == "" then
        return false
    end

    for _, visibleProfession in ipairs(visibleProfessions) do
        local normalizedVisibleProfession = Normalize(visibleProfession)
        if normalizedVisibleProfession ~= "" and normalizedMatchProfession:find(normalizedVisibleProfession, 1, true) then
            return true
        end
    end

    return false
end

local function BuildRecipientName(match)
    if type(match) ~= "table" then
        return ""
    end

    local name = Trim(match.characterName)
    if name ~= "" then
        return name
    end

    local key = Trim(match.characterKey)
    if key == "" then
        return ""
    end

    local left, right = key:match("^%s*(.-)%s+%-%s+(.-)%s*$")
    if right and right ~= "" then
        return right
    end

    local beforeDash = key:match("^([^%-]+)%-")
    if beforeDash and beforeDash ~= "" then
        return Trim(beforeDash)
    end

    return key
end

local function SameMatchIdentity(left, right)
    if type(left) ~= "table" or type(right) ~= "table" then
        return false
    end

    local leftCharacter = Trim(left.characterKey)
    local rightCharacter = Trim(right.characterKey)
    if leftCharacter == "" or rightCharacter == "" or leftCharacter ~= rightCharacter then
        return false
    end

    local leftRecipe = tostring(left.recipeID or "")
    local rightRecipe = tostring(right.recipeID or "")
    if leftRecipe ~= "" and rightRecipe ~= "" and leftRecipe ~= rightRecipe then
        return false
    end

    local leftProfession = Normalize(left.professionName)
    local rightProfession = Normalize(right.professionName)
    if leftProfession ~= "" and rightProfession ~= "" and leftProfession ~= rightProfession then
        return false
    end

    return true
end

local function IsCraftabilityMatchUsable(match)
    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if craftDB and type(craftDB.IsCraftabilityMatchUsable) == "function" then
        local ok, usable = pcall(craftDB.IsCraftabilityMatchUsable, match)
        if ok then
            return usable == true
        end
    end

    return type(match) == "table"
        and match.disabled ~= true
        and match.learned ~= false
        and match.craftable ~= false
end

local function MatchCanFillOrder(match)
    return type(match) == "table"
        and match.matchedByRecipeName ~= true
        and IsCraftabilityMatchUsable(match)
end

local function BuildNoSkillWarning(query)
    query = Trim(query)
    if query ~= "" then
        return "No personal crafter has the skill level for " .. query .. "."
    end
    return "No personal crafter has the skill level for this order."
end

local function SelectBestResolvedCandidate(candidates, resolution)
    local bestMatch = type(resolution) == "table" and resolution.bestMatch or nil
    if type(bestMatch) ~= "table" then
        return nil
    end

    for _, candidate in ipairs(candidates) do
        if SameMatchIdentity(candidate, bestMatch) then
            return candidate
        end
    end

    return nil
end

local function SelectOnlyRecipientCandidate(candidates)
    local selected
    local selectedKey

    for _, candidate in ipairs(candidates) do
        local recipientName = BuildRecipientName(candidate)
        local recipientKey = Normalize(recipientName)
        if recipientKey ~= "" then
            if not selected then
                selected = candidate
                selectedKey = recipientKey
            elseif recipientKey ~= selectedKey then
                return nil
            end
        end
    end

    return selected
end

local function CollectFillCandidates(matches, visibleProfessions)
    local candidates = {}
    local seen = {}

    for _, match in ipairs(matches or {}) do
        if MatchCanFillOrder(match) and ProfessionMatchesVisible(match.professionName, visibleProfessions) then
            local recipientName = BuildRecipientName(match)
            local key = recipientName .. "|" .. tostring(match.recipeID or "") .. "|" .. tostring(match.professionName or "")
            if recipientName ~= "" and not seen[key] then
                seen[key] = true
                table.insert(candidates, match)
            end
        end
    end

    return candidates
end

local function HasPersonalMatches(matches)
    for _, match in ipairs(matches or {}) do
        if type(match) == "table"
            and match.matchedByRecipeName ~= true
            and match.disabled ~= true
            and match.learned ~= false
            and BuildRecipientName(match) ~= ""
        then
            return true
        end
    end

    return false
end

local function SelectFillCandidate(resolution, visibleProfessions, query)
    if type(resolution) ~= "table" then
        return nil, "CraftDB did not return a usable result."
    end

    if (tonumber(resolution.itemMatches) or 0) <= 0 then
        return nil, "CraftDB did not return an exact item-index match."
    end

    local matches = resolution.matches or {}
    local candidates = CollectFillCandidates(matches, visibleProfessions)

    if #candidates == 0 then
        local reason = "No safe exact CraftDB candidate matched the visible order."
        local warning = HasPersonalMatches(matches) and BuildNoSkillWarning(query) or nil
        return nil, reason, warning
    end

    local resolvedBest = SelectBestResolvedCandidate(candidates, resolution)
    if resolvedBest then
        return resolvedBest, nil
    end

    if #candidates == 1 then
        return candidates[1], nil
    end

    local singleRecipient = SelectOnlyRecipientCandidate(candidates)
    if singleRecipient then
        return singleRecipient, nil
    end

    return nil, "Multiple safe CraftDB candidates matched and no best recipient could be selected."
end


local autoState = {
    itemKey = nil,
    filledText = "",
    filledItemKey = nil,
    suppressedKey = nil,
    warnedKey = nil,
}

local function ResetAutoState()
    autoState.itemKey = nil
    autoState.filledText = ""
    autoState.filledItemKey = nil
    autoState.suppressedKey = nil
    autoState.warnedKey = nil
end

local function SameText(a, b)
    return Normalize(a) == Normalize(b)
end

local function BuildSelectionKey(selection, visibleProfessions)
    if type(selection) ~= "table" then
        return ""
    end

    local itemName = Normalize(selection.itemName or selection.itemLink or selection.recipeName)
    if itemName == "" then
        return ""
    end

    local professions = {}
    if type(visibleProfessions) == "table" then
        for _, professionName in ipairs(visibleProfessions) do
            local profession = Normalize(professionName)
            if profession ~= "" then
                table.insert(professions, profession)
            end
        end
    end
    table.sort(professions)

    return itemName .. "|" .. table.concat(professions, ",")
end

local function ClearEditBoxText(box)
    if type(box) ~= "table" or type(box.SetText) ~= "function" then
        return false
    end

    local ok = pcall(box.SetText, box, "")
    if not ok then
        return false
    end

    if type(box.SetCursorPosition) == "function" then
        pcall(box.SetCursorPosition, box, 0)
    end

    return true
end

local function ResolveFillContext()
    local selection, selectionError, root = GetSelectedOrderSelection()
    if selectionError then
        return nil, selectionError
    end

    local query = Trim(selection and (selection.itemName or selection.itemLink or selection.recipeName))
    if query == "" then
        return nil, "No selected item name was detected."
    end

    local visibleProfessions = root and CollectVisibleProfessionLabels(root) or {}
    local selectionKey = BuildSelectionKey(selection, visibleProfessions)
    if selectionKey == "" then
        return nil, "No stable selected-item key was detected."
    end

    local recipientBox, recipientScore = FindRecipientEditBox(root)
    if not recipientBox then
        return nil, "To field was not detected. Best score: " .. tostring(recipientScore or 0)
    end

    local resolution = ResolveWithCraftDB(query)
    local candidate, reason, warning = SelectFillCandidate(resolution, visibleProfessions, query)
    return {
        root = root,
        selection = selection,
        query = query,
        visibleProfessions = visibleProfessions,
        selectionKey = selectionKey,
        recipientBox = recipientBox,
        recipientScore = recipientScore,
        resolution = resolution,
        candidate = candidate,
        reason = reason,
        warning = warning,
    }, nil
end

local function SetEditBoxText(box, text)
    if type(box) ~= "table" or type(box.SetText) ~= "function" then
        return false, "Detected To: field cannot be written."
    end

    text = Trim(text)
    if text == "" then
        return false, "No recipient name was selected."
    end

    local ok, err = pcall(box.SetText, box, text)
    if not ok then
        return false, tostring(err or "SetText failed")
    end

    if type(box.SetCursorPosition) == "function" then
        pcall(box.SetCursorPosition, box, #text)
    end

    return true, nil
end

local function WarnForFillContext(context, force)
    if type(context) ~= "table" or Trim(context.warning) == "" then
        return false
    end

    local key = context.selectionKey or ""
    if not force and key ~= "" and autoState.warnedKey == key then
        return false
    end

    autoState.warnedKey = key
    PrintWarning(context.warning)
    return true
end

function CPP.FillAutoAltRecipientOnce()
    local context, contextError = ResolveFillContext()
    if not context then
        Print(contextError or "PatronPal fill context could not be resolved.")
        return false
    end

    if not context.candidate then
        if not WarnForFillContext(context, true) then
            Print("Controlled fill skipped: " .. tostring(context.reason or "No safe exact CraftDB candidate matched the visible order."))
        end
        return false
    end

    local recipientName = BuildRecipientName(context.candidate)
    local ok, err = SetEditBoxText(context.recipientBox, recipientName)
    if not ok then
        Print("Controlled fill failed: " .. tostring(err))
        return false
    end

    autoState.itemKey = context.selectionKey
    autoState.filledText = recipientName
    autoState.filledItemKey = context.selectionKey
    autoState.suppressedKey = nil
    autoState.warnedKey = nil

    Print("Controlled fill set To: " .. recipientName .. " for " .. context.query .. ".")
    return true
end

GetSelectedOrderSelection = function()
    local root = RootFrame()
    if not root or not SafeShown(root) then
        return nil, "Place Crafting Order window is not open."
    end

    -- Prefer the currently visible order item card. Blizzard's internal recipe
    -- fields can retain stale values when the player changes customer-order
    -- recipes, while the visible card is the source the player is actually
    -- placing an order for.
    local visibleSelection = ResolveVisibleOrderItem(root)
    if visibleSelection then
        return visibleSelection, nil, root
    end

    if CPP.ResolveSelectedCustomerOrderRecipe then
        local ok, selection = pcall(CPP.ResolveSelectedCustomerOrderRecipe, root)
        if ok and type(selection) == "table" then
            selection.itemSource = selection.itemSource or "api fallback"
            return selection, nil, root
        end
    end

    return nil, "No selected Place Crafting Order recipe was detected.", root
end

function CPP.PrintAutoRecipientDiagnostic(query)
    query = Trim(query)

    local selection, selectionError, root = GetSelectedOrderSelection()
    if query == "" then
        if selectionError then
            Print(selectionError)
            return nil
        end
        query = Trim(selection.itemName or selection.itemLink or selection.recipeName)
    end

    if query == "" then
        Print("No selected item name was detected for PatronPal diagnostics.")
        return nil
    end

    local resolution = ResolveWithCraftDB(query)
    if type(resolution) ~= "table" then
        Print("CraftDB lookup failed for: " .. query)
        return nil
    end

    Print("Auto-recipient diagnostic only. No To: field will be changed.")
    if selection then
        Print("Selected order item: " .. tostring(selection.itemName or UNKNOWN) .. " / source: " .. tostring(selection.itemSource or UNKNOWN) .. " / recipe: " .. tostring(selection.recipeID or UNKNOWN) .. " / min quality: " .. tostring(selection.minimumQuality or UNKNOWN))
    else
        Print("Manual query: " .. query)
    end

    if root then
        Print("Visible profession text: " .. JoinList(CollectVisibleProfessionLabels(root)))
        local recipientBox, recipientScore = FindRecipientEditBox(root)
        if recipientBox then
            local fieldName = GetFrameName(recipientBox)
            if fieldName == "" then
                fieldName = "unnamed edit box"
            end
            Print("To field detected: yes / " .. fieldName .. " / score " .. tostring(recipientScore or 0) .. " / current text " .. FormatFieldText(GetFrameText(recipientBox)))
        else
            Print("To field detected: no / best score " .. tostring(recipientScore or 0))
        end
    end

    local matchKind = "rejected/no match"
    if (tonumber(resolution.itemMatches) or 0) > 0 then
        matchKind = "exact item-index match"
    elseif (tonumber(resolution.recipeNameMatches) or 0) > 0 then
        matchKind = "recipe-name fallback only"
    end

    Print("CraftDB result: " .. matchKind .. " / " .. tostring(resolution.crafterCount or 0) .. " crafter(s), " .. tostring(resolution.itemMatches or 0) .. " item match(es), " .. tostring(resolution.recipeNameMatches or 0) .. " recipe-name match(es).")

    local matches = resolution.matches or {}
    if #matches == 0 then
        Print("Matched crafters: none.")
        return resolution
    end

    local limit = math.min(#matches, 6)
    for index = 1, limit do
        Print("Match " .. tostring(index) .. ": " .. FormatMatch(matches[index]))
    end
    if #matches > limit then
        Print("Additional matches hidden: " .. tostring(#matches - limit))
    end

    local best = resolution.bestMatch or matches[1]
    if type(best) == "table" then
        Print("Best visible candidate from CraftDB: " .. FormatMatch(best))
    end

    return resolution
end

function CPP.UpdateAutoAltRecipient()
    -- Automatic fill on visible item change. This remains intentionally
    -- conservative: it writes only when CraftDB's craftability resolver can
    -- select a safe exact-match recipient and the current To: text is empty or
    -- still contains the previous PatronPal-managed value.
    if InCombatLockdown and InCombatLockdown() then
        return false
    end

    local root = RootFrame()
    if not root or not SafeShown(root) then
        ResetAutoState()
        return false
    end

    local context = ResolveFillContext()
    if not context then
        return false
    end

    local box = context.recipientBox
    local currentText = Trim(GetFrameText(box))
    local selectionChanged = context.selectionKey ~= autoState.itemKey
    local previousFill = Trim(autoState.filledText)
    local currentIsPreviousFill = previousFill ~= "" and SameText(currentText, previousFill)

    if selectionChanged then
        if currentIsPreviousFill then
            ClearEditBoxText(box)
            currentText = ""
        end

        autoState.itemKey = context.selectionKey
        if autoState.suppressedKey ~= context.selectionKey then
            autoState.suppressedKey = nil
        end
    else
        if autoState.filledItemKey == context.selectionKey and previousFill ~= "" then
            if currentText == "" then
                autoState.suppressedKey = context.selectionKey
                return false
            end

            if not SameText(currentText, previousFill) then
                autoState.suppressedKey = context.selectionKey
                return false
            end
        end
    end

    if autoState.suppressedKey == context.selectionKey then
        return false
    end

    if currentText ~= "" and not currentIsPreviousFill then
        return false
    end

    if not context.candidate then
        if currentIsPreviousFill then
            ClearEditBoxText(box)
            autoState.filledText = ""
            autoState.filledItemKey = nil
        end
        WarnForFillContext(context, false)
        return false
    end

    local recipientName = BuildRecipientName(context.candidate)
    if recipientName == "" then
        return false
    end

    if currentText ~= "" and SameText(currentText, recipientName) then
        autoState.filledText = recipientName
        autoState.filledItemKey = context.selectionKey
        return true
    end

    local ok = SetEditBoxText(box, recipientName)
    if ok then
        autoState.filledText = recipientName
        autoState.filledItemKey = context.selectionKey
        autoState.suppressedKey = nil
        autoState.warnedKey = nil
        return true
    end

    return false
end

local AUTO_FILL_ACTIVE_INTERVAL_SECONDS = 0.35

local function RunAutoAltRecipientPoll()
    CPP.UpdateAutoAltRecipient()
end

local autoFrame = CreateFrame and CreateFrame("Frame") or nil
if autoFrame then
    local activeTicker = nil

    local function StopActiveTicker()
        if activeTicker and activeTicker.Cancel then
            activeTicker:Cancel()
        end
        activeTicker = nil
    end

    local function StartActiveTicker()
        if activeTicker then
            return
        end

        RunAutoAltRecipientPoll()

        if not (C_Timer and type(C_Timer.NewTicker) == "function") then
            return
        end

        activeTicker = C_Timer.NewTicker(AUTO_FILL_ACTIVE_INTERVAL_SECONDS, function()
            local root = RootFrame()
            if root and SafeShown(root) then
                RunAutoAltRecipientPoll()
                return
            end

            StopActiveTicker()
            ResetAutoState()
        end)
    end

    local function HookRootFrame()
        local root = RootFrame()
        if not root or autoFrame.hookedRoot == root then
            return root
        end

        autoFrame.hookedRoot = root
        if type(root.HookScript) == "function" then
            pcall(root.HookScript, root, "OnShow", function()
                StartActiveTicker()
            end)
            pcall(root.HookScript, root, "OnHide", function()
                StopActiveTicker()
                ResetAutoState()
            end)
        end

        return root
    end

    local function RefreshRootLifecycle(eventName, addonName)
        if eventName == "ADDON_LOADED"
            and addonName ~= "Blizzard_Professions"
            and addonName ~= "Blizzard_ProfessionsTemplates"
        then
            return
        end

        local root = HookRootFrame()
        if root and SafeShown(root) then
            StartActiveTicker()
        else
            StopActiveTicker()
            ResetAutoState()
        end
    end

    local events = {
        "PLAYER_LOGIN",
        "PLAYER_ENTERING_WORLD",
        "ADDON_LOADED",
        "TRADE_SKILL_SHOW",
        "TRADE_SKILL_CLOSE",
        "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
        "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
        "CRAFTINGORDERS_SHOW_CUSTOMER",
        "CRAFTINGORDERS_HIDE_CUSTOMER",
    }
    for _, eventName in ipairs(events) do
        pcall(autoFrame.RegisterEvent, autoFrame, eventName)
    end
    autoFrame:SetScript("OnEvent", function(_, eventName, addonName)
        RefreshRootLifecycle(eventName, addonName)
    end)

    RefreshRootLifecycle("INITIAL")
end

-- [removed slash] SLASH_BEARMINIMUMPPAUTO1 = "/ppauto"
-- [removed slash] SLASH_BEARMINIMUMPPAUTO2 = "/patronpalauto"
SlashCmdList.BEARMINIMUMPPAUTO = function(message)
    message = Trim(message)
    if Normalize(message) == "fill" then
        CPP.FillAutoAltRecipientOnce()
        return
    end

    CPP.PrintAutoRecipientDiagnostic(message)
end