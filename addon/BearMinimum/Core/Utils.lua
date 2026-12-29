-- BearMinimum shared helpers.
-- Keep tiny, addon-wide helpers here so modules do not need to grow their own
-- duplicate utility code as new systems are added.

BearMinimum = BearMinimum or {}

local function IsSecretValue(value)
    return type(_G.issecretvalue) == "function" and _G.issecretvalue(value)
end

function BearMinimum.Trim(text)
    if text == nil or IsSecretValue(text) then
        return ""
    end

    local trimmed = tostring(text):gsub("^%s+", ""):gsub("%s+$", "")
    return trimmed
end

function BearMinimum.CopyDefaults(src, dst)
    if type(src) ~= "table" or type(dst) ~= "table" then
        return dst
    end

    for key, value in pairs(src) do
        if type(value) == "table" then
            dst[key] = dst[key] or {}
            BearMinimum.CopyDefaults(value, dst[key])
        elseif dst[key] == nil then
            dst[key] = value
        end
    end

    return dst
end

function BearMinimum.SafeCall(fn, ...)
    if type(fn) ~= "function" then
        return false
    end

    return pcall(fn, ...)
end

function BearMinimum.CountTable(tbl)
    local count = 0
    if type(tbl) ~= "table" then
        return 0
    end

    for _ in pairs(tbl) do
        count = count + 1
    end

    return count
end

function BearMinimum.GetCurrentCharacterKey()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Unknown"

    name = BearMinimum.Trim(name)
    realm = BearMinimum.Trim(realm)

    if name == "" then name = "Unknown" end
    if realm == "" then realm = "Unknown" end

    return realm .. " - " .. name
end

function BearMinimum.GetCurrentCharacterNameRealm()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Unknown"

    name = BearMinimum.Trim(name)
    realm = BearMinimum.Trim(realm)

    if name == "" then name = "Unknown" end
    if realm == "" then realm = "Unknown" end

    return name .. "-" .. realm
end


local COS_MONEY_GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local COS_MONEY_SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COS_MONEY_COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"

local function BearMinimumFormatMoneyAmount(value)
    if BreakUpLargeNumbers then
        return BreakUpLargeNumbers(value)
    end
    local text = tostring(value)
    local left, num, right = text:match('^([^%d]*%d)(%d*)(.-)$')
    if not left then
        return text
    end
    return left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function BearMinimumRoundMoney(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

function BearMinimum.FormatMoney(copper, showZero)
    copper = BearMinimumRoundMoney(copper)
    if copper <= 0 then
        return showZero and ("0 " .. COS_MONEY_COPPER_ICON) or ""
    end

    if copper >= 10000 then
        local gold = math.max(1, BearMinimumRoundMoney(copper / 10000))
        return BearMinimumFormatMoneyAmount(gold) .. " " .. COS_MONEY_GOLD_ICON
    end

    if copper >= 100 then
        local silver = math.max(1, BearMinimumRoundMoney(copper / 100))
        return BearMinimumFormatMoneyAmount(silver) .. " " .. COS_MONEY_SILVER_ICON
    end

    return BearMinimumFormatMoneyAmount(copper) .. " " .. COS_MONEY_COPPER_ICON
end
