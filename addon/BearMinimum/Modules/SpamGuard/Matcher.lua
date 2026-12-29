local function EscapePattern(text)
    return (text or ""):gsub("([^%w])", "%%%1")
end

local function NormalizeVisibleChatText(text)
    local visible = tostring(text or "")

    -- Match what the player can actually read rather than hidden hyperlink
    -- metadata. Keep the visible [Guild: ...] / item / achievement label.
    visible = visible:gsub("|c%x%x%x%x%x%x%x%x", "")
    visible = visible:gsub("|r", "")
    visible = visible:gsub("|H.-|h(.-)|h", "%1")
    visible = visible:gsub("|T.-|t", " ")

    return visible:lower()
end

function CSG_PrepareKeywordMatcher(keywordText)
    local kw = tostring(keywordText or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if kw == "" then
        return nil
    end

    -- Plain alphanumeric keywords keep whole-word behavior. Keywords that
    -- intentionally contain spaces or punctuation (for example "!!") use a
    -- literal substring so punctuation is not rejected by word frontiers.
    if not kw:match("^%w+$") then
        return {
            text = kw,
            plain = true,
        }
    end

    return {
        text = "%f[%w]" .. EscapePattern(kw) .. "%f[%W]",
        plain = false,
    }
end

function CSG_KeywordMatcherMatches(prepared, messageText)
    if not prepared or not prepared.text then
        return false
    end

    local msg = NormalizeVisibleChatText(messageText)
    if msg == "" then
        return false
    end

    return msg:find(prepared.text, 1, prepared.plain) ~= nil
end
