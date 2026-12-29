BearMinimum = BearMinimum or {}
BearMinimum.CraftCache = BearMinimum.CraftCache or {}

local UNKNOWN_TEXT = "not tracked yet"

local Trim = BM_Trim

local function RealmName()
    local realm = GetRealmName and GetRealmName() or ""
    realm = Trim(realm)
    return realm ~= "" and realm or "Unknown Realm"
end

local function PlayerName()
    local name = UnitName and UnitName("player") or ""
    name = Trim(name)
    return name ~= "" and name or "Unknown"
end

-- A player GUID identifies a character across ordinary name changes. Do not
-- create a second name-based record when GUID data is temporarily unavailable.
local function CurrentCharacterGUID()
    if type(UnitGUID) ~= "function" then return nil end
    local ok, guid = pcall(UnitGUID, "player")
    if not ok or (issecretvalue and issecretvalue(guid)) then return nil end
    if type(guid) ~= "string" or not guid:match("^Player%-[%d]+%-%x+$") then return nil end
    return guid
end

local function FormatNumber(value)
    if CCACHE_FormatNumber then return CCACHE_FormatNumber(value) end
    value = math.max(0, math.floor(tonumber(value) or 0))
    local text = tostring(value)
    local left, middle, right = text:match("^([^%d]*%d)(%d*)(.-)$")
    if not left then return text end
    middle = middle:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return left .. middle .. right
end

local function FormatMoney(copper)
    if CCACHE_FormatMoney then return CCACHE_FormatMoney(copper or 0) end
    copper = math.max(0, math.floor(tonumber(copper or 0) or 0))
    if copper >= 10000 then return FormatNumber(math.floor((copper + 5000) / 10000)) .. "g" end
    if copper >= 100 then return FormatNumber(math.floor((copper + 50) / 100)) .. "s" end
    return FormatNumber(copper) .. "c"
end

local function MailRealm(realm)
    return Trim(realm):gsub("%s+", "")
end

local function RosterIdentity(name, realm)
    return Trim(name):lower() .. ":" .. MailRealm(realm):lower()
end

-- Read the historical mailbox address book once, without modifying it.
-- Existing gold records (including exclusions) are authoritative. Mailbox-only
-- records have no known gold amount until a real character observation.
local function ImportMailboxRoster(gold)
    if gold.mailboxRosterMigrated == true then return end
    local patron = BearMinimumDB.craft and BearMinimumDB.craft.PatronPal
    local mailbox = type(patron) == "table" and patron.altMailbox
    local alts = type(mailbox) == "table" and mailbox.alts
    local byIdentity = {}
    for key, record in pairs(gold.characters) do
        if type(record) == "table" and type(record.name) == "string" then
            local identity = RosterIdentity(record.name, record.realm)
            local prior = byIdentity[identity]
            if not prior or (record.guid == key and not prior.guid) then
                byIdentity[identity] = record
            end
        end
    end
    if type(alts) == "table" then
        for key, alt in pairs(alts) do
            local name, realm, classFile
            if type(alt) == "table" then
                name, realm, classFile = alt.name, alt.realm, alt.classFile
            elseif type(alt) == "string" then
                name = alt
            end
            if type(name) == "string" and Trim(name) ~= "" then
                name, realm = Trim(name), MailRealm(realm)
                if realm == "" and type(key) == "string" and key:sub(1, #name + 1) == name .. "-" then
                    realm = MailRealm(key:sub(#name + 2))
                end
                local identity = RosterIdentity(name, realm)
                local record = byIdentity[identity]
                if not record then
                    local legacyKey = realm .. ":" .. name
                    if gold.characters[legacyKey] == nil then
                        record = {name=name, realm=realm}
                        gold.characters[legacyKey] = record
                        byIdentity[identity] = record
                    end
                end
                if record and not record.classFile and type(classFile) == "string" then
                    record.classFile = classFile
                end
            end
        end
    end
    gold.mailboxRosterMigrated = true
end

local function GoldDB()
    local db = CCACHE_InitDB and CCACHE_InitDB() or CCACHE_DB()
    db.gold = db.gold or {}
    db.gold.characters = db.gold.characters or {}
    db.gold.banks = db.gold.banks or {}
    ImportMailboxRoster(db.gold)
    return db.gold
end

local function CurrentFaction()
    local faction = UnitFactionGroup and select(1, UnitFactionGroup("player")) or nil
    return Trim(faction)
end

function CCACHE_RecordCurrentCharacterGold()
    local key = CurrentCharacterGUID()
    if not key then return nil, nil end
    local name = PlayerName()
    local realm = RealmName()
    if name == "Unknown" or realm == "Unknown Realm" then return nil, nil end
    local gold = GoldDB()
    local faction = CurrentFaction()
    local money = GetMoney and GetMoney() or 0
    money = math.max(0, math.floor(tonumber(money or 0) or 0))

    -- An exact legacy name/realm match can be replaced by the live observation.
    -- Unmatched legacy records are never guessed to be renamed/deleted.
    local legacyKey = realm .. ":" .. name
    local existing = gold.characters[key]
    local legacy = gold.characters[legacyKey]
    if type(legacy) ~= "table" then
        local normalizedKey = MailRealm(realm) .. ":" .. name
        local normalizedLegacy = gold.characters[normalizedKey]
        if type(normalizedLegacy) == "table" then
            legacyKey, legacy = normalizedKey, normalizedLegacy
        end
    end
    local classFile
    if type(UnitClass) == "function" then
        local ok, _, value = pcall(UnitClass, "player")
        if ok and not (issecretvalue and issecretvalue(value)) and type(value) == "string" then
            classFile = value
        end
    end
    classFile = classFile or (type(existing) == "table" and existing.classFile)
        or (type(legacy) == "table" and legacy.classFile) or nil
    if type(existing) == "table"
        and existing.guid == key
        and existing.excluded ~= true
        and existing.classFile == classFile
        and tostring(existing.name or "") == name
        and tostring(existing.realm or "") == realm
        and tostring(existing.faction or "") == faction
        and (tonumber(existing.money or 0) or 0) == money
    then
        if type(legacy) == "table" then gold.characters[legacyKey] = nil end
        return existing, key
    end

    gold.characters[key] = {
        guid = key,
        name = name,
        realm = realm,
        faction = faction,
        classFile = classFile,
        money = money,
        updatedAt = time and time() or 0,
    }
    if type(legacy) == "table" then gold.characters[legacyKey] = nil end
    return gold.characters[key], key
end

-- Exclusions are reversible, and never erase the saved balance. Seeing that
-- character actually log in is positive proof it exists and restores it.
function CCACHE_SetGoldCharacterTracked(key, tracked)
    if type(key) ~= "string" or type(tracked) ~= "boolean" then return false end
    local current = CurrentCharacterGUID()
    if not current or key == current then return false end
    local record = GoldDB().characters[key]
    if type(record) ~= "table" then return false end
    local wasTracked = record.excluded ~= true
    if wasTracked ~= tracked then
        if tracked then record.excluded = nil else record.excluded = true end
        if type(CPP_RefreshSharedAltRoster) == "function" then CPP_RefreshSharedAltRoster() end
    end
    return true
end

local function TryBankMoneyFunction(fnName, bankType)
    if not (C_Bank and type(C_Bank[fnName]) == "function") then return nil end
    local ok, value = pcall(C_Bank[fnName], bankType)
    value = ok and tonumber(value or 0) or nil
    if value and value >= 0 then return math.floor(value) end
    return nil
end

local function ReadDepositedMoney(bankType)
    if bankType == nil then return nil end
    local value = TryBankMoneyFunction("GetDepositedMoney", bankType)
        or TryBankMoneyFunction("FetchDepositedMoney", bankType)
        or TryBankMoneyFunction("GetBankMoney", bankType)
    return value
end

local function BankTypeByNames(names)
    if not (Enum and Enum.BankType) then return nil end
    for _, name in ipairs(names) do
        local value = Enum.BankType[name]
        if value ~= nil then return value end
    end
    return nil
end

function CCACHE_RecordVisibleBankGold()
    local gold = GoldDB()
    gold.banks = gold.banks or {}

    local personalType = BankTypeByNames({ "Character", "Personal", "Bank" })
    local warbandType = BankTypeByNames({ "Account", "Warband" })

    local personal = ReadDepositedMoney(personalType)
    if personal then
        gold.banks.personal = { money = personal, updatedAt = time and time() or 0 }
    end

    local warband = ReadDepositedMoney(warbandType)
    if warband then
        gold.banks.warband = { money = warband, updatedAt = time and time() or 0 }
    end
end

function CCACHE_RecordGoldSnapshot()
    CCACHE_RecordCurrentCharacterGold()
    CCACHE_RecordVisibleBankGold()
end

local function SortedCharacters(includeExcluded)
    local list = {}
    local gold = GoldDB()
    for key, record in pairs(gold.characters or {}) do
        if type(record) == "table" and (includeExcluded or record.excluded ~= true) then
            if record.key ~= key then record.key = key end
            list[#list + 1] = record
        end
    end
    table.sort(list, function(a, b)
        local ar, br = tostring(a.realm or ""), tostring(b.realm or "")
        if ar ~= br then return ar < br end
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    return list
end

-- Read-only address book projection: no bank query, no separate roster writes.
function CCACHE_GetTrackedCharacters()
    local currentKey = CurrentCharacterGUID()
    if not currentKey then return {}, nil end
    return SortedCharacters(), currentKey
end

function CCACHE_IsTrackedMailRecipient(key)
    local currentKey = CurrentCharacterGUID()
    if not currentKey or type(key) ~= "string" or key == currentKey then return false end
    local record = GoldDB().characters[key]
    return type(record) == "table" and record.excluded ~= true
end

local function BankMoney(key)
    local banks = GoldDB().banks or {}
    local record = banks[key]
    if type(record) == "table" then return tonumber(record.money or 0) or 0, true end
    return 0, false
end

function CCACHE_GetGoldSummary()
    local current, currentKey = CCACHE_RecordCurrentCharacterGold()
    CCACHE_RecordVisibleBankGold()

    local characters = SortedCharacters()
    local bank, hasBank = BankMoney("personal")
    local warband, hasWarband = BankMoney("warband")
    local total = (hasBank and bank or 0) + (hasWarband and warband or 0)
    for _, record in ipairs(characters) do total = total + (tonumber(record.money or 0) or 0) end

    return {
        currentKey = currentKey,
        current = current,
        characters = characters,
        bank = bank,
        hasBank = hasBank,
        warband = warband,
        hasWarband = hasWarband,
        total = total,
    }
end

function CCACHE_GetVisibleGoldText()
    local summary = CCACHE_GetGoldSummary()
    local record = summary.current
    return FormatMoney(record and record.money or (GetMoney and GetMoney() or 0))
end

-- Open only on a direct user command; no polling or native money-frame
-- click interception. The current character cannot be excluded.
local function OpenGoldRoster()
    if InCombatLockdown and InCombatLockdown() then
        print("BearMinimum Gold: manage characters outside combat.")
        return
    end
    if not (MenuUtil and type(MenuUtil.CreateContextMenu) == "function" and UIParent) then
        print("BearMinimum Gold: character menu unavailable.")
        return
    end
    local _, currentKey = CCACHE_RecordCurrentCharacterGold()
    if not currentKey then
        print("BearMinimum Gold: current character identity unavailable.")
        return
    end
    local roster = SortedCharacters(true)
    MenuUtil.CreateContextMenu(UIParent, function(_, root)
        root:CreateTitle("BearMinimum Gold - Tracked Characters")
        root:CreateTitle("Uncheck deleted or old-name entries")
        if root.SetScrollMode then root:SetScrollMode(420) end
        for _, record in ipairs(roster) do
            local label = tostring(record.name or "Unknown") .. " - " .. tostring(record.realm or "")
            if record.key == currentKey then
                root:CreateTitle(label .. " (current)")
            else
                root:CreateCheckbox(label, function(key)
                    local item = GoldDB().characters[key]
                    return type(item) == "table" and item.excluded ~= true
                end, function(key)
                    local item = GoldDB().characters[key]
                    if type(item) == "table" then
                        CCACHE_SetGoldCharacterTracked(key, item.excluded == true)
                    end
                end, record.key)
            end
        end
    end)
end

if SlashCmdList then
    -- [removed slash] SLASH_BEARMINIMUMGOLD1 = "/csgold"
    -- [removed slash] SlashCmdList.BEARMINIMUMGOLD = OpenGoldRoster
end

local function AddGoldTooltipLine(label, value, known, r, g, b)
    if not GameTooltip then return end
    if known == false then
        GameTooltip:AddDoubleLine(label, UNKNOWN_TEXT, r or 1, g or 0.82, b or 0, 0.7, 0.7, 0.7)
    else
        GameTooltip:AddDoubleLine(label, FormatMoney(value or 0), r or 1, g or 0.82, b or 0, 1, 1, 1)
    end
end

local function AddTrackedCurrencies()
    if not (GameTooltip and C_CurrencyInfo) then return end
    local added = false
    if type(C_CurrencyInfo.GetBackpackCurrencyInfo) == "function" then
        for index = 1, 6 do
            local ok, info = pcall(C_CurrencyInfo.GetBackpackCurrencyInfo, index)
            if ok and type(info) == "table" and info.name and info.quantity ~= nil then
                if not added then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Tracked currencies", 1, 0.82, 0)
                    added = true
                end
                GameTooltip:AddDoubleLine(tostring(info.name), FormatNumber(info.quantity or 0), 0.9, 0.9, 0.9, 1, 1, 1)
            end
        end
    end
    if added then return end
    if type(C_CurrencyInfo.GetCurrencyListSize) == "function" and type(C_CurrencyInfo.GetCurrencyListInfo) == "function" then
        local okSize, size = pcall(C_CurrencyInfo.GetCurrencyListSize)
        size = okSize and tonumber(size or 0) or 0
        for index = 1, size do
            local ok, info = pcall(C_CurrencyInfo.GetCurrencyListInfo, index)
            if ok and type(info) == "table" and info.name and info.isShowInBackpack == true then
                if not added then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Tracked currencies", 1, 0.82, 0)
                    added = true
                end
                GameTooltip:AddDoubleLine(tostring(info.name), FormatNumber(info.quantity or 0), 0.9, 0.9, 0.9, 1, 1, 1)
            end
        end
    end
end

function CCACHE_ShowGoldTooltip(owner)
    if not (GameTooltip and owner) then return end
    local summary = CCACHE_GetGoldSummary()
    GameTooltip:SetOwner(owner, "ANCHOR_TOPRIGHT")
    GameTooltip:SetText("BearMinimum Gold", 1, 0.82, 0)
    AddGoldTooltipLine("Total Gold", summary.total, true, 1, 0.82, 0)
    AddGoldTooltipLine("Warband Bank", summary.warband, summary.hasWarband, 0.8, 0.9, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Toons", 1, 0.82, 0)
    for _, record in ipairs(summary.characters or {}) do
        local label = tostring(record.name or "Unknown") .. " - " .. tostring(record.realm or "")
        if record.key == summary.currentKey then label = label .. "  (current)" end
        AddGoldTooltipLine(label, record.money or 0, record.money ~= nil, record.key == summary.currentKey and 0.55 or 0.9, record.key == summary.currentKey and 1 or 0.9, record.key == summary.currentKey and 0.55 or 0.9)
    end
    AddTrackedCurrencies()
    GameTooltip:AddLine("Type /csgold to manage tracked characters.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end
