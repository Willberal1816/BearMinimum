-- TT-127 automatic route owner. The accepted manual import remains separate.
-- Game observations are read-only except explicit/owned user waypoint and mode preference.
BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}
local Data = BearMinimum.AutomaticMountPlannerData
if not Data then return end
local Auto = {}
BearMinimum.AutomaticMountPlanner = Auto
local state = {visible=false, dirty=true, collectionDirty=true, generation=0}
local GOLD_CAP = 1000000000
local function readable(v)
    if type(issecretvalue)=="function" and issecretvalue(v) then return false end
    if type(canaccessvalue)=="function" then
        local ok, value=pcall(canaccessvalue,v)
        if not ok or value~=true then return false end
    end
    return true
end
local function number(v) return readable(v) and type(v)=="number" end
local function boolean(v) return readable(v) and type(v)=="boolean" end
local function str(v) return readable(v) and type(v)=="string" end
local function tbl(v) return readable(v) and type(v)=="table" end
local function call(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m,n=pcall(fn,...)
    if not ok then return nil end
    return a,b,c,d,e,f,g,h,i,j,k,l,m,n
end
local function safe()
    if type(InCombatLockdown)~="function" then return true end
    local v=call(InCombatLockdown)
    return boolean(v) and not v
end
-- One automatic planner; prior imported route remains a reference.
function Auto:IsEnabled() return true end
local function invalidate(collection)
    state.dirty=true
    if collection then state.collectionDirty=true end
end
local function collection()
    if not state.collectionDirty and state.collection then return state.collection end
    local result={owned=0,known=0,bySpell={}}
    if C_MountJournal and type(C_MountJournal.GetMountInfoByID)=="function" then
        for spell,c in pairs(Data.catalog) do
            local name,liveSpell,_,_,_,_,_,_,_,_,owned,liveID=call(C_MountJournal.GetMountInfoByID,c.id)
            if number(liveSpell) and liveSpell==spell and number(liveID) and liveID==c.id and boolean(owned) then
                result.bySpell[spell]={owned=owned,name=str(name) and name or c.name}
                result.known=result.known+1
                if owned then result.owned=result.owned+1 end
            end
        end
    end
    state.collection=result
    state.collectionDirty=false
    return result
end
local function currentMap()
    local m=C_Map and call(C_Map.GetBestMapForUnit,"player")
    return number(m) and m or nil
end
local function mapName(m)
    local v=number(m) and C_Map and call(C_Map.GetMapInfo,m)
    if tbl(v) and str(v.name) then return v.name end
    return nil
end
local function selectPoint(points,player)
    if type(points)~="table" then return nil end
    local chosen=points[1]
    local best
    for _,p in ipairs(points) do
        if p[1]==player.map then
            local d=player.px and player.py and ((p[2]-player.px)^2+(p[3]-player.py)^2) or 0
            if best==nil or d<best then chosen,best=p,d end
        end
    end
    return chosen
end
-- A documented exterior destination is not an observed spawn, unlocked phase,
-- or live interaction. It is nevertheless a valid place to travel for a
-- source-specific attempt when the independently observable gates pass.
-- Do not generalize this to current-expansion combat, instances, scenarios,
-- mission tables or sources requiring a live target.
Auto.legacyOutdoorMaps={
    [390]=true,[830]=true,[882]=true,[885]=true,[942]=true,[1462]=true,[1355]=true,
    [1527]=true,[1530]=true,[1533]=true,[1536]=true,[1565]=true,[1961]=true,[1970]=true,[2024]=true,
}
function Auto:CanApproachOutdoor(player,map)
    return number(map) and (player.map==map or (player.legacy and self.legacyOutdoorMaps[map]==true))
end
function Auto:ApproachNote(player,map)
    if map and player.map~=map then
        return "Travel to "..(mapName(map) or "the recorded source zone").."; verify actual access and phase on arrival. "
    end
    return ""
end
local function contains(list,id)
    for _,v in ipairs(list or {}) do if v==id then return true end end
    return false
end
local function allLists(groups,id)
    for _,list in ipairs(groups or {}) do if not contains(list,id) then return false end end
    return true
end
local function snapshotPlayer()
    local _,_,class=call(UnitClass,"player")
    local _,_,race=call(UnitRace,"player")
    local faction=call(UnitFactionGroup,"player")
    local money=call(GetMoney)
    local level=call(UnitLevel,"player")
    local maxLevel=call(GetMaxPlayerLevel)
    if not number(maxLevel) then maxLevel=call(GetMaxLevelForPlayerExpansion) end
    local atMax=call(IsPlayerAtEffectiveMaxLevel)
    local legacy=(boolean(atMax) and atMax) or (number(level) and ((number(maxLevel) and level>=maxLevel) or level>=80))
    local map=currentMap()
    local pos=map and C_Map and call(C_Map.GetPlayerMapPosition,map,"player")
    local px,py
    if tbl(pos) and number(pos.x) and number(pos.y) then px,py=pos.x*100,pos.y*100 end
    return {class=number(class) and class or nil,race=number(race) and race or nil,
        faction=str(faction) and faction or nil,money=number(money) and money or nil,
        level=number(level) and level or nil,legacy=legacy,map=map,px=px,py=py,currency={},items={},rep={}}
end
local function amount(player,kind,id)
    if kind=="g" then return player.money end
    local cache=kind=="c" and player.currency or player.items
    if cache[id]~=nil then return cache[id]~=false and cache[id] or nil end
    local v
    if kind=="c" and C_CurrencyInfo then
        local info=call(C_CurrencyInfo.GetCurrencyInfo,id)
        if tbl(info) and number(info.quantity) then v=info.quantity end
    elseif kind=="i" and C_Item then
        local count=call(C_Item.GetItemCount,id,false,false,false,false)
        if number(count) then v=count end
    end
    cache[id]=v or false
    return v
end
local function costState(player,costs)
    if not tbl(costs) or #costs<1 or #costs>50 then return nil end
    local totalGold,needed=0,{}
    for _,c in ipairs(costs) do
        if not tbl(c) or not str(c[1]) then return nil end
        if c[1]=="g" then
            if not number(c[2]) or c[2]<0 or c[2]%1~=0 then return nil end
            totalGold=totalGold+c[2]
        elseif c[1]=="i" or c[1]=="c" then
            if not number(c[2]) or c[2]<=0 or c[2]%1~=0 or not number(c[3]) or c[3]<=0 or c[3]%1~=0 then return nil end
            local k=c[1]..":"..c[2]; needed[k]=(needed[k] or 0)+c[3]
        else return nil end
    end
    if totalGold>GOLD_CAP then return false end
    if totalGold>0 and player.money==nil then return nil end
    if totalGold>0 and player.money<totalGold then return false end
    for k,n in pairs(needed) do
        local kind,id=k:match("^([ic]):(%d+)$")
        local have=amount(player,kind,tonumber(id))
        if have==nil then return nil end
        if have<n then return false end
    end
    return true,totalGold,needed
end
local function reserveRouteCosts(player,costs,used)
    local affordable,gold,needed=costState(player,costs)
    if affordable~=true then return false end
    if gold>0 then needed["g:0"]=gold end
    for key,qty in pairs(needed) do
        local kind,id=key:match("^([gic]):(%d+)$")
        local have=amount(player,kind,tonumber(id))
        if have==nil or have-(used[key] or 0)<qty then return false end
    end
    for key,qty in pairs(needed) do used[key]=(used[key] or 0)+qty end
    return true
end
local ordinaryThreshold={[3000]=5,[9000]=6,[21000]=7,[42000]=8}
local function reputation(player,id,threshold)
    local k=id..":"..threshold
    if player.rep[k]~=nil then return player.rep[k] end
    local result={known=false}
    local major=C_MajorFactions and call(C_MajorFactions.GetMajorFactionData,id)
    if tbl(major) and number(major.renownLevel) and boolean(major.isUnlocked) and threshold>=1 and threshold<=100 then
        result={known=true,met=major.isUnlocked and major.renownLevel>=threshold,
            current=major.renownLevel,required=threshold,unit="Renown",unlocked=major.isUnlocked}
        if major.isUnlocked and major.renownLevel>=0 then
            result.routeProgress=math.min(1,major.renownLevel/threshold)
        end
    elseif ordinaryThreshold[threshold] and C_Reputation then
        local r=call(C_Reputation.GetFactionDataByID,id)
        if tbl(r) and number(r.reaction) then
            local names={[1]="Hated",[2]="Hostile",[3]="Unfriendly",[4]="Neutral",[5]="Friendly",[6]="Honored",[7]="Revered",[8]="Exalted"}
            result={known=true,met=r.reaction>=ordinaryThreshold[threshold],
                label=(names[r.reaction] or "Standing").." / "..(names[ordinaryThreshold[threshold]] or "required"),unlocked=true}
            local lower=({[4]=0,[5]=3000,[6]=9000,[7]=21000})[r.reaction]
            local upper=({[4]=3000,[5]=9000,[6]=21000,[7]=42000})[r.reaction]
            if result.met then result.routeProgress=1
            elseif r.reaction>=1 and r.reaction<4 then result.routeProgress=0
            elseif lower and upper and number(r.currentStanding) and number(r.currentReactionThreshold)
                and number(r.nextReactionThreshold) and r.currentReactionThreshold==lower
                and r.nextReactionThreshold==upper and r.currentStanding>=lower and r.currentStanding<=upper then
                result.routeProgress=math.min(1,r.currentStanding/threshold)
            end
        end
    end
    player.rep[k]=result
    return result
end
local function remoteGates(p,player)
    if not p.remote then return nil end
    if #p.factions>0 and (not player.faction or not contains(p.factions,player.faction)) then return false end
    if not allLists(p.classes,player.class) or not allLists(p.races,player.race) then return false end
    local missing
    for _,r in ipairs(p.reps) do
        local x=reputation(player,r[1],r[2])
        if not x.known then return nil end
        if not x.met then
            if missing then return false end
            missing={id=r[1],info=x}
        end
    end
    if missing then return false,missing end
    return true
end
-- Source-specific vendor progression, not a purchase or a claim that
-- today's quests are available. These exact legacy farming families are
-- supported by their retained mount vendor/cost identities.
Auto.vendorProgressRules={
    [1031]={npc=23367,map=108,title="Sha'tari Skyguard reputation",
        instructions="Go to Skettis in Terokkar Forest. Kill Skettis arakkoa and turn in Shadow Dust at the Skyguard camp until Exalted."},
    [2170]={npc=127151,map=830,title="Argussian Reach reputation",
        instructions="Complete Argussian Reach world quests in Krokuun and Eredath. If they are not unlocked, continue the Argus campaign until they become available."},
    [1492]={npc=73306,map=554,title="Emperor Shaohao reputation and Timeless Coins",kind="c",resource=777,
        instructions="Kill Ordon yaungol at Firewalker Ruins on the Timeless Isle for reputation and Timeless Coins. Reach Exalted and collect 100,000 Timeless Coins."},
    [1850]={npc=92805,map=534,title="Saberstalkers reputation and Blackfang Claws",kind="i",resource=124099,
        instructions="Kill saberon enemies in Fang'rila, Tanaan Jungle. They award Saberstalkers reputation and drop Blackfang Claws for the mount vendor."},
    [1849]={npc=95424,map=534,title="Order of the Awakened and Apexis Crystals",kind="c",resource=823,
        instructions="In Tanaan Jungle, complete Unknowable Power if offered, then Unseen Influence (collect 10 Fel-Corrupted Apexis Fragments from rares and treasures). Complete available solo daily quests and bonus objectives for Apexis Crystals."},
}
function Auto:VendorProgress(p,player,gate,missing)
    if p.kind~="vendor" or not p.remote or p.limited or p.rotating or not player.legacy then return nil end
    if gate~=true and not (gate==false and missing and missing.info and missing.info.known and missing.info.unlocked and not missing.info.met) then return nil end
    if type(p.costs)~="table" or #p.costs<1 then return nil end
    local repID=#p.reps==1 and p.reps[1][1] or nil
    local rule=self.vendorProgressRules[repID]
    if rule and rule.npc~=p.npc then return nil end
    -- Tournament routes are limited to the retained Icecrown seal vendors,
    -- with the existing faction, class, race and reputation gates intact.
    local tournament=false
    if not rule and p.exp==3 and p.points and p.points[1] and p.points[1][1]==118 then
        for _,c in ipairs(p.costs) do
            if c[1]=="c" and c[2]==241 then
                tournament=(#p.reps==0 or repID==1094 or repID==1124)
            end
        end
        if tournament then
            rule={map=118,title="Argent Tournament",kind="c",resource=241,
                instructions="Go to the Argent Tournament Grounds in Icecrown. Complete Aspirant and Valiant quests until you become a champion, then complete available solo daily quests for Champion's Seals. Unlock the vendor for the city whose mount you want."}
        end
    end
    if not rule or (#p.reps>0 and gate==false and (not missing or missing.id~=repID)) then return nil end
    local gold,required=0,0
    for _,c in ipairs(p.costs) do
        if c[1]=="g" and number(c[2]) and c[2]>=0 and c[2]%1==0 then gold=gold+c[2]
        elseif rule.kind and c[1]==rule.kind and c[2]==rule.resource and number(c[3]) and c[3]>0 and c[3]%1==0 then
            required=required+c[3]
        else return nil end
    end
    if gold>GOLD_CAP or (gold>0 and (not number(player.money) or player.money<gold)) then return nil end
    local balance
    if required>0 then
        balance=amount(player,rule.kind,rule.resource)
        if not number(balance) or balance<0 then return nil end
    elseif rule.resource then return nil end
    local repMissing=gate==false
    local resourceMissing=required>0 and balance<required
    if not repMissing and not resourceMissing then return nil end
    local detail=rule.instructions
    if tournament and repMissing then
        detail=detail.." Complete the tournament quests that award "..(repID==1094 and "Silver Covenant" or "Sunreavers").." reputation until Exalted."
    end
    if balance then
        local resourceName=({[777]="Timeless Coins",[124099]="Blackfang Claws",[823]="Apexis Crystals",[241]="Champion's Seals"})[rule.resource]
        detail=detail.." You have "..balance.." "..resourceName.."."
    end
    if repMissing and missing.info.label then detail=detail.." Reputation: "..missing.info.label.."." end
    return {key="vendorprogress:"..(tournament and "argent" or repID),priority=6,title=rule.title,detail=detail,map=rule.map}
end
local function merchant(player)
    if not MerchantFrame or type(MerchantFrame.IsShown)~="function" then return nil end
    local shown=call(MerchantFrame.IsShown,MerchantFrame)
    if not boolean(shown) or not shown then return nil end
    local guid=call(UnitGUID,"npc")
    if not str(guid) then return nil end
    local id=tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or guid:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not id or not C_MerchantFrame then return nil end
    local count=call(GetMerchantNumItems)
    if not number(count) or count<0 or count>500 then return nil end
    local offers={npc=id,items={},supplies={}}
    for index=1,count do
        local itemID=call(GetMerchantItemID,index)
        local info=call(C_MerchantFrame.GetItemInfo,index)
        if number(itemID) and tbl(info) and number(info.price) and number(info.stackCount)
            and (info.stackCount==1 or ((itemID==182597 or itemID==179271) and info.stackCount>0 and info.stackCount<=100 and info.stackCount%1==0)) and number(info.numAvailable)
            and boolean(info.isPurchasable) and boolean(info.hasExtendedCost) then
            local costs={{"g",info.price}}
            local known=true
            if info.hasExtendedCost then
                local n=call(GetMerchantItemCostInfo,index)
                if not number(n) or n<1 or n>20 then known=false
                else
                    for j=1,n do
                        local _,qty,link=call(GetMerchantItemCostItem,index,j)
                        if not number(qty) or qty<=0 or not str(link) then known=false break end
                        local currency=tonumber(link:match("|Hcurrency:(%d+)"))
                        local item=tonumber(link:match("|Hitem:(%d+)"))
                        if currency then costs[#costs+1]={"c",currency,qty}
                        elseif item then costs[#costs+1]={"i",item,qty}
                        else known=false break end
                    end
                end
            end
            if known then
                local ready,gold=costState(player,costs)
                if ready==true and info.isPurchasable and (info.numAvailable==-1 or info.numAvailable>0) then
                    if info.stackCount==1 then offers.items[itemID]={gold=gold,costs=costs} end
                    if itemID==182597 or itemID==179271 then
                        if offers.supplies[itemID]~=nil then offers.supplies[itemID]=false
                        else offers.supplies[itemID]={costs=costs,stack=info.stackCount,available=info.numAvailable} end
                    end
                end
            end
        end
    end
    return offers
end
local instanceLabels={
    [329]="Stratholme",[556]="Sethekk Halls",[585]="Magisters' Terrace",
    [575]="Utgarde Pinnacle",[657]="The Vortex Pinnacle",[725]="The Stonecore",
    [859]="Zul'Gurub",[1754]="Freehold",[1762]="Kings' Rest",[1841]="The Underrot",
}
local function instanceIdentity(p)
    local fallback=p.instanceName or instanceLabels[p.instance] or "Recorded instance"
    if p.fresh then return fallback,nil end
    local journal=C_EncounterJournal and call(C_EncounterJournal.GetInstanceForGameMap,p.instance)
    local name,_,returned,_,_,journalID,_,gameID=call(EJ_GetEncounterInfo,p.encounter)
    local verified=number(returned) and returned==p.encounter and str(name)
        and ((number(gameID) and gameID==p.instance)
            or (number(journal) and number(journalID) and journal==journalID))
    local label=number(journal) and call(EJ_GetInstanceInfo,journal)
    return str(label) and label or fallback,verified and name or nil
end
local function savedInstances()
    if not state.lockoutFresh then return nil end
    local n=call(GetNumSavedInstances)
    if not number(n) or n<0 or n>300 then return nil end
    local result={rows={},complete=true}
    for i=1,n do
        local _,_,reset,diff,locked,extended,_,isRaid,_,_,encounters,_,_,id=call(GetSavedInstanceInfo,i)
        if not number(id) then result.complete=false
        else
            local active
            if boolean(extended) and extended then active=true
            elseif boolean(locked) and number(reset) then active=locked and reset>0 end
            local row={index=i,id=id,diff=number(diff) and diff or nil,
                active=active,reset=number(reset) and reset or nil,n=number(encounters) and encounters or nil}
            if boolean(isRaid) then row.raid=isRaid end
            result.rows[#result.rows+1]=row
        end
    end
    return result
end
local function encounterState(saved,boss)
    if not boss or not saved.n or saved.n<1 or saved.n>100 then return nil end
    local matched,killed,complete=0,nil,true
    for i=1,saved.n do
        local name,_,done=call(GetSavedInstanceEncounterInfo,saved.index,i)
        if not str(name) or not boolean(done) then complete=false
        elseif name==boss then matched=matched+1;killed=done end
    end
    if not complete or matched~=1 then return nil end
    return not killed
end
-- Blizzard returns the game map/instance ID as the sixth GetMapUIInfo value.
-- Never compare challenge-mode IDs or localized names to source instance IDs.
function Auto:SnapshotSeasonDungeons()
    local result={active={},complete=false}
    local ids=C_ChallengeMode and call(C_ChallengeMode.GetMapTable)
    if not tbl(ids) or #ids<1 or #ids>100 then return result end
    result.complete=true
    for _,id in ipairs(ids) do
        if not number(id) or id<=0 or id%1~=0 then result.complete=false
        else
            local _,returned,_,_,_,mapID=call(C_ChallengeMode.GetMapUIInfo,id)
            if number(returned) and returned==id and number(mapID) and mapID>0 and mapID%1==0 then
                result.active[mapID]=true
            else result.complete=false end
        end
    end
    return result
end
-- Retain collection records but defer the user's non-solo instances.
function Auto:SoloInstanceReason(p)
    if number(p.instance) and number(p.exp) and p.exp>10 then
        return "Deferred: instance after Dragonflight outside the selected solo farming scope."
    end
end
function Auto:SeasonDungeonReason(p,season)
    local deferred=self:SoloInstanceReason(p)
    if deferred then return deferred end
    if p.raid~=false or not number(p.instance) then return nil end
    season=season or state.seasonDungeons
    if season and season.active[p.instance] then
        return "Deferred: current Mythic+ season dungeon; excluded from solo farming until it leaves the rotation."
    end
    if not season or not season.complete then
        return "Current Mythic+ rotation is not fully observed; dungeon solo eligibility cannot be confirmed."
    end
end
-- Rank actual difficulty by its native reset cadence.
function Auto:InstanceResetBand(p,mode)
    if p.raid==true or mode==23 or mode==3 or mode==4 or mode==5 or mode==6
        or mode==14 or mode==15 or mode==16 or mode==17 then return 1 end
    if mode==2 then return 2 end
    return 3
end
function Auto:InstanceModes(p)
    local modes={}
    for band=1,3 do
        for _,mode in ipairs(p.modes or {}) do
            if self:InstanceResetBand(p,mode)==band then modes[#modes+1]=mode end
        end
    end
    return modes
end
local function instanceState(p,mode,saves,boss)
    if Auto:SeasonDungeonReason(p) then return nil end
    if mode==1 and not p.raid then return true end
    if not saves then return nil end
    local unknown=not saves.complete
    for _,saved in ipairs(saves.rows) do
        if saved.id==p.instance and saved.active~=false then
            if saved.raid==nil or saved.diff==nil or saved.active==nil then unknown=true
            elseif saved.raid==p.raid and (saved.diff==mode or p.shared) then
                -- Timed/full-solo sources require a fresh attempt, not a partial save.
                if p.fresh then return false,saved.reset end
                local eligible=encounterState(saved,boss)
                if eligible==false then return false,saved.reset end
                if eligible~=true or saved.diff~=mode then unknown=true end
            end
        end
    end
    if unknown then return nil end
    return true
end
local function savedWorldBosses()
    if not state.lockoutFresh then return nil end
    local n=call(GetNumSavedWorldBosses)
    if not number(n) or n<0 or n>100 then return nil end
    local result={complete=true,ids={}}
    for i=1,n do
        local _,id,reset=call(GetSavedWorldBossInfo,i)
        if not number(id) or not number(reset) then result.complete=false
        elseif reset>0 then result.ids[id]=reset end
    end
    return result
end
local function worldBossState(p,saves)
    if not saves then return nil end
    if saves.ids[p.worldBoss] then return false,saves.ids[p.worldBoss] end
    if saves.complete then return true end
end
local function modeLabel(mode)
    return ({[1]="Normal",[2]="Heroic",[3]="10-player",[4]="25-player",[5]="10-player Heroic",[6]="25-player Heroic",
        [14]="Normal raid",[15]="Heroic raid",[16]="Mythic raid",[23]="Mythic dungeon"})[mode] or "Exact difficulty required"
end
local function questAction(p)
    if p.rewardItem then
        local count=call(GetNumQuestLogRewards,p.quest)
        if not number(count) or count<1 or count>40 then return nil end
        local matched=false
        for i=1,count do
            local _,_,qty,_,_,item=call(GetQuestLogRewardInfo,i,p.quest)
            if number(item) and item==p.rewardItem and number(qty) and qty>0 then matched=true end
        end
        if not matched then return nil end
    end
    if not C_QuestLog or type(C_QuestLog.GetQuestObjectives)~="function" then return nil end
    local active=call(C_QuestLog.IsOnQuest,p.quest)
    if not boolean(active) or not active then return nil end
    if p.claimOnly then
        local ready=call(C_QuestLog.ReadyForTurnIn,p.quest)
        if boolean(ready) and ready then return "Claim the exact observed quest mount reward using the game's quest marker.",true end
        return nil
    end
    local objectives=call(C_QuestLog.GetQuestObjectives,p.quest)
    if not tbl(objectives) then return nil end
    for _,o in ipairs(objectives) do
        if tbl(o) and boolean(o.finished) and not o.finished and str(o.text) then
            local detail=o.text
            if number(o.numFulfilled) and number(o.numRequired) and o.numRequired>0 then
                detail=detail..string.format(" (%d/%d, %d%%)",o.numFulfilled,o.numRequired,
                    math.floor(100*math.min(1,math.max(0,o.numFulfilled/o.numRequired))))
            end
            return detail,false
        end
    end
    local ready=call(C_QuestLog.ReadyForTurnIn,p.quest)
    if boolean(ready) and ready then return "Turn in the completed quest using the game's quest marker.",true end
    return nil
end
-- Exact live reward observation. A choice group can yield only one free mount.
-- API: GetQuestLogChoiceInfo(index, questID) returns quantity and itemID;
-- never select a quest or mutate the quest log merely to query a reward.
local function freeClaimReady(p)
    if not C_QuestLog then return false end
    local active=call(C_QuestLog.IsOnQuest,p.quest)
    local ready=call(C_QuestLog.ReadyForTurnIn,p.quest)
    if not boolean(active) or not active or not boolean(ready) or not ready then return false end
    local count=call(GetNumQuestLogRewards,p.quest)
    if number(count) and count>=1 and count<=40 then
        for i=1,count do
            local _,_,qty,_,_,item=call(GetQuestLogRewardInfo,i,p.quest)
            if number(item) and item==p.rewardItem and number(qty) and qty>0 then return true end
        end
    end
    count=call(GetNumQuestLogChoices,p.quest)
    if number(count) and count>=1 and count<=40 then
        for i=1,count do
            local _,_,qty,_,usable,item=call(GetQuestLogChoiceInfo,i,p.quest)
            if number(item) and item==p.rewardItem and number(qty) and qty>0
                and boolean(usable) and usable then return true end
        end
    end
    return false
end
local function paragonObserved(p)
    if not C_Reputation then return nil end
    local active=call(C_Reputation.IsFactionParagon,p.paragonFaction)
    if not boolean(active) or not active then return nil end
    local value,threshold,quest,pending,tooLow=call(C_Reputation.GetFactionParagonInfo,p.paragonFaction)
    if not number(value) or value<0 or not number(threshold) or threshold<=0
        or not number(quest) or quest~=p.quest or not boolean(pending) or not boolean(tooLow) then return nil end
    return {pending=pending and not tooLow,low=tooLow,current=value%threshold,threshold=threshold}
end
local function milestoneProgress(p,col)
    local count=call(GetAchievementNumCriteria,p.achievement)
    if not number(count) or count~=1 then return nil end
    local _,_,complete,qty,required=call(GetAchievementCriteriaInfo,p.achievement,1)
    if not boolean(complete) or complete or not number(qty) or not number(required) or required<=0 then return nil end
    return {name=col.name,qty=qty,required=required,percent=math.floor(100*math.min(1,math.max(0,qty/required)))}
end
-- Presentation-only identities for exact retained rare sources; no eligibility changes.
-- Verified NPC IDs: Wowhead NPC records / Hellbane 10061 / rare mount guide.
Auto.rareNames={
    [32491]="Time-Lost Proto-Drake",[50062]="Aeonaxx",[50005]="Poseidus",
    [73167]="Huolon",[95053]="Deathtalon",[95056]="Doomroller",[95044]="Terrorfist",[95054]="Vengeance",
    [50990]="Nakk the Thunderer",[50981]="Luk'hok",[50992]="Gorok",[51015]="Silthide",
    [50883]="Pathrunner",[50985]="Poundfist",[81001]="Nok-Karosh",
    [127288]="Houndmaster Kerrax",[126852]="Wrangler Kravos",[126867]="Venomtail Skyfin",
    [126040]="Puscilla",[126199]="Vrax\'thul",[122958]="Blistermaw",[126912]="Skreeg the Devourer",
    [151934]="Arachnoid Harvester",[152182]="Rustfeather",[152290]="Soundless",
    [157134]="Ishak of the Four Winds",[166679]="Hopecrusher",[179684]="Malbog",[168147]="Sabriel the Bonecleaver",
    [165290]="Harika the Horrid",[168647]="Valfir the Unrelenting",[162741]="Gieger",[234845]="Sthaarbs",
    [157153]="Ha-Li",[157146]="Rotfeaster",[162147]="Corpse Eater",[157160]="Ren",[157466]="Anh-De the Loyal",
    [162586]="Tahonta",[162819]="Warbringer Mal\'Korak",[162690]="Nerissa Heartless",[195353]="Breezebiter",[193209]="Zenet Avis",
    [203625]="Karokta",[157309]="Violet Mistake",[166521]="Famu the Infinite",[179460]="Fallen Charger",
    [180160]="Reliwik the Defiant",[69841]="Zandalari Warbringer",[69842]="Zandalari Warbringer",[69769]="Zandalari Warbringer",[148790]="Frightened Kodo",
}
function Auto:FarmDisplay(p)
    if p.kind=="instance" then
        local label,boss=instanceIdentity(p)
        return "instance:"..p.instance,(p.raid and "Raid: " or "Dungeon: ")..label,label,nil,boss
    elseif p.kind=="world_boss" and p.boss then
        return "world:"..p.worldBoss,"World Boss: "..p.boss,p.boss
    elseif p.kind=="advanced_family" and p.rule=="target_pool" and p.searchNote then
        return "theater:pool","Rare: Theater of Pain champions","Theater of Pain champions","https://www.wowhead.com/item=184062"
    elseif (p.kind=="daily_rare" or p.kind=="hunt" or p.kind=="zenet" or
            (p.kind=="progress_family" and p.rule=="live_target" and p.searchNote) or
            (p.kind=="advanced_family" and p.rule=="neena" and p.dailyAttemptFlag) or
            (p.kind=="local_source" and (p.rule=="daily" or p.rule=="patrol")) or
            (p.kind=="residual_action" and p.rule=="target") or
            (p.kind=="observed_family" and (p.rule=="warfront" or p.rule=="warbringer" or p.rule=="kodo"))) then
        local npc=p.npc or p.target
        if number(npc) then
            local record=Data.catalog[p.spell]
            local label=self.rareNames[npc] or (record and ("Rare for "..record.name))
            if label then return "npc:"..npc,"Rare: "..label,label,"https://www.wowhead.com/npc="..npc end
        end
    end
end
-- Compact overview projections for concrete, retained source families.
-- Multiple reward paths at the same vendor, quest, cache or egg are one row,
-- not one opaque catalog entry per mount. Unknown source mechanics remain
-- in the internal evidence rather than being promoted to Ready.
function Auto:OverviewSource(p)
    local key,label=self:FarmDisplay(p)
    if key then return key,label end
    local record=Data.catalog[p.spell]
    if not record or p.kind=="blocked" then return nil end
    local name=record.name
    if p.kind=="craft_observed" and p.profession==2819 and p.special then
        return "protoform:forge","Protoform Synthesis"
    elseif p.kind=="observed_family" and p.rule=="salvage" then
        return "island:salvage","Island Expedition salvage"
    elseif p.kind=="vendor" and p.npc then
        return "vendor-npc:"..p.npc,"Vendor: "..name
    elseif p.kind=="zone_drop" then
        return "zonedrop:"..p.ref,"Zone drop: "..name
    elseif p.kind=="incubation" and p.egg then
        local family=({primal="Primal Egg",fel="Fel-Spotted Egg",blight="Blight-Touched Egg"})[p.eggFamily]
        return "egg:"..p.egg,family or ("Egg: "..name)
    elseif p.kind=="fishing_source" and p.group then
        return "fish:"..p.group,"Fishing: "..name
    elseif p.kind=="figurine_search" then
        return "figurine:"..p.ref,"Mysterious Camel Figurine"
    elseif p.kind=="local_source" and p.target then
        return "local:"..p.ref,(p.rule=="chest" or p.rule=="treasure") and ("Treasure: "..name) or ("Source: "..name)
    elseif p.quest then
        local title=C_QuestLog and call(C_QuestLog.GetTitleForQuestID,p.quest)
        return "quest-source:"..p.quest,"Quest: "..(str(title) and title~="" and title or name)
    elseif p.achievement then
        local id,title=call(GetAchievementInfo,p.achievement)
        return "achievement-source:"..p.achievement,"Achievement: "..(number(id) and id==p.achievement and str(title) and title or name)
    elseif p.container or p.cacheItem then
        return "cache-source:"..(p.container or p.cacheItem),"Cache: "..name
    elseif p.rewardItem and (p.zoneMap or p.points or p.maps) then
        return "path:"..p.ref,"Source: "..name
    end
end
function Auto:OverviewMap(p,player)
    if p.kind=="craft_observed" and p.profession==2819 and p.special then return 1970 end
    if p.kind=="observed_family" and p.rule=="salvage" then
        return player.faction=="Alliance" and 1161 or player.faction=="Horde" and 1165 or nil
    end
    local point=selectPoint(p.points,player)
    if point then return point[1] end
    if p.kind=="incubation" and p.eggFamily=="fel" then
        if Data.felEggSources and Data.felEggSources[player.map] then return player.map end
        return 830
    end
    if p.zoneMap then return p.zoneMap end
    if p.maps then return contains(p.maps,player.map) and player.map or p.maps[1] end
end
function Auto:OverviewMatchesCharacter(p,player)
    if p.requiredFaction and player.faction and player.faction~=p.requiredFaction then return false end
    if p.factions and #p.factions>0 and player.faction and not contains(p.factions,player.faction) then return false end
    if p.classes and player.class and not allLists(p.classes,player.class) then return false end
    if p.races and player.race and not allLists(p.races,player.race) then return false end
    if p.requiredClass and player.class and p.requiredClass~=player.class then return false end
    return true
end
function Auto:SourceSearch(name)
    if not str(name) or name=="" then return nil end
    return "https://www.wowhead.com/search?q="..name:gsub("([^%w%-_%.~])",function(c) return string.format("%%%02X",string.byte(c)) end)
end
-- Only interchangeable search locations for the admitted action, never
-- sequential objectives, faction entrances, rotating vendors or future stages.
local function spawnPointValid(q)
    return tbl(q) and number(q[1]) and q[1]>0 and q[1]%1==0
        and number(q[2]) and q[2]>=0 and q[2]<=100 and number(q[3]) and q[3]>=0 and q[3]<=100
end
local function sameSpawn(a,b)
    return spawnPointValid(a) and spawnPointValid(b) and a[1]==b[1] and a[2]==b[2] and a[3]==b[3]
end
function Auto:RecordSpawnLocations(a,p,key,point)
    if not spawnPointValid(point) then return end
    local points,across,rare
    if p.kind=="zone_drop" and key=="zonedrop:"..p.ref then points=p.points
    elseif p.kind=="incubation" and p.eggFamily=="blight" and key=="eggfarm:"..p.egg then points=p.points
    elseif p.kind=="hunt" and key:match("^hunt:") then points=p.points;rare=true
    elseif p.kind=="daily_rare" and key:match("^rare:") then points=p.points;rare=true
    elseif p.kind=="observed_family" and key==p.rule..":"..tostring(p.npc) and
        (p.rule=="kodo" or p.rule=="warbringer" or p.rule=="warfront") then
        points=p.points;rare=true
    elseif p.kind=="local_source" and key=="localsource:"..p.ref and
        (p.rule=="daily" or p.rule=="patrol" or p.rule=="chest" or (p.rule=="material" and p.target==64403)) then
        points=p.points;rare=p.rule~="chest"
    elseif p.kind=="residual_action" and ((p.rule=="fabious" and key=="fabious:photo")
        or (p.rule=="target" and key:match("^remainingrare:"))) then points=p.points;rare=true
    elseif (p.searchNote or (p.rule=="neena" and p.dailyAttemptFlag)) and (key:match("^remainingrare:") or key=="theater:pool") then points=p.points;rare=true
    elseif p.kind=="figurine_search" and key=="figurine:"..p.ref then points=p.points
    elseif p.kind=="interaction" then
        if p.interaction=="voidtalon" and key=="interaction:"..p.ref..":portal" then points=p.points;across=true
        elseif p.interaction=="quickhoof" and key=="interaction:"..p.ref..":feed" then points=p.points;rare=true
        elseif (p.interaction=="mail_original" or p.interaction=="mail_revisited") and key=="interaction:"..p.ref..":mail" then points=p.points end
    elseif p.kind=="advanced_family" and p.rule=="phase_orbs" and key:match("^phase:orbs:") then points=p.points
    elseif key:match("^seething:orb:") then points=Data.seethingOrbPoints end
    -- A rare visit has one approach, including sources with a single point.
    -- During rebuilds retain its already selected recorded destination even
    -- when the player moves onto another eligible map. Never enroll it in a sweep.
    if rare then
        if sameSpawn(a.point,point) then
            a.rareApproach=true
            local visit=state.rareVisit
            local fixed=visit and visit.key==a.key and visit.point
            local representative
            if tbl(points) then
                for _,q in ipairs(points) do
                    if fixed and sameSpawn(q,fixed) then representative=q;break end
                    if not representative and spawnPointValid(q) and q[1]==point[1] then representative=q end
                end
            end
            if representative then a.point=representative;a.map=representative[1] end
        end
        return
    end
    if not tbl(points) or #points<2 then return end
    local matched=false
    for _,q in ipairs(points) do if sameSpawn(q,point) then matched=true;break end end
    if not matched then return end
    a.spawnPoints=a.spawnPoints or {}
    for _,q in ipairs(points) do
        if spawnPointValid(q) and (across or q[1]==point[1]) then
            local duplicate=false
            for _,existing in ipairs(a.spawnPoints) do if sameSpawn(existing,q) then duplicate=true;break end end
            if not duplicate then a.spawnPoints[#a.spawnPoints+1]={q[1],q[2],q[3]} end
        end
    end
end
local function add(actions,byKey,p,col,key,priority,title,detail,point,extra)
    local a=byKey[key]
    if not a then
        a={key=key,priority=priority,title=title,detail=detail,point=point,map=point and point[1] or nil,
            exp=p.exp,rewards={},rewardSet={},sourceRefs={}}
        if extra then for k,v in pairs(extra) do a[k]=v end end
        local farm,display,name,url=Auto:FarmDisplay(p)
        -- Actual farm/visit identities stay separate from earlier quest or bag
        -- preparation steps. Never label "learn owned mount" as a rare kill.
        local directFarm=key:match("^instance:") or key:match("^world:") or key:match("^rare:")
            or key:match("^hunt:") or key:match("^localsource:") or key:match("^zenet:")
            or key:match("^remainingrare:") or key=="theater:pool" or key:match("^warfront:") or key:match("^warbringer:") or key:match("^kodo:")
        if not directFarm then farm,display,name,url=nil,nil,nil,nil end
        local overviewKey,overviewLabel
        if key:match("^vendor:") or key:match("^buy:") or key:match("^zonedrop:")
            or key:match("^fish:") or key:match("^eggfarm:") or key:match("^felrare:")
            or key:match("^figurine:") or key:match("^localsource:") or key=="protoform:forge" or key=="island:salvage" then
            overviewKey,overviewLabel=Auto:OverviewSource(p)
        end
        a.displayKey=farm or overviewKey or key;a.displayName=name or title
        a.displayRowName=display or overviewLabel or title
        -- Repeatable farms link to the loot item, not the generic action label.
        if p.kind=="zone_drop" and key=="zonedrop:"..p.ref and number(p.rewardItem) then
            url="https://www.wowhead.com/item="..p.rewardItem.."#comments"
        elseif p.kind=="incubation" and p.eggFamily=="blight" and key=="eggfarm:"..p.egg and number(p.egg) then
            url="https://www.wowhead.com/item="..p.egg.."#comments"
        end
        a.sourceURL=url or (key=="protoform:forge" and "https://www.wowhead.com/npc=181135")
            or (key=="island:salvage" and ("https://www.wowhead.com/npc="..(title=="Captain Nightrunner" and "161091" or "161067"))) or Auto:SourceSearch(name or title)
        if a.rarePool and number(a.rareNPC) and str(a.rareName) then
            a.displayKey="npc:"..a.rareNPC
            a.displayName=a.rareName;a.displayRowName="Rare: "..a.rareName
            a.sourceURL="https://www.wowhead.com/npc="..a.rareNPC
        end
        actions[#actions+1]=a;byKey[key]=a
    end
    Auto:RecordSpawnLocations(a,p,key,point)
    if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Record(a,p,key,Auto.rareNames) end
    if a.farmRare and spawnPointValid(a.point) then a.rareApproach=true end
    a.sourceRefs[p.ref]=true
    if not a.rewardSet[p.spell] then
        a.rewardSet[p.spell]=true
        a.rewards[#a.rewards+1]={spell=p.spell,name=col.name,id=Data.catalog[p.spell].id}
    end
    return a
end
-- Retained source-specific solo mechanics. An item or quest gate is not
-- proof of a current spawn, phase, or mount loot entitlement.
local function interactionAction(p,player,point)
    local rule=p.interaction
    local inZone=point and point[1]==player.map
    local held=p.ownedItem and amount(player,"i",p.ownedItem)
    local missing
    if p.ownedItem then
        if not number(held) or held<0 then return nil,"Current prerequisite bag count unavailable." end
        missing=held==0
    end
    if rule=="alunira" then
        if missing then
            local shards=amount(player,"i",p.material)
            if not number(shards) or shards<0 then return nil,"Crackling Shard count unavailable." end
            if shards>=10 then
                return {key="combine",priority=2,title="Combine ten Crackling Shards",
                    detail="Ten or more exact Crackling Shards are in your bags. Manually combine ten into a Storm Vessel; reevaluate inventory before routing to Alunira.",costs={{"i",p.material,10}}}
            end
            if not player.legacy then return nil,"Solo combat eligibility not established.",true end
            return {key="shards",priority=5,title="Farm Crackling Shards",
                detail=string.format("%d/10 owned; %d more needed. Kill eligible Isle of Dorn mobs independently; no fixed farm pin or drop rate is established.",shards,10-shards),map=p.zoneMap}
        elseif player.legacy and point then
            return {key="vessel",priority=3,title="Use owned Storm Vessel",
                detail="Travel to the recorded Alunira peak. Confirm the actual spawn, use your own vessel to remove its shield and defeat it solo if eligible. Current loot scope remains unverified.",point=point,costs={{"i",p.ownedItem,1}}}
        end
    elseif rule=="gulper" then
        if not player.legacy then return nil,"Solo combat eligibility not established.",true end
        if missing then
            if Auto:CanApproachOutdoor(player,p.zoneMap) then
                return {key="mushroom",priority=5,title="Find Unusually Large Mushroom",
                    detail=Auto:ApproachNote(player,p.zoneMap).."Farm eligible Ardenweald mobs. Mushroom drops are not guaranteed and current daily loot eligibility is unresolved; do not repeatedly farm after an observed defeat.",map=p.zoneMap}
            end
            return nil,"Obtain an Unusually Large Mushroom from eligible Ardenweald mobs first; current access and daily loot eligibility are unverified.",true
        end
        return {key="plant",priority=0,title="Plant owned Unusually Large Mushroom",
            detail="Time-sensitive summon item in bags. Reach Damp Loam, plant manually before the item expires, and defeat your eligible Humon'gozz summon. Check actual spawn and loot.",point=point,limited=true,costs={{"i",p.ownedItem,1}}}
    elseif rule=="quickhoof" then
        if missing then return nil,"One Seaside Leafy Greens Mix is required. Current seller/price is not verified; no purchase is recommended.",true end
        return {key="feed",priority=5,title="Find and feed Elusive Quickhoof",
            detail="One exact feed item is in your bags. Search recorded Vol'dun candidates; feed the actual NPC, not a kill. Spawn and phase are not guaranteed.",point=point,costs={{"i",p.ownedItem,1}}}
    elseif rule=="sundancer" then
        if missing then return nil,"Own a Skystrider Glider first; current acquisition cost is unverified.",true end
        if not player.legacy then return nil,"Solo encounter capability not established.",true end
        return {key="blessing",priority=3,title="Obtain Sundancer blessing",
            detail="Carry the owned Skystrider Glider to the Ancient Memorial. Check Sunrider's Blessing, then glide onto Sundancer and complete the actual challenge before the blessing expires. No ordinary-kill guarantee.",point=point,costs={{"i",p.ownedItem,1}}}
    elseif rule=="hirukon" then
        if missing then return nil,"Aurelid Lure is not in bags; component/quest chain and acquisition cost are still unresolved.",true end
        if not player.legacy then return nil,"Solo encounter capability not established.",true end
        return {key="lure",priority=3,title="Use owned Aurelid Lure",
            detail="Reach the recorded Zereth Mortis pool, use your own lure and fish the spawned cluster. Defeat the eligible summon independently; actual loot/reset entitlement must be checked.",point=point,costs={{"i",p.ownedItem,1}}}
    elseif rule=="voidtalon" then
        if point and (inZone or player.legacy) then return {key="portal",priority=7,title="Search Edge of Reality portal",
            detail=Auto:ApproachNote(player,point[1]).."Search the recorded Draenor portal candidate. Enter the actual Edge of Reality portal and loot the egg if accessible; no kill, fixed spawn timer, or guaranteed portal.",point=point} end
        return nil,"Recorded Draenor portal candidate or legacy access eligibility not established."
    elseif rule=="mail_original" or rule=="mail_revisited" then
        if inZone and player.legacy then
            return {key="mail",priority=5,title="Search current vision mailboxes",
                detail="Already inside the exact recorded vision map. Click actual mailboxes, defeat a spawned Mail Muncher if solo-eligible and loot it. Do not infer daily lockout or recommend another entry cost.",point=point}
        end
        return nil,"Exact original/revisited vision map and solo combat eligibility are not observed."
    elseif rule=="gormtamer" then
        if point and player.legacy then
            return {key="spawn",priority=5,title="Trigger Gormtamer Tizo",
                detail=Auto:ApproachNote(player,point[1]).."Kill nearby Bristlecone Terrors and Deranged Guardians until the Chompy/Tizo sequence spawns. Check actual loot eligibility; no guaranteed drop or reset assumption.",point=point}
        end
        return nil,"Recorded Ardenweald destination or solo combat eligibility is not established."
    elseif rule=="wrathsteed" then
        if player.class~=9 then return nil,"Warlock-specific source.",true end
        local completed=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.quest)
        if not boolean(completed) or not completed then return nil,"Required Wrathsteed of Xoroth quest completion not observed.",true end
        if player.legacy and point then return {key="rare",priority=5,title="Check Lord Hel'Nurath",
            detail="Warlock and exact prerequisite quest are confirmed. Find the actual Broken Shore rare and defeat it solo if loot-eligible. Reward chance and daily scope are not assumed.",point=point} end
    end
    return nil,"Current solo source eligibility is not established."
end
-- Traverse actual child achievements only when the client's typed asset ID
-- proves the edge. Never infer a feasible solo route from a missing criterion.
local function achievementObserved(id)
    local returned,name,_,complete=call(GetAchievementInfo,id)
    if not number(returned) or returned~=id or not str(name) or not boolean(complete) then return nil end
    if complete then return name.." — complete; check actual reward entitlement",nil,nil,nil,1 end
    local missing,seen,leaves,children={},{},{},{}
    local readyQuest
    local budget,unknown,done,total,observed=240,false,0,0,0
    local function walk(aid,depth)
        if depth>6 or budget<=0 or seen[aid] then unknown=true;return end
        seen[aid]=true
        local live,_,_,finished=call(GetAchievementInfo,aid)
        if not number(live) or live~=aid or not boolean(finished) then unknown=true;return end
        if finished then return end
        local n=call(GetAchievementNumCriteria,aid)
        if not number(n) or n<1 or n>200 then unknown=true;return end
        for i=1,n do
            budget=budget-1
            if budget<0 then unknown=true;return end
            local desc,kind,completed,qty,required,_,_,asset=call(GetAchievementCriteriaInfo,aid,i)
            if depth==0 then
                total=total+1
                if boolean(completed) and completed then done=done+1;observed=observed+1
                elseif boolean(completed) and number(qty) and number(required) and qty>=0 and required>0 then
                    observed=observed+math.min(1,qty/required)
                end
            end
            if not boolean(completed) then unknown=true
            elseif not completed then
                if number(kind) and kind==8 and number(asset) and asset>0 then
                    if asset~=id then children[asset]=true end
                    walk(asset,depth+1)
                elseif str(desc) then
                    leaves[#leaves+1]={name=desc,achievement=aid,kind=number(kind) and kind or nil,asset=number(asset) and asset or nil}
                    if not readyQuest and number(kind) and kind==27 and number(asset) and asset>0 and C_QuestLog then
                        local active=call(C_QuestLog.IsOnQuest,asset)
                        local ready=call(C_QuestLog.ReadyForTurnIn,asset)
                        if boolean(active) and active and boolean(ready) and ready then readyQuest=asset end
                    end
                    if number(qty) and number(required) and required>0 then
                        desc=desc..string.format(" (%d/%d)",qty,required)
                    end
                    missing[#missing+1]=desc
                else unknown=true end
            end
        end
    end
    walk(id,0)
    local summary=string.format("%s — %d/%d observed top-level criteria complete",name,done,total)
    if #missing>0 then
        local shown={}
        for i=1,math.min(8,#missing) do shown[i]=missing[i] end
        summary=summary.."; missing: "..table.concat(shown,"; ")
        if #missing>#shown then summary=summary..string.format("; +%d more observed missing",#missing-#shown) end
    end
    if unknown then summary=summary.."; additional criterion data unresolved" end
    return summary,readyQuest,leaves,children,not unknown and total>0 and observed/total or nil
end
local function achievementSnapshot(cache,id)
    if cache[id]==nil then
        local summary,readyQuest,leaves,children,progress=achievementObserved(id)
        cache[id]={summary=summary,readyQuest=readyQuest,leaves=leaves or {},children=children or {},routeProgress=progress}
    end
    return cache[id]
end
-- Observe actual character quest state; predecessor literals are not a
-- reconstructed full chain. Multi-predecessor requirements are not assumed OR.
local function recruitmentAction(p,player,point)
    if not player.level or player.level<p.minLevel then
        return nil,"Required character level "..p.minLevel.." not observed.",true
    end
    if p.requiredClass and player.class~=p.requiredClass then
        return nil,"Requires the matching class character.",true
    end
    if p.requiredFaction and player.faction~=p.requiredFaction then
        return nil,"Requires the matching faction character.",true
    end
    if not C_QuestLog then return nil,"Quest state unavailable." end
    local done=call(C_QuestLog.IsQuestFlaggedCompleted,p.quest)
    if not boolean(done) then return nil,"Final quest completion state unavailable." end
    if done then return nil,"Final quest is flagged complete but mount collection is not observed; reconcile reward rather than repeat the chain." end
    local active=call(C_QuestLog.IsOnQuest,p.quest)
    if not boolean(active) then return nil,"Final quest activity unavailable." end
    if active then
        local detail,ready=questAction({quest=p.quest})
        if detail then return {key="recruit:"..p.quest,priority=ready and 1 or 4,
            title=ready and "Turn in final mount quest" or "Continue final mount quest",
            detail=detail.." Exact final source quest observed; use its native quest objective marker."} end
        return nil,"Final quest active but objective or turn-in state unavailable."
    end
    local allDone=true
    for _,id in ipairs(p.previous) do
        local prevActive=call(C_QuestLog.IsOnQuest,id)
        local prevDone=call(C_QuestLog.IsQuestFlaggedCompleted,id)
        if not boolean(prevActive) or not boolean(prevDone) then
            return nil,"Exact predecessor quest state unavailable."
        end
        if prevActive and not prevDone then
            local detail,ready=questAction({quest=id})
            if detail then return {key="recruit:"..id,priority=ready and 2 or 5,
                title=ready and "Turn in mount prerequisite" or "Continue mount prerequisite",
                detail=detail.." Exact immediate predecessor of the mount quest; follow its native quest marker."} end
            return nil,"Immediate predecessor active but objective or turn-in state unavailable."
        end
        if not prevDone then allDone=false end
    end
    if allDone and point and p.npc then
        return {key="recruit-start:"..p.quest,priority=5,title="Check final mount quest giver",
            detail="All recorded immediate predecessors are flagged complete. Check the actual quest giver at the recorded coordinate; earlier campaign/phase requirements and current offer are not inferred.",point=point}
    end
    if allDone then return nil,"Recorded predecessors complete; exact final quest giver waypoint unavailable.",true end
    return nil,"Earlier recruitment or class campaign progression required. Exact earlier quest sequence is not established.",true
end
-- Earned exchanges only. Exact live costs must match the retained exchange;
-- one current recommendation per shared item budget, no PvP farming.
local function earnedExchange(p,player,offers)
    if player.faction~=p.requiredFaction then return nil,"Matching faction required." end
    local held=amount(player,"i",p.resource)
    if not number(held) or held<0 then return nil,"Earned exchange item count unavailable." end
    if held<p.quantity then return nil,"Insufficient already-earned exchange items; group PvP acquisition excluded." end
    if p.gold>0 and (not player.money or player.money<p.gold or p.gold>GOLD_CAP) then return nil,"Exchange gold requirement not satisfied." end
    if offers and offers.npc==p.npc then
        local offer=offers.items[p.item]
        if offer and offer.gold==p.gold and #offer.costs==2 then
            local c=offer.costs[2]
            if c[1]=="i" and c[2]==p.resource and c[3]==p.quantity then return true end
        end
        return nil,"Exact currently purchasable vendor offer/cost not observed."
    end
    return false
end
local function stagedReward(p,player)
    if not player.level or player.level<p.minLevel then return nil,"Required character level not observed.",true end
    if p.requiredFaction and player.faction~=p.requiredFaction then return nil,"Matching faction required.",true end
    if p.allowedClasses and not contains(p.allowedClasses,player.class) then return nil,"Matching class required.",true end
    if p.rewardItem then
        local held=amount(player,"i",p.rewardItem)
        if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
        if held>0 then
            local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
            if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",
                detail="Exact usable mount item in bags. Learn manually; confirm collection."} end
            return nil,"Exact mount item already in bags; usability not confirmed."
        end
    end
    if not C_QuestLog then return nil,"Quest state unavailable." end
    local done=call(C_QuestLog.IsQuestFlaggedCompleted,p.quest)
    if not boolean(done) then return nil,"Final quest completion unavailable." end
    if done then return nil,"Final quest completed but mount not observed; reconcile reward rather than refarm." end
    local active=call(C_QuestLog.IsOnQuest,p.quest)
    if not boolean(active) then return nil,"Final quest activity unavailable." end
    if p.quest==85811 and p.rewardItem==232639 then return Auto:ThrayirRoute(p,player,active) end
    if active then
        local detail,ready=questAction({quest=p.quest,rewardItem=p.rewardItem,claimOnly=p.claimOnly})
        if detail then return {key="staged:"..p.quest,priority=ready and 1 or 4,
            title=ready and "Claim observed mount quest reward" or "Continue active mount quest",
            detail=detail.." Exact source quest and reward where item-defined; follow native quest marker. Earlier unlocks and combat feasibility are not inferred."} end
        return nil,"Final quest active, but exact reward and actionable objective/turn-in not confirmed."
    end
    if p.progressPrevious then
        for _,id in ipairs(p.previous or {}) do
            local activePrev=call(C_QuestLog.IsOnQuest,id)
            local donePrev=call(C_QuestLog.IsQuestFlaggedCompleted,id)
            if boolean(activePrev) and activePrev and boolean(donePrev) and not donePrev then
                local detail,ready=questAction({quest=id})
                if detail then return {key="staged:"..id,priority=ready and 2 or 5,
                    title=ready and "Turn in mount prerequisite" or "Continue active mount prerequisite",
                    detail=detail.." Recorded immediate solo prerequisite; use native quest marker."} end
            end
        end
    end
    if p.starterItem then
        if p.requiredCovenant then
            local covenant=C_Covenants and call(C_Covenants.GetActiveCovenantID)
            if not number(covenant) or covenant~=p.requiredCovenant then return nil,"Required active covenant not observed for quest starter.",true end
        end
        local starter=amount(player,"i",p.starterItem)
        local usable=C_Item and call(C_Item.IsUsableItem,p.starterItem)
        if number(starter) and starter>0 and boolean(usable) and usable then
            return {key="starter:"..p.starterItem,priority=2,title="Check owned quest starter",
                detail="Exact usable quest starter is in bags. Manually inspect and accept the actual mount quest if eligible; no rare refarm."}
        end
    end
    return nil,"Earlier prerequisites, current phase or exact final quest availability not established.",true
end
-- Source-local routes with observed prerequisites, distinct from proven
-- loot entitlement. Candidate tracking flags are advisory, never exact locks.
-- Explicit loot classes are separate from ordinary visit/reputation flags.
-- An inaccessible/missing native flag is unknown, never unused entitlement.
function Auto:RareLootState(reset,flag)
    if reset=="repeatable" then return true end
    if reset~="daily" and reset~="event_daily" and reset~="cycle" then return nil end
    if not number(flag) or not C_QuestLog then return nil end
    local done=call(C_QuestLog.IsQuestFlaggedCompleted,flag)
    if not boolean(done) then return nil end
    return not done
end

local function localSource(p,player,point)
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item in bags; learn manually and verify collection."} end
        return nil,"Exact mount item held; usability not confirmed."
    end
    if not point or not Auto:CanApproachOutdoor(player,p.zoneMap) then
        return nil,"Exact source-zone access or supported legacy outdoor approach required."
    end
    if p.phaseQuest then
        local active=C_TaskQuest and call(C_TaskQuest.IsActive,p.phaseQuest)
        if not boolean(active) or not active then return nil,"Exact assault activity not observed; do not infer phase from zone alone.",true end
    end
    if p.flying and player.map==p.zoneMap then
        local fly=call(IsFlyableArea)
        if not boolean(fly) or not fly then return nil,"Current flight area eligibility not confirmed.",true end
    end
    if p.achievement then
        local id,_,_,complete=call(GetAchievementInfo,p.achievement)
        if not number(id) or id~=p.achievement or not boolean(complete) or not complete then return nil,"Exact prerequisite achievement incomplete or unavailable.",true end
    end
    for _,id in ipairs(p.previous or {}) do
        local complete=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,id)
        if not boolean(complete) or not complete then return nil,"Exact prerequisite quest not observed complete.",true end
    end
    if p.rule=="daily" then
        local eligible=Auto:RareLootState("daily",p.flag)
        if eligible==nil then return nil,"Daily mount loot flag unavailable." end
        if not eligible then return nil,"Daily mount loot already attempted; wait for native reset.",false,true end
    elseif p.flag then
        local used=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
        if not boolean(used) then return nil,"Source tracking flag unavailable." end
        if used then
            return nil,"Source tracking flag currently complete; defer this visit and reevaluate on quest/reset change. Mount-specific loot scope is not proven."
        end
    end
    if p.rule=="daily" or p.rule=="patrol" or p.rule=="maze" or p.rule=="material" or p.rule=="feed" then
        if not player.legacy then return nil,"Solo combat/source eligibility not established.",true end
    end
    local missing={}
    local feedHeld
    for _,c in ipairs(p.materials or {}) do
        local count=amount(player,"i",c[1])
        if not number(count) or count<0 then return nil,"Required material count unavailable." end
        if p.rule=="feed" then feedHeld=count end
        if count<c[2] then missing[#missing+1]=string.format("Item %d: %d/%d",c[1],count,c[2]) end
    end
    if #missing>0 and not (p.rule=="feed" and feedHeld and feedHeld>0) then
        if p.farm then return {key="localfarm:"..p.ref,priority=6,title="Gather source materials",
            detail=Auto:ApproachNote(player,p.zoneMap)..table.concat(missing,", ")..". "..p.farm,map=p.zoneMap} end
        return nil,"Missing material prerequisites: "..table.concat(missing,", "),true
    end
    local detail=Auto:ApproachNote(player,p.zoneMap)..p.detail
    if p.flying and player.map~=p.zoneMap then detail=detail.." Confirm flight access in the source zone before attempting." end
    if p.rule=="feed" then detail=string.format("%d currently held. ",feedHeld or 0)..detail end
    if p.rule=="daily" then detail=detail.." Daily mount loot flag is unused." elseif p.flag then detail=detail.." Tracking flag currently incomplete; verify actual loot entitlement." end
    local costs
    if p.rule=="feed" and feedHeld and feedHeld>0 and #p.materials==1 then
        costs={{"i",p.materials[1][1],1}}
    elseif p.consume then
        costs=p.consume
    end
    return {key="localsource:"..p.ref,priority=(p.rule=="daily" and 4 or (p.rule=="patrol" and 7 or 3)),
        title=p.rule=="daily" and "Check daily rare" or (p.rule=="maze" and "Follow ordered maze" or (p.rule=="feed" and "Turn in owned materials" or "Check source interaction")),
        detail=detail,point=point,costs=costs,
        verified=(p.rule=="daily" or p.rule=="patrol") and (not p.flying or player.map==p.zoneMap)}
end
-- Read-only profession snapshot: only the player's currently loaded recipe
-- list, never linked/guild recipes or automatic UI/crafting actions.
local function observedCrafts()
    local api=C_TradeSkillUI
    if not api then return nil end
    local ready=call(api.IsTradeSkillReady)
    local linked=call(api.IsTradeSkillLinked)
    local guild=call(api.IsTradeSkillGuild)
    if not boolean(ready) or not ready or not boolean(linked) or linked or not boolean(guild) or guild then return nil end
    local wanted={}
    for _,p in ipairs(Data.paths) do if p.kind=="craft_observed" or (p.kind=="advanced_family" and p.rule=="covenant_craft") then wanted[p.rewardItem]=true end end
    local ids=call(api.GetAllRecipeIDs)
    if not tbl(ids) or #ids<1 or #ids>2000 then return nil end
    local found={}
    for _,id in ipairs(ids) do
        if number(id) then
            local link=call(api.GetRecipeItemLink,id)
            local item=str(link) and tonumber(link:match("|Hitem:(%d+)"))
            if item and wanted[item] then
                local info=call(api.GetRecipeInfo,id)
                local schematic=call(api.GetRecipeSchematic,id,false)
                if tbl(info) and number(info.recipeID) and info.recipeID==id and tbl(schematic)
                    and number(schematic.recipeID) and schematic.recipeID==id
                    and number(schematic.outputItemID) and schematic.outputItemID==item then
                    if found[item] then found[item]=false else found[item]={id=id,info=info,schematic=schematic} end
                end
            end
        end
    end
    return found
end
local function craftMaterialState(player,obs)
    local s=obs.schematic
    if not number(s.recipeType) or s.recipeType~=1 or not boolean(s.isRecraft) or s.isRecraft
        or not number(s.quantityMin) or s.quantityMin~=1 or not number(s.quantityMax) or s.quantityMax~=1
        or not tbl(s.reagentSlotSchematics) or #s.reagentSlotSchematics<1 or #s.reagentSlotSchematics>30 then return nil end
    local needed={}
    for _,slot in ipairs(s.reagentSlotSchematics) do
        if not tbl(slot) or not number(slot.reagentType) or not boolean(slot.required)
            or not number(slot.quantityRequired) then return nil end
        if slot.required or slot.reagentType==1 then
            if slot.reagentType~=1 or slot.quantityRequired<=0 or not tbl(slot.reagents)
                or #slot.reagents~=1 or not tbl(slot.reagents[1]) then return nil end
            if slot.variableQuantities~=nil and (not tbl(slot.variableQuantities) or #slot.variableQuantities>0) then return nil end
            local reagent=slot.reagents[1]
            local kind,id
            if number(reagent.itemID) and reagent.itemID>0 and reagent.currencyID==nil then kind,id="i",reagent.itemID
            elseif number(reagent.currencyID) and reagent.currencyID>0 and reagent.itemID==nil then kind,id="c",reagent.currencyID
            else return nil end
            local key=kind..":"..id
            needed[key]=(needed[key] or 0)+slot.quantityRequired
        end
    end
    local missing,costs={},{}
    if not next(needed) then return nil end
    for key,qty in pairs(needed) do
        local kind,id=key:match("^([ic]):(%d+)$")
        costs[#costs+1]={kind,tonumber(id),qty}
        local count=amount(player,kind,tonumber(id))
        if not number(count) or count<0 then return nil end
        if count<qty then missing[#missing+1]=string.format("%s %s: %d/%d",kind=="i" and "Item" or "Currency",id,count,qty) end
    end
    table.sort(missing)
    return #missing==0,table.concat(missing,", "),costs
end
local function fishingKnown()
    local _,_,_,index=call(GetProfessions)
    if not number(index) then return false end
    local _,_,skill,_,_,_,line=call(GetProfessionInfo,index)
    return number(line) and line==356 and number(skill) and skill>0
end
local function sourceMap(p,map)
    if contains(p.maps,map) then return true end
    if not p.ancestor then return false end
    for _=1,8 do
        local info=C_Map and call(C_Map.GetMapInfo,map)
        if not tbl(info) or not number(info.parentMapID) or info.parentMapID<=0 or info.parentMapID==map then return false end
        map=info.parentMapID
        if contains(p.maps,map) then return true end
    end
    return false
end
local function inventorySource(p,player,crafts)
    if p.requiredFaction and player.faction~=p.requiredFaction then return nil,"Matching faction required.",true end
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item in bags; learn manually and confirm collection."} end
        return nil,"Mount item already held; usability not confirmed."
    end
    if p.kind=="craft_observed" then
        local obs=crafts and crafts[p.rewardItem]
        if not obs or (p.recipe and p.recipe~=obs.id) then
            if p.profession==2819 and p.special and player.legacy then
                local unlocked=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,65427)
                if not boolean(unlocked) then return nil,"Mount forge unlock flag unavailable.",true end
                local detail=unlocked
                    and "Open the Servitor Interface in the Protoform Repository. Inspect actual learned mount schematics and materials; no craft or purchase assumed."
                    or "Check actual access to Zereth Mortis and the Cypher Console. Research Sopranian Understanding, then follow Finding Tahli through A New Architect if still required. No recipe entitlement assumed."
                return {key="protoform:forge",priority=7,title="Protoform Synthesis",detail=detail,point=unlocked and {1970,68.5,30.1} or nil,map=1970}
            end
            return nil,"Open your own appropriate crafting profession/forge; exact learned output recipe not observed.",true
        end
        local info=obs.info
        if not boolean(info.learned) or not info.learned then return nil,"Exact recipe/schematic not learned.",true end
        local all,missing,costs=craftMaterialState(player,obs)
        if all==nil then return nil,"Exact fixed material bill unavailable or variable/quality slot unresolved." end
        if not all then return nil,"Missing live recipe materials: "..missing..". Source/price must be verified before acquisition.",true end
        if not boolean(info.disabled) or info.disabled or not boolean(info.craftable) or not info.craftable then
            return nil,"Recipe materials held but actual craft availability/cooldown not confirmed."
        end
        return {key="craft:"..obs.id,priority=2,title="Check self-craft with owned materials",
            detail="Exact learned recipe, output item and all fixed required materials observed in current own recipe context. Check native craft availability and manually craft one; no new gold purchase proposed, past cost unknown.",costs=costs}
    elseif p.kind=="component_combine" then
        local costs={}
        for _,c in ipairs(p.materials) do
            costs[#costs+1]={"i",c[1],c[2]}
            local count=amount(player,"i",c[1])
            if not number(count) or count<c[2] then return nil,"Both exact physical components required; missing or unknown item "..c[1]..". No market purchase proposed.",true end
        end
        local usable=C_Item and call(C_Item.IsUsableItem,p.materials[1][1])
        if boolean(usable) and usable then return {key="combine:"..p.rewardItem,priority=2,title="Combine owned mount components",
            detail="Exact engine and chassis held. Inspect and manually combine the components; no additional purchase proposed.",costs=costs} end
        return nil,"Both components held; actual combine usability unavailable."
    elseif p.kind=="owned_cache" then
        local count=amount(player,"i",p.container)
        if not number(count) or count<0 then return nil,"Exact source cache count unavailable." end
        if count>0 then return {key="ownedcache:"..p.container,priority=3,title="Open owned source cache",detail="Exact source reward cache held; open manually. Random mount reward, not guaranteed."} end
        return nil,"Exact source cache not held. Full source activity and reward eligibility remain unresolved.",true
    elseif p.kind=="fishing_source" then
        if p.egg then
            local egg=amount(player,"i",p.egg)
            if not number(egg) or egg<0 then return nil,"Exact incubation item count unavailable." end
            if egg>0 then return nil,"Nether-Warped Egg held; wait for actual seven-day incubation outcome, do not refarm.",true end
        end
        if not fishingKnown() then return nil,"Known fishing skill required.",true end
        local current=sourceMap(p,player.map)
        local destination=current and player.map or (p.maps and p.maps[1])
        if not number(destination) then return nil,"Recorded fishing region unavailable.",true end
        if p.summon then
            if not current then return nil,"Actual own garrison source region required for summon fish.",true end
            local count=amount(player,"i",p.summon)
            local usable=C_Item and call(C_Item.IsUsableItem,p.summon)
            if not number(count) or count<1 or not boolean(usable) or not usable or not player.legacy then
                return nil,"Own usable faction summon fish and legacy solo eligibility required; level 3 fishing shack/unlock not inferred.",true
            end
        end
        return {key="fish:"..p.group,priority=p.summon and 4 or 7,title=p.summon and "Use owned garrison summon fish" or "Fish eligible source",
            detail=Auto:ApproachNote(player,destination)..p.detail.." Check actual eligible pool/loot; no assumed rate or reset.",map=destination,
            verified=not p.summon and not p.egg,costs=p.summon and {{"i",p.summon,1}} or nil}
    end
end
-- Exact retained exchanges; a remote affordability check never implies
-- current stock. Interaction rewards are not merchant offers.
local function gatedExchange(p,player,offers,point)
    if p.requiredFaction and player.faction~=p.requiredFaction then return nil,"Matching faction required.",true end
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item in bags; learn manually and verify collection."} end
        return nil,"Exact mount item held; usability not confirmed."
    end
    for _,req in ipairs(p.reps or {}) do
        local rep=reputation(player,req[1],req[2])
        if not rep.known or not rep.met then return nil,"Required reputation: "..(rep.label or tostring(req[1]).." / "..req[2]).."; verify actual eligible progression.",true end
    end
    for _,id in ipairs(p.previous or {}) do
        local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,id)
        if not boolean(done) or not done then return nil,"Required unlock quest "..id.." not observed complete.",true end
    end
    if p.flag then
        local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
        if not boolean(done) or done then return nil,"Source quest state unavailable or already completed; reconcile actual reward." end
    end
    local affordable=costState(player,p.costs)
    if affordable~=true then
        local deficit={}
        for _,c in ipairs(p.costs) do
            local have=c[1]=="g" and player.money or amount(player,c[1],c[2])
            local required=c[1]=="g" and c[2] or c[3]
            if number(have) and have<required then deficit[#deficit+1]=string.format("%s %d/%d",c[1]=="g" and "Copper" or tostring(c[2]),have,required) end
        end
        return nil,"Required cost not confirmed affordable. "..table.concat(deficit,", "),true
    end
    if not p.interaction and offers and offers.npc==p.npc then
        local offer=offers.items[p.rewardItem]
        if offer then return {key="gatedbuy:"..p.rewardItem,priority=1,title="Purchase verified offer",detail="Exact live mount offer is affordable. Buy manually; reevaluate shared balance.",point=point,verified=true,costs=offer.costs} end
        return nil,"Actual purchasable mount offer not observed."
    end
    if not point then return nil,"Exact exchange waypoint unavailable." end
    return {key="gatedvisit:"..p.rewardItem,priority=2,title=p.interaction and "Check material exchange" or "Check reputation vendor",
        detail="Recorded costs and prerequisites satisfied. Confirm actual reward and cost before manually exchanging; no guaranteed stock or interaction.",point=point,costs=p.costs}
end
local function earnedAssault(p,player)
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item held; learn manually."} end
        return nil,"Exact mount item held; usability not confirmed."
    end
    local cache=amount(player,"i",p.container)
    if not number(cache) or cache<0 then return nil,"Exact assault cache count unavailable." end
    if cache>0 then return {key="assaultcache:"..p.container,priority=3,title="Open owned assault cache",detail="Exact earned covenant assault cache held; random reward, not guaranteed."} end
    local unlock=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.unlockQuest)
    if not boolean(unlock) or not unlock then return nil,"Maw assault unlock not observed.",true end
    for _,id in ipairs(p.quests) do
        local active=C_QuestLog and call(C_QuestLog.IsOnQuest,id)
        local ready=C_QuestLog and call(C_QuestLog.ReadyForTurnIn,id)
        if boolean(active) and active and boolean(ready) and ready then
            local detail=questAction({quest=id,rewardItem=p.container,claimOnly=true})
            if detail then return {key="assaultquest:"..id,priority=2,title="Claim earned assault cache",detail=detail.." Random mount reward; do not repeat the completed assault."} end
        end
    end
    return nil,"Matching ready assault cache reward not observed; unsupported unfinished objectives remain blocked."
end
local function classUnlock(p,player)
    if player.class~=p.requiredClass or (p.races and not contains(p.races,player.race)) then
        return nil,"Requires the matching existing class/race character; do not switch or create characters automatically.",true
    end
    if not player.level then return nil,"Character level unavailable." end
    if player.level<p.minLevel then
        return {key="classlevel:"..p.requiredClass..":"..p.minLevel,priority=5,title="Level eligible character",
            detail="Reach level "..p.minLevel.." on this existing eligible character; then verify actual automatic mount unlock."}
    end
    return nil,"Recorded level reached but mount not observed. Reconcile actual spell entitlement and mount journal before repeating activity."
end
local function torghastTrial(p,player,point)
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item held; learn manually."} end
        return nil,"Exact mount item held; usability not confirmed."
    end
    local id,name,_,complete=call(GetAchievementInfo,p.achievement)
    if not number(id) or id~=p.achievement or not str(name) or not boolean(complete) then return nil,"Exact challenge achievement state unavailable." end
    if complete then return nil,"Challenge complete but mount not observed; reconcile reward entitlement." end
    if not player.legacy or not point or player.map~=point[1] then return nil,"Observed Maw access and legacy solo character gate required.",true end
    local n=call(GetAchievementNumCriteria,p.achievement)
    if not number(n) or n<1 or n>30 then return nil,"Exact missing challenge criteria unavailable." end
    local missing={}
    for i=1,n do
        local desc,_,finished=call(GetAchievementCriteriaInfo,p.achievement,i)
        if not str(desc) or not boolean(finished) then return nil,"Exact challenge criterion state unavailable." end
        if not finished then missing[#missing+1]=desc end
    end
    if #missing==0 then return nil,"No missing criterion observed; reconcile reward." end
    local mode=p.mode=="flawless" and "Flawless wing" or (p.mode=="gauntlet" and "Jailer's Gauntlet" or "Twisting Corridors")
    return {key="torghast:"..p.achievement,priority=5,title="Check "..mode.." layer "..p.layer,
        detail="Missing: "..table.concat(missing,"; ")..". Verify native challenge entry and actual unlocked layer. Complete only eligible missing solo criteria; higher-layer credit is not assumed.",point=point}
end
-- Exact observed family sources. Shared containers remain one opportunity,
-- and a phase/reset flag alone never establishes a current Warfront spawn.
-- TT-133: native Warfront contribution state, not a weekly calendar.
-- Exact contribution IDs and captured-state interpretation cross-checked in
-- SavedInstances Warfront.lua a0fd182d3d750aa6de4f0da0db8569dba4d530c9
-- and InvasionTimer Warfront.lua bb59f950a79b68aed749a714db7f0e257115808a.
-- State 4 is captured; 1 and 2 are contribution/battle on the opposing side.
-- Unknown, conflicting, inaccessible or unexpected states establish no control.
local warfrontContributionIDs={
    [14]={Alliance=116,Horde=11},
    [62]={Alliance=117,Horde=118},
}
function Auto:WarfrontControl(map)
    local ids=warfrontContributionIDs[map]
    if not ids or not C_ContributionCollector then return nil end
    local a=call(C_ContributionCollector.GetState,ids.Alliance)
    local h=call(C_ContributionCollector.GetState,ids.Horde)
    if not number(a) or not number(h) then return nil end
    if a==4 and (h==1 or h==2) then return "Alliance" end
    if h==4 and (a==1 or a==2) then return "Horde" end
    return nil
end
local function observedFamily(p,player,offers,point)
    if p.requiredFaction and player.faction~=p.requiredFaction then return nil,"Matching faction required.",true end
    local held=amount(player,"i",p.rewardItem)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
        if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item in bags; learn manually and confirm collection."} end
        return nil,"Exact mount item held; current usability not confirmed."
    end
    if p.container then
        local count=amount(player,"i",p.container)
        if not number(count) or count<0 then return nil,"Exact source container count unavailable." end
        if count>0 then return {key="familycache:"..p.container,priority=1,title="Open owned source reward",detail="Exact held container can reward this mount. Open manually; one shared opportunity, not a guaranteed distinct mount for every listed reward."} end
    end
    if p.rule=="salvage" then
        local seller=player.faction=="Alliance" and 161091 or player.faction=="Horde" and 161067
        local offer=seller and offers and offers.npc==seller and offers.items[p.container]
        if offer and offer.gold==0 and #offer.costs==2 then
            local c=offer.costs[2]
            if c[1]=="c" and c[2]==1710 and number(c[3]) and c[3]>0 then
                return {key="salvage:"..p.container,priority=4,title="Buy current Island salvage",detail="Exact rotating salvage box and affordable current Dubloon offer observed. One random container; manually purchase one and reevaluate, no guaranteed drop.",costs=offer.costs}
            end
        end
        if seller and player.legacy and not (offers and offers.npc==seller) then
            local map=player.faction=="Alliance" and 1161 or 1165
            local balance=amount(player,"c",1710)
            if number(balance) and balance>=0 then
                local name=player.faction=="Alliance" and "Captain Nightrunner" or "Captain Kitt"
                return {key="island:salvage",priority=7,title=name,
                    detail="Seafarer's Dubloons: "..balance..". Check rotating salvage at "..name..". If needed, verify and use private solo Island Expedition entry to earn Dubloons. Only buy an exact affordable live offer.",map=map}
            end
        end
        return nil,"No owned salvage or exact affordable live offer at the faction salvage vendor. Check Captain Kitt or Captain Nightrunner; solo private expedition entry and current rotation must be verified.",true
    elseif p.rule=="invasion" then
        local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
        if not boolean(done) then return nil,"Exact gold invasion reward flag unavailable." end
        if done then return nil,"Recorded weekly gold invasion reward already flagged; reevaluate after the game clears it.",false,true end
        if player.legacy and (player.map==582 or player.map==590) then
            return {key="invasion:"..p.flag,priority=5,title="Check own garrison invasion",detail="Recorded weekly gold reward flag incomplete. Check native own garrison invasion availability; start only if independently eligible and able to attain gold. Threat unlock and medal not inferred.",map=player.map}
        end
        return nil,"Own garrison access and current eligible invasion must be checked.",true
    elseif p.rule=="necroray" then
        local egg=amount(player,"i",p.egg)
        if not number(egg) or egg<0 then return nil,"Exact incubating egg count unavailable." end
        if egg>0 then return nil,"Necroray Egg is incubating; wait until the actual hatched container appears. No fixed remaining timer or repeat farm inferred.",true end
        for _,id in ipairs(p.caches) do
            local count=amount(player,"i",id)
            if not number(count) or count<0 then return nil,"Exact calling cache count unavailable." end
            if count>0 then return {key="callingcache:"..id,priority=3,title="Open owned calling tribute",detail="Exact eligible calling tribute held; open manually for a chance at the egg. Do not repeat until actual inventory updates."} end
        end
        return nil,"No egg or eligible calling tribute held. Actual current solo calling and reward must be established.",true
    elseif p.rule=="renown" then
        local covenant=C_Covenants and call(C_Covenants.GetActiveCovenantID)
        local renown=C_CovenantSanctumUI and call(C_CovenantSanctumUI.GetRenownLevel)
        if not number(covenant) or covenant~=p.covenant or not number(renown) or renown<1 then return nil,"Matching active covenant and its current renown required.",true end
        if renown>=p.renown then return nil,"Recorded automatic reward threshold reached; reconcile collection, bags or actual entitlement. Do not repeat renown.",true end
        return nil,string.format("Live covenant Renown %d/%d; %d levels remaining. Only verified available independent renown activities should be used.",renown,p.renown,p.renown-renown),true
    elseif p.rule=="huntcache" then
        local req=p.reps[1]
        local rep=reputation(player,req[1],req[2])
        if not rep.known or not rep.met then return nil,"Recorded Maruuk renown requirement not observed satisfied.",true end
        local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.quest)
        if not boolean(done) then return nil,"Exact weekly reward quest state unavailable." end
        if done then return nil,"Recorded weekly reward already flagged; wait for actual reset.",false,true end
        local detail,ready=questAction({quest=p.quest,rewardItem=p.container,claimOnly=true})
        if detail and ready then return {key="huntclaim:"..p.quest,priority=3,title="Claim observed Grand Hunt reward",detail=detail.." Exact current cache reward observed. Mount is random."} end
        return nil,"Recorded weekly cache not observed ready; active independently feasible hunt phase remains unverified.",true
    elseif p.rule=="warfront" or p.rule=="kodo" or p.rule=="warbringer" then
        local flag=p.flag or (player.faction=="Alliance" and p.flagA or player.faction=="Horde" and p.flagH)
        if p.rule=="warfront" then
            if player.faction~="Alliance" and player.faction~="Horde" then
                return nil,"Current character faction is not confirmed.",true
            end
            if not flag then return nil,"Current faction loot flag unresolved." end
            local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,flag)
            if not boolean(done) then return nil,"Exact faction loot flag unavailable." end
            if done then return nil,"Recorded faction loot flag complete; wait until the actual flag clears, not a guessed calendar reset.",false,true end
            player.warfrontControl=player.warfrontControl or {}
            if player.warfrontControl[p.zoneMap]==nil then
                player.warfrontControl[p.zoneMap]=Auto:WarfrontControl(p.zoneMap) or false
            end
            local control=player.warfrontControl[p.zoneMap]
            if not control then return nil,"Current outdoor Warfront control is not confirmed.",true end
            if control~=player.faction then
                return nil,"Opposing faction currently controls this Warfront. Wait for your faction to regain control.",true
            end
        end
        if p.rule~="kodo" and not player.legacy then return nil,"Legacy solo combat eligibility not established.",true end
        if not point then return nil,"Exact recorded source waypoint unavailable.",true end
        if p.rule=="warfront" then
            return {key="warfront:"..p.npc,priority=7,title="Visit eligible Warfront rare",
                detail=Auto:ApproachNote(player,point[1]).."Your faction controls this Warfront and the recorded loot flag is incomplete. Find the matching rare in the current outdoor Warfront phase; spawn and drop are not guaranteed.",point=point}
        end
        return {key=p.rule..":"..p.npc,priority=p.rule=="kodo" and 3 or 5,title=p.rule=="kodo" and "Find and interact with Frightened Kodo" or "Check eligible recorded rare",detail=Auto:ApproachNote(player,point[1])..(p.rule=="kodo" and "Search the recorded patrol; interact with the actual Frightened Kodo rather than killing it. Spawn not guaranteed." or "Search the recorded rare and verify actual solo loot eligibility. Do not assume a guaranteed drop or calendar reset."),point=point}
    elseif p.rule=="preyvendor" then
        local offer=offers and contains(p.npcs,offers.npc) and offers.items[p.rewardItem]
        if offer and offer.gold==0 and #offer.costs==2 then
            local c=offer.costs[2]
            if c[1]=="c" and c[2]==3377 and c[3]==6400 then
                return {key="preybuy:"..p.rewardItem,priority=1,title="Purchase observed Prey mount offer",detail="Exact current vendor offer and required currency observed. Buy manually; unlock and farm steps not inferred.",verified=true,costs=offer.costs}
            end
        end
        return nil,"Exact affordable Prey mount offer not currently observed.",true
    end
end
-- Scan only carried bags, never the bank, and match an exact unambiguous
-- catalog item to a live uncollected mount identity. This is a claim, not farming.
local function ownedMountClaims(c)
    local result,index={},{}
    if not C_Container or not C_Item or not number(NUM_BAG_SLOTS) or NUM_BAG_SLOTS<0 or NUM_BAG_SLOTS>8 then return result end
    for spell,record in pairs(Data.catalog) do
        if record.item then
            if index[record.item]~=nil then index[record.item]=false else index[record.item]=spell end
        end
    end
    for bag=0,NUM_BAG_SLOTS do
        local slots=call(C_Container.GetContainerNumSlots,bag)
        if number(slots) and slots>=0 and slots<=100 then
            for slot=1,slots do
                local item=call(C_Container.GetContainerItemID,bag,slot)
                local spell=number(item) and index[item]
                if spell and c.bySpell[spell] and not c.bySpell[spell].owned then
                    local usable=call(C_Item.IsUsableItem,item)
                    result[spell]={item=item,usable=boolean(usable) and usable}
                end
            end
        end
    end
    return result
end
local function observedTarget()
    local guid=call(UnitGUID,"target")
    local attackable=call(UnitCanAttack,"player","target")
    local dead=call(UnitIsDeadOrGhost,"target")
    if not str(guid) or not boolean(attackable) or not attackable or not boolean(dead) or dead then return nil end
    return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
-- TT-152: a documented outdoor search is not a confirmed spawn or loot attempt.
-- Explicit source notes and coordinates are required; event-only sources retain
-- their original live-event gates. Unknown mount loot flags never become Ready.
function Auto:DocumentedRareSearch(p,player,point)
    if not str(p.searchNote) or not player.legacy or not spawnPointValid(point) then
        return nil,"Recorded outdoor search and legacy solo capability required.",true
    end
    local map=point[1]
    if (p.zoneMap and p.zoneMap~=map) or (p.maps and not contains(p.maps,map)) then
        return nil,"Recorded source map does not match the search point.",true
    end
    if p.lootReset=="event_daily" or p.lootReset=="cycle" then
        return nil,"Current event or rotation requires separate positive evidence.",true
    end
    if p.covenant then
        local active=C_Covenants and call(C_Covenants.GetActiveCovenantID)
        if not number(active) or active~=p.covenant then return nil,"Matching active covenant required.",true end
    end
    if p.searchQuest then
        local complete=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.searchQuest)
        if not boolean(complete) or not complete then return nil,"Recorded source access prerequisite not observed complete.",true end
    end
    -- TT-158: Sabriel's once-daily summon is a separate completed attempt.
    if p.dailySummonFlag then
        local summoned=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.dailySummonFlag)
        if boolean(summoned) and summoned then
            return nil,"Daily summon completed; wait for the actual reset.",false,true
        end
    end
    local eligible=self:RareLootState(p.lootReset,p.flag)
    if eligible==false then return nil,"Mount loot flag complete; wait for the actual reset.",false,true end
    local target=player.map==map and observedTarget() or nil
    local live=(p.npc and target==p.npc) or (p.npcs and contains(p.npcs,target))
    local name=p.npc and (self.rareNames[p.npc] or "recorded rare") or "Theater of Pain champions"
    local loot=eligible==true and "Recorded mount loot flag unused." or "Mount loot eligibility or reset unverified; confirm before attempting."
    local presence=live and "Matching living target observed; verify independent combat capability." or "Spawn and actual phase not confirmed; search only if accessible and solo-feasible."
    return {key=p.npc and ("remainingrare:"..p.npc) or "theater:pool",
        priority=live and 4 or 7,title="Search: "..name,
        detail=self:ApproachNote(player,map)..p.searchNote.." "..loot.." "..presence,
        point=point,map=map,verified=false}
end

function Auto:RotatingBossSearch(p,player,point,worldSaves)
    local active=C_TaskQuest and call(C_TaskQuest.IsActive,p.quest)
    if not player.legacy or not spawnPointValid(point) or not boolean(active) or not active then
        return nil,"Active Sandswept Bones and recorded legacy world boss destination required.",true
    end
    local used=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.quest)
    local eligible=worldBossState(p,worldSaves)
    if (boolean(used) and used) or eligible==false then
        return nil,"Weekly boss quest or loot lockout complete; wait for the actual reset.",false,true
    end
    local loot=(eligible==true and boolean(used) and not used)
        and "Unused quest and no matching saved weekly boss lockout observed."
        or "Weekly loot eligibility not confirmed; verify before attempting."
    return {key="world:"..p.worldBoss,priority=4,title="Check active Dunegorger Kraulok",
        detail="Sandswept Bones world quest active. "..loot.." Find Kraulok and verify actual solo combat and loot eligibility; no rotation dates or drop rate assumed.",
        point=point,map=point[1],verified=false}
end

local function remainingRaid(p,player,saves,point)
    if not player.legacy then return nil,"Legacy solo combat capability not established.",true end
    local inside=contains(p.maps,player.map)
    if inside then
        local _,kind,_,_,_,_,_,instance=call(GetInstanceInfo)
        if not str(kind) or kind~="raid" or not number(instance) or instance~=p.instance then
            return nil,"Exact current raid identity not observed."
        end
    elseif p.rule=="raidpool" and player.map~=p.zoneMap then
        return nil,"Actual Wintergrasp faction access must be established locally.",true
    elseif not point then return nil,"Exact entrance unavailable." end
    if p.rule=="raidpool" then
        if not saves or not saves.complete then return nil,"Waiting for complete fresh saved raid observations." end
        for _,row in ipairs(saves.rows) do
            if row.id==p.instance and row.active~=false then
                if row.active~=true or row.raid~=true or not row.n or row.n<1 or row.n>100 then return nil,"Matching raid lockout state unresolved." end
                local remaining=false
                for i=1,row.n do
                    local _,_,done=call(GetSavedInstanceEncounterInfo,row.index,i)
                    if not boolean(done) then return nil,"Exact boss kill state unavailable." end
                    if not done then remaining=true end
                end
                if not remaining then return nil,"All observed bosses in the matching shared raid save are defeated.",false,true end
            end
        end
    end
    return {key="raidremaining:"..p.instance,priority=5,
        title=p.rule=="raidtrash" and "Check Temple of Ahn'Qiraj trash" or "Check available Vault of Archavon bosses",
        detail=p.rule=="raidtrash" and "Farm only eligible temple trash; do not assume trash respawns from a raid reset or mount drops per kill. All four colors share this opportunity." or "Matching faction and fresh saved raid observations checked. Confirm actual Wintergrasp access, correct difficulty, and remaining eligible bosses. One shared mount pool.",
        point=not inside and point or nil,map=inside and player.map or (point and point[1])}
end
-- Only source-specific, documented legacy rare approaches. Do not generalize
-- an incomplete flag to live spawn/phase/entitlement or fabricate coordinates.
Auto.remoteRareInstructions={
    [203625]="Search for Karokta at the recorded Zaralek Cavern site; verify current spawn and loot eligibility.",
    [157309]="At the Pool of Mixed Monstrosities, check the actual ingredients and summon Violet Mistake using equal proportions of Viscous Oil and Mephitic Goo. Verify solo feasibility and actual loot.",
    [166521]="Speak to Seeker Hilda in the Endmire when available, defeat the summoned waves and Famu the Infinite if solo-capable.",
    [179460]="Search the current Fallen Charger patrol in the Maw. The starting area varies with the active assault; no fixed pin is assumed. Verify actual access, spawn and loot eligibility.",
    [180160]="Check the Uncorrupted Razorwing Egg in the Vault of Secrets when Reliwik is in rotation; interact only if available and defeat Reliwik if solo-capable.",
}
-- Only classified, unused loot opportunities may enter the active route.
-- Event-dependent rares require an actual living target in the source zone,
-- not a calendar guess, ordinary visit flag or remote approach.
function Auto:PoolVisits(p,player)
    local records=Data.rarePoolVisits and Data.rarePoolVisits[p.zoneMap]
    local visits,completed,supported={},0,0
    if not tbl(records) then return visits,completed,supported end
    local target=player.map==p.zoneMap and observedTarget() or nil
    for _,npc in ipairs(p.npcs or {}) do
        local rec=records[npc]
        if tbl(rec) and str(rec.name) and spawnPointValid(rec.point) and not rec.pvp
            and (rec.lootReset=="daily" or rec.lootReset=="event_daily" or rec.lootReset=="repeatable") then
            supported=supported+1
            local eligible=self:RareLootState(rec.lootReset,rec.lootFlag)
            if eligible==false then
                completed=completed+1
            elseif eligible==true and (rec.lootReset~="event_daily" or target==npc) then
                visits[#visits+1]={npc=npc,name=rec.name,point=rec.point,note=rec.note,lootReset=rec.lootReset}
            end
        end
    end
    return visits,completed,supported
end

local function remainingAction(p,player,offers,point,saves)
    if p.requiredFaction and p.requiredFaction~=player.faction then return nil,"Matching faction required.",true end
    if p.covenant then
        local covenant=C_Covenants and call(C_Covenants.GetActiveCovenantID)
        if not number(covenant) or covenant~=p.covenant then return nil,"Matching active covenant required.",true end
    end
    if p.rewardItem then
        local count=amount(player,"i",p.rewardItem)
        if not number(count) or count<0 then return nil,"Exact mount item count unavailable." end
        if count>0 then
            local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
            if boolean(usable) and usable then return {key="learn:"..p.rewardItem,priority=1,title="Learn owned mount",detail="Exact usable mount item in bags; manually learn and confirm collection.",verified=true} end
            return nil,"Mount item already held; actual usability not confirmed."
        end
    end
    if p.rule=="offer" then
        if p.fishing and not fishingKnown() then return nil,"Known fishing skill required.",true end
        for _,r in ipairs(p.reps or {}) do
            local rep=reputation(player,r[1],r[2])
            if not rep.known or not rep.met then return nil,"Recorded reputation requirement not observed satisfied.",true end
        end
        if p.achievement then
            local id,_,_,done,_,_,_,_,_,_,_,guild=call(GetAchievementInfo,p.achievement)
            if not number(id) or id~=p.achievement or not boolean(done) or not done or (p.guild and (not boolean(guild) or not guild)) then
                return nil,"Exact required guild achievement not observed complete.",true
            end
        end
        for _,q in ipairs(p.quests or {}) do
            local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,q)
            if not boolean(done) or not done then return nil,"Exact recorded unlock quest not observed complete.",true end
        end
        local offer=offers and contains(p.npcs,offers.npc) and offers.items[p.rewardItem]
        if offer then return {key="remainingbuy:"..p.rewardItem,priority=p.limited and 0 or 1,title="Purchase exact current offer",detail="Exact source merchant and affordable currently purchasable mount offer observed. Buy manually; no remote stock or future event is assumed.",costs=offer.costs,verified=true,limited=p.limited} end
        return nil,"Exact source merchant offer not observed; do not assume current stock or eligibility.",true
    elseif p.rule=="cache" then
        local count=amount(player,"i",p.container)
        if not number(count) or count<0 then return nil,"Exact source container count unavailable." end
        if count>0 then return {key="remainingcache:"..p.container,priority=3,title="Open exact owned reward container",detail=p.accountFirst and "Exact cache held. Account-first weekly mount entitlement is not established; open manually without assuming a mount chance on alternate characters." or "Exact source cache held. Open manually; random reward, one shared container."} end
        if p.quest then
            local detail,ready=questAction({quest=p.quest,rewardItem=p.container,claimOnly=true})
            if detail and ready then return {key="remainingclaim:"..p.quest,priority=3,title="Claim observed source cache",detail=detail.." Exact cache observed, but mount reward is random."} end
        end
        return nil,"No held source cache or exact active ready reward. Current event or activity eligibility remains unresolved.",true
    elseif p.rule=="pool" then
        if not player.legacy then return nil,"Max-level character access and solo capability are not established.",true end
        local visits,completed,supported=Auto:PoolVisits(p,player)
        if #visits>0 then return {poolVisits=visits} end
        if supported>0 and completed==supported then
            return nil,"All classified rare loot flags complete; recheck after their actual reset.",false,true
        end
        return nil,"No verified unused rare loot opportunity or active required event is observed.",true
    elseif p.rule=="target" then
        if p.searchNote then return Auto:DocumentedRareSearch(p,player,point) end
        if not player.legacy then return nil,"Legacy solo capability must be established.",true end
        local eligible=Auto:RareLootState(p.lootReset,p.flag)
        if eligible==nil then return nil,"Mount-specific loot eligibility is not verified.",true end
        if not eligible then return nil,"Mount loot flag complete; wait for the actual reset.",false,true end
        local approach=Auto.remoteRareInstructions[p.npc]
        if player.map~=p.zoneMap and not approach then return nil,"Actual local source access and solo capability must be established.",true end
        local target=player.map==p.zoneMap and observedTarget() or nil
        if (p.lootReset=="event_daily" or p.lootReset=="cycle") and target~=p.npc then
            return nil,"Current event or source rotation not confirmed by the living target.",true
        end
        if not target or (p.npc and target~=p.npc) or (p.npcs and not contains(p.npcs,target)) then
            if approach and number(p.zoneMap) then
                return {key="remainingrare:"..p.npc,priority=7,title="Approach recorded rare",detail=Auto:ApproachNote(player,p.zoneMap)..approach,point=point,map=p.zoneMap}
            end
            return nil,"Actual matching live rare target not observed; no inferred summon, phase or loot availability.",true
        end
        return {key="remainingrare:"..target,priority=4,title="Check actual eligible rare target",detail=p.instruction or "Exact recorded live target observed in its source zone. Defeat only if independently feasible and loot-eligible; shared random loot pool, no guessed reset.",map=player.map,point=point}
    elseif p.rule=="local_object" then
        if player.map~=p.zoneMap or not point then return nil,"Actual source zone and exact waypoint required.",true end
        if p.flag then
            local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
            if not boolean(done) or done then return nil,"Recorded tracking flag incomplete state not confirmed." end
        end
        local costs={}
        for _,m in ipairs(p.materials or {}) do
            local count=amount(player,"i",m[1])
            if not number(count) or count<m[2] then return nil,"Exact required local material missing or unknown.",true end
            costs[#costs+1]={"i",m[1],m[2]}
        end
        return {key="remainingobject:"..p.object,priority=5,title="Check local source interaction",detail=p.instruction,point=point,costs=#costs>0 and costs or nil}
    elseif p.rule=="magmashell" then
        if not player.legacy or not p.points or not p.points[1] or not p.points[2] then return nil,"Recorded Waking Shores source and solo capability required.",true end
        local count=amount(player,"i",p.material)
        if not number(count) or count<0 then return nil,"Exact Empty Magma Shell count unavailable." end
        if count>0 then return {key="magmashell:snail",priority=2,title="Use held Empty Magma Shell",detail="Reach the recorded Empowered Snail; verify actual interaction and lava survival before attempting.",point=p.points[2],costs={{"i",p.material,1}}} end
        return {key="magmashell:farm",priority=5,title="Farm Empty Magma Shell",detail=Auto:ApproachNote(player,p.zoneMap).."Kill eligible Lavaslurpers and Basalt Shells near the recorded first waypoint until the exact shell is held; no assumed drop rate.",point=p.points[1]}
    elseif p.rule=="fabious" then
        if not point or not player.legacy then return nil,"Recorded Nazjatar patrol and legacy access gate required.",true end
        local held=amount(player,"i",p.material)
        local toy=call(PlayerHasToy,p.material)
        local usable=C_ToyBox and call(C_ToyBox.IsToyUsable,p.material)
        if not ((number(held) and held>0) or (boolean(toy) and toy and boolean(usable) and usable)) then return nil,"Exact S.E.L.F.I.E. Camera MkII not observed available.",true end
        return {key="fabious:photo",priority=3,title="Photograph Fabious",detail="Search the recorded patrol and take the actual photo with your own camera when Fabious is present. Do not kill it. Spawn and phase not assumed.",point=point}
    elseif p.rule=="combine" then
        local count=amount(player,"i",p.material)
        if not number(count) or count<0 then return nil,"Exact material count unavailable." end
        if count<p.quantity then return nil,string.format("Exact source materials %d/%d; %d remaining. Verified earning activity still required.",count,p.quantity,p.quantity-count),true end
        local usable=C_Item and call(C_Item.IsUsableItem,p.material)
        if not boolean(usable) or not usable then return nil,"Exact component set held; current combine usability not confirmed." end
        return {key="remainingcombine:"..p.material,priority=2,title="Combine held mount materials",detail="Exact required quantity held and item is usable. Inspect native combine description, manually combine and verify the reward.",costs={{"i",p.material,p.quantity}}}
    elseif p.rule=="mammoth_pair" then
        local mammoth,brooch=amount(player,"i",204367),amount(player,"i",204374)
        if not number(mammoth) or not number(brooch) then return nil,"Exact final component counts unavailable." end
        if mammoth<1 or brooch<1 then return nil,string.format("Final combination requires the sleeping mammoth and emerald brooch (%d/1 and %d/1). Earlier vault component progression remains unresolved.",mammoth,brooch),true end
        local usable=C_Item and call(C_Item.IsUsableItem,204367)
        local other=C_Item and call(C_Item.IsUsableItem,204374)
        if not ((boolean(usable) and usable) or (boolean(other) and other)) then return nil,"Final pair held but current combine usability unknown." end
        return {key="mammoth:final",priority=2,title="Combine final mammoth components",detail="Both exact final components held. Inspect their native use description, combine manually and verify collection.",costs={{"i",204367,1},{"i",204374,1}}}
    elseif p.rule=="dream_catcher" then
        if not player.legacy or not point then return nil,"Recorded Ardenweald source and solo capability required.",true end
        local held=amount(player,"i",p.material)
        local usable=C_Item and call(C_Item.IsUsableItem,p.material)
        if not number(held) or held<1 or not boolean(usable) or not usable then return nil,"Exact usable Dream Catcher not observed; earlier quest progression remains unresolved.",true end
        local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
        if not boolean(done) or done then return nil,"Incomplete source tracking flag not established." end
        return {key="dreamcatcher:nightmare",priority=4,title="Check Dream Catcher rare",detail="Use your held Dream Catcher at the recorded location and check actual phasing, target and loot eligibility before attempting.",point=point}
    elseif p.rule=="crystal_search" then
        if not player.legacy or not number(p.zoneMap) then return nil,"Recorded Azsuna zone and legacy access gate required.",true end
        return {key="azsuna:crystals",priority=5,title="Search for five Ephemeral Crystals",detail=Auto:ApproachNote(player,p.zoneMap).."Find and interact with five actual crystals in Azsuna. Preserve the sequence; avoid death and leaving the zone. No fabricated crystal positions, count or reset.",map=p.zoneMap}
    elseif p.rule=="demon_criterion" then
        if not player.legacy or not point then return nil,"Recorded Krokuun destination and solo capability required.",true end
        local id,_,_,done=call(GetAchievementInfo,p.achievement)
        local n=call(GetAchievementNumCriteria,p.achievement)
        if not number(id) or id~=p.achievement or not boolean(done) or done or not number(n) or n~=1 then return nil,"Exact incomplete demon achievement criterion not observed." end
        local _,_,complete,qty,required=call(GetAchievementCriteriaInfo,p.achievement,1)
        if not boolean(complete) or complete or not number(qty) or not number(required) or required~=2000 or qty<0 or qty>=required then return nil,"Exact remaining demon count unavailable." end
        return {key="argus:demons",priority=6,title="Progress qualifying Argus demon kills",detail=string.format("%d/%d observed. Check the recorded farming area and kill only qualifying demons; stop if the criterion does not increase.",qty,required),point=point}
    elseif p.rule=="legacyboss" then
        if not player.legacy then return nil,"Legacy solo capability not established.",true end
        local label,boss=instanceIdentity(p)
        if not p.fresh and not boss then return nil,"Exact journal encounter identity unavailable." end
        local eligible=instanceState(p,23,saves,boss)
        if eligible==false then return nil,"Matching Mythic source save is locked.",false,true end
        if eligible~=true then return nil,"Exact Mythic source save eligibility unavailable." end
        local inside=contains(p.maps,player.map)
        if inside then
            local _,kind,diff,_,_,_,_,id=call(GetInstanceInfo)
            if kind~="party" or not number(diff) or diff~=23 or not number(id) or id~=p.instance then return nil,"Current instance identity/difficulty differs." end
        end
        return {key="legacyboss:"..p.instance,priority=4,title=p.fresh and "Check fresh Mythic Nightbane route" or "Attempt "..label.." — "..boss,detail=p.fresh and "Fresh Mythic save observed. Collect timed soul fragments: Opera audience, Maiden approach, Moroes table and key, spider room, Curator; then Medivh on the terrace. Check actual timer and eligibility." or "Matching Mythic boss save eligibility observed. Confirm current entry and solo capability; no guaranteed reward.",point=not inside and point or nil,map=inside and player.map or nil}
    elseif p.rule=="raidtrash" or p.rule=="raidpool" then
        return remainingRaid(p,player,saves,point)
    end
end
-- Shared next-step predicates for exact retained source families.
-- Character-specific stage order; unknown or contradictory flags fail closed.
function Auto:OrderedStage(stages)
    if not C_QuestLog then return nil,"Quest state unavailable." end
    local nextStage
    for _,stage in ipairs(stages) do
        local done=call(C_QuestLog.IsQuestFlaggedCompleted,stage.flag)
        if not boolean(done) then return nil,"Exact stage completion unavailable." end
        if not done then nextStage=nextStage or stage
        elseif nextStage then return nil,"Stage flags inconsistent; reconcile character progress." end
    end
    if not nextStage then return nil,"All recorded stages complete; reconcile collection reward." end
    return nextStage
end

function Auto:BlanchyRoute(p,player,point,offers)
    local stage,why=self:OrderedStage(Data.blanchyStages)
    if not stage then return nil,why,true end
    local held=amount(player,"i",stage.item)
    if not number(held) or held<0 then return nil,"Exact gift count unavailable." end
    local today=call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
    if not boolean(today) then return nil,"Exact daily gift state unavailable." end
    if held>=stage.count then
        if today then return nil,"Today's gift is complete; wait for native daily reset.",true end
        return {key="blanchy:daily:"..stage.flag,priority=3,title="Deliver "..stage.name.." to Dead Blanchy",detail="First incomplete gift and sufficient items observed. Check actual spawn and interaction; deliver only requested gift.",point=point,costs={{"i",stage.item,stage.count}}}
    end
    local detail=string.format("Carried %d/%d. %s",held,stage.count,stage.detail)
    local destination=selectPoint(stage.points,player)
    if stage.item==182599 then
        local bucket=amount(player,"i",182620)
        if not number(bucket) then return nil,"Empty bucket count unavailable." end
        if bucket>0 then
            if player.map==1533 or player.map==1565 then
                return {key="blanchy:fill",priority=4,title="Fill carried empty bucket",detail="Use at actual clean water; verify filled bucket appears.",map=player.map}
            end
            return {key="blanchy:fill",priority=5,title="Take empty bucket to Bastion or Ardenweald",detail="Find actual clean water; no exact water location or access assumed."}
        end
    elseif stage.npc and offers and offers.npc==stage.npc then
        local offer=offers.supplies and offers.supplies[stage.item]
        if not offer then return nil,"Exact affordable current gift offer not observed." end
        local bundles=math.ceil((stage.count-held)/offer.stack)
        if offer.available~=-1 and offer.available<bundles*offer.stack then return nil,"Sufficient gift stock not confirmed." end
        local costs={}
        for _,c in ipairs(offer.costs) do
            if c[1]=="g" then costs[#costs+1]={"g",c[2]*bundles}
            else costs[#costs+1]={c[1],c[2],c[3]*bundles} end
        end
        if costState(player,costs)~=true then return nil,"Combined gift purchase not confirmed affordable." end
        return {key="blanchy:buy:"..stage.item,priority=3,title="Buy missing "..stage.name,detail=detail.." Exact current offer: "..bundles.." bundle(s). Buy manually.",point=destination,costs=costs}
    end
    return {key="blanchy:prep:"..stage.flag,priority=5,title="Prepare "..stage.name,detail=detail,point=destination}
end

function Auto:SeethingRoute(p,player,point)
    if player.map~=p.zoneMap or not point then return nil,"Actual source-zone access required.",true end
    local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
    if not boolean(done) or done then return nil,"Exact incomplete treasure flag not observed." end
    if not C_UnitAuras or type(C_UnitAuras.GetUnitAuraBySpellID)~="function" then return nil,"Exact insight aura API unavailable." end
    local ok,aura=pcall(C_UnitAuras.GetUnitAuraBySpellID,"player",399342)
    if not ok or not readable(aura) then return nil,"Exact insight aura unavailable." end
    local stacks=0
    if aura~=nil then
        if not tbl(aura) or not number(aura.spellId) or aura.spellId~=399342 or not number(aura.applications) or aura.applications<1 or aura.applications>3 or aura.applications%1~=0 then return nil,"Exact insight stacks unavailable." end
        local now=call(GetTime)
        if not number(now) or not number(aura.expirationTime) or aura.expirationTime<=now then return nil,"Current insight expiration unconfirmed." end
        stacks=aura.applications
    end
    if stacks==3 then return {key="seething:cache",priority=1,limited=true,title="Claim Seething Cache with three insights",detail="Three unexpired stacks observed. Travel to cache immediately; verify actual access and competing player consumption.",point=point} end
    local sweep={}
    for _,v in ipairs(Data.seethingOrbPoints) do sweep[#sweep+1]=string.format("%.1f,%.1f",v[2],v[3]) end
    return {key="seething:orb:"..stacks,priority=stacks>0 and 2 or 5,limited=stacks>0,title="Find remaining Seething Orbs ("..stacks.."/3)",detail="Sweep recorded orb candidates: "..table.concat(sweep,"; ")..". Actual spawn, availability and credit must be observed.",point=selectPoint(Data.seethingOrbPoints,player)}
end

function Auto:SiesbargRoute(p,player)
    local held=amount(player,"i",224150)
    if not number(held) or held<0 then return nil,"Exact mount item count unavailable." end
    if held>0 then
        local usable=C_Item and call(C_Item.IsUsableItem,224150)
        if boolean(usable) and usable then return {key="learn:224150",priority=1,title="Learn owned Siesbarg",detail="Exact usable mount item observed; learn manually."} end
        return nil,"Mount item held; usability unconfirmed."
    end
    local stage,why=self:OrderedStage(Data.siesbargStages)
    if not stage then return nil,why,true end
    local active=call(C_QuestLog.IsOnQuest,stage.flag)
    if not boolean(active) then return nil,"Exact quest activity unavailable." end
    if active then
        local detail,ready=questAction({quest=stage.flag,rewardItem=stage.flag==83722 and 224150 or nil,claimOnly=stage.flag==83722})
        if not detail then return nil,"Current quest objective or exact final reward unconfirmed." end
        local costs
        if stage.item then
            local n=amount(player,"i",stage.item)
            if not number(n) or n<0 then return nil,"Exact quest material count unavailable." end
            detail=detail..string.format(" Carried %d/%d. ",n,stage.count)..stage.detail
            if ready then
                if n<stage.count then return nil,"Turn-in material balance does not match recorded requirement." end
                costs={{"i",stage.item,stage.count}}
            elseif player.map~=2255 and player.map~=2213 then return nil,"Observe local Azj-Kahet access before farming.",true end
        end
        return {key="siesbarg:"..stage.flag,priority=ready and 2 or 5,title=(ready and "Turn in " or "Continue ")..stage.name,detail=detail,point=ready and stage.flag~=83627 and {2213,45.4,13.5} or nil,map=not ready and player.map or nil,costs=costs}
    end
    if stage.flag==83627 then
        local starter=amount(player,"i",225952)
        if not number(starter) then return nil,"Exact starter inventory unavailable." end
        if starter>0 then
            local usable=C_Item and call(C_Item.IsUsableItem,225952)
            if not boolean(usable) or not usable then return nil,"Held starter usability unconfirmed." end
            return {key="siesbarg:starter",priority=2,title="Accept held Siesbarg starter",detail="Inspect and use carried Vial of Tka'ktath's Blood manually."}
        end
        if player.map==2255 then return {key="siesbarg:rare",priority=5,title="Search for Tka'ktath",detail="Check actual rare near platform; attempt only if independently killable. Spawn and starter drop not guaranteed.",point={2255,62,66}} end
        return nil,"Observe Azj-Kahet access before searching for rare.",true
    end
    if player.map~=2255 and player.map~=2213 then return nil,"Observe City of Threads access before checking next quest.",true end
    return {key="siesbarg:offer:"..stage.flag,priority=4,title="Check Shalba for "..stage.name,detail="Previous recorded stages complete. Inspect actual next quest offer; renown, campaign and phase eligibility not assumed.",point={2213,45.4,13.5}}
end

function Auto:ThrayirRoute(p,player,active)
    if active then
        local detail=questAction({quest=85811,rewardItem=232639,claimOnly=true})
        if detail then return {key="thrayir:claim",priority=1,title="Claim Thrayir",detail=detail,point={2375,72.5,61.3}} end
        return nil,"Exact final reward and turn-in readiness unconfirmed."
    end
    local missing={}
    for _,k in ipairs(Data.thrayirKeys) do
        local done=call(C_QuestLog.IsQuestFlaggedCompleted,k.flag)
        if not boolean(done) then return nil,"Exact runestone flag unavailable." end
        if not done then
            local held=amount(player,"i",k.item)
            if not number(held) or held<0 then return nil,"Exact runekey count unavailable." end
            local fragments
            if held==0 and k.fragment then
                fragments=amount(player,"i",k.fragment)
                if not number(fragments) or fragments<0 then return nil,"Exact fragment count unavailable." end
            end
            missing[#missing+1]={key=k,held=held,fragments=fragments}
        end
    end
    local localMap=player.map==2369 or player.map==2375
    local stormItem=amount(player,"i",232466)
    local stormQuest=call(C_QuestLog.IsOnQuest,85113)
    local storm=localMap and number(stormItem) and stormItem>0 and boolean(stormQuest) and stormQuest
    local vault=player.map==2375 and {2375,72.5,61.3} or {2369,44.49,22.70}
    if storm then
        for _,v in ipairs(missing) do
            if v.held>0 then return {key="thrayir:activate:"..v.key.item,priority=2,title="Activate "..v.key.name.." runestone",detail="Unused runestone, carried key and storm indicators observed. Check actual vault access and matching stone; use one key manually.",point=vault,costs={{"i",v.key.item,1}}} end
        end
        if #missing==0 then return {key="thrayir:offer",priority=2,title="Check Thrayir's final quest",detail="All five runestone flags complete. Inspect actual quest offer in storm vault.",point=vault} end
    end
    for _,v in ipairs(missing) do
        local k=v.key
        if v.fragments and v.fragments>=k.count then
            local usable=C_Item and call(C_Item.IsUsableItem,k.fragment)
            if not boolean(usable) or not usable then return nil,"Complete fragment set held; combination usability unconfirmed." end
            return {key="thrayir:combine:"..k.item,priority=2,title="Combine "..k.name.." fragments",detail="Unused key stage and sufficient fragments carried. Combine manually; verify resulting key.",costs={{"i",k.fragment,k.count}}}
        end
    end
    if not localMap then return nil,"Observe Siren Isle access before acquiring or activating keys.",true end
    if not storm then
        for _,v in ipairs(missing) do
            if v.key.item==232573 and v.fragments and v.fragments<v.key.count and player.map==2369 then
                return {key="thrayir:fragments:232573",priority=5,title="Search Thunderous fragments",detail=string.format("Carried %d/5. ",v.fragments)..v.key.detail,map=2369}
            end
        end
        if player.map==2369 then return {key="thrayir:storm",priority=4,title="Check current Siren Isle storm access",detail="Inspect Suzie Boltwrench's actual storm assignment. Active quest and Leave the Storm item not both observed.",point={2369,69,49.2}} end
        return nil,"Current storm eligibility unconfirmed.",true
    end
    for _,v in ipairs(missing) do
        local k=v.key
        if v.held==0 then
            if k.fragment then return {key="thrayir:fragments:"..k.item,priority=5,title="Collect "..k.name.." fragments",detail=string.format("Carried %d/%d. ",v.fragments,k.count)..k.detail,point=k.point,map=k.point and k.point[1] or player.map} end
            local done=call(C_QuestLog.IsQuestFlaggedCompleted,k.rareFlag)
            if boolean(done) and not done then return {key="thrayir:rare:"..k.rare,priority=5,title="Check "..k.name.." runekey rare",detail="Recorded rare flag incomplete; verify actual spawn and independently feasible kill. No assumed drop.",point=k.item==232571 and player.map~=2375 and vault or k.point} end
            if k.item==232569 and player.map==2369 and fishingKnown() then return {key="thrayir:fish",priority=5,title="Fish for Cyclonic Runekey",detail="Fishing skill and storm indicators observed. Fish eligible storm waters; no assumed drop.",point={2369,32,78}} end
        end
    end
    return nil,"No additional exact actionable key source observed; rare flags are advisory, not proof of loot lockout.",true
end

local function progressFamily(p,player,offers,point,saves,cache)
    if p.rule=="class" then return classUnlock(p,player) end
    if p.covenant then
        local cov=C_Covenants and call(C_Covenants.GetActiveCovenantID)
        if not number(cov) or cov~=p.covenant then return nil,"Matching active covenant required.",true end
    end
    if p.rule=="criterion_nav" then
        local obs=achievementSnapshot(cache,p.achievement)
        local missing={}
        for _,leaf in ipairs(obs.leaves) do missing[leaf.name]=true end
        local selected,best
        for _,entry in ipairs(p.criteriaPoints) do
            if missing[entry[1]] and entry[2]==player.map then
                local distance=player.px and player.py and ((entry[3]-player.px)^2+(entry[4]-player.py)^2) or 0
                if not best or distance<best then selected,best=entry,distance end
            end
        end
        if not selected then
            for _,entry in ipairs(p.criteriaPoints) do
                if missing[entry[1]] then selected=entry;break end
            end
        end
        if not selected then return nil,"No exact incomplete named criterion matched; other criteria or prerequisites remain unresolved.",true end
        if p.activity=="glyph" and selected[2]==player.map then
            local fly=call(IsFlyableArea)
            if not boolean(fly) or not fly then return nil,"Current flight eligibility not observed.",true end
        end
        local instruction=p.activity=="glyph" and "Fly to the recorded glyph, accounting for height and obstacles." or p.activity=="inscription" and "Read the matching inscription." or "Inspect the named treasure and satisfy its actual local interaction requirements; do not assume the chest is unlocked."
        return {key="criterion:"..p.achievement..":"..selected[1],priority=3,title="Progress "..selected[1],detail=Auto:ApproachNote(player,selected[2])..instruction.." Exact incomplete criterion matched; confirm actual achievement credit, never arrival alone.",point={selected[2],selected[3],selected[4]}}
    elseif p.rule=="conservatory" then
        if player.map~=p.zoneMap then return nil,"Own Queen's Conservatory access not observed.",true end
        local catalyst=amount(player,"i",p.catalyst)
        if not number(catalyst) then return nil,"Exact catalyst count unavailable." end
        local chosen
        for _,id in ipairs(p.spirits) do local n=amount(player,"i",id);if number(n) and n>0 then chosen=id;break end end
        if not chosen or catalyst<p.quantity then return nil,string.format("Need one eligible spirit and %d/%d recorded Wildseed Root Grain. Actual seed/catalyst availability required.",catalyst,p.quantity),true end
        return {key="conservatory:"..p.ref,priority=4,title="Plant eligible Conservatory seed",detail="One of the exact alternative spirits and required catalysts held. Check actual garden tier, empty seed plot and compatible catalyst slots before planting; wait for actual harvest. Random reward, no assumed duration.",map=p.zoneMap,costs={{"i",chosen,1},{"i",p.catalyst,p.quantity}}}
    elseif p.rule=="tribute" then
        if player.map~=p.zoneMap then return nil,"Actual own Ember Court scenario not observed.",true end
        local guid=call(UnitGUID,"target")
        local npc=str(guid) and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if npc~=p.npc then return nil,"Exact tribute guest not observed; actual guest, friendship and reward tier required.",true end
        return {key="tribute:"..p.object,priority=4,title="Check current guest tribute",detail="Matching guest in actual Ember Court map. Check that this guest's recorded tribute object is available and eligible; loot manually. Do not infer a daily reset or guaranteed drop.",map=p.zoneMap}
    elseif p.rule=="live_target" then
        if p.searchNote then return Auto:DocumentedRareSearch(p,player,point) end
        if not contains(p.maps,player.map) or not player.legacy or observedTarget()~=p.npc then return nil,"Actual matching attackable source target in the correct local map and solo capability required.",true end
        local eligible=Auto:RareLootState(p.lootReset,p.flag)
        if eligible~=true then return nil,"Verified unused mount loot flag not observed.",true end
        return {key="livefamily:"..p.npc,priority=4,title="Check actual eligible rare",detail="Exact living attackable source target observed. Defeat only if independently feasible and actually loot-eligible; do not infer summon completion, rotation, masks or reset from presence alone.",map=player.map}
    elseif p.rule=="owned_container" then
        local count=amount(player,"i",p.container)
        if not number(count) or count<1 then return nil,"Exact recorded reward container not held; current source availability remains unresolved.",true end
        return {key="ownedfamily:"..p.container,priority=2,title="Open exact held source cache",detail="Exact recorded cache in bags. Inspect native item and open manually; random loot, no extra activity or group farm recommended."}
    elseif p.rule=="active_quest" or p.rule=="ordered_quest" then
        if not C_QuestLog then return nil,"Quest state unavailable." end
        if p.flag then
            local done=call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
            if not boolean(done) or done then return nil,"Exact incomplete loot tracking flag not established." end
        end
        if p.previous then
            local prev=type(p.previous)=="table" and p.previous or {p.previous}
            local missing=false
            for _,id in ipairs(prev) do
                local done=call(C_QuestLog.IsQuestFlaggedCompleted,id)
                if not boolean(done) then return nil,"Exact preceding quest state unavailable." end
                if not done then
                    missing=true
                    if p.rule=="ordered_quest" then
                        local ready=call(C_QuestLog.ReadyForTurnIn,id)
                        local active=call(C_QuestLog.IsOnQuest,id)
                        if boolean(ready) and ready and boolean(active) and active then return {key="ordered:"..id,priority=3,title="Turn in completed mount prerequisite",detail="Exact recorded required quest active and ready; use the native turn-in marker before progressing."} end
                    end
                end
            end
            if missing then return nil,"Earlier exact recorded quest not observed complete.",true end
        end
        local detail,ready=questAction({quest=p.quest,rewardItem=p.claimOnly and p.rewardItem or nil,claimOnly=p.claimOnly})
        if detail then return {key="familyquest:"..p.quest,priority=ready and 2 or 4,title=ready and "Turn in observed mount quest" or "Continue active mount prerequisite",detail=detail.." Exact active quest observed; verify independent completion and actual reward."} end
        return nil,"Exact active quest objective or eligible turn-in not observed.",true
    elseif p.rule=="held_pair" or p.rule=="warbear" then
        if p.zoneMap and player.map~=p.zoneMap then return nil,"Exact source map access required.",true end
        local costs={}
        for _,m in ipairs(p.materials) do
            local held=amount(player,"i",m[1])
            if not number(held) or held<m[2] then return nil,"Exact required components not held or unavailable.",true end
            costs[#costs+1]={"i",m[1],m[2]}
        end
        if p.rule=="warbear" then
            if not player.legacy or not point then return nil,"Actual local access and independently feasible combat required.",true end
            return {key="warbear:feed",priority=4,title="Check Amani Warbear feeding interaction",detail="Five exact food items held. At the recorded Meat Piles, summon pet Chubs, defeat Angry Amani Warbear if independently feasible, and feed only once it turns friendly. Confirm actual access and loot.",point=point,costs=costs}
        end
        return {key="heldfamily:"..p.ref,priority=3,title="Check final component combination",detail=p.instruction,costs=costs}
    elseif p.rule=="blanchy" then
        return Auto:BlanchyRoute(p,player,point,offers)
    elseif p.rule=="seething" then
        return Auto:SeethingRoute(p,player,point)
    elseif p.rule=="dungeon" then
        if not player.legacy then return nil,"Legacy solo capability not established.",true end
        local label,boss=instanceIdentity(p)
        if not boss then return nil,"Exact journal encounter identity unavailable." end
        local inside=contains(p.maps,player.map)
        local modes={}
        for _,mode in ipairs(Auto:InstanceModes(p)) do if instanceState(p,mode,saves,boss)==true then modes[#modes+1]=mode end end
        if #modes==0 then return nil,"No exact eligible difficulty/save currently observed." end
        if inside then
            local _,kind,diff,_,_,_,_,id=call(GetInstanceInfo)
            if not str(kind) or kind~="party" or not number(id) or id~=p.instance or not number(diff) or not contains(modes,diff) then return nil,"Current instance or difficulty not established eligible." end
        elseif not point then return nil,"Recorded entrance not available." end
        local labels={};for _,mode in ipairs(modes) do labels[#labels+1]=modeLabel(mode) end
        return {key="familydungeon:"..p.instance,priority=4,resetBand=Auto:InstanceResetBand(p,modes[1]),title="Check "..label.." — "..boss,detail="Eligible observed save modes: "..table.concat(labels,", ")..". Verify entry and solo encounter capability; random reward.",point=not inside and point or nil,map=inside and player.map or nil}
    elseif p.rule=="rep_offer" then
        local rep=reputation(player,p.faction,p.standing)
        if not rep.known or not rep.met then return nil,"Recorded exalted faction standing not observed.",true end
        local offer=offers and offers.items[p.rewardItem]
        if not offer or offer.gold~=p.cost or #offer.costs~=1 then return nil,"Exact current item and recorded price not observed in merchant.",true end
        return {key="repbuy:"..p.rewardItem,priority=1,title="Purchase observed reputation reward",detail="Exact mount item, recorded price, exalted faction and affordable live offer observed. Buy manually.",verified=true,costs=offer.costs}
    end
end
-- Collection-meta children are prerequisites, not extra guaranteed rewards.
local function linkMountMeta(actions,meta,cache,c,pathDetail)
    local obs=achievementSnapshot(cache,meta.achievement)
    local missing={}
    for _,leaf in ipairs(obs.leaves) do
        for _,spell in ipairs(meta.children) do
            local entry=Data.catalog[spell]
            local col=c.bySpell[spell]
            if entry and col and not col.owned and (leaf.name==entry.name or leaf.name==col.name) then missing[spell]=true end
        end
    end
    local n=0
    for _,act in ipairs(actions) do
        local matched=false
        for _,reward in ipairs(act.rewards) do if missing[reward.spell] then matched=true end end
        if matched then
            act.dependencyCount=(act.dependencyCount or 0)+1
            act.detail=act.detail.." Also progresses "..Data.catalog[meta.spell].name.." through an exact missing child."
            n=n+1
        end
    end
    if n>0 then pathDetail[meta.ref]=(obs.summary or "Exact collection meta").."; "..n.." existing child route opportunities, not guaranteed mount rewards." end
end
-- Exact, ordered, character-local secret flags; no saved addon completion guesses.
local function specialRemaining(p,player,point,cache)
    if p.rule=="secret_chain" then
        if not player.legacy or not C_QuestLog then return nil,"Legacy solo character and native progress flags required.",true end
        local lucid=p.chain=="lucid"
        local flags=lucid and {47826,47837,47841,47850,47852,47863,47881,47885} or {45470,47207,47208,47209,47210,47211,47212,47213}
        local nextStage
        for i,id in ipairs(flags) do
            local done=call(C_QuestLog.IsQuestFlaggedCompleted,id)
            if not boolean(done) then return nil,"Exact secret progress unavailable." end
            if not done and not nextStage then nextStage=i end
            if done and nextStage then return nil,"Secret flags are not an observed contiguous sequence; reconcile the current character and reset state." end
        end
        if lucid and not nextStage then return nil,"All native secret flags are complete but collection is missing; reconcile actual reward entitlement.",true end
        nextStage=nextStage or 9
        local stages=lucid and {
            {"Start Lucid Nightmare","Read the upstairs note in Curiosities & Moore.",{626,48.5,57.5}},
            {"Ulduar light puzzle","Enter Ulduar, clear Flame Leviathan and XT, use the Rusty Lever, form Mimiron's symmetric gear on the 20x20 grid and read the resulting note.",{120,41.2,21.7},603},
            {"AQ40 mind puzzle","Enter Temple of Ahn'Qiraj, reach the altar behind the dragons near C'Thun, solve the Mind Larva matching puzzle and read the note.",{327,46.8,7.5},531},
            {"Deepholm skull puzzle","Enter Crumbling Depths, drop through the fissure, equip Shadoweave Mask, interact with the skull and read the new note; ensure an exit teleport is available.",{207,58.3,25.5}},
            {"Gnomeregan console","Reach the Launch Bay levers, set 1222176597, read the revealed note. Horde can use the Grom'gol teleporter.",{27,31,37.4},90},
            {"Val'sharah nightmare puzzle","Interact with the Nightmare Tumor in Ash'theran, swap eyes until all connections are uncrossed, and read the revealed note.",{641,66.4,36.5}},
            {"Endless Halls","Enter the Tomb of Secrets. Match each of five colored orbs with its rune, carry one at a time and record rooms manually. Read the final note; maze progress may reset independently.",{379,53.3,49.3}},
            {"Claim Lucid Nightmare","Enter the Forgotten Crypt and find the chest on the bone pile in the Pit of Criminals.",{42,39.8,73.6}}
        } or {
            {"Read page 9","Find the ground-floor bookshelf in Legerdemain Lounge.",{626,48.83,42.08}},
            {"Read page 78","Find the page by the Twilight Grove moonwell.",{47,49.22,34.01}},
            {"Read page 161","Enter Firelands and reach the edge of Ragnaros' platform.",{198,47.3,78.1},720},
            {"Read page 655","Use the Cataclysm phase of Uldum; find the page near the Virnaal River Delta.",{249,70.4,78}},
            {"Read page 845","Enter Siege of Orgrimmar; inspect the southwest corner of Sha of Pride's room.",{390,72.3,44.3},1136},
            {"Read page 1127","Enter Well of Eternity via Caverns of Time and reach the first staircase after the Queen Azshara teleport.",nil,939},
            {"Read page 2351","Inspect the leftmost tiger statue near Shado-Pan Monastery.",{379,34.6,50.8}},
            {"Read page 5555","Use old Uldum; inspect the watcher statue at Halls of Origination.",{249,76.4,53.6}},
            {"Claim Riddler's Mind-Worm","All eight page flags are complete; inspect the Gift of the Mind-Seekers on the Westfall shore.",{52,30.4,27.4}}
        }
        local stage=stages[nextStage]
        if not stage then return nil,"Missing exact secret stage." end
        if lucid and nextStage==4 then
            local held=amount(player,"i",10025)
            local equipped=call(GetInventoryItemID,"player",1)
            if not (number(equipped) and equipped==10025) and (not number(held) or held<1) then return nil,"Shadoweave Mask is required for the current Deepholm stage; actual craft or affordable market acquisition remains unresolved.",true end
        end
        local destination=stage[3]
        local _,kind,_,_,_,_,_,instance=call(GetInstanceInfo)
        if stage[4] and str(kind) and (kind=="raid" or kind=="party") then
            if not number(instance) or instance~=stage[4] then return nil,"Currently in a different instance; finish or leave it before the next secret stage.",true end
            destination=nil
        end
        return {key="secret:"..p.chain..":"..nextStage,priority=4,title=stage[1],detail=stage[2].." Verify the exact native flag before advancing. No future-stage or reset completion inferred.",point=destination,map=not destination and player.map or nil}
    elseif p.rule=="scout_pack" then
        local rep=reputation(player,p.faction,p.renown)
        if not rep.known or not rep.met then return nil,"Dragonscale Expedition Renown 25 not observed; independent renown progression still required.",true end
        if not contains(p.maps,player.map) then return nil,"Actual Dragon Isles scout-pack zone access required.",true end
        return {key="scoutpack:"..player.map,priority=6,title="Search Expedition Scout's Packs",detail="Exact Renown 25 unlock observed. Search actual nearby Expedition Scout's Pack treasure icons; open eligible packs manually. Random mount reward, no fixed respawn, drop rate or guessed pin.",map=player.map}
    elseif p.rule=="private_island" then
        if not player.legacy or not C_GossipInfo then return nil,"Legacy solo character and native private-tour access required.",true end
        local npc=player.faction=="Alliance" and 131290 or player.faction=="Horde" and 123000
        if not number(npc) then return nil,"Faction unknown." end
        local zone=player.faction=="Alliance" and 1161 or 1165
        if player.map~=zone and not (player.faction=="Horde" and player.map==1163) then return nil,"Open the faction expedition captain in Boralus or Dazar'alor; do not infer island availability remotely.",true end
        local guid=call(UnitGUID,"npc")
        if not str(guid) or tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))~=npc then return nil,"Exact local expedition captain dialogue not observed.",true end
        local opts=call(C_GossipInfo.GetOptions)
        if not tbl(opts) or #opts>60 then return nil,"Native expedition options unavailable." end
        for _,opt in ipairs(opts) do
            if tbl(opt) and str(opt.name) and number(opt.gossipOptionID) and opt.name:lower():find("private tour",1,true) then
                return {key="privateisland:elderhorn",priority=5,title="Check solo Island Expedition",detail="Exact captain and private-tour option observed. Inspect current islands for moose, choose the private solo option manually, and clear eligible expedition independently. No public queue or guaranteed mount; current moose pool remains conditional.",map=player.map}
            end
        end
        return nil,"No positively identified private-tour dialogue; localized/unknown options fail closed.",true
    elseif p.rule=="torghast_drop" then
        if not player.legacy or not point or point[1]~=1543 then return nil,"Recorded Maw approach and legacy solo capability required.",true end
        return {key="torghast:layer13drop",priority=6,title="Check Torghast layer 13+ boss farm",detail="Use the actual Torghast portal and inspect ordinary wing layer 13 or higher access. Defeat its final boss alone if the layer is unlocked; random mount drop, no flawless achievement requirement or assumed reset.",point=point}
    elseif p.rule=="felcycle_prologue" then
        if not C_ToyBox then return nil,"Exact secret toy ownership unavailable." end
        local torch=call(PlayerHasToy,208092)
        if not boolean(torch) or not torch then return nil,"Torch of Pyrreth must be learned; progress its Secrets of Azeroth prerequisite first.",true end
        local inert,gem,key=amount(player,"i",228941),amount(player,"i",228938),amount(player,"i",44124)
        if not number(inert) or not number(gem) or not number(key) then return nil,"Exact secret component inventory unavailable." end
        if key>0 then return nil,"Peculiar Key already held; exact later Ratts' Revenge puzzle progress requires further verification, not a repeated prologue.",true end
        if inert>0 and gem>0 then return {key="felcycle:combine",priority=3,title="Combine held Peculiar Key components",detail="Exact Inert Peculiar Key and Peculiar Gem observed. Combine manually and verify key creation before progressing.",costs={{"i",228941,1},{"i",228938,1}}} end
        if inert==0 and gem>0 then return {key="felcycle:inert",priority=4,title="Recover Inert Peculiar Key",detail="Peculiar Gem and Torch of Pyrreth observed. Use torch at the tree trunk in Un'Goro Crater and inspect the revealed key; later stage remains unresolved.",point={78,44.55,7.98}} end
        local detail,ready=questAction({quest=p.quest})
        if detail and ready then return {key="felcycle:rattsclaim",priority=3,title="Turn in Ratts' Race",detail=detail.." Verify actual gem entitlement."} end
        if detail then return {key="felcycle:rattsquest",priority=5,title="Continue Ratts' Race",detail=detail.." Follow the active native objectives in order; exact hidden-note substage unavailable."} end
        return nil,"No active Ratts' Race or exact held component combination observed; later puzzle state and Detective title prerequisites remain unresolved.",true
    elseif p.rule=="pattie_secret" then
        local obs=achievementSnapshot(cache,p.achievement)
        if #obs.leaves==0 then return nil,"No exact incomplete Whodunnit criterion observed." end
        if obs.readyQuest then return {key="criterionquest:"..obs.readyQuest,priority=3,title="Turn in observed Secrets of Azeroth quest",detail="Exact missing native quest criterion is ready. Use the current quest marker and confirm achievement credit."} end
        local names={
            ["A Preservationist"]="Speak with Preservationist Kathos in the Roasted Ram and follow the introductory clue.",
            ["Thinking Cap"]="Speak to Bobby Carlisle; collect the three exact thinking-cap components before crafting.",
            ["Torch of Pyrreth"]="Follow the native Torch of Pyrreth clue; verify toy entitlement before attempting later torch puzzles.",
            ["The Idol of Ohn'ahra"]="Follow Tithris's clue and channel Torch of Pyrreth at three different Eternal Kurgans braziers; only the count is tracked, not which brazier.",
            ["An Inside Job?"]="Equip the Thinking Cap and follow Fangli Hoot's current clue."
        }
        if player.map==2112 then
            for _,leaf in ipairs(obs.leaves) do
                if names[leaf.name] then return {key="pattie:"..leaf.name,priority=5,title="Check "..leaf.name,detail=names[leaf.name].." Exact unfinished criterion observed; check the current offered quest in Valdrakken. Do not repeat completed clues or assume a hidden-stage flag.",map=player.map} end
            end
        end
        return nil,"Current independently actionable named clue or ready quest not observed; remaining secret stages still require exact progression evidence.",true
    end
end
-- Exact live child identity plus source-specific encounter, required difficulty and fresh boss lockout.
-- A parent can have additional unsolved or group-dependent criteria; do not call it complete.
local function encounterCriterion(p,player,cache,saves)
    if not player.legacy then return nil,"Legacy solo character eligibility not observed.",true end
    local obs=achievementSnapshot(cache,p.achievement)
    local missing={}
    for id in pairs(obs.children) do
        local returned,name,_,complete=call(GetAchievementInfo,id)
        if number(returned) and returned==id and str(name) and boolean(complete) and not complete then
            if missing[name]~=nil then missing[name]=false else missing[name]=id end
        end
    end
    local _,kind,diff,_,_,_,_,instance=call(GetInstanceInfo)
    if not str(kind) then return nil,"Current instance context unavailable." end
    local inInstance=kind=="raid" or kind=="party"
    for _,g in ipairs(p.goals) do
        local child=missing[g[1]]
        local inside=inInstance and number(instance) and instance==g[2] and number(diff) and diff==g[3] and kind==(g[4] and "raid" or "party")
        if child and (not inInstance or inside) then
            local eligible=instanceState({instance=g[2],raid=g[4],shared=g[5]},g[3],saves,g[6])
            if eligible==true then
                local destination=not inside and selectPoint(g[7],player) or nil
                return {key="achievementencounter:"..child..":"..g[3],priority=inside and 4 or 5,title=g[1].." · "..g[9],detail=g[8].." Exact incomplete child and fresh matching lockout checked. Enter the named instance at "..modeLabel(g[3]).."; verify the actual encounter, any other missing criteria, and individual credit. Unverified remaining children are not certified solo.",point=destination,map=inside and player.map or (destination and destination[1])}
            end
        end
    end
    return nil,"No supported exact incomplete encounter with a fresh eligible matching difficulty/lockout observed. Other missing or group-dependent criteria remain unresolved.",true
end
local function currentPerksRoute(p,player)
    if not C_PerksProgram or not C_MountJournal then return nil,"Native Trading Post data unavailable." end
    local mount=Data.catalog[p.spell]
    if not mount then return nil,"Exact mount identity unavailable." end
    if p.rule=="trading_bonus" then
        local pending=call(C_PerksProgram.GetPendingChestRewards)
        if not tbl(pending) or #pending>100 then return nil,"Native pending reward observations unavailable." end
        for _,reward in ipairs(pending) do
            if tbl(reward) and number(reward.perksVendorItemID) then
                local item=call(C_PerksProgram.GetVendorItemInfo,reward.perksVendorItemID)
                if tbl(item) and number(item.mountID) and item.mountID==mount.id then
                    return {key="perksclaim:"..mount.id,priority=0,title="Claim earned Traveler's Log mount",detail="Exact current native pending chest reward identifies this mount. Claim manually at the Collector's Cache; no Tender or cash purchase.",limited=true,verified=true}
                end
            end
        end
        local info=C_PerksActivities and call(C_PerksActivities.GetPerksActivitiesInfo)
        if tbl(info) and tbl(info.thresholds) and #info.thresholds<=100 then
            for _,t in ipairs(info.thresholds) do
                if tbl(t) and number(t.itemReward) and t.itemReward==p.rewardItem then
                    return {key="perkslog:"..mount.id,priority=0,title="Progress current Traveler's Log bonus",detail="Exact current reward threshold identifies this mount. Open the Traveler's Log and complete independently eligible unfinished activities; check actual points and claim entitlement. No paid source or fixed future rotation.",limited=true}
                end
            end
        end
        return nil,"Exact current bonus threshold or earned pending mount not observed.",true
    end
    local ids=call(C_PerksProgram.GetAvailableVendorItemIDs)
    local frozen=call(C_PerksProgram.GetFrozenPerksVendorItemInfo)
    local balance=call(C_PerksProgram.GetCurrencyAmount)
    if not tbl(ids) or #ids>1000 or not number(balance) or balance<0 then return nil,"Current Trading Post offers or Tender balance unavailable." end
    local best
    local function inspect(item)
        if tbl(item) and number(item.mountID) and item.mountID==mount.id and number(item.price) and item.price>=0 and boolean(item.purchased) and not item.purchased and boolean(item.disabled) and not item.disabled and item.price<=balance then
            if not best or item.price<best.price then best=item end
        end
    end
    for _,id in ipairs(ids) do if number(id) then inspect(call(C_PerksProgram.GetVendorItemInfo,id)) end end
    inspect(frozen)
    if best then
        local costs={{"c",2032,best.price}}
        if costState(player,costs)==true then return {key="perksbuy:"..mount.id,priority=0,title="Purchase observed Trading Post mount",detail=string.format("Exact current or frozen offer; %d Trader's Tender, current balance %d. Purchase manually using earned Tender only; no cash purchase or assumed future stock.",best.price,balance),limited=true,costs=costs,verified=true} end
    end
    return nil,"Exact available and affordable native Trading Post mount offer not observed.",true
end
local function remainingEvent(p,player,point,cache)
    if p.rule=="machine_weekly" then
        if not player.legacy or not point then return nil,"Recorded Ringing Deeps destination and solo character eligibility required.",true end
        local detail,ready=questAction({quest=p.quest})
        if not detail then return nil,"Exact weekly Awakening the Machine quest not observed; unopened caches and actual weekly entitlement unresolved.",true end
        if ready then return {key="machine:cache",priority=3,title="Check unlocked Awakened Caches",detail="Gearing Up for Trouble is ready to turn in. Inspect the separate unlocked Awakened Cache objects beside Speaker Kuldas; up to four depending on completed waves. Mount chance unknown; weekly quest reward is not assumed to be the mount cache.",point=point} end
        return {key="machine:waves",priority=5,title="Complete Awakening the Machine",detail=detail.." Speak to Speaker Kuldas and independently clear twenty waves while protecting him; every five unlocks a source cache. Verify actual entry and unopened cache entitlement.",point=point}
    elseif p.rule=="shipping_streak" then
        local rep=reputation(player,p.faction,p.renown)
        local aura=C_UnitAuras and call(C_UnitAuras.GetPlayerAuraBySpellID,p.buff)
        if player.map~=p.zoneMap or not rep.known or not rep.met or not tbl(aura) or not number(aura.spellId) or aura.spellId~=p.buff then return nil,"Cartels Renown 8, current Undermine access and actual Shipping & Handling streak required.",true end
        return {key="shipping:streak",priority=5,title="Finish current Shipping & Handling streak",detail="Exact current job streak aura and Renown 8 observed. Continue the native job objectives, complete the full streak including the required break; inspect current progress and reward. Random mount reward, no weekly quest turn-in equivalence assumed.",map=player.map}
    elseif p.rule=="haranir_recruit" then
        local id,_,_,complete=call(GetAchievementInfo,p.achievement)
        if not number(id) or id~=p.achievement or not boolean(complete) or complete then return nil,"Exact incomplete Haranir recruitment achievement not observed.",true end
        local detail,ready=questAction({quest=p.quest})
        if not detail then return nil,"Complete the Harandar storyline and check the exact recruitment quest offer; earlier unlock stages remain unresolved.",true end
        if ready then return {key="haranir:"..p.quest,priority=3,title="Complete Haranir recruitment",detail=detail.." Exact recruitment quest ready; verify the allied-race achievement and Ivory Grimlynx collection."} end
        local index=C_QuestLog and call(C_QuestLog.GetLogIndexForQuestID,p.quest)
        local info=number(index) and index>0 and call(C_QuestLog.GetInfo,index)
        if tbl(info) and number(info.questID) and info.questID==p.quest and number(info.suggestedGroup) and info.suggestedGroup<=1 then return {key="haranir:"..p.quest,priority=5,title="Continue observed Haranir recruitment",detail=detail.." Exact active solo-sized quest; follow native objective markers."} end
        return nil,"Actual solo quest eligibility not observed.",true
    elseif p.rule=="vision_gryphon" then
        if player.map~=p.zoneMap or observedTarget()~=p.npc or not player.legacy then return nil,"Actual summoned Void-Scarred Gryphon in the Vision of Stormwind not observed. Two-mask access and correct bowl ingredients still require separate gates.",true end
        return {key="visiongryphon:"..p.npc,priority=4,title="Defeat observed Void-Scarred Gryphon",detail="Exact living target in the recorded Stormwind vision is observed. Confirm independent combat capability and actual loot entitlement; no new vision entry, mask or food cost inferred.",map=player.map}
    end
end
-- Source-specific prerequisite progression. No inferred mirror rotation,
-- trial availability, constructed companion, or guaranteed mount reward.
-- Ryan explicitly confirms this farm is eligible for him. The rare's daily
-- kill flag is a daily itinerary completion signal, not a proven mount lock.
function Auto:TahontaFarm(p,player,point)
    if not player.legacy or not spawnPointValid(point) or point[1]~=1536 then
        return nil,"Recorded Maldraxxus search and legacy solo capability required.",true
    end
    local covenant=C_Covenants and call(C_Covenants.GetActiveCovenantID)
    if number(covenant) and covenant~=p.covenant then
        return nil,"Matching Necrolord covenant required for this mount.",true
    end
    local killed=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.dailyAttemptFlag)
    if boolean(killed) and killed then
        return nil,"Today's recorded Tahonta kill complete; revisit after the daily reset.",false,true
    end
    local note=boolean(killed) and "Today's recorded rare kill is incomplete." or "Today's rare-kill tracking flag is unreadable."
    return {key="remainingrare:"..p.npc,priority=4,title="Search: Tahonta",
        detail=self:ApproachNote(player,1536).."Confirm Neena is your active companion before killing Tahonta. "..note.." Spawn and actual mount loot eligibility remain conditional.",
        point=point,map=1536,resetBand=2,verified=false}
end
function Auto:CovenantPrerequisite(p,player,offers)
    local covenant=C_Covenants and call(C_Covenants.GetActiveCovenantID)
    if not number(covenant) or covenant~=p.covenant then
        return nil,"Exact active source covenant required.",true
    end
    local detail,ready=questAction({quest=p.introQuest})
    if detail then
        local index=C_QuestLog and call(C_QuestLog.GetLogIndexForQuestID,p.introQuest)
        local info=number(index) and index>0 and call(C_QuestLog.GetInfo,index)
        if ready or (tbl(info) and number(info.questID) and info.questID==p.introQuest and number(info.suggestedGroup) and info.suggestedGroup<=1) then
            return {key="covenantintro:"..p.introQuest,priority=ready and 3 or 4,title="Progress "..p.introTitle,detail=detail.." This is prerequisite progression only; verify the next source step afterward.",map=player.map}
        end
    end
    local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.introQuest)
    if not boolean(done) then return nil,"Exact covenant quest completion unavailable.",true end
    if not done then
        if p.rule=="neena" and player.legacy and player.map==1536 then
            local active=C_QuestLog and call(C_QuestLog.IsOnQuest,p.introQuest)
            if not boolean(active) or active then return nil,"Neena quest state or actionable objective unavailable.",true end
            local guid=call(UnitGUID,"npc")
            if str(guid) and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))==p.neenaNPC and C_GossipInfo then
                local quests=call(C_GossipInfo.GetAvailableQuests)
                if tbl(quests) and #quests<=100 then
                    for _,q in ipairs(quests) do
                        if tbl(q) and number(q.questID) and q.questID==p.introQuest then
                            return {key="neena:accept",priority=4,title="Accept observed Every Dog Has Its Day",detail="Exact Neena quest is offered now. Accept it manually and follow the native objective to Rathan.",map=player.map}
                        end
                    end
                end
            end
            local held=amount(player,"i",p.keyItem)
            if not number(held) or held<0 then return nil,"Neena cage key inventory unavailable.",true end
            if held>0 then
                return {key="neena:cage",priority=4,title="Check Neena's cage",detail="Exact Soul Harvester Key is carried. Check the cage at Rotting Mound and free Neena only if it is actually accessible; follow her to the quest giver. Verify Stitchyard rank 2 and current cage state before using the key.",point={1536,69.72,41.09},costs={{"i",p.keyItem,1}}}
            elseif observedTarget()==p.anka then
                return {key="neena:key",priority=5,title="Check Soul Harvester Anka",detail="Exact living Anka observed; obtain the key only if your rank-2 Stitchyard prerequisite and Neena's cage access are confirmed. No assumed drop or repeated farm.",map=player.map}
            end
        end
        return nil,"Complete the exact "..p.introTitle.." prerequisite; active solo objective or completion not observed.",true
    end
    if p.rule=="mirror_network" then
        local kit=amount(player,"i",p.kit)
        if not number(kit) then return nil,"Current mirror repair kit quantity unavailable.",true end
        if kit>0 and player.map==1525 then
            return {key="mirror:repair",priority=5,title="Find today's repairable Venthyr mirror",detail="Mirror introduction complete and an exact repair kit is held. Check actual broken mirrors in Revendreth, repair an eligible mirror manually, and inspect the chest beyond it. Today's rotation and reward are not inferred.",map=player.map,costs={{"i",p.kit,1}}}
        end
        if kit==0 and offers and offers.npc==p.kitVendor then
            local offer=offers.items[p.kit]
            if offer then
                return {key="mirror:kit",priority=4,title="Acquire one mirror repair kit",detail="Exact live Simone repair-kit offer is affordable. Purchase manually and reevaluate bags; no assumed mirror location or reward.",map=player.map,costs=offer.costs}
            end
        end
        if kit==0 and (player.map==1699 or player.map==1700) then
            return {key="mirror:vendor",priority=5,title="Check Simone's repair-kit offer",detail="Introduction complete but no kit held. Check the actual Sinfall merchant for the Handcrafted Mirror Repair Kit; confirm availability and cost before any purchase.",map=player.map}
        end
        return nil,kit>0 and "Travel to Revendreth with the repair kit and observe today's eligible mirror." or "Acquire a Handcrafted Mirror Repair Kit from Simone in Sinfall; actual affordable offer not observed.",true
    elseif p.rule=="ascension_trial" then
        if player.map~=1711 then
            return nil,"Access the Path of Ascension and check the exact unlocked "..p.trial.." trial.",true
        end
        return {key="ascension:"..p.npc..":"..p.trial,priority=5,title="Check "..p.trial.." Path of Ascension trial",detail="Exact Kyrian introduction completed and Path of Ascension map observed. Select the "..p.trial.." trial against "..p.boss.."; verify the challenge is unlocked and the exact mount reward is available before entering. Complete independently; neither difficulty nor reward entitlement is inferred from map access.",map=player.map}
    elseif p.rule=="neena" then
        local _,_,leaves=achievementObserved(p.constructAchievement)
        local missing=false
        for _,leaf in ipairs(leaves or {}) do
            if leaf.asset==p.recipe then missing=true;break end
        end
        if not missing then return nil,"Neena quest is complete; exact unfinished construction criterion not observed. Check existing Neena at the Stitchyard and summon her manually. Active companion and Tahonta loot eligibility are not verified.",true end
        local api=C_TradeSkillUI
        local ready=api and call(api.IsTradeSkillReady)
        local linked=api and call(api.IsTradeSkillLinked)
        local guild=api and call(api.IsTradeSkillGuild)
        local destination={1536,55.09,68.71}
        if not boolean(ready) or not ready or not boolean(linked) or linked or not boolean(guild) or guild then
            return {key="neena:table",priority=5,title="Check Neena's construction recipe",detail="Exact construction criterion unfinished. Return to Rathan at the Stitchyard and open your own Abominable Stitching Table; inspect the actual Neena recipe before spending.",point=destination}
        end
        local info=call(api.GetRecipeInfo,p.recipe)
        local schematic=call(api.GetRecipeSchematic,p.recipe,false)
        if not tbl(info) or not number(info.recipeID) or info.recipeID~=p.recipe or not boolean(info.learned) or not info.learned
            or not tbl(schematic) or not number(schematic.recipeID) or schematic.recipeID~=p.recipe
            or not boolean(schematic.isRecraft) or schematic.isRecraft or not tbl(schematic.reagentSlotSchematics)
            or #schematic.reagentSlotSchematics~=1 then return nil,"Exact own Neena recipe and fixed reagent schematic not observed.",true end
        local slot=schematic.reagentSlotSchematics[1]
        if not tbl(slot) or not number(slot.reagentType) or slot.reagentType~=1 or not boolean(slot.required) or not slot.required
            or not number(slot.quantityRequired) or slot.quantityRequired~=p.fleshQty or not tbl(slot.reagents) or #slot.reagents~=1
            or not tbl(slot.reagents[1]) or not number(slot.reagents[1].itemID) or slot.reagents[1].itemID~=p.flesh
            or slot.reagents[1].currencyID~=nil or (slot.variableQuantities~=nil and (not tbl(slot.variableQuantities) or #slot.variableQuantities>0)) then
            return nil,"Neena recipe reagents do not match the exact known construction requirements.",true
        end
        local held=amount(player,"i",p.flesh)
        if not number(held) or held<0 then return nil,"Malleable Flesh inventory unavailable.",true end
        if held<p.fleshQty then
            return {key="neena:flesh",priority=6,title="Gather Malleable Flesh",detail=string.format("Exact own Neena recipe observed; %d/%d Malleable Flesh held. Gather from eligible solo Shadowlands creatures after the Stitchyard unlock; confirm actual drops, no assumed rate.",held,p.fleshQty),map=player.map}
        end
        if not boolean(info.craftable) or not info.craftable or not boolean(info.disabled) or info.disabled then
            return nil,"Exact Neena recipe not currently craftable.",true
        end
        return {key="neena:construct",priority=3,title="Construct Neena",detail="Exact unfinished criterion, own learned craftable recipe and twenty required Malleable Flesh observed. Construct manually, verify the criterion and summon Neena; do not farm Tahonta until actual companion eligibility is established.",costs={{"i",p.flesh,p.fleshQty}}}
    end
end
-- Exact source families; inspect native state without selecting quests, traits,
-- entrance tiers or reputation choices. Unknown observations remain conditional.
function Auto:WrapsTalent(p)
    if not C_Traits then return nil end
    local config=call(C_Traits.GetConfigIDBySystemID,p.system)
    if not number(config) or config<=0 then return nil end
    local info=call(C_Traits.GetConfigInfo,config)
    if not tbl(info) or not tbl(info.treeIDs) or not contains(info.treeIDs,p.tree) then return nil end
    local nodes=call(C_Traits.GetTreeNodes,p.tree)
    if not tbl(nodes) or #nodes<1 or #nodes>100 then return nil end
    local found
    for _,nodeID in ipairs(nodes) do
        if number(nodeID) then
            local node=call(C_Traits.GetNodeInfo,config,nodeID)
            if tbl(node) and tbl(node.entryIDs) and #node.entryIDs==1 and number(node.entryIDs[1]) then
                local entry=call(C_Traits.GetEntryInfo,config,node.entryIDs[1])
                local definition=tbl(entry) and number(entry.definitionID) and call(C_Traits.GetDefinitionInfo,entry.definitionID)
                local name=tbl(definition) and str(definition.overrideName) and definition.overrideName
                if (not name or name=="") and tbl(definition) and number(definition.spellID) and C_Spell then
                    name=call(C_Spell.GetSpellName,definition.spellID)
                end
                if str(name) and name==p.talent then
                    if found~=nil or not number(node.ranksPurchased) or not number(node.currentRank) or not number(node.activeRank)
                        or node.currentRank~=node.activeRank then return nil end
                    found=node.ranksPurchased>=1 and node.currentRank>=1
                end
            end
        end
    end
    return found
end
function Auto:SoireeStandings(p)
    local standings={}
    if not C_GossipInfo then return nil end
    for _,id in ipairs(p.factions) do
        local info=call(C_GossipInfo.GetFriendshipReputation,id)
        if not tbl(info) or not number(info.friendshipFactionID) or info.friendshipFactionID~=id
            or not str(info.name) or not str(info.reaction) or not number(info.standing)
            or not number(info.maxRep) or not number(info.reactionThreshold) or info.standing<0 or info.maxRep<=0
            or info.standing>info.maxRep or info.reactionThreshold>info.standing then return nil end
        local maxed=info.nextThreshold==nil and info.reaction=="Luminary"
        if not maxed and (not number(info.nextThreshold) or info.nextThreshold<=info.standing or info.nextThreshold>info.maxRep) then return nil end
        standings[#standings+1]={id=id,name=info.name,standing=info.standing,max=info.maxRep,maxed=maxed}
    end
    if #standings~=4 then return nil end
    -- Preserve an already-started allied pair; prefer the pair with more
    -- current progress, and the lower unfinished standing within that pair.
    local pairs={{standings[1],standings[2]},{standings[3],standings[4]}}
    local best,bestScore
    local lines={}
    for _,entry in ipairs(standings) do
        lines[#lines+1]=entry.name..": "..(entry.maxed and "Luminary" or string.format("%d/%d",entry.standing,entry.max))
    end
    for _,pair in ipairs(pairs) do
        if not (pair[1].maxed and pair[2].maxed) then
            local score=(pair[1].maxed and 1 or pair[1].standing/pair[1].max)+(pair[2].maxed and 1 or pair[2].standing/pair[2].max)
            if not bestScore or score>bestScore then best,bestScore=pair,score end
        end
    end
    if not best then return false,table.concat(lines,"; ") end
    local a,b=best[1],best[2]
    local choice=a.maxed and b or b.maxed and a or (a.standing/a.max<=b.standing/b.max and a or b)
    return choice,table.concat(lines,"; ")
end
function Auto:SpecializedAcquisition(p,player,point,cache)
    local id,_,_,completed=call(GetAchievementInfo,p.achievement)
    if not number(id) or id~=p.achievement or not boolean(completed) or completed then
        return nil,"Exact incomplete source achievement not observed.",true
    end
    if p.rule=="phase_orbs" then
        local wrap=call(GetInventoryItemID,"player",15)
        if not number(wrap) or wrap~=p.wrap then return nil,"Equip the exact Reshii Wraps before phase diving; cloak entitlement and acquisition not inferred.",true end
        local talent=self:WrapsTalent(p)
        if talent==nil then return nil,"Committed Secrets of the Depths trait state unavailable.",true end
        if not talent then
            if player.map==p.zoneMap then
                return {key="phase:upgrade",priority=5,title="Unlock Secrets of the Depths",detail="Exact equipped Reshii Wraps and missing committed talent observed. Visit Hashim; check native Ethereal Strands and available upgrades before purchasing the missing trait.",point=p.upgradePoint}
            end
            return nil,"Upgrade Reshii Wraps with Hashim in K'aresh; current local access not observed.",true
        end
        local obs=achievementSnapshot(cache,p.achievement)
        if #obs.leaves<1 then return nil,"Exact missing Phase-Lost appearance criteria unavailable.",true end
        if not contains(p.maps,player.map) then return nil,"Phase Diving source zone not observed.",true end
        local aura=C_UnitAuras and call(C_UnitAuras.GetPlayerAuraBySpellID,p.aura)
        if not tbl(aura) or not number(aura.spellId) or aura.spellId~=p.aura then
            return nil,"Committed Secrets of the Depths observed; enter the actual Phase Diving state at a conduit before routing to orbs.",true
        end
        local destination=point and point[1]==player.map and point or nil
        if not destination then return nil,"No retained orb search coordinate on the current map.",true end
        return {key="phase:orbs:"..player.map,priority=5,title="Collect Phase-Lost appearances",detail=(obs.summary or "Exact unfinished appearance criteria observed.").." Equipped wraps, purchased Secrets of the Depths and active Phase Diving aura observed. Search this recorded orb area; only collect actual visible orbs. No current orb spawn, drop rate, or respawn assumed.",point=destination,map=player.map}
    elseif p.rule=="soiree" then
        local choice,standings=self:SoireeStandings(p)
        if not choice then return nil,standings and ("All four standings maximum observed; verify reward entitlement. "..standings) or "Exact four native friendship standings unavailable.",true end
        if player.map~=p.zoneMap then return nil,"Travel to Saltheril's Haven; exact local event access not observed. "..standings,true end
        -- Only ready turn-ins from public-combat quests are suggested; an
        -- active quest alone does not certify an independently solo defense.
        for _,qid in ipairs(p.weeklies) do
            local detail,ready=questAction({quest=qid})
            if detail and ready then
                return {key="criterionquest:"..qid,priority=3,title="Turn in observed Soiree weekly",detail=detail.." Check current faction credit and reevaluate. "..standings}
            end
        end
        for _,qid in ipairs(p.choices) do
            local detail,ready=questAction({quest=qid})
            if detail then
                local recommendation="Favor "..choice.name.." if the actual invitation is still selectable; finish a paired faction before switching to the opposing pair. Check current choice and penalties; never override a choice already made."
                return {key="soiree:choice:"..qid,priority=4,title=ready and "Check Soiree invitation turn-in" or "Progress observed Soiree invitation",detail=detail.." "..recommendation.." "..standings,map=player.map}
            end
        end
        local held=amount(player,"i",p.favor)
        if number(held) and held>0 then
            return {key="soiree:favor:"..choice.id,priority=4,title="Check held Saltheril's Favor",detail=string.format("%d Favor held. Offer one to the actual representative of %s if eligible, check its offered solo quest, and reevaluate native standings. No repeatable reward or combat eligibility assumed. %s",held,choice.name,standings),map=player.map,costs={{"i",p.favor,1}}}
        end
        return nil,"No active invitation, held Favor or ready weekly turn-in observed. Other offered quests and independent runestone defense require live verification. "..standings,true
    elseif p.rule=="solo_nemesis" then
        local grouped=call(IsInGroup)
        if not boolean(grouped) or grouped then return nil,"Solo character required; no group/queue recommendation.",true end
        if not C_DelvesUI then return nil,"Native delve entrance data unavailable.",true end
        local entrance=call(C_DelvesUI.GetDelveEntranceMapID)
        if not number(entrance) or entrance~=p.entranceMap then
            return nil,"Open the actual Venomfall Deeps entrance in the Coiled Isle to check current seasonal Tier ?? eligibility; completing a current-season Tier 10 delve with lives remaining is the unlock.",true
        end
        local tiers=call(C_DelvesUI.GetDelveEntranceTiers)
        if not tbl(tiers) or #tiers~=2 then return nil,"Exact two native Nemesis tiers not observed.",true end
        local a,b=tiers[1],tiers[2]
        if not tbl(a) or not tbl(b) or not number(a.tier) or not number(b.tier) or a.tier==b.tier then
            return nil,"Exact distinct Nemesis difficulty tiers unavailable.",true
        end
        local hard=a.tier>b.tier and a or b
        if not boolean(hard.unlocked) or not hard.unlocked or not boolean(hard.queueAsLFG) or hard.queueAsLFG then
            return nil,"Native higher solo tier not unlocked/independently enterable. Check the current-season Tier 10 unlock.",true
        end
        local enabled=call(C_DelvesUI.IsDelveEntranceTierEnabled,hard.tier)
        if not boolean(enabled) or not enabled then return nil,"Higher tier is not currently enabled.",true end
        return {key="nemesis:"..p.achievement..":"..hard.tier,priority=4,title="Check unlocked solo Tier ?? Azta'rec",detail="Exact Venomfall Deeps entrance, two distinct tiers and enabled higher non-queue tier observed while solo. Select Tier ?? manually and confirm the current-season Let Me Solo Him achievement is still obtainable; no group, first-week reward, or automatic completion assumed.",map=player.map}
    end
end
-- Live acquisition predicates shared by specialized source families.
-- First observed incomplete character-specific attunement stage.
function Auto:KosumothStage(p,player)
    if not player.legacy or p.unlockQuest~=43761 or not C_QuestLog then
        return nil,"Current legacy solo character and exact attunement identity required."
    end
    local stages=Data.kosumothStages
    if not tbl(stages) or #stages~=15 then return nil,"Exact attunement stage data unavailable." end
    local first
    for index,stage in ipairs(stages) do
        local complete=call(C_QuestLog.IsQuestFlaggedCompleted,stage.flag)
        if not boolean(complete) then return nil,"Exact attunement flag unavailable." end
        if not complete then first=first or index
        elseif first then return nil,"Inconsistent ordered attunement flags; verify current character progress." end
    end
    if not first then return nil,"Attunement flags complete; reevaluate the actual world quest reward." end
    local stage=stages[first]
    if stage.flag==43725 then
        local held=amount(player,"i",139783)
        if not number(held) or held<0 then return nil,"Weathered Relic inventory unavailable." end
        if held==0 then
            return {key="kosumoth:relic",priority=5,title="Find Weathered Relic",
                detail="Initial dialogue recorded. Enter Feldust Cavern and manually collect the relic from the mound of dirt; then return to Drak'thul.",point={646,58.5,54.1}}
        end
    end
    local title=first<=5 and "Continue Drak'thul attunement" or ("Find Hungering Orb "..(first-5))
    return {key="kosumoth:"..stage.flag,priority=5,title=title,
        detail=stage.detail.." Verify the actual interaction and character flag; the waypoint is an approach.",point=stage.point}
end
function Auto:FelEggRoute(player)
    if not player.legacy or not C_QuestLog or not Data.felEggSources then return nil,"Current legacy solo eligibility unavailable." end
    local function eligible(source)
        if not source then return nil end
        local used=call(C_QuestLog.IsQuestFlaggedCompleted,source.flag)
        return boolean(used) and not used and source or nil
    end
    local source=eligible(Data.felEggSources[player.map])
    if not source then
        for _,map in ipairs({830,882,885}) do
            source=eligible(Data.felEggSources[map])
            if source then break end
        end
    end
    if not source then return nil,"No recorded Argus egg source has an observed incomplete flag; defer or recheck after reset." end
    return {key="felrare:"..source.npc,priority=4,title="Check "..source.name.." for Fel-Spotted Egg",
        detail=Auto:ApproachNote(player,source.point[1]).."Recorded rare and incomplete tracking flag observed. Confirm current spawn and actual loot eligibility; stop farming when the egg is obtained. No guaranteed reward or inferred reset period.",point=source.point}
end
local function advancedFamily(p,player,point,cache,crafts,col,offers,saves,worldSaves)
    if p.requiredFaction and player.faction~=p.requiredFaction then return nil,"Matching faction required.",true end
    if p.rule=="phase_orbs" or p.rule=="soiree" or p.rule=="solo_nemesis" then
        return Auto:SpecializedAcquisition(p,player,point,cache)
    elseif p.rule=="neena" and p.dailyAttemptFlag then
        return Auto:TahontaFarm(p,player,point)
    elseif p.rule=="mirror_network" or p.rule=="ascension_trial" or p.rule=="neena" then
        return Auto:CovenantPrerequisite(p,player,offers)
    elseif p.rule=="encounter_criteria" then
        return encounterCriterion(p,player,cache,saves)
    elseif p.rule=="trading_offer" or p.rule=="trading_bonus" then
        return currentPerksRoute(p,player)
    elseif p.rule=="machine_weekly" or p.rule=="shipping_streak" or p.rule=="haranir_recruit" or p.rule=="vision_gryphon" then
        return remainingEvent(p,player,point,cache)
    elseif p.rule=="secret_chain" or p.rule=="scout_pack" or p.rule=="private_island" or p.rule=="torghast_drop" or p.rule=="felcycle_prologue" or p.rule=="pattie_secret" then
        return specialRemaining(p,player,point,cache)
    elseif p.rule=="archaeology" then
        local _,_,index=call(GetProfessions)
        if not number(index) then return nil,"Learned archaeology not observed.",true end
        local _,_,skill,_,_,_,line=call(GetProfessionInfo,index)
        if not number(line) or line~=794 or not number(skill) or skill<=0 then return nil,"Learned archaeology not observed.",true end
        local n=call(GetNumArchaeologyRaces)
        if not number(n) or n<1 or n>50 then return nil,"Current archaeology projects unavailable." end
        local selected,_,rarity=call(GetSelectedArtifactInfo)
        local itemName=C_Item and call(C_Item.GetItemNameByID,p.rewardItem)
        for i=1,n do
            local _,texture,_,held,required=call(GetArchaeologyRaceInfo,i)
            if number(texture) and texture==p.texture and number(held) and number(required) and required>0 then
                local name,_,rare=call(GetActiveArtifactByRace,i,1)
                if not str(name) then return nil,"Exact active archaeology project not observed." end
                if str(itemName) and name==itemName and ((number(rare) and rare==1) or (str(rare) and rare=="1")) then
                    local progress,added,need=call(GetArtifactProgress)
                    if held>=required and str(selected) and selected==name and number(rarity) and rarity==1 and number(progress) and progress==held and number(added) and added==0 and number(need) and need==required then
                        return {key="archsolve:"..p.rewardItem,priority=2,title="Solve exact active mount artifact",detail="Exact current rare mount project selected and enough fragments observed. Solve manually, then confirm the resulting mount item.",costs={{"c",p.currency,required}}}
                    end
                    if contains(p.maps,player.map) then
                        return {key="archfarm:"..p.currency,priority=5,title="Gather fragments for active mount project",detail=string.format("Exact rare project observed; %d/%d fragments. Survey actual eligible local digsites; no guaranteed digsite spawn or yield.",held,required),map=player.map}
                    end
                    return nil,string.format("Exact rare project observed; %d/%d fragments. Travel to an actual eligible digsite.",held,required),true
                end
                if contains(p.maps,player.map) then
                    return {key="archprogress:"..p.currency,priority=6,title="Progress matching archaeology branch",detail="Current project is not the mount. Survey eligible digsites and solve branch projects manually as available; rare project selection is random, no guarantee.",map=player.map}
                end
                return nil,"Actual rare mount project not selected; eligible current digsite not observed.",true
            end
        end
        return nil,"Exact matching archaeology branch unavailable."
    elseif p.rule=="stables" then
        local obs=achievementSnapshot(cache,p.achievement)
        local held=amount(player,"i",p.material)
        if not number(held) or held<1 then return nil,"Obtain the exact required challenge item in your own Stables.",true end
        if player.map~=550 or not player.legacy then return nil,"Actual Nagrand access and solo capability required.",true end
        local targets={{"Gorian Beast-Lasher",79.2,71.6},{"Ironbore",53.2,77.6},{"Karak the Great Hunter",69,34.3},{"Maimclaw",63,80},{"Moth of Wrath",43,69.1},{"Thundercall",90.6,23.6}}
        local whistles={{"Icehoof",118348,119441},{"Meadowstomper",118349,119446},{"Riverwallow",118350,119445},{"Rocktusk",118351},{"Silverpelt",118352,119443},{"Snarler",118353}}
        local chosen,best
        for _,leaf in ipairs(obs.leaves) do
            for _,t in ipairs(targets) do
                if leaf.name:find(t[1],1,true) then
                    for _,w in ipairs(whistles) do
                        if leaf.name:find(w[1],1,true) then
                            for j=2,#w do
                                local quantity=amount(player,"i",w[j])
                                local usable=C_Item and call(C_Item.IsUsableItem,w[j])
                                if number(quantity) and quantity>0 and boolean(usable) and usable then
                                    local dist=player.px and player.py and ((t[2]-player.px)^2+(t[3]-player.py)^2) or 0
                                    if not best or dist<best then chosen,best={t=t,w=w,id=w[j]},dist end
                                end
                            end
                        end
                    end
                end
            end
        end
        if not chosen then return nil,"No exact missing target-and-mount criterion matched to a usable carried whistle. Obtain the required whistle in your own Stables; unobserved variants remain unresolved.",true end
        return {key="stable:"..chosen.t[1]..":"..chosen.w[1],priority=4,title="Train "..chosen.w[1].." at "..chosen.t[1],detail="Exact missing criterion, challenge item and usable training whistle observed. Summon the matching training mount and defeat the target independently; verify actual credit and remaining whistle charges.",point={550,chosen.t[2],chosen.t[3]}}
    elseif p.rule=="mage_tower" then
        local obs=achievementSnapshot(cache,p.achievement)
        local specIndex=call(GetSpecialization)
        local spec=number(specIndex) and call(GetSpecializationInfo,specIndex)
        if not number(spec) then return nil,"Current specialization unavailable." end
        local eligible={
            ["Closing the Eye"]={251,577,255,261,71},
            ["An Impossible Foe"]={252,103,63,260,262,72},
            ["The God-Queen's Fury"]={62,70,259,263,266},
            ["Feltotem's Fall"]={253,269,256,267},
            ["Thwarting the Twins"]={102,254,64,258,265},
            ["The Highlord's Return"]={250,581,104,268,66,73},
            ["End of the Risen Threat"]={105,270,65,257,264}}
        for _,leaf in ipairs(obs.leaves) do
            if eligible[leaf.name] and contains(eligible[leaf.name],spec) and point then
                return {key="magetower:"..leaf.name,priority=4,title="Check Mage Tower: "..leaf.name,detail="Exact missing challenge matches current specialization. At Deliverance Point confirm actual War Councilor Victoria offer and entry. Permanent solo challenge; no Timewalking requirement or assumed completion.",point=point}
            end
        end
        return nil,"No incomplete challenge matched current specialization and recorded Broken Shore destination.",true
    elseif p.rule=="ratstallion" then
        local count=call(GetAchievementNumCriteria,p.achievement)
        local _,_,done,qty,required=call(GetAchievementCriteriaInfo,p.achievement,1)
        if not number(count) or count~=1 or not boolean(done) or done or not number(qty) or not number(required) or required~=20000 or qty<0 or qty>=required then return nil,"Exact incomplete cumulative Sightless Eye criterion not observed." end
        if player.map~=p.zoneMap or not fishingKnown() or not point then return nil,"Actual Underbelly access and fishing skill required.",true end
        return {key="underbelly:eyes",priority=6,title="Check safe Underbelly fishing",detail=string.format("%d/%d cumulative Eyes, not spendable balance. Check actual personal guard availability and cost at the recorded guard area before fishing eligible pools; no PvP or BMAH required. Confirm criterion increments.",qty,required),point=point}
    elseif p.rule=="vision" then
        local obs=achievementSnapshot(cache,p.achievement)
        if #obs.leaves==0 or player.map~=p.zoneMap or not point then return nil,"Exact incomplete Revisited Vision criteria and Dornogal access required.",true end
        return {key="visionhub:"..p.achievement,priority=6,title="Check Revisited Vision requirements",detail=(obs.summary or "Missing criteria")..". Confirm actual current portal rotation, unlocks and "..p.masks.."-mask availability before entering independently. Do not spend entry resources or infer loot lockout from achievement attempts.",point=point}
    elseif p.rule=="mission" then
        if not contains(p.maps,player.map) or not C_Garrison then return nil,"Actual own matching mission table access required.",true end
        local complete=call(C_Garrison.GetCompleteMissions,p.followerType)
        if not tbl(complete) or #complete>300 then return nil,"Exact completed mission observations unavailable." end
        for _,mission in ipairs(complete) do
            if tbl(mission) and number(mission.missionID) and tbl(mission.rewards) then
                for _,reward in pairs(mission.rewards) do
                    if tbl(reward) and number(reward.itemID) and reward.itemID==p.rewardItem then
                        return {key="missionclaim:"..mission.missionID,priority=2,title="Resolve completed mount-reward mission",detail="Exact completed follower mission lists this mount item. Resolve it manually at your own table; success and loot must be observed, not assumed."}
                    end
                end
            end
        end
        local available=call(C_Garrison.GetAvailableMissions,p.followerType)
        if tbl(available) and #available<=300 then
            for _,mission in ipairs(available) do
                if tbl(mission) and number(mission.missionID) and tbl(mission.rewards) then
                    for _,reward in pairs(mission.rewards) do
                        if tbl(reward) and number(reward.itemID) and reward.itemID==p.rewardItem then
                            return {key="missioncheck:"..mission.missionID,priority=5,title="Check available mount-reward mission",detail="Exact currently listed follower mission rewards this item. Inspect own followers, actual success chance, costs and start eligibility before manually starting; no spending or success inferred."}
                        end
                    end
                end
            end
        end
        return nil,"No completed or available exact mount-reward mission observed.",true
    elseif p.rule=="covenant_craft" then
        local cov=C_Covenants and call(C_Covenants.GetActiveCovenantID)
        if not number(cov) or cov~=p.covenant or player.map~=p.zoneMap then return nil,"Matching covenant and actual stitching location required.",true end
        local obs=crafts and crafts[p.rewardItem]
        if not obs then return nil,"Open your own Abomination Stitching recipe; exact recipe and level-five access not observed.",true end
        local info=obs.info
        if not boolean(info.learned) or not info.learned or not boolean(info.craftable) or not info.craftable or not boolean(info.disabled) or info.disabled then return nil,"Exact current recipe not observed craftable.",true end
        local all,missing,costs=craftMaterialState(player,obs)
        if all~=true then return nil,all==false and ("Missing exact fixed recipe materials: "..missing) or "Fixed recipe material bill unavailable.",true end
        return {key="stitchcraft:"..p.rewardItem,priority=2,title="Craft observed Fleshroc recipe",detail="Exact current own learned output recipe and fixed available materials observed. Craft manually only in eligible native stitching interface.",costs=costs}
    elseif p.rule=="target_pool" then
        return Auto:DocumentedRareSearch(p,player,point)
    elseif p.rule=="council_cache" then
        if not point or not player.legacy then return nil,"Recorded Bastion destination and legacy access gate required.",true end
        local killed=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.sourceFlag)
        local opened=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
        if not boolean(killed) or not killed or not boolean(opened) or opened then return nil,"Exact council defeat and unopened cache flags not observed; timed multi-bell solo summon remains unresolved." end
        return {key="council:cache",priority=3,title="Check observed Ascended Council cache",detail="Council tracking flag complete and cache flag incomplete. Inspect the actual reward cache; do not infer spawn or group summon eligibility.",point=point}
    elseif p.rule=="heirloom" or p.rule=="toy" then
        local id,_,_,complete=call(GetAchievementInfo,p.achievement)
        local count=call(GetAchievementNumCriteria,p.achievement)
        local _,_,done,qty,required=call(GetAchievementCriteriaInfo,p.achievement,1)
        if not number(id) or id~=p.achievement or not boolean(complete) or complete or not number(count) or count~=1 or not boolean(done) or done or not number(qty) or not number(required) or required~=p.threshold or qty<0 or qty>=required then
            return nil,"Exact incomplete collection threshold not observed."
        end
        if p.rule=="heirloom" then
            if qty~=required-1 or not offers or not C_Heirloom then return nil,string.format("%d/%d distinct heirlooms. No assumed cumulative purchase cost.",qty,required),true end
            local ids=call(C_Heirloom.GetHeirloomItemIDs)
            if not tbl(ids) or #ids<1 or #ids>2000 then return nil,"Exact heirloom catalog unavailable." end
            local best,bestName,bestPrice
            for _,item in ipairs(ids) do
                if number(item) then
                    local offer=offers.items[item]
                    if offer and #offer.costs==1 and offer.costs[1][1]=="g" then
                        local known=call(C_Heirloom.PlayerHasHeirloom,item)
                        local name=call(C_Heirloom.GetHeirloomInfo,item)
                        if boolean(known) and not known and str(name) and (not best or offer.gold<bestPrice or (offer.gold==bestPrice and item<best)) then best,bestName,bestPrice=item,name,offer.gold end
                    end
                end
            end
            if best then return {key="heirloomfinal:"..best,priority=3,title="Check final unlearned heirloom",detail=string.format("%d/%d observed; %s is unlearned and has an affordable current gold-only offer. Buy only if it is a distinct new collection entry; verify criterion credit, not an upgrade or guaranteed reward.",qty,required,bestName),costs=offers.items[best].costs} end
            return nil,"No affordable distinct missing heirloom observed at the current merchant.",true
        end
        if not C_Container or not C_ToyBox or not C_Item or not number(NUM_BAG_SLOTS) or NUM_BAG_SLOTS<0 or NUM_BAG_SLOTS>8 then return nil,"Carried toy observations unavailable." end
        local best,bestName
        for bag=0,NUM_BAG_SLOTS do
            local slots=call(C_Container.GetContainerNumSlots,bag)
            if number(slots) and slots>=0 and slots<=100 then
                for slot=1,slots do
                    local item=call(C_Container.GetContainerItemID,bag,slot)
                    if number(item) then
                        local returned,name=call(C_ToyBox.GetToyInfo,item)
                        local owned=call(PlayerHasToy,item)
                        local usable=call(C_Item.IsUsableItem,item)
                        if number(returned) and returned==item and str(name) and boolean(owned) and not owned and boolean(usable) and usable and (not best or item<best) then best,bestName=item,name end
                    end
                end
            end
        end
        if best then return {key="toycollect:"..best,priority=3,title="Learn owned uncollected toy",detail=string.format("%d/%d toys observed. Learn %s manually from carried bags and verify count increases; no purchase or guaranteed mount.",qty,required,bestName)} end
        return nil,string.format("%d/%d toys; no exact unlearned usable toy in carried bags.",qty,required),true
    elseif p.rule=="pandaren_rep" then
        local obs=achievementSnapshot(cache,p.achievement)
        local tokens={[1270]=94223,[1341]=94225,[1337]=94226,[1269]=94227}
        for _,leaf in ipairs(obs.leaves) do
            if leaf.kind==46 and tokens[leaf.asset] then
                local item=tokens[leaf.asset]
                local rep=reputation(player,leaf.asset,42000)
                local held=amount(player,"i",item)
                local usable=C_Item and call(C_Item.IsUsableItem,item)
                if rep.known and not rep.met and number(held) and held>0 and boolean(usable) and usable then
                    return {key="reptoken:"..item,priority=3,title="Use held reputation insignia",detail="Exact live missing exalted faction: "..leaf.name..". Matching usable reputation insignia is carried. Use one manually, verify credit and reevaluate; no fixed reputation gain assumed.",costs={{"i",item,1}}}
                end
            end
        end
        return nil,"No exact missing faction with a held usable matching insignia. Other dailies and faction unlocks require separate evidence.",true
    elseif p.rule=="rotating_boss" then
        return Auto:RotatingBossSearch(p,player,point,worldSaves)
    elseif p.rule=="solo_lfr" then
        if not player.legacy or not state.lockoutFresh then return nil,"Legacy character and fresh lockout data required.",true end
        local wing=player.faction=="Alliance" and p.allianceWing or player.faction=="Horde" and p.hordeWing
        if not number(wing) then return nil,"Faction unknown." end
        local _,boss=instanceIdentity(p)
        local n=call(GetLFGDungeonNumEncounters,wing)
        if not boss or not number(n) or n~=3 then return nil,"Exact final LFR wing encounter list unavailable." end
        local matched,killed=0,false
        for i=1,n do
            local name,_,done=call(GetLFGDungeonEncounterInfo,wing,i)
            if not str(name) or not boolean(done) then return nil,"Native LFR boss lockout unavailable." end
            if name==boss then matched=matched+1;killed=done end
        end
        if matched~=1 or killed then return nil,"Jaina's exact unused LFR loot eligibility not observed.",true end
        local destination=player.faction=="Alliance" and p.points[1] or p.points[2]
        local _,kind,diff,_,_,_,_,instance=call(GetInstanceInfo)
        if str(kind) and kind=="raid" then
            if not number(instance) or instance~=p.instance or not number(diff) or diff~=17 then return nil,"Currently in a different raid or difficulty." end
            destination=nil
        end
        return {key="sololfr:"..wing,priority=4,title="Check solo legacy LFR Jaina",detail="Native final-wing boss lockout reports Jaina unbeaten. Use faction legacy solo NPC Kiku or Eppu, select final wing, verify correct LFR entry and clear independently. No public group queue.",point=destination}
    elseif p.rule=="valiance" then
        local id,_,_,done=call(GetAchievementInfo,p.achievement)
        if not player.legacy or not number(id) or id~=p.achievement or not boolean(done) or not done then return nil,"Wards of the Dread Citadel and legacy character eligibility required.",true end
        local _,kind,diff,_,_,_,_,instance=call(GetInstanceInfo)
        if not str(kind) or kind~="raid" or not number(instance) or instance~=p.instance or not number(diff) or diff~=3 then return nil,"Enter unlocked old Naxxramas on 10-player Normal; current raid/difficulty not observed.",true end
        local _,boss=instanceIdentity(p)
        if not boss or instanceState({instance=p.instance,raid=true,shared=true},3,saves,boss)~=true then return nil,"Exact unused Instructor Razuvious encounter not observed.",true end
        local held=amount(player,"i",p.apple)
        if not number(held) then return nil,"Rotten Delicious bag count unavailable." end
        if held>0 then
            return {key="valiance:apple",priority=3,title="Tame Valiance before Razuvious",detail="Exact apple held and required raid, difficulty and encounter state observed. Approach Valiance's stall in Military Quarter and feed it manually; use an Obedience Crystal to control an understudy, mount the horse, dismiss control and defeat Razuvious only after the mechanic succeeds. Verify reward.",map=player.map}
        end
        local offer=offers and offers.npc==p.npc and offers.items[p.apple]
        if offer then return {key="valiance:offer",priority=3,title="Purchase observed Rotten Delicious",detail="Exact Zackett offer affordable now. Confirm apple has not already been fed, purchase manually, then reevaluate before killing Razuvious.",costs=offer.costs} end
        return nil,"No held apple or exact affordable Zackett offer; existing tame state and merchant unlock remain unresolved.",true
    elseif p.rule=="derby" then
        if not contains(p.maps,player.map) or not fishingKnown() then return nil,"Actual Khaz Algar access and fishing skill required.",true end
        local aura=C_UnitAuras and call(C_UnitAuras.GetPlayerAuraBySpellID,p.buff)
        local now=call(GetTime)
        if not tbl(aura) or not number(aura.spellId) or aura.spellId~=p.buff or not number(aura.expirationTime) or not number(now) or aura.expirationTime<=now then return nil,"Exact active Derby Dasher time window not observed.",true end
        local obs=achievementSnapshot(cache,p.achievement)
        if #obs.leaves==0 then return nil,"No exact missing Derby criterion observed." end
        if obs.readyQuest then return {key="criterionquest:"..obs.readyQuest,priority=0,title="Turn in timed Derby prerequisite",detail="Matching missing quest is ready while Derby Dasher is active. Use native quest marker and verify credit.",limited=true} end
        return {key="derby:missing",priority=0,title="Progress active Fishing Derby",detail=string.format("%d minutes remaining. %s. Fish for exact missing fish in eligible pools, not arbitrary catches; confirm criterion credit and timely quest turn-in. Pool locations and remaining effort not certified.",math.ceil((aura.expirationTime-now)/60),obs.summary or "Missing exact criteria observed"),limited=true,map=player.map}
    elseif p.rule=="research" or p.rule=="criterion_quest" then
        local obs=achievementSnapshot(cache,p.achievement)
        if p.rule=="research" and player.map~=p.zoneMap then return nil,"Actual Voidstorm research access required.",true end
        local quests={}
        if p.quests then for _,id in ipairs(p.quests) do quests[id]=true end end
        for _,leaf in ipairs(obs.leaves) do if leaf.kind==27 and leaf.asset then quests[leaf.asset]=true end end
        if #obs.leaves==0 then return nil,"No exact incomplete achievement criterion observed." end
        for id in pairs(quests) do
            local detail,ready=questAction({quest=id})
            if detail then
                if ready then return {key="criterionquest:"..id,priority=3,title="Turn in exact achievement prerequisite",detail=detail.." Matching recorded achievement or activity quest; credit must be observed."} end
                local index=C_QuestLog and call(C_QuestLog.GetLogIndexForQuestID,id)
                local info=number(index) and index>0 and call(C_QuestLog.GetInfo,index)
                if tbl(info) and number(info.questID) and info.questID==id and number(info.suggestedGroup) and info.suggestedGroup<=1 then
                    return {key="criterionquest:"..id,priority=5,title="Continue observed solo quest prerequisite",detail=detail.." Native suggested group size at most one. Use the actual quest objective marker and verify independent feasibility and achievement credit."}
                end
            end
        end
        return nil,"No ready or positively solo-sized active exact prerequisite quest observed; other child mechanics remain unresolved.",true
    end
end
-- Match explicit typed live achievement dependency edges to existing actions.
-- Do not add the parent as a reward or duplicate the underlying activity.
local function linkAchievementDependencies(actions,cache,c,pathDetail)
    local sources,parents={},{}
    for _,p in ipairs(Data.paths) do
        local e=Data.remainingEvidence and Data.remainingEvidence[p.ref]
        local col=c.bySpell[p.spell]
        if e and e.spell==p.spell and e.achievement and col and not col.owned and not Auto:IsAchievementPath(p) then
            parents[#parents+1]={path=p,id=e.achievement,name=col.name}
            if (p.kind=="progress_family" and p.rule=="criterion_nav") or (p.kind=="advanced_family" and p.achievement) or p.kind=="milestone" then sources[p.ref]=e.achievement end
        elseif p.kind=="torghast_trial" and p.achievement then sources[p.ref]=p.achievement end
    end
    local byAchievement,byQuest={},{}
    for _,act in ipairs(actions) do
        for ref in pairs(act.sourceRefs) do
            local id=sources[ref]
            if id then byAchievement[id]=byAchievement[id] or {};byAchievement[id][act]=true end
        end
        local quest=act.key:match("^criterionquest:(%d+)$") or act.key:match("^achievementquest:(%d+)$") or act.key:match("^quest:(%d+)$") or act.key:match("^recruit:(%d+)$") or act.key:match("^ordered:(%d+)$")
        if quest then quest=tonumber(quest);byQuest[quest]=byQuest[quest] or {};byQuest[quest][act]=true end
    end
    for _,parent in ipairs(parents) do
        local obs=achievementSnapshot(cache,parent.id)
        local matched={}
        for id in pairs(obs.children) do for act in pairs(byAchievement[id] or {}) do matched[act]=true end end
        for _,leaf in ipairs(obs.leaves) do if leaf.kind==27 and leaf.asset then for act in pairs(byQuest[leaf.asset] or {}) do matched[act]=true end end end
        local n=0
        for act in pairs(matched) do
            if not act.sourceRefs[parent.path.ref] then
                act.dependencyAchievements=act.dependencyAchievements or {}
                if not act.dependencyAchievements[parent.id] then
                    act.dependencyAchievements[parent.id]=true
                    act.dependencyCount=(act.dependencyCount or 0)+1
                    act.detail=act.detail.." Also advances a missing criterion of "..parent.name.."."
                end
                n=n+1
            end
        end
        if n>0 then pathDetail[parent.path.ref]=(pathDetail[parent.path.ref] or obs.summary or "Achievement prerequisite").."; "..n.." matching existing child route opportunities." end
    end
end
-- A second allocation orders exact observed single-resource purchase alternatives
-- by cost within their existing priority slots. Retain the original route order.
function Auto:IsExactDirectPurchase(action)
    if not action.costs or #action.rewards~=1 then return false end
    local prefix=action.key:match("^([^:]+):")
    if prefix=="perksbuy" then return true end
    return not action.conditional and (prefix=="buy" or prefix=="gatedbuy" or prefix=="remainingbuy" or prefix=="repbuy" or prefix=="preybuy" or prefix=="earned")
end
function Auto:BudgetOrder(eligible,player)
    local order,groups={},{}
    for index,action in ipairs(eligible) do
        order[index]=action
        if self:IsExactDirectPurchase(action) then
            local ok,gold,needed=costState(player,action.costs)
            if ok==true then
                local key,qty,count=nil,nil,0
                if gold>0 then key,qty,count="g:0",gold,1 end
                for id,n in pairs(needed) do
                    if n>0 then key,qty,count=id,n,count+1 end
                end
                if count==1 then
                    local groupKey=action.priority..":"..tostring(action.limited==true)..":"..key
                    local group=groups[groupKey]
                    if not group then group={slots={},items={}};groups[groupKey]=group end
                    group.slots[#group.slots+1]=index
                    group.items[#group.items+1]={action=action,qty=qty,index=index}
                end
            end
        end
    end
    local changed=false
    for _,group in pairs(groups) do
        table.sort(group.items,function(a,b) if a.qty~=b.qty then return a.qty<b.qty end return a.index<b.index end)
        for i,index in ipairs(group.slots) do
            local action=group.items[i].action
            if order[index]~=action then changed=true;order[index]=action end
        end
    end
    return order,changed
end
-- Compare deterministic resource-normalized orderings in the same
-- priority/limited slots. Scores are budget fractions, not estimated effort.
function Auto:MultiResourceBudgetOrders(eligible,player)
    local groups={}
    for index,action in ipairs(eligible) do
        if self:IsExactDirectPurchase(action) then
            local ok,gold,needed=costState(player,action.costs)
            if ok==true then
                if gold>0 then needed["g:0"]=gold end
                local keys={}
                for key in pairs(needed) do keys[#keys+1]=key end
                table.sort(keys)
                local total,peak=0,0
                for _,key in ipairs(keys) do
                    local kind,id=key:match("^([gic]):(%d+)$")
                    local have=amount(player,kind,tonumber(id))
                    local fraction=needed[key]/have
                    total=total+fraction
                    peak=math.max(peak,fraction)
                end
                local groupKey=action.priority..":"..tostring(action.limited==true)
                local group=groups[groupKey]
                if not group then group={slots={},items={}};groups[groupKey]=group end
                group.slots[#group.slots+1]=index
                group.items[#group.items+1]={action=action,index=index,total=total,peak=peak}
            end
        end
    end
    local orders={}
    for _,metric in ipairs({"total","peak"}) do
        local order={}
        for i,action in ipairs(eligible) do order[i]=action end
        local changed=false
        for _,group in pairs(groups) do
            table.sort(group.items,function(a,b)
                if a[metric]~=b[metric] then return a[metric]<b[metric] end
                if a.total~=b.total then return a.total<b.total end
                return a.index<b.index
            end)
            for i,index in ipairs(group.slots) do
                local action=group.items[i].action
                if order[index]~=action then changed=true;order[index]=action end
            end
        end
        if changed then orders[#orders+1]=order end
    end
    return orders
end
-- Pure snapshot allocation entry point; no spending or persistent state.
function Auto:SelectRouteBudget(eligible,player,freeSpell)
    local function allocate(order)
        local reserved,paidSpell,admitted,rejections={},{},{},{}
        local limited,direct=0,0
        for _,action in ipairs(order) do
            local why
            if action.costs then
                for _,reward in ipairs(action.rewards) do
                    if freeSpell[reward.spell] then why="An observed free reward choice takes precedence.";break end
                    if paidSpell[reward.spell] then why="Another affordable acquisition for this mount is prioritized.";break end
                end
                if not why and not reserveRouteCosts(player,action.costs,reserved) then
                    why="Shared gold, currency or materials reserved for a higher-priority route step; reevaluate after a balance change."
                end
                if not why then for _,reward in ipairs(action.rewards) do paidSpell[reward.spell]=true end end
            end
            if why then rejections[action.key]=why
            else
                admitted[action.key]=true
                if self:IsExactDirectPurchase(action) then
                    if action.limited then limited=limited+1 else direct=direct+1 end
                end
            end
        end
        return admitted,rejections,limited,direct
    end
    local admitted,rejections,baseLimited,baseDirect=allocate(eligible)
    local function consider(alternate)
        local candidate,candidateRejections,candidateLimited,candidateDirect=allocate(alternate)
        local preserves=true
        for _,action in ipairs(eligible) do
            if admitted[action.key] and not candidate[action.key] and not self:IsExactDirectPurchase(action) then
                preserves=false;break
            end
        end
        if preserves and (candidateLimited>baseLimited or (candidateLimited==baseLimited and candidateDirect>baseDirect)) then
            admitted,rejections=candidate,candidateRejections
            baseLimited,baseDirect=candidateLimited,candidateDirect
        end
    end
    local alternate,changed=self:BudgetOrder(eligible,player)
    if changed then consider(alternate) end
    for _,order in ipairs(self:MultiResourceBudgetOrders(eligible,player)) do consider(order) end
    return admitted,rejections
end
-- Within an acquisition priority, prefer the observed current zone and
-- group independent, cost-free ready visits on the same recorded map.
-- Chronological priority is applied after reset/acquisition classification.
-- Missing drop rate, run time or travel time never manufactures an estimate.
function Auto:SortEligible(eligible,player)
    local visits={}
    for _,a in ipairs(eligible) do
        if a.map and not a.conditional and not a.costs then
            local group=visits[a.priority] or {}
            visits[a.priority]=group
            group[a.map]=(group[a.map] or 0)+1
        end
    end
    table.sort(eligible,function(a,b)
        if a.priority~=b.priority then return a.priority<b.priority end
        local az,bz=a.map~=nil and a.map==player.map,b.map~=nil and b.map==player.map
        if az~=bz then return az end
        if (a.dependencyCount or 0)~=(b.dependencyCount or 0) then return (a.dependencyCount or 0)>(b.dependencyCount or 0) end
        if az and player.px and player.py then
            local ad=a.point and a.point[1]==player.map and ((a.point[2]-player.px)^2+(a.point[3]-player.py)^2) or math.huge
            local bd=b.point and b.point[1]==player.map and ((b.point[2]-player.px)^2+(b.point[3]-player.py)^2) or math.huge
            if ad~=bd then return ad<bd end
        end
        local group=visits[a.priority] or {}
        local ag,bg=group[a.map] or 0,group[b.map] or 0
        if ag~=bg then return ag>bg end
        -- Only deterministic tie-breaks remain; neither map ID nor key
        -- represents a measured travel or completion cost.
        if a.map~=b.map then return (a.map or 99999)<(b.map or 99999) end
        return a.key<b.key
    end)
end
-- Keep route identity and ordinal separate from the live eligibility
-- snapshot. The character's route survives map closure, combat and reload.
-- Previously admitted keys retain their relative order within geographic
-- groups through transient missing observations; new eligible farms join
-- their existing zone group instead of requiring another trip.
function Auto:LoadRouteOrder()
    if state.routeRanks then return end
    state.routeRanks={};state.routeKeys={}
    local guid=call(UnitGUID,"player")
    local db=type(BM_DB)=="function" and call(BM_DB)
    if str(guid) and guid:match("^Player%-[%w%-]+$") and tbl(db) then
        if not tbl(db.automaticMountRoutes) then db.automaticMountRoutes={} end
        local saved=db.automaticMountRoutes[guid]
        if not tbl(saved) then saved={};db.automaticMountRoutes[guid]=saved end
        state.routeStore=saved
        if tbl(saved.keys) then
            for i=1,math.min(#saved.keys,8192) do
                local key=saved.keys[i]
                if str(key) and #key>0 and #key<=200 and not state.routeRanks[key] then
                    state.routeKeys[#state.routeKeys+1]=key
                    state.routeRanks[key]=#state.routeKeys
                end
            end
        end
        if str(saved.selected) and state.routeRanks[saved.selected] then state.selected=saved.selected end
        state.priorityMigration=saved.priorityPolicy~=9
        saved.keys=state.routeKeys
    end
end
function Auto:RememberSelection(key)
    if state.selected~=key then state.rareVisit=nil end
    state.selected=key
    if state.routeStore and state.routeStore.selected~=key then state.routeStore.selected=key end
end
-- Strict user-approved acquisition tiers. Classify the actual admitted
-- action, not a generic mount label or a kill required only for reputation.
-- Remote vendor visits keep their conditional status; only an actual live
-- merchant observation proves stock. No new eligibility or spending authority.
Auto.routeDirectPrefixes={
    world=true,rare=true,hunt=true,remainingrare=true,warfront=true,
    warbringer=true,livefamily=true,visiongryphon=true,theater=true,worldquest=true,
}
Auto.routeInstancePrefixes={
    instance=true,raidremaining=true,legacyboss=true,familydungeon=true,sololfr=true,
}
Auto.routeGrindPrefixes={
    eggfarm=true,scoutpack=true,privateisland=true,
}
-- Outdoor terminal attempts share the rare/world-boss travel tier.
-- A recorded visit is not evidence that the rare or treasure is present.
Auto.routeOutdoorPrefixes={fabious=true,kodo=true,figurine=true}
Auto.routeImmediatePrefixes={
    learn=true,free=true,residualquest=true,
    eggopen=true,cacheitem=true,cache=true,ownedcache=true,remainingcache=true,
    remainingclaim=true,familycache=true,ownedfamily=true,callingcache=true,
    assaultcache=true,assaultquest=true,perksclaim=true,council=true,
}
-- Acquisition effort is independent of the loot-reset clock. A reset
-- limits eligibility, not the amount of work required for the attempt.
Auto.routeResourcePrefixes={vendorprogress=true,rep=true,currency=true,reptoken=true,
    perkslog=true,archfarm=true,underbelly=true}
function Auto:RouteTier(a,byRef)
    local prefix=a.key:match("^([^:]+):")
    if a.costs and not a.conditional and
        (prefix=="buy" or prefix=="gatedbuy" or prefix=="remainingbuy" or prefix=="repbuy"
        or prefix=="preybuy" or prefix=="earned" or prefix=="perksbuy") then return 1 end
    -- A recorded affordable terminal exchange is obtainable now, even
    -- when the actual merchant stock must still be inspected.
    if a.costs and (prefix=="vendor" or prefix=="earned") then return 1 end
    if self.routeImmediatePrefixes[prefix] or prefix=="combine" or prefix=="remainingcombine"
        or prefix=="craft" or prefix=="heldfamily" or prefix=="archsolve" or prefix=="missionclaim"
        or a.key=="thrayir:claim" or a.key=="mammoth:final" or a.key=="seething:cache" then return 1 end
    -- Direct zone drops require no reputation or currency accumulation.
    -- They remain repeatable RNG farms, after individual quick attempts
    -- but ahead of resource progression.
    if prefix=="zonedrop" then return 3 end
    -- A repeatable RNG pool is not an individual quick mount attempt,
    -- even when the enclosing activity has a daily or weekly reset.
    if self.routeGrindPrefixes[prefix] or a.key=="island:salvage" or a.key=="shards"
        or a.key=="magmashell:farm" or prefix=="localfarm" then return 5 end
    for ref in pairs(a.sourceRefs or {}) do
        local p=byRef[ref]
        if p and p.rule=="raidtrash" and prefix=="raidremaining" then return 5 end
    end
    if self.routeResourcePrefixes[prefix] then return 4 end
    if self.routeInstancePrefixes[prefix] or self.routeDirectPrefixes[prefix]
        or a.key=="torghast:layer13drop" or prefix=="zenet" or prefix=="invasion"
        or prefix=="machine" or prefix=="huntclaim" or prefix=="salvage" then return 2 end
    if self.routeOutdoorPrefixes[prefix] then return number(a.map) and 2 or 3 end
    if a.key=="magmashell:snail" and number(a.map) then return 2 end
    if (prefix=="remainingobject" or prefix=="dreamcatcher" or prefix=="warbear"
        or prefix=="tribute" or a.key=="mirror:repair") and number(a.map) then return 2 end
    -- Known bounded prerequisite interactions, not every active quest
    -- or arbitrary step in a longer multi-day or RNG chain.
    if a.key=="azsuna:crystals" or a.key:match("^seething:orb:") then return 3 end
    local result=5
    for ref in pairs(a.sourceRefs or {}) do
        local p=byRef[ref]
        if p then
            if prefix=="gatedvisit" and a.costs and not p.interaction then return 1 end
            if prefix=="fish" then return p.summon and 2 or 5 end
            if prefix=="felrare" and p.kind=="incubation" then return 2 end
            if number(p.quest) and (a.key=="quest:"..p.quest or a.key=="staged:"..p.quest
                or a.key=="recruit:"..p.quest) then
                if a.priority==1 then return 1 end
                result=math.min(result,3)
            end
            if prefix=="localsource" then
                if p.rule=="daily" or p.rule=="patrol" or (p.rule=="material" and (p.target==64403 or p.target==140474)) then return 2 end
                if p.rule=="chest" or p.rule=="treasure" or (p.rule=="material" and p.target==163042) then
                    return number(a.map) and 2 or 3
                end
            end
            if prefix=="interaction" then
                local stage=a.key:match(":([^:]+)$")
                if stage=="vessel" or stage=="plant" or stage=="lure" or stage=="rare" or stage=="spawn" then return 2 end
                if stage=="feed" or stage=="portal" then
                    if number(a.map) and ((stage=="feed" and p.interaction=="quickhoof") or
                        (stage=="portal" and p.interaction=="voidtalon")) then return 2 end
                    if p.interaction=="blanchy" then return 5 end
                    result=math.min(result,3)
                end
            end
            -- Only admitted, explicitly resource-dependent progression
            -- belongs to this tier. Eligibility and budget are unchanged.
            if p.kind=="paragon" or p.kind=="vendor" or p.kind=="earned_exchange"
                or p.kind=="gated_exchange" or (p.reps and #p.reps>0)
                or (number(p.faction) and number(p.renown)) then
                result=math.min(result,4)
            end
            if (prefix=="ordered" or prefix=="staged" or prefix=="recruit" or prefix=="familyquest")
                and p.quests and #p.quests>0 and #p.quests<=3
                and not p.reps and not p.costs and not p.currency and not p.renown then
                result=math.min(result,3)
            end
        end
    end
    return result
end
-- Observed completion of recorded requirements only, not time, drop odds,
-- or an estimate of an unobserved full quest chain. Multiple requirements
-- use the least-complete one; an unknown required component yields no score.
function Auto:PathProgress(p,player,cache)
    local score,seen,unknown=1,false,false
    local function observe(value)
        seen=true
        if not number(value) or value<0 or value>1 then unknown=true
        else score=math.min(score,value) end
    end
    local ids={}
    local function ach(id)
        if number(id) and id>0 and not ids[id] then
            ids[id]=true;observe(achievementSnapshot(cache,id).routeProgress)
        end
    end
    ach(p.achievement);ach(p.requireAchievement)
    local residual=Data.remainingEvidence and Data.remainingEvidence[p.ref]
    local guide=Data.guidance and Data.guidance[p.ref]
    if residual and residual.spell==p.spell then ach(residual.achievement) end
    if guide and guide.spell==p.spell then ach(guide.achievement) end
    local repSeen={}
    local function rep(id,threshold)
        if not number(id) or not number(threshold) or threshold<=0 then unknown=true;return end
        local k=id..":"..threshold
        if not repSeen[k] then repSeen[k]=true;observe(reputation(player,id,threshold).routeProgress) end
    end
    for _,req in ipairs(p.reps or {}) do rep(req[1],req[2]) end
    if number(p.faction) and number(p.renown) then rep(p.faction,p.renown) end
    local totals={}
    local function addCost(kind,id,qty)
        if not number(id) or not number(qty) or qty<0 then unknown=true;return end
        if qty==0 then return end
        local key=kind..":"..id
        totals[key]=math.max(totals[key] or 0,qty)
    end
    -- Aggregate duplicate native costs before comparing a single balance.
    local sum={}
    for _,cost in ipairs(p.costs or {}) do
        local kind,id,qty=cost[1],cost[2],cost[3]
        if kind=="g" then id,qty=0,id end
        if (kind=="g" or kind=="i" or kind=="c") and number(id) and number(qty) and qty>=0 then
            local key=kind..":"..id
            sum[key]=(sum[key] or 0)+qty
        else unknown=true end
    end
    for key,qty in pairs(sum) do totals[key]=qty end
    for _,material in ipairs(p.materials or {}) do addCost("i",material[1],material[2]) end
    if p.kind=="earned_exchange" then addCost("i",p.resource,p.quantity);addCost("g",0,p.gold) end
    for key,need in pairs(totals) do
        if need>0 then
            local kind,id=key:match("^([gic]):(%d+)$")
            local have=kind and amount(player,kind,tonumber(id))
            observe(number(have) and have>=0 and math.min(1,have/need) or nil)
        end
    end
    -- Only an exact final quest's actual objectives may score the mount's
    -- terminal quest progress; an arbitrary active prerequisite cannot.
    if number(p.quest) and (p.kind=="quest" or p.kind=="recruitment_progress" or p.kind=="staged_reward") then
        local active=C_QuestLog and call(C_QuestLog.IsOnQuest,p.quest)
        if boolean(active) and active then
            local ready=call(C_QuestLog.ReadyForTurnIn,p.quest)
            if boolean(ready) and ready then observe(1)
            else
                local objectives=call(C_QuestLog.GetQuestObjectives,p.quest)
                local sum,n=0,0
                if tbl(objectives) and #objectives>0 and #objectives<=100 then
                    for _,o in ipairs(objectives) do
                        if not tbl(o) or not boolean(o.finished) then unknown=true
                        elseif o.finished then sum=sum+1;n=n+1
                        elseif number(o.numFulfilled) and number(o.numRequired) and o.numFulfilled>=0 and o.numRequired>0 then
                            sum=sum+math.min(1,o.numFulfilled/o.numRequired);n=n+1
                        else unknown=true end
                    end
                end
                observe(n>0 and sum/n or nil)
            end
        else unknown=true end
    end
    -- Known recorded unlock lists contribute actual completed flags. Never
    -- treat unknown flags or a partial predecessor list as a complete chain.
    local questSeen,questDone,questTotal={},0,0
    for _,list in ipairs({p.previous or {},p.quests or {}}) do
        for _,id in ipairs(list) do
            if number(id) and id>0 and not questSeen[id] then
                questSeen[id]=true;questTotal=questTotal+1
                local done=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,id)
                if not boolean(done) then unknown=true elseif done then questDone=questDone+1 end
            end
        end
    end
    if questTotal>0 then observe(questDone/questTotal) end
    if p.kind=="paragon" then
        local obs=paragonObserved(p)
        observe(obs and not obs.low and (obs.pending and 1 or obs.current/obs.threshold) or nil)
    end
    if not seen or unknown then return nil end
    return score
end
-- Classify actual admitted attempts, not generic rewards or tracking flags.
function Auto:RouteReset(a,byRef)
    if a.resetBand then return a.resetBand end
    local prefix=a.key:match("^([^:]+):")
    if prefix=="world" or prefix=="legacyboss" or prefix=="sololfr" or prefix=="invasion"
        or prefix=="machine" then return 1 end
    if prefix=="instance" then
        local mode=a.mode or tonumber(a.key:match(":(%d+)$"))
        return self:InstanceResetBand({},mode)
    end
    if prefix=="rare" or a.key:match("^blanchy:daily:") then return 2 end
    if a.lootReset=="daily" or a.lootReset=="event_daily" then return 2 end
    for ref in pairs(a.sourceRefs or {}) do
        local p=byRef[ref]
        if p then
            if prefix=="raidremaining" and p.rule=="raidpool" then return 1 end
            if prefix=="localsource" and p.rule=="daily" then return 2 end
            if (prefix=="remainingrare" or prefix=="livefamily") and
                (p.lootReset=="daily" or p.lootReset=="event_daily") then return 2 end
        end
    end
    return 3
end
function Auto:RoutePriority(a)
    return a.routeTier or 5
end
-- Exact source expansion is preferred. A few legacy outdoor source
-- records lack it; these unambiguous expansion-only maps supply the
-- destination's expansion. Shared vanilla/revamped continents are not
-- assigned an expansion by geography alone.
Auto.routeExpansionMaps={
    [101]=2,[113]=3,[424]=5,[572]=6,[534]=6,
    [619]=7,[905]=7,[830]=7,[882]=7,[885]=7,
    [875]=8,[876]=8,[1355]=8,[1462]=8,
    [1550]=9,[1525]=9,[1533]=9,[1536]=9,[1543]=9,[1565]=9,[1961]=9,[1970]=9,
    [1978]=10,[2274]=11,
}
function Auto:RouteExpansion(a,geoCache)
    if number(a.exp) and a.exp>=1 then return a.exp end
    local zone,continent=self:RouteGeography(a.map,geoCache)
    return self.routeExpansionMaps[a.map] or self.routeExpansionMaps[zone]
        or self.routeExpansionMaps[continent] or 999
end
function Auto:RankRoute(eligible,byRef,player,cache)
    local geoCache={}
    for _,a in ipairs(eligible) do
        a.routeTier=self:RouteTier(a,byRef)
        a.resetBand=self:RouteReset(a,byRef)
        a.routeExpansion=self:RouteExpansion(a,geoCache)
        if a.routeTier>=4 then
            for ref in pairs(a.sourceRefs or {}) do
                local p=byRef[ref]
                local score=p and self:PathProgress(p,player,cache)
                -- Fully satisfied recorded gates with a still-unconfirmed
                -- acquisition are not proof that the mount is near completion.
                if number(score) and score<1 and (a.routeProgress==nil or score>a.routeProgress) then
                    a.routeProgress=score
                end
            end
        end
    end
end
local function routeBandLess(a,b)
    local x,y=Auto:RoutePriority(a),Auto:RoutePriority(b)
    if x~=y then return x<y end
    local ae,be=a.routeExpansion or 999,b.routeExpansion or 999
    if ae~=be then return ae<be end
    -- Immediate acquisitions and quick attempts share their own geographic bands irrespective of reset.
    if x<=2 then return nil end
    x=a.routeTier or 5
    -- Genuine limited opportunities are prioritized within their own tier.
    local u,v=a.limited==true,b.limited==true
    if u~=v then return u end
    if x>=4 and a.routeProgress~=b.routeProgress then
        if a.routeProgress==nil then return false end
        if b.routeProgress==nil then return true end
        return a.routeProgress>b.routeProgress
    end
end
function Auto:OrderRoute(eligible)
    local rank=state.priorityMigration and state.lockoutFresh and {} or state.routeRanks
    local original={}
    for i,a in ipairs(eligible) do original[a.key]=i end
    table.sort(eligible,function(a,b)
        local band=routeBandLess(a,b)
        if band~=nil then return band end
        local x,y=rank[a.key],rank[b.key]
        if x and y then return x<y end
        if x or y then return x~=nil end
        return original[a.key]<original[b.key]
    end)
end
-- Geography is based only on the recorded destination and native map
-- ancestry. Unknown continent/zone never merges unrelated destinations.
function Auto:RouteGeography(map,cache)
    if not number(map) or map<=0 then return nil,nil end
    if cache[map] then return cache[map][1],cache[map][2] end
    local original,zone,continent=map,nil,nil
    local seen={}
    for i=1,16 do
        if not number(map) or map<=0 or seen[map] then break end
        seen[map]=true
        local info=C_Map and call(C_Map.GetMapInfo,map)
        if not tbl(info) then break end
        if number(info.mapType) then
            if info.mapType==3 and not zone then zone=map end
            if info.mapType==2 then continent=map;break end
        end
        map=info.parentMapID
    end
    zone=zone or original
    cache[original]={zone,continent}
    return zone,continent
end
-- TT-152: acquisition effort is the outer itinerary boundary. Geography
-- groups farms only inside that tier. Map IDs stay exact for pins; only the
-- grouping key aliases geographically identical phases.
Auto.farmRegionMaps={
    [371]=424,[376]=424,[379]=424,[388]=424,[390]=424,[418]=424,[422]=424,[433]=424,[1530]=424,[504]=424,[424]=424,
    [862]=875,[863]=875,[864]=875,[1165]=875,[875]=875,
    [895]=876,[896]=876,[942]=876,[1161]=876,[876]=876,
    [249]=12,[1527]=12,[14]=13,[1244]=13,[62]=12,[554]=424,[1536]=1550,[1533]=1550,[1525]=1550,[1565]=1550,[1550]=1550,
}
Auto.farmZoneAliases={[1527]=249,[1530]=390,[1244]=14}
Auto.farmPhasedZones={[249]=true,[390]=true,[14]=true}
function Auto:FarmZone(map,cache)
    if not number(map) then return nil end
    local zone=self:RouteGeography(map,cache)
    return self.farmZoneAliases[map] or self.farmZoneAliases[zone] or zone
end
function Auto:FarmRegion(map,cache)
    if not number(map) then return nil end
    local zone,continent=self:RouteGeography(map,cache)
    local physical=self:FarmZone(map,cache)
    return self.farmRegionMaps[physical] or self.farmRegionMaps[zone] or self.farmRegionMaps[map] or continent or physical
end
Auto.maldraxxusFarmOrder={
    ["localsource:4:515"]=1,["remainingrare:162586"]=2,["remainingrare:162741"]=3,
    ["localsource:4:513"]=4,["remainingrare:168147"]=5,["theater:pool"]=6,
}
Auto.randomFarmToys={[424]=87215,[875]=168808,[876]=168807}
function Auto:FarmArrivalDistance(origin,a)
    local q=a and a.point
    if not spawnPointValid(origin) or not spawnPointValid(q) then return math.huge end
    local x=self:TravelWorldPoint(origin[1],origin[2]/100,origin[3]/100)
    local y=self:TravelWorldPoint(q[1],q[2]/100,q[3]/100)
    if x and y and x.continent==y.continent then
        return (x.x-y.x)^2+(x.y-y.y)^2
    end
    if origin[1]~=q[1] then return math.huge end
    local w,h
    if C_Map then w,h=call(C_Map.GetMapWorldSize,q[1]) end
    if not number(w) or not number(h) or w<=0 or h<=0 then w,h=1,1 end
    return (((q[2]-origin[2])*w)/100)^2+(((q[3]-origin[3])*h)/100)^2
end
function Auto:GroupFarmTier(eligible,player,arrivalRegion)
    local original,cache,regions,byRegion={},{},{},{}
    for i,a in ipairs(eligible) do original[a.key]=i end
    local ranks=not state.priorityMigration and state.routeRanks or {}
    local function stableLess(a,b)
        local ar,br=ranks and ranks[a.key],ranks and ranks[b.key]
        if ar and br and ar~=br then return ar<br end
        if ar~=nil and br==nil then return true end
        if br~=nil and ar==nil then return false end
        return original[a.key]<original[b.key]
    end
    -- Within one acquisition tier, keep physical zones together.
    -- Native ancestry handles submaps; explicit aliases handle known phases.
    local seed={}
    for _,a in ipairs(eligible) do seed[#seed+1]=a end
    table.sort(seed,stableLess)
    for _,a in ipairs(seed) do
        local zone=self:FarmZone(a.map,cache)
        local regionKey=self:FarmRegion(a.map,cache)
        if not zone or not regionKey then regions[#regions+1]={single=a}
        else
            local region=byRegion[regionKey]
            if not region then
                region={key=regionKey,zones={},byZone={}};byRegion[regionKey]=region
                regions[#regions+1]=region
            end
            local group=region.byZone[zone]
            if not group then
                group={zone=zone,actions={}};region.byZone[zone]=group
                region.zones[#region.zones+1]=group
            end
            group.actions[#group.actions+1]=a
        end
    end
    local currentRegion=player and self:FarmRegion(player.map,cache)
    local currentZone=player and self:FarmZone(player.map,cache)
    local origin=player and number(player.px) and number(player.py) and {player.map,player.px,player.py} or nil
    local ordered={}
    local function append(a) ordered[#ordered+1]=a end
    local function nearestIndex(actions,from)
        local best=1
        if not from then return best end
        local distance=self:FarmArrivalDistance(from,actions[1])
        for i=2,#actions do
            local d=self:FarmArrivalDistance(from,actions[i])
            if d<distance then best,distance=i,d end
        end
        return best
    end
    if player and not arrivalRegion and currentRegion and byRegion[currentRegion] then
        for i,region in ipairs(regions) do
            if region.key==currentRegion then table.remove(regions,i);table.insert(regions,1,region);break end
        end
    end
    for _,region in ipairs(regions) do
        if region.single then append(region.single)
        else
            local optimize=player~=nil and (not arrivalRegion or region.key==arrivalRegion)
            local entryOrigin=optimize and currentRegion==region.key and origin or nil
            local pendingZones=region.zones
            while #pendingZones>0 do
                local best,dist=1,math.huge
                if entryOrigin then
                    for i,g in ipairs(pendingZones) do
                        local d=math.huge
                        if g.zone==self:FarmZone(entryOrigin[1],cache) then d=-1
                        else
                            for _,a in ipairs(g.actions) do d=math.min(d,self:FarmArrivalDistance(entryOrigin,a)) end
                        end
                        if d<dist then best,dist=i,d end
                    end
                end
                local g=table.remove(pendingZones,best)
                local list=g.actions
                if g.zone==1536 then
                    -- Preserve Ryan's explicit loop and omit ineligible farms.
                    table.sort(list,function(a,b)
                        local ar,br=self.maldraxxusFarmOrder[a.key] or 999,self.maldraxxusFarmOrder[b.key] or 999
                        if ar~=br then return ar<br end
                        return stableLess(a,b)
                    end)
                    local needsConductor=false
                    for _,a in ipairs(list) do
                        if a.key=="remainingrare:162741" or a.key=="remainingrare:168147" then needsConductor=true end
                    end
                    if needsConductor and self.maldraxxusFarmOrder[list[1].key] then
                        list[1].detail="Before this Maldraxxus loop, visit the Anima Conductor at the Seat of the Primus; channel the required House of Constructs and/or Theater of Pain destination if eligible. "..(list[1].detail or "")
                    end
                    for _,a in ipairs(list) do append(a) end
                    if optimize and spawnPointValid(list[#list].point) then entryOrigin=list[#list].point end
                else
                    local from=optimize and entryOrigin or nil
                    if optimize and not from then
                        local travel=self:ClosestTravel(list[1],player.map,player.faction)
                        if travel and travel.arrivalMap and number(travel.arrivalX) and number(travel.arrivalY) then
                            from={travel.arrivalMap,travel.arrivalX*100,travel.arrivalY*100}
                        end
                    end
                    -- Keep each actual version of a phased zone contiguous
                    -- on every rebuild, without changing its navigation map.
                    local phaseOrder,phases={},{}
                    for _,a in ipairs(list) do
                        local phase=self.farmPhasedZones[g.zone] and a.map or g.zone
                        if not phases[phase] then phases[phase]={};phaseOrder[#phaseOrder+1]=phase end
                        phases[phase][#phases[phase]+1]=a
                    end
                    if from and phases[from[1]] and phaseOrder[1]~=from[1] then
                        for i,v in ipairs(phaseOrder) do if v==from[1] then table.remove(phaseOrder,i);table.insert(phaseOrder,1,v);break end end
                    end
                    -- TT-157: search original Uldum before switching to Ishak.
                    -- Apply only when both specific farms are admitted.
                    if g.zone==249 and phases[249] and phases[1527] then
                        local figurines,ishak
                        for _,a in ipairs(phases[249]) do
                            if a.key=="figurine:4:98" then figurines=true;break end
                        end
                        for _,a in ipairs(phases[1527]) do
                            if a.key=="remainingrare:157134" then ishak=true;break end
                        end
                        if figurines and ishak then
                            for i,phase in ipairs(phaseOrder) do
                                if phase==249 then table.remove(phaseOrder,i);table.insert(phaseOrder,1,phase);break end
                            end
                        end
                    end
                    for _,phase in ipairs(phaseOrder) do
                        local pending=phases[phase]
                        while #pending>0 do
                            local a=table.remove(pending,nearestIndex(pending,from));append(a)
                            if optimize and spawnPointValid(a.point) then from=a.point end
                        end
                    end
                    if optimize then entryOrigin=from end
                end
            end
        end
    end
    for i,a in ipairs(ordered) do eligible[i]=a end
end
-- Partition before geographic optimization, including on saved-route
-- rebuilds and actual random-wormhole arrivals. Never let a local slow
-- farm pull its tier ahead of a faster remote acquisition.
function Auto:GroupRoute(eligible,player,arrivalRegion)
    local tiers={}
    for _,a in ipairs(eligible) do
        local tier=self:RoutePriority(a)
        tiers[tier]=tiers[tier] or {}
        tiers[tier][#tiers[tier]+1]=a
    end
    local n=0
    for tier=1,5 do
        local group=tiers[tier]
        if group then
            self:GroupFarmTier(group,player,arrivalRegion)
            for _,a in ipairs(group) do n=n+1;eligible[n]=a end
        end
    end
end
function Auto:RememberRoute(eligible)
    local admitted={}
    for _,a in ipairs(eligible) do
        admitted[a.key]=true
        if not state.routeRanks[a.key] then
            state.routeKeys[#state.routeKeys+1]=a.key
            state.routeRanks[a.key]=#state.routeKeys
        end
    end
    -- Repair old split itineraries and insert newly admitted same-zone farms.
    -- Leave temporarily absent keys in their existing slots so lockout and
    -- collection reconciliation retain the exact selection/successor history.
    local n=0
    for i,key in ipairs(state.routeKeys) do
        if admitted[key] then
            n=n+1
            state.routeKeys[i]=eligible[n].key
        end
    end
    for i,key in ipairs(state.routeKeys) do state.routeRanks[key]=i end
end
function Auto:ClearRouteOrder()
    state.routeRanks={};state.routeKeys={}
    if state.routeStore then state.routeStore.keys=state.routeKeys end
end
function Auto:NextRouteIndex(eligible,previous)
    local rank=previous and state.routeRanks[previous]
    if rank then
        for i,a in ipairs(eligible) do
            if (state.routeRanks[a.key] or math.huge)>rank then return i end
        end
    end
    return 1
end
-- Achievement rewards belong to Ryan's separate achievement addon.
-- A vendor unlock, an actual treasure/drop or a companion prerequisite
-- is not an achievement-awarded mount just because it references an ID.
Auto.achievementRewardRules={
    encounter_criteria=true,criterion_quest=true,criterion_nav=true,mount_meta=true,
    pandaren_rep=true,stables=true,heirloom=true,ratstallion=true,toy=true,
    demon_criterion=true,vision=true,mage_tower=true,derby=true,haranir_recruit=true,
    phase_orbs=true,soiree=true,research=true,solo_nemesis=true,
}
Auto.blockedAchievementRefs={
    ["1:73"]=true,["1:99"]=true,["1:101"]=true,["1:102"]=true,["1:106"]=true,["1:107"]=true,
    ["1:116"]=true,["1:118"]=true,["1:121"]=true,["1:130"]=true,["1:133"]=true,["1:134"]=true,
    ["1:135"]=true,["1:136"]=true,["2:5"]=true,["2:94"]=true,["2:103"]=true,
    ["2:249"]=true,["2:250"]=true,["2:251"]=true,["2:295"]=true,["2:384"]=true,
    ["2:407"]=true,["2:427"]=true,["2:447"]=true,["3:164"]=true,["3:271"]=true,
    ["4:372"]=true,["4:373"]=true,["5:518"]=true,["5:519"]=true,["5:664"]=true,
}
function Auto:IsAchievementPath(p)
    return p.kind=="milestone" or p.kind=="torghast_trial"
        or (p.achievement and self.achievementRewardRules[p.rule]==true)
        or (p.kind=="blocked" and self.blockedAchievementRefs[p.ref]==true)
end
function Auto:AchievementFarmExclusions()
    local paths,only,other={},{},{}
    for _,p in ipairs(Data.paths) do
        if self:IsAchievementPath(p) then paths[p.ref]=true;only[p.spell]=true
        else other[p.spell]=true end
    end
    for spell in pairs(other) do only[spell]=nil end
    return paths,only
end
local function build()
    Auto:LoadRouteOrder()
    local c=collection()
    local player=snapshotPlayer()
    local achievementPaths,achievementOnly=Auto:AchievementFarmExclusions()
    local arrivalRegion,arrivalTier
    if state.lockoutFresh and state.pendingFarmArrival then
        local region=Auto:FarmRegion(player.map,{})
        if region==state.pendingFarmArrival.region and region~=state.pendingFarmArrival.from then
            arrivalTier=state.pendingFarmArrival.tier
            arrivalRegion=region;state.pendingFarmArrival=nil
        end
    end
    state.seasonDungeons=Auto:SnapshotSeasonDungeons()
    local offers=merchant(player)
    local saves=savedInstances()
    local worldSaves=savedWorldBosses()
    local actions,byKey={},{}
    local blocked,waiting,known=0,0,0
    local milestone
    local pathStatus, pathsBySpell, pathDetail, achievementCache, pathByRef={},{},{},{},{}
    local freeReady,freeChosen,freeSpell={},{},{}
    for _,p in ipairs(Data.paths) do
        local col=c.bySpell[p.spell]
        if p.kind=="free_claim" and not achievementPaths[p.ref] and col and not col.owned and freeClaimReady(p) then
            freeReady[p.ref]=true;freeSpell[p.spell]=true
            local selected=freeChosen[p.choiceGroup]
            if not selected or p.spell<selected.spell then freeChosen[p.choiceGroup]=p end
        end
    end
    local crafts=observedCrafts()
    local paragonCache={}
    local ownedClaims=ownedMountClaims(c)
    for spell,claim in pairs(ownedClaims) do
        if claim.usable and not achievementOnly[spell] then
            add(actions,byKey,{ref='owned:'..spell,spell=spell},c.bySpell[spell],"learn:"..claim.item,1,"Learn owned mount","Exact unambiguous catalog mount item in carried bags; usable now. Learn manually and confirm collection.",nil)
        end
    end
    for _,p in ipairs(Data.paths) do
        local col=c.bySpell[p.spell]
        pathByRef[p.ref]=p
        pathsBySpell[p.spell]=pathsBySpell[p.spell] or {}
        table.insert(pathsBySpell[p.spell],p)
        pathStatus[p.ref]=col and (col.owned and "Collected" or "Needs verification") or "Collection unknown"
        if col and not col.owned and achievementPaths[p.ref] then
            pathStatus[p.ref]="Excluded";pathDetail[p.ref]="Achievement-awarded mount: handled by your achievement addon."
        elseif col and not col.owned then
            known=known+1
            local point=selectPoint(p.points,player)
            local made=false
            local locked=false
            local needsPrereq=false
            local conditional=false
            local reason=p.reason or "Exact source eligibility or progression is not established."
            local ownedClaim=ownedClaims[p.spell]
            local residual=Data.remainingEvidence and Data.remainingEvidence[p.ref]
            if ownedClaim then
                if ownedClaim.usable then made=true else reason="Exact mount item already held; current usability not confirmed. Do not farm a duplicate." end
            elseif Auto:SeasonDungeonReason(p) then
                reason=Auto:SeasonDungeonReason(p);needsPrereq=true
            elseif p.kind=="advanced_family" then
                local step,why,prereq,sourceLocked=advancedFamily(p,player,point,achievementCache,crafts,col,offers,saves,worldSaves)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,costs=step.costs,map=step.map or (step.point and step.point[1]),limited=step.limited,resetBand=step.resetBand})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq==true;locked=sourceLocked==true end
            elseif p.kind=="progress_family" then
                if p.rule~="mount_meta" then
                    local step,why,prereq,sourceLocked=progressFamily(p,player,offers,point,saves,achievementCache)
                    if step then
                        add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,costs=step.costs,map=step.map or (step.point and step.point[1]),limited=step.limited,resetBand=step.resetBand})
                        made=true;conditional=not step.verified
                    else reason=why or reason;needsPrereq=prereq==true;locked=sourceLocked==true end
                else needsPrereq=true;reason="Progress exact uncollected child routes; no independent meta destination." end
            elseif p.kind=="residual_action" then
                local step,why,prereq,sourceLocked=remainingAction(p,player,offers,point,saves)
                if step and step.poolVisits then
                    for _,visit in ipairs(step.poolVisits) do
                        local detail=Auto:ApproachNote(player,visit.point[1]).."Verified unused mount-loot opportunity. Find the rare, confirm access and combat capability; shared mount drops are random."
                        if visit.lootReset=="event_daily" then detail=detail.." The matching event rare is currently observed." end
                        if visit.note then detail=detail.." "..visit.note end
                        add(actions,byKey,p,col,"remainingrare:"..visit.npc,7,visit.name,detail,visit.point,
                            {conditional=true,map=visit.point[1],rareApproach=true,rarePool=true,rareNPC=visit.npc,rareName=visit.name,lootReset=visit.lootReset})
                    end
                    made=true;conditional=true
                elseif step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,costs=step.costs,map=step.map or (step.point and step.point[1]),limited=step.limited,resetBand=step.resetBand})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq==true;locked=sourceLocked==true end
            elseif p.kind=="blocked" and residual and residual.spell==p.spell and residual.quest and residual.item then
                local detail,ready=questAction({quest=residual.quest,rewardItem=residual.item,claimOnly=true})
                if detail and ready then
                    add(actions,byKey,p,col,"residualquest:"..residual.quest,1,"Claim exact observed mount reward",detail,nil)
                    made=true
                end
            elseif p.kind=="vendor" then
                if freeSpell[p.spell] then
                    needsPrereq=true;reason="An observed free reward choice is available; resolve that choice before spending."
                elseif offers and offers.npc==p.npc then
                    local offer=offers.items[p.item]
                    if offer then
                        add(actions,byKey,p,col,"buy:"..p.npc..":"..p.item,p.limited and 0 or 1,
                            "Ready to purchase","Exact live offer and available funds confirmed. Buy manually.",point,{gold=offer.gold,limited=p.limited,costs=offer.costs})
                        made=true
                    end
                elseif p.rotating then
                    local achievement=p.requireAchievement
                    local aid,complete
                    if achievement then local id,_,_,done=call(GetAchievementInfo,achievement);aid,complete=id,done end
                    local affordability=costState(player,p.costs)
                    if achievement and number(aid) and aid==achievement and boolean(complete) and not complete then
                        needsPrereq=true;reason="Required achievement "..achievement.." is incomplete."
                    elseif not achievement or not number(aid) or aid~=achievement or not boolean(complete) then
                        reason="Exact achievement/vendor entitlement not established."
                    elseif affordability==false then
                        needsPrereq=true;reason="Required currency or gold is not available."
                    elseif affordability==true then
                        local zone=player.map
                        local destination
                        if zone==2599 or zone==2600 then
                            for _,q in ipairs(p.points or {}) do if q[1]==zone then destination=q;break end end
                        end
                        destination=destination or {2405,51.43,71.33}
                        local detail=(zone==2599 or zone==2600)
                            and "Observed current Showdown zone; check Kifaan's exact live offer before purchasing."
                            or "Use the shared Greater Void Portal; its active destination is not inferred from world quest counts. Unlock access first if required."
                        add(actions,byKey,p,col,"showdown:"..tostring(destination[1])..":"..p.item,5,
                            (zone==2599 or zone==2600) and "Verify Kifaan's offer" or "Check active Showdown portal",
                            detail,destination,{conditional=true,costs=p.costs})
                        made=true;conditional=true;reason=detail
                    else reason="Currency balance unavailable." end
                else
                    local gate,missing=remoteGates(p,player)
                    local affordability=costState(player,p.costs)
                    if gate==false or affordability==false then
                        needsPrereq=true
                        if missing and missing.info then
                            reason="Reputation requirement: "..(missing.info.label or
                                (tostring(missing.info.current or "?").."/"..tostring(missing.info.required or "?").." "..(missing.info.unit or "standing")))
                        elseif affordability==false then
                            local parts={}
                            for _,cost in ipairs(p.costs or {}) do
                                if cost[1]=="g" then
                                    if player.money and player.money<cost[2] then parts[#parts+1]=string.format("Gold %.0f/%.0f",player.money/10000,cost[2]/10000) end
                                else
                                    local have=amount(player,cost[1],cost[2])
                                    if have and have<cost[3] then parts[#parts+1]=string.format("%s %d: %d/%d",cost[1]=="c" and "Currency" or "Item",cost[2],have,cost[3]) end
                                end
                            end
                            reason=#parts>0 and table.concat(parts,", ") or "Cost or approved gold cap not satisfied."
                        else reason="Character, faction, class or other recorded prerequisite not satisfied." end
                    end
                    if gate==true and affordability==true then
                        add(actions,byKey,p,col,"vendor:"..p.npc..":"..p.item,2,"Visit vendor",
                            "Recorded cost and requirements are affordable; verify the actual offer before buying.",point,{conditional=true,costs=p.costs})
                        made=true;conditional=true
                    elseif missing and p.progressRule=="nagrand_ogres" and missing.info.unlocked
                        and ((missing.id==941 and player.faction=="Horde") or (missing.id==978 and player.faction=="Alliance")) and player.legacy then
                        add(actions,byKey,p,col,"rep:"..missing.id,5,"Build Outland Nagrand reputation",
                            "Kill eligible Nagrand ogres solo and turn in Obsidian Warbeads. "..(missing.info.label or "Exalted required")..". Turn-in location shown, not an assumed farm spawn.",point)
                        made=true
                    else
                        local step=Auto:VendorProgress(p,player,gate,missing)
                        if step then
                            add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,nil,{conditional=true,map=step.map})
                            made=true;conditional=true
                        end
                    end
                end
            elseif p.kind=="instance" and player.legacy then
                local label,boss=instanceIdentity(p)
                local unknownMode=false
                for _,mode in ipairs(Auto:InstanceModes(p)) do
                    local eligible=instanceState(p,mode,saves,boss)
                    if eligible==true then
                        local activity="instance:"..p.instance..":"..mode
                        local detail=(p.fresh and "" or boss and ("Boss: "..boss..". ") or "Find the recorded mount encounter in the Adventure Guide. ")
                            ..(p.condition or "Mount drop chance unknown.")
                        if p.approach then detail=detail.." Waypoint is an entrance approach." end
                        if mode==1 then detail=detail.." Reset outside; entry cap may apply." end
                        if p.shared and #p.modes>1 then detail=detail.." Other shared difficulties may lock after this attempt." end
                        local a=add(actions,byKey,p,col,activity,p.guaranteed and 3 or (mode==1 and 6 or 4),
                            label.." · "..modeLabel(mode),detail,point,{mode=mode,instance=p.instance,detailSet={}})
                        if not a.detailSet[detail] then
                            if a.detail~=detail then a.detail=a.detail.."\n"..detail end
                            a.detailSet[detail]=true
                        end
                        made=true
                        break
                    elseif eligible==false then locked=true
                    else unknownMode=true end
                end
                if unknownMode and not made then
                    locked=false
                    if not saves then reason="Fresh saved-instance list unavailable."
                    elseif not saves.complete then reason="Saved-instance list contains an unreadable instance ID."
                    else reason="Matching instance save or encounter state unresolved." end
                elseif locked and not made then reason="All supported instance difficulties are locked." end
            elseif p.kind=="world_boss" and player.legacy then
                local eligible=worldBossState(p,worldSaves)
                if eligible==true and point then
                    add(actions,byKey,p,col,"world:"..p.worldBoss,4,p.boss.." · Weekly world boss",
                        "No matching saved weekly loot lockout. Find the actual spawn and check loot eligibility; drop chance unknown.",point,{worldBoss=p.worldBoss})
                    made=true
                elseif eligible==false then locked=true;reason="Weekly world boss already looted."
                elseif not worldSaves then reason="Fresh saved-world-boss list unavailable."
                elseif not worldSaves.complete then reason="Saved-world-boss list contains an unreadable row."
                elseif not point then reason="Recorded world boss location unavailable." end
            elseif p.kind=="daily_rare" and player.legacy and C_QuestLog then
                local used=call(C_QuestLog.IsQuestFlaggedCompleted,p.flag)
                if boolean(used) and not used and point then
                    add(actions,byKey,p,col,"rare:"..p.npc..":"..p.flag,4,"Daily rare · shared cage",
                        "Recorded daily flag is incomplete; check actual spawn and loot eligibility. One shared cage opportunity, not one per mount.",point)
                    made=true
                elseif boolean(used) and used then locked=true end
            elseif p.kind=="hunt" and player.legacy and point then
                add(actions,byKey,p,col,"hunt:"..p.npc,7,"Search for rare",p.condition,point)
                made=true
            elseif p.kind=="free_claim" then
                if freeReady[p.ref] and freeChosen[p.choiceGroup]==p then
                    add(actions,byKey,p,col,"free:"..p.choiceGroup,1,"Claim one free mount",
                        "Exact uncollected reward is available on a turn-in-ready quest. Choose this one manually; the alternative colors are not additional free claims.",point)
                    made=true
                elseif freeReady[p.ref] then
                    needsPrereq=true;reason="Another uncollected reward in this one-choice group is prioritized; reevaluate after the claim."
                else reason="Exact free reward is not observed on a ready quest." end
            elseif p.kind=="paragon" then
                local held=amount(player,"i",p.cacheItem)
                if number(held) and held>0 then
                    add(actions,byKey,p,col,"cacheitem:"..p.cacheItem,3,"Open owned reputation cache",
                        "Exact source container is in your bags. Open it manually; mount reward is random, and this is one shared cache opportunity.",nil,{conditional=true})
                    made=true;conditional=true
                else
                    if paragonCache[p.paragonFaction]==nil then
                        paragonCache[p.paragonFaction]=paragonObserved(p) or false
                    end
                    local obs=paragonCache[p.paragonFaction]
                    local active=C_QuestLog and call(C_QuestLog.IsOnQuest,p.quest)
                    local ready=C_QuestLog and call(C_QuestLog.ReadyForTurnIn,p.quest)
                    if obs and obs.pending and boolean(active) and active and boolean(ready) and ready then
                        add(actions,byKey,p,col,"cache:"..p.quest,3,"Claim available reputation cache",
                            "Exact faction reward quest and pending cache are confirmed. Follow the quest marker; one random cache, not one per mount.",nil,{conditional=true})
                        made=true;conditional=true
                    elseif obs and obs.pending then
                        reason="Exact faction cache is pending; locate its quartermaster in "..(mapName(p.zoneMap) or "the recorded zone")..". Quest turn-in not observed ready."
                    elseif obs and not obs.low then
                        needsPrereq=true;reason=string.format("Live paragon progress %d/%d; %d reputation remaining. Eligible solo reputation activity still needs a source-specific route.",obs.current,obs.threshold,obs.threshold-obs.current)
                    else reason="Exact current paragon eligibility is not established." end
                end
            elseif p.kind=="cache_claim" then
                -- Exact live active, turn-in-ready paragon quest; this is a cache opportunity, not a guaranteed mount.
                local active=C_QuestLog and call(C_QuestLog.IsOnQuest,p.quest)
                local ready=C_QuestLog and call(C_QuestLog.ReadyForTurnIn,p.quest)
                if boolean(active) and active and boolean(ready) and ready then
                    add(actions,byKey,p,col,"cache:"..p.quest,3,"Claim available reputation cache",
                        "Turn in the observed ready cache quest using the game's quest marker. Mount reward is random; one shared claim for all listed rewards.",nil,{conditional=true})
                    made=true;conditional=true
                else
                    reason="Exact reputation cache quest is not observed active and ready. Do not assume an available cache or eligible reputation grind."
                end
            elseif p.kind=="quest_progress" then
                if p.ref=="4:631" and p.spell==451489 then
                    local step,why,prereq=Auto:SiesbargRoute(p,player)
                    if step then
                        add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=true,costs=step.costs,map=step.map or (step.point and step.point[1])})
                        made=true;conditional=true
                    else reason=why or reason;needsPrereq=prereq==true end
                else
                    local detail,ready=questAction(p)
                    if detail then
                        add(actions,byKey,p,col,"progress:"..p.quest,5,
                            ready and "Turn in observed progression quest" or "Continue observed solo progression quest",
                            detail.." This is a source-specific progression step, not proof of mount entitlement.",nil,{conditional=true})
                        made=true;conditional=true
                    else
                        reason="Exact progression quest is not observed active with an actionable objective."
                    end
                end
            elseif p.kind=="observed_family" then
                local step,why,prereq,sourceLocked=observedFamily(p,player,offers,point)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,costs=step.costs,map=step.map or (step.point and step.point[1])})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq==true;locked=sourceLocked==true end
            elseif p.kind=="gated_exchange" or p.kind=="assault_cache" or p.kind=="class_unlock" or p.kind=="torghast_trial" then
                local step,why,prereq
                if p.kind=="gated_exchange" then step,why,prereq=gatedExchange(p,player,offers,point)
                elseif p.kind=="assault_cache" then step,why,prereq=earnedAssault(p,player)
                elseif p.kind=="class_unlock" then step,why,prereq=classUnlock(p,player)
                else step,why,prereq=torghastTrial(p,player,point) end
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,costs=step.costs})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq or false end
            elseif p.kind=="craft_observed" or p.kind=="component_combine" or p.kind=="owned_cache" or p.kind=="fishing_source" then
                local step,why,prereq=inventorySource(p,player,crafts)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,map=step.map,costs=step.costs})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq or false end
            elseif p.kind=="local_source" then
                local step,why,prereq,sourceLocked=localSource(p,player,point)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=not step.verified,map=step.map or (step.point and step.point[1]),costs=step.costs})
                    made=true;conditional=not step.verified
                else reason=why or reason;needsPrereq=prereq or false;locked=sourceLocked==true end
            elseif p.kind=="earned_exchange" then
                local live,why=earnedExchange(p,player,offers)
                if live~=nil then
                    local detail=string.format("Already own the required %d exchange item(s). One recommendation per shared budget; recheck after spending. No PvP farming.",p.quantity)
                    if live then
                        add(actions,byKey,p,col,"earned:"..p.item,1,"Claim exact earned exchange",detail,point,{gold=p.gold,costs={{"g",p.gold},{"i",p.resource,p.quantity}}})
                        made=true
                    elseif point then
                        add(actions,byKey,p,col,"earned:"..p.item,2,"Check earned exchange vendor",
                            detail.." Verify actual offer and cost before buying.",point,{conditional=true,costs={{"g",p.gold},{"i",p.resource,p.quantity}}})
                        made=true;conditional=true
                    end
                else reason=why or reason;needsPrereq=true end
            elseif p.kind=="staged_reward" then
                local step,why,prereq=stagedReward(p,player)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,nil,{conditional=true})
                    made=true;conditional=true
                else reason=why or reason;needsPrereq=prereq or false end
            elseif p.kind=="recruitment_progress" then
                local step,why,prereq=recruitmentAction(p,player,point)
                if step then
                    add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=true})
                    made=true;conditional=true
                else reason=why or reason;needsPrereq=prereq or false end
            elseif p.kind=="zone_drop" or p.kind=="zenet" or p.kind=="world_quest_reward" then
                -- A known exact mount-teaching item already owned takes precedence
                -- over another farm; never treat a market listing as owned.
                local held=amount(player,"i",p.rewardItem)
                local usable=C_Item and call(C_Item.IsUsableItem,p.rewardItem)
                if number(held) and held>0 then
                    if boolean(usable) and usable then
                        add(actions,byKey,p,col,"learn:"..p.rewardItem,1,"Learn owned mount",
                            "The exact mount item is in your bags and is usable. Learn it manually; the collection observation controls completion.",nil)
                        made=true
                    else reason="Exact mount item is in bags, but current usability is not confirmed. Do not farm another copy." end
                elseif not number(held) or held~=0 then
                    reason="Exact mount item count unavailable."
                elseif p.kind=="zone_drop" then
                    if player.legacy and number(p.zoneMap) then
                        local mobs=({[864]="eligible Faithless Sethrak and Sethrak Relic Hunters",[863]="Nazmir Loa-Gutter Drudges",
                            [896]="eligible Drustvar Hexthralled mobs",[942]="Stormsong Shipwright Turncoats, Brinebrawn Cannoneers or Stormfused Strikesmiths"})[p.zoneMap]
                        if mobs then
                            add(actions,byKey,p,col,"zonedrop:"..p.ref,7,"Farm zone drop",
                                Auto:ApproachNote(player,p.zoneMap).."Defeat "..mobs.." independently. Ordinary mob drops are random; recorded farming locations do not guarantee current spawns or loot. No daily rare flag, fixed time or auction price assumed.",point and point[1]==p.zoneMap and point or nil,{map=p.zoneMap})
                            made=true
                        end
                    else reason="Current source-zone access or legacy solo character gate not established." end
                elseif p.kind=="zenet" then
                    local egg=amount(player,"i",p.egg)
                    if not number(egg) or egg<0 then reason="Zenet Egg inventory state unavailable."
                    elseif egg>0 then
                        needsPrereq=true;reason="Zenet Egg is incubating. Wait for the actual mount item to appear; seven days is calendar time, not active work. Do not refarm."
                    elseif Auto:RareLootState(p.lootReset,p.flag)~=true then
                        needsPrereq=true;reason="Zenet Avis mount-egg loot entitlement is not verified."
                    elseif player.legacy and point and point[1]==p.zoneMap then
                        add(actions,byKey,p,col,"zenet:"..p.npc,5,"Check Zenet Avis",
                            Auto:ApproachNote(player,p.zoneMap).."No Zenet Egg or mount item in bags. Check the recorded rare spawn and actual loot eligibility. Obtain the egg if independently eligible; do not assume a daily reset or guarantee.",point,{conditional=true})
                        made=true;conditional=true
                    else reason="Observed Ohn'ahran Plains access or legacy solo character gate required before checking Zenet Avis." end
                elseif p.kind=="world_quest_reward" then
                    local unlocked=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,p.unlockQuest)
                    local active=C_TaskQuest and call(C_TaskQuest.IsActive,p.quest)
                    local world=C_QuestLog and call(C_QuestLog.IsWorldQuest,p.quest)
                    local loaded=call(HaveQuestRewardData,p.quest)
                    if not boolean(unlocked) then reason="Exact secret unlock quest state unavailable."
                    elseif not unlocked then
                        local step,why=Auto:KosumothStage(p,player)
                        if step then
                            add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=true})
                            made=true;conditional=true
                        else needsPrereq=true;reason=why end
                    elseif boolean(active) and active and boolean(world) and world and boolean(loaded) and loaded then
                        local n=call(GetNumQuestLogRewards,p.quest)
                        local matches=0
                        if number(n) and n>=1 and n<=20 then
                            for i=1,n do
                                local _,_,_,_,_,itemID=call(GetQuestLogRewardInfo,i,p.quest)
                                if number(itemID) and itemID==p.rewardItem then matches=matches+1 end
                            end
                        end
                        if matches==1 and player.legacy then
                            local zone=C_TaskQuest and call(C_TaskQuest.GetQuestZoneID,p.quest)
                            local x,y
                            if number(zone) and zone==p.zoneMap then x,y=call(C_TaskQuest.GetQuestLocation,p.quest,zone) end
                            if number(x) and number(y) and x>0 and x<=1 and y>0 and y<=1 then
                                add(actions,byKey,p,col,"worldquest:"..p.quest,0,"Complete mount-reward world quest",
                                    "Exact active Kosumoth quest and mount item reward observed. Complete the encounter independently if solo-eligible before rotation ends; do not repeat for the pet reward.",{zone,x*100,y*100},{conditional=true,limited=true})
                                made=true;conditional=true
                            else reason="Exact mount reward observed; current quest map/coordinate identity unavailable. Use the native quest marker if accessible." end
                        else reason="Exact mount reward or legacy solo character eligibility not established; pet rotation is not actionable." end
                    else reason="Exact active world quest and loaded current reward are not observed; wait for positive evidence, not a guessed rotation date." end
                end
            elseif p.kind=="incubation" then
                -- Exact paired container IDs; never estimate remaining incubation time
                -- or assume an absent bag item proves an unused loot entitlement.
                local cracked=amount(player,"i",p.hatched)
                local incubating=amount(player,"i",p.egg)
                if number(cracked) and cracked>0 then
                    add(actions,byKey,p,col,"eggopen:"..p.hatched,1,"Open hatched mount egg",
                        "Exact hatched container is in your bags. Open manually; shared color drops can duplicate and are not guaranteed distinct mounts.",nil,{conditional=true})
                    made=true;conditional=true
                elseif not number(cracked) or not number(incubating) then
                    reason="Exact egg inventory state unavailable; do not route repeat farming."
                elseif incubating>0 then
                    needsPrereq=true;reason="Exact unhatched egg is in your bags. Incubation is calendar time; wait for the actual hatched item, then reopen or refresh the planner. No additional farm recommended for this shared egg."
                elseif cracked==0 and incubating==0 and p.eggFamily=="fel" then
                    local step,why=Auto:FelEggRoute(player)
                    if step then
                        add(actions,byKey,p,col,step.key,step.priority,step.title,step.detail,step.point,{conditional=true})
                        made=true;conditional=true
                    else reason=why end
                elseif cracked==0 and incubating==0 and player.legacy and number(p.zoneMap) then
                    if p.eggFamily=="primal" then
                        add(actions,byKey,p,col,"eggfarm:"..p.egg,5,"Farm Primal Egg",
                            Auto:ApproachNote(player,p.zoneMap).."Neither egg in bags. Defeat eligible Isle of Giants dinosaurs solo until a Primal Egg drops; stop farming when obtained. No fixed drop rate or reset assumed.",nil,{map=p.zoneMap})
                        made=true
                    elseif p.eggFamily=="blight" then
                        add(actions,byKey,p,col,"eggfarm:"..p.egg,5,"Farm Blight-Touched Egg",
                            Auto:ApproachNote(player,p.zoneMap).."Neither egg in bags. Defeat eligible Maldraxxus flayedwing mobs solo; stop once the egg is obtained. Recorded farm locations do not guarantee current spawns, loot eligibility or rate.",point and point[1]==p.zoneMap and point or nil,{map=p.zoneMap})
                        made=true
                    else reason="No supported local incubation source is established." end
                else reason="Neither egg observed in bags. Source-specific solo farming access or current source zone not established." end
            elseif p.kind=="interaction" then
                local nextStep,why,prereq=interactionAction(p,player,point)
                if nextStep then
                    add(actions,byKey,p,col,"interaction:"..p.ref..":"..nextStep.key,nextStep.priority,
                        nextStep.title,nextStep.detail,nextStep.point,{conditional=true,limited=nextStep.limited,costs=nextStep.costs,map=nextStep.map or (nextStep.point and nextStep.point[1])})
                    made=true;conditional=true
                else reason=why or reason;needsPrereq=prereq==true end
            elseif p.kind=="figurine_search" and player.legacy and point and point[1]==249 then
                -- TT-159: the provisional travel target is also the fixed first site.
                local first=p.ref=="4:98" and p.points[1] or point
                add(actions,byKey,p,col,"figurine:"..p.ref,7,"Search original Uldum figurines",Auto:ApproachNote(player,249)..p.condition,first,{conditional=true})
                made=true;conditional=true
            elseif p.kind=="quest" then
                local detail,ready=questAction(p)
                if detail then
                    add(actions,byKey,p,col,"quest:"..p.quest,ready and 1 or 5,
                        ready and "Quest turn-in ready" or "Continue active solo prerequisite",detail,nil)
                    made=true
                end
            elseif p.kind=="milestone" then
                local m=milestoneProgress(p,col)
                if m and (not milestone or m.percent>milestone.percent) then milestone=m end
            end
            if not made and not ownedClaim and p.kind=="blocked" and residual and residual.spell==p.spell and residual.achievement then
                local observed=achievementSnapshot(achievementCache,residual.achievement)
                if observed.readyQuest then
                    add(actions,byKey,p,col,"achievementquest:"..observed.readyQuest,3,"Turn in ready achievement prerequisite","Exact missing quest criterion is active and ready for turn-in. Use the native quest marker; this progresses the achievement, not a guaranteed mount.",nil,{conditional=true})
                    made=true;conditional=true
                end
            end
            if made then pathStatus[p.ref]=conditional and "Check availability" or "Ready to attempt"
            elseif locked then pathStatus[p.ref]="Locked";waiting=waiting+1;blocked=blocked+1;reason="Observed matching active loot/instance lockout."
            elseif needsPrereq then pathStatus[p.ref]="Prerequisites needed";blocked=blocked+1
            else
                blocked=blocked+1
                if p.kind=="quest" and p.claimOnly then reason="Exact quest mount reward is not currently observed ready for turn-in." end
                if p.kind=="instance" and not player.legacy then reason="Legacy solo character eligibility not established." end
                if p.kind=="instance" and player.legacy and not saves and p.modes[1]~=1 then reason="Waiting for fresh saved-instance information." end
            end
            local guide=Data.guidance and Data.guidance[p.ref]
            if not made and residual and residual.spell==p.spell and residual.achievement and (not guide or guide.achievement~=residual.achievement) then
                local id=residual.achievement
                local observation=achievementSnapshot(achievementCache,id).summary
                if observation then reason=observation..". "..reason end
            end
            if not made and guide and guide.spell==p.spell then
                if guide.achievement then
                    local observation=achievementSnapshot(achievementCache,guide.achievement).summary
                    if observation then reason=observation..". "..reason end
                end
                reason=reason.." Source guidance: "..guide.rule
            end
            pathDetail[p.ref]=reason
        end
    end
    for _,p in ipairs(Data.paths) do
        if not achievementPaths[p.ref] and p.kind=="progress_family" and p.rule=="mount_meta" and c.bySpell[p.spell] and not c.bySpell[p.spell].owned then linkMountMeta(actions,p,achievementCache,c,pathDetail) end
    end
    linkAchievementDependencies(actions,achievementCache,c,pathDetail)
    local eligible={}
    for _,a in ipairs(actions) do
        eligible[#eligible+1]=a
        table.sort(a.rewards,function(x,y)return x.spell<y.spell end)
    end
    Auto:SortEligible(eligible,player)
    Auto:RankRoute(eligible,pathByRef,player,achievementCache)
    Auto:OrderRoute(eligible)
    -- Reserve only after stable route ordering. These are
    -- snapshot planning reservations, not actual spending or persistent locks.
    local admitted,rejections=Auto:SelectRouteBudget(eligible,player,freeSpell)
    local affordableActions={}
    for _,action in ipairs(eligible) do
        local why=rejections[action.key]
        if admitted[action.key] then affordableActions[#affordableActions+1]=action
        elseif why then
            for pathRef in pairs(action.sourceRefs) do
                pathStatus[pathRef]="Needs verification";pathDetail[pathRef]=why;blocked=blocked+1
            end
        end
    end
    eligible=affordableActions
    Auto:GroupRoute(eligible,state.lockoutFresh and (arrivalRegion or state.priorityMigration or not next(state.routeRanks)) and player or nil,arrivalRegion)
    Auto:RememberRoute(eligible)
    -- A route selection is independent of the map panel's presentation.
    -- A fresh asynchronous lockout response may temporarily hide an action.
    local selected=Auto:NextRouteIndex(eligible,state.selected)
    local found=false
    if state.selected then
        for i,a in ipairs(eligible) do if a.key==state.selected then selected=i;found=true;break end end
    end
    local waitingSelection=state.selected~=nil and not found and not state.reprioritize and not state.lockoutFresh
    if waitingSelection then selected=0 end
    if state.lockoutFresh and eligible[1] then
        local firstPriority=Auto:RoutePriority(eligible[1])
        local firstRank=firstPriority
        local improved=not state.highestRouteRank or firstRank<state.highestRouteRank
        local selectedRank=eligible[selected] and Auto:RoutePriority(eligible[selected])
        if state.priorityMigration then selected=1
        elseif improved then
            if not selectedRank or firstRank<selectedRank then selected=1 end
        elseif not found and selectedRank and firstRank<selectedRank then
            selected=1
        end
        state.highestRouteRank=firstRank
        if state.priorityMigration then
            state.priorityMigration=nil
            if state.routeStore then state.routeStore.priorityPolicy=9 end
        end
    elseif state.lockoutFresh then state.highestRouteRank=9999 end
    if state.reprioritize then selected=1;state.reprioritize=false end
    if arrivalRegion and arrivalTier and eligible[selected]
        and Auto:RoutePriority(eligible[selected])==arrivalTier then
        for i,a in ipairs(eligible) do
            if Auto:RoutePriority(a)==arrivalTier and Auto:FarmRegion(a.map,{})==arrivalRegion then
                selected=i;waitingSelection=false;break
            end
        end
    end
    local target=eligible[selected]
    if not waitingSelection then
        local key=target and target.key or nil
        if state.selected~=key then
            Auto:StopSpawnNavigation();state.spawnChoice=nil;state.spawnSweep=nil
            if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Clear() end
        end
        Auto:RememberSelection(key)
    end
    local mountCounts={ready=0,check=0,locked=0,prerequisite=0,pending=0,unknown=0,collected=0,unmapped=0,excluded=0,unavailable=0,skipped=0,uncollected=0}
    local readySpell,checkSpell,mountStatus={},{},{}
    local readyVisits=0
    for _,action in ipairs(eligible) do
        if not action.conditional then readyVisits=readyVisits+1 end
        for _,reward in ipairs(action.rewards) do
            if action.conditional then checkSpell[reward.spell]=true else readySpell[reward.spell]=true end
        end
    end
    for spell,record in pairs(Data.catalog) do
        local col=c.bySpell[spell]
        local paths=pathsBySpell[spell]
        local status=not col and "unknown" or col.owned and "collected" or readySpell[spell] and "ready" or checkSpell[spell] and "check" or "pending"
        if col and not col.owned then mountCounts.uncollected=mountCounts.uncollected+1 end
        if status=="pending" and achievementOnly[spell] then status="excluded"
        elseif status=="pending" then
            if not paths then
                local scope=Data.catalogScope and Data.catalogScope[spell]
                status=scope and scope.status or "unmapped"
            else
                local hasLock,hasPrereq,hasPending=false,false,false
                for _,p in ipairs(paths) do
                    local v=pathStatus[p.ref]
                    if v=="Locked" then hasLock=true
                    elseif v=="Prerequisites needed" then hasPrereq=true
                    else hasPending=true end
                end
                if hasPending then status="pending"
                elseif hasPrereq then status="prerequisite"
                elseif hasLock then status="locked" end
            end
        end
        mountStatus[spell]=status
        mountCounts[status]=mountCounts[status]+1
    end
    state.plan={actions=eligible,index=selected,waitingSelection=waitingSelection,readyVisits=readyVisits,owned=c.owned,known=c.known,unknown=Data.catalogCount-c.known,
        blocked=blocked,waiting=waiting,sourceCount=known,map=player.map,milestone=milestone,
        mountCounts=mountCounts,mountStatus=mountStatus,pathStatus=pathStatus,pathDetail=pathDetail,pathsBySpell=pathsBySpell,collection=c,worldSaves=worldSaves,ownedClaims=ownedClaims,
        overviewPlayer={map=player.map,faction=player.faction,class=player.class,race=player.race,px=player.px,py=player.py,rep=player.rep,currency=player.currency,items=player.items,money=player.money},
        overviewAchievementCache=achievementCache,achievementPaths=achievementPaths,achievementOnly=achievementOnly}
    state.dirty=false
    state.teleportKey=nil
    return state.plan
end
local function plan()
    if state.dirty or not state.plan then return build() end
    return state.plan
end
local function readyCooldown(fn,id,spell)
    if spell then
        local cd=call(fn,id)
        if not tbl(cd) or not number(cd.startTime) or not number(cd.duration) or not boolean(cd.isEnabled) then return false end
        return cd.isEnabled and cd.startTime==0 and cd.duration==0
    end
    local start,duration,enabled=call(fn,id)
    return number(start) and number(duration) and boolean(enabled) and enabled and start==0 and duration==0
end
-- Captain's Signet of Command requires a worn finger slot before use.
-- A bag-held ring can be offered as a deliberate equip step, not a cast.
function Auto:BoralusRingEquipped()
    if type(GetInventoryItemID)~="function" then return nil end
    local first=call(GetInventoryItemID,"player",11)
    local second=call(GetInventoryItemID,"player",12)
    if not readable(first) or not readable(second) then return nil end
    return first==166560 or second==166560
end
-- Only these three registered Alliance guild cloaks have the preferred
-- Dragon Soul route. Keep the ordinary item resolver unchanged elsewhere.
Auto.stormwindCloaks={[65360]=true,[63206]=true,[63352]=true}
local function readyEntry(e,dragonRoute)
    if not tbl(e) or not boolean(e.isKnown) or not e.isKnown or not readable(e.disabled) or e.disabled==true then return false end
    if e.isToy==true and number(e.toyID) and C_ToyBox and C_Item then
        local owned=call(PlayerHasToy,e.toyID)
        local usable=call(C_ToyBox.IsToyUsable,e.toyID)
        return boolean(owned) and owned and boolean(usable) and usable and readyCooldown(C_Item.GetItemCooldown,e.toyID,false)
    elseif e.isItem==true and number(e.itemID) and C_Item then
        local count=call(C_Item.GetItemCount,e.itemID,false,false,false,false)
        if not number(count) or count<=0 or not readyCooldown(C_Item.GetItemCooldown,e.itemID,false) then return false end
        if e.itemID==166560 then
            local equipped=Auto:BoralusRingEquipped()
            if not boolean(equipped) then return false end
            if not equipped then return true,true end
        end
        if dragonRoute and Auto.stormwindCloaks[e.itemID] then
            if type(GetInventoryItemID)~="function" then return false end
            local equipped=call(GetInventoryItemID,"player",15)
            if not readable(equipped) then return false end
            if equipped~=e.itemID then return true,true end
        end
        if number(e.equipSlot) then
            local owner=BearMinimum.WorldMapDungeonPortals
            local worn=owner and owner.IsGearTeleportEquipped and call(owner.IsGearTeleportEquipped,owner,e)
            if not boolean(worn) then return false end
            if not worn then return true,true end
        end
        local usable=call(C_Item.IsUsableItem,e.itemID)
        return boolean(usable) and usable
    elseif number(e.spellID) and C_Spell and C_SpellBook then
        local known=call(C_SpellBook.IsSpellKnown,e.spellID)
        local usable=call(C_Spell.IsSpellUsable,e.spellID)
        return boolean(known) and known and boolean(usable) and usable and readyCooldown(C_Spell.GetSpellCooldown,e.spellID,true)
    end
    return false
end
-- TT-144/145: Ryan prefers the ready Shadowlands engineering wormhole for
-- Maldraxxus and Revendreth over indirect mapped arrivals such as Cypher of Relocation.
-- Use the existing documented selectable destination, not fabricated coordinates.
function Auto:PreferredShadowlandsWormholeLabel(entry,map)
    if (map~=1536 and map~=1525) or not tbl(entry) or entry.isToy~=true
        or entry.toyID~=172924 or entry.spellID~=324031 then return nil end
    if not readyEntry(entry,false) then return nil end
    for _,option in ipairs(Data.engineeringOptions) do
        if option.item==entry.toyID and option.map==map then
            return "Use Wormhole Generator: Shadowlands. Choose "..option.label.." if available."
        end
    end
end
-- Classify by the shared registry's challenge-dungeon metadata, not the
-- current-season or Favorites section title. Even ready old dungeon portals
-- are excluded; registered ordinary travel spells and items/toys remain.
function Auto:TravelSpellKinds()
    local kinds={}
    local registry=BearMinimum.Teleports and BearMinimum.Teleports.portalCompendium
    if not tbl(registry) then return kinds end
    for _,section in pairs(registry) do
        if tbl(section) and tbl(section.spells) then
            for spell,source in pairs(section.spells) do
                if number(spell) and tbl(source) then
                    if source.cId~=nil then kinds[spell]=false
                    elseif kinds[spell]~=false then kinds[spell]=true end
                end
            end
        end
    end
    return kinds
end
function Auto:TravelEntryAllowed(e,kinds)
    if not tbl(e) or not readable(e.spellID) or not readable(e.isItem) or not readable(e.isToy) then return false end
    if number(e.spellID) and kinds[e.spellID]==false then return false end
    if e.isItem==true or e.isToy==true then return true end
    return number(e.spellID) and kinds[e.spellID]==true
end
-- Fixed garrison exterior reference points (flight master coordinates),
-- used only for approximate distance comparison, never as the farm waypoint.
-- Gryphon Atlas Shadowmoon Valley: Lunarfall 30.6,17.8;
-- Frostfire Ridge: Frostwall Garrison 48.1,66.1.
function Auto:TravelArrival(e,faction)
    if e.isToy==true and (e.toyID==87215 or e.toyID==168807 or e.toyID==168808) then return nil end
    if e.isToy==true and e.toyID==110560 then
        if faction=="Alliance" then return 539,0.306,0.178 end
        if faction=="Horde" then return 525,0.481,0.661 end
        return nil
    end
    if number(e.locID) and number(e.x) and number(e.y)
        and e.x>=0 and e.x<=1 and e.y>=0 and e.y<=1 then
        return e.locID,e.x,e.y
    end
end
function Auto:TravelWorldPoint(map,x,y)
    if not number(map) or not number(x) or not number(y)
        or x<0 or x>1 or y<0 or y>1 or not C_Map then return nil end
    local v=call(CreateVector2D,x,y)
    if not readable(v) or v==nil then return nil end
    local continent,pos=call(C_Map.GetWorldPosFromMapPos,map,v)
    if not number(continent) or not tbl(pos) or not number(pos.x) or not number(pos.y) then return nil end
    if math.abs(pos.x)==math.huge or math.abs(pos.y)==math.huge or pos.x~=pos.x or pos.y~=pos.y then return nil end
    return {continent=continent,x=pos.x,y=pos.y}
end
function Auto:TravelDistance(target,map,x,y)
    local arrival=self:TravelWorldPoint(map,x,y)
    if not target or not arrival or target.continent~=arrival.continent then return nil end
    local dx,dy=arrival.x-target.x,arrival.y-target.y
    return dx*dx+dy*dy
end
-- Ryan's preferred Boralus shortcut for Kul Tiras and the unlocked
-- Nazjatar portal. A Way Home (Alliance), quest 54972, opens the portal
-- in the Sanctum of the Sages (Boralus ~70,15). Do not fabricate access.
function Auto:BoralusRoute(map,current,faction)
    if faction~="Alliance" then return nil end
    if map==1355 then
        local unlocked=C_QuestLog and call(C_QuestLog.IsQuestFlaggedCompleted,54972)
        if boolean(unlocked) and unlocked then return "Boralus portal room → Nazjatar portal." end
    elseif map==895 or map==896 or map==942 or map==1161 then
        return "Boralus → Kul Tiras destination."
    end
end
-- Ryan's Druid shortcuts use the existing Dreamwalk spell and manual
-- Emerald Dreamway portals, not a new secure action or a direct landing
-- at the farm. Do not cast Dreamwalk again inside its return location.
function Auto:DreamwayRoute(map,faction)
    local _,class=call(UnitClass,"player")
    if not str(class) or class~="DRUID" then return nil end
    if map==62 then return "Emerald Dreamway: take the Mount Hyjal portal, then fly to Darkshore.",198,"Fly from Mount Hyjal to Darkshore." end
    if map==42 then return "Emerald Dreamway: take the Duskwood portal, then fly to Deadwind Pass (Karazhan).",47,"Fly from Duskwood to Deadwind Pass (Karazhan)." end
    -- TT-147: Ryan-confirmed Alliance Druid shortcut to both Uldum phases.
    if faction=="Alliance" and (map==249 or map==1527) then
        return "Emerald Dreamway: take the Mount Hyjal portal, then Stormwind, then Uldum.",198,"Mount Hyjal: take the Stormwind portal, then the Uldum portal."
    end
end
function Auto:ClosestTravel(a,current,faction)
    if not a or not number(a.map) or a.map==current then return nil end
    local ulduarRoute=a.instance==603 and a.map==120
    local dragonRoute=a.instance==967 and (a.map==71 or a.map==75) and faction=="Alliance"
    if dragonRoute and current==84 then
        return nil,"Stormwind portal room: take the Caverns of Time portal, then go to Dragon Soul."
    end
    if dragonRoute and (current==71 or current==75) then
        return nil,"Continue to the Dragon Soul entrance in the Caverns of Time."
    end
    -- A newly worn cloak may have a short equipment cooldown. Keep that
    -- stage instead of repeatedly suggesting another cloak to equip.
    if dragonRoute and C_Item then
        local equipped=call(GetInventoryItemID,"player",15)
        if number(equipped) and self.stormwindCloaks[equipped] then
            local start,duration,enabled=call(C_Item.GetItemCooldown,equipped)
            if boolean(enabled) and enabled and number(start) and start>0
                and number(duration) and duration>0 and duration<=30 then
                return nil,"Wait for the equipped Stormwind cloak's short cooldown, then use it. Take the Caverns of Time portal."
            end
        end
    end
    if current==390 or current==1530 then
        if a.map==390 or a.map==1530 then return nil,"Switch to the required Vale of Eternal Blossoms phase through Zidormi if needed." end
    end
    if current==249 or current==1527 then
        if a.map==249 or a.map==1527 then
            return nil,a.map==249 and "Switch to original Cataclysm Uldum for the figurines if needed." or "Switch to the Uldum assault phase for the target if needed."
        end
    end
    local dreamRoute,dreamArrival,dreamFlight=self:DreamwayRoute(a.map,faction)
    if dreamRoute and current==715 then return nil,dreamRoute end
    if dreamRoute and current==dreamArrival then return nil,dreamFlight end
    if dreamRoute and (a.map==249 or a.map==1527) then
        if current==84 then return nil,"Stormwind: take the Uldum portal." end
        if current==249 or current==1527 then
            return nil,a.map==249 and "Switch to original Cataclysm Uldum for the figurines if needed." or "Switch to the Uldum assault phase for the target if needed."
        end
    end
    local boralusRoute=self:BoralusRoute(a.map,current,faction)
    if boralusRoute and current==1161 then return nil,boralusRoute end
    local destinationRegion=self:FarmRegion(a.map,{})
    local randomToy=self.randomFarmToys[destinationRegion]
    local huolon=a.key=="hunt:73167"
    if randomToy and not huolon and a.map~=1462 and self:FarmRegion(current,{})==destinationRegion then
        return nil,"Continue flying within the region from your current position."
    end
    local owner=BearMinimum.WorldMapDungeonPortals
    local sections=owner and call(owner.entriesProvider)
    if not tbl(sections) then return nil end
    local best,bestDistance,bestMap,exact,engineering,label,boralus,cloak,randomPreferred
    local target=a.point and self:TravelWorldPoint(a.map,a.point[2]/100,a.point[3]/100)
    local spellKinds=self:TravelSpellKinds()
    for _,s in ipairs(sections) do
        if tbl(s) and tbl(s.items) then for _,e in ipairs(s.items) do
            local eligible,needsEquip
            if self:TravelEntryAllowed(e,spellKinds) and readable(e.locID) then
                if not number(e.itemID) or e.itemID~=103678 or huolon then
                eligible,needsEquip=readyEntry(e,dragonRoute)
                end
            end
            if eligible then
                local entry={isToy=e.isToy==true,isItem=e.isItem==true,
                    toyID=number(e.toyID) and e.toyID or nil,itemID=number(e.itemID) and e.itemID or nil,
                    spellID=number(e.spellID) and e.spellID or nil,text=str(e.text) and e.text or "Teleport",
                    iconID=number(e.iconID) and e.iconID or nil,
                    equipSlot=number(e.equipSlot) and e.equipSlot or nil,needsEquip=needsEquip==true}
                local map,x,y=self:TravelArrival(e,faction)
                entry.arrivalMap,entry.arrivalX,entry.arrivalY=map,x,y
                if huolon and e.isItem==true and e.itemID==103678 then
                    return entry,"Use Time-Lost Artifact for Huolon on the Timeless Isle."
                end
                if a.map==1462 and e.isItem==true and e.itemID==167075 then
                    return entry,"Use Ultrasafe Transporter: Mechagon to teleport directly to Mechagon Island."
                end
                if randomToy and e.isToy==true and e.toyID==randomToy then
                    entry.randomFarmRegion=destinationRegion;randomPreferred=entry
                end
                local shadowlandsLabel=self:PreferredShadowlandsWormholeLabel(e,a.map)
                if shadowlandsLabel then
                    entry.arrivalMap,entry.arrivalX,entry.arrivalY=nil,nil,nil
                    if a.map==1536 then entry.arrivalMap,entry.arrivalX,entry.arrivalY=1536,0.44,0.60 end
                    return entry,shadowlandsLabel
                end
                if dreamRoute and entry.spellID==193753 and not entry.isItem and not entry.isToy then
                    return entry,"Use Dreamwalk. "..dreamRoute
                end
                if ulduarRoute and entry.isToy and entry.toyID==48933 then
                    return entry,"Use Wormhole Generator: Northrend. Choose Storm Peaks, then enter Ulduar."
                end
                if dragonRoute and entry.isItem and self.stormwindCloaks[entry.itemID] then
                    if not cloak or (cloak.needsEquip and not entry.needsEquip) then cloak=entry end
                end
                if boralusRoute and entry.isItem and entry.itemID==166560 then boralus=entry end
                local distance=map and self:TravelDistance(target,map,x,y)
                if number(distance) and (not bestDistance or distance<bestDistance) then
                    best,bestDistance,bestMap=entry,distance,map
                end
                if e.locID==a.map and (e.isToy~=true or map==a.map) then exact=exact or entry end
                if e.isToy==true and number(e.toyID) then
                    for _,o in ipairs(Data.engineeringOptions) do
                        if o.item==e.toyID and o.map==a.map then
                            engineering=engineering or entry;label=label or ("Engineering: choose "..(o.label or "the destination").." if unlocked; landing may vary")
                        end
                    end
                end
            end
        end end
    end
    if cloak then
        local instruction=cloak.needsEquip and "Equip the Stormwind cloak, then use it when ready. " or "Use the Stormwind cloak. "
        return cloak,instruction.."Stormwind portal room: take the Caverns of Time portal, then go to Dragon Soul."
    end
    if boralus then
        local instruction=boralus.needsEquip and "Equip Captain's Signet of Command, then use it when ready. " or "Use Captain's Signet of Command. "
        return boralus,instruction..boralusRoute
    end
    if randomPreferred then
        return randomPreferred,"Use the preferred engineering wormhole. Landing is random; the route will update from your actual arrival."
    end
    if best then
        local prefix=best.needsEquip and "Equip the teleport item, then use it when ready. Closest mapped arrival: " or "Closest mapped ready arrival: "
        return best,prefix..(mapName(bestMap) or "recorded location").."; straight-line estimate, actual travel may vary."
    end
    -- Preserve exact-zone options when comparable world coordinates are
    -- unavailable, without claiming an unmeasured location is the closest.
    if exact then return exact,"Ready destination-zone teleport; closest arrival distance unavailable" end
    if engineering then return engineering,label end
end
-- A sweep retains its initial order and reached locations by action and
-- coordinate, not by row index. Movement and ordinary rebuilds do not
-- reorder it. Only currently admitted candidates are exposed.
local function spawnIdentity(q)
    return tostring(q[1])..":"..tostring(q[2])..":"..tostring(q[3])
end
local function spawnSweep(key)
    local sweep=state.spawnSweep
    if not sweep or sweep.key~=key then
        sweep={key=key,order={},nextOrder=0,checked={},sizes={}}
        state.spawnSweep=sweep
    end
    return sweep
end
-- Distances are in yards when native map dimensions are readable. A
-- normalized fallback is only for ordering, never for proving arrival.
function Auto:SpawnMapSize(sweep,map)
    local size=sweep.sizes[map]
    if not size then
        local w,h
        if C_Map then w,h=call(C_Map.GetMapWorldSize,map) end
        local valid=number(w) and number(h) and w>0 and h>0 and w<math.huge and h<math.huge
        size=valid and {w,h,verified=true} or {1,1,verified=false}
        sweep.sizes[map]=size
    end
    return size
end
function Auto:SpawnDistance(sweep,q,origin)
    if q[1]~=origin[1] then return math.huge end
    local size=self:SpawnMapSize(sweep,q[1])
    return math.sqrt(((q[2]-origin[2])*size[1]/100)^2+((q[3]-origin[3])*size[2]/100)^2)
end
function Auto:SpawnPlayerPosition()
    local map=currentMap()
    local pos=map and C_Map and call(C_Map.GetPlayerMapPosition,map,"player")
    if tbl(pos) and number(pos.x) and number(pos.y) and pos.x>=0 and pos.x<=1 and pos.y>=0 and pos.y<=1 then
        return {map=map,px=pos.x*100,py=pos.y*100}
    end
    return {map=map}
end
-- Optimize the entire open path, not just each next nearest point.
-- Multiple deterministic greedy seeds followed by bounded 2-opt reversals
-- compare total distance including the entry location; no cross-map
-- distance assumptions. Limit work for unusually large candidate sets.
function Auto:OptimizeSpawnPath(sweep,group,origin)
    local n=#group
    if n<2 then return group end
    local dist,entry={},{}
    for i,p in ipairs(group) do
        dist[i]={}
        entry[i]=origin and self:SpawnDistance(sweep,p,origin) or 0
        for j,q in ipairs(group) do dist[i][j]=self:SpawnDistance(sweep,p,q) end
    end
    local best,bestLength
    local seeds=math.min(n,24)
    for seed=1,seeds do
        local path,used={seed},{[seed]=true}
        for k=2,n do
            local last=path[k-1]
            local nextID,nextDistance
            for j=1,n do
                if not used[j] and (not nextDistance or dist[last][j]<nextDistance) then
                    nextID,nextDistance=j,dist[last][j]
                end
            end
            path[k]=nextID;used[nextID]=true
        end
        for pass=1,8 do
            local gain,lo,hi=0
            for i=1,n-1 do
                for j=i+1,n do
                    local oldStart=i==1 and entry[path[i]] or dist[path[i-1]][path[i]]
                    local newStart=i==1 and entry[path[j]] or dist[path[i-1]][path[j]]
                    local oldEnd=j<n and dist[path[j]][path[j+1]] or 0
                    local newEnd=j<n and dist[path[i]][path[j+1]] or 0
                    local improve=oldStart+oldEnd-newStart-newEnd
                    if improve>gain+0.000001 then gain,lo,hi=improve,i,j end
                end
            end
            if not lo then break end
            while lo<hi do path[lo],path[hi]=path[hi],path[lo];lo=lo+1;hi=hi-1 end
        end
        local length=entry[path[1]]
        for i=2,n do length=length+dist[path[i-1]][path[i]] end
        if not bestLength or length<bestLength-0.000001 then best,bestLength=path,length end
    end
    local result={}
    for i,id in ipairs(best) do result[i]=group[id] end
    return result
end
function Auto:SortedSpawnLocations(a,player)
    local points,pending={},{}
    if not a or not a.spawnPoints or #a.spawnPoints<2 then return points end
    local sweep=spawnSweep(a.key)
    local origin
    if number(player.px) and number(player.py) and number(player.map) then origin={player.map,player.px,player.py} end
    -- Before entering the destination, the travel pin is provisional.
    -- On first actual zone arrival calculate the search path exactly once.
    if sweep.awaitArrival and origin and origin[1]==sweep.awaitArrival and not state.spawnChoice then
        sweep.order={};sweep.nextOrder=0;sweep.awaitArrival=nil
        if sweep.sizes[origin[1]] and not sweep.sizes[origin[1]].verified then sweep.sizes[origin[1]]=nil end
    end
    for _,q in ipairs(a.spawnPoints) do
        local n=sweep.order[spawnIdentity(q)]
        if n then points[#points+1]={point=q,order=n}
        else pending[#pending+1]=q end
    end
    table.sort(points,function(x,y) return x.order<y.order end)
    if #points>0 then origin=points[#points].point end
    if #points==0 then
        local localMap=false
        if origin then for _,q in ipairs(pending) do if q[1]==origin[1] then localMap=true;break end end end
        if not localMap then
            origin=a.point or pending[1]
            if origin then sweep.awaitArrival=origin[1] end
        end
    end
    while #pending>0 do
        local map=origin and origin[1] or pending[1][1]
        local group,rest={},{}
        for _,q in ipairs(pending) do
            if q[1]==map then group[#group+1]=q else rest[#rest+1]=q end
        end
        if #group==0 then origin=pending[1]
        else
            -- TT-159: fixed full figurine loop, with its recorded first and
            -- last sites nearest Zidormi. Never renumber it by arrival position.
            local ordered
            if a.key=="figurine:4:98" and map==249 then
                ordered=group
            else
                ordered=self:OptimizeSpawnPath(sweep,group,origin)
            end
            for _,q in ipairs(ordered) do
                sweep.nextOrder=sweep.nextOrder+1
                sweep.order[spawnIdentity(q)]=sweep.nextOrder
                points[#points+1]={point=q,order=sweep.nextOrder}
            end
            pending=rest
            origin=pending[1]
        end
    end
    return points
end
function Auto:SpawnPoint(a,p)
    if not a or p.waitingSelection then return nil,{} end
    if a.rareApproach and spawnPointValid(a.point) then
        local visit=state.rareVisit
        if not visit or visit.key~=a.key then
            visit={key=a.key,point={a.point[1],a.point[2],a.point[3]}}
            state.rareVisit=visit
        end
        state.spawnChoice=nil
        return visit.point,{}
    end
    if state.spawnChoice and state.spawnChoice.key~=a.key then state.spawnChoice=nil end
    local list=self:SortedSpawnLocations(a,p.overviewPlayer or {map=p.map})
    if #list<2 then state.spawnChoice=nil;return a.point,list end
    local sweep=spawnSweep(a.key)
    if state.spawnChoice then
        for _,entry in ipairs(list) do
            if sameSpawn(entry.point,state.spawnChoice.point) then return entry.point,list end
        end
        state.spawnChoice=nil
    end
    if sweep.awaitArrival then return a.point or list[1].point,list end
    for _,entry in ipairs(list) do
        if not sweep.checked[spawnIdentity(entry.point)] then return entry.point,list end
    end
    return nil,list
end
function Auto:GetView()
    if not state.visible or not safe() then return nil end
    local p=plan()
    local a=p.actions[p.index]
    local teleport,travelText
    if a then
        local q,list=self:SpawnPoint(a,p)
        local destination=q and q[1] or (#list<2 and a.map or nil)
        local tk=a.key..":"..tostring(p.map)..":"..tostring(destination)..":"..(q and spawnIdentity(q) or "")
        if state.teleportKey~=tk then
            state.teleport,state.travelText=self:ClosestTravel({map=destination,point=q,instance=a.instance,key=a.key},p.map,p.overviewPlayer.faction);state.teleportKey=tk
        end
        teleport,travelText=state.teleport,state.travelText
        if teleport and teleport.randomFarmRegion then
            state.pendingFarmArrival={region=teleport.randomFarmRegion,from=self:FarmRegion(p.map,{}),tier=self:RoutePriority(a)}
        end
    end
    return {target=a,index=p.index,waitingSelection=p.waitingSelection,count=#p.actions,readyVisits=p.readyVisits,owned=p.owned,known=p.known,unknown=p.unknown,
        blocked=p.blocked,waiting=p.waiting,teleport=teleport,travelText=travelText,milestone=p.milestone,
        mountCounts=p.mountCounts,zone=a and mapName((self:SpawnPoint(a,p) or {})[1] or a.map) or nil}
end
local referenceInstances={
    ["ulduar"]=603,["dragon soul"]=967,["tempest keep"]=550,["karazhan"]=532,
    ["throne of thunder"]=1098,["blackrock foundry"]=1205,["battle of dazar alor"]=2070,
    ["freehold"]=1754,["king s rest"]=1762,["mechagon junkyard"]=2097,
    ["operation mechagon"]=2097,["sanctum of domination"]=2450,["sepulcher of the first ones"]=2481,
    ["dawn of the infinites"]=2579,["dawn of the infinite"]=2579,
    ["amirdrassil the dream s hope"]=2549,["amirdrassil"]=2549,
}
local referenceWorld={["sha of anger"]=1,["galleon"]=2,["nalak"]=3,["oondasta"]=4,["rukhmar"]=9}
local function nameKey(v)
    return type(v)=="string" and v:lower():gsub("^%s+",""):gsub("%s+$","") or ""
end
local function nameIndex(c)
    local result={}
    local function bind(name,spell)
        local k=nameKey(name)
        if k=="" then return end
        if result[k]~=nil and result[k]~=spell then result[k]=false else result[k]=spell end
    end
    for spell,record in pairs(Data.catalog) do
        bind(record.name,spell)
        local col=c.bySpell[spell]
        if col then bind(col.name,spell) end
    end
    return result
end
-- Rare overview rows are projections of admitted actions only. Keep source
-- records for collection/research, but never recreate excluded rare visits
-- from generic per-mount or imported reference rows.
function Auto:RareRouteOnly(path)
    return path.kind=="daily_rare" or path.kind=="hunt" or path.kind=="zenet"
        or (path.kind=="local_source" and (path.rule=="daily" or path.rule=="patrol"))
        or (path.kind=="observed_family" and (path.rule=="warfront" or path.rule=="warbringer" or path.rule=="kodo"))
        or (path.kind=="residual_action" and (path.rule=="pool" or path.rule=="target"))
        or (path.kind=="progress_family" and path.rule=="live_target")
        or (path.kind=="advanced_family" and (path.rule=="target_pool" or (path.rule=="neena" and path.dailyAttemptFlag)))
end

local function referenceReward(row,name,p,index)
    local spell=index[nameKey(name)]
    if not spell then return "Collection unknown" end
    if p.achievementOnly and p.achievementOnly[spell] then return "Excluded achievement mount" end
    if not referenceInstances[row.key] and not referenceWorld[row.key] then
        for _,path in ipairs(p.pathsBySpell[spell] or {}) do
            if Auto:RareRouteOnly(path) then return "Covered rare source" end
        end
    end
    local col=p.collection.bySpell[spell]
    if not col then return "Collection unknown" end
    if col.owned then return "Collected" end
    if p.ownedClaims and p.ownedClaims[spell] and p.ownedClaims[spell].usable then return "Held mount item" end
    if row.expansion=="The War Within" or row.expansion=="Midnight" then
        return "Current solo source not verified"
    end
    local instance,world=referenceInstances[row.key],referenceWorld[row.key]
    local seen,locked,unknown,prereq=false,false,false,false
    for _,path in ipairs(p.pathsBySpell[spell] or {}) do
        if (instance and path.instance==instance) or (world and path.worldBoss==world) then
            seen=true
            local status=p.pathStatus[path.ref]
            if status=="Ready to attempt" then return status end
            local seasonReason=Auto:SeasonDungeonReason(path)
            if seasonReason then return seasonReason end
            if status=="Locked" then locked=true
            elseif status=="Prerequisites needed" then prereq=true
            else unknown=true end
        end
    end
    if seen and locked and not unknown and not prereq then return "Locked" end
    if seen and prereq and not unknown then return "Prerequisites needed" end
    return "Source needs verification"
end
-- TT-127: presentation-only map ancestry, requirements and achievement links.
-- Exact exterior zones for retained encounter criteria that have no pin.
-- Sources: Wowhead Dungeon and Raid Entrances (8974), UiMapID reference.
-- These IDs are display-only; never change navigation, eligibility or lockouts.
Auto.overviewEncounterZones={[669]=36,[1175]=525,[1520]=641,[2296]=1525}
function Auto:OverviewLocation(map)
    if not number(map) or not C_Map then return nil end
    local first,zone,continent
    local visited={}
    for i=1,16 do
        if not number(map) or map<=0 or visited[map] then break end
        visited[map]=true
        local info=call(C_Map.GetMapInfo,map)
        if not tbl(info) or not str(info.name) or info.name=="" then break end
        first=first or info.name
        if number(info.mapType) then
            if info.mapType==3 and not zone then zone=info.name end
            if info.mapType==2 then continent=info.name;break end
        end
        map=info.parentMapID
    end
    if continent then return continent.." / "..(zone or (first~=continent and first) or "Multiple zones") end
    if zone or first then return "Continent unknown / "..(zone or first) end
end
function Auto:OverviewGoalMap(path,action,player)
    if not path or not path.goals then return nil end
    local selected,multiple
    for _,goal in ipairs(path.goals) do
        if not action or action.title==goal[1].." · "..goal[9] then
            local point=selectPoint(goal[7],player)
            local map=point and point[1] or self.overviewEncounterZones[goal[2]]
            if action then return map end
            if map then
                if selected and selected~=map then multiple=true end
                selected=selected or map
            end
        end
    end
    if not multiple then return selected end
end
function Auto:OverviewPlain(detail,action,zone)
    if not str(detail) or detail=="" then return nil end
    local planner=BearMinimum.SimpleArmoryMountPlanner
    if planner and type(planner.FormatAutomaticInstructions)=="function" then
        detail=planner:FormatAutomaticInstructions(action or {key="",detail=detail},zone)
    end
    local simpler={
        {"Observed matching active loot/instance lockout.","Already looted this source. Wait for its lockout to reset."},
        {"Exact source eligibility or progression is not established.","The next acquisition step is not yet confirmed."},
        {"Exact mount item count unavailable.","Your mount item bag count could not be read."},
        {"Legacy solo character eligibility not established.","Solo eligibility for your character has not been confirmed."},
        {"Legacy solo character eligibility not observed.","Solo eligibility for your character has not been confirmed."},
        {"Exact recorded source waypoint unavailable.","The source location is not confirmed."},
        {"Waiting for fresh saved-instance information.","Waiting for the game's updated raid or dungeon lockouts."},
        {"Fresh saved-world-boss list unavailable.","Waiting for the game's updated world boss lockouts."},
        {"Exact incomplete source tracking flag not observed.","The game's current tracking flag could not confirm another attempt."},
        {"Exact free reward is not observed on a ready quest.","The quest is not confirmed ready to turn in for this mount."},
        {"Exact prerequisite achievement incomplete or unavailable.","Complete the required achievement shown below, or check its current status."},
        {"No supported exact incomplete encounter with a fresh eligible matching difficulty/lockout observed.","No verified unfinished encounter is currently available on the required difficulty."},
        {"Other missing or group-dependent criteria remain unresolved.","Check the remaining achievement objectives; some may need a group."},
        {"Source guidance: ","Next: "},
    }
    for _,pair in ipairs(simpler) do
        detail=detail:gsub(pair[1]:gsub("(%W)","%%%1"),function() return pair[2] end)
    end
    return detail
end
function Auto:OverviewAchievement(id,cache,snapshots)
    if not number(id) or id<=0 then return nil end
    if cache[id]==nil then
        local returned,name,_,complete=call(GetAchievementInfo,id)
        if number(returned) and returned==id and str(name) and name~="" then
            local progress
            local observed=snapshots and snapshots[id]
            if observed and str(observed.summary) then
                progress=observed.summary:match("(%d+/%d+) observed top%-level criteria complete")
            end
            cache[id]={id=id,name=name,progress=progress}
            if boolean(complete) then cache[id].complete=complete end
        else cache[id]=false end
    end
    return cache[id] or nil
end
function Auto:OverviewPathAchievements(path,ids)
    if number(path.achievement) then ids[path.achievement]=true end
    if number(path.requireAchievement) then ids[path.requireAchievement]=true end
    local evidence=Data.remainingEvidence and Data.remainingEvidence[path.ref]
    local guide=Data.guidance and Data.guidance[path.ref]
    if evidence and evidence.spell==path.spell and number(evidence.achievement) then ids[evidence.achievement]=true end
    if guide and guide.spell==path.spell and number(guide.achievement) then ids[guide.achievement]=true end
end
function Auto:OverviewRequirements(path,player,factions)
    local requirements,seen={},{}
    local function add(text)
        if text and not seen[text] then seen[text]=true;requirements[#requirements+1]=text end
    end
    local function rep(id,threshold)
        if not number(id) or not number(threshold) then return end
        local observed=reputation(player,id,threshold)
        if observed.known and observed.met then return end
        if factions[id]==nil then
            local r=C_Reputation and call(C_Reputation.GetFactionDataByID,id)
            local major=C_MajorFactions and call(C_MajorFactions.GetMajorFactionData,id)
            factions[id]=(tbl(r) and str(r.name) and r.name) or (tbl(major) and str(major.name) and major.name) or false
        end
        local name=factions[id] or ("faction #"..id)
        local standing=({[3000]="Friendly",[9000]="Honored",[21000]="Revered",[42000]="Exalted"})[threshold]
        if observed.unit=="Renown" then
            add("Requires Renown "..threshold.." with "..name.." (current "..observed.current..").")
        elseif standing then
            local current=observed.label and observed.label:match("^([^/]+)%s*/")
            add("Requires "..standing.." with "..name..(current and (" (current: "..current:gsub("%s+$","")..")") or " (current standing unknown)")..".")
        else
            add("Reputation requirement with "..name.." (current standing unavailable).")
        end
    end
    for _,r in ipairs(path.reps or {}) do rep(r[1],r[2]) end
    if number(path.faction) and number(path.renown) then rep(path.faction,path.renown) end
    local totals={}
    for _,cost in ipairs(path.costs or {}) do
        local kind,id,qty=cost[1],cost[2],cost[3]
        if kind=="g" and number(id) and id>0 then totals["g:0"]=(totals["g:0"] or 0)+id
        elseif (kind=="c" or kind=="i") and number(id) and number(qty) and qty>0 then
            local key=kind..":"..id;totals[key]=(totals[key] or 0)+qty
        end
    end
    local keys={}
    for key in pairs(totals) do keys[#keys+1]=key end
    table.sort(keys)
    for _,key in ipairs(keys) do
        local kind,id=key:match("^([gic]):(%d+)$")
        id=tonumber(id)
        local need=totals[key]
        local have=amount(player,kind,id)
        if not number(have) or have<need then
            if kind=="g" then
                add(string.format("Requires %.2f gold%s.",need/10000,number(have) and string.format(" (current %.2f)",have/10000) or " (balance unknown)"))
            else
                local name
                if kind=="c" and C_CurrencyInfo then
                    local info=call(C_CurrencyInfo.GetCurrencyInfo,id)
                    if tbl(info) and str(info.name) then name=info.name end
                elseif kind=="i" and C_Item then
                    local value=call(C_Item.GetItemNameByID,id)
                    if str(value) then name=value end
                end
                name=name or ((kind=="c" and "currency #" or "item #")..id)
                add("Requires "..need.." "..name..(number(have) and (" ("..have.."/"..need..")") or " (balance unknown)")..".")
            end
        end
    end
    if number(path.introQuest) and C_QuestLog then
        local done=call(C_QuestLog.IsQuestFlaggedCompleted,path.introQuest)
        local title=call(C_QuestLog.GetTitleForQuestID,path.introQuest)
        if boolean(done) and not done and str(title) and title~="" then add("Complete quest: "..title..".") end
    end
    return table.concat(requirements," ")
end
function Auto:GetOverview(page)
    if not state.visible or not safe() then return nil end
    local p=plan()
    if not p.overviewRows then
        local rows,byKey,represented,activeRefs,pathByRef={},{},{},{},{}
        local rank={Ready=1,["Check availability"]=2,["Prerequisite Needed"]=3,Locked=4}
        local player=p.overviewPlayer or {map=p.map,rep={},currency={},items={}}
        local achievements,factions={},{}
        for _,path in ipairs(Data.paths) do pathByRef[path.ref]=path end
        local function addRow(key,name,location,status,order,detail,ids,progress)
            local row=byKey[key]
            if not row then
                row={name=name,location=location or "Location not confirmed",status=status,order=order or math.huge,progress=progress,details={},detailSet={},achievementSet={}}
                rows[#rows+1]=row;byKey[key]=row
            elseif rank[status]<rank[row.status] then
                row.status=status;row.details={};row.detailSet={};row.achievementSet={}
                row.location=location or row.location
            end
            if row.location=="Location not confirmed" and location then row.location=location end
            if order and order<row.order then row.order=order;row.progress=progress
            elseif row.order==math.huge and number(progress) and (row.progress==nil or progress>row.progress) then row.progress=progress end
            -- Do not turn the requirements of a less eligible alternative
            -- into requirements for an already admitted visit.
            if status==row.status then
                if detail and detail~="" and not row.detailSet[detail] then
                    row.details[#row.details+1]=detail;row.detailSet[detail]=true
                end
                for id in pairs(ids or {}) do row.achievementSet[id]=true end
            end
        end
        for i,action in ipairs(p.actions) do
            local ids,requirements,seen={}, {}, {}
            local refs={}
            for ref in pairs(action.sourceRefs) do refs[#refs+1]=ref;activeRefs[ref]=true end
            table.sort(refs)
            local map=action.map
            for _,ref in ipairs(refs) do
                local path=pathByRef[ref]
                if path then
                    self:OverviewPathAchievements(path,ids)
                    if action.key:match("^achievementencounter:") then
                        map=self:OverviewGoalMap(path,action,player) or map
                    end
                    if action.conditional then
                        local need=self:OverviewRequirements(path,player,factions)
                        if need~="" and not seen[need] then seen[need]=true;requirements[#requirements+1]=need end
                    end
                end
            end
            local child=tonumber(action.key:match("^achievementencounter:(%d+):"))
            if child then ids[child]=true end
            for id in pairs(action.dependencyAchievements or {}) do ids[id]=true end
            local location=self:OverviewLocation(map)
            if not location and (action.key:match("^learn:") or action.key:match("^eggopen:") or action.key:match("^cacheitem:") or action.key:match("^ownedcache:") or action.key:match("^familycache:") or action.key:match("^ownedfamily:")) then location="Your bags" end
            local detail=self:OverviewPlain(action.detail,action,mapName(map)) or action.title
            if #requirements>0 then detail=table.concat(requirements," ").."\n"..detail end
            addRow(action.displayKey or action.key,action.displayRowName or action.title,location,
                action.rarePool and "Check availability" or (action.conditional and "Prerequisite Needed" or "Ready"),i,detail,ids,action.routeProgress)
        end
        for _,path in ipairs(Data.paths) do
            local key,name=self:OverviewSource(path)
            if key and not (p.achievementPaths and p.achievementPaths[path.ref]) then
                represented[key]=true
                local col=p.collection.bySpell[path.spell]
                -- The active-action projection above is the only rare row owner.
                local reason=p.pathDetail[path.ref]
                local claim=p.ownedClaims and p.ownedClaims[path.spell]
                if not self:RareRouteOnly(path) and not (claim and claim.usable) and not activeRefs[path.ref]
                    and (not col or not col.owned) and self:OverviewMatchesCharacter(path,player) then
                    local status=p.pathStatus[path.ref]
                    if path.kind=="world_boss" and worldBossState(path,p.worldSaves)==false then status="Locked" end
                    local ids={}
                    self:OverviewPathAchievements(path,ids)
                    local map=self:OverviewMap(path,player) or self:OverviewGoalMap(path,nil,player)
                    local location=self:OverviewLocation(map)
                    local reason=p.pathDetail[path.ref]
                    if status=="Locked" then reason="Observed matching active loot/instance lockout."
                    elseif not col then reason="Could not confirm whether you already own this mount."
                    else reason=reason or "The next acquisition step is not yet confirmed." end
                    local detail=self:OverviewPlain(reason) or "The next acquisition step is not yet confirmed."
                    if status~="Locked" then
                        local need=self:OverviewRequirements(path,player,factions)
                        if need~="" then detail=need.."\n"..detail end
                        if path.rule=="warbringer" then detail="Find and defeat the Zandalari Warbringer for a chance at the mount.\n"..detail end
                    end
                    local progress=status~="Locked" and col and self:PathProgress(path,player,p.overviewAchievementCache or {})
                    if not number(progress) or progress>=1 then progress=nil end
                    addRow(key,name,location,status=="Locked" and "Locked" or "Prerequisite Needed",nil,detail,ids,progress)
                end
            end
        end
        local planner=BearMinimum.SimpleArmoryMountPlanner
        local imported=planner and planner.GetImportedFarmRows and planner:GetImportedFarmRows() or {}
        local index=nameIndex(p.collection)
        for _,row in ipairs(imported) do
            local inst,world=referenceInstances[row.key],referenceWorld[row.key]
            local key=inst and ("instance:"..inst) or world and ("world:"..world) or ("import:"..row.key)
            if not represented[key] then
                for _,mount in ipairs(row.mounts) do
                    local result=referenceReward(row,mount,p,index)
                    if result~="Collected" and result~="Held mount item" and result~="Covered rare source" and result~="Excluded achievement mount" then
                        local status=result=="Ready to attempt" and "Ready" or result=="Locked" and "Locked" or "Prerequisite Needed"
                        local reason=result=="Ready to attempt" and "Attempt the recorded source for a chance at the mount."
                            or result=="Locked" and "Already looted this source. Wait for its lockout to reset."
                            or result=="Collection unknown" and "Could not confirm whether you already own this mount."
                            or result=="Current solo source not verified" and "Solo eligibility for this current source is not confirmed."
                            or result=="Source needs verification" and "This imported source has no confirmed live acquisition route."
                            or result=="Prerequisites needed" and "The imported source does not identify the exact missing requirement."
                            or result
                        addRow(key,row.action,self:OverviewLocation(row.mapID),status,nil,self:OverviewPlain(reason),{})
                    end
                end
            end
        end
        for _,row in ipairs(rows) do
            local ids={}
            for id in pairs(row.achievementSet) do ids[#ids+1]=id end
            table.sort(ids)
            row.achievements={}
            for _,id in ipairs(ids) do
                local entry=self:OverviewAchievement(id,achievements,p.overviewAchievementCache)
                if entry then row.achievements[#row.achievements+1]=entry end
            end
            row.detail=table.concat(row.details,"\n")
            row.details=nil;row.detailSet=nil;row.achievementSet=nil
            for _,entry in ipairs(row.achievements) do
                if entry.complete==false then
                    row.detail=row.detail:gsub("Required achievement "..entry.id.." is incomplete%.","Complete the achievement shown below.")
                end
            end
        end
        table.sort(rows,function(a,b)
            if a.order~=b.order then return a.order<b.order end
            if rank[a.status]~=rank[b.status] then return rank[a.status]<rank[b.status] end
            if a.progress~=b.progress then
                if a.progress==nil then return false end
                if b.progress==nil then return true end
                return a.progress>b.progress
            end
            if a.location~=b.location then return a.location<b.location end
            return a.name<b.name
        end)
        p.overviewRows=rows
    end
    local pageSize=12
    local pageCount=math.max(1,math.ceil(#p.overviewRows/pageSize))
    page=math.max(1,math.min(pageCount,tonumber(page) or 1))
    local header={"Source  —  Continent / Zone  —  Instructions"}
    local visible={}
    for i=(page-1)*pageSize+1,math.min(page*pageSize,#p.overviewRows) do
        local row=p.overviewRows[i]
        local label=row.status=="Ready" and "  —  |cff64e39eReady|r" or row.status=="Locked" and "  —  |cffff7777Locked|r" or row.status=="Check availability" and "  —  |cffffd45cCheck availability|r" or ""
        row.heading=row.name.."  —  "..row.location..label
        visible[#visible+1]=row
        local line=row.heading.."\n"..row.detail
        if number(row.progress) then line=line.."\nObserved recorded requirements: "..math.floor(row.progress*100).."% (not estimated time)." end
        for _,achievement in ipairs(row.achievements) do
            line=line.."\n"..(achievement.complete==false and "Complete: " or "Achievement: ")..achievement.name
                ..(achievement.progress and (" ("..achievement.progress..")") or "")
        end
        header[#header+1]=line
    end
    if #p.overviewRows==0 then header[#header+1]="No supported farming sources to display." end
    return table.concat(header,"\n\n"),pageCount,page,visible
end
-- Read-only compact evidence for evaluating real player coverage without
-- rendering the internal catalog or introducing periodic scans.
function Auto:GetCoverage()
    if not state.visible or not safe() then return nil end
    local p=plan()
    local result={mounts={},paths={},unresolved={},instanceDetail={}}
    for key,count in pairs(p.mountCounts) do result.mounts[key]=count end
    for _,path in ipairs(Data.paths) do
        local status=p.pathStatus[path.ref] or "Needs verification"
        local row=result.paths[path.kind] or {}
        result.paths[path.kind]=row
        row[status]=(row[status] or 0)+1
        if (path.kind=="instance" or path.kind=="world_boss") and status~="Collected" then
            local item=Data.catalog[path.spell]
            result.instanceDetail[#result.instanceDetail+1]={source=path.instanceName or path.boss or (item and item.name) or path.ref,
                status=status,reason=p.pathDetail[path.ref]}
        end
        if status=="Needs verification" or status=="Prerequisites needed" then
            local reason=p.pathDetail[path.ref] or status
            local bucket=result.unresolved[path.kind] or {}
            result.unresolved[path.kind]=bucket
            -- The first sentence identifies the actual failed gate; verbose
            -- guide text remains in the existing internal path detail.
            reason=reason:match("^[^.]+") or reason
            bucket[reason]=(bucket[reason] or 0)+1
        end
    end
    return result
end
local function notify()
    local planner=BearMinimum.SimpleArmoryMountPlanner
    if state.visible and safe() and planner and planner.NotifyChanged then planner:NotifyChanged() end
end
function Auto:Move(delta)
    if not state.visible or not safe() then return end
    local p=plan()
    if #p.actions==0 then return end
    p.index=math.max(1,math.min(#p.actions,p.index+delta))
    local key=p.actions[p.index].key
    if state.selected~=key then
        self:StopSpawnNavigation();state.spawnChoice=nil;state.spawnSweep=nil
        if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Clear() end
    end
    self:RememberSelection(key);p.waitingSelection=false
    state.teleportKey=nil;notify()
end
local function requestLockouts()
    state.lockoutFresh=false
    if type(RequestRaidInfo)=="function" then pcall(RequestRaidInfo) end
end
function Auto:Refresh(resetSelection)
    if not state.visible or not safe() then return end
    if resetSelection then
        if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Clear() end
        self:StopSpawnNavigation();self:RememberSelection(nil);state.spawnChoice=nil;state.spawnSweep=nil;state.reprioritize=true
        self:ClearRouteOrder()
    end
    invalidate(true);requestLockouts()
    if C_MythicPlus then call(C_MythicPlus.RequestMapInfo) end
    notify()
end
local function matches(point,p)
    return tbl(point) and number(point.uiMapID) and point.uiMapID==p[1] and tbl(point.position)
        and number(point.position.x) and number(point.position.y)
        and math.abs(point.position.x*100-p[2])<0.02 and math.abs(point.position.y*100-p[3])<0.02
end
-- The native map has one user waypoint. Only replace a waypoint we can prove
-- we own; never silently overwrite an independent player waypoint.
function Auto:ReadWaypoint()
    if not C_Map or type(C_Map.GetUserWaypoint)~="function" then return false,nil end
    local ok,point=pcall(C_Map.GetUserWaypoint)
    if not ok or not readable(point) or (point~=nil and not tbl(point)) then return false,nil end
    return true,point
end
function Auto:TrackWaypoint()
    if not C_SuperTrack or type(C_SuperTrack.SetSuperTrackedUserWaypoint)~="function" then return false end
    local tracked=call(C_SuperTrack.IsSuperTrackingUserWaypoint)
    if boolean(tracked) and tracked then return true end
    local ok=pcall(C_SuperTrack.SetSuperTrackedUserWaypoint,true)
    if not ok then return false end
    tracked=call(C_SuperTrack.IsSuperTrackingUserWaypoint)
    return boolean(tracked) and tracked
end
-- Project the actual native waypoint, not merely the last clicked button.
function Auto:GetSpawnLocations()
    if not state.visible or not safe() then return nil end
    local p=plan()
    local a=p.actions[p.index]
    local selected,list=self:SpawnPoint(a,p)
    if not a or #list<2 then return nil end
    local observed,existing=self:ReadWaypoint()
    local rows={}
    local sweep=spawnSweep(a.key)
    for _,entry in ipairs(list) do
        local q=entry.point
        rows[#rows+1]={point={q[1],q[2],q[3]},number=entry.order,zone=mapName(q[1]) or ("Map "..q[1]),
            checked=sweep.checked[spawnIdentity(q)]==true,
            selected=sameSpawn(q,selected),active=observed and existing and matches(existing,q) or false}
    end
    return {key=a.key,rows=rows}
end
function Auto:ChooseSpawn(key,point)
    if not state.visible or not safe() then return false,"Wait until combat ends." end
    local p=plan()
    local a=p.actions[p.index]
    if not a or p.waitingSelection or a.key~=key or not spawnPointValid(point) then return false,"This route has changed." end
    local _,list=self:SpawnPoint(a,p)
    for _,entry in ipairs(list) do
        if sameSpawn(entry.point,point) then
            state.spawnChoice={key=key,point={point[1],point[2],point[3]}}
            local sweep=spawnSweep(key)
            sweep.awaitArrival=nil;sweep.paused=nil
            sweep.checked[spawnIdentity(point)]=nil
            state.teleportKey=nil
            local ok,note=self:Navigate()
            notify()
            return ok,note
        end
    end
    return false,"This location is no longer available."
end
function Auto:ApplyWaypoint(q)
    if not safe() then return false,"Wait until combat ends." end
    if state.pinBusy then return false,"Waypoint update pending." end
    local observed,existing=self:ReadWaypoint()
    if not observed then return false,"Cannot read the current waypoint." end
    if not q then
        if existing and state.ownedPin and matches(existing,state.ownedPin) and C_Map.ClearUserWaypoint then
            state.pinBusy=true;pcall(C_Map.ClearUserWaypoint);state.pinBusy=nil
        end
        state.ownedPin=nil;state.pendingPin=nil;state.pinRetry=nil
        return false,"No precise waypoint established."
    end
    if existing and matches(existing,q) then
        if state.pendingPin and matches(existing,state.pendingPin) then state.ownedPin=state.pendingPin end
        state.pendingPin=nil;state.pinRetry=nil
        local tracked=self:TrackWaypoint()
        return true,tracked and "Waypoint active" or "Waypoint placed; tracking not confirmed"
    end
    if existing and (not state.ownedPin or not matches(existing,state.ownedPin)) then
        state.pendingPin=nil;state.pinRetry=nil
        return false,"Personal waypoint preserved; clear it to resume automatic tracking."
    end
    if not UiMapPoint or type(C_Map.CanSetUserWaypointOnMap)~="function" or type(C_Map.SetUserWaypoint)~="function" then
        return false,"Waypoint API unavailable."
    end
    local allowed=call(C_Map.CanSetUserWaypointOnMap,q[1])
    if not boolean(allowed) or not allowed then return false,"This map cannot accept a waypoint right now." end
    local now=call(GetTime)
    local key=q[1]..":"..q[2]..":"..q[3]
    if number(now) and state.pinRetry and state.pinRetry.key==key and now<state.pinRetry.untilTime then
        return false,state.pinRetry.note
    end
    local point=call(UiMapPoint.CreateFromCoordinates,q[1],q[2]/100,q[3]/100)
    if not tbl(point) then return false,"Invalid waypoint coordinates." end
    state.pinBusy=true
    local ok,placed=pcall(C_Map.SetUserWaypoint,point)
    state.pinBusy=nil
    if ok and boolean(placed) and placed then state.pendingPin={q[1],q[2],q[3]} else state.pendingPin=nil end
    local readBack,actual=self:ReadWaypoint()
    if readBack and actual and matches(actual,q) then
        state.ownedPin={q[1],q[2],q[3]};state.pendingPin=nil;state.pinRetry=nil
        local tracked=self:TrackWaypoint()
        return true,tracked and "Waypoint active" or "Waypoint placed; tracking not confirmed"
    end
    local note=ok and boolean(placed) and placed and "Waypoint placement not yet confirmed; retrying automatically." or "Waypoint refused; retrying when eligible."
    if number(now) then state.pinRetry={key=key,untilTime=now+2,note=note} end
    return false,note
end
-- A narrowly scoped navigation ticker is needed because ordinary movement
-- has no reliable arrival event. It exists only for a selected, verified
-- owned multi-spawn waypoint; no full catalog scans or UI work while hidden.
function Auto:StopSpawnNavigation()
    if state.spawnTicker then state.spawnTicker:Cancel();state.spawnTicker=nil end
    state.spawnNavigation=nil
end
function Auto:SpawnRewardsCollected(a)
    if not C_MountJournal or not a.rewards or #a.rewards==0 then return false end
    for _,reward in ipairs(a.rewards) do
        local _,spell,_,_,_,_,_,_,_,_,owned,id=call(C_MountJournal.GetMountInfoByID,reward.id)
        if not number(id) or id~=reward.id or not number(spell) or spell~=reward.spell
            or not boolean(owned) or not owned then return false end
    end
    return true
end
function Auto:TickSpawnNavigation()
    local nav=state.spawnNavigation
    if not nav then self:StopSpawnNavigation();return end
    if state.selected~=nav.key or state.spawnSweep~=nav.sweep
        or (BM_IsEnabled and not BM_IsEnabled()) then self:StopSpawnNavigation();return end
    if not safe() or state.pinBusy then return end
    local observed,existing=self:ReadWaypoint()
    if not observed then return end
    if not existing or not state.ownedPin or not matches(existing,state.ownedPin) or not matches(existing,nav.point) then
        nav.sweep.paused=true;self:StopSpawnNavigation();return
    end
    if self:SpawnRewardsCollected(nav.action) then
        self:StopSpawnNavigation()
        self:ApplyWaypoint(nil)
        invalidate(true);notify()
        return
    end
    if BearMinimum.FarmRareFinder and BearMinimum.FarmRareFinder:IsDetected(nav.key) then return end
    local player=self:SpawnPlayerPosition()
    if not player.map or not number(player.px) or not number(player.py) then return end
    local q=nav.point
    if player.map~=q[1] then return end
    local sweep=nav.sweep
    local arrivedZone=sweep.awaitArrival==player.map
    if arrivedZone then
        -- Replace the travel pin with location 1, calculated from actual
        -- entry position, before counting any location as visited.
        sweep.order={};sweep.nextOrder=0;sweep.awaitArrival=nil
        if sweep.sizes[player.map] and not sweep.sizes[player.map].verified then sweep.sizes[player.map]=nil end
    else
        local size=self:SpawnMapSize(sweep,q[1])
        if not size.verified then return end
        local yards=self:SpawnDistance(sweep,q,{player.map,player.px,player.py})
        if yards>25 then return end
        sweep.checked[spawnIdentity(q)]=true
        if state.spawnChoice and state.spawnChoice.key==nav.key then state.spawnChoice=nil end
    end
    local nextPoint=self:SpawnPoint(nav.action,{map=player.map,overviewPlayer=player})
    state.teleportKey=nil
    if not nextPoint then
        self:StopSpawnNavigation();self:ApplyWaypoint(nil);notify();return
    end
    local ok=self:ApplyWaypoint(nextPoint)
    if ok and state.ownedPin and sameSpawn(state.ownedPin,nextPoint) then
        nav.point={nextPoint[1],nextPoint[2],nextPoint[3]}
    else
        -- Do not navigate from a waypoint that we cannot verify.
        self:StopSpawnNavigation()
    end
    notify()
end
function Auto:StartSpawnNavigation(a,q)
    local sweep=state.spawnSweep
    if not sweep or sweep.key~=a.key or not q or not state.ownedPin or not sameSpawn(state.ownedPin,q) then
        self:StopSpawnNavigation();return
    end
    state.spawnNavigation={key=a.key,sweep=sweep,action=a,point={q[1],q[2],q[3]}}
    if not state.spawnTicker and C_Timer and type(C_Timer.NewTicker)=="function" then
        state.spawnTicker=C_Timer.NewTicker(0.5,function() Auto:TickSpawnNavigation() end)
    end
end
function Auto:Navigate()
    if not state.visible or not safe() then return false,"Wait until combat ends." end
    if state.pinBusy then return false,"Waypoint update pending." end
    local p=plan()
    if p.waitingSelection then
        if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:Clear() end
        self:StopSpawnNavigation();return false,"Waiting for fresh lockout information."
    end
    local a=p.actions[p.index]
    if BearMinimum.FarmRareFinder then BearMinimum.FarmRareFinder:SetAction(a) end
    local q,list=self:SpawnPoint(a,p)
    local rareVisit=a and a.rareApproach and state.rareVisit
    if rareVisit and rareVisit.key==a.key then
        self:StopSpawnNavigation()
        -- Once placed, do not reissue or retrack this rare waypoint when
        -- arrival, player movement, RareScanner or a UI refresh changes it.
        if rareVisit.placed then
            local observed,existing=self:ReadWaypoint()
            return observed and existing and matches(existing,rareVisit.point) or false,nil
        end
    end
    if a and #list>=2 then
        local sweep=spawnSweep(a.key)
        if sweep.paused then return false,"Search paused; click a map marker to resume." end
        if not q then
            self:StopSpawnNavigation();self:ApplyWaypoint(nil)
            return false,"All spawn locations reached. Mount not yet confirmed; click a marker to search again."
        end
    else self:StopSpawnNavigation() end
    local ok,note=self:ApplyWaypoint(q)
    if ok and rareVisit and rareVisit.key==a.key and sameSpawn(q,rareVisit.point) then rareVisit.placed=true end
    if a and #list>=2 then
        if ok then
            self:StartSpawnNavigation(a,q)
            if not state.spawnTicker then return ok,"Waypoint placed; automatic arrival tracking unavailable." end
            if q and p.map==q[1] and not self:SpawnMapSize(spawnSweep(a.key),q[1]).verified then
                return ok,"Waypoint active; map distance unavailable. Click the next marker manually."
            end
        else self:StopSpawnNavigation() end
    end
    return ok,note
end
local events=CreateFrame("Frame")
local eventNames={"UPDATE_INSTANCE_INFO","COMPANION_LEARNED","COMPANION_UNLEARNED","NEW_MOUNT_ADDED",
    "PLAYER_MONEY","CURRENCY_DISPLAY_UPDATE","BAG_UPDATE_DELAYED","UPDATE_FACTION","QUEST_LOG_UPDATE",
    "TRADE_SKILL_SHOW","TRADE_SKILL_UPDATE","TRADE_SKILL_CLOSE","SKILL_LINES_CHANGED",
    "ACHIEVEMENT_EARNED","CRITERIA_UPDATE","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED",
    "PLAYER_TARGET_CHANGED","COVENANT_CHOSEN","COVENANT_SANCTUM_RENOWN_LEVEL_CHANGED",
    "PLAYER_SPECIALIZATION_CHANGED","PLAYER_EQUIPMENT_CHANGED","TRAIT_CONFIG_UPDATED","ARTIFACT_HISTORY_READY","ARTIFACT_COMPLETE","GARRISON_MISSION_LIST_UPDATE","GARRISON_MISSION_COMPLETE_RESPONSE",
    "ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","TOYS_UPDATED","HEIRLOOMS_UPDATED","LFG_UPDATE_RANDOM_INFO","CHALLENGE_MODE_MAPS_UPDATE","MYTHIC_PLUS_CURRENT_AFFIX_UPDATE","GOSSIP_SHOW","GOSSIP_CLOSED","PERKS_PROGRAM_DATA_REFRESH","PERKS_PROGRAM_CURRENCY_AWARDED","PERKS_PROGRAM_PURCHASE_SUCCESS","PERKS_PROGRAM_ACTIVITIES_UPDATED","SPELL_UPDATE_COOLDOWN","BAG_UPDATE_COOLDOWN","USER_WAYPOINT_UPDATED","BOSS_KILL",
    "CONTRIBUTION_CHANGED","CONTRIBUTION_COLLECTOR_UPDATE","CONTRIBUTION_COLLECTOR_UPDATE_SINGLE"}
local function scheduleReset()
    if state.resetTimer then state.resetTimer:Cancel();state.resetTimer=nil end
    if not state.visible or not C_Timer or type(C_Timer.NewTimer)~="function" or not C_DateAndTime then return end
    local daily=call(C_DateAndTime.GetSecondsUntilDailyReset)
    local weekly=call(C_DateAndTime.GetSecondsUntilWeeklyReset)
    local delay
    if number(daily) and daily>=0 then delay=daily end
    if number(weekly) and weekly>=0 and (not delay or weekly<delay) then delay=weekly end
    if not delay then return end
    local generation=state.generation
    local now=call(GetTime)
    if number(now) then state.resetDeadline=now+math.max(2,delay+2) end
    state.resetTimer=C_Timer.NewTimer(math.max(2,delay+2),function()
        if not state.visible or state.generation~=generation then return end
        state.resetTimer=nil;state.resetDeadline=nil
        if not safe() then state.resetPending=true;return end
        state.resetPending=nil;invalidate(true);requestLockouts();notify();scheduleReset()
    end)
end
local function queue()
    if state.queued then return end
    state.queued=true
    local generation=state.generation
    local function finish()
        if state.generation~=generation then return end
        state.queued=false
        if state.visible and safe() then notify() end
    end
    if C_Timer and type(C_Timer.After)=="function" then C_Timer.After(0.2,finish) else finish() end
end
events:SetScript("OnEvent",function(_,event,unit)
    if not state.visible or not safe() then return end
    if event=="UNIT_AURA" and unit~="player" then return end
    if event=="USER_WAYPOINT_UPDATED" then if not state.pinBusy then queue() end;return end
    if event=="BAG_UPDATE_COOLDOWN" then
        local active=state.plan and state.plan.actions[state.plan.index]
        if active and (active.instance==603 or active.instance==967) then
            state.teleportKey=nil;queue()
        end
        return
    end
    if event=="PLAYER_REGEN_ENABLED" then
        -- Reconcile observations ignored during combat and rearm the reset.
        if state.resetPending then state.resetPending=nil end
        invalidate(true);requestLockouts();scheduleReset();queue();return
    end
    if event=="UPDATE_INSTANCE_INFO" then state.lockoutFresh=true
    elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="BOSS_KILL" then requestLockouts()
    end
    local collectionChanged=event=="NEW_MOUNT_ADDED" or event=="COMPANION_LEARNED" or event=="COMPANION_UNLEARNED"
        or event=="PLAYER_ENTERING_WORLD"
    if event=="SPELL_UPDATE_COOLDOWN" or event=="SPELLS_CHANGED" or event=="TOYS_UPDATED" then
        state.teleportKey=nil
        if event=="TOYS_UPDATED" then invalidate(false) end
    else
        invalidate(collectionChanged)
    end
    queue()
end)
function Auto:SetVisible(visible)
    visible=visible==true and self:IsEnabled() and safe()
    if state.visible==visible then return end
    state.visible=visible;state.generation=state.generation+1;state.queued=false
    if not visible then
        events:UnregisterAllEvents()
        if state.resetTimer then state.resetTimer:Cancel();state.resetTimer=nil end
        state.plan=nil;state.collection=nil;state.collectionDirty=true;state.dirty=true
        return
    end
    local now=call(GetTime)
    if state.resetPending or (number(now) and state.resetDeadline and now>=state.resetDeadline) then
        state.resetPending=nil;state.resetDeadline=nil
    end
    state.pinRetry=nil
    for _,event in ipairs(eventNames) do pcall(events.RegisterEvent,events,event) end; pcall(events.RegisterUnitEvent,events,"UNIT_AURA","player")
    invalidate(true);requestLockouts();scheduleReset()
    if C_MythicPlus then call(C_MythicPlus.RequestMapInfo) end
end
