-- BearMinimum corrected child health-text scale and vertical placement.
-- 2.16 attempted to locate the addon-owned child body with a non-existent
-- GetIgnoreParentAlpha getter, so the scale never applied. 2.17 corrected
-- discovery through the frame-level contract established by
-- MinimalistcUnitPresentationOwner. 2.18 keeps that working 60% scale and moves
-- only the addon-owned child current-health text down by two pixels.

BearMinimum = BearMinimum or {}

local CHILD_STATUS_FONT_SCALE = 0.60
local CHILD_STATUS_Y_OFFSET = -2
local originalFont = setmetatable({}, { __mode = "k" })
local lastAppliedSize = setmetatable({}, { __mode = "k" })

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

local function SafeValue(object, methodName)
    local method = object and object[methodName]
    if type(method) ~= "function" then return nil end
    local ok, value = pcall(method, object)
    if not ok or IsSecret(value) then return nil end
    return value
end

local function FindChildStatus(nativeFrame)
    if not nativeFrame or type(nativeFrame.GetChildren) ~= "function" then return nil end
    local nativeLevel = SafeValue(nativeFrame, "GetFrameLevel")
    if type(nativeLevel) ~= "number" then return nil end

    local ok, children = pcall(function() return { nativeFrame:GetChildren() } end)
    if not ok or type(children) ~= "table" then return nil end

    for _, body in ipairs(children) do
        local bodyLevel = SafeValue(body, "GetFrameLevel")
        if SafeValue(body, "GetObjectType") == "Frame"
            and type(bodyLevel) == "number"
            and bodyLevel >= nativeLevel + 25
            and type(body.GetChildren) == "function" then

            local childOK, bodyChildren = pcall(function() return { body:GetChildren() } end)
            if childOK and type(bodyChildren) == "table" then
                for _, overlay in ipairs(bodyChildren) do
                    local overlayLevel = SafeValue(overlay, "GetFrameLevel")
                    if SafeValue(overlay, "GetObjectType") == "Frame"
                        and type(overlayLevel) == "number"
                        and overlayLevel >= bodyLevel + 8
                        and type(overlay.GetRegions) == "function" then

                        local regionOK, regions = pcall(function() return { overlay:GetRegions() } end)
                        if regionOK and type(regions) == "table" then
                            local centered
                            local fontCount = 0
                            for _, region in ipairs(regions) do
                                if SafeValue(region, "GetObjectType") == "FontString" then
                                    fontCount = fontCount + 1
                                    if SafeValue(region, "GetJustifyH") == "CENTER" then
                                        centered = region
                                    end
                                end
                            end
                            if centered and fontCount >= 2 then return centered end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function ApplyScale(fontString)
    if not fontString or type(fontString.GetFont) ~= "function" or type(fontString.SetFont) ~= "function" then
        return false
    end

    local ok, file, size, flags = pcall(fontString.GetFont, fontString)
    if not ok or IsSecret(file) or IsSecret(size) or IsSecret(flags)
        or type(file) ~= "string" or type(size) ~= "number" or size <= 0 then
        return false
    end

    local last = lastAppliedSize[fontString]
    local base = originalFont[fontString]
    if not base or not last or math.abs(size - last) > 0.01 then
        base = { file = file, size = size, flags = type(flags) == "string" and flags or "" }
        originalFont[fontString] = base
    end

    local scaledSize = base.size * CHILD_STATUS_FONT_SCALE
    local applied = pcall(fontString.SetFont, fontString, base.file, scaledSize, base.flags)
    if applied then lastAppliedSize[fontString] = scaledSize end
    return applied == true
end

local function ApplyVerticalPlacement(fontString)
    if not fontString or type(fontString.GetParent) ~= "function"
        or type(fontString.ClearAllPoints) ~= "function" or type(fontString.SetPoint) ~= "function" then
        return false
    end

    local okOverlay, overlay = pcall(fontString.GetParent, fontString)
    if not okOverlay or not overlay or type(overlay.GetParent) ~= "function" then return false end
    local okBody, body = pcall(overlay.GetParent, overlay)
    if not okBody or not body or type(body.GetHeight) ~= "function" then return false end
    local okHeight, height = pcall(body.GetHeight, body)
    if not okHeight or IsSecret(height) or type(height) ~= "number" or height <= 0 then return false end

    local statusY = height / 3 - 1 + CHILD_STATUS_Y_OFFSET
    return pcall(function()
        fontString:ClearAllPoints()
        fontString:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 3, statusY)
        fontString:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -3, statusY)
        fontString:SetJustifyH("CENTER")
    end) == true
end

local function ApplyPresentation(fontString)
    if not fontString then return false end
    local scaled = ApplyScale(fontString)
    local positioned = ApplyVerticalPlacement(fontString)
    return scaled and positioned
end

local function ResolveNativeChild(parentName, globalName)
    local parent = _G[parentName]
    return parent and (parent.totFrame or _G[globalName]) or _G[globalName]
end

local function AdjustAll()
    ApplyPresentation(FindChildStatus(ResolveNativeChild("TargetFrame", "TargetFrameToT")))
    ApplyPresentation(FindChildStatus(ResolveNativeChild("FocusFrame", "FocusFrameToT")))
end

local owner = BearMinimum.MinimalistcUnitPresentationOwner
if owner and type(hooksecurefunc) == "function" then
    if type(owner.SetEnabled) == "function" then hooksecurefunc(owner, "SetEnabled", AdjustAll) end
    if type(owner.Refresh) == "function" then hooksecurefunc(owner, "Refresh", AdjustAll) end
    if type(owner.OnCombatEnded) == "function" then hooksecurefunc(owner, "OnCombatEnded", AdjustAll) end
end

C_Timer.After(0, AdjustAll)
