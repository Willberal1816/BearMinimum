-- CS-156 / WoW 12.1 protected chat-value boundary.
-- Guild chat payloads can become inaccessible secret values while Blizzard's
-- chat-messaging lockdown is active. Do not forward those payloads into
-- OrderScout parsing; unrestricted Guild monitoring remains unchanged.

local priorHandleChatMessage = COS_HandleChatMessage

if type(priorHandleChatMessage) == "function" then
    local function InChatMessagingLockdown()
        local chatInfo = C_ChatInfo
        local check = chatInfo and chatInfo.InChatMessagingLockdown
        if type(check) ~= "function" then
            return false
        end

        local ok, restricted = pcall(check)
        return ok and restricted == true
    end

    function COS_HandleChatMessage(event, ...)
        if event == "CHAT_MSG_GUILD" and InChatMessagingLockdown() then
            return false
        end

        return priorHandleChatMessage(event, ...)
    end
end
