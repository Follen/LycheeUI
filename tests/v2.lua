-- Offline integration tests. The native stub tracks bindings and values, not GPU pixels.
local S=dofile("tests/stubs.lua");S.Install()
local old={version=10002}
_G.LycheeUI=old
local function boot()
 local ns={}
 local xml=assert(io.open("embeds.xml"))
 for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(name))("Suite",ns) end
 xml:close()
 return ns.LycheeUI
end
local L=boot()
local checks=0
local function check(ok,msg) checks=checks+1;assert(ok,msg) end
local function no(fn) check(not pcall(fn),"unexpected acceptance") end
check(L~=old and _G.LycheeUI==old and L==LycheeUI2 and L==boot() and #S.nodes==1,"major version isolation")
local ctx=L:CreateContext({reducedMotion=true,themeDefaults={plum={.61,.22,.48,1}}})
local C,T=ctx.C,ctx.Theme
check(rawget(C,"ProgressBar")==nil,"cold factory")
local P=CreateFrame("Frame",nil,UIParent);P:SetSize(480,320)
do
 local host=CreateFrame("Frame",nil,P);host:SetSize(100,40)
 local total=#S.nodes
 local surface=C.Panel(host,"primary",0,2)
 local parts=surface.regions
 check(#parts==1 and #S.nodes==total+1,"square fill has one texture")
 surface:SetInset(4)
 check(select(2,parts[1]:GetPoint())==4,"square inset updated")
 parts[1]:SetDrawLayer("OVERLAY",3)
 surface:Hide();surface:SetAlpha(.6);surface:SetRadius(30)
 check(#parts==7 and parts==surface.regions and #S.nodes==total+7,"six missing slices created once")
 check(not parts[7]:IsShown() and parts[7]:GetAlpha()==.6 and parts[7]:GetWidth()==16,"hidden promotion preserves alpha and clamps radius")
 check(parts[7].layer=="OVERLAY" and parts[7].sublevel==3,"new slices inherit current draw order")
 surface:Show();surface:SetRadius(0);surface:Hide();surface:Show()
 check(parts[1]:IsShown() and not parts[4]:IsShown(),"square hides all stale rounded corners")
 host:SetHeight(8);surface:SetRadius(25)
 check(not parts[4]:IsShown(),"collapsed inset keeps corners hidden")
 host:SetHeight(18)
 check(parts[4]:IsShown() and parts[4]:GetWidth()==5 and #S.nodes==total+7,"resize restores existing slices")
end
check(T.surface[1]==.055 and T.surface[3]==.063 and T.primary[1]==.835,"launcher colors")
for _,variant in ipairs({"primary","ghost","text","compact","tonal"}) do
 local calls=0
 local b=C.Button(P,"action",120,function() calls=calls+1 end,{variant=variant})
 local function state(want,selected)
  local phase,active=b:GetInteractionState()
  check(phase==want and active==selected,variant.." "..want)
 end
 state("rest",false);b:SetActive(true);b:Fire("OnEnter");state("hover",true)
 check(b._selectionDot==nil,"selection does not allocate a dot")
 if variant~="primary" and variant~="text" then check(b.hover.color==T.selectedHover,"selected hover overlay") end
 b:Fire("OnMouseDown");state("pressed",true)
 if variant=="primary" then check(b.fill.color==T.primaryPressed,"pressed primary")
 elseif variant=="text" then check(not b.fill:IsShown(),"transparent text")
 else check(b.hover:IsShown() and b.hover.color==T.selectedPressed,"selected press overlay") end
 b:Fire("OnMouseUp");b:Fire("OnClick");state("hover",true)
 b:Fire("OnMouseDown");b:Fire("OnLeave");b:Fire("OnClick");state("rest",true)
 b:Fire("OnMouseDown");b:SetAvailable(false);b:Fire("OnEnter");state("disabled",true)
 b:SetAvailable(true);b:Fire("OnMouseUp");b:Fire("OnClick");state("rest",true)
 b.targetKey="old";b:Fire("OnMouseDown");b.targetKey="new";b:Fire("OnClick")
 b:Hide();b:Show();state("rest",true)
 check(calls==1 and ctx.Motion:Count()==0,"release/cancel/disable")
 b:SetActive(false);check(b._selectionDot==nil,"deselect without adornment")
 b:SetStyle({selectionMark=true});b:SetActive(true);check(b._selectionDot:IsShown(),"explicit selection marker")
 b:SetActive(false);check(not b._selectionDot:IsShown(),"hide explicit marker")
end
local classes="rounded-lg w-[170] bg-card hover:bg-hover pressed:bg-selected label-subtle hover:label-$plum"
local button=C.Button(P,"demo",90,nil,{classes=classes})
check(button.radius==12 and button:GetWidth()==170 and button.fill.color==T.surfaceLow,"composed dimensions")
button:Fire("OnEnter")
check(button.label.color[1]==.61 and button.fill.color==T.rowHighlight and not button.hover:IsShown(),"state classes replace default overlay")
button:Fire("OnMouseDown");check(button.fill.color==T.selected,"pressed wins")
button:Fire("OnMouseUp");button:Fire("OnLeave")
check(button.fill.color==T.surfaceLow and button.label.color[1]==T.muted[1],"style restored")
no(function() C.Classes(button,"bg-$unknown") end)
no(function() C.Classes(button,"not-a-class") end)
local u=L:GetUtilityCatalog();u.colors.canvas="blue"
check(L:GetUtilityCatalog().colors.canvas=="surface","private utility catalog")
ctx:RegisterComponent("Accept",function(ui,p) return ui.C.Button(p,"accept") end)
check(C.Accept(P).label:GetText()=="accept" and not L:CreateContext().C.Accept,"context-local component")
no(function() ctx:RegisterComponent("Button",function() end) end)
local n=0
for name in pairs(L.SpriteIds) do
 local file,u0,u1,v0,v1,mono=L:GetSpriteInfo(name)
 check(u0>=0 and u0<u1 and u1<=1 and v0>=0 and v0<v1 and v1<=1,name)
 check(mono==(file=="symbols.tga"),"tintable atlas")
 n=n+1
end
check(n==256 and not L:GetSpriteInfo("missing"),"sprite directory")
local icon=C.Sprite(P,"role-tank",18)
local oldFile=icon.texture
local writes,coords=0,0
local set,uv=icon.SetTexture,icon.SetTexCoord
function icon:SetTexture(...) writes=writes+1;set(self,...) end
function icon:SetTexCoord(...) coords=coords+1;uv(self,...) end
for i=1,10000 do icon:SetSprite("role-tank") end
check(writes==0 and coords==0,"same icon is free")
icon:SetSprite("role-healer");icon:SetSprite("role-dps")
check(writes==0 and coords==2 and icon.texture==oldFile,"same atlas changes UVs only")
icon:SetSprite("mono-role-tank");check(writes==1 and coords==3,"sheet swap")
ctx:SetGameTexture(icon,1324);icon:SetSprite("role-dps")
check(icon.texture==oldFile,"game icon to sprite")
local g=C.Glyph(P,"favorite-on",20);g:SetTexture(13);check(g.texture.texCoords[1]==0 and g.texture.texCoords[2]==1,"standalone resets UV")
local strip=C.IconStrip(P,5,{items={"role-tank","role-dps"}})
local pair={"role-tank","role-dps"}
local missing={{desaturated=true,alpha=.54},{desaturated=true,alpha=.70}}
check(strip:SetItems(pair,missing)==2 and strip.icons[1]:IsDesaturated() and strip.icons[2]:GetAlpha()==.70,"vacant role")
check(strip:SetItems(pair,missing)==0 and strip.icons[1]:GetAlpha()==.54,"same vacancies")
local first=strip.icons[1]
local setColor=first.SetVertexColor
function first:SetVertexColor(...)
 local alpha=self:GetAlpha()
 setColor(self,...)
 self.alpha=alpha
end
check(strip:SetItems(pair,{{desaturated=true,shade=.7}})==2 and strip.icons[1]:GetAlpha()==1 and strip.icons[1]:GetVertexColor()==.7,"shade differs from opacity")
check(strip:SetItems(pair,{{desaturated=true,alpha=.54,shade=.7}})==1 and first:GetAlpha()==.54,"independent opacity")
check(strip:SetItems(pair)==1 and not strip.icons[1]:IsDesaturated() and strip.icons[1]:GetVertexColor()==1,"occupied restores color")
check(first:GetAlpha()==1,"occupied restores opacity independently of vertex color")
strip:SetItems(pair,missing);strip:SetItems({});strip:SetItems(pair)
check(strip.icons[2]:GetAlpha()==1 and not strip.icons[2]:IsDesaturated(),"hidden recycled role regains color")
no(function() strip:SetItems(pair,{{alpha=1.3}}) end)
check(strip:SetItems({"role-tank","role-dps"})==0 and strip:SetItems({"role-tank"})==1,"strip delta")
local nodes=#S.nodes
strip:SetItems({"role-tank","role-healer"})
check(#S.nodes==nodes,"strip reuse")
local slot=C.IconSlot(P,"mail",{count=4});slot:SetItem("notification",1)
check(slot.name=="notification" and not slot.label:IsShown(),"count cleared")
local bar=C.ProgressBar(P,{width=200})
check(not bar.fill:IsShown() and bar:SetValue(25,100) and bar.fill:GetWidth()==50,"linear")
bar:SetWidth(160);check(bar.fill:GetWidth()==40 and not bar:SetValue(.25),"linear resize and no-op")
local seg=C.SegmentedBar(P,5,{value=4})
check(not seg:SetValue(4) and seg:SetValue(3) and seg.parts[4].fill[1]==T.track[1],"segmented")
local stack=C.StackedBar(P,{"primary","good","blue"},{width=150,values={1,0,2}})
check(stack.parts[1]:GetWidth()==50 and stack.parts[3]:GetWidth()==100 and not stack.parts[2]:IsShown(),"stack")
stack:SetValues({0,0,0});check(not stack.parts[3]:IsShown(),"empty stack")
no(function() stack:SetValues({1,-1}) end)
local ring=C.ProgressRing(P,{size=180})
local flat=C.ProgressRing(P,{size=180,round=false})
local before=#S.nodes
for i=0,100 do
 ring:SetValue(i,100)
 flat:SetValue(i,100)
 check(not ring:SetValue(i,100),"ring no-op")
 for j=1,4 do
  local q=ring.arcs[j]
  check(flat.arcs[j]:IsShown()==(i>(j-1)*25),"flat ring quarter visibility")
  check(q:IsShown()==(i==100 or math.floor(i*(1-math.asin(6/53)/math.pi)+.5)>(j-1)*25),"round caps occupy part of the sweep")
  if q:IsShown() then for _,v in ipairs(q.texCoords) do assert(v>=0 and v<=1) end end
 end
end
check(#S.nodes==before and not ring.cap:IsShown() and ring.percent==100,"ring steady allocation and caps")
ring:SetValue(99,100)
local dx,dy=select(4,ring.cap:GetPoint())
local top=select(5,ring.start:GetPoint())
check(math.sqrt(dx*dx+(dy-top)^2)>ring.cap:GetWidth(),"99 percent still leaves a gap between the caps")
ring:SetValue(100,100)
check(not ring.start:IsShown() and not ring.cap:IsShown() and ring.arcs[4]._portion==25,"full ring closes without overlapping caps")
ring:SetValue(.444);ring:SetSize(140,140);ring:SetColor("good")
check(ring.percent==44 and ring.cap:IsShown() and ring.track:GetWidth()==140,"ring resize")
no(function() ring:SetValue(2,0) end)
no(function() bar:SetValue(0/0) end)
local steps=0
local step=C.NumberStepper(P,{min=1,max=3,value=2,onChange=function() steps=steps+1 end})
step.plus:Fire("OnClick");step.plus:Fire("OnClick");step:SetValue(1)
check(steps==1 and not step.minus:IsEnabled() and step:GetValue()==1,"stepper clamping and silent set")
local toggle=C.ToggleButton(P,"able");toggle:Fire("OnClick");check(toggle:GetValue(),"toggle")
local star=C.IconToggle(P,"favorite-off","favorite-on")
star:Fire("OnClick");check(star:GetValue() and star.icon.texture._lycheeSprite==L.SpriteIds["favorite-on"],"switch sprite")
local query,queries=nil,0
local search=C.SearchBox(P,200,"search",function(q) query=q;queries=queries+1 end)
search:SetValue("initial");search.box:UserType("abc");search.clear:Fire("OnClick")
check(query=="" and queries==2 and not search.clear:IsShown(),"search clear")
local empty=C.EmptyState(P,"Nothing","Try again");empty:SetContent("Wait")
local stat=C.Stat(P,"Hits",27);local badge=C.Badge(P,"OK")
check(not stat:SetValue(27) and stat:SetValue(28) and badge:SetText("Ready") and empty.detail:GetText()=="","display components")
local new=L:CreateContext({theme={fieldRing=3,switchRadius=4,iconRadius=0}}).C
local field=new.Field(P,110,44);field.fill:SetRadius(14);field:SetFocused(true)
local choice=new.ChoiceTrigger(P,110);choice:SetRadius(14);choice:SetExpanded(true)
check(field.inner.radius==11 and field.focus.radius==14 and choice.focusInner.radius==11 and choice.focusInner.inset==3,"shared outline")
check(new.Check(P,"x").track.bg.radius==4,"switch radius")
check(not new.GameIcon(P,20)._lycheeMask,"square icon skips mask")
local round=L:CreateContext({theme={iconRadius=.5}}).C.GameIcon(P,20)
check(round._lycheeMask.texture:find("mask%-50"),"circle mask")
local list=C.List(P,240,100,30)
local data={[1]="a",[2]="b",[3]="c"};local paints=0
local function render(row,k) paints=paints+1;ctx:SetText(row.title,data[k]) end
list:SetItems({1,2,3},render);paints=0
data[2]="changed"
check(list:PatchContent({[2]=true,[8]=true},render)==1 and list.rows[2].title:GetText()=="changed" and paints==1,"patch visible only")
check(list:PatchContent({},render)==0,"empty patch")
list:Release();check(list:PatchContent({[1]=true},render)==0,"released")
ctx:Hide();check(ctx.Motion:Count()==0,"idle")
print("V2: "..checks.." checks passed")
