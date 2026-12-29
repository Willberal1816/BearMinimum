-- own a per-spec Mythic+ records companion; never modify Blizzard's
-- ChallengesFrame, Mythic+ history, score tables, or secure widget ownership.
-- Historical attribution is conservative: native season best carries member
-- specID, whereas generic run history does NOT carry specialization.
BearMinimum = BearMinimum or {}
local Records = {}
BearMinimum.MythicPlusSpecRecords = Records

local panel, listChild, seasonText, footnote
local hooked, selectedSpec, displaySeason, lowFirst = false, nil, nil, false
local specButtons, rowFrames = {}, {}
local WIDTH, HEIGHT, ROW_HEIGHT = 456, 424, 26
-- X positions inside the scroll child's content area, matching header buttons.
local SPEC_COLUMN_X = {152, 220, 288, 356}

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function Ordinary(value)
    return not issecretvalue or not issecretvalue(value)
end

local function Number(value)
    if not Ordinary(value) or type(value) ~= "number" then return nil end
    return value
end

local function IsEnabled()
    return not BM_IsEnabled or BM_IsEnabled() == true
end

local function SeasonID()
    if not C_MythicPlus or not C_MythicPlus.GetCurrentSeason then return nil end
    local id = Number(C_MythicPlus.GetCurrentSeason())
    return id and id > 0 and id or nil
end

local function CharacterData()
    if not BM_DB then return nil end
    local guid = UnitGUID and UnitGUID("player")
    if not guid then return nil end
    local db = BM_DB()
    if not db then return nil end
    db.mythicPlusSpecRecords = db.mythicPlusSpecRecords or {characters = {}}
    local store = db.mythicPlusSpecRecords
    store.characters = store.characters or {}
    store.characters[guid] = store.characters[guid] or {seasons = {}}
    return store.characters[guid]
end

local function SeasonData(season)
    local char = CharacterData()
    if not char or not season then return nil end
    char.seasons[season] = char.seasons[season] or {maps = {}, records = {}}
    return char.seasons[season]
end

local function SpecList()
    local specs = {}
    if not GetNumSpecializations or not GetSpecializationInfo then return specs end
    for index = 1, GetNumSpecializations() do
        local id, name = GetSpecializationInfo(index)
        if Number(id) and type(name) == "string" then
            specs[#specs + 1] = {id = id, name = name}
        end
    end
    return specs
end

local function CurrentSpecID()
    if not GetSpecialization or not GetSpecializationInfo then return nil end
    local index = GetSpecialization()
    if not index then return nil end
    local spec = GetSpecializationInfo(index)
    return Number(spec)
end

local function SaveRecord(season, mapID, specID, timed, score)
    season, mapID, specID = Number(season), Number(mapID), Number(specID)
    timed, score = Number(timed), Number(score)
    if not season or not mapID or not specID then return end
    if (not timed or timed <= 0) and (not score or score <= 0) then return end
    local data = SeasonData(season)
    if not data then return end
    data.records[mapID] = data.records[mapID] or {}
    local specMap = data.records[mapID]
    specMap[specID] = specMap[specID] or {}
    local entry = specMap[specID]
    if timed and timed > (entry.timedKey or 0) then entry.timedKey = timed end
    if score and score > (entry.score or 0) then entry.score = score end
end

local function MemberSpec(members)
    if not Ordinary(members) or type(members) ~= "table" then return nil end
    local player = UnitName and UnitName("player")
    if not player or not Ordinary(player) then return nil end
    local playerShort = player:lower()
    local matchingSpec
    local count = 0
    for _, member in ipairs(members) do
        if type(member) == "table" and Ordinary(member.name) and Ordinary(member.specID)
            and type(member.name) == "string" and Number(member.specID) then
            local name = member.name:match("^[^-]+")
            if name and name:lower() == playerShort then
                count = count + 1
                matchingSpec = member.specID
            end
        end
    end
    -- Name-only API identity cannot distinguish duplicate same-named players.
    if count == 1 then return matchingSpec end
    return nil
end

local function CurrentMaps()
    if not C_ChallengeMode or not C_ChallengeMode.GetMapTable then return {} end
    local ids = C_ChallengeMode.GetMapTable()
    if not Ordinary(ids) or type(ids) ~= "table" then return {} end
    return ids
end

local function SeedNativeSeason()
    if InCombat() then return end
    local season = SeasonID()
    if not season then return end
    local data = SeasonData(season)
    if not data then return end
    for _, id in ipairs(CurrentMaps()) do
        if Number(id) then
            if C_ChallengeMode and C_ChallengeMode.GetMapUIInfo then
                local name = C_ChallengeMode.GetMapUIInfo(id)
                if Ordinary(name) and type(name) == "string" and name ~= "" then
                    data.maps[id] = name
                end
            end
            if C_MythicPlus and C_MythicPlus.GetSeasonBestForMap then
                local inTime = C_MythicPlus.GetSeasonBestForMap(id)
                if Ordinary(inTime) and type(inTime) == "table" then
                    local specID = MemberSpec(inTime.members)
                    if specID then
                        SaveRecord(season, id, specID, inTime.level, inTime.dungeonScore)
                    end
                end
            end
        end
    end
end


local function CaptureCompletionScore(season, mapID, level, timeMS, specID)
    if not C_MythicPlus or not C_MythicPlus.GetRunHistory then return end
    local history = C_MythicPlus.GetRunHistory(true, false, true)
    if not Ordinary(history) or type(history) ~= "table" then return end
    local candidate, matches
    matches = 0
    for _, run in ipairs(history) do
        if type(run) == "table" and Ordinary(run.mapChallengeModeID)
            and Ordinary(run.level) and Ordinary(run.durationSec)
            and Number(run.mapChallengeModeID) == mapID
            and Number(run.level) == level and Ordinary(run.completed)
            and Ordinary(run.thisWeek) and run.completed == true
            and run.thisWeek == true and Number(run.durationSec)
            and math.abs(run.durationSec * 1000 - timeMS) < 2000
            and (not Number(run.season) or run.season == season)
            and Number(run.runScore) then
            candidate = run.runScore
            matches = matches + 1
        end
    end
    -- Do not assign some other run's rating to the completion spec.
    if matches == 1 then SaveRecord(season, mapID, specID, nil, candidate) end
end

local function CaptureCompletion()
    if not C_ChallengeMode or not C_ChallengeMode.GetChallengeCompletionInfo then return end
    local info = C_ChallengeMode.GetChallengeCompletionInfo()
    if not Ordinary(info) or type(info) ~= "table" then return end
    if not Ordinary(info.onTime) or not Ordinary(info.practiceRun)
        or info.onTime ~= true or info.practiceRun == true then return end
    local season, mapID, level = SeasonID(), Number(info.mapChallengeModeID), Number(info.level)
    local specID, timeMS = CurrentSpecID(), Number(info.time)
    if not season or not mapID or not level or level <= 0 or not specID then return end
    SaveRecord(season, mapID, specID, level, nil)
    if not timeMS then return end
    if C_Timer and C_Timer.After then
        C_Timer.After(2, function()
            CaptureCompletionScore(season, mapID, level, timeMS, specID)
            Records:Refresh()
        end)
        C_Timer.After(6, function()
            CaptureCompletionScore(season, mapID, level, timeMS, specID)
            Records:Refresh()
        end)
    end
end

local function HasChallenges()
    return _G.ChallengesFrame and ChallengesFrame:IsShown() == true
        and _G.PVEFrame and PVEFrame:IsShown() == true
end

local function PlacePanel()
    if not panel or not _G.PVEFrame then return end
    panel:ClearAllPoints()
    local right = PVEFrame:GetRight()
    local scale = panel:GetEffectiveScale()
    local availableRight = right and UIParent:GetRight() and (UIParent:GetRight() - right) or 0
    if availableRight * (scale or 1) >= (WIDTH + 16) * (scale or 1) then
        panel:SetPoint("TOPLEFT", PVEFrame, "TOPRIGHT", 10, 0)
    else
        panel:SetPoint("TOPRIGHT", PVEFrame, "TOPLEFT", -10, 0)
    end
end

local function Label(parent, text, x, y, width, size)
    local label = parent:CreateFontString(nil, "ARTWORK", size or "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetText(text)
    return label
end

local function EnsurePanel()
    if panel then return end
    panel = CreateFrame("Frame", "BearMinimumMythicSpecRecordsPanel", UIParent, "BasicFrameTemplateWithInset")
    local h = (PVEFrame and PVEFrame.GetHeight and PVEFrame:GetHeight()) or HEIGHT
    panel:SetSize(WIDTH, (h and h > 300) and h or HEIGHT)
    panel:SetFrameStrata("HIGH")
    panel:SetClampedToScreen(true)
    panel:Hide()
    if panel.SetTitle then
        panel:SetTitle("Mythic+ Spec Records")
    elseif panel.TitleText then
        panel.TitleText:SetText("Mythic+ Spec Records")
    end
    -- Match PVEFrame / BearMinimum Analytics warm dark bronze-charcoal chrome.
    if panel.InsetBg then
        panel.InsetBg:SetColorTexture(0.075, 0.064, 0.052, 0.96)
    elseif panel.Bg then
        panel.Bg:SetColorTexture(0.075, 0.064, 0.052, 0.96)
    end
    seasonText = Label(panel, "", 15, -38, 340, "GameFontHighlightSmall")
    local prev = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    prev:SetSize(25, 20)
    prev:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -44, -35)
    prev:SetText("<")
    prev:SetScript("OnClick", function() Records:MoveSeason(-1) end)
    local nextButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    nextButton:SetSize(25, 20)
    nextButton:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -15, -35)
    nextButton:SetText(">")
    nextButton:SetScript("OnClick", function() Records:MoveSeason(1) end)
    Label(panel, "Dungeon", 17, -68, 145, "GameFontNormal")
    local headerLine = panel:CreateTexture(nil, "BORDER")
    headerLine:SetHeight(1)
    headerLine:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -86)
    headerLine:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -86)
    headerLine:SetColorTexture(0.55, 0.45, 0.25, 0.55)

    -- Clean clickable table column headers (active spec highlighted + sort arrow).
    for i = 1, 4 do
        local button = CreateFrame("Button", nil, panel)
        button:SetSize(68, 20)
        button:SetPoint("TOPLEFT", panel, "TOPLEFT", 14 + SPEC_COLUMN_X[i], -66)
        local fs = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetAllPoints()
        fs:SetJustifyH("CENTER")
        button.headerText = fs
        button:SetScript("OnEnter", function(self)
            if self.headerText then self.headerText:SetTextColor(1, 1, 1) end
        end)
        button:SetScript("OnLeave", function(self)
            if self.headerText then
                if self.specID == selectedSpec then
                    self.headerText:SetTextColor(1, 0.82, 0)
                else
                    self.headerText:SetTextColor(0.75, 0.72, 0.62)
                end
            end
        end)
        button:SetScript("OnClick", function(self)
            if selectedSpec == self.specID then
                lowFirst = not lowFirst
            else
                selectedSpec = self.specID
                lowFirst = false
            end
            Records:Render()
        end)
        specButtons[i] = button
    end
    footnote = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    footnote:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, 12)
    footnote:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -14, 12)
    footnote:SetJustifyH("LEFT")
    footnote:SetText("Click a spec header to sort timed keys; click again to reverse.")

    local scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -92)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 30)
    listChild = CreateFrame("Frame", nil, scroll)
    listChild:SetSize(WIDTH - 38, 1)
    scroll:SetScrollChild(listChild)
    local minimal = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
    minimal:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, -2)
    minimal:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 4, 2)
    if ScrollUtil and type(ScrollUtil.InitScrollFrameWithScrollBar) == "function" then
        ScrollUtil.InitScrollFrameWithScrollBar(scroll, minimal)
    end
    PlacePanel()
end

function Records:Render()
    if not panel then return end
    local specs = SpecList()
    local valid = false
    for _, spec in ipairs(specs) do
        if spec.id == selectedSpec then valid = true end
    end
    if not valid then selectedSpec = CurrentSpecID() or (specs[1] and specs[1].id) end
    for i, button in ipairs(specButtons) do
        local spec = specs[i]
        button:SetShown(spec ~= nil)
        if spec then
            button.specID = spec.id
            local shortName = spec.name == "Restoration" and "Resto" or spec.name
            if spec.id == selectedSpec then
                local arrow = lowFirst and " ^" or " v"
                button.headerText:SetText(shortName .. arrow)
                button.headerText:SetTextColor(1, 0.82, 0)
            else
                button.headerText:SetText(shortName)
                button.headerText:SetTextColor(0.75, 0.72, 0.62)
            end
        end
    end
    if seasonText then
        local label = displaySeason and ("Season " .. displaySeason) or "Season unavailable"
        if displaySeason and displaySeason == SeasonID() and PVEFrameTitleText and PVEFrameTitleText.GetText then
            local pveTitle = PVEFrameTitleText:GetText()
            local paren = pveTitle and pveTitle:match("%((.-)%)")
            if paren and paren ~= "" then label = paren end
        end
        seasonText:SetText(label)
    end

    local data = displaySeason and SeasonData(displaySeason)
    local displayRows = {}
    if data then
        for id, name in pairs(data.maps) do
            local bySpec = {}
            for _, spec in ipairs(specs) do
                local record = data.records[id] and data.records[id][spec.id]
                bySpec[spec.id] = {
                    key = record and Number(record.timedKey),
                    score = record and Number(record.score),
                }
            end
            displayRows[#displayRows + 1] = { name = name, bySpec = bySpec }
        end
    end
    -- Rank primarily by the visible *timed key*, not by a hidden score.
    -- A just-completed timed run is persisted immediately, while its rating
    -- may not yet be in GetRunHistory. Missing ratings must not bury the key.
    -- Use scores only to order dungeons with the same timed key.
    table.sort(displayRows, function(a, b)
        local firstKey = a.bySpec[selectedSpec] and a.bySpec[selectedSpec].key
        local secondKey = b.bySpec[selectedSpec] and b.bySpec[selectedSpec].key
        if not firstKey and secondKey then return lowFirst end
        if firstKey and not secondKey then return not lowFirst end
        if firstKey and secondKey and firstKey ~= secondKey then
            if lowFirst then return firstKey < secondKey else return firstKey > secondKey end
        end

        local firstScore = a.bySpec[selectedSpec] and a.bySpec[selectedSpec].score
        local secondScore = b.bySpec[selectedSpec] and b.bySpec[selectedSpec].score
        if not firstScore and secondScore then return lowFirst end
        if firstScore and not secondScore then return not lowFirst end
        if firstScore and secondScore and firstScore ~= secondScore then
            if lowFirst then return firstScore < secondScore else return firstScore > secondScore end
        end
        return a.name < b.name
    end)

    for i = 1, math.max(#displayRows, #rowFrames) do
        local row = rowFrames[i]
        if not row then
            row = CreateFrame("Frame", nil, listChild)
            row:SetSize(WIDTH - 38, ROW_HEIGHT)
            row:SetPoint("TOPLEFT", listChild, "TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(0.18, 0.19, 0.22, i % 2 == 0 and 0.4 or 0.14)
            row.name = Label(row, "", 3, -5, 146, "GameFontHighlightSmall")
            row.specCells = {}
            for j = 1, 4 do
                local cell = Label(row, "", SPEC_COLUMN_X[j], -5, 68, "GameFontHighlightSmall")
                cell:SetJustifyH("CENTER")
                row.specCells[j] = cell
            end
            rowFrames[i] = row
        end
        local record = displayRows[i]
        row:SetShown(record ~= nil)
        if record then
            row.name:SetText(record.name)
            for j, spec in ipairs(specs) do
                local entry = record.bySpec[spec.id]
                row.specCells[j]:SetText(entry and entry.key and ("+" .. entry.key) or "--")
            end
        end
    end
    listChild:SetHeight(math.max(1, #displayRows * ROW_HEIGHT))
    if footnote then
        local selectedName
        for _, spec in ipairs(specs) do
            if spec.id == selectedSpec then selectedName = spec.name end
        end
        footnote:SetText("Sort: " .. (selectedName or "--") .. (lowFirst and " (lowest first)" or " (highest first)")
            .. "  |  Unknown runs stay blank.")
    end
end

function Records:MoveSeason(direction)
    local char = CharacterData()
    if not char then return end
    local seasons = {}
    for key in pairs(char.seasons) do
        local id = Number(key)
        if id then seasons[#seasons + 1] = id end
    end
    table.sort(seasons)
    for i, id in ipairs(seasons) do
        if id == displaySeason then
            local candidate = seasons[i + direction]
            if candidate then displaySeason = candidate end
            break
        end
    end
    self:Render()
end

function Records:Refresh()
    if not HasChallenges() or not IsEnabled() or InCombat() then
        if panel then panel:Hide() end
        return
    end
    EnsurePanel()
    PlacePanel()
    SeedNativeSeason()
    if not displaySeason then displaySeason = SeasonID() end
    self:Render()
    panel:Show()
end

local function Attach()
    if hooked or not _G.ChallengesFrame then return end
    hooked = true
    ChallengesFrame:HookScript("OnShow", function() Records:Refresh() end)
    ChallengesFrame:HookScript("OnHide", function()
        if panel then panel:Hide() end
    end)
    if _G.PVEFrame then
        PVEFrame:HookScript("OnHide", function()
            if panel then panel:Hide() end
        end)
    end
    Records:Refresh()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("CHALLENGE_MODE_COMPLETED")
events:RegisterEvent("CHALLENGE_MODE_MAPS_UPDATE")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, addon)
    if event == "ADDON_LOADED" and addon == "Blizzard_ChallengesUI" then
        Attach()
    elseif event == "CHALLENGE_MODE_COMPLETED" then
        CaptureCompletion()
    elseif event == "PLAYER_REGEN_DISABLED" then
        if panel then panel:Hide() end
    elseif event ~= "ADDON_LOADED" then
        Attach()
        if HasChallenges() then Records:Refresh() end
    end
end)
Attach()
