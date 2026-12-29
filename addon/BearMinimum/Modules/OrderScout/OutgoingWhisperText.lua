-- CS-133 canonical outgoing-whisper text owner.
-- Preserve native WoW item hyperlinks end-to-end while retaining the existing
-- long-whisper chunking contract for ordinary text.

local Trim = BearMinimum and BearMinimum.Trim or function(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local SAFE_OUTGOING_WHISPER_CHUNK_LENGTH = 230
local SAFE_OUTGOING_WHISPER_LABELLED_CHUNK_LENGTH = 208
local SAFE_OUTGOING_WHISPER_PART_DELAY_SECONDS = 1.15

local function StashItemLinks(text)
    local links = {}
    local function Stash(raw)
        links[#links + 1] = raw
        return "\001CSITEM" .. tostring(#links) .. "\002"
    end

    -- Retail item links may use either legacy hexadecimal color escapes or the
    -- current named-color escape form. Keep the complete wrapper so the sent
    -- whisper and recorded CHAT_MSG_WHISPER_INFORM remain native hyperlinks.
    text = text:gsub("|cn[^:]+:|Hitem:[^|]+|h.-|h|r", Stash)
    text = text:gsub("|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h.-|h|r", Stash)
    text = text:gsub("|Hitem:[^|]+|h.-|h", Stash)
    return text, links
end

local function RestoreItemLinks(text, links)
    return (tostring(text or ""):gsub("\001CSITEM(%d+)\002", function(index)
        return links[tonumber(index)] or ""
    end))
end

local function SanitizePlainChatMarkup(text)
    text = tostring(text or "")
    -- Non-item hyperlinks keep their visible label, matching the prior safety
    -- behavior. Item links have already been stashed and are restored afterward.
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|cn[^:]+:", "")
    text = text:gsub("|r", "")
    text = text:gsub("%s+%]", "]")
    text = text:gsub("%[%s+", "[")
    text = text:gsub("%s+", " ")
    text = text:gsub("|", "")
    return Trim(text)
end

function COS_SanitizeOutgoingChatText(text)
    local stashed, links = StashItemLinks(tostring(text or ""))
    stashed = SanitizePlainChatMarkup(stashed)
    return RestoreItemLinks(stashed, links)
end

local function VisibleChatText(text)
    text = tostring(text or "")
    text = text:gsub("|cn[^:]+:", "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|r", "")
    return text
end

local function SplitLongPlainToken(token, limit, output)
    while #token > limit do
        output[#output + 1] = token:sub(1, limit)
        token = token:sub(limit + 1)
    end
    if token ~= "" then
        output[#output + 1] = token
    end
end

local function SplitPreservingItemLinks(text, maxVisibleLength)
    local stashed, links = StashItemLinks(text)
    local words = {}
    for token in stashed:gmatch("%S+") do
        words[#words + 1] = token
    end

    if #words == 0 then
        return {}
    end

    local chunks = {}
    local current = ""
    local currentVisible = 0

    local function TokenVisibleLength(token)
        local restored = RestoreItemLinks(token, links)
        return #VisibleChatText(restored)
    end

    local function Flush()
        current = Trim(current)
        if current ~= "" then
            chunks[#chunks + 1] = RestoreItemLinks(current, links)
        end
        current = ""
        currentVisible = 0
    end

    for _, token in ipairs(words) do
        local visibleLength = TokenVisibleLength(token)
        local separator = current ~= "" and 1 or 0
        if current ~= "" and (currentVisible + separator + visibleLength) > maxVisibleLength then
            Flush()
            separator = 0
        end

        if visibleLength > maxVisibleLength and not token:find("\001CSITEM", 1, true) then
            Flush()
            local split = {}
            SplitLongPlainToken(token, maxVisibleLength, split)
            for index, part in ipairs(split) do
                if index < #split then
                    chunks[#chunks + 1] = RestoreItemLinks(part, links)
                else
                    current = part
                    currentVisible = #part
                end
            end
        else
            if current ~= "" then
                current = current .. " " .. token
                currentVisible = currentVisible + 1 + visibleLength
            else
                current = token
                currentVisible = visibleLength
            end
        end
    end

    Flush()
    return chunks
end

function COS_SplitOutgoingWhisperText(text, maxLength)
    text = COS_SanitizeOutgoingChatText(text)
    text = Trim(text)
    maxLength = tonumber(maxLength) or SAFE_OUTGOING_WHISPER_CHUNK_LENGTH
    if text == "" then
        return {}
    end

    local visibleLength = #VisibleChatText(text)
    if visibleLength <= maxLength then
        return { text }
    end

    local chunkVisibleLimit = math.min(maxLength, SAFE_OUTGOING_WHISPER_LABELLED_CHUNK_LENGTH)
    local rawChunks = SplitPreservingItemLinks(text, chunkVisibleLimit)
    if #rawChunks <= 1 then
        return rawChunks
    end

    local labelled = {}
    for index, chunk in ipairs(rawChunks) do
        labelled[#labelled + 1] = "(" .. tostring(index) .. "/" .. tostring(#rawChunks) .. ") " .. chunk
    end
    return labelled
end

function COS_GetOutgoingWhisperChunkDelaySeconds()
    return SAFE_OUTGOING_WHISPER_PART_DELAY_SECONDS
end
