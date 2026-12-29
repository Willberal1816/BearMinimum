-- CS-133: dynamically created MinimalScrollBar templates need the EventFrame intrinsic callback state.
-- The Blizzard XML template is an EventFrame; BearMinimum's shell creates these bars dynamically.

local pendingScrollBars = {
    BearMinimumCommunitiesListScrollBar = true,
    BearMinimumCommunitiesMemberScrollBar = true,
    BearMinimumCommunitiesChatScrollBar = true,
}

local function InitializeBearMinimumMinimalScrollBar(_, frameName, _, templateName)
    if templateName ~= "MinimalScrollBar" or not pendingScrollBars[frameName] then
        return
    end

    local scrollBar = _G[frameName]
    if not scrollBar then
        return
    end

    if EventFrameMixin and EventFrameMixin.OnLoad_Intrinsic then
        EventFrameMixin.OnLoad_Intrinsic(scrollBar)
    elseif CallbackRegistryMixin and CallbackRegistryMixin.OnLoad then
        CallbackRegistryMixin.OnLoad(scrollBar)
    else
        scrollBar.executingEvents = scrollBar.executingEvents or {}
        scrollBar.deferredCallbacks = scrollBar.deferredCallbacks or {}
    end

    pendingScrollBars[frameName] = nil
end

if hooksecurefunc then
    hooksecurefunc("CreateFrame", InitializeBearMinimumMinimalScrollBar)
end
