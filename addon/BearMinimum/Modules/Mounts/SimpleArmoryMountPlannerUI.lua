-- TT-126: Compact, one-step Simple Armory travel/farming guide.
-- Addon-owned docked panel; read-only World Map visibility observation.
-- Blizzard's map layout/tabs and existing Teleports controls remain untouched.
BearMinimum = BearMinimum or {}
BearMinimum = BearMinimum or {}
local Planner = BearMinimum.SimpleArmoryMountPlanner
if not Planner then return end
local Auto = BearMinimum.AutomaticMountPlanner
local overviewFrame, overviewText, overviewPageLabel
local overviewPage=1
local footerButtons={}
local rewardButtons, currentRewards = {}, {}
local spawnView

local frame, importFrame, editor, importStatus, confirm, teleportButton, teleportIcon, mountLink, waypointButton
local sourceLinkFrame
local panelBody, collapseButton, detailHover, collapsed = nil, nil, nil, false
local mapObserved = false
local dockBelow = false
local currentTitle, currentAction, currentInfo, routeProgress, statusText
local UI_WIDTH = 492
local HEADER_HEIGHT = 28
local PANEL_MARGIN = 14
local message = ""
local currentTeleportKey

local function Secret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) or false
end
local function Label(parent, font, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    text:SetWidth(width)
    text:SetWordWrap(true)
    text:SetJustifyH("LEFT")
    return text
end
local function Button(parent, title, width, handler)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetText(title)
    button:SetScript("OnClick", handler)
    return button
end
local function Safe()
    return type(InCombatLockdown) ~= "function" or not InCombatLockdown()
end
-- The secure teleport-action child protects its parent chain. Only the
-- secure combat state handler hides the panel during lockdown; insecure
-- visibility and layout changes remain restricted to out-of-combat Lua.
local function HidePanelOutOfCombat()
    if not Safe() or not frame then return end
    if Auto then Auto:SetVisible(false) end
    if overviewFrame and overviewFrame:IsShown() then overviewFrame:Hide() end
    if frame:IsShown() then frame:Hide() end
end
local function Inform(note)
    message = tostring(note or "")
    Planner:Print(message)
    if importStatus and importFrame and importFrame:IsShown() then
        importStatus:SetText(message)
    end
    Planner:NotifyChanged()
end
local function Confirm(title, text, action)
    if not Safe() then Inform("Finish combat before changing route progress.") return end
    if not confirm then
        confirm = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")
        confirm:SetSize(440, 181)
        confirm:SetPoint("CENTER")
        confirm:SetFrameStrata("FULLSCREEN_DIALOG")
        confirm:SetFrameLevel(240)
        local body = Label(confirm, "GameFontHighlight", 390)
        body:SetPoint("TOPLEFT", confirm, "TOPLEFT", 25, -48)
        confirm.body = body
        local yes = Button(confirm, "Confirm", 112, function()
            local callback = confirm.callback
            confirm:Hide()
            if callback then callback() end
        end)
        yes:SetPoint("BOTTOMRIGHT", confirm, "BOTTOM", -6, 16)
        local no = Button(confirm, "Cancel", 112, function() confirm:Hide() end)
        no:SetPoint("BOTTOMLEFT", confirm, "BOTTOM", 6, 16)
        confirm:Hide()
    end
    confirm.TitleText:SetText(title)
    confirm.body:SetText(text)
    confirm.callback = action
    confirm:Show()
end

local function ImportNow()
    local content = editor and editor:GetText() or ""
    local result, err = Planner:Parse(content)
    if not result then Inform(err) return end
    local function Apply()
        local ok, count = Planner:Import(content)
        if not ok then Inform(count) return end
        message = ""
        importFrame:Hide()
        if Auto then Auto:Refresh(false) else
            Planner:OnZoneArrival()
            Planner:ApplyRequiredDifficulty()
            Planner:NotifyChanged()
        end
        Planner:Print("Saved " .. count .. " imported reference instructions. Automatic route uses live eligibility.")
    end
    local previous = Planner:GetRoute()
    if previous and #previous.steps > 0 then
        Confirm("Update Your Route",
            "Reimporting updates the route and preserves current-reset progress for matching targets. Changed or removed targets cannot carry old progress; one prior route backup is retained. Continue?", Apply)
    else
        Apply()
    end
end

local function OpenImport()
    if not Safe() then Inform("Import your route outside combat.") return end
    if not importFrame then
        importFrame = CreateFrame("Frame", "BearMinimumSimpleArmoryMountImport", UIParent, "BasicFrameTemplateWithInset")
        importFrame:SetSize(665, 487)
        importFrame:SetPoint("CENTER")
        importFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        importFrame:SetFrameLevel(190)
        importFrame.TitleText:SetText("Simple Armory • Import Mount Route")
        importFrame:EnableMouse(true)
        importFrame:SetMovable(true)
        importFrame:RegisterForDrag("LeftButton")
        importFrame:SetScript("OnDragStart", function(self) if Safe() then self:StartMoving() end end)
        importFrame:SetScript("OnDragStop", importFrame.StopMovingOrSizing)
        local hint = Label(importFrame, "GameFontHighlightSmall", 605)
        hint:SetPoint("TOPLEFT", importFrame, "TOPLEFT", 24, -41)
        hint:SetText("Optional reference import: paste the entire Simple Armory table. The automatic planner does not require an import.")
        local scroller = CreateFrame("ScrollFrame", nil, importFrame, "UIPanelScrollFrameTemplate")
        scroller:SetPoint("TOPLEFT", importFrame, "TOPLEFT", 25, -83)
        scroller:SetSize(602, 302)
        editor = CreateFrame("EditBox", nil, scroller)
        editor:SetSize(569, 302)
        editor:SetFontObject("ChatFontNormal")
        editor:SetMultiLine(true)
        editor:SetAutoFocus(false)
        editor:SetMaxLetters(65000)
        editor:SetTextInsets(6, 5, 5, 5)
        editor:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        editor:SetScript("OnTextChanged", function(self)
            self:SetHeight(math.max(302, (self:GetStringHeight() or 0)+22))
        end)
        scroller:SetScrollChild(editor)
        local background = scroller:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints(scroller)
        background:SetColorTexture(0.08, 0.08, 0.08, 0.85)
        importStatus = Label(importFrame, "GameFontHighlightSmall", 605)
        importStatus:SetPoint("TOPLEFT", importFrame, "TOPLEFT", 25, -391)
        local save = Button(importFrame, "Import Route", 122, ImportNow)
        save:SetPoint("BOTTOMRIGHT", importFrame, "BOTTOM", -6, 16)
        local cancel = Button(importFrame, "Cancel", 122, function() importFrame:Hide() end)
        cancel:SetPoint("BOTTOMLEFT", importFrame, "BOTTOM", 6, 16)
        importFrame:Hide()
    end
    importStatus:SetText("")
    importFrame:Show()
    editor:SetFocus()
end

local function SetupTeleport()
    -- A secure button may be created/configured only out of combat, not from
    -- the boss-kill event while protected state may still be locked.
    if teleportButton then return end
    teleportButton = CreateFrame("Button", nil, panelBody, "SecureActionButtonTemplate")
    teleportButton:SetSize(34, 34)
    teleportButton:SetPoint("TOPRIGHT", panelBody, "TOPRIGHT", -PANEL_MARGIN, Auto and Auto:IsEnabled() and -5 or -25)
    teleportButton:RegisterForClicks("AnyDown", "AnyUp")
    teleportButton:SetFrameLevel(panelBody:GetFrameLevel()+8)
    teleportIcon = teleportButton:CreateTexture(nil, "ARTWORK")
    teleportIcon:SetAllPoints(teleportButton)
    teleportIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    -- Render one clean icon, without the scaled quickslot/cooldown overlay.
    teleportIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    teleportButton:SetScript("OnEnter", function(self)
        local entry = self.portalEntry
        if not entry or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if entry.isToy and type(entry.toyID) == "number" and GameTooltip.SetToyByItemID then
            GameTooltip:SetToyByItemID(entry.toyID)
        elseif entry.isItem and type(entry.itemID) == "number" and GameTooltip.SetItemByID then
            GameTooltip:SetItemByID(entry.itemID)
        elseif entry.spellID and GameTooltip.SetSpellByID then
            GameTooltip:SetSpellByID(entry.spellID)
        else
            GameTooltip:SetText(entry.text or "Use teleport")
        end
        local owner = BearMinimum.WorldMapDungeonPortals
        if entry.needsEquip or (entry.equipSlot and owner and owner:IsGearTeleportEquipped(entry) == false) then
            GameTooltip:AddLine("Click to equip; click again when ready to teleport.", 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    teleportButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    teleportButton:SetScript("PreClick", function(self, mouseButton)
        if not Safe() or (mouseButton and mouseButton ~= "LeftButton") then return end
        local entry = self.portalEntry
        if not entry or not entry.isItem or not entry.equipSlot then return end
        local owner = BearMinimum.WorldMapDungeonPortals
        local macro = owner and owner:GearTeleportMacro(entry, true)
        self:SetAttribute("type1", macro and "macro" or nil)
        self:SetAttribute("macrotext1", macro)
    end)
    teleportButton:Hide()
end

local function TeleportKey(entry)
    if not entry then return "" end
    return entry.isToy and ("toy:" .. tostring(entry.toyID))
        or entry.isItem and ("item:" .. tostring(entry.itemID) .. (entry.needsEquip and ":equip" or ":use"))
        or ("spell:" .. tostring(entry.spellID))
end
local function UpdateTeleport(entry)
    if not teleportButton or not Safe() then return end
    local key = TeleportKey(entry)
    if currentTeleportKey == key then
        teleportButton.portalEntry = entry
        return
    end
    currentTeleportKey = key
    for _, name in ipairs({"type1", "toy1", "item1", "spell1", "macrotext1"}) do
        teleportButton:SetAttribute(name, nil)
    end
    teleportButton.portalEntry = nil
    if not entry then
        teleportButton:Hide()
        return
    end
    local kind, value
    if entry.isToy and type(entry.toyID) == "number" then
        kind, value = "toy", entry.toyID
    elseif entry.isItem and type(entry.itemID) == "number" then
        if entry.equipSlot then
            local owner = BearMinimum.WorldMapDungeonPortals
            kind, value = "macro", owner and owner:GearTeleportMacro(entry, false)
            if not value then
                currentTeleportKey = nil
                teleportButton:Hide()
                return
            end
        else
            kind, value = "item", "item:" .. tostring(entry.itemID)
        end
    elseif type(entry.spellID) == "number" then
        kind, value = "spell", entry.spellID
    else
        teleportButton:Hide()
        return
    end
    teleportButton:SetAttribute("type1", kind)
    teleportButton:SetAttribute(kind == "macro" and "macrotext1" or kind .. "1", value)
    teleportButton.portalEntry = entry
    teleportIcon:SetTexture(entry.iconID or "Interface\\Icons\\INV_Misc_QuestionMark")
    teleportButton:Show()
end


local function OpenMountInJournal(name,mountID,spellID)
    if not Safe() then Inform("Open the Mount Journal after combat.") return end
    if type(name) ~= "string" or name == "" or Secret(name) then return end
    -- ToggleCollectionsJournal(tab) closes a journal whose selected tab is
    -- already the requested one. Use explicit show + tab selection on every
    -- click, including after closing and reopening the World Map.
    if not CollectionsJournal and type(CollectionsJournal_LoadUI) == "function" then
        local ok = pcall(CollectionsJournal_LoadUI)
        if not ok then Inform("Unable to load the Mount Journal.") return end
    end
    local journal = CollectionsJournal
    if journal and type(ShowUIPanel) == "function" then
        local ok = pcall(ShowUIPanel, journal)
        if not ok then Inform("Unable to show the Mount Journal.") return end
        if type(CollectionsJournal_SetTab) == "function" then
            pcall(CollectionsJournal_SetTab, journal, 1)
        end
    elseif type(ToggleCollectionsJournal) == "function" then
        -- Only use the toggle as a fallback when the journal is actually hidden.
        if not journal or not journal:IsShown() then
            local ok = pcall(ToggleCollectionsJournal, 1)
            if not ok then Inform("Unable to open the Mount Journal.") return end
        end
    else
        Inform("WoW's Collections journal is unavailable.")
        return
    end
    if C_MountJournal and type(C_MountJournal.SetSearch) == "function" then
        pcall(C_MountJournal.SetSearch, name)
    end
    -- The native selection function updates the model preview and scrolls
    -- to the exact mount. Retain name search when the ID or API is unavailable.
    if type(mountID)=="number" and not Secret(mountID) and mountID>0
        and type(spellID)=="number" and not Secret(spellID) and spellID>0
        and C_MountJournal and type(C_MountJournal.GetMountInfoByID)=="function"
        and type(MountJournal_SelectByMountID)=="function" then
        local ok,liveName,liveSpell,_,_,_,_,_,_,_,_,_,liveID=pcall(C_MountJournal.GetMountInfoByID,mountID)
        if ok and type(liveName)=="string" and not Secret(liveName) and liveName==name
            and type(liveID)=="number" and not Secret(liveID) and liveID==mountID
            and type(liveSpell)=="number" and not Secret(liveSpell) and liveSpell==spellID then
            pcall(MountJournal_SelectByMountID,mountID)
        end
    end
end

-- WoW addons cannot open an external browser. The explicit name click
-- presents the exact source URL in an owned edit box for manual copying.
local function OpenSourceLink(name,url)
    if not Safe() or Secret(name) or Secret(url) or type(url)~="string" or not url:find("https://www.wowhead.com/",1,true) then return end
    if not sourceLinkFrame then
        sourceLinkFrame=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
        sourceLinkFrame:SetSize(500,120)
        sourceLinkFrame:SetPoint("CENTER")
        sourceLinkFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        sourceLinkFrame:SetFrameLevel(250)
        sourceLinkFrame:SetClampedToScreen(true)
        local input=CreateFrame("EditBox",nil,sourceLinkFrame,"InputBoxTemplate")
        input:SetSize(440,24)
        input:SetPoint("TOP",sourceLinkFrame,"TOP",0,-44)
        input:SetAutoFocus(false)
        input:SetScript("OnEscapePressed",function() sourceLinkFrame:Hide() end)
        sourceLinkFrame.input=input
        local hint=Label(sourceLinkFrame,"GameFontHighlightSmall",440)
        hint:SetPoint("TOP",input,"BOTTOM",0,-7)
        hint:SetText("Ctrl+C to copy the link, then paste it into your browser.")
    end
    sourceLinkFrame.TitleText:SetText(name or "Source")
    sourceLinkFrame:Show()
    sourceLinkFrame.input:SetText(url)
    sourceLinkFrame.input:SetFocus()
    sourceLinkFrame.input:HighlightText()
end

local function RewardSummary(step)
    local entries = {}
    for index, reward in ipairs(step and step.rewards or {}) do
        local name = reward.mount
        if type(name) == "string" and name ~= "" then
            local owned = Planner:IsMountCollected(name) and " |cff64e39e[Owned]|r" or ""
            local title = index == 1 and ("|cff83d7ff" .. name .. "|r |cffbbbbbb[Mount Journal]|r")
                or ("|cffffe093" .. name .. "|r")
            entries[#entries + 1] = title .. owned
        end
    end
    return table.concat(entries, "   |   ")
end


-- The map remains Blizzard-owned. Our independent UIParent panel merely
-- observes map visibility and is positioned alongside its lower edge.
local function PositionPanel()
    if not Safe() or not frame or not WorldMapFrame then return end
    -- Read the native map geometry, but never anchor a protected planner
    -- hierarchy to Blizzard's World Map. Such a dependency can make the
    -- relative frame subject to protected anchor restrictions.
    local mapWidth = WorldMapFrame:GetWidth()
    local mapLeft = WorldMapFrame:GetLeft()
    local mapBottom = WorldMapFrame:GetBottom()
    local mapScale = WorldMapFrame:GetEffectiveScale()
    local panelScale = frame:GetEffectiveScale()
    local uiLeft = UIParent:GetLeft() or 0
    local uiBottom = UIParent:GetBottom() or 0
    local uiScale = UIParent:GetEffectiveScale()
    for _, value in ipairs({mapWidth, mapLeft, mapBottom, mapScale, panelScale, uiLeft, uiBottom, uiScale}) do
        if Secret(value) or type(value) ~= "number" then return end
    end
    if not mapWidth or not mapLeft or not mapBottom or not mapScale or not panelScale
        or not uiScale or panelScale <= 0 or mapScale <= 0 or uiScale <= 0 then return end
    local x = (mapLeft * mapScale - uiLeft * uiScale) / panelScale
    local y = (mapBottom * mapScale - uiBottom * uiScale) / panelScale
    local width = mapWidth * mapScale / panelScale
    if width >= UI_WIDTH then frame:SetWidth(width) end
    if not collapsed then dockBelow = y >= frame:GetHeight() + 8 end
    frame:ClearAllPoints()
    if dockBelow then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y - 3)
    else
        frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y + 8)
    end
    return true
end

local function SaveCollapsed()
    local db = type(BM_DB) == "function" and BM_DB()
    if type(db) == "table" then
        db.simpleArmoryMapPanelCollapsed = collapsed
    end
end

local function SetCollapsed(value)
    if not Safe() then return end
    collapsed = value == true
    if panelBody then panelBody:SetShown(not collapsed) end
    if collapsed then spawnView=nil;Planner:SyncSpawnMarkers() end
    if routeProgress then routeProgress:SetShown(not collapsed or (Auto and Auto:IsEnabled())) end
    if collapseButton then collapseButton:SetText(collapsed and "+" or "-") end
    if frame then
        if Auto then Auto:SetVisible(not collapsed and frame:IsShown() and Auto:IsEnabled()) end
        if collapsed then frame:SetHeight(HEADER_HEIGHT) end
        if not collapsed then Planner:NotifyChanged() end
        PositionPanel()
    end
    SaveCollapsed()
end

local function TextHeight(label, minimum, maximum)
    local value = label:GetStringHeight()
    if Secret(value) or type(value) ~= "number" then value = minimum end
    return math.min(maximum, math.max(minimum, math.ceil(value + 1)))
end

-- Automatic reward names occupy a separate, wrapping row. Each button
-- owns its own journal action; the source link above remains independent.
local function LayoutRewardLinks(maxWidth,y)
    local x,lineHeight,used=0,0,0
    for _,reward in ipairs(currentRewards) do
        local name=reward.name
        if type(name)=="string" and name~="" and not Secret(name) then
            used=used+1
            local b=rewardButtons[used]
            if not b then
                b=CreateFrame("Button",nil,panelBody)
                b:SetFrameLevel(panelBody:GetFrameLevel()+3)
                b.label=Label(b,"GameFontHighlightSmall",maxWidth)
                b.label:SetPoint("TOPLEFT",b,"TOPLEFT")
                b.label:SetTextColor(0.51,0.84,1)
                b:SetScript("OnClick",function(self)
                    if Safe() and self.mountName then OpenMountInJournal(self.mountName,self.mountID,self.mountSpell) end
                end)
                b:SetScript("OnEnter",function(self)
                    if not GameTooltip or not self.mountName then return end
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(self.mountName)
                    GameTooltip:AddLine("Click to view this mount in Collections",0.7,0.9,1)
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
                rewardButtons[used]=b
            end
            b.mountName=name;b.mountID=reward.id;b.mountSpell=reward.spell
            b.label:SetWidth(maxWidth)
            b.label:SetText("["..name.."]")
            local measured=b.label:GetStringWidth()
            if Secret(measured) or type(measured)~="number" then measured=maxWidth end
            local width=math.min(maxWidth,math.max(16,math.ceil(measured+4)))
            b.label:SetWidth(width)
            local height=TextHeight(b.label,17,110)
            b.label:SetHeight(height)
            if x>0 and x+width>maxWidth then
                y=y+lineHeight+3;x=0;lineHeight=0
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",panelBody,"TOPLEFT",PANEL_MARGIN+x,-y)
            b:SetSize(width,height)
            b:Show()
            x=x+width+8;lineHeight=math.max(lineHeight,height)
        end
    end
    for i=used+1,#rewardButtons do
        rewardButtons[i].mountName=nil;rewardButtons[i].mountID=nil;rewardButtons[i].mountSpell=nil
        rewardButtons[i]:Hide()
    end
    return used>0 and y+lineHeight+4 or y
end

-- A compact addon-owned disclosure with reusable coordinate buttons.
-- It never changes the native map's layout or the mount route selection.
-- Read-only native geometry. MapCanvas's native view rectangle is derived
-- from the scroll offsets, unscaled canvas size and current canvas scale.
-- Reference: Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua,
-- CalculateViewRect. Never add a provider, acquire a native pin, parent
-- to the map, or anchor to its protected frames.
function Planner:ReadSpawnMapGeometry()
    local map=WorldMapFrame
    if not Safe() or not map or not map:IsShown() then return nil end
    local ok,id,l,b,w,h,viewportScale,zoom,cw,ch,hs,vs,us,ul,ub=pcall(function()
        local viewport=map:GetCanvasContainer()
        local canvas=map:GetCanvas()
        local left,bottom,width,height=viewport:GetRect()
        local canvasWidth,canvasHeight=canvas:GetSize()
        return map:GetMapID(),left,bottom,width,height,viewport:GetEffectiveScale(),map:GetCanvasScale(),
            canvasWidth,canvasHeight,viewport:GetHorizontalScroll(),viewport:GetVerticalScroll(),
            UIParent:GetEffectiveScale(),UIParent:GetLeft(),UIParent:GetBottom()
    end)
    if not ok then return nil end
    local values={id,l,b,w,h,viewportScale,zoom,cw,ch,hs,vs,us,ul,ub}
    for i=1,14 do
        local v=values[i]
        if Secret(v) or type(v)~="number" or v~=v or math.abs(v)==math.huge then return nil end
    end
    if w<=0 or h<=0 or viewportScale<=0 or zoom<=0 or cw<=0 or ch<=0 or us<=0 then return nil end
    local g={map=id,left=l*viewportScale/us-ul,bottom=b*viewportScale/us-ub,
        width=w*viewportScale/us,height=h*viewportScale/us,scale=viewportScale*zoom/us,
        canvasWidth=cw,canvasHeight=ch,scrollX=hs,scrollY=vs}
    return g
end
function Planner:ProjectSpawnMarker(point,g)
    if not point or not g or point[1]~=g.map then return nil end
    local x=(point[2]/100*g.canvasWidth-g.scrollX)*g.scale
    local y=g.height-(point[3]/100*g.canvasHeight-g.scrollY)*g.scale
    -- Clip, rather than clamp, offscreen points. The marker is always
    -- centered on the actual location and never implies a different one.
    if x<7 or y<7 or x>g.width-7 or y>g.height-7 then return nil end
    return g.left+x,g.bottom+y
end
function Planner:RenderSpawnMarkers(layer,force)
    if not Safe() then return end
    local view=spawnView
    local g=view and self:ReadSpawnMapGeometry()
    local signature=g and table.concat({g.map,g.left,g.bottom,g.width,g.height,g.scale,g.canvasWidth,g.canvasHeight,g.scrollX,g.scrollY},":") or ""
    if not force and layer.lastView==view and layer.geometry==signature then return end
    layer.lastView=view;layer.geometry=signature
    local used=0
    if g and view then
        for index,entry in ipairs(view.rows) do
            local x,y=self:ProjectSpawnMarker(entry.point,g)
            if x then
                used=used+1
                local button=layer.buttons[used]
                if not button then
                    button=CreateFrame("Button",nil,layer)
                    button:SetSize(14,14)
                    button:SetFrameLevel(layer:GetFrameLevel()+1)
                    button.fill=button:CreateTexture(nil,"ARTWORK")
                    button.fill:SetAllPoints(button)
                    local mask=button:CreateMaskTexture(nil,"ARTWORK")
                    mask:SetAllPoints(button)
                    mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
                    button.fill:AddMaskTexture(mask)
                    button.label=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                    button.label:SetPoint("CENTER")
                    button.label:SetFont("Fonts\\FRIZQT__.TTF",9,"OUTLINE")
                    button.label:SetTextColor(1,1,1)
                    button:SetScript("OnEnter",function(b)
                        if not Safe() or not b.spawnPoint then return end
                        b:SetSize(18,18);b:SetAlpha(1)
                        b:SetFrameLevel(layer:GetFrameLevel()+2)
                    end)
                    button:SetScript("OnLeave",function(b)
                        if not Safe() then return end
                        b:SetSize(14,14);b:SetAlpha(b.spawnAlpha or 0.72)
                        b:SetFrameLevel(layer:GetFrameLevel()+1)
                    end)
                    button:SetScript("OnClick",function(b)
                        if not Safe() or not Auto or not spawnView or spawnView.key~=b.routeKey or not b.spawnPoint then return end
                        local geometry=Planner:ReadSpawnMapGeometry()
                        if geometry and geometry.map==b.spawnPoint[1] then Auto:ChooseSpawn(b.routeKey,b.spawnPoint) end
                    end)
                    layer.buttons[used]=button
                end
                button.routeKey=view.key;button.spawnPoint=entry.point
                button.label:SetText(tostring(entry.number or index))
                if entry.active then
                    button.fill:SetColorTexture(0.12,0.65,0.30,1);button.spawnAlpha=0.88
                elseif entry.checked then
                    button.fill:SetColorTexture(0.38,0.38,0.38,1);button.spawnAlpha=0.62
                else
                    button.fill:SetColorTexture(0.22,0.24,0.27,1);button.spawnAlpha=0.75
                end
                local hovered=button:IsMouseOver()
                button:SetSize(hovered and 18 or 14,hovered and 18 or 14)
                button:SetAlpha(hovered and 1 or button.spawnAlpha)
                button:SetFrameLevel(layer:GetFrameLevel()+(hovered and 2 or 1))
                button:ClearAllPoints()
                button:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
                button:Show()
            end
        end
    end
    for i=used+1,#layer.buttons do
        local b=layer.buttons[i];b.routeKey=nil;b.spawnPoint=nil;b:Hide()
    end
end
-- Observe native scroll and range changes without owning the map.
-- Coalesce geometry notifications and read after Blizzard returns.
function Planner:QueueSpawnGeometry()
    local layer=self.spawnMarkerLayer
    if not Safe() or not layer or not layer:IsShown() or not layer:IsVisible() or layer.geometryQueued then return end
    if not C_Timer or type(C_Timer.After)~="function" then return end
    layer.geometryQueued=true
    C_Timer.After(0,function()
        layer.geometryQueued=nil
        if Safe() and layer:IsShown() and layer:IsVisible() then
            Planner:RenderSpawnMarkers(layer,false)
        end
    end)
end
function Planner:ObserveSpawnMapGeometry()
    if self.spawnGeometryObserved or not WorldMapFrame then return end
    local ok,viewport=pcall(function() return WorldMapFrame:GetCanvasContainer() end)
    if not ok or not viewport or type(viewport.HookScript)~="function" or not EventRegistry
        or type(EventRegistry.RegisterCallback)~="function" then return end
    self.spawnGeometryObserved=true
    -- Native ScrollFrame script notifications and the public UI event
    -- registry. No replacement of handlers or MapCanvas ownership.
    local function changed() Planner:QueueSpawnGeometry() end
    viewport:HookScript("OnHorizontalScroll",changed)
    viewport:HookScript("OnVerticalScroll",changed)
    viewport:HookScript("OnScrollRangeChanged",changed)
    viewport:HookScript("OnSizeChanged",changed)
    EventRegistry:RegisterCallback("MapCanvas.MapSet",changed,self)
end
function Planner:SyncSpawnMarkers()
    if not Safe() or not frame then return end
    local layer=self.spawnMarkerLayer
    if not spawnView or #spawnView.rows<2 or collapsed then
        if layer then
            layer:Hide()
            for _,b in ipairs(layer.buttons) do b.routeKey=nil;b.spawnPoint=nil;b:Hide() end
            layer.lastView=nil;layer.geometry=nil
        end
        return
    end
    if not layer then
        -- The existing addon-owned secure root hides this entire hierarchy
        -- in combat. Mouse input belongs only to the small marker buttons.
        layer=CreateFrame("Frame",nil,frame)
        layer:SetAllPoints(UIParent)
        layer:SetFrameLevel(frame:GetFrameLevel()+2)
        layer:EnableMouse(false)
        layer.buttons={}
        self:ObserveSpawnMapGeometry()
        self.spawnMarkerLayer=layer
    end
    layer:Show()
    self:RenderSpawnMarkers(layer,true)
end
local function Reflow()
    if not Safe() or not frame or collapsed then return end
    local y = 7
    local automatic=Auto and Auto:IsEnabled()
    currentTitle:SetShown(not automatic)
    if not automatic then
        currentTitle:ClearAllPoints()
        currentTitle:SetPoint("TOPLEFT", panelBody, "TOPLEFT", PANEL_MARGIN, -y)
        y = y + 15
    end

    local panelWidth = frame:GetWidth()
    local textWidth = panelWidth - 2 * PANEL_MARGIN
    local teleportVisible = teleportButton and teleportButton:IsShown()
    currentAction:SetWidth(teleportVisible and panelWidth - 72 or textWidth)
    local actionHeight = TextHeight(currentAction, 17, 62)
    currentAction:SetHeight(actionHeight)
    currentAction:ClearAllPoints()
    currentAction:SetPoint("TOPLEFT", panelBody, "TOPLEFT", PANEL_MARGIN, -y)
    y = y + actionHeight + 4

    local detailWidth=automatic and teleportVisible and panelWidth-72 or textWidth
    if automatic then y=LayoutRewardLinks(detailWidth,y) end
    currentInfo:SetWidth(detailWidth)
    statusText:SetWidth(textWidth)
    local infoHeight = TextHeight(currentInfo, 0, 110)
    local hasInfo = currentInfo:GetText() ~= ""
    if not hasInfo then infoHeight = 0 end
    currentInfo:SetHeight(infoHeight)
    currentInfo:ClearAllPoints()
    currentInfo:SetPoint("TOPLEFT", panelBody, "TOPLEFT", PANEL_MARGIN, -y)
    if detailHover then
        detailHover:ClearAllPoints()
        detailHover:SetPoint("TOPLEFT", currentInfo, "TOPLEFT")
        detailHover:SetSize(detailWidth, infoHeight)
        detailHover:SetShown(infoHeight > 0)
    end
    if mountLink then
        mountLink:ClearAllPoints()
        mountLink:SetPoint("TOPLEFT",automatic and currentAction or currentInfo,"TOPLEFT")
        mountLink:SetSize(automatic and currentAction:GetWidth() or textWidth,automatic and actionHeight or 19)
    end
    y = y + infoHeight + (infoHeight > 0 and 4 or 0)

    local showStatus = statusText:GetText() ~= ""
    statusText:SetShown(showStatus)
    if showStatus then
        local statusHeight = TextHeight(statusText, 12, 42)
        statusText:SetHeight(statusHeight)
        statusText:ClearAllPoints()
        statusText:SetPoint("TOPLEFT", panelBody, "TOPLEFT", PANEL_MARGIN, -y)
        y = y + statusHeight + 4
    end
    -- Fit only the controls belonging to the active mode.
    local count=math.max(1,#footerButtons)
    local width=math.floor((panelWidth-2*PANEL_MARGIN-5*(count-1))/count)
    for i,b in ipairs(footerButtons) do
        b:SetWidth(width)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",PANEL_MARGIN+(i-1)*(width+5),8)
    end
    frame:SetHeight(HEADER_HEIGHT + y + 24 + 9)
    PositionPanel()
end

-- Addon-owned rows and clickable achievement labels. The user click opens
-- Blizzard's achievement UI through the current 12.1 entry point only.
function Planner:OpenOverviewAchievement(id)
    if not Safe() or type(id)~="number" or Secret(id) or id<=0 then return false end
    if type(GetAchievementInfo)~="function" or type(ShowAchievementFrameForAchievement)~="function" then
        self:Print("The achievement window is unavailable.")
        return false
    end
    local ok,live=pcall(GetAchievementInfo,id)
    if not ok or Secret(live) or type(live)~="number" or live~=id then return false end
    local opened,result=pcall(ShowAchievementFrameForAchievement,id)
    if not opened or Secret(result) or result==false then self:Print("Could not open this achievement.");return false end
    return true
end
function Planner:LayoutOverviewRows(rows)
    local child=overviewText:GetParent()
    child.rows=child.rows or {}
    for _,widget in ipairs(child.rows) do
        widget:Hide()
        for _,link in ipairs(widget.links) do link.achievementID=nil;link:Hide() end
    end
    overviewText:SetText("Source  —  Continent / Zone  —  Instructions")
    local y=30
    local function height(label,fallback)
        local h=label:GetStringHeight()
        return type(h)=="number" and not Secret(h) and math.max(fallback,h) or fallback
    end
    for i,row in ipairs(rows) do
        local widget=child.rows[i]
        if not widget then
            widget=CreateFrame("Frame",nil,child)
            widget:SetWidth(646)
            widget.heading=Label(widget,"GameFontHighlight",646)
            widget.heading:SetPoint("TOPLEFT")
            widget.detail=Label(widget,"GameFontHighlightSmall",630)
            widget.detail:SetJustifyV("TOP")
            widget.links={}
            child.rows[i]=widget
        end
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT",child,"TOPLEFT",7,-y)
        widget.heading:SetText(row.heading)
        local offset=height(widget.heading,16)+4
        widget.detail:ClearAllPoints()
        widget.detail:SetPoint("TOPLEFT",widget,"TOPLEFT",8,-offset)
        widget.detail:SetText(row.detail or "")
        offset=offset+height(widget.detail,14)+3
        for j,achievement in ipairs(row.achievements or {}) do
            local link=widget.links[j]
            if not link then
                link=CreateFrame("Button",nil,widget)
                link:SetWidth(630)
                link.label=Label(link,"GameFontHighlightSmall",630)
                link.label:SetPoint("TOPLEFT")
                link:SetScript("OnClick",function(self)
                    if self.achievementID and Planner:OpenOverviewAchievement(self.achievementID) then overviewFrame:Hide() end
                end)
                widget.links[j]=link
            end
            link.achievementID=achievement.id
            local label=(achievement.complete==false and "Complete: " or "Achievement: ")..achievement.name
                ..(achievement.progress and (" ("..achievement.progress.." complete)") or "")
                ..(achievement.complete==true and " (complete)" or "")
            link.label:SetText("|cff66bbff["..label.."]|r")
            link:ClearAllPoints()
            link:SetPoint("TOPLEFT",widget,"TOPLEFT",8,-offset)
            local h=height(link.label,17)+2
            link:SetHeight(h)
            link:Show()
            offset=offset+h+2
        end
        widget:SetHeight(offset)
        widget:Show()
        y=y+offset+12
    end
    if #rows==0 then overviewText:SetText("No supported farming sources to display.") end
    child:SetHeight(math.max(410,y+8))
end
local function RefreshOverview()
    if not Safe() or not overviewFrame or not overviewFrame:IsShown() or not Auto then return end
    local ok,content,pages,actual,rows=pcall(Auto.GetOverview,Auto,overviewPage)
    if not ok or type(content)~="string" or Secret(content) or type(rows)~="table" then
        Planner:LayoutOverviewRows({})
        overviewText:SetText("Overview unavailable. Reopen after refreshing the planner.")
        return
    end
    overviewPage=actual
    overviewPageLabel:SetText(string.format("Page %d / %d",actual,pages))
    Planner:LayoutOverviewRows(rows)
end
local function OpenOverview()
    if not Safe() or not Auto then return end
    if collapsed then SetCollapsed(false) end
    if not overviewFrame then
        overviewFrame=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
        overviewFrame:SetSize(720,510)
        overviewFrame:SetPoint("CENTER")
        overviewFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        overviewFrame.TitleText:SetText("Mount Route — Overview")
        overviewFrame:SetClampedToScreen(true)
        overviewFrame:EnableMouse(true)
        local scroll=CreateFrame("ScrollFrame",nil,overviewFrame,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",overviewFrame,"TOPLEFT",18,-38)
        scroll:SetPoint("BOTTOMRIGHT",overviewFrame,"BOTTOMRIGHT",-32,48)
        local child=CreateFrame("Frame",nil,scroll)
        child:SetSize(660,410)
        overviewText=Label(child,"GameFontHighlight",646)
        overviewText:SetPoint("TOPLEFT",child,"TOPLEFT",7,-8)
        overviewText:SetJustifyV("TOP")
        scroll:SetScrollChild(child)
        local close=Button(overviewFrame,"Close",100,function() overviewFrame:Hide() end)
        close:SetPoint("BOTTOM",overviewFrame,"BOTTOM",0,12)
        local prev=Button(overviewFrame,"Previous",90,function() overviewPage=math.max(1,overviewPage-1);RefreshOverview();scroll:SetVerticalScroll(0) end)
        prev:SetPoint("BOTTOMLEFT",overviewFrame,"BOTTOMLEFT",18,12)
        local nextPage=Button(overviewFrame,"Next",90,function() overviewPage=overviewPage+1;RefreshOverview();scroll:SetVerticalScroll(0) end)
        nextPage:SetPoint("LEFT",prev,"RIGHT",6,0)
        overviewPageLabel=Label(overviewFrame,"GameFontNormalSmall",140)
        overviewPageLabel:SetPoint("LEFT",nextPage,"RIGHT",8,0)
    end
    overviewPage=1
    overviewFrame:Show()
    RefreshOverview()
end
-- Player-facing wording only. Keep the planner's source evidence, costs,
-- lockout decisions and action objects unchanged. Both the panel and tooltip
-- use this same read-only projection.
function Planner:FormatAutomaticInstructions(target,zone)
    local key=target.key or ""
    local name=target.displayName or target.title or "the rare"
    local info=target.detail or ""
    local destination=zone and zone~="" and zone or nil
    if key=="kodo:148790" then
        return "Travel to BFA Darkshore. Find the Frightened Kodo and interact with it to receive the mount. Do not kill it."
    elseif key:match("^warfront:") then
        return "Travel to BFA "..(destination or "the marked zone")..". If the rare is available in your faction's version of the zone, defeat "..name.." for a chance at the mount."
    elseif key:match("^warbringer:") then
        return "Find and defeat the Zandalari Warbringer in "..(destination or "the marked zone").." for a chance at its mount."
    elseif key:match("^rare:") then
        return "Find and defeat "..name.." for a chance at the shared mount cage. One attempt per day."
    elseif key:match("^world:") and not key:match("^worldquest:") then
        return "Find and defeat "..name.." for a chance at the mount. One loot attempt per week."
    elseif key:match("^learn:") then
        return "Use the mount item in your bags to learn it."
    elseif key:match("^eggopen:") then
        return "Open the hatched egg in your bags. It can contain a mount you still need."
    elseif key:match("^cacheitem:") or key:match("^ownedcache:") or key:match("^familycache:") or key:match("^ownedfamily:") then
        return "Open the reward container in your bags for a chance at the mount."
    elseif key:match("^vendor:") then
        return "Visit the vendor and buy the mount if it is in stock at the listed price."
    elseif key:match("^buy:") then
        return "Buy the mount from the current vendor."
    elseif key:match("^eggfarm:94295") then
        return "Kill dinosaurs on the Isle of Giants until a Primal Egg drops. Keep the egg until it hatches."
    elseif key:match("^eggfarm:184104") then
        return "Kill flayedwing creatures in Maldraxxus until a Blight-Touched Egg drops. Keep the egg until it hatches."
    elseif key:match("^fabious:") then
        return "Find Fabious in Nazjatar and take a selfie with it using your S.E.L.F.I.E. Camera. Do not kill it."
    elseif key=="island:salvage" then
        return info:gsub("Check rotating salvage at ", "Visit "):gsub("If needed, verify and use private solo Island Expedition entry to earn Dubloons%. Only buy an exact affordable live offer%.", "Check which salvage crates are on sale. If you need more Dubloons, run private solo Island Expeditions.")
    elseif key=="protoform:forge" then
        return info:gsub("Inspect actual learned mount schematics and materials; no craft or purchase assumed%.", "Check which mount recipes you know and what materials they need."):gsub("Check actual access to Zereth Mortis and the Cypher Console%. Research Sopranian Understanding, then follow Finding Tahli through A New Architect if still required%. No recipe entitlement assumed%.", "In Zereth Mortis, research Sopranian Understanding at the Cypher Console. Complete the quest chain from Finding Tahli through A New Architect to unlock mount crafting.")
    end
    -- Replace complete diagnostic phrases rather than deleting arbitrary
    -- prerequisite clauses. Preserve specific item names, mechanics, counts,
    -- difficulty requirements, quest objectives and meaningful restrictions.
    local replacements={
        {"; verify actual access and phase on arrival.", "."},
        {"Search the current Fallen Charger patrol in the Maw. The starting area varies with the active assault; no fixed pin is assumed. Verify actual access, spawn and loot eligibility.", "Search for Fallen Charger in the Maw. Its starting point depends on which covenant assault is active."},
        {"Search for Karokta at the recorded Zaralek Cavern site; verify current spawn and loot eligibility.", "Find and defeat Karokta at the marked spot in Zaralek Cavern for a chance at the mount."},
        {"At the Pool of Mixed Monstrosities, check the actual ingredients and summon Violet Mistake using equal proportions of Viscous Oil and Mephitic Goo. Verify solo feasibility and actual loot.", "At the Pool of Mixed Monstrosities, mix equal amounts of Viscous Oil and Mephitic Goo to summon Violet Mistake. Defeat it if you can solo it."},
        {"Speak to Seeker Hilda in the Endmire when available, defeat the summoned waves and Famu the Infinite if solo-capable.", "Find Seeker Hilda in the Endmire. Speak to her, defeat the waves of enemies, then defeat Famu the Infinite if you can solo it."},
        {"Check the Uncorrupted Razorwing Egg in the Vault of Secrets when Reliwik is in rotation; interact only if available and defeat Reliwik if solo-capable.", "Go to the Vault of Secrets. When Reliwik is available, interact with the Uncorrupted Razorwing Egg and defeat Reliwik if you can solo it."},
        {"Farm eligible Ardenweald mobs. Mushroom drops are not guaranteed and current daily loot eligibility is unresolved; do not repeatedly farm after an observed defeat.", "Kill Ardenweald enemies for an Unusually Large Mushroom. Stop if you have already defeated Humon'gozz today."},
        {"Time-sensitive summon item in bags. Reach Damp Loam, plant manually before the item expires, and defeat your eligible Humon'gozz summon. Check actual spawn and loot.", "Take the mushroom in your bags to Damp Loam before it expires. Plant it and defeat Humon'gozz."},
        {"One exact feed item is in your bags. Search recorded Vol'dun candidates; feed the actual NPC, not a kill. Spawn and phase are not guaranteed.", "Find the Elusive Quickhoof in Vol'dun and feed it the item in your bags. Do not kill it."},
        {"Carry the owned Skystrider Glider to the Ancient Memorial. Check Sunrider's Blessing, then glide onto Sundancer and complete the actual challenge before the blessing expires. No ordinary-kill guarantee.", "Take your Skystrider Glider to the Ancient Memorial, get Sunrider's Blessing, glide onto Sundancer and complete the challenge before the blessing expires."},
        {"Reach the recorded Zereth Mortis pool, use your own lure and fish the spawned cluster. Defeat the eligible summon independently; actual loot/reset entitlement must be checked.", "Go to the marked pool in Zereth Mortis, use your lure, fish the spawned cluster and defeat the summoned rare if you can solo it."},
        {"Search the recorded Draenor portal candidate. Enter the actual Edge of Reality portal and loot the egg if accessible; no kill, fixed spawn timer, or guaranteed portal.", "Search for an Edge of Reality portal at the marked location. Enter it and loot the egg if you find it."},
        {"Already inside the exact recorded vision map. Click actual mailboxes, defeat a spawned Mail Muncher if solo-eligible and loot it. Do not infer daily lockout or recommend another entry cost.", "While inside the vision, click mailboxes until Mail Muncher appears. Defeat and loot it."},
        {"Kill nearby Bristlecone Terrors and Deranged Guardians until the Chompy/Tizo sequence spawns. Check actual loot eligibility; no guaranteed drop or reset assumption.", "Kill nearby Bristlecone Terrors and Deranged Guardians until Chompy and Gormtamer Tizo appear. Defeat them for a chance at the mount."},
        {"All recorded immediate predecessors are flagged complete. Check the actual quest giver at the recorded coordinate; earlier campaign/phase requirements and current offer are not inferred.", "Visit the marked quest giver and accept the next quest if it is offered."},
        {"Exact usable quest starter is in bags. Manually inspect and accept the actual mount quest if eligible; no rare refarm.", "Use the quest-starting item in your bags and accept the quest."},
        {"Exact completed follower mission lists this mount item. Resolve it manually at your own table; success and loot must be observed, not assumed.", "Collect the completed mission's reward at your mission table."},
        {"Exact currently listed follower mission rewards this item. Inspect own followers, actual success chance, costs and start eligibility before manually starting; no spending or success inferred.", "Open your mission table. Check the followers, cost and success chance for this mount mission before starting it."},
        {"Verify actual access, spawn and loot eligibility.", "Look for the rare; if it is available, attempt it."},
        {"Mount drop chance unknown.", ""},
        {"Find the recorded mount encounter in the Adventure Guide.", "Find the mount's boss in the Adventure Guide."},
        {"Waypoint is an entrance approach.", "The map pin marks the entrance."},
        {"Reset outside; entry cap may apply.", "Reset the dungeon from outside before another run. Entry limits apply."},
        {"Other shared difficulties may lock after this attempt.", "This run may also use your other difficulty lockouts."},
        {"Search the recorded patrol; interact with the actual Frightened Kodo rather than killing it. Spawn not guaranteed.", "Find the Frightened Kodo and interact with it. Do not kill it."},
        {"Check actual rare spawn and solo loot eligibility. Separate daily opportunity per recorded NPC; no fixed respawn or drop rate.", "Find the rare and defeat it for a chance at the mount. Try once per day."},
        {"Tracking flag currently incomplete; verify actual loot entitlement.", ""},
        {"Confirm flight access in the source zone before attempting.", "You must be able to fly in this zone."},
        {"No Zenet Egg or mount item in bags. Check the recorded rare spawn and actual loot eligibility. Obtain the egg if independently eligible; do not assume a daily reset or guarantee.", "Find and defeat Zenet Avis for a chance at Zenet's Egg."},
        {"Recorded rare and incomplete tracking flag observed. Confirm current spawn and actual loot eligibility; stop farming when the egg is obtained. No guaranteed reward or inferred reset period.", "Find and defeat the named rare for a chance at a Fel-Spotted Egg. Stop once you have an egg."},
        {" independently. Ordinary mob drops are random; no daily rare flag, fixed time, auction price or exact farm pin assumed.", " for a chance at the mount."},
        {" Check actual eligible pool/loot; no assumed rate or reset.", ""},
        {"Exact usable mount item in bags. Learn manually; confirm collection.", "Use the mount item in your bags."},
        {"Exact usable mount item in bags; learn manually and confirm collection.", "Use the mount item in your bags."},
        {"Exact usable mount item held; learn manually.", "Use the mount item in your bags."},
        {"Exact usable mount item observed; learn manually.", "Use the mount item in your bags."},
        {"Exact learned recipe, output item and all fixed required materials observed in current own recipe context. Check native craft availability and manually craft one; no new gold purchase proposed, past cost unknown.", "You have the recipe and its materials. Craft the mount in your profession window."},
        {"Exact engine and chassis held. Inspect and manually combine the components; no additional purchase proposed.", "Combine the engine and chassis in your bags."},
        {"Exact source reward cache held; open manually. Random mount reward, not guaranteed.", "Open the cache in your bags for a chance at the mount."},
        {"Exact rotating salvage box and affordable current Dubloon offer observed. One random container; manually purchase one and reevaluate, no guaranteed drop.", "Buy one available salvage crate with Dubloons, then open it for a chance at a mount."},
        {"Exact eligible calling tribute held; open manually for a chance at the egg. Do not repeat until actual inventory updates.", "Open the calling tribute in your bags for a chance at the Necroray Egg."},
        {"Exact live mount offer is affordable. Buy manually; reevaluate shared balance.", "You can afford this mount. Buy it from the vendor."},
        {"Recorded costs and prerequisites satisfied. Confirm actual reward and cost before manually exchanging; no guaranteed stock or interaction.", "You have the required materials or currency. Visit the source and exchange them for the mount if it is available."},
        {"Exact current vendor offer and required currency observed. Buy manually; unlock and farm steps not inferred.", "Buy the mount from the vendor with your available currency."},
        {"Exact source merchant and affordable currently purchasable mount offer observed. Buy manually; no remote stock or future event is assumed.", "Buy the mount from the current vendor."},
        {"Exact source cache held. Open manually; random reward, one shared container.", "Open the cache in your bags for a chance at a mount."},
        {"Exact cache held. Account-first weekly mount entitlement is not established; open manually without assuming a mount chance on alternate characters.", "Open the cache. The mount chance may be limited to your first account-wide reward this week."},
        {"Exact cache observed, but mount reward is random.", "The cache can contain a mount."},
        {"Exact recorded live target observed in its source zone. Defeat only if independently feasible and loot-eligible; shared random loot pool, no guessed reset.", "Defeat the rare if you can solo it, for a chance at the mount."},
        {"Exact matching rare is currently targeted. Check solo capability and actual loot eligibility; do not infer unused loot or spawn availability from a tracking flag alone.", "Defeat the targeted rare if you can solo it, for a chance at the mount."},
        {"Exact rare is already present; verify current entitlement and do not assume the summon material alone proves access.", "The rare is present. Defeat it if you can solo it and have not already looted it."},
        {"Exact Beledar rare target observed; confirm its current void phase and solo loot eligibility.", "Defeat the rare during Beledar's void phase if you can solo it."},
        {"Reach the recorded Empowered Snail; verify actual interaction and lava survival before attempting.", "Take the Empty Magma Shell to the Empowered Snail. Make sure you can survive the lava, then interact with the snail."},
        {"Kill eligible Lavaslurpers and Basalt Shells near the recorded first waypoint until the exact shell is held; no assumed drop rate.", "Kill Lavaslurpers and Basalt Shells near the map pin until an Empty Magma Shell drops."},
        {"Exact required quantity held and item is usable. Inspect native combine description, manually combine and verify the reward.", "Use the required items in your bags to combine them."},
        {"Both exact final components held. Inspect their native use description, combine manually and verify collection.", "Combine the sleeping mammoth and emerald brooch in your bags."},
        {"Use your held Dream Catcher at the recorded location and check actual phasing, target and loot eligibility before attempting.", "Use your Dream Catcher at the marked location and defeat the rare if you can solo it."},
        {"Find and interact with five actual crystals in Azsuna. Preserve the sequence; avoid death and leaving the zone. No fabricated crystal positions, count or reset.", "Find and interact with five Ephemeral Crystals in Azsuna. Do not die or leave the zone before finishing."},
        {"First incomplete gift and sufficient items observed. Check actual spawn and interaction; deliver only requested gift.", "Find Dead Blanchy and give it today's requested gift from your bags."},
        {"Use at actual clean water; verify filled bucket appears.", "Use the empty bucket at clean water to fill it."},
        {"Find actual clean water; no exact water location or access assumed.", "Find clean water and fill the bucket."},
        {"Three unexpired stacks observed. Travel to cache immediately; verify actual access and competing player consumption.", "You have three stacks. Hurry to the Seething Cache and open it before the buff expires."},
        {"Actual spawn, availability and credit must be observed.", "Look for the remaining orbs."},
        {"Previous recorded stages complete. Inspect actual next quest offer; renown, campaign and phase eligibility not assumed.", "Visit Shalba and accept the next quest if it is offered."},
        {"Unused key stage and sufficient fragments carried. Combine manually; verify resulting key.", "Combine the fragments in your bags to make the runekey."},
        {"All five runestone flags complete. Inspect actual quest offer in storm vault.", "All five runestones are activated. Visit the vault during the storm and accept the final quest if available."},
        {"Exact incomplete criterion matched; confirm actual achievement credit, never arrival alone.", "Complete the listed achievement objective."},
        {"Exact living attackable source target observed. Defeat only if independently feasible and actually loot-eligible; do not infer summon completion, rotation, masks or reset from presence alone.", "Defeat the rare if you can solo it and have not already looted it."},
        {"Exact recorded cache in bags. Inspect native item and open manually; random loot, no extra activity or group farm recommended.", "Open the cache in your bags for a chance at the mount."},
        {"Exact recorded required quest active and ready; use the native turn-in marker before progressing.", "Turn in the completed quest at its quest marker."},
        {"Exact active quest observed; verify independent completion and actual reward.", "Follow the quest objectives."},
        {"Exact mount item, recorded price, exalted faction and affordable live offer observed. Buy manually.", "Buy the mount from the reputation vendor."},
        {"Verify the exact native flag before advancing. No future-stage or reset completion inferred.", "Complete this step before continuing."},
        {"Exact Renown 25 unlock observed. Search actual nearby Expedition Scout's Pack treasure icons; open eligible packs manually. Random mount reward, no fixed respawn, drop rate or guessed pin.", "Search for Expedition Scout's Packs and open them for a chance at the mount."},
        {"Exact captain and private-tour option observed. Inspect current islands for moose, choose the private solo option manually, and clear eligible expedition independently. No public queue or guaranteed mount; current moose pool remains conditional.", "Ask the captain for a private solo expedition. Choose an island with moose and complete it for a chance at the mount."},
        {"Exact Inert Peculiar Key and Peculiar Gem observed. Combine manually and verify key creation before progressing.", "Combine the Inert Peculiar Key and Peculiar Gem."},
        {"Exact missing native quest criterion is ready. Use the current quest marker and confirm achievement credit.", "Turn in the completed quest at its quest marker."},
        {"Exact current native pending chest reward identifies this mount. Claim manually at the Collector's Cache; no Tender or cash purchase.", "Claim your earned mount from the Collector's Cache."},
        {"Exact uncollected reward is available on a turn-in-ready quest. Choose this one manually; the alternative colors are not additional free claims.", "Turn in the quest and choose this mount as your reward. You can choose only one color."},
        {"Exact source container is in your bags. Open it manually; mount reward is random, and this is one shared cache opportunity.", "Open the reputation cache in your bags for a chance at the mount."},
        {"Exact faction reward quest and pending cache are confirmed. Follow the quest marker; one random cache, not one per mount.", "Turn in the reputation reward quest and open the cache for a chance at a mount."},
        {"This is a source-specific progression step, not proof of mount entitlement.", "Complete this quest to progress toward the mount."},
        {"Verify actual offer and cost before buying.", "Check the vendor's price before buying."},
        {"Exact active Kosumoth quest and mount item reward observed. Complete the encounter independently if solo-eligible before rotation ends; do not repeat for the pet reward.", "Complete Kosumoth's active mount-reward world quest before it ends. Do not repeat it for the pet reward."},
        {"Exact missing quest criterion is active and ready for turn-in. Use the native quest marker; this progresses the achievement, not a guaranteed mount.", "Turn in the completed quest to advance the mount achievement."},
        {"Exact final source quest observed; use its native quest objective marker.", "Follow the quest marker."},
        {"Exact immediate predecessor of the mount quest; follow its native quest marker.", "Complete this prerequisite quest."},
        {"Recorded immediate solo prerequisite; use native quest marker.", "Complete this prerequisite quest."},
        {"Exact source quest and reward where item-defined; follow native quest marker. Earlier unlocks and combat feasibility are not inferred.", "Follow the quest marker and complete the objectives."},
        {"Exact active solo-sized quest; follow native objective markers.", "Follow the quest objectives."},
        {"This is prerequisite progression only; verify the next source step afterward.", "Complete this prerequisite first."},
        {"Exact observed current ", "Current "},
        {"Exact current ", "Current "},
        {"Exact live ", "Current "},
        {"Exact recorded ", "Known "},
        {"Exact matching ", "Matching "},
        {"Exact incomplete ", "Unfinished "},
        {"Exact missing ", "Missing "},
        {"native quest", "quest"},
        {"native objective", "quest objective"},
        {"recorded waypoint", "map pin"},
        {"recorded location", "marked location"},
        {"recorded source zone", "source zone"},
        {"recorded patrol", "patrol"},
        {"recorded farming area", "farming area"},
        {"recorded source", "source"},
        {"actual loot eligibility", "whether you can loot the rare"},
        {"actual loot entitlement", "whether you can loot the rare"},
        {"actual reward entitlement", "whether the reward is available"},
        {"independently feasible", "possible to solo"},
        {"independently eligible", "eligible"},
        {"solo-eligible", "able to solo it"},
        {"solo capability", "ability to solo it"},
        {"actual spawn", "whether it is up"},
        {"actual current ", "current "},
        {"actual phase", "correct version of the zone"},
        {"manually", ""},
        {"no guaranteed drop", "the mount is not guaranteed"},
    }
    for _,pair in ipairs(replacements) do
        local pattern=pair[1]:gsub("([^%w])","%%%1")
        info=info:gsub(pattern,function() return pair[2] end)
    end
    if target.instance and target.mode then
        local difficulty=target.title:match(" · (.+)$")
        if difficulty and difficulty~="" then info="Set difficulty to "..difficulty..". "..info end
    end
    info=info:gsub("[ \t]+"," "):gsub(" +([.,;])","%1"):gsub("^%s+",""):gsub("%s+$","")
    return info
end
function Planner:NotifyChanged()
    if not Safe() or not frame or not frame:IsShown() then return end
    if Auto and Auto:IsEnabled() then
        if collapsed then return end
        local view=Auto:GetView()
        if not view then return end
        routeProgress:SetText(string.format("%d of %d",view.index,view.count))
        RefreshOverview()
        local target=view.target
        currentRewards=target and target.rewards or {}
        if not target then
            spawnView=nil
            self:SyncSpawnMarkers()
            currentAction:SetText(view.waitingSelection and "Checking current destination" or "No ready route action")
            currentInfo:SetText("")
            Auto:Navigate()
            statusText:SetText(view.waitingSelection and "Waiting for fresh lockout information." or "")
            if mountLink then mountLink:Hide() end
            if waypointButton then waypointButton:Hide() end
            if detailHover then detailHover.fullText="" end
            UpdateTeleport(nil);Reflow();return
        end
        local name=target.displayName or target.title
        currentAction:SetText((target.sourceURL and ("|cff83d7ff"..name.."|r") or name).."  —  "..(view.zone or "Location unverified"))
        -- Display useful source instructions below the separate reward links;
        -- omit catalog counters, generic readiness boilerplate and waypoint success chatter.
        local info=self:FormatAutomaticInstructions(target,view.zone)
        currentInfo:SetText(info)
        if mountLink then
            mountLink.sourceName=name;mountLink.sourceURL=target.sourceURL;mountLink.mountName=nil
            mountLink:SetShown(target.sourceURL~=nil)
        end
        if detailHover then detailHover.fullText=info end
        local _,pinNote=Auto:Navigate()
        spawnView=Auto:GetSpawnLocations()
        self:SyncSpawnMarkers()
        local notices={}
        if view.travelText then notices[#notices+1]=view.travelText:gsub("; actual travel time unmeasured","") end
        if target.point and pinNote and pinNote~="Waypoint active" then notices[#notices+1]=pinNote end
        statusText:SetText(table.concat(notices,"   |   "))
        if waypointButton then waypointButton:Hide() end
        UpdateTeleport(view.teleport)
        Reflow();return
    end
    local done, skipped, count = self:GetProgress()
    routeProgress:SetText(string.format("%d/%d done · %d skipped", done, count, skipped))
    local target = self:GetTargetOverview()
    if not target then
        currentTitle:SetText("Route complete")
        currentAction:SetText("No remaining farming destinations in the imported route.")
        currentInfo:SetText("")
        statusText:SetText("")
        if waypointButton then waypointButton:Hide() end
        if mountLink then mountLink:Hide() end
        UpdateTeleport(nil)
        Reflow()
        return
    end

    currentTitle:SetText(string.format("Target at route step %d of %d", target.index, count))
    local where = {
        "Expansion: " .. (target.expansion or "Not specified"),
        "Zone: " .. (target.destination and target.destination.zone or "Not verified"),
        target.kind .. ": " .. (target.name or "Unknown"),
    }
    if target.bosses and #target.bosses > 0 then
        where[#where + 1] = "Boss: " .. table.concat(target.bosses, ", ")
    end
    currentAction:SetText(table.concat(where, "   |   "))
    currentInfo:SetText(RewardSummary(target.step))

    if mountLink then
        local reward = target.step and target.step.rewards and target.step.rewards[1]
        mountLink.mountName = reward and reward.mount or nil
        mountLink:SetShown(reward ~= nil)
    end
    if detailHover then detailHover.fullText = currentInfo:GetText() end

    local destination = target.destination
    local knownWaypoint = destination and type(destination.x) == "number"
        and type(destination.y) == "number"
        and type(destination.waypointMapID or destination.mapID) == "number"
    if waypointButton then
        waypointButton:SetShown(knownWaypoint and true or false)
    end

    local travel = target.arrived and "Already at destination"
        or target.teleport and ("Teleport: " .. (target.teleportLabel or target.teleport.text or "Known teleport"))
        or "Teleport: no verified shortcut; use normal travel"
    local waypointText = target.arrived and "Destination reached"
        or knownWaypoint and string.format("Waypoint: %s %.1f, %.1f (Pin to replace)",
            destination.zone or "Entrance", destination.x, destination.y)
        or "Waypoint: no verified coordinates"
    local lockoutText = target.lockout and ("Lockout: " .. target.lockout .. "   |   ") or ""
    statusText:SetText(lockoutText .. travel .. "   |   " .. waypointText)
    UpdateTeleport(target.arrived and nil or target.teleport)
    self:SyncTargetWaypoint(target)
    Reflow()
end

local function Build()
    if frame or not Safe() then return end
    if type(RegisterStateDriver) ~= "function" then return end
    -- Owned secure handler controls combat hide without an insecure call.
    frame = CreateFrame("Frame", "BearMinimumSimpleArmoryMountPlanner", UIParent, "BackdropTemplate,SecureHandlerStateTemplate")
    frame:SetSize(UI_WIDTH, 118)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(110)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 11,
        insets = {left = 3, right = 3, top = 3, bottom = 3},
    })
    frame:SetBackdropColor(0.025, 0.02, 0.015, 0.50)
    frame:SetBackdropBorderColor(0.72, 0.55, 0.28, 1)

    local header = Label(frame, "GameFontNormal", 112)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", PANEL_MARGIN, -7)
    header:SetText(Auto and Auto:IsEnabled() and "" or "Mount Route")
    routeProgress = Label(frame, "GameFontNormalSmall", 230)
    if Auto and Auto:IsEnabled() then
        routeProgress:SetPoint("TOPLEFT",frame,"TOPLEFT",PANEL_MARGIN,-7)
    else
        routeProgress:SetPoint("LEFT", header, "RIGHT", 3, 0)
    end
    routeProgress:SetJustifyH("LEFT")
    collapseButton = Button(frame, "-", 23, function()
        SetCollapsed(not collapsed)
    end)
    collapseButton:SetHeight(20)
    collapseButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -4)
    collapseButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(collapsed and "Expand Mount Route" or "Minimize Mount Route")
        GameTooltip:Show()
    end)
    collapseButton:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    panelBody = CreateFrame("Frame", nil, frame)
    panelBody:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -HEADER_HEIGHT)
    panelBody:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    panelBody:SetFrameLevel(frame:GetFrameLevel() + 1)

    currentTitle = Label(panelBody, "GameFontNormalSmall", UI_WIDTH - 2 * PANEL_MARGIN)
    currentAction = Label(panelBody, "GameFontHighlight", UI_WIDTH - 2 * PANEL_MARGIN)
    currentInfo = Label(panelBody, "GameFontNormal", UI_WIDTH - 2 * PANEL_MARGIN)
    statusText = Label(panelBody, "GameFontHighlightSmall", UI_WIDTH - 2 * PANEL_MARGIN)

    detailHover = CreateFrame("Frame", nil, panelBody)
    detailHover:EnableMouse(true)
    detailHover:SetScript("OnEnter", function(self)
        if not self.fullText or self.fullText == "" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Mount Route Details")
        GameTooltip:AddLine(self.fullText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    detailHover:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    mountLink = CreateFrame("Button", nil, panelBody)
    mountLink:SetSize(UI_WIDTH - 2 * PANEL_MARGIN, 19)
    mountLink:SetFrameLevel(detailHover:GetFrameLevel() + 2)
    mountLink:SetPoint("TOPLEFT", currentInfo, "TOPLEFT", 0, 0)
    mountLink:SetScript("OnClick", function(self)
        if self.sourceURL then OpenSourceLink(self.sourceName,self.sourceURL)
        elseif self.mountName then OpenMountInJournal(self.mountName) end
    end)
    mountLink:SetScript("OnEnter", function(self)
        if not GameTooltip or not (self.sourceURL or self.mountName) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.sourceURL and self.sourceName or self.mountName)
        GameTooltip:AddLine(self.sourceURL and "Click to copy the source link" or "Click to find this mount in Collections", 0.7, 0.9, 1)
        GameTooltip:Show()
    end)
    mountLink:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    mountLink:Hide()

    local automatic=Auto and Auto:IsEnabled()
    local buttons
    if automatic then
        buttons={
            {"Previous", function() if Safe() then Auto:Move(-1) end end},
            {"Next", function() if Safe() then Auto:Move(1) end end},
        }
    else
        buttons = {
        {"Prev", function() if Safe() then Planner:MoveTarget(-1) end end},
        {"Next", function() if Safe() then Planner:MoveTarget(1) end end},
        {"Done", function() if Safe() then Planner:MarkTarget("done") end end},
        {"Skip", function() if Safe() then Planner:MarkTarget("skip") end end},
        {"Import", OpenImport},
        {"Reset", function()
            local route = Planner:GetRoute()
            if not route or #route.steps == 0 then return end
            Confirm("Reset Progress", "Start the route over without changing the import?",
                function() Planner:ResetProgress() end)
        end},
    }
    end
    for index,item in ipairs(buttons) do
        local b=Button(panelBody,item[1],60,item[2])
        footerButtons[index]=b
        b:SetHeight(22)
    end
    if not automatic then
    waypointButton = Button(panelBody, "Pin", 63, function()
        if not Safe() then Inform("Set a waypoint outside combat.") return end
        local target = Planner:GetTargetOverview()
        if not target then return end
        local ok, note = Planner:Navigate(target.index)
        if not ok then Inform(note) end
    end)
    footerButtons[#footerButtons+1]=waypointButton
    waypointButton:SetHeight(22)
    waypointButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PANEL_MARGIN + 4 * 78, 8)
    waypointButton:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Set destination waypoint")
        GameTooltip:AddLine("Places Blizzard's single map waypoint at the verified entrance. Replaces a personal waypoint only when you click.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    waypointButton:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    waypointButton:Hide()

    end

    SetupTeleport()
    local db = type(BM_DB) == "function" and BM_DB()
    collapsed = type(db) == "table" and db.simpleArmoryMapPanelCollapsed == true
    panelBody:SetShown(not collapsed)
    routeProgress:SetShown(not collapsed or automatic)
    collapseButton:SetText(collapsed and "+" or "-")
    if collapsed then frame:SetHeight(HEADER_HEIGHT) end
    frame:Hide()
    -- The secure state handler may hide its own protected hierarchy in
    -- combat. It never shows the panel: only the out-of-combat map sync can
    -- restore it, and only while the map is actually open.
    frame:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:Hide() end
    ]])
    RegisterStateDriver(frame, "combat", "[combat] combat; nocombat")
end

function Planner:SyncWorldMapPanel()
    -- The World Map may be opened or closed during an encounter. Combat
    -- visibility belongs to the secure state driver. Insecure show/hide and
    -- layout are reconciled only after combat against actual map visibility.
    if not Safe() then return end
    if not WorldMapFrame or not WorldMapFrame:IsShown()
        or (BM_IsEnabled and not BM_IsEnabled()) then
        HidePanelOutOfCombat()
        return
    end
    Build()
    if not frame or not PositionPanel() then
        HidePanelOutOfCombat()
        return
    end
    if not frame:IsShown() then frame:Show() end
    if Auto and Auto:IsEnabled() then
        Auto:SetVisible(not collapsed)
        self:NotifyChanged()
        return
    end
    if Auto then Auto:SetVisible(false) end
    -- Refresh the Blizzard saved-lockout evidence whenever the route opens.
    -- A missed BOSS_KILL/ENCOUNTER_END can be recovered once the server
    -- responds via UPDATE_INSTANCE_INFO; never infer a kill from map location.
    if type(RequestRaidInfo)=="function" then pcall(RequestRaidInfo) end
    self:ReconcileCurrentFarmLockout()
    self:OnZoneArrival()
    self:ApplyRequiredDifficulty()
    self:NotifyChanged()
end

local syncQueued = false
local function SchedulePanelSync()
    if syncQueued then return end
    syncQueued = true
    local function finish()
        syncQueued = false
        Planner:SyncWorldMapPanel()
    end
    -- Complete Blizzard's native map opening before showing our independent
    -- overlay or configuring its secure teleport button.
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, finish)
    else
        finish()
    end
end

local function ObserveWorldMap()
    if mapObserved or not WorldMapFrame then return end
    mapObserved = true
    -- Observe visibility and sizing only. Never reparent, set display mode,
    -- replace scripts, or modify Blizzard's World Map or side panel.
    WorldMapFrame:HookScript("OnShow", SchedulePanelSync)
    WorldMapFrame:HookScript("OnHide", function()
        HidePanelOutOfCombat()
        if Auto then Auto:SetVisible(false) end
    end)
    WorldMapFrame:HookScript("OnSizeChanged", function()
        if Safe() and frame and frame:IsShown() then
            PositionPanel()
            Planner:NotifyChanged()
        end
    end)
    SchedulePanelSync()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, addon)
    if event == "ADDON_LOADED" and addon ~= "Blizzard_WorldMap" then return end
    if event == "PLAYER_REGEN_DISABLED" then
        -- The secure state driver hides the panel; do not call protected
        -- visibility or layout methods from this insecure event.
        if Auto then Auto:SetVisible(false) end
        if overviewFrame and overviewFrame:IsShown() then overviewFrame:Hide() end
        return
    end
    ObserveWorldMap()
    if event == "PLAYER_REGEN_ENABLED" then Planner:SyncWorldMapPanel() end
end)

-- Retain a source-compatible programmatic entrypoint, without a minimap click.
function Planner:Toggle()
    self:SyncWorldMapPanel()
end
function BearMinimum_OpenSimpleArmoryMountPlanner()
    Planner:SyncWorldMapPanel()
end
