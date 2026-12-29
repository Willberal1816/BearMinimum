-- TT-127: current-farm rare finder, separate from nameplate and map ownership.
-- Fabious (65090) and Elusive Quickhoof (162681) identities:
-- https://www.wowhead.com/npc=65090/fabious
-- https://www.wowhead.com/npc=162681/elusive-quickhoof
local Root=BearMinimum
local Finder={}
Root.FarmRareFinder=Finder
local frame=CreateFrame("Frame")
local function readable(v)
    if type(issecretvalue)=="function" and issecretvalue(v) then return false end
    if type(canaccessvalue)=="function" then
        local ok,r=pcall(canaccessvalue,v)
        if not ok or r~=true then return false end
    end
    return true
end
local function call(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b=pcall(fn,...)
    if ok then return a,b end
end
local function safe()
    local v=call(InCombatLockdown)
    return readable(v) and v==false
end
local function enabled()
    if BM_IsEnabled then
        local v=call(BM_IsEnabled)
        if not readable(v) or v~=true then return false end
    end
    return true
end
local function outdoor()
    local v=call(IsInInstance)
    return readable(v) and v==false
end
local function validName(n)
    return readable(n) and type(n)=="string" and #n>0 and #n<=100
        and not n:find("[%c%[%];/]")
end
-- Only explicit current source identities, never a generic mount name,
-- an approximate name, or an NPC from an earlier prerequisite stage.
function Finder:Record(a,p,key,names)
    local id,name
    if key=="fabious:photo" and p.kind=="residual_action" and p.rule=="fabious" then
        id,name=65090,"Fabious"
    elseif p.kind=="interaction" and p.interaction=="quickhoof" and key=="interaction:"..p.ref..":feed" then
        id,name=162681,"Elusive Quickhoof"
    elseif p.kind=="local_source" and key=="localsource:"..p.ref
        and (p.rule=="daily" or p.rule=="patrol" or (p.rule=="material" and p.target==64403)) then
        id=p.target
        if id==64403 then name="Alani" end
    elseif key:match("^hunt:%d+$") or key:match("^rare:%d+$") or key:match("^remainingrare:%d+$")
        or key:match("^warfront:%d+$") or key:match("^warbringer:%d+$") or key:match("^kodo:%d+$")
        or key:match("^zenet:%d+$") or key:match("^felrare:%d+$") then
        id=tonumber(key:match(":(%d+)$"))
    end
    if type(id)~="number" or id<=0 then return end
    name=name or (names and names[id])
    if not name and key:match("^felrare:") then
        local source=Root.AutomaticMountPlannerData and Root.AutomaticMountPlannerData.felEggSources
        for _,s in pairs(source or {}) do if s.npc==id then name=s.name;break end end
    end
    if a.farmRare and a.farmRare.id~=id then
        a.farmRare=nil;a.ambiguousFarmRare=true
    elseif not a.ambiguousFarmRare then
        a.farmRare={id=id,name=validName(name) and name or nil}
    end
end
function Finder:HideMarker()
    if self.marker then
        pcall(self.marker.Hide,self.marker)
        if safe() then pcall(self.marker.ClearAllPoints,self.marker) end
    end
end
-- Independent presentation, no native nameplate frame fields, textures,
-- handlers, registries, target markers or nameplate CVars are modified.
function Finder:ShowMarker(unit)
    self:HideMarker()
    if not safe() or not C_NamePlate or not unit:match("^nameplate%d+$") then return end
    local plate=call(C_NamePlate.GetNamePlateForUnit,unit)
    if not readable(plate) or not plate then return end
    local forbidden=call(plate.IsForbidden,plate)
    if not readable(forbidden) or forbidden~=false then return end
    if not self.marker then
        local m=CreateFrame("Frame",nil,UIParent)
        m:SetFrameStrata("HIGH")
        m:EnableMouse(false)
        m:SetSize(94,20)
        local label=m:CreateFontString(nil,"OVERLAY","GameFontNormal")
        label:SetPoint("CENTER");label:SetText("|cffffd45c▼ FARM RARE ▼|r")
        self.marker=m
    end
    local ok=pcall(self.marker.SetPoint,self.marker,"BOTTOM",plate,"TOP",0,12)
    if ok then self.marker:Show() end
end
function Finder:Match(unit)
    if not self.action or not safe() or not enabled() or not outdoor() then return nil end
    if not readable(unit) or type(unit)~="string" then return nil end
    if unit~="target" and unit~="mouseover" and not unit:match("^nameplate%d+$") then return nil end
    local guid=call(UnitGUID,unit)
    if not readable(guid) or type(guid)~="string" then return nil end
    local id=tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if id~=self.action.farmRare.id then return nil end
    local dead=call(UnitIsDeadOrGhost,unit)
    if not readable(dead) or dead~=false then return nil end
    return guid
end
function Finder:Observe(unit)
    local guid=self:Match(unit)
    if not guid then return false end
    if self.lastAlert~=guid then
        self.lastAlert=guid
        local kit=SOUNDKIT and SOUNDKIT.RAID_WARNING
        if type(kit)=="number" then call(PlaySound,kit,"Master") end
    end
    self.detectedUnit=unit;self.detectedGUID=guid
    self:ShowMarker(unit)
    return true
end
function Finder:Scan(exclude)
    self.detectedUnit=nil;self.detectedGUID=nil
    self:HideMarker()
    if not self.action or not safe() or not enabled() or not outdoor() then return end
    local plates=C_NamePlate and call(C_NamePlate.GetNamePlates)
    if readable(plates) and type(plates)=="table" then
        for _,plate in ipairs(plates) do
            if readable(plate) and plate then
                local forbidden=call(plate.IsForbidden,plate)
                if readable(forbidden) and forbidden==false then
                    local unit=call(plate.GetUnit,plate)
                    if readable(unit) and unit~=exclude and self:Observe(unit) then return end
                end
            end
        end
    end
    if exclude~="target" and self:Observe("target") then return end
    if exclude~="mouseover" then self:Observe("mouseover") end
end
function Finder:IsDetected(key)
    if not self.action or self.action.key~=key or not self.detectedUnit then return false end
    return self:Match(self.detectedUnit)==self.detectedGUID
end
function Finder:Clear()
    self.action=nil;self.detectedUnit=nil;self.detectedGUID=nil;self.lastAlert=nil
    self:HideMarker()
    frame:UnregisterAllEvents()
end
function Finder:SetAction(a)
    if not a or not a.farmRare or not enabled() then
        if self.action then self:Clear() end
        return
    end
    if self.action and self.action.key==a.key and self.action.farmRare.id==a.farmRare.id then
        self.action=a
        return
    end
    self:Clear()
    self.action=a
    for _,event in ipairs({"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_TARGET_CHANGED",
        "UPDATE_MOUSEOVER_UNIT","UNIT_NAME_UPDATE","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA",
        "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","NEW_MOUNT_ADDED","COMPANION_LEARNED"}) do
        frame:RegisterEvent(event)
    end
    self:Arm()
end
function Finder:Arm()
    if not safe() then return end
    if not self.action or not enabled() then self:Clear();return end
    local diag=Root.EnhancedDiagnostics
    local token=diag and diag.PerformanceStart and diag:PerformanceStart("farm_rare_finder","initial scan","route or zone change")
    self:Scan()
    if token then diag:PerformanceFinish(token,1,0,0,1,true) end
end
function Finder:Event(event,unit)
    if not self.action then
        if event=="PLAYER_REGEN_ENABLED" then self:Clear() end
        return
    end
    if not enabled() then self:Clear();return end
    if event=="PLAYER_REGEN_DISABLED" then
        self.detectedUnit=nil;self.detectedGUID=nil;self:HideMarker();return
    end
    if not safe() then return end
    if event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="PLAYER_REGEN_ENABLED" then
        self:Arm();return
    end
    if not outdoor() then return end
    if event=="NEW_MOUNT_ADDED" or event=="COMPANION_LEARNED" then
        local auto=Root.AutomaticMountPlanner
        if auto and auto:SpawnRewardsCollected(self.action) then self:Clear() end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        if readable(unit) and unit==self.detectedUnit then self:Scan(unit) end
    elseif event=="NAME_PLATE_UNIT_ADDED" or event=="UNIT_NAME_UPDATE" then
        if readable(unit) and type(unit)=="string" then
            if unit:match("^nameplate%d+$") then self:Observe(unit)
            elseif unit=="target" or unit=="mouseover" then
                if not self:IsDetected(self.action.key) then self:Observe(unit) end
            end
        end
    elseif event=="PLAYER_TARGET_CHANGED" or event=="UPDATE_MOUSEOVER_UNIT" then
        local token=event=="PLAYER_TARGET_CHANGED" and "target" or "mouseover"
        -- Only inspect the changed unit. Rescan when a previously tracked
        -- target disappears; never scan all plates on every mouse movement.
        if not self:IsDetected(self.action.key) then
            if self.detectedUnit==token then self:Scan()
            else self:Observe(token) end
        end
    end
end
frame:SetScript("OnEvent",function(_,event,unit)
    local diag=Root.EnhancedDiagnostics
    local token=diag and diag.PerformanceStart and diag:PerformanceStart("farm_rare_finder","rare observation",event)
    Finder:Event(event,unit)
    if token then diag:PerformanceFinish(token,1,0,0,1,true) end
end)
