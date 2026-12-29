-- explicit semantic exceptions that should not become general rules.
--
-- Heart of the Wild intentionally spans damage, healing, and survival effects depending
-- on form/spec. Ryan's HUD classification treats it as Offensive regardless of those
-- mixed effects, so keep it as a hardcoded exception rather than inference logic.

BearMinimum = BearMinimum or {}

local Runtime = BearMinimum
local Data = Runtime.AssistedCombatHUDData
if type(Data) ~= "table" then return end

Data.offensive = type(Data.offensive) == "table" and Data.offensive or {}
Data.defensive = type(Data.defensive) == "table" and Data.defensive or {}
Data.utility = type(Data.utility) == "table" and Data.utility or {}
Data.utilityGroups = type(Data.utilityGroups) == "table" and Data.utilityGroups or {}
Data.utilityExcluded = type(Data.utilityExcluded) == "table" and Data.utilityExcluded or {}

local HEART_OF_THE_WILD_IDS = {
    1261867, -- current base/talent spell
    1261868, -- current form/behavior variant
    1261870, -- current form/behavior variant
    1261872, -- current form/behavior variant
    108294,  -- legacy/canonical compatibility ID
}

for _, spellID in ipairs(HEART_OF_THE_WILD_IDS) do
    Data.defensive[spellID] = nil
    Data.utility[spellID] = nil
    Data.utilityExcluded[spellID] = nil
    for _, group in pairs(Data.utilityGroups) do
        if type(group) == "table" then group[spellID] = nil end
    end
    Data.offensive[spellID] = true
end

-- Word of Glory is a healing/survival action and belongs in Defensive.
-- Remove the Essential fallback Utility/Misc placement before assigning its lane.
local WORD_OF_GLORY = 85673
Data.offensive[WORD_OF_GLORY] = nil
Data.utility[WORD_OF_GLORY] = nil
Data.utilityExcluded[WORD_OF_GLORY] = nil
for _, group in pairs(Data.utilityGroups) do
    if type(group) == "table" then group[WORD_OF_GLORY] = nil end
end
Data.defensive[WORD_OF_GLORY] = true

-- Survival Hunter: explicit Offensive lane overrides for cooldowns that
-- Blizzard may place in Utility. Eligibility remains Blizzard-owned.
for _, spellID in ipairs({
    1253859, -- Takedown (Midnight)
    186289,  -- Aspect of the Eagle
}) do
    Data.defensive[spellID] = nil
    Data.utility[spellID] = nil
    Data.utilityExcluded[spellID] = nil
    for _, group in pairs(Data.utilityGroups) do
        if type(group) == "table" then group[spellID] = nil end
    end
    Data.offensive[spellID] = true
end

Data.semanticExceptionRevision = "2026-10-12-survival-offensive-v1"

