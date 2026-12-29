-- BearMinimum TT-064: keep One Button Travel mount-catalog caching stable.
-- MountActions.lua deliberately checks live Blizzard usability when selecting a
-- mount. Rebuilding the complete collected-mount catalog on transient usability
-- events is therefore unnecessary and can make mount/dismount presses expensive.

BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}

local MountActions = BearMinimum.MountActions
if not MountActions then return end

-- Existing MountActions event handlers call MarkRandomCacheDirty without an
-- event reason for several broad events, including mount usability changes.
-- Once the catalog exists, ignore those transient invalidations. A missing
-- cache still marks dirty so first initialization keeps its existing behavior.
function MountActions:MarkRandomCacheDirty(reason)
    if reason == "catalog" or not self.randomMountCache then
        self.randomMountDirty = true
    end
end

function MountActions:InvalidateRandomMountCatalog()
    self:MarkRandomCacheDirty("catalog")
end

-- Collection membership changes are the events that actually make the cached
-- mount catalog stale. Runtime location/usability remains checked by the
-- existing selection path and does not require a full catalog rebuild.
local collectionFrame = CreateFrame("Frame")
collectionFrame:RegisterEvent("COMPANION_LEARNED")
collectionFrame:RegisterEvent("COMPANION_UNLEARNED")
collectionFrame:SetScript("OnEvent", function()
    MountActions:InvalidateRandomMountCatalog()
end)
