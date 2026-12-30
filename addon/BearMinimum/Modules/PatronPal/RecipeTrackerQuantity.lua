-- PatronPal tracked-recipe quantity, exact reagent display, and profession craft lifecycle.
local CPP = BearMinimum and BearMinimum.PatronPal or {}
BearMinimum.PatronPal = CPP

local PROFESSION_SOURCE = "professionRecipe"
local PENDING_CRAFT_MAX_AGE = 8

local function PositiveInteger(value)
    local ok, number = pcall(tonumber, value)
    if not ok or not number or number <= 0 then return nil end
    return math.floor(number)
end

local function SafeMethodCall(object, methodName, ...)
    if object == nil then return nil end
    local valueType = type(object)
    if valueType ~= "table" and valueType ~= "userdata" then return nil end
    local method = object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object, ...)
    if ok then return value end
    return nil
end

local function IsFrameLike(value)
    local valueType = type(value)
    return (valueType == "table" or valueType == "userdata")
        and type(value.GetRegions) == "function"
end

local function StripQuantityPrefix(value)
    if type(value) ~= "string" then return value end
    return value:match("^×%d+%s+(.+)$") or value
end

local function NormalizeTrackerText(value)
    if type(value) ~= "string" then return nil end
    local text = StripQuantityPrefix(value)
        :gsub("|c%x%x%x%x%x%x%x%x", "")
        :gsub("|r", "")
        :gsub("|T.-|t", "")
        :gsub("^%s+", "")
        :gsub("%s+$", "")
        :gsub("%s+", " ")
    if text == "" then return nil end
    return text:lower()
end

local function BuildStoredRecipeNameMap()
    local recipes = type(CPP.GetAllRecipeTrackingMetadata) == "function"
        and CPP.GetAllRecipeTrackingMetadata()
        or nil
    local byName = {}
    if type(recipes) ~= "table" then return byName end

    for key, entry in pairs(recipes) do
        if type(entry) == "table" then
            local recipeID = PositiveInteger(entry.recipeID or key)
            local quantity = PositiveInteger(entry.quantity)
            local nameKey = NormalizeTrackerText(entry.name)
            if recipeID and quantity and nameKey then
                local sources = type(entry.sources) == "table" and entry.sources or nil
                byName[nameKey] = {
                    recipeID = recipeID,
                    quantity = quantity,
                    name = entry.name,
                    sources = sources,
                }
            end
        end
    end
    return byName
end

local function CollectDirectRegions(frame)
    if not IsFrameLike(frame) then return {} end
    local results = { pcall(frame.GetRegions, frame) }
    if results[1] ~= true then return {} end
    table.remove(results, 1)
    return results
end

local function FindRecipeTitle(block, recipesByName)
    for _, region in ipairs(CollectDirectRegions(block)) do
        if SafeMethodCall(region, "GetObjectType") == "FontString" then
            local text = SafeMethodCall(region, "GetText")
            local recipe = recipesByName[NormalizeTrackerText(text)]
            if recipe then return region, recipe end
        end
    end
    return nil, nil
end

local function CollectDirectChildren(frame)
    if not frame then return {} end
    local valueType = type(frame)
    if valueType ~= "table" and valueType ~= "userdata" then return {} end
    if type(frame.GetChildren) ~= "function" then return {} end
    local results = { pcall(frame.GetChildren, frame) }
    if results[1] ~= true then return {} end
    table.remove(results, 1)
    return results
end

local function SetObjectShown(object, shown)
    if not object then return end
    local currentShown = SafeMethodCall(object, "IsShown")
    if shown == true and currentShown ~= true and type(object.Show) == "function" then
        pcall(object.Show, object)
    elseif shown == false and currentShown ~= false and type(object.Hide) == "function" then
        pcall(object.Hide, object)
    end
end

local function GetFontStringColor(fontString)
    if not fontString or type(fontString.GetTextColor) ~= "function" then return nil end
    local ok, red, green, blue, alpha = pcall(fontString.GetTextColor, fontString)
    if not ok then return nil end
    return { red, green, blue, alpha }
end

local function SetFontStringColor(fontString, color)
    if not fontString or type(fontString.SetTextColor) ~= "function" or type(color) ~= "table" then return end
    pcall(fontString.SetTextColor, fontString,
        tonumber(color[1]) or 1,
        tonumber(color[2]) or 1,
        tonumber(color[3]) or 1,
        tonumber(color[4]) or 1)
end

local function GetRowRegions(row)
    local fontStrings, textures = {}, {}
    for _, region in ipairs(CollectDirectRegions(row)) do
        local objectType = SafeMethodCall(region, "GetObjectType")
        if objectType == "FontString" then
            fontStrings[#fontStrings + 1] = region
        elseif objectType == "Texture" then
            textures[#textures + 1] = region
        end
    end

    if #fontStrings < 2 then return nil end

    local bullet, valueText
    for _, fontString in ipairs(fontStrings) do
        local text = SafeMethodCall(fontString, "GetText")
        if type(text) == "string" and text:match("^%s*%-%s*$") then
            bullet = fontString
        elseif not valueText then
            valueText = fontString
        end
    end
    bullet = bullet or fontStrings[1]
    if not valueText or valueText == bullet then
        for _, fontString in ipairs(fontStrings) do
            if fontString ~= bullet then
                valueText = fontString
                break
            end
        end
    end
    if not bullet or not valueText then return nil end

    local checkTexture, checkGlow, barGlow
    for _, texture in ipairs(textures) do
        local atlas = SafeMethodCall(texture, "GetAtlas")
        if atlas == "UI-QuestTracker-Tracker-Check" then
            checkTexture = texture
        elseif atlas == "UI-QuestTracker-Tracker-Check-Glow" then
            checkGlow = texture
        elseif atlas == "UI-QuestTracker-OBJFX-BarGlow" then
            barGlow = texture
        end
    end

    return {
        frame = row,
        bullet = bullet,
        valueText = valueText,
        checkTexture = checkTexture,
        checkGlow = checkGlow,
        barGlow = barGlow,
    }
end

local function CollectReagentRows(block)
    local rows = {}
    for _, child in ipairs(CollectDirectChildren(block)) do
        local row = GetRowRegions(child)
        if row then rows[#rows + 1] = row end
    end
    return rows
end

local bearMinimumRowsByBlock = setmetatable({}, { __mode = "k" })

local function CreateBearMinimumReagentRow(block)
    if not block or type(CreateFrame) ~= "function" then return nil end
    local ok, row = pcall(CreateFrame, "Frame", nil, block)
    if not ok or not row or type(row.CreateFontString) ~= "function" or type(row.CreateTexture) ~= "function" then
        return nil
    end

    row.CPP_ExactReagentRow = true
    if type(row.SetHeight) == "function" then row:SetHeight(16) end
    if type(row.SetWidth) == "function" then row:SetWidth(1) end

    local bullet = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bullet:SetPoint("LEFT", row, "LEFT", 0, 0)
    bullet:SetWidth(14)
    bullet:SetJustifyH("LEFT")
    bullet:SetText("- ")

    local valueText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("LEFT", row, "LEFT", 16, 0)
    valueText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    valueText:SetJustifyH("LEFT")
    if type(valueText.SetWordWrap) == "function" then valueText:SetWordWrap(false) end
    valueText:SetText("")

    local checkTexture = row:CreateTexture(nil, "OVERLAY")
    checkTexture:SetPoint("CENTER", row, "LEFT", 7, 0)
    checkTexture:SetSize(14, 14)
    checkTexture:SetAtlas("UI-QuestTracker-Tracker-Check")
    checkTexture:Hide()

    row:Hide()
    return row
end

local function EnsureReagentRows(block, requiredCount)
    local rows = CollectReagentRows(block)
    requiredCount = math.max(0, tonumber(requiredCount) or 0)
    if #rows >= requiredCount then return rows end

    local ownedRows = bearMinimumRowsByBlock[block]
    if type(ownedRows) ~= "table" then
        ownedRows = {}
        bearMinimumRowsByBlock[block] = ownedRows
    end

    while #rows < requiredCount do
        local row = CreateBearMinimumReagentRow(block)
        if not row then break end
        ownedRows[#ownedRows + 1] = row
        rows = CollectReagentRows(block)
    end
    return rows
end

local function CaptureAnchorPoints(frame)
    local points = {}
    if not frame or type(frame.GetNumPoints) ~= "function" or type(frame.GetPoint) ~= "function" then
        return points
    end

    local okCount, count = pcall(frame.GetNumPoints, frame)
    count = okCount and tonumber(count) or 0
    for index = 1, count do
        local ok, point, relativeTo, relativePoint, x, y = pcall(frame.GetPoint, frame, index)
        if ok and point then
            points[#points + 1] = {
                point = point,
                relativeTo = relativeTo,
                relativePoint = relativePoint,
                x = tonumber(x) or 0,
                y = tonumber(y) or 0,
            }
        end
    end
    return points
end

local function RestoreAnchorPoints(frame, points)
    if not frame or type(frame.ClearAllPoints) ~= "function" or type(frame.SetPoint) ~= "function"
        or type(points) ~= "table" or #points == 0
    then
        return
    end

    pcall(frame.ClearAllPoints, frame)
    for _, anchor in ipairs(points) do
        pcall(frame.SetPoint, frame,
            anchor.point,
            anchor.relativeTo,
            anchor.relativePoint,
            tonumber(anchor.x) or 0,
            tonumber(anchor.y) or 0)
    end
end

local function TrackingEntryName(entry)
    if type(entry) ~= "table" then return nil end
    local name = entry.minQualityItemName or entry.name or entry.itemName or entry.item
    if type(name) == "string" and name ~= "" then return name end
    return nil
end

local function TrackingEntryKey(entry)
    if type(entry) ~= "table" then return nil end
    local itemID = PositiveInteger(entry.minQualityItemID or entry.itemID)
    if itemID then return "item:" .. tostring(itemID) end
    local name = TrackingEntryName(entry)
    if name then return "name:" .. name:lower() end
    return nil
end

local function MergeTrackingQualityInfo(target, source)
    if type(target) ~= "table" or type(source) ~= "table" then return end
    target.itemID = target.itemID or source.itemID
    target.minQualityItemID = target.minQualityItemID or source.minQualityItemID
    target.minQualityItemName = target.minQualityItemName or source.minQualityItemName
    target.maxQualityItemID = target.maxQualityItemID or source.maxQualityItemID
    target.maxQualityItemName = target.maxQualityItemName or source.maxQualityItemName
    if type(source.qualityVariants) == "table" then
        target.qualityVariants = type(target.qualityVariants) == "table" and target.qualityVariants or {}
        for itemID, name in pairs(source.qualityVariants) do
            target.qualityVariants[itemID] = name
        end
    end
end

local function BuildExactTrackedReagentEntries(recipe)
    if type(recipe) ~= "table" or type(recipe.sources) ~= "table" then
        return nil
    end

    local totals = {}
    local sawTrackedSource = false
    for _, source in pairs(recipe.sources) do
        if type(source) == "table" and PositiveInteger(source.quantity) then
            -- Only replace Blizzard's generic rows when every active source has
            -- an exact raw-reagent snapshot. This prevents partial tracker data.
            local exactEntries = type(source.trackingEntries) == "table"
                and source.trackingEntries
                or source.buyEntries
            if type(exactEntries) ~= "table" then return nil end
            sawTrackedSource = true
            for _, entry in ipairs(exactEntries) do
                if type(entry) == "table" then
                    local rawNeed = tonumber(entry.rawNeed or entry.quantity or entry.count or 0) or 0
                    if rawNeed > 0 then
                        local key = TrackingEntryKey(entry)
                        if key then
                            local total = totals[key]
                            if not total then
                                total = {
                                    name = TrackingEntryName(entry) or "Unknown reagent",
                                    rawNeed = 0,
                                    patronProvided = 0,
                                }
                                totals[key] = total
                            end
                            total.rawNeed = total.rawNeed + rawNeed
                            total.patronProvided = total.patronProvided
                                + math.min(rawNeed, math.max(tonumber(entry.patronProvided or 0) or 0, 0))
                            MergeTrackingQualityInfo(total, entry)
                        end
                    end
                end
            end
        end
    end
    if not sawTrackedSource then return nil end

    local entries = {}
    for _, entry in pairs(totals) do
        entry.rawNeed = math.max(0, math.floor((tonumber(entry.rawNeed) or 0) + 0.5))
        if entry.rawNeed > 0 then entries[#entries + 1] = entry end
    end
    table.sort(entries, function(a, b)
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    return entries
end

local function GetOwnedReagentCount(entry)
    if type(CPP.GetInventoryCountsForReagent) ~= "function" then return 0 end
    local ok, counts = pcall(CPP.GetInventoryCountsForReagent, entry, TrackingEntryName(entry))
    if not ok or type(counts) ~= "table" then return 0 end
    local split = (tonumber(counts.bags) or 0)
        + (tonumber(counts.bank) or 0)
        + (tonumber(counts.reagentBank) or 0)
        + (tonumber(counts.warbandBank) or 0)
    return math.max(0, math.floor(math.max(split, tonumber(counts.total) or 0)))
end

local patronBlockStates = setmetatable({}, { __mode = "k" })

local function CaptureTextureState(texture)
    if not texture then return nil end
    return {
        object = texture,
        shown = SafeMethodCall(texture, "IsShown") == true,
        alpha = tonumber(SafeMethodCall(texture, "GetAlpha")),
    }
end

local function RestoreTextureState(textureState)
    if type(textureState) ~= "table" or not textureState.object then return end
    SetObjectShown(textureState.object, textureState.shown)
    if textureState.alpha and type(textureState.object.SetAlpha) == "function" then
        pcall(textureState.object.SetAlpha, textureState.object, textureState.alpha)
    end
end

local function CapturePatronRowState(previous, row)
    local currentValueText = SafeMethodCall(row.valueText, "GetText")
    local currentShown = SafeMethodCall(row.frame, "IsShown") == true
    local sameObjects = type(previous) == "table"
        and previous.frame == row.frame
        and previous.bullet == row.bullet
        and previous.valueText == row.valueText
        and previous.checkTexture == row.checkTexture
        and previous.checkGlow == row.checkGlow
        and previous.barGlow == row.barGlow

    -- Keep the original Blizzard state while BearMinimum updates counts or
    -- completion state. Re-capturing an already modified row would make the
    -- temporary compact anchors/text become the next restore baseline.
    if sameObjects then return previous end

    return {
        frame = row.frame,
        bullet = row.bullet,
        valueText = row.valueText,
        checkTexture = row.checkTexture,
        checkGlow = row.checkGlow,
        barGlow = row.barGlow,
        baseRowShown = currentShown,
        baseBulletShown = SafeMethodCall(row.bullet, "IsShown") == true,
        baseValueShown = SafeMethodCall(row.valueText, "IsShown") == true,
        baseBulletText = SafeMethodCall(row.bullet, "GetText") or "- ",
        baseValueText = type(currentValueText) == "string" and currentValueText or "",
        baseValueColor = GetFontStringColor(row.valueText),
        baseCheck = CaptureTextureState(row.checkTexture),
        baseCheckGlow = CaptureTextureState(row.checkGlow),
        baseBarGlow = CaptureTextureState(row.barGlow),
        basePoints = CaptureAnchorPoints(row.frame),
    }
end

local function RestorePatronRow(rowState)
    if type(rowState) ~= "table" then return end

    if rowState.bullet and type(rowState.bullet.SetText) == "function" then
        pcall(rowState.bullet.SetText, rowState.bullet, rowState.baseBulletText or "- ")
    end
    if rowState.valueText and type(rowState.valueText.SetText) == "function" then
        pcall(rowState.valueText.SetText, rowState.valueText, rowState.baseValueText or "")
    end
    SetObjectShown(rowState.bullet, rowState.baseBulletShown)
    SetObjectShown(rowState.valueText, rowState.baseValueShown)
    SetFontStringColor(rowState.valueText, rowState.baseValueColor)
    RestoreTextureState(rowState.baseCheck)
    RestoreTextureState(rowState.baseCheckGlow)
    RestoreTextureState(rowState.baseBarGlow)
    RestoreAnchorPoints(rowState.frame, rowState.basePoints)
    SetObjectShown(rowState.frame, rowState.baseRowShown)

    rowState.appliedValueText = nil
    rowState.appliedHidden = nil
end

local function RestorePatronRows(block)
    local state = patronBlockStates[block]
    if type(state) ~= "table" then return false end

    for _, rowState in ipairs(state.rows or {}) do RestorePatronRow(rowState) end

    local changed = false
    local currentHeight = tonumber(SafeMethodCall(block, "GetHeight"))
    if state.baseBlockHeight and state.appliedHeight and currentHeight
        and math.abs(currentHeight - state.appliedHeight) < 0.25
        and math.abs(currentHeight - state.baseBlockHeight) >= 0.25
        and type(block.SetHeight) == "function"
    then
        pcall(block.SetHeight, block, state.baseBlockHeight)
        changed = true
    end

    patronBlockStates[block] = nil
    return changed
end

local function SetTextureCompletionState(texture, shown)
    if not texture then return end
    SetObjectShown(texture, shown)
    if type(texture.SetAlpha) == "function" then
        pcall(texture.SetAlpha, texture, shown and 1 or 0)
    end
end

local function AnchorCompactPatronRows(block, title, rows, visibleCount)
    local previousFrame = nil
    for index = 1, math.max(0, tonumber(visibleCount) or 0) do
        local row = rows[index]
        local frame = row and row.frame or nil
        if frame and type(frame.ClearAllPoints) == "function" and type(frame.SetPoint) == "function" then
            pcall(frame.ClearAllPoints, frame)
            if previousFrame then
                pcall(frame.SetPoint, frame, "TOPLEFT", previousFrame, "BOTTOMLEFT", 0, -4)
            else
                pcall(frame.SetPoint, frame, "TOPLEFT", title, "BOTTOMLEFT", 0, -4)
            end
            pcall(frame.SetPoint, frame, "RIGHT", block, "RIGHT", 0, 0)
            previousFrame = frame
        end
    end
end

local function CalculateCompactBlockHeight(block, title, rows, visibleCount)
    visibleCount = math.max(0, tonumber(visibleCount) or 0)
    local blockTop = tonumber(SafeMethodCall(block, "GetTop"))
    local lastRow = visibleCount > 0 and rows[visibleCount] and rows[visibleCount].frame or nil
    local lastBottom = lastRow and tonumber(SafeMethodCall(lastRow, "GetBottom")) or nil
    if blockTop and lastBottom and blockTop > lastBottom then
        return math.max(1, math.ceil((blockTop - lastBottom) - 0.001))
    end

    local titleHeight = tonumber(SafeMethodCall(title, "GetHeight")) or 12
    return math.max(1, math.ceil(titleHeight + (visibleCount * 16)))
end

local function AnchorPointsMatch(frame, expected)
    if not frame or type(expected) ~= "table" then return false end
    local current = CaptureAnchorPoints(frame)
    if #current ~= #expected then return false end
    for index, anchor in ipairs(expected) do
        local candidate = current[index]
        if not candidate
            or candidate.point ~= anchor.point
            or candidate.relativeTo ~= anchor.relativeTo
            or candidate.relativePoint ~= anchor.relativePoint
            or math.abs((tonumber(candidate.x) or 0) - (tonumber(anchor.x) or 0)) >= 0.01
            or math.abs((tonumber(candidate.y) or 0) - (tonumber(anchor.y) or 0)) >= 0.01
        then
            return false
        end
    end
    return true
end

local function PatronRowStructureMatches(state, title, rows, visibleCount)
    if type(state) ~= "table"
        or state.title ~= title
        or state.visibleCount ~= visibleCount
        or type(state.rows) ~= "table"
        or #state.rows ~= #rows
    then
        return false
    end

    for index, row in ipairs(rows) do
        local previous = state.rows[index]
        if type(previous) ~= "table"
            or previous.frame ~= row.frame
            or not AnchorPointsMatch(row.frame, previous.appliedPoints)
        then
            return false
        end
    end
    return true
end

local function ApplyExactPatronRows(block, title, recipe)
    local entries = BuildExactTrackedReagentEntries(recipe)
    if type(entries) ~= "table" then
        return false, RestorePatronRows(block)
    end

    local rows = EnsureReagentRows(block, #entries)
    if #rows < #entries then
        return false, RestorePatronRows(block)
    end

    local oldState = patronBlockStates[block]
    if type(oldState) == "table" and oldState.recipeID ~= recipe.recipeID then
        RestorePatronRows(block)
        oldState = nil
    end

    local currentHeight = tonumber(SafeMethodCall(block, "GetHeight"))
    local reuseBaseHeight = type(oldState) == "table"
        and oldState.appliedHeight
        and currentHeight
        and math.abs(currentHeight - oldState.appliedHeight) < 0.25

    local visibleCount = #entries
    local structureUnchanged = PatronRowStructureMatches(oldState, title, rows, visibleCount)
    local state = {
        recipeID = recipe.recipeID,
        title = title,
        visibleCount = visibleCount,
        rows = {},
        baseBlockHeight = reuseBaseHeight and oldState.baseBlockHeight or currentHeight,
    }

    local previousByFrame = {}
    if type(oldState) == "table" and type(oldState.rows) == "table" then
        for _, previous in ipairs(oldState.rows) do
            if type(previous) == "table" and previous.frame then
                previousByFrame[previous.frame] = previous
            end
        end
    end

    for index, row in ipairs(rows) do
        local previous = previousByFrame[row.frame]
        local rowState = CapturePatronRowState(previous, row)
        state.rows[index] = rowState

        local entry = entries[index]
        if entry then
            local playerOwned = GetOwnedReagentCount(entry)
            local patronProvided = math.max(0, math.floor(tonumber(entry.patronProvided or 0) or 0))
            local available = playerOwned + patronProvided
            local complete = available >= entry.rawNeed
            local text = tostring(available) .. "/" .. tostring(entry.rawNeed) .. " " .. tostring(entry.name or "Unknown reagent")

            SetObjectShown(row.frame, true)
            if complete then
                SetObjectShown(row.bullet, false)
            else
                if type(row.bullet.SetText) == "function" then pcall(row.bullet.SetText, row.bullet, "- ") end
                SetObjectShown(row.bullet, true)
            end

            if type(row.valueText.SetText) == "function" then pcall(row.valueText.SetText, row.valueText, text) end
            SetObjectShown(row.valueText, true)
            if complete then
                SetFontStringColor(row.valueText, { 0.60, 0.60, 0.60, 1 })
            else
                SetFontStringColor(row.valueText, { 0.80, 0.80, 0.80, 1 })
            end

            SetTextureCompletionState(row.checkTexture, complete)
            SetTextureCompletionState(row.checkGlow, false)
            SetTextureCompletionState(row.barGlow, false)

            rowState.appliedValueText = text
            rowState.appliedHidden = false
        else
            SetObjectShown(row.frame, false)
            SetTextureCompletionState(row.checkTexture, false)
            SetTextureCompletionState(row.checkGlow, false)
            SetTextureCompletionState(row.barGlow, false)
            rowState.appliedValueText = SafeMethodCall(row.valueText, "GetText")
            rowState.appliedHidden = true
        end
    end

    -- Blizzard can recycle these child rows in a different internal order after
    -- an untrack/re-track cycle. Only rewrite anchors when the actual row set or
    -- Blizzard-owned anchors changed; repeated writes can feed back into tracker
    -- layout when many recipes are active.
    local desiredHeight
    if structureUnchanged then
        desiredHeight = oldState.appliedHeight
    else
        AnchorCompactPatronRows(block, title, rows, visibleCount)
        desiredHeight = CalculateCompactBlockHeight(block, title, rows, visibleCount)
    end
    for index, rowState in ipairs(state.rows) do
        local row = rows[index]
        rowState.appliedPoints = row and CaptureAnchorPoints(row.frame) or nil
    end

    local layoutChanged = false
    currentHeight = tonumber(SafeMethodCall(block, "GetHeight"))
    if desiredHeight and currentHeight and math.abs(currentHeight - desiredHeight) >= 0.25
        and type(block.SetHeight) == "function"
    then
        pcall(block.SetHeight, block, desiredHeight)
        layoutChanged = true
    end
    state.appliedHeight = desiredHeight
    patronBlockStates[block] = state
    return true, layoutChanged
end

local indicatorStates = setmetatable({}, { __mode = "k" })

local function RestoreRecipeTitle(state)
    if type(state) ~= "table" then return end
    local title = state.title
    local currentText = title and SafeMethodCall(title, "GetText") or nil
    if title and type(state.baseText) == "string" and currentText == state.appliedText
        and type(title.SetText) == "function"
    then
        pcall(title.SetText, title, state.baseText)
    end
    state.appliedText = nil
end

local function HideQuantityIndicator(state)
    if type(state) ~= "table" then return end
    RestoreRecipeTitle(state)
    state.title = nil
    state.baseText = nil
    state.recipeID = nil
end

local function ShowQuantityIndicator(block, title, recipe)
    if not IsFrameLike(block) or not title or type(recipe) ~= "table" then return end
    local quantity = PositiveInteger(recipe.quantity)
    if not quantity then return end

    local state = indicatorStates[block]
    if type(state) ~= "table" then
        state = {}
        indicatorStates[block] = state
    elseif state.title and state.title ~= title then
        RestoreRecipeTitle(state)
    end
    state.title = title

    local currentText = SafeMethodCall(title, "GetText")
    local baseText
    if currentText == state.appliedText and type(state.baseText) == "string" then
        baseText = state.baseText
    else
        baseText = StripQuantityPrefix(currentText)
    end
    if type(baseText) ~= "string" or baseText == "" then
        HideQuantityIndicator(state)
        return
    end

    state.baseText = baseText
    state.recipeID = PositiveInteger(recipe.recipeID)

    -- Blizzard already implies one craft. Only show BearMinimum quantity text
    -- when more than one craft/order remains.
    if quantity <= 1 then
        state.appliedText = nil
        if currentText ~= baseText and type(title.SetText) == "function" then
            pcall(title.SetText, title, baseText)
        end
        return
    end

    state.appliedText = "×" .. tostring(quantity) .. " " .. baseText
    if currentText ~= state.appliedText and type(title.SetText) == "function" then
        pcall(title.SetText, title, state.appliedText)
    end
end

local function AddTrackerBlock(block, blocks, seen)
    if not IsFrameLike(block) or seen[block] then return end
    seen[block] = true
    blocks[#blocks + 1] = block
end

local function AddEnumeratedTrackerBlocks(tracker, blocks, seen)
    local enumerate = tracker and tracker.EnumerateActiveBlocks or nil
    if type(enumerate) ~= "function" then return end

    -- Retail's tracker enumeration is callback-based. This is the authoritative
    -- path for middle blocks when three or more recipes are active.
    pcall(enumerate, tracker, function(block)
        AddTrackerBlock(block, blocks, seen)
    end)
end

local function AddUsedTrackerBlocks(tracker, blocks, seen)
    if type(tracker.usedBlocks) ~= "table" then return end

    for key, value in pairs(tracker.usedBlocks) do
        if IsFrameLike(value) then AddTrackerBlock(value, blocks, seen) end
        if IsFrameLike(key) then AddTrackerBlock(key, blocks, seen) end
        if type(value) == "table" then
            for nestedKey, block in pairs(value) do
                AddTrackerBlock(block, blocks, seen)
                AddTrackerBlock(nestedKey, blocks, seen)
            end
        end
    end
end

local function CollectTrackerBlocks(tracker)
    local blocks, seen = {}, {}
    if type(tracker) ~= "table" and type(tracker) ~= "userdata" then return blocks end

    AddEnumeratedTrackerBlocks(tracker, blocks, seen)
    AddUsedTrackerBlocks(tracker, blocks, seen)
    AddTrackerBlock(tracker.firstBlock, blocks, seen)
    AddTrackerBlock(tracker.lastBlock, blocks, seen)
    return blocks
end

local trackerHookTarget
local trackerRefreshPending = false
local trackerRefreshRunning = false
local trackerFollowupGeneration = 0

local function RefreshRecipeTrackerQuantityIndicators()
    if trackerRefreshRunning then return end
    trackerRefreshPending = false
    trackerRefreshRunning = true
    local tracker = _G and _G.ProfessionsRecipeTracker or nil
    local recipesByName = BuildStoredRecipeNameMap()
    local activeStates = {}
    local activePatronBlocks = {}
    local layoutChanged = false

    for _, block in ipairs(CollectTrackerBlocks(tracker)) do
        local title, recipe = FindRecipeTitle(block, recipesByName)
        local state = indicatorStates[block]
        if title and recipe then
            ShowQuantityIndicator(block, title, recipe)
            activeStates[block] = true
            -- Every BearMinimum tracking source stores an exact raw-reagent
            -- snapshot. Reuse the compact Blizzard rows for both Patron orders
            -- and normal profession recipes so the displayed totals match the
            -- stored BearMinimum quantity instead of Blizzard's one-craft view.
            local applied, changed = ApplyExactPatronRows(block, title, recipe)
            if applied then
                activePatronBlocks[block] = true
            elseif RestorePatronRows(block) then
                layoutChanged = true
            end
            if changed then layoutChanged = true end
        else
            if state then HideQuantityIndicator(state) end
            if RestorePatronRows(block) then layoutChanged = true end
        end
    end

    for block, state in pairs(indicatorStates) do
        if not activeStates[block] then HideQuantityIndicator(state) end
    end

    local stalePatronBlocks = {}
    for block in pairs(patronBlockStates) do
        if not activePatronBlocks[block] then stalePatronBlocks[#stalePatronBlocks + 1] = block end
    end
    for _, block in ipairs(stalePatronBlocks) do
        if RestorePatronRows(block) then layoutChanged = true end
    end

    if layoutChanged and tracker and type(tracker.UpdateHeight) == "function" then
        pcall(tracker.UpdateHeight, tracker)
    end
    trackerRefreshRunning = false
end

local function ScheduleTrackerRefresh(delay)
    delay = tonumber(delay) or 0.01
    if delay <= 0.02 then
        if trackerRefreshPending then return end
        trackerRefreshPending = true
    end

    local function Run()
        if delay <= 0.02 then trackerRefreshPending = false end
        RefreshRecipeTrackerQuantityIndicators()
    end

    C_Timer.After(delay, Run)
end

function CPP.ScheduleRecipeTrackerQuantityRefresh()
    trackerFollowupGeneration = trackerFollowupGeneration + 1
    local generation = trackerFollowupGeneration
    ScheduleTrackerRefresh(0.01)
    C_Timer.After(0.35, function()
        if generation == trackerFollowupGeneration then
            ScheduleTrackerRefresh(0.01)
        end
    end)
end


local function InstallTrackerHooks()
    local tracker = _G and _G.ProfessionsRecipeTracker or nil
    if not tracker or trackerHookTarget == tracker or type(hooksecurefunc) ~= "function" then
        return trackerHookTarget == tracker and tracker ~= nil
    end

    for _, methodName in ipairs({ "Update", "AddRecipe", "AddRecipes" }) do
        if type(tracker[methodName]) == "function" then
            pcall(hooksecurefunc, tracker, methodName, function()
                if not trackerRefreshRunning then ScheduleTrackerRefresh(0.01) end
            end)
        end
    end

    if type(tracker.OnFreeBlock) == "function" then
        pcall(hooksecurefunc, tracker, "OnFreeBlock", function(...)
            if trackerRefreshRunning then return end
            -- Restore BearMinimum text, anchors, visibility, and block height before
            -- Blizzard caches the frame for a later recipe.
            for index = 1, select("#", ...) do
                local block = select(index, ...)
                if block ~= tracker and IsFrameLike(block) then
                    local indicatorState = indicatorStates[block]
                    if indicatorState then HideQuantityIndicator(indicatorState) end
                    RestorePatronRows(block)
                end
            end
            ScheduleTrackerRefresh(0.01)
        end)
    end

    trackerHookTarget = tracker
    CPP.ScheduleRecipeTrackerQuantityRefresh()
    return true
end

local trackingAPIFollowupHookInstalled = false
local function InstallTrackingAPIFollowupHook()
    if trackingAPIFollowupHookInstalled then return true end
    if not C_TradeSkillUI or type(C_TradeSkillUI.SetRecipeTracked) ~= "function" or type(hooksecurefunc) ~= "function" then
        return false
    end
    pcall(hooksecurefunc, C_TradeSkillUI, "SetRecipeTracked", function()
        CPP.ScheduleRecipeTrackerQuantityRefresh()
    end)
    trackingAPIFollowupHookInstalled = true
    return true
end

-- One completed profession craft reduces BearMinimum's stored requested craft
-- count by one operation. Blizzard multicraft output quantity is intentionally
-- ignored because the player performed one requested craft operation.
local pendingProfessionCrafts = {}
local craftQueueRefreshGeneration = 0

local function NowSeconds()
    if type(GetTime) == "function" then
        local ok, value = pcall(GetTime)
        if ok and type(value) == "number" then return value end
    end
    return 0
end

local function GetProfessionTrackingSource(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID or type(CPP.GetRecipeTrackingMetadata) ~= "function" then return nil, nil end
    local entry = CPP.GetRecipeTrackingMetadata(recipeID)
    local source = type(entry) == "table"
        and type(entry.sources) == "table"
        and entry.sources[PROFESSION_SOURCE]
        or nil
    if type(source) ~= "table" or not PositiveInteger(source.quantity) then return nil, nil end
    return entry, source
end

local function CopyScaledFallbackEntries(source, current, remaining)
    local copied = {}
    for _, entry in ipairs(type(source) == "table" and type(source.buyEntries) == "table" and source.buyEntries or {}) do
        if type(entry) == "table" then
            local raw = tonumber(entry.rawNeed or entry.quantity or entry.count or 0) or 0
            local perCraft = current > 0 and (raw / current) or 0
            local nextRaw = math.max(0, math.floor((perCraft * remaining) + 0.5))
            if nextRaw > 0 then
                copied[#copied + 1] = {
                    itemID = entry.itemID,
                    name = entry.name or entry.itemName or entry.item,
                    tier = entry.tier,
                    rawNeed = nextRaw,
                    quantity = nextRaw,
                    count = nextRaw,
                    orders = tonumber(entry.orders or 0) or 0,
                    minQualityItemID = entry.minQualityItemID,
                    minQualityItemName = entry.minQualityItemName,
                    maxQualityItemID = entry.maxQualityItemID,
                    maxQualityItemName = entry.maxQualityItemName,
                    qualityVariants = entry.qualityVariants,
                }
            end
        end
    end
    return copied
end

local function BuildRemainingProfessionEntries(recipeID, entry, source, current, remaining)
    if type(CPP.BuildProfessionRecipeTrackingEntries) == "function" then
        local ok, entries = pcall(
            CPP.BuildProfessionRecipeTrackingEntries,
            recipeID,
            remaining,
            source.minimumQuality,
            entry.name
        )
        if ok and type(entries) == "table" then return entries end
    end
    return CopyScaledFallbackEntries(source, current, remaining)
end

local function RequestBlizzardRecipeUntrack(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.SetRecipeTracked) ~= "function" then return false end
    local ok = pcall(C_TradeSkillUI.SetRecipeTracked, recipeID, false, false)
    return ok == true
end

local function RefreshTrackedBuyQueueAfterCraft()
    if type(CPP.StageTrackedRecipesToCraftCacheBuy) == "function" then
        CPP.StageTrackedRecipesToCraftCacheBuy("Tracked Recipes", true)
    end
    if type(CCACHE_RequestOpenPanelRefresh) == "function" then
        CCACHE_RequestOpenPanelRefresh(false, 0.05)
    elseif type(CCACHE_RefreshOpenPanel) == "function" then
        CCACHE_RefreshOpenPanel()
    end
    CPP.ScheduleRecipeTrackerQuantityRefresh()
end

local function ScheduleTrackedBuyQueueRefreshAfterCraft()
    craftQueueRefreshGeneration = craftQueueRefreshGeneration + 1
    local generation = craftQueueRefreshGeneration
    local function RunIfCurrent()
        if generation == craftQueueRefreshGeneration then
            RefreshTrackedBuyQueueAfterCraft()
        end
    end
    C_Timer.After(0.10, RunIfCurrent)
    C_Timer.After(0.90, RunIfCurrent)
end

function CPP.DecrementTrackedProfessionRecipeAfterCraft(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return false, nil, false end

    local entry, source = GetProfessionTrackingSource(recipeID)
    local current = type(source) == "table" and PositiveInteger(source.quantity) or nil
    if not current then return false, nil, false end

    local remaining = current - 1
    local removedRecipe = false
    if remaining > 0 then
        local entries = BuildRemainingProfessionEntries(recipeID, entry, source, current, remaining)
        if type(CPP.UpdateRecipeTrackingSourceEntries) ~= "function"
            or not CPP.UpdateRecipeTrackingSourceEntries(recipeID, PROFESSION_SOURCE, entries, remaining)
        then
            return false, current, false
        end
    else
        local removedSource
        if type(CPP.RemoveRecipeTrackingSource) == "function" then
            removedSource, removedRecipe = CPP.RemoveRecipeTrackingSource(recipeID, PROFESSION_SOURCE)
        end
        if not removedSource then return false, current, false end
        if removedRecipe then RequestBlizzardRecipeUntrack(recipeID) end
    end

    ScheduleTrackedBuyQueueRefreshAfterCraft()
    CPP.ScheduleRecipeTrackerQuantityRefresh()
    return true, math.max(remaining, 0), removedRecipe
end

local function PrunePendingProfessionCrafts(now)
    now = tonumber(now) or NowSeconds()
    while #pendingProfessionCrafts > 0 do
        local pending = pendingProfessionCrafts[1]
        local age = now - (tonumber(pending and pending.at) or now)
        if age <= PENDING_CRAFT_MAX_AGE then break end
        table.remove(pendingProfessionCrafts, 1)
    end
end

local function RecordSuccessfulProfessionCraft(recipeID)
    recipeID = PositiveInteger(recipeID)
    if not recipeID then return end
    local _, source = GetProfessionTrackingSource(recipeID)
    if not source then return end
    local now = NowSeconds()
    PrunePendingProfessionCrafts(now)
    pendingProfessionCrafts[#pendingProfessionCrafts + 1] = { recipeID = recipeID, at = now }
end

local function ConsumeCompletedProfessionCraft()
    local now = NowSeconds()
    PrunePendingProfessionCrafts(now)
    local pending = table.remove(pendingProfessionCrafts, 1)
    if type(pending) ~= "table" then return end
    CPP.DecrementTrackedProfessionRecipeAfterCraft(pending.recipeID)
end

local driver = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "ADDON_LOADED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_LIST_UPDATE",
    "BAG_UPDATE_DELAYED",
    "UNIT_SPELLCAST_SUCCEEDED",
    "TRADE_SKILL_ITEM_CRAFTED_RESULT",
}) do
    pcall(driver.RegisterEvent, driver, eventName)
end

driver:SetScript("OnEvent", function(_, eventName, ...)
    if eventName == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == "player" then RecordSuccessfulProfessionCraft(spellID) end
        return
    end
    if eventName == "TRADE_SKILL_ITEM_CRAFTED_RESULT" then
        ConsumeCompletedProfessionCraft()
        return
    end

    InstallTrackerHooks()
    InstallTrackingAPIFollowupHook()
    CPP.ScheduleRecipeTrackerQuantityRefresh()
end)

InstallTrackerHooks()
InstallTrackingAPIFollowupHook()
CPP.ScheduleRecipeTrackerQuantityRefresh()
