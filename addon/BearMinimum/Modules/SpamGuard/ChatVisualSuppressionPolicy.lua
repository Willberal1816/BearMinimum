-- CS-153: SpamGuard is the single policy owner for BearMinimum-handled chat visibility.
-- When SpamGuard is enabled, BearMinimum-handled messages are suppressed from Blizzard chat.
-- When SpamGuard is disabled, those messages remain visible in Blizzard chat.

local function SpamGuardEnabled()
    return type(CSG_IsEnabled) == "function" and CSG_IsEnabled() == true
end

function COS_IsChatVisualSuppressionEnabled()
    return SpamGuardEnabled()
end

-- Retire the independent OrderScout visual-suppression switch. Legacy callers may
-- still invoke this function, but they cannot create state that diverges from SpamGuard.
function COS_SetChatVisualSuppressionEnabled(_)
    return SpamGuardEnabled()
end
