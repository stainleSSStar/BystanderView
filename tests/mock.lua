-- Atrapa klienta 3.3.5a. Nieznana metoda, nieznana funkcja albo ruszenie chronionej ramki w walce to blad.
NOW=1000; CHAT={}; FRAMES={}; LOCK=false; TRUSTED=0; UNITS={}; AURAS={}; CASTS={}; CHANNELS={}; PAGE=1; BONUS=0; ACTIONS={}; RANGE={}
BINDS={}; OVERRIDE={}; HOVER={}; CLASS="WARRIOR"; COMBO=0; RUNEUSED={}; TOTEMS={}; VEHICLE=false; CANEXIT=false; AIM=false; FORMS=0
RELOADS=0; LEVEL=80; WATCHED=false; XP={0,1000}; REST=false; HAPPYNESS=3; NAMES={}; PLAYERS={}; POPUPS={}; MARK=false; TIPOWNER=false; TIP={}; ROLLS={}; RANKS=false; OWNICON=false
bit={band=function(a,b) local r,p=0,1 while a>0 and b>0 do if a%2==1 and b%2==1 then r=r+p end a=math.floor(a/2) b=math.floor(b/2) p=p*2 end return r end}
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function geterrorhandler() return function(e) error(e, 0) end end
FOREIGN_SERVER_LABEL = " (*)"
function GetTime() return NOW end
function InCombatLockdown() return LOCK end
SHIFT=false function IsShiftKeyDown() return SHIFT end
function trusted(f,...) TRUSTED=TRUSTED+1 local r={pcall(f,...)} TRUSTED=TRUSTED-1 if not r[1] then error(r[2],0) end return unpack(r,2,20) end

local M={}
local function def(names) for n in names:gmatch("%S+") do M[n]=function() end end end
def[[SetToplevel SetTextInsets ClearFocus RegisterForClicks RegisterForDrag SetClampedToScreen StartMoving StopMovingOrSizing SetShadowColor SetShadowOffset SetHighlightTexture SetCooldown]]
function M:SetDesaturated(v) assert(self.kind=="Texture") self.grey=v return 1 end
-- chroniona jest ramka bezpieczna, jej przodkowie i wszystko, do czego jest zaczepiona
local function prot(f,seen)
 if f.secure then return true end
 seen=seen or {} if seen[f] then return false end seen[f]=true
 for _,k in ipairs(f.kids) do if k.kids and prot(k,seen) then return true end end
 for k in pairs(f.anchored) do if k.kids and prot(k,seen) then return true end end
 return false
end
PROTECTED=prot
local function guard(f,what) if LOCK and TRUSTED==0 and f.kids and prot(f) then error("AKCJA ZABLOKOWANA W WALCE: "..what.." "..tostring(f.name),3) end end
local function new(kind,parent,layer,name)
 local o=setmetatable({kind=kind,parent=parent,layer=layer,name=name,pts={},scripts={},shown=true,ev={},kids={},anchored={},attr={},w=0,h=0,alpha=1,enabled=true,level=parent and (parent.level or 0)+1 or 0,strata=parent and parent.strata or "MEDIUM"},{__index=M})
 if parent then table.insert(parent.kids,o) end return o end
function CreateFrame(k,name,parent,template)
 assert(({Frame=1,Button=1,CheckButton=1,StatusBar=1,Cooldown=1,ScrollFrame=1,EditBox=1})[k] or template=="Blizzard",k)
 assert(template==nil or template=="SecureHandlerStateTemplate" or template=="SecureUnitButtonTemplate" or template=="BlizzardSecure" or template=="Blizzard" or template=="ContainerFrameItemButtonTemplate",template)
 local f=new(k,parent,nil,name) FRAMES[#FRAMES+1]=f if name then _G[name]=f end
 if template=="ContainerFrameItemButtonTemplate" then itemButton(f) elseif template and template~="Blizzard" then f.secure=true end
 if template=="SecureHandlerStateTemplate" then f.refs={} f.SetFrameRef=function(s,l,r) assert(r.kids) guard(s,"SetFrameRef") s.refs[l]=r end end
 return f end
function M:CreateTexture(n,l) local t=new("Texture",self,l,n) if n then _G[n]=t end return t end
function M:CreateFontString(n,l) local t=new("FontString",self,l,n) if n then _G[n]=t end return t end
function M:GetObjectType() return self.kind end
function M:GetName() return self.name end
function M:GetParent() return self.parent end
local function pick(f,region) local t={} for _,k in ipairs(f.kids) do if (k.kind=="Texture" or k.kind=="FontString")==region then t[#t+1]=k end end return t end
function M:GetRegions() return unpack(pick(self,true)) end
function M:GetChildren() return unpack(pick(self,false)) end
function M:GetNumChildren() return #pick(self,false) end
function M:SetParent(p) guard(self,"SetParent")
 for i,k in ipairs(self.parent.kids) do if k==self then table.remove(self.parent.kids,i) break end end self.parent=p table.insert(p.kids,self) end
function M:UnregisterEvent(e) self.ev[e]=nil end
function M:SetScript(n,f) assert(f==nil or type(f)=="function") self.scripts[n]=f end
function M:HookScript(n,f) local o=self.scripts[n] self.scripts[n]=o and function(...) o(...) f(...) end or f end
function M:RegisterEvent(e) assert(type(e)=="string") self.ev[e]=true end
function vis(f) while f do if not f.shown then return false end f=f.parent end return true end
local function shown(f,on)
 if f.shown==on then return end local was=vis(f) f.shown=on local now=vis(f) if was~=now and f.scripts[now and "OnShow" or "OnHide"] then f.scripts[now and "OnShow" or "OnHide"](f) end end
function M:Show() guard(self,"Show") shown(self,true) end
function M:Hide() guard(self,"Hide") shown(self,false) end
function M:IsShown() return self.shown end
function M:SetPoint(p,a,b,c,d) guard(self,"SetPoint") assert(({TOP=1,BOTTOM=1,LEFT=1,RIGHT=1,CENTER=1,TOPLEFT=1,TOPRIGHT=1,BOTTOMLEFT=1,BOTTOMRIGHT=1})[p],p)
 local rel,rp,x,y=self.parent,p,0,0
 if type(a)=="number" then x,y=a,b elseif a~=nil then rel=a if type(b)=="string" then rp,x,y=b,c or 0,d or 0 else x,y=b or 0,c or 0 end end
 assert(type(rel)=="table" and rel~=self and type(x)=="number" and type(y)=="number" and x==x and y==y)
 if self.kids and rel.anchored then rel.anchored[self]=true end
 for i,q in ipairs(self.pts) do if q[1]==p then table.remove(self.pts,i) break end end
 table.insert(self.pts,{p,rel,rp,x,y}) end
function M:SetAllPoints(r) r=r or self.parent self.pts={{"TOPLEFT",r,"TOPLEFT",0,0},{"BOTTOMRIGHT",r,"BOTTOMRIGHT",0,0}} end
function M:ClearAllPoints() guard(self,"ClearAllPoints") for _,q in ipairs(self.pts) do if q[2].anchored then q[2].anchored[self]=nil end end self.pts={} end
function M:SetWidth(v) guard(self,"SetWidth") assert(type(v)=="number" and v==v) self.w=v end
function M:SetHeight(v) guard(self,"SetHeight") assert(type(v)=="number" and v==v) self.h=v end
function M:SetScale(s) guard(self,"SetScale") assert(s>0) self.scale=s end
function M:SetFrameLevel(l) assert(l>=0) self.level=l end
function M:SetFrameStrata(s) assert(({BACKGROUND=1,LOW=1,MEDIUM=1,HIGH=1,DIALOG=1,FULLSCREEN=1,FULLSCREEN_DIALOG=1})[s],s) guard(self,"SetFrameStrata") self.strata=s end
function M:SetAlpha(a) assert(a>=0 and a<=1.0001,a) self.alpha=a end
function M:GetAlpha() return self.alpha end
function M:EnableMouse(v) guard(self,"EnableMouse") self.mouse=v end
function M:EnableMouseWheel(v) self.wheel=v end
function M:SetMovable(v) guard(self,"SetMovable") self.movable=v end
function M:SetUserPlaced(v) assert(self.movable) self.placed=v end
function M:IsUserPlaced() return self.placed end
function M:SetResizable(v) self.resizable=v end function M:SetMinResize(w,h) assert(w and h) end function M:SetMaxResize(w,h) assert(w and h) end
function M:SetClampRectInsets(...) assert(select("#",...)==4) self.insets={...} end
-- okno wiadomosci, pole tekstowe i przewijanie
function M:SetFading(v) assert(type(v)=="boolean") self.fading=v end function M:SetTimeVisible(v) assert(type(v)=="number") self.visible=v end
function M:ScrollUp() self.at=(self.at or 0)+1 end function M:ScrollDown() self.at=math.max(0,(self.at or 0)-1) end function M:PageUp() self.at=(self.at or 0)+10 end
function M:PageDown() self.at=math.max(0,(self.at or 0)-10) end function M:ScrollToTop() self.at=99 end function M:ScrollToBottom() self.at=0 end function M:AtBottom() return (self.at or 0)==0 end
-- historia wpisow prowadzona przez gre; altArrows: strzalki dzialaja tylko z Altem
function M:SetAltArrowKeyMode(v) assert(self.kind=="EditBox") self.altArrows=v and true or false end
function M:AddHistoryLine(t) assert(self.kind=="EditBox") self.lines=self.lines or {} table.insert(self.lines,t) if #self.lines>32 then table.remove(self.lines,1) end self.at=nil end
function ARROW(e,key,alt) if e.altArrows and not alt or not e.lines then return end e.at=math.max(1,math.min(#e.lines,(e.at or #e.lines+1)+(key=="UP" and -1 or 1))) e:SetText(e.lines[e.at]) end
function M:SetMultiLine(v) assert(self.kind=="EditBox") end function M:SetAutoFocus(v) assert(self.kind=="EditBox") end function M:SetFocus() assert(self.kind=="EditBox") FOCUS=self end function M:HighlightText() assert(self.kind=="EditBox") self.lit=true end
function M:SetScrollChild(c) assert(self.kind=="ScrollFrame" and c.parent==self) self.child=c end function M:SetVerticalScroll(v) assert(v>=0) self.v=v end function M:GetVerticalScroll() return self.v or 0 end function M:GetVerticalScrollRange() return 120 end
function M:GetID() return self.id or 0 end function M:GetFontString() return self.fs end
function M:GetFont() return self.face,self.font,self.outline end
FOCUS=false
function M:GetFrameLevel() return self.level end
function M:GetEffectiveScale() return 1 end function M:IsVisible() return vis(self) and 1 or nil end
-- polozenie na ekranie (poczatek w lewym dolnym rogu)
function RECT(o)
 if o==UIParent or o==WorldFrame then return 0,0,1365,768 end
 local s=1 do local f=o while f do s=s*(f.scale or 1) f=f.parent end end
 local w,h=o.w*s,o.h*s if o.kind=="FontString" and o.w==0 then w=o:GetStringWidth()*s end if o.kind=="FontString" and o.h==0 then h=(o.font or 12)*s end
 local X,Y={},{}
 for _,p in ipairs(o.pts) do local l,b,r,t=RECT(p[2])
  local ax=p[3]:find("LEFT") and l or p[3]:find("RIGHT") and r or (l+r)/2 local ay=p[3]:find("TOP") and t or p[3]:find("BOTTOM") and b or (t+b)/2
  X[p[1]:find("LEFT") and "l" or p[1]:find("RIGHT") and "r" or "c"]=ax+p[4]*s Y[p[1]:find("TOP") and "t" or p[1]:find("BOTTOM") and "b" or "c"]=ay+p[5]*s end
 local l,r if X.l and X.r then l,r=X.l,X.r elseif X.l then l,r=X.l,X.l+w elseif X.r then l,r=X.r-w,X.r else l=(X.c or 0)-w/2 r=l+w end
 local b,t if Y.b and Y.t then b,t=Y.b,Y.t elseif Y.b then b,t=Y.b,Y.b+h elseif Y.t then b,t=Y.t-h,Y.t else b=(Y.c or 0)-h/2 t=b+h end
 return l,b,r,t end
local function size(f) if f.w==0 and #f.pts>1 then local l,b,r,t=RECT(f) return r-l,t-b end return f.w,f.h end
function M:GetWidth() return (size(self)) end
function M:GetHeight() return (select(2,size(self))) end
function M:GetLeft() return (RECT(self)) end
function M:GetRight() return (select(3,RECT(self))) end
function M:SetDrawLayer(l) assert(({BACKGROUND=1,BORDER=1,ARTWORK=1,OVERLAY=1})[l]) self.layer=l end
function M:SetID(i) self.id=i end
function M:GetNormalTexture() return self.normal end
function M:GetBottom() return (select(2,RECT(self))) end
function M:GetCenter() local l,b,r,t=RECT(self) return (l+r)/2,(b+t)/2 end
function M:SetBackdrop(b) self.bd=b end
function M:SetBackdropColor(...) self.bdc={...} end
function M:SetBackdropBorderColor(...) assert(select("#",...)>=3) self.bdb={...} end
function M:SetTexture(a,b,c,d) if type(a)=="string" and a:find("BRAK") then return end if type(a)=="number" then self.rgba={a,b,c,d or 1} self.tex=nil else self.tex=a self.rgba=nil end end
function M:GetTexture() return self.tex end
function M:SetBlendMode(m) assert(self.kind=="Texture" and (m=="ADD" or m=="BLEND")) self.blend=m end
function M:SetTexCoord(...) assert(select("#",...)==4) self.tc={...} end
function M:GetTexCoord() if self.tc then local l,r,t,b=unpack(self.tc) return l,t,l,b,r,t,r,b end end
function M:SetVertexColor(r,g,b,a) assert(type(b)=="number") self.vc={r,g,b,a or 1} self.grad=nil end
function M:GetVertexColor() return unpack(self.vc or {1,1,1,1}) end
function M:SetGradientAlpha(o,...) assert(o=="VERTICAL" or o=="HORIZONTAL") assert(select("#",...)==8) for i=1,8 do assert(type((select(i,...)))=="number") end self.grad={o,...} end
function M:SetFont(f,s,o) assert((self.kind=="FontString" or self.kind=="EditBox" or self.kind=="ScrollingMessageFrame") and type(s)=="number") assert(({["Fonts\\ARIALN.TTF"]=1,["Fonts\\FRIZQT__.TTF"]=1,["Fonts\\MORPHEUS.TTF"]=1,["Fonts\\SKURRI.TTF"]=1})[f],f) self.font=s self.face=f self.outline=o end
function M:SetText(t) assert((self.kind=="FontString" or self.kind=="EditBox") and self.font,"brak czcionki") self.text=t and tostring(t) end
function M:GetText() return self.text end
function M:SetTextColor(r,g,b) assert(type(b)=="number") self.tcol={r,g,b} end
function M:SetJustifyH(j) self.j=j end
function M:GetStringWidth() local s=(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") return #s*(self.font or 12)*0.45 end
function M:GetStatusBarColor() return unpack(self.sbc) end
function M:GetMinMaxValues() return 0,self.top end
function M:GetValue() return self.val end
-- atrybuty i bezpieczne fragmenty kodu
local function handle(f) return setmetatable({},{__index=function(_,k) assert(({SetAttribute=1,GetFrameRef=1})[k],k) return function(_,a,b)
 if k=="SetAttribute" then assert(not a:match("^_")) f:SetAttribute(a,b) else return handle(assert(f.refs[a],a)) end end end}) end
function M:SetAttribute(n,v) guard(self,"SetAttribute "..n) self.attr[n]=v
 local s=n:match("^state%-(.+)") local body=s and self.attr["_onstate-"..s]
 if body then assert(loadstring("local self,stateid,newstate,tonumber=... "..body))(handle(self),s,v,tonumber) end
 if self.scripts.OnAttributeChanged then self.scripts.OnAttributeChanged(self,n,v) end end
function M:GetAttribute(n) return self.attr[n] end
DRIVERS={}
function SecureCmdOptionParse(v)
 for part in v:gmatch("[^;]+") do local cond,val=part:match("^%s*%[(.-)%]%s*(.-)%s*$") if not cond then return (part:match("^%s*(.-)%s*$")) end
  local ok=true for c in cond:gmatch("[^,]+") do local k,a=c:match("^(%a+):?(%d*)$")
   if k=="combat" then ok=ok and COMBAT() elseif k=="pet" then ok=ok and UNITS.pet elseif k=="bar" then ok=ok and PAGE==tonumber(a) elseif k=="bonusbar" then ok=ok and BONUS==tonumber(a) else error("nieznany warunek "..c) end end
  if ok then return val end end end
function COMBAT() return UNITS.player and UNITS.player.combat end
local function drive(f,state,v) local new=SecureCmdOptionParse(v)
 if state=="visibility" then if new=="show" then f:Show() else f:Hide() end elseif f.attr["state-"..state]~=new then f:SetAttribute("state-"..state,new) end end
function RegisterStateDriver(f,s,v) if LOCK and TRUSTED==0 then error("RegisterStateDriver w walce",2) end DRIVERS[f]=DRIVERS[f] or {} DRIVERS[f][s]=v drive(f,s,v) end
function UnregisterStateDriver(f,s) if LOCK and TRUSTED==0 then error("UnregisterStateDriver w walce",2) end if DRIVERS[f] then DRIVERS[f][s]=nil end end
WATCH={}
function RegisterUnitWatch(f) assert(not LOCK) assert(f.secure) WATCH[f]=true if UnitExists(f.attr.unit) then f:Show() else f:Hide() end end
function UnregisterUnitWatch(f) assert(not LOCK) WATCH[f]=nil end
function ClearOverrideBindings(f) assert(not LOCK) wipe(OVERRIDE) end
function SetOverrideBindingClick(f,p,key,btn) assert(not LOCK and _G[btn]) OVERRIDE[key]=btn fire("UPDATE_BINDINGS") end
function GetBindingKey(a) return unpack(BINDS[a] or {}) end
function hooksecurefunc(n,f) local o=_G[n] assert(o,n) rawset(_G,n,function(...) local r={o(...)} f(...) return unpack(r) end) end

function fire(e,...) for i=1,#FRAMES do local f=FRAMES[i] if f.ev[e] then f.scripts.OnEvent(f,e,...) end end end
function step(t) for _=1,math.floor(t/0.05+0.5) do NOW=NOW+0.05
 trusted(function() for f,d in pairs(DRIVERS) do for s,v in pairs(d) do drive(f,s,v) end end for f in pairs(WATCH) do if UnitExists(f.attr.unit) then f:Show() else f:Hide() end end end)
 for i=1,#FRAMES do local f=FRAMES[i] if f.scripts.OnUpdate and vis(f) then f.scripts.OnUpdate(f,0.05) end end end end
function click(b,btn) assert(vis(b),"niewidoczny przycisk") assert(b.enabled) b.scripts.OnClick(b,btn or "LeftButton") end
function combat(on) if on then fire("PLAYER_REGEN_DISABLED") end UNITS.player.combat=on LOCK=on if not on then fire("PLAYER_REGEN_ENABLED") end end

UIParent=CreateFrame("Frame","UIParent") UIParent.w=1365 UIParent.h=768
WorldFrame=CreateFrame("Frame","WorldFrame") WorldFrame.w=1365 WorldFrame.h=768 WorldFrame.strata="BACKGROUND"
Minimap=CreateFrame("Frame","Minimap",UIParent) Minimap.w=140 Minimap.h=140 Minimap:SetPoint("TOPRIGHT",-20,-20)
TIPFRAME=false TIPHOOK={} TIPLINK=false TIPSET=false
GameTooltip=setmetatable({},{__index=function(_,k) assert(({SetOwner=1,Show=1,Hide=1,SetText=1,AddLine=1,SetUnitAura=1,SetUnit=1,SetLootRollItem=1,SetLootItem=1,SetHyperlink=1,SetInventoryItem=1,SetGuildBankItem=1,SetBagItem=1,AddDoubleLine=1,IsOwned=1,GetItem=1,HookScript=1,GetAnchorType=1})[k],k) return function(_,a,b) if k=="SetOwner" then TIPFRAME=a elseif k=="Hide" then TIPFRAME=false elseif k=="IsOwned" then return TIPFRAME==a elseif k=="HookScript" then TIPHOOK[a]=b elseif k=="GetItem" then return "x",TIPLINK elseif k=="AddDoubleLine" then TIP[#TIP+1]=a..": "..b elseif k=="SetInventoryItem" or k=="SetGuildBankItem" or k=="SetBagItem" or k=="SetHyperlink" then TIPSET=k..":"..tostring(a)..":"..tostring(b) end if k=="SetText" then assert(a) TIPOWNER=a TIP={} elseif k=="AddLine" then assert(a) TIP[#TIP+1]=a elseif k=="SetLootRollItem" then assert(ROLLS[a],"nie ma juz losowania") end end end})
function GameTooltip_SetDefaultAnchor() end
COMPARED=false for i=1,3 do local t=CreateFrame("Frame","ShoppingTooltip"..i,UIParent) t:Hide() end
function GameTooltip_ShowCompareItem(t,shift) assert(t==GameTooltip and shift==1 and TIPFRAME) COMPARED=true ShoppingTooltip1:Show() end
SlashCmdList={} UISpecialFrames={} StaticPopupDialogs={} YES="Tak" NO="Nie"
function StaticPopup_Show(n,a) if StaticPopupDialogs[n].text:find("%%s") then assert(a) end assert(StaticPopupDialogs[n]) POPUPS[#POPUPS+1]=n end
function ReloadUI() RELOADS=RELOADS+1 end
CURSOR=5 function GetCursorPosition() return CURSOR,5 end
ACCEPT="Akceptuj" CANCEL="Anuluj"
ColorPickerFrame={shown=false,Hide=function(s) s.shown=false end,Show=function(s) assert(s.func and s.cancelFunc) s.shown=true end,SetColorRGB=function(s,r,g,b) assert(b) s.rgb={r,g,b} s.func() end,GetColorRGB=function(s) return unpack(s.rgb) end}
function MouseIsOver(f) return HOVER[f] end
function GetRealmName() return "Icecrown" end
MENUS={} function ToggleDropDownMenu(_,_,d) MENUS[#MENUS+1]=d.name end

-- jednostki: UNITS[token] = { guid=, name=, class=, player=, hp=, max=, pw=, pmax=, ptype=, level=, react= }
local function U(u) return UNITS[u] end
function UnitExists(u) return U(u) and 1 end
function UnitGUID(u) return U(u) and U(u).guid end
function UnitIsDead(u) return U(u) and U(u).dead end
function UnitName(u) return U(u) and U(u).name end
function UnitClass(u) if not U(u) then for _,v in pairs(UNITS) do if v.name==u then return v.class,v.class end end end if U(u) then return U(u).class,U(u).class end end
function UnitIsPlayer(u) return U(u) and U(u).player and 1 or nil end
function UnitPlayerControlled(u) local x = U(u) return x and (x.player or x.pet) or nil end
function UnitHealth(u) return U(u) and U(u).hp or 0 end
function UnitHealthMax(u) return U(u) and U(u).max or 0 end
function UnitPower(u) return U(u) and U(u).pw or 0 end
function UnitPowerMax(u) return U(u) and U(u).pmax or 0 end
function UnitPowerType(u) return U(u) and U(u).ptype or 0 end
function UnitLevel(u) if u=="player" then return LEVEL end return U(u) and U(u).level or 0 end
function UnitIsConnected(u) return U(u) and not U(u).offline end
function UnitIsDeadOrGhost(u) return U(u) and U(u).dead end
function UnitIsTapped(u) return U(u).tapped end
function UnitIsTappedByPlayer() end
function UnitReaction(u) return U(u) and U(u).react end
function UnitClassification(u) return U(u) and U(u).kind or "normal" end
function UnitAffectingCombat(u) return U(u) and U(u).combat end
function UnitHasVehicleUI() return VEHICLE end
function UnitAura(u,i,f) local a=AURAS[u..f] a=a and a[i] if a then return a.name,"",a.icon or "ic",a.count or 0,nil,a.dur or 0,a.ends or 0,a.who,nil,nil,a.id end end
function UnitCastingInfo(u) local c=CASTS[u] if c then return c.name,c.rank or "",c.name,c.icon or "ic",c.from,c.to,c.craft,1,c.solid end end
function UnitChannelInfo(u) local c=CHANNELS[u] if c then return c.name,c.rank or "",c.name,c.icon or "ic",c.from,c.to,c.craft,c.solid end end
function GetRaidTargetIndex(u) return U(u) and U(u).mark or MARK or nil end function SetRaidTargetIconTexture(t,i) assert(i) t.mark=i end
function GetComboPoints() return COMBO end
function GetRuneCooldown(i) if RUNEUSED[i] then return RUNEUSED[i],10,false end return 0,10,true end
function GetRuneType(i) return math.ceil(i/2) end
function GetTotemInfo(i) local t=TOTEMS[i] if t then return true,"T",t[1],t[2],"ic" end return false,"",0,0,"" end
function GetPetHappiness() return HAPPYNESS end
function GetPlayerInfoByGUID(g) return PLAYERS[g],PLAYERS[g] end
function GetSpellInfo(id) local n=NAMES[id] or "Czar"..id return n,RANKS and RANKS[id] or "",OWNICON and OWNICON[id] or "Interface\\Icons\\s"..id,0,false,0,(id==9001 and 2500 or 0),0,30 end
RAID_CLASS_COLORS={} for k,v in pairs{ROGUE={1,.96,.41},MAGE={.41,.8,.94},DEATHKNIGHT={.77,.12,.23},HUNTER={.67,.83,.45},WARLOCK={.58,.51,.79},WARRIOR={.78,.61,.43},SHAMAN={0,.44,.87},PALADIN={.96,.55,.73},PRIEST={1,1,1},DRUID={1,.49,.04}} do RAID_CLASS_COLORS[k]={r=v[1],g=v[2],b=v[3]} end
UNITS.player={guid="ME",name="Ja",class=CLASS,player=true,hp=100,max=100,pw=50,pmax=100,ptype=0,react=5}

-- nameplate'y: te same regiony i kolejnosc co w kliencie
function newPlate(name,o) o=o or {}
 local f=CreateFrame("Frame",nil,WorldFrame) f.w=128 f.h=32 f.alpha=o.alpha or 1 f:SetPoint("CENTER",o.x or 0,o.y or 0)
 f.health=CreateFrame("StatusBar",nil,f) f.health.top=o.max or 100 f.health.val=o.hp or 100 f.health.sbc=o.color or {1,0,0}
 f.castbar=CreateFrame("StatusBar",nil,f) f.castbar.shown=false
 local function tex(t,hidden) local r=f:CreateTexture(nil,"ARTWORK") r.tex=t r.shown=not hidden return r end
 f.threat=tex("Interface\\TargetingFrame\\UI-TargetingFrame-Flash",true) tex("Interface\\Tooltips\\Nameplate-Border") tex("cb",true) tex("shield",true) tex("spell",true) f.light=tex("light",true)
 f.nametext=f:CreateFontString(nil,"ARTWORK") f.nametext.font=12 f.nametext.text=name f.leveltext=f:CreateFontString(nil,"ARTWORK") f.leveltext.font=12 f.leveltext.text="80"
 f.skull=tex("skull",not o.boss) f.raid=tex("raid",true) f.elite=tex("elite",not o.elite) return f end
function log(...) fire("COMBAT_LOG_EVENT_UNFILTERED",NOW,...) end

-- ramki Blizzarda
local function blizz(kind,name,parent,secure) return CreateFrame(kind,name,parent,secure and "BlizzardSecure" or nil) end
for _,n in ipairs{"PlayerFrame","TargetFrame","FocusFrame"} do blizz("Frame",n,UIParent,true) end
blizz("Frame","CastingBarFrame",UIParent)
blizz("Frame","ComboFrame",UIParent)
for _,n in ipairs{"Player","Target","Pet","Focus"} do blizz("Frame",n.."FrameDropDown",UIParent) end
blizz("Frame","MainMenuBar",UIParent,true) blizz("Frame","VehicleMenuBar",UIParent,true) VehicleMenuBar.shown=false
local function act(prefix,n,parent,type,normal) for i=1,n do local b=blizz("CheckButton",prefix..i,parent,true) b.w=36 b.h=36 b.id=i b.buttonType=type b:SetPoint("LEFT",i*40,0)
 b:CreateTexture(prefix..i.."Icon","BACKGROUND") b:CreateTexture(prefix..i..(normal or "NormalTexture"),"ARTWORK") for _,s in ipairs{"HotKey","Name","Count"} do b:CreateFontString(prefix..i..s,"ARTWORK").font=10 end blizz("Cooldown",prefix..i.."Cooldown",b) end end
function ActionButton_Action(b) local p=b.parent.attr.actionpage or PAGE if b.attr.actionpage then p=b.attr.actionpage end return b.id+(p-1)*12 end
act("ActionButton",12,MainMenuBar)
for _,n in ipairs{{"MultiBarBottomLeft",6,"MULTIACTIONBAR1BUTTON"},{"MultiBarBottomRight",5,"MULTIACTIONBAR2BUTTON"},{"MultiBarRight",3,"MULTIACTIONBAR3BUTTON"},{"MultiBarLeft",4,"MULTIACTIONBAR4BUTTON"}} do local f=blizz("Frame",n[1],UIParent,true) f.attr.actionpage=n[2] act(n[1].."Button",12,f,n[3]) end
act("PetActionButton",10,MainMenuBar,nil,"NormalTexture2")  act("ShapeshiftButton",10,MainMenuBar) act("PossessButton",2,MainMenuBar)
for _,b in ipairs(FRAMES) do if b.name and (b.name:match("^ActionButton%d+$") or b.name:match("^MultiBar%a+Button%d+$")) then
 b.scripts.OnAttributeChanged=function(s) s.action=ActionButton_Action(s) end b.action=ActionButton_Action(b) b.attr.showgrid=0 b.rangeTimer=0
 b.scripts.OnUpdate=function(s,e) ActionButton_OnUpdate(s,e) end end end
blizz("Frame","MultiCastActionBarFrame",MainMenuBar,true)
for _,n in ipairs{"CharacterMicroButton","SpellbookMicroButton","TalentMicroButton","AchievementMicroButton","QuestLogMicroButton","SocialsMicroButton","PVPMicroButton","LFDMicroButton","MainMenuMicroButton","HelpMicroButton"} do local b=blizz("Button",n,MainMenuBar) b.w=28 b.h=58 end
for i,n in ipairs{"MainMenuBarBackpackButton","CharacterBag0Slot","CharacterBag1Slot","CharacterBag2Slot","CharacterBag3Slot","KeyRingButton"} do local b=blizz("CheckButton",n,MainMenuBar) b.w=i==1 and 37 or i==6 and 18 or 30 b.h=b.w end
for i=1,10 do for _,n in ipairs{"PetActionButton","ShapeshiftButton"} do _G[n..i].w=30 _G[n..i].h=30 end end
TOOLTIP_UPDATE_TIME=0.2 MAX_PLAYER_LEVEL=80 RANGE_INDICATOR="*"
function HasAction(a) return ACTIONS[a] end
function IsActionInRange(a) return RANGE[a] end
function IsUsableAction(a) return true,false end
function ActionButton_UpdateHotkeys(b,t) local k=GetBindingKey((t or "ACTIONBUTTON")..b.id) _G[b.name.."HotKey"]:SetText(k or "*") _G[b.name.."HotKey"]:Show() end
function ActionButton_UpdateUsable(b) _G[b.name.."Icon"]:SetVertexColor(1,1,1) end
function ActionButton_OnUpdate(b,e) b.rangeTimer=b.rangeTimer-e if b.rangeTimer<=0 then b.rangeTimer=TOOLTIP_UPDATE_TIME end end
function ShapeshiftBar_Update() for i=1,10 do if i<=FORMS then _G["ShapeshiftButton"..i]:Show() else _G["ShapeshiftButton"..i]:Hide() end end end
function PetActionButton_SetHotkeys() end
function VehicleMenuBar_MoveMicroButtons() CharacterMicroButton:SetParent(MainMenuBar) CharacterMicroButton:ClearAllPoints() CharacterMicroButton:SetPoint("BOTTOMLEFT",552,2) end
function ShowMultiCastActionBar() end
function CanExitVehicle() return CANEXIT end function VehicleExit() EXITED=true end function IsVehicleAimAngleAdjustable() return AIM end
function VehicleAimUpStart() end function VehicleAimUpStop() end function VehicleAimDownStart() end function VehicleAimDownStop() end
function GetWatchedFactionInfo() if WATCHED then return unpack(WATCHED) end end
function IsXPUserDisabled() return false end
function UnitXP() return XP[1] end function UnitXPMax() return XP[2] end function GetXPExhaustion() return REST or nil end
SHOW_MULTI_ACTIONBAR_1=1 SHOW_MULTI_ACTIONBAR_2=nil SHOW_MULTI_ACTIONBAR_3=1 SHOW_MULTI_ACTIONBAR_4=nil EXITED=false

-- okna czatu, wedlug FloatingChatFrame.lua z klienta
CTRL=false function IsControlKeyDown() return CTRL end
ADDONS={} function IsAddOnLoaded(n) return ADDONS[n] end
function date(f) return (f:gsub("%%H","12"):gsub("%%M","34"):gsub("%%S","56")) end
CHAT_FRAMES={} NUM_CHAT_WINDOWS=10 SAVED={} HOOKED={} MANAGED=0 LINKS={}
CHAT_FRAME_TEXTURES={"Background","TopLeftTexture","BottomLeftTexture","TopRightTexture","BottomRightTexture","LeftTexture","RightTexture","BottomTexture","TopTexture","ButtonFrameBackground","ButtonFrameTopLeftTexture","ButtonFrameBottomLeftTexture","ButtonFrameTopRightTexture","ButtonFrameBottomRightTexture","ButtonFrameLeftTexture","ButtonFrameRightTexture","ButtonFrameBottomTexture","ButtonFrameTopTexture"}
ChatTypeInfo={SAY={},GUILD={colorNameByClass=true},CHANNEL2={}}
GENERAL_CHAT_DOCK=CreateFrame("Frame","GENERAL_CHAT_DOCK",UIParent) GENERAL_CHAT_DOCK.h=26 GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES={}
CombatLogQuickButtonFrame_Custom=CreateFrame("Frame","CombatLogQuickButtonFrame_Custom",UIParent) CombatLogQuickButtonFrame_Custom.h=24
function newChat(i)
 local n="ChatFrame"..i local f=CreateFrame("ScrollingMessageFrame",n,UIParent,"Blizzard") f.id=i f.w=430 f.h=120 f.movable=true f.strata="LOW" f:SetPoint("BOTTOMLEFT",32,95) f.face="Fonts\\ARIALN.TTF" f.font=14
 f.AddMessage=function(s,m,...) if i==1 then CHAT[#CHAT+1]=m end f.last=m f.args={...} end
 f.buttonFrame=CreateFrame("Frame",n.."ButtonFrame",f)
 for _,t in ipairs(CHAT_FRAME_TEXTURES) do local r=(t:find("^ButtonFrame") and f.buttonFrame or f):CreateTexture(n..t,"BACKGROUND") r:SetTexture("Interface\\ChatFrame\\x") end
 local tab=CreateFrame("Button",n.."Tab",UIParent) tab.id=i tab.w=80 tab.h=32 tab.fs=tab:CreateFontString(nil,"ARTWORK") tab.fs.font=10 tab.fs.text=n
 for _,t in ipairs{"Left","Middle","Right","SelectedLeft","SelectedMiddle","SelectedRight","HighlightLeft","HighlightMiddle","HighlightRight"} do tab:CreateTexture(n.."Tab"..t,"BACKGROUND"):SetTexture("tab") end
 tab.leftSelectedTexture=_G[n.."TabSelectedLeft"] tab.leftHighlightTexture=tab:CreateTexture(nil,"BACKGROUND") tab.leftHighlightTexture:SetTexture("tab")
 local e=CreateFrame("EditBox",n.."EditBox",f) e.h=32 e.font=14 e.altArrows=true f.editBox=e e:CreateFontString(n.."EditBoxHeader","ARTWORK").font=14
 for _,t in ipairs{"Left","Mid","Right"} do e:CreateTexture(n.."EditBox"..t,"BACKGROUND"):SetTexture("edit") local r=e:CreateTexture(n.."EditBoxFocus"..t,"BORDER") r:SetTexture("focus") e["focus"..t]=r end
 CHAT_FRAMES[#CHAT_FRAMES+1]=n return f end
function FCFDock_GetSelectedWindow(d) return d.selected end
function FCFTab_UpdateColors(tab,sel) local c=tab.selectedColorTable or {r=1,g=.82,b=0} tab.fs:SetTextColor(c.r,c.g,c.b) end
function FCFTab_UpdateAlpha(cf) local t=_G[cf.name.."Tab"] local on=not cf.isDocked or cf==GENERAL_CHAT_DOCK.selected t.noMouseAlpha=on and .4 or .2 t.mouseOverAlpha=1 t:SetAlpha(t.noMouseAlpha) end
function FCFDock_SetPrimary(d,cf) d.primary=cf d:SetPoint("BOTTOMLEFT",cf,"TOPLEFT",0,6) d:SetPoint("BOTTOMRIGHT",cf,"TOPRIGHT",0,6) end
function FCFDock_SelectWindow(d,cf) d.selected=cf for _,f in ipairs(d.DOCKED_CHAT_FRAMES) do if f==cf then f:Show() else f:Hide() end FCFTab_UpdateAlpha(f) FCFTab_UpdateColors(_G[f.name.."Tab"],f==cf) end end
function FCF_DockFrame(f,i,sel) if f.isDocked then return end f.isDocked=1 table.insert(GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES,f) if i~=1 then f:ClearAllPoints() f:SetAllPoints(GENERAL_CHAT_DOCK.primary) f:SetMovable(false) end if sel then FCFDock_SelectWindow(GENERAL_CHAT_DOCK,f) end end
function FCF_UnDockFrame(f) if f==ChatFrame1 or not f.isDocked then return end f.isDocked=nil for i,o in ipairs(GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES) do if o==f then table.remove(GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES,i) end end f:SetMovable(true) end
function FCF_SetTabPosition(f,x) local t=_G[f.name.."Tab"] t:ClearAllPoints() t:SetPoint("BOTTOMLEFT",_G[f.name.."Background"],"TOPLEFT",x+2,0) end
function FCF_RestorePositionAndDimensions(f) local s=SAVED[f.id] if s then f.w,f.h=s[1],s[2] end if s and s[3] then f:ClearAllPoints() f:SetPoint(s[3],s[4],s[5]) f:SetUserPlaced(true) else f:SetUserPlaced(false) end end
function FCF_SavePositionAndDimensions(f) SAVED[f.id]={f.w,f.h,"BOTTOMLEFT",f:GetLeft(),f:GetBottom()} end
function FCF_SetChatWindowFontSize(s,f,size) size=size or s.value f.font=size end
function FCF_OpenTemporaryWindow() local f=newChat(#CHAT_FRAMES+1) f.isTemporary=true _G[f.name.."Tab"].selectedColorTable={r=1,g=.5,b=1} return f end
function UIParent_ManageFramePositions() MANAGED=MANAGED+1 if not ChatFrame1.placed then ChatFrame1:ClearAllPoints() ChatFrame1:SetPoint("BOTTOMLEFT",32,95) end end
function ChatFrame_OnHyperlinkShow(f,link) assert(not link:find("bvurl")) LINKS[#LINKS+1]=link end
for i=1,3 do newChat(i) end DEFAULT_CHAT_FRAME=ChatFrame1 FCFDock_SetPrimary(GENERAL_CHAT_DOCK,ChatFrame1) FCF_DockFrame(ChatFrame1,1,true) FCF_DockFrame(ChatFrame2,2) ChatFrame2.shown=false ChatFrame3.shown=false
CreateFrame("Button","ChatFrameMenuButton",ChatFrame1.buttonFrame) CreateFrame("Button","FriendsMicroButton",UIParent)

-- loot, wedlug LootFrame.lua, UIParent.lua i GlobalStrings.lua z klienta
ITEM_QUALITY_COLORS={} for q,v in pairs{[-1]={.7,.7,.7},[0]={.62,.62,.62},{1,1,1},{.12,1,0},{0,.44,.87},{.64,.21,.93},{1,.5,0},{.9,.8,.5}} do ITEM_QUALITY_COLORS[q]={r=v[1],g=v[2],b=v[3]} end
NEED="Need" GREED="Greed" PASS="Pass" ROLL_DISENCHANT="Disenchant" INVTYPE_CHEST="Chest"
LOOT_ROLL_INELIGIBLE_REASON1="Your class may not roll need on this item." LOOT_ROLL_INELIGIBLE_REASON4="You do not have an Enchanter of skill %d in your group."
LOOT_ROLL_ALL_PASSED="Everyone passed on: %s" LOOT_ROLL_DISENCHANT="%s has selected Disenchant for: %s" LOOT_ROLL_DISENCHANT_SELF="You have selected Disenchant for: %s"
LOOT_ROLL_GREED="%s has selected Greed for: %s" LOOT_ROLL_GREED_SELF="You have selected Greed for: %s" LOOT_ROLL_NEED="%s has selected Need for: %s" LOOT_ROLL_NEED_SELF="You have selected Need for: %s"
LOOT_ROLL_PASSED="%s passed on: %s" LOOT_ROLL_PASSED_AUTO="%s automatically passed on: %s because he cannot loot that item." LOOT_ROLL_PASSED_AUTO_FEMALE="%s automatically passed on: %s because she cannot loot that item."
LOOT_ROLL_PASSED_SELF="You passed on: %s" LOOT_ROLL_PASSED_SELF_AUTO="You automatically passed on: %s because you cannot loot that item."
LOOT_ROLL_ROLLED_DE="Disenchant Roll - %d for %s by %s" LOOT_ROLL_ROLLED_GREED="Greed Roll - %d for %s by %s" LOOT_ROLL_ROLLED_NEED="Need Roll - %d for %s by %s" LOOT_ROLL_WON="%s won: %s" LOOT_ROLL_YOU_WON="You won: %s"
for k,v in pairs{DE="Disenchant",GREED="Greed",NEED="Need"} do _G["LOOT_ROLL_WON_NO_SPAM_"..k]="%1$s won: %3$s |cff818181("..v.." - %2$d)|r" _G["LOOT_ROLL_YOU_WON_NO_SPAM_"..k]="You won: %2$s |cff818181("..v.." - %1$d)|r" end
function link(id,name,q,suffix) return "|cffa335ee|Hitem:"..id..":0:0:0:0:0:"..(suffix or 0)..":12345:80|h["..name.."]|h|r" end
INFO={} function GetItemInfo(l) local id=tonumber(l:match("item:(%d+)")) if INFO[id] then return unpack(INFO[id],1,9) end end
function GetLootRollItemInfo(id) local r=ROLLS[id] if r then return r.tex or "i"..id,r.name,r.count or 1,r.q,r.bop,r.need,r.greed,r.de,r.need and 0 or 1,0,r.de and 0 or 4,375 end end
function GetLootRollItemLink(id) return ROLLS[id] and ROLLS[id].link end
ROLLED={} function RollOnLoot(id,kind) assert(ROLLS[id]) ROLLED[#ROLLED+1]=id..":"..kind end
function ConfirmLootRoll(id,kind) ROLLED[#ROLLED+1]="confirm:"..id..":"..kind end
STARTED=0 UIParent:SetScript("OnEvent",function(s,e) if e=="START_LOOT_ROLL" then STARTED=STARTED+1 end end) UIParent:RegisterEvent("START_LOOT_ROLL")
LootFrame=CreateFrame("Frame","LootFrame",UIParent) LootFrame.shown=false BLIZZLOOT=0 LootFrame:SetScript("OnEvent",function(s,e) if e=="LOOT_OPENED" then BLIZZLOOT=BLIZZLOOT+1 end end)
for _,e in ipairs{"LOOT_OPENED","LOOT_SLOT_CLEARED","LOOT_SLOT_CHANGED","LOOT_CLOSED","OPEN_MASTER_LOOT_LIST"} do LootFrame:RegisterEvent(e) end
SLOTS={} TAKEN={} CLOSED=0 FISH=false SOUNDS={} MODIFIED=false HANDLED={} HIDDEN={}
function GetNumLootItems() return #SLOTS end function LootSlotIsItem(i) return SLOTS[i] and not SLOTS[i].gone and not SLOTS[i].coin end function LootSlotIsCoin(i) return SLOTS[i] and not SLOTS[i].gone and SLOTS[i].coin end
function GetLootSlotInfo(i) local s=SLOTS[i] return s.tex or "l"..i,s.name,s.count or 0,s.q or 1,s.locked end function GetLootSlotLink(i) return SLOTS[i].link end
function LootSlot(i) TAKEN[#TAKEN+1]=i end function CloseLoot() CLOSED=CLOSED+1 end function IsFishingLoot() return FISH end function PlaySound(s) SOUNDS[#SOUNDS+1]=s end
function IsModifiedClick() return MODIFIED end function HandleModifiedItemClick(l) assert(l) HANDLED[#HANDLED+1]=l end function StaticPopup_Hide(n,d) HIDDEN[#HIDDEN+1]=n end function CursorUpdate(f) assert(f) end function ResetCursor() end

-- torby, bank i bank gildii, wedlug ContainerFrame.lua, BankFrame.lua i Blizzard_GuildBankUI.lua z klienta
-- BAGS[torba] = { n=, kind=, [pole]={id,ile} }, GBANK[zakladka] tak samo. Serwer odpowiada po LAG sekund, do tego czasu oba pola sa zablokowane.
BAGS={[-2]={n=8},[-1]={n=28},[0]={n=16}} for i=1,11 do BAGS[i]={n=0} end GBANK={} GTABS={} GTAB=1 GMONEY=0 GQUERY={} HELD=false LAG=0.1 MOVES=0 REFUSE=false MONEY=12345 BANKSLOTS=2 USED={} PUT={} BOUGHT=false BANKOPEN=false GOPEN=false BSHUT=0 GSHUT=0
WEAR={} STACKS={} FAMILYOF={} CLASSES={"Weapon","Armor","Consumable","Trade Goods","Quest","Miscellaneous"}
NUM_BAG_SLOTS=4 BANK_CONTAINER=-1 TEXTURE_ITEM_QUEST_BANG="bang" TEXTURE_ITEM_QUEST_BORDER="border" for i=0,7 do _G["ITEM_QUALITY"..i.."_DESC"]=({[0]="Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom"})[i] end
function item(id,name,q,class,sub,stack,level,slot) INFO[id]={name,link(id,name),q or 1,level or 1,1,class or "Miscellaneous",sub or "",stack or 1,slot or ""} return id end
function GetAuctionItemClasses() return unpack(CLASSES) end function GetItemIcon(id) return "i"..id end function GetItemFamily(l) return FAMILYOF[tonumber(l:match("item:(%d+)"))] or 0 end
function GetScreenWidth() return 1365 end function GetMoney() return MONEY end function GetGuildInfo() return "Nocna Straz" end
function GetKeyRingSize() return BAGS[-2].n end function GetContainerNumSlots(b) if (b==-1 or b>4) and not BANKOPEN then return 0 end return BAGS[b].n end
function GetContainerNumFreeSlots(b) local n=0 for i=1,BAGS[b].n do if not BAGS[b][i] then n=n+1 end end return n,BAGS[b].kind or 0 end
local function far(b) return (b==-1 or b>4) and not BANKOPEN end
local function L(s) return s and link(s[1],INFO[s[1]] and INFO[s[1]][1] or "x") end
function GetContainerItemLink(b,i) if far(b) then return end return L(BAGS[b][i]) end
function GetContainerItemInfo(b,i) local s=not far(b) and BAGS[b][i] if s then return "i"..s[1],s[2],s.lock,INFO[s[1]] and INFO[s[1]][3] or -1,nil end end
QUESTS={} function GetContainerItemQuestInfo(b,i) local s=BAGS[b][i] local q=s and QUESTS[s[1]] if q then return q[1],q[2],q[3] end end
function GetContainerItemCooldown() return 0,0,1 end function CooldownFrame_SetTimer(f,a,b,c) assert(f and a and b and c) f.shown=a>0 end
function BankButtonIDToInvSlotID(i,bag) return bag and 67+i or 39+i end function ContainerIDToInventoryID(b) assert(b>0) return 19+b end
function GetInventoryItemTexture(u,s) return WEAR[s] and "w"..WEAR[s] end function GetInventoryItemLink(u,s) return WEAR[s] and link(WEAR[s],"Torba "..WEAR[s]) end
function GetNumBankSlots() return BANKSLOTS end function GetBankSlotCost() return 1000 end function PurchaseSlot() BOUGHT=true end function PutItemInBag(s) PUT[#PUT+1]=s HELD=false return 1 end function PutItemInBackpack() PUT[#PUT+1]=0 end function PickupBagFromSlot(s) PUT[#PUT+1]="z"..s end
function CursorHasItem() return HELD and 1 end function ClearCursor() if HELD and HELD[1] then HELD[1][HELD[2]].lock=nil end HELD=false end
local function kindOk(t,s) return (t.kind or 0)==0 or not s or bit.band(FAMILYOF[s[1]] or 0,t.kind)>0 end
local function pickup(t,i,tell)
 assert(i>=1 and i<=t.n) local s=t[i]
 if not HELD then if s and not s.lock then s.lock=1 HELD={t,i} end return end
 local ft,fi=HELD[1],HELD[2] local f=ft[fi] if s and s.lock and s~=f then return end HELD=false if ft==t and fi==i then f.lock=nil return end
 if REFUSE or not kindOk(t,f) or not kindOk(ft,s) then f.lock=nil return end
 if s then s.lock=1 end t[i]=t[i] or {f[1],0,lock=1} MOVES=MOVES+1
 LATER[#LATER+1]={NOW+LAG,function() local max=INFO[f[1]] and INFO[f[1]][8] or 1
  if s and s[1]==f[1] and s[2]<max and max>1 then local n=math.min(max-s[2],f[2]) s[2]=s[2]+n f[2]=f[2]-n if f[2]==0 then ft[fi]=nil end s.lock,f.lock=nil,nil
  else ft[fi],t[i]=s,f f.lock=nil if s then s.lock=nil end end tell(ft) tell(t) end} end
LATER={} local oldStep=step function step(t) for _=1,math.floor(t/0.05+0.5) do for i=#LATER,1,-1 do if NOW>=LATER[i][1] then table.remove(LATER,i)[2]() end end oldStep(0.05) end end
local function told(t) for b,v in pairs(BAGS) do if v==t then if b==-1 then fire("PLAYERBANKSLOTS_CHANGED",1) else fire("BAG_UPDATE",b) end end end end
function PickupContainerItem(b,i) pickup(BAGS[b],i,told) fire("ITEM_LOCK_CHANGED",b,i) end function UseContainerItem(b,i) USED[#USED+1]=b..":"..i end function SplitContainerItem() end
function ContainerFrameItemButton_OnEnter(f) TIPFRAME=f TIPSET="SetBagItem:"..f:GetParent():GetID()..":"..f:GetID() end
function itemButton(f) local n=assert(f.name) f:CreateTexture(n.."IconTexture","BORDER") f:CreateFontString(n.."Count","ARTWORK").font=14 f:CreateTexture(n.."IconQuestTexture","OVERLAY") f.normal=f:CreateTexture(n.."NormalTexture","ARTWORK") f.normal.tex="slot"
 CreateFrame("Cooldown",n.."Cooldown",f) f.shown=false f.scripts.OnClick=function(s,b) if b=="RightButton" then UseContainerItem(s:GetParent():GetID(),s:GetID()) else PickupContainerItem(s:GetParent():GetID(),s:GetID()) end end end
ItemRefTooltip={HookScript=function() end}
-- okna gry
OPENED={} for _,n in ipairs{"ToggleBackpack","OpenBackpack","CloseBackpack","ToggleBag","OpenBag","CloseBag","OpenAllBags","CloseAllBags","ToggleKeyRing"} do _G[n]=function(a) OPENED[#OPENED+1]=n..":"..tostring(a) end end
BankFrame=CreateFrame("Frame","BankFrame",UIParent) BankFrame.shown=false BankFrame:SetScript("OnEvent",function(s,e) if e=="BANKFRAME_OPENED" then s:Show() end end) BankFrame:RegisterEvent("BANKFRAME_OPENED") BankFrame:RegisterEvent("BANKFRAME_CLOSED")
function CloseBankFrame() BSHUT=BSHUT+1 if BANKOPEN then BANKOPEN=false fire("BANKFRAME_CLOSED") end end function openBank() BANKOPEN=true fire("BANKFRAME_OPENED") step(0.1) end
StaticPopupDialogs.CONFIRM_BUY_BANK_SLOT={text="x"} StaticPopupDialogs.GUILDBANK_WITHDRAW={text="x"} StaticPopupDialogs.GUILDBANK_DEPOSIT={text="x"}
GuildBankFrame=CreateFrame("Frame","GuildBankFrame",UIParent) GuildBankFrame.shown=false function GuildBankFrame_LoadUI() end function ShowUIPanel(f) f:Show() end
function GetNumGuildBankTabs() return #GTABS end function GetGuildBankTabInfo(i) local t=GTABS[i] if t then return t[1],"t"..i,t[2],t[3],t[4],t[5] end end function GetCurrentGuildBankTab() return GTAB end function SetCurrentGuildBankTab(i) GTAB=i end function QueryGuildBankTab(i) GQUERY[#GQUERY+1]=i end
function GetGuildBankItemInfo(t,i) local s=GBANK[t][i] if s then return "i"..s[1],s[2],s.lock end end function GetGuildBankItemLink(t,i) return L(GBANK[t][i]) end
function PickupGuildBankItem(t,i) assert(GOPEN) pickup(GBANK[t],i,function() fire("GUILDBANKBAGSLOTS_CHANGED") end) fire("GUILDBANK_ITEM_LOCK_CHANGED") end
function AutoStoreGuildBankItem(t,i) USED[#USED+1]="g"..t..":"..i end function SplitGuildBankItem(t,i,n) USED[#USED+1]="s"..t..":"..i..":"..n end function OpenStackSplitFrame(n,f) f.SplitStack(f,1) end
function GetCursorInfo() return HELD and "item" end function DropCursorMoney() end function DepositGuildBankMoney() end function CanWithdrawGuildBankMoney() return 1 end function GetGuildBankMoney() return GMONEY end
function CloseGuildBankFrame() GSHUT=GSHUT+1 if GOPEN then GOPEN=false fire("GUILDBANKFRAME_CLOSED") end end function openGuild() GOPEN=true fire("GUILDBANKFRAME_OPENED") step(0.1) end

-- kto kogo atakuje: UNITS[token].whom = token celu, THREAT[token] = 0-3
THREAT={} RAIDSIZE=0 PARTYSIZE=0
do local U,exists,guid=UNITS,UnitExists,UnitGUID
 local function real(u) local base=u:match("^(.+)target$") if not U[u] and base and U[base] and U[base].whom then return U[base].whom end return u end
 function UnitExists(u) return exists(real(u)) end function UnitGUID(u) return guid(real(u)) end
 function UnitIsUnit(a,b) a,b=guid(real(a)),guid(real(b)) return a and a==b and 1 or nil end end
function UnitThreatSituation(who,u) assert(who=="player") return THREAT[u] end
function UnitCanAttack(a,b) assert(a=="player") return UNITS[b] and (UNITS[b].react or 2)<5 and 1 or nil end
function GetNumRaidMembers() return RAIDSIZE end function GetNumPartyMembers() return PARTYSIZE end
