local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum = BearMinimum or {}
BearMinimum.PatronPal = CPP

-- CS-139: Blizzard's Recraft Equipment flow opens the customer-order form
-- before it has a recipe. Once an item is selected, Blizzard stores that item
-- on Form.recraftGUID and resolves the original recipe. Adapt that lifecycle
-- into PatronPal's existing CraftDB alt-recipient selection without changing
-- the normal-order owner.
--
-- Recraft also transiently tears down/rebuilds form state when the selected
-- item changes. The Blizzard recipient EditBox can retain its text across that
-- transition, so PatronPal must retain ownership of its own prior auto-fill
-- until a new recraft selection is resolved. Otherwise the retained text looks
-- user-entered and the conservative normal overwrite guard correctly refuses
-- to replace it.

local BaseUpdateAutoAltRecipient = CPP.UpdateAutoAltRecipient
if type(BaseUpdateAutoAltRecipient) ~= "function" then
    return
end

local function Trim(text)
    if BearMinimum and type(BearMinimum.Trim) == "function" then
        return BearMinimum.Trim(text)
    end
    local trimmed = tostring(text or "")
    trimmed = trimmed:gsub("^%s+", "")
    trimmed = trimmed:gsub("%s+$", "")
    return trimmed
end

local function Normalize(text)
    return Trim(text):lower()
end

local function SafeShown(frame)
    if type(frame) ~= "table" or type(frame.IsShown) ~= "function" then
        return false
    end
    local ok, shown = pcall(frame.IsShown, frame)
    return ok and shown == true
end

local function SafeGetText(frame)
    if type(frame) ~= "table" or type(frame.GetText) ~= "function" then
        return ""
    end
    local ok, text = pcall(frame.GetText, frame)
    return ok and type(text) == "string" and text or ""
end

local function BuildRecipientName(match)
    if type(match) ~= "table" then
        return ""
    end

    local name = Trim(match.characterName)
    if name ~= "" then
        return name
    end

    return Trim(match.characterKey)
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

    return tonumber(left.recipeID) == tonumber(right.recipeID)
end

local function IsUsableExactRecipeMatch(match, recipeID)
    if type(match) ~= "table" or tonumber(match.recipeID) ~= tonumber(recipeID) then
        return false
    end
    if match.matchedByRecipeName == true then
        return false
    end

    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if craftDB and type(craftDB.IsCraftabilityMatchUsable) == "function" then
        local ok, usable = pcall(craftDB.IsCraftabilityMatchUsable, match)
        return ok and usable == true
    end

    return match.disabled ~= true and match.learned ~= false and match.craftable ~= false
end

local function SelectRecraftCandidate(resolution, recipeID)
    if type(resolution) ~= "table" or (tonumber(resolution.itemMatches) or 0) <= 0 then
        return nil
    end

    local candidates = {}
    for _, match in ipairs(resolution.matches or {}) do
        if IsUsableExactRecipeMatch(match, recipeID) and BuildRecipientName(match) ~= "" then
            table.insert(candidates, match)
        end
    end

    if #candidates == 0 then
        return nil
    end

    local bestMatch = resolution.bestMatch
    if IsUsableExactRecipeMatch(bestMatch, recipeID) then
        for _, candidate in ipairs(candidates) do
            if SameMatchIdentity(candidate, bestMatch) then
                return candidate
            end
        end
    end

    if #candidates == 1 then
        return candidates[1]
    end

    local selected
    local selectedRecipient
    for _, candidate in ipairs(candidates) do
        local recipient = Normalize(BuildRecipientName(candidate))
        if recipient ~= "" then
            if not selected then
                selected = candidate
                selectedRecipient = recipient
            elseif recipient ~= selectedRecipient then
                return nil
            end
        end
    end

    return selected
end

local function ReadRecraftItem(itemGUID)
    if type(itemGUID) ~= "string" or itemGUID == "" then
        return nil, nil
    end

    local itemName
    local itemLink
    local ok, name, link = pcall(C_Item.GetItemInfo, itemGUID)
    if ok then
        itemName = name
        itemLink = link
    end

    if (not itemLink or itemLink == "") and C_Item and type(C_Item.GetItemLinkByGUID) == "function" then
        local ok, link = pcall(C_Item.GetItemLinkByGUID, itemGUID)
        if ok and type(link) == "string" and link ~= "" then
            itemLink = link
        end
    end

    if (not itemName or itemName == "") and itemLink and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, name = pcall(C_Item.GetItemInfo, itemLink)
        if ok then
            itemName = name
        end
    end

    return itemName, itemLink
end

local function GetRecraftAllocation(form)
    local itemGUID = type(form) == "table" and form.recraftGUID or nil
    if type(itemGUID) == "string" and itemGUID ~= "" then
        return itemGUID
    end

    local transaction = type(form) == "table" and form.transaction or nil
    if type(transaction) == "table" and type(transaction.GetRecraftAllocation) == "function" then
        local ok, allocation = pcall(transaction.GetRecraftAllocation, transaction)
        if ok and type(allocation) == "string" and allocation ~= "" then
            return allocation
        end
    end

    return nil
end

local recraftState = {
    selectionKey = nil,
    filledText = "",
    filledSelectionKey = nil,
    suppressedKey = nil,
}

local function ResetRecraftState()
    recraftState.selectionKey = nil
    recraftState.filledText = ""
    recraftState.filledSelectionKey = nil
    recraftState.suppressedKey = nil
end

local function ClearEditBox(box)
    if type(box) ~= "table" or type(box.SetText) ~= "function" then
        return false
    end
    local ok = pcall(box.SetText, box, "")
    if ok and type(box.SetCursorPosition) == "function" then
        pcall(box.SetCursorPosition, box, 0)
    end
    return ok
end

local function SetEditBox(box, text)
    text = Trim(text)
    if text == "" or type(box) ~= "table" or type(box.SetText) ~= "function" then
        return false
    end

    local ok = pcall(box.SetText, box, text)
    if ok and type(box.SetCursorPosition) == "function" then
        pcall(box.SetCursorPosition, box, #text)
    end
    return ok
end

local function ClearManagedRecraftRecipient(form)
    local recipientBox = type(form) == "table" and form.OrderRecipientTarget or nil
    local previousFill = Trim(recraftState.filledText)
    if previousFill == "" or type(recipientBox) ~= "table" then
        return false
    end

    local currentText = Trim(SafeGetText(recipientBox))
    if currentText ~= "" and Normalize(currentText) == Normalize(previousFill) then
        return ClearEditBox(recipientBox)
    end

    return false
end

local hookedRoot = nil
local function EnsureRecraftRootLifecycle(root)
    if type(root) ~= "table" or hookedRoot == root then
        return
    end

    hookedRoot = root
    if type(root.HookScript) == "function" then
        pcall(root.HookScript, root, "OnHide", function(hiddenRoot)
            local hiddenForm = type(hiddenRoot) == "table" and hiddenRoot.Form or nil
            ClearManagedRecraftRecipient(hiddenForm)
            ResetRecraftState()
        end)
    end
end

local function UpdateRecraftAutoAltRecipient(root, form)
    local recipientBox = form and form.OrderRecipientTarget or nil
    if not SafeShown(recipientBox) then
        return false
    end

    local itemGUID = GetRecraftAllocation(form)
    if not itemGUID then
        return false
    end

    local recipeID = tonumber(form.order and form.order.spellID)
    if not recipeID and C_TradeSkillUI and type(C_TradeSkillUI.GetOriginalCraftRecipeID) == "function" then
        local ok, resolvedRecipeID = pcall(C_TradeSkillUI.GetOriginalCraftRecipeID, itemGUID)
        if ok then
            recipeID = tonumber(resolvedRecipeID)
        end
    end
    if not recipeID then
        return false
    end

    local itemName, itemLink = ReadRecraftItem(itemGUID)
    local query = Trim(itemLink)
    if query == "" then
        query = Trim(itemName)
    end
    if query == "" then
        return false
    end

    local selectionKey = tostring(itemGUID) .. "|" .. tostring(recipeID)
    local currentText = Trim(SafeGetText(recipientBox))
    local previousFill = Trim(recraftState.filledText)
    local selectionChanged = recraftState.selectionKey ~= selectionKey
    local currentIsPreviousFill = previousFill ~= "" and Normalize(currentText) == Normalize(previousFill)

    if selectionChanged then
        if currentIsPreviousFill then
            ClearEditBox(recipientBox)
            currentText = ""
        end
        recraftState.selectionKey = selectionKey
        if recraftState.suppressedKey ~= selectionKey then
            recraftState.suppressedKey = nil
        end
    elseif recraftState.filledSelectionKey == selectionKey and previousFill ~= "" then
        if currentText == "" then
            recraftState.suppressedKey = selectionKey
            return false
        end
        if not currentIsPreviousFill then
            recraftState.suppressedKey = selectionKey
            return false
        end
    end

    if recraftState.suppressedKey == selectionKey then
        return false
    end
    if currentText ~= "" and not currentIsPreviousFill then
        return false
    end

    local craftDB = BearMinimum and BearMinimum.CraftDatabase or nil
    if not craftDB or type(craftDB.ResolveCraftabilityForItem) ~= "function" then
        return false
    end

    local ok, resolution = pcall(craftDB.ResolveCraftabilityForItem, query)
    if not ok or type(resolution) ~= "table" then
        return false
    end

    local candidate = SelectRecraftCandidate(resolution, recipeID)
    if not candidate then
        if currentIsPreviousFill then
            ClearEditBox(recipientBox)
            recraftState.filledText = ""
            recraftState.filledSelectionKey = nil
        end
        return false
    end

    local recipientName = BuildRecipientName(candidate)
    if recipientName == "" then
        return false
    end

    if currentText ~= "" and Normalize(currentText) == Normalize(recipientName) then
        recraftState.filledText = recipientName
        recraftState.filledSelectionKey = selectionKey
        return true
    end

    if SetEditBox(recipientBox, recipientName) then
        recraftState.filledText = recipientName
        recraftState.filledSelectionKey = selectionKey
        recraftState.suppressedKey = nil
        return true
    end

    return false
end

function CPP.UpdateAutoAltRecipient()
    local root = _G.ProfessionsCustomerOrdersFrame
    local form = root and root.Form or nil

    if not SafeShown(root) then
        ClearManagedRecraftRecipient(form)
        ResetRecraftState()
        return BaseUpdateAutoAltRecipient()
    end

    EnsureRecraftRootLifecycle(root)

    if SafeShown(form) and type(form.order) == "table" and form.order.isRecraft == true then
        -- Do not fall through to the generic visible-text resolver while the
        -- Recraft form is waiting for an item. The selected item GUID is the
        -- authoritative state transition for this workflow.
        return UpdateRecraftAutoAltRecipient(root, form)
    end

    if SafeShown(form) and type(form.order) == "table" then
        -- A real non-Recraft order replaced the Recraft workflow while the
        -- customer-order window stayed open. Clear only PatronPal-owned text,
        -- then return ownership to the established normal-order implementation.
        ClearManagedRecraftRecipient(form)
        ResetRecraftState()
        return BaseUpdateAutoAltRecipient()
    end

    if recraftState.selectionKey or Trim(recraftState.filledText) ~= "" then
        -- Blizzard transiently removes/rebuilds Recraft form/order state when
        -- the selected item changes. Preserve our ownership record here so the
        -- retained recipient text can be recognized and replaced once the new
        -- recraft item becomes authoritative.
        return false
    end

    return BaseUpdateAutoAltRecipient()
end
