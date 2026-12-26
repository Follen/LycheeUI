-- Run in a fresh Lua 5.1 process, optionally against an extracted build.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local coldNodes=#S.nodes
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(dir..file))("LibraryTest",ns)
end
xml:close()
local L=ns.LycheeUI
local checks=0
local function check(ok,msg)
 checks=checks+1
 if not ok then error(msg or ("check #"..checks.." failed"),2) end
end
local function near(a,b) return math.abs(a-b)<1e-5 end
local function fails(fn,msg)
 local ok=pcall(fn)
 check(not ok,msg or "expected error")
end
local function counter(tbl,key)
 local n=0;local orig=tbl[key]
 tbl[key]=function(...) n=n+1;return orig(...) end
 return function() return n end
end

check(#S.nodes==coldNodes,"loading library creates no native objects")
check(ns.LycheeWidgetTools==nil,"private widget helpers cleared after Menu.lua")

local ui=L:CreateContext({reducedMotion=false})
dofile("tests/fixtures/animation.lua")(S)

local C,T=ui.C,ui.Theme
local P=CreateFrame("Frame",nil,UIParent);P:SetSize(480,320)

-- 1. Dormant cost parity
do
 local bare=L:CreateContext({reducedMotion=true})
 local bP=CreateFrame("Frame",nil,UIParent);bP:SetSize(200,200)
 local n0=#S.nodes
 local as=bare.C.ActionSlot(bP,{size=40})
 check(#S.nodes-n0==6,"dormant ActionSlot creates exact 6 nodes")
 check(not as:ClearCooldown() and not as:ClearGlow() and not as:SetBadge(nil),"dormant clears are no-ops")
 check(#S.nodes-n0==6,"dormant clears allocate zero nodes")



 local n1=#S.nodes
 local is=bare.C.IconSlot(bP,"mail")
 check(#S.nodes-n1==2,"dormant IconSlot creates exact 2 nodes")

 local n2=#S.nodes
 local st=bare.C.IconStrip(bP,4,{items={"role-tank","role-dps"}})
 check(#S.nodes-n2==3,"dormant IconStrip creates frame + visible sprites only")

 local n3=#S.nodes
 local mt=bare.C.Meter(bP,{width=120,height=10,round=false})
 check(#S.nodes-n3==3,"dormant Meter creates frame + track + fill only")
 check(not mt:SetAbsorb(0,100) and not mt:SetTicks(nil),"dormant absorb/ticks clear allocates nothing")
 check(#S.nodes-n3==3,"dormant Meter stays at 3 nodes")

 local n4=#S.nodes
 local sb=bare.C.SegmentedBar(bP,5,{value=2,round=false})
 check(#S.nodes-n4==6,"dormant SegmentedBar creates frame + count parts only")
end

do
 local cropped=C.ActionSlot(P,{size=48,file=123})
 check(cropped.image.icon.texCoords[1]==ui.Theme.iconCrop,"action icons use game crop")
 local custom=C.ActionSlot(P,{size=40,crop=0,file=456})
 check(custom.image.icon.texCoords[1]==0,"custom artwork can opt out")
 local m=C.Meter(P,{value=.4,forecast=.7,absorb=.1,ticks={.5}})
 local edge=m.railMask
 check(edge and m.fill.mask==edge and m.preview.mask==edge and m.absorbLayer.mask==edge and m.ticks[1].mask==edge,"meter layers share one rounded clip")
 m:SetSize(8,110)
 check(m.railMask==edge and edge.upright==true and m.fill._w==3.2,"resize keeps the mask")
 local n=#S.nodes
 m:SetValue(.5,1,.8,.1)
 check(#S.nodes==n,"progress updates reuse the rail")
end

-- 2. Shared methods (no per-instance wrapper closures)
do
 local a1,a2=C.ActionSlot(P,{size=40}),C.ActionSlot(P,{size=40})
 check(a1.SetItem==a2.SetItem and a1.SetCooldown==a2.SetCooldown and a1.SetGlow==a2.SetGlow and
  a1.SetBadge==a2.SetBadge and a1.Clear==a2.Clear and a1.Release==a2.Release,"ActionSlot methods shared")
 local i1,i2=C.IconSlot(P,"mail"),C.IconSlot(P,"mail")
 check(i1.SetItem==i2.SetItem and i1.SetCooldown==i2.SetCooldown and i1.SetGlow==i2.SetGlow and
  i1.SetBadge==i2.SetBadge and i1.Clear==i2.Clear and i1.Release==i2.Release,"IconSlot methods shared")
 local s1,s2=C.IconStrip(P,3),C.IconStrip(P,3)
 check(s1.SetItems==s2.SetItems and s1.SetDirection==s2.SetDirection and s1.Clear==s2.Clear and s1.Release==s2.Release,"IconStrip methods shared")
 local m1,m2=C.Meter(P),C.Meter(P)
 check(m1.SetValue==m2.SetValue and m1.SetAbsorb==m2.SetAbsorb and m1.SetTicks==m2.SetTicks and m1.SetReverse==m2.SetReverse,"Meter methods shared")
 local g1,g2=C.SegmentedBar(P,4),C.SegmentedBar(P,4)
 check(g1.SetValue==g2.SetValue and g1.SetThresholds==g2.SetThresholds and g1.SetDirection==g2.SetDirection,"SegmentedBar methods shared")
end

-- 3. ActionSlot: stacks, corner badges, cooldown, glow, reuse cleanup & release
do
 local slot=C.ActionSlot(P,{size=40,countPoint="BOTTOMLEFT",bindingPoint="TOPRIGHT",badgePoint="TOPLEFT"})
 check(slot:SetItem(101,5,"Q","blue",false),"initial SetItem")
 check(slot.quantity:GetText()=="5" and select(1,slot.quantity:GetPoint())=="BOTTOMLEFT","custom countPoint")
 check(slot.keycap:GetText()=="Q" and select(1,slot.keycap:GetPoint())=="TOPRIGHT","custom bindingPoint")
 check(not slot:SetItem(101,5,"Q","blue",false),"idempotent ActionSlot SetItem")

 -- Corner badge: dot -> text -> clear
 check(slot:SetBadge(true,"danger"),"set dot badge")
 check(slot.badgeDot:IsShown() and slot.badgeDot.color==T.danger,"dot badge visible & colored")
 check(select(1,slot.badgeDot:GetPoint())=="TOPLEFT","custom badgePoint")
 check(not slot:SetBadge(true,"danger"),"idempotent dot badge")
 check(slot:SetBadge("NEW","good"),"switch dot to text badge")
 check(not slot.badgeDot:IsShown() and slot.badgeLabel:IsShown() and slot.badgeLabel:GetText()=="NEW","text badge replaces dot")
 check(slot:SetBadge(nil),"clear badge")
 check(not slot.badgeLabel:IsShown(),"badge hidden")

 -- Cooldown overlay
 check(slot:SetCooldown(100,12,1),"set cooldown")
 check(not slot:SetCooldown(100,12,1),"idempotent cooldown")
 local cdHandle=slot._cooldown
 check(cdHandle:GetParent()==slot.image and cdHandle.timers.events.timer.finish==112,"cooldown handle state")
 check(slot:SetCooldown(105,8,1.5),"update cooldown")
 check(slot._cooldown==cdHandle and cdHandle.timers.events.timer.rate==1.5,"cooldown updated without reallocation")
 check(slot:ClearCooldown() and not slot:ClearCooldown(),"clear cooldown idempotent")
 check(not cdHandle:Remaining(),"cooldown cleared")
 fails(function() slot:SetCooldown(10,-1) end,"negative cooldown duration rejected")
 fails(function() slot:SetCooldown(10,5,0) end,"non-positive cooldown rate rejected")

 -- Glow handle + non-mutation of caller table + key change
 local callerGlow={preset="button",color="primary"}
 check(slot:SetGlow(callerGlow),"set glow")
 check(callerGlow.key==nil,"caller glow table never mutated")
 check(not slot:SetGlow({preset="button",color="primary"}),"equal glow table is no-op")
 local gHandle=slot._glow
 check(gHandle.host==slot and gHandle.active and gHandle.key=="slot" and gHandle.preset=="button","glow initial state")
 check(slot:SetGlow({preset="proc",color="warning"}),"update glow")
 check(slot._glow==gHandle and gHandle.preset=="proc","glow updated in place")
 check(slot:ClearGlow() and not slot:ClearGlow(),"stop glow idempotent")
 check(not gHandle.active,"glow stopped")
 check(slot:SetGlow({preset="proc",color="warning"}),"re-activate stopped glow")
 check(slot._glow==gHandle and gHandle.active,"glow re-activated via Update")
 check(slot:SetGlow({key="alt",preset="button",color="good"}),"switch glow key")
 check(gHandle.released and slot._glow~=gHandle and slot._glow.key=="alt","key change releases previous glow")

 -- Reuse cleanup on SetItem rebind and Clear
 check(slot:SetItem(202,"99+","E","good",true,{badge=true,cooldown={200,10},glow={preset="button",color="primary"}}),"full extras SetItem")
 check(slot.quantity:GetText()=="99+" and slot.badgeDot:IsShown(),"string stack & badge applied")
 check(slot._cooldown:Remaining(),"cooldown active via SetItem")
 check(slot._glow.active,"glow active via SetItem")
 local nodesBeforeReuse=#S.nodes
 check(slot:SetItem(303),"rebind slot to plain item")
 check(not slot.quantity:IsShown() and not slot.keycap:IsShown() and not slot.badgeDot:IsShown() and
  not slot.image.icon:IsDesaturated() and slot.color==T.outline,"rebind cleans stale stack, keycap, badge, border, disabled")
 check(not slot._cooldown:Remaining(),"rebind clears stale cooldown")
 check(not slot._glow.active,"rebind stops stale glow")
 check(#S.nodes==nodesBeforeReuse,"reuse allocates zero nodes")

 slot:SetItem(404,2,"R",nil,false,{badge="!",cooldown={300,6},glow="proc"})
 check(slot:Clear() and not slot.image.icon:IsShown() and not slot.badgeLabel:IsShown(),"Clear hides everything")
 check(not slot._cooldown:Remaining(),"Clear clears cooldown")
 check(not slot._glow.active,"Clear stops glow")

 local cdBeforeRel,glowBeforeRel=slot._cooldown,slot._glow
 slot:Release()
 check(slot.released and slot._cooldown==nil and slot._glow==nil,"Release detaches handles")
 check(not cdBeforeRel.timers,"Release releases cooldown handle")
 check(glowBeforeRel.released,"Release releases glow handle")
end

-- 4. IconSlot: layers, style, reuse cleanup & release
do
 local slot=C.IconSlot(P,"mail",{count=3,badge="!",cooldown={50,10},glow="button"})
 check(slot.label:GetText()=="3" and slot.badgeLabel:GetText()=="!","IconSlot construction options")
 check(slot._cooldown:Remaining(),"IconSlot construction cooldown")
 check(slot._glow.active,"IconSlot construction glow")

 check(slot:SetItem("notification",1),"IconSlot rebind clears stale layers")
 check(slot.name=="notification" and not slot.label:IsShown() and not slot.badgeLabel:IsShown(),"IconSlot count & badge cleared")
 check(not slot._cooldown:Remaining(),"IconSlot cooldown cleared on rebind")
 check(not slot._glow.active,"IconSlot glow stopped on rebind")

 check(slot:SetStyle({desaturated=true,alpha=.5,shade=.8}),"IconSlot SetStyle")
 check(slot.icon:IsDesaturated() and slot.icon:GetAlpha()==.5,"IconSlot style applied")
 check(slot:Clear() and not slot.icon:IsShown() and slot.name==nil and not slot.icon:IsDesaturated() and slot.icon:GetAlpha()==1,"IconSlot Clear resets icon & style")
 check(slot:SetItem("mail",2,{badge=true,cooldown={60,5},glow={preset="proc",color="danger"}}),"IconSlot re-show after Clear")
 check(slot.icon:IsShown() and slot.label:GetText()=="2" and slot.badgeDot:IsShown(),"IconSlot restored")

 local cdH,glH=slot._cooldown,slot._glow
 slot:Release()
 check(slot.released and slot._cooldown==nil and slot._glow==nil,"IconSlot Release")
 check(not cdH.timers,"IconSlot cooldown released")
 check(glH.released,"IconSlot glow released")
end

-- 5. IconStrip: directions, stacks, badges, overflow, cooldown/glow, reuse cleanup
do
 -- 4 directions & geometry
 local strip=C.IconStrip(P,4,{size=20,gap=4,direction="left",items={"role-tank","role-healer","role-dps"}})
 check(strip:GetWidth()==92 and strip:GetHeight()==20 and strip.direction=="left","left strip dimensions")
 local p1,x1,y1=select(1,strip.icons[1]:GetPoint()),select(2,strip.icons[1]:GetPoint()),select(3,strip.icons[1]:GetPoint())
 local p2,x2,y2=select(1,strip.icons[2]:GetPoint()),select(2,strip.icons[2]:GetPoint()),select(3,strip.icons[2]:GetPoint())
 check(p1=="RIGHT" and x1==0 and y1==0 and p2=="RIGHT" and x2==-24 and y2==0,"left strip placement")

 check(strip:SetDirection("down") and not strip:SetDirection("down"),"switch to down")
 check(strip:GetWidth()==20 and strip:GetHeight()==92,"down strip dimensions")
 check(select(1,strip.icons[2]:GetPoint())=="TOP" and select(3,strip.icons[2]:GetPoint())==-24,"down strip placement")

 check(strip:SetDirection("up"),"switch to up")
 check(select(1,strip.icons[2]:GetPoint())=="BOTTOM" and select(3,strip.icons[2]:GetPoint())==24,"up strip placement")

 check(strip:SetDirection("right"),"switch to right")
 check(strip:GetWidth()==92 and strip:GetHeight()==20,"right strip dimensions")
 check(select(1,strip.icons[2]:GetPoint())=="LEFT" and select(2,strip.icons[2]:GetPoint())==24,"right strip placement")
 fails(function() strip:SetDirection("diagonal") end,"invalid direction rejected")

 -- Stack badges, corner badges, cooldown, glow, and reuse cleanup
 local items={
  {sprite="role-tank",count=4,badge=true,badgeColor="danger",cooldown={10,6},glow={preset="button",color="primary"}},
  {sprite="role-healer",stacks="9+",badge="HOT",badgeColor="good"},
 }
 check(strip:SetItems(items)==3,"apply rich items (2 updated + 1 hidden)")
 check(strip._stacks[1]:GetText()=="4" and strip._stacks[2]:GetText()=="9+","stack texts")
 check(strip._layers[1].badgeDot:IsShown() and strip._layers[2].badgeLabel:GetText()=="HOT","strip corner badges")
 check(strip._layers[1]._cooldown:Remaining(),"strip item cooldown active")
 check(strip._layers[1]._glow.active,"strip item glow active")
 check(strip:SetItems(items)==0,"identical rich items are no-op")

 -- Validation atomicity: invalid item 2 does not mutate item 1
 fails(function() strip:SetItems({"role-dps","not-a-sprite"}) end,"unknown sprite fails")
 check(strip._stacks[1]:GetText()=="4" and strip._layers[1].badgeDot:IsShown(),"failed SetItems leaves strip untouched")

 -- Rebind slot 1 without extras and shrink to 1 item -> clears all stale state on slot 1 & slot 2
 local nodesSteady=#S.nodes
 check(strip:SetItems({"role-dps"})==2,"rebind slot 1 & hide slot 2")
 check(not strip._stacks[1]:IsShown() and not strip._stacks[2]:IsShown(),"stacks cleared on rebind & hide")
 check(not strip._layers[1].badgeDot:IsShown() and not strip._layers[2].badgeLabel:IsShown(),"badges cleared")
 check(not strip._layers[1]._cooldown:Remaining(),"cooldown cleared on rebind")
 check(not strip._layers[1]._glow.active,"glow stopped on rebind")
 check(not strip._hosts[1]:IsShown(),"idle strip host hidden")
 check(#S.nodes==nodesSteady,"strip reuse allocates zero nodes")

 -- Direction change also moves hosts
 strip:SetItems({{sprite="role-tank",cooldown={12,5}}})
 strip:SetDirection("down")
 check(select(1,strip._hosts[1]:GetPoint())=="TOP" and select(3,strip._hosts[1]:GetPoint())==0,"host follows direction")
 local stripCd=strip._layers[1]._cooldown
 local stripGlow=strip._layers[1]._glow
 strip:Release()
 check(strip.released and strip.count==0,"strip released")
 check(not stripCd.timers,"strip cooldown released")
 check(stripGlow.released,"strip glow released")

 -- Overflow modes: error (default), clip, badge
 local errStrip=C.IconStrip(P,2)
 fails(function() errStrip:SetItems({"role-tank","role-healer","role-dps"}) end,"default overflow errors")

 local clipStrip=C.IconStrip(P,2,{overflow="clip"})
 check(clipStrip:SetItems({"role-tank","role-healer","role-dps","mail"})==2,"clip renders capacity items")
 check(clipStrip.visibleCount==2 and clipStrip.overflowCount==2 and not clipStrip.overflowBadge,"clip reports overflowCount without badge")

 local badgeStrip=C.IconStrip(P,4,{size=20,gap=4,overflow="badge"})
 local beforeBadge=#S.nodes
 badgeStrip:SetItems({"role-tank","role-healer","role-dps","mail"})
 check(badgeStrip.overflowCount==0 and not badgeStrip.overflowBadge,"no overflowBadge when items <= capacity")
 check(#S.nodes-beforeBadge==4,"zero overflowBadge nodes when dormant")

 local ch=badgeStrip:SetItems({"role-tank","role-healer","role-dps","mail","notification","favorite-on"})
 check(ch>=2 and badgeStrip.visibleCount==3 and badgeStrip.overflowCount==3,"badge reserves last slot for +N")
 check(badgeStrip.overflowBadge:IsShown() and badgeStrip.overflowBadge.label:GetText()=="+3","overflowBadge displays +3")
 check(select(2,badgeStrip.overflowBadge:GetPoint())==72,"overflowBadge placed at slot 4")
 check(not badgeStrip.icons[4]:IsShown(),"slot 4 icon hidden under overflow badge")
 check(badgeStrip:SetItems({"role-tank","role-healer","role-dps","mail","notification"})==1,"overflow count delta increments changes")
 check(badgeStrip.overflowBadge.label:GetText()=="+2","overflowBadge updated to +2")
 badgeStrip:SetDirection("up")
 check(select(1,badgeStrip.overflowBadge:GetPoint())=="BOTTOM" and select(3,badgeStrip.overflowBadge:GetPoint())==72,"overflowBadge follows SetDirection")
 check(badgeStrip:SetItems({"role-tank","role-healer"})>=2 and not badgeStrip.overflowBadge:IsShown() and badgeStrip.overflowCount==0,"overflowBadge hidden when back within capacity")

 local customFmt=C.IconStrip(P,2,{overflow="badge",overflowFormat=function(n) return "…"..n end})
 customFmt:SetItems({"role-tank","role-healer","role-dps"})
 check(customFmt.overflowBadge.label:GetText()=="…2","custom overflowFormat")
end

-- 6. Meter: forecast + absorb simultaneously, clamp/overlay modes, reverse, multiple ticks
do
 local m=C.Meter(P,{width=100,height=10,value=40,total=100,forecast=60,absorb=20})
 check(near(m.fill._x,0) and near(m.fill._w,40),"meter fill [0,40]")
 check(m.preview:IsShown() and near(m.preview._x,40) and near(m.preview._w,20) and m._previewColor==T.good,"meter gain preview [40,60]")
 check(m.absorbLayer:IsShown() and near(m.absorbLayer._x,60) and near(m.absorbLayer._w,20) and m.absorbOverflow==0,"meter absorb [60,80]")
 check(select(2,m.fill:GetDrawLayer())<select(2,m.preview:GetDrawLayer()) and
  select(2,m.preview:GetDrawLayer())<select(2,m.absorbLayer:GetDrawLayer()),"draw sublevels fill < preview < absorb")

 -- Loss forecast + absorb simultaneously
 check(m:SetValue(60,100,40),"3-arg SetValue preserves absorb")
 check(near(m.fill._w,40) and near(m.preview._x,40) and near(m.preview._w,20) and m._previewColor==T.danger,"loss preview [40,60]")
 check(near(m.absorbLayer._x,60) and near(m.absorbLayer._w,20),"absorb attaches at max(value,forecast)=60")

 -- Over-absorb in clamp vs overlay mode
 check(m:SetValue(90,100,nil,30),"4-arg SetValue updates absorb")
 check(not m.preview:IsShown() and near(m.absorbLayer._x,90) and near(m.absorbLayer._w,10) and near(m.absorbOverflow,.2),"clamp clips absorb at 100 and reports overflow")
 check(m:SetValue(100,100),"full value with clamp hides 0-width absorb")
 check(not m.absorbLayer:IsShown() and near(m.absorbOverflow,.3),"full value clamp overflow=0.3")
 check(m:SetAbsorbMode("overlay") and not m:SetAbsorbMode("overlay"),"switch to overlay mode")
 check(m.absorbLayer:IsShown() and near(m.absorbLayer._x,70) and near(m.absorbLayer._w,30),"overlay draws full-bar absorb flush at top end [70,100]")

 -- Reverse flips fill, preview, absorb, threshold, and all ticks
 check(m:SetAbsorbMode("clamp"))
 check(m:SetValue(40,100,60,20))
 check(m:SetThreshold(50,100))
 check(m:SetTicks({25,{value=75,color="warning",thickness=2}},100))
 check(not m:SetTicks({25,{value=75,color="warning",thickness=2}},100),"idempotent SetTicks")
 check(near(m.ticks[1]._x,24.5) and near(m.ticks[1]._w,1),"tick 1 at 25")
 check(near(m.ticks[2]._x,74) and near(m.ticks[2]._w,2) and m.ticks[2].fill[1]==T.warning[1],"tick 2 color & thickness")

 check(m:SetReverse(true) and not m:SetReverse(true),"toggle SetReverse(true)")
 check(near(m.fill._x,60) and near(m.fill._w,40),"reversed fill [60,100]")
 check(near(m.preview._x,40) and near(m.preview._w,20),"reversed preview [40,60]")
 check(near(m.absorbLayer._x,20) and near(m.absorbLayer._w,20),"reversed absorb [20,40]")
 check(near(m.ticks[1]._x,74.5) and near(m.ticks[2]._x,24),"reversed ticks mirrored")
 check(m.marker:IsShown() and near(m.marker._x,49.5),"threshold coexists with ticks")

 -- Tick pool reuse when shrinking/clearing
 local nodesBeforeTickShrink=#S.nodes
 check(m:SetTicks({50},100) and m.ticks[1]:IsShown() and not m.ticks[2]:IsShown(),"shrink ticks hides excess")
 check(m:SetTicks({}) and not m.ticks[1]:IsShown() and not m:SetTicks(nil),"clear ticks hides all")
 check(#S.nodes==nodesBeforeTickShrink,"tick reuse allocates zero nodes")

 -- Vertical + reverse Meter
 local vm=C.Meter(P,{vertical=true,reverse=true,width=10,height=100,value=30,total=100,forecast=50,absorb=20,ticks={20,80}})
 check(near(vm.fill._y,70) and near(vm.fill._h,30),"vertical reversed fill")
 check(near(vm.preview._y,50) and near(vm.preview._h,20),"vertical reversed preview")
 check(near(vm.absorbLayer._y,30) and near(vm.absorbLayer._h,20),"vertical reversed absorb")
 check(near(vm.ticks[1]._y,79.5) and near(vm.ticks[2]._y,19.5),"vertical reversed ticks")
 fails(function() m:SetAbsorb(-5,100) end,"negative absorb rejected")
 fails(function() m:SetAbsorbMode("bogus") end,"invalid absorb mode rejected")
end

-- 7. SegmentedBar: per-segment thresholds & 4 directions
do
 -- 4 directions geometry
 local bar=C.SegmentedBar(P,4,{width=100,height=10,gap=4,direction="right",value=2})
 -- w = (100 - 4*3)/4 = 22, step = 26 -> x = 0, 26, 52, 78
 check(near(select(2,bar.parts[1]:GetPoint()),0) and near(select(2,bar.parts[4]:GetPoint()),78),"right segments 0..78")
 check(bar:SetDirection("left") and not bar:SetDirection("left"),"switch SegmentedBar to left")
 check(near(select(2,bar.parts[1]:GetPoint()),78) and near(select(2,bar.parts[4]:GetPoint()),0),"left segments 78..0")

 local vbar=C.SegmentedBar(P,4,{width=10,height=100,gap=4,direction="up",value=1})
 check(select(1,vbar.parts[1]:GetPoint())=="BOTTOMLEFT" and near(select(3,vbar.parts[1]:GetPoint()),0) and
  near(select(3,vbar.parts[4]:GetPoint()),78),"up segments bottom->top")
 check(vbar:SetDirection("down"),"switch SegmentedBar to down")
 check(select(1,vbar.parts[1]:GetPoint())=="TOPLEFT" and near(select(3,vbar.parts[1]:GetPoint()),0) and
  near(select(3,vbar.parts[4]:GetPoint()),-78),"down segments top->bottom")

 -- Reverse fallback option
 local rbar=C.SegmentedBar(P,3,{width=90,height=10,gap=0,reverse=true})
 check(rbar.direction=="left" and near(select(2,rbar.parts[1]:GetPoint()),60),"reverse option maps to left")

 -- Per-segment numeric & colored thresholds
 local tbar=C.SegmentedBar(P,4,{
  width=100,height=10,
  thresholds={
   {value=20,color="good"},
   {value=40,color="good"},
   {value=70,color="warning"},
   {value=90,color="danger",off="surfaceHigh"},
  },
  value=0,
 })
 check(tbar.activeCount==0 and tbar.parts[4].fill[1]==T.surfaceHigh[1],"threshold custom off color")
 local paintCount=counter(tbar.parts[1],"SetColorTexture")
 check(tbar:SetValue(30) and tbar.activeCount==1 and tbar.parts[1].fill[1]==T.good[1] and paintCount()==1,"value=30 activates seg 1")
 check(not tbar:SetValue(35) and tbar.value==35 and tbar.activeCount==1 and paintCount()==1,"value=35 stays in same bracket with 0 repaints")
 check(tbar:SetValue(75) and tbar.activeCount==3 and tbar.parts[3].fill[1]==T.warning[1],"value=75 activates seg 1..3")
 check(tbar:SetValue(100) and tbar.activeCount==4 and tbar.parts[4].fill[1]==T.danger[1],"value=100 activates seg 4 danger")
 check(tbar:SetThresholds(nil) and not tbar:SetThresholds(nil),"clear thresholds returns to uniform mode")
 check(tbar.activeCount==4 and tbar.parts[4].fill[1]==T.primary[1],"uniform mode restores default on color")
 check(tbar:SetValue(2) and tbar.activeCount==2 and tbar.parts[3].fill[1]==T.track[1],"uniform mode works after threshold clear")
 fails(function() tbar:SetThresholds({1,2,3,4,5}) end,"too many thresholds rejected")
 fails(function() tbar:SetThresholds({0/0}) end,"NaN threshold rejected")
end

-- 8. Live colors integration (liveColors=true + SetColors)
do
 local live=L:CreateContext({liveColors=true,reducedMotion=true})

 local LC,LT=live.C,live.Theme
 local LP=CreateFrame("Frame",nil,UIParent);LP:SetSize(300,200)
 local m=LC.Meter(LP,{width=100,height=10,value=30,total=100,forecast=50,absorb=20,color="primary",absorbColor="blue",ticks={{value=60,color="warning"}}})
 local sb=LC.SegmentedBar(LP,3,{value=2,thresholds={{value=1,color="good"},{value=2,color="warning"},{value=3,color="danger"}}})
 local slot=LC.ActionSlot(LP,{size=40,file=11,badge=true,badgeColor="danger"})
 local strip=LC.IconStrip(LP,2,{overflow="badge",overflowBackground="surfaceHigh",overflowColor="text",items={"role-tank","role-healer","role-dps"}})
 local nodesBeforeColor=#S.nodes
 local c1={.11,.22,.33,1}
 local c2={.44,.55,.66,1}
 local c3={.77,.88,.11,1}
 local c4={.91,.12,.34,1}
 local writes=live:SetColors({primary=c1,blue=c2,warning=c3,danger=c4,surfaceHigh=c2})
 check(writes>=5 and #S.nodes==nodesBeforeColor,"live SetColors repaints without allocating nodes")
 check(near(m.fill.fill[1],.11) and near(m.absorbLayer.fill[1],.44) and near(m.ticks[1].fill[1],.77),"Meter live colors updated")
 check(near(sb.parts[2].fill[1],.77),"SegmentedBar threshold live color updated")
 check(near(slot.badgeDot.fill.vertex[1],.91),"ActionSlot badge live color updated")
 check(near(strip.overflowBadge.fill.fill[1],.44),"IconStrip overflowBadge live color updated")
end

-- 9. Zero per-widget OnUpdate invariant across every created node
do
 local onUpdateCount=0
 for i=1,#S.nodes do
  if S.nodes[i].scripts and S.nodes[i].scripts.OnUpdate then onUpdateCount=onUpdateCount+1 end
 end
 check(onUpdateCount==0,"no widget registered a per-widget OnUpdate script")
end

-- 10. Steady-state hot-loop allocation & timing check (5 trials x 2000 ops)
-- Note: stubs.lua allocates small tables inside SetPoint/SetColorTexture/SetTexCoord/SetVertexColor
-- when visual properties mutate; no-op loops must allocate exact 0.00 KB in Lua.
local function MeasureLoop(fn,iters,trials)
 local times={}
 local maxNodeDelta,maxMemKB=0,0
 fn(1) -- warmup
 for t=1,trials do
  collectgarbage("collect");collectgarbage("collect")
  local n0=#S.nodes
  local m0=collectgarbage("count")
  local t0=os.clock()
  for i=1,iters do fn(i) end
  local dt=(os.clock()-t0)*1000
  local n1=#S.nodes
  local m1=collectgarbage("count")
  times[t]=dt
  if n1-n0>maxNodeDelta then maxNodeDelta=n1-n0 end
  if m1-m0>maxMemKB then maxMemKB=m1-m0 end
 end
 table.sort(times)
 return times[math.ceil(trials/2)],times[1],times[trials],maxNodeDelta,maxMemKB
end

local benchStrip=C.IconStrip(P,10,{overflow="badge"})
local benchItemsA,benchItemsB={},{}
local benchSprites={"role-tank","role-healer","role-dps","mail","notification","favorite-on","favorite-off","dismiss","go-left","role-tank"}
for i=1,10 do
 benchItemsA[i]={sprite=benchSprites[i],count=i,badge=(i%2==0),cooldown={100,10},glow={preset="button",color="primary"}}
 benchItemsB[i]={sprite=benchSprites[11-i],count=i+1,badge=(i%2==1),cooldown={100,10},glow={preset="button",color="primary"}}
end
benchStrip:SetItems(benchItemsA)
local _,_,_,stripNoopNodes,stripNoopKB=MeasureLoop(function() benchStrip:SetItems(benchItemsA) end,2000,5)
check(stripNoopNodes==0 and stripNoopKB==0,"IconStrip no-op loop allocates 0 nodes and 0 KB")
local stripMed,stripMin,stripMax,stripNodes,stripKB=MeasureLoop(function(i)
 benchStrip:SetItems((i or 1)%2==0 and benchItemsA or benchItemsB)
end,2000,5)
check(stripNodes==0,"IconStrip active loop allocates 0 native nodes")

local benchSlot=C.ActionSlot(P,{size=40})
local benchExtraA={badge="1",cooldown={100,8},glow={preset="button",color="primary"}}
local benchExtraB={badge="2",cooldown={102,8},glow={preset="proc",color="warning"}}
benchSlot:SetItem(10,3,"1","blue",false,benchExtraA)
local _,_,_,slotNoopNodes,slotNoopKB=MeasureLoop(function() benchSlot:SetItem(10,3,"1","blue",false,benchExtraA) end,2000,5)
check(slotNoopNodes==0 and slotNoopKB==0,"ActionSlot no-op loop allocates 0 nodes and 0 KB")
local slotMed,slotMin,slotMax,slotNodes,slotKB=MeasureLoop(function(i)
 if (i or 1)%2==0 then benchSlot:SetItem(10,3,"1","blue",false,benchExtraA)
 else benchSlot:SetItem(11,4,"2","good",false,benchExtraB) end
end,2000,5)
check(slotNodes==0,"ActionSlot active loop allocates 0 native nodes")

local benchMeter=C.Meter(P,{width=160,height=12,absorbMode="overlay",ticks={25,50,75},total=100})
benchMeter:SetValue(40,100,60,20)
local _,_,_,meterNoopNodes,meterNoopKB=MeasureLoop(function() benchMeter:SetValue(40,100,60,20) end,2000,5)
check(meterNoopNodes==0 and meterNoopKB==0,"Meter no-op loop allocates 0 nodes and 0 KB")
local meterMed,meterMin,meterMax,meterNodes,meterKB=MeasureLoop(function(i)
 local v=((i or 1)%50)+20
 benchMeter:SetValue(v,100,v+15,20)
end,2000,5)
check(meterNodes==0,"Meter active loop allocates 0 native nodes")

local benchSeg=C.SegmentedBar(P,5,{thresholds={{value=20,color="good"},{value=40,color="good"},{value=60,color="warning"},{value=80,color="warning"},{value=100,color="danger"}}})
benchSeg:SetValue(50)
local _,_,_,segNoopNodes,segNoopKB=MeasureLoop(function() benchSeg:SetValue(50) end,2000,5)
check(segNoopNodes==0 and segNoopKB==0,"SegmentedBar no-op loop allocates 0 nodes and 0 KB")
local segMed,segMin,segMax,segNodes,segKB=MeasureLoop(function(i)
 benchSeg:SetValue(((i or 1)*17)%105)
end,2000,5)
check(segNodes==0,"SegmentedBar active loop allocates 0 native nodes")

print(string.format("Layers: %d checks passed",checks))
print(string.format("No-op steady (5x2000 ops): IconStrip=%.2fKB | ActionSlot=%.2fKB | Meter=%.2fKB | SegmentedBar=%.2fKB",
 stripNoopKB,slotNoopKB,meterNoopKB,segNoopKB))
print(string.format("Active swap (5x2000 ops): IconStrip median=%.2fms [%.2f..%.2f] nodes=%d | ActionSlot median=%.2fms [%.2f..%.2f] nodes=%d | Meter median=%.2fms [%.2f..%.2f] nodes=%d | SegmentedBar median=%.2fms [%.2f..%.2f] nodes=%d",
 stripMed,stripMin,stripMax,stripNodes,
 slotMed,slotMin,slotMax,slotNodes,
 meterMed,meterMin,meterMax,meterNodes,
 segMed,segMin,segMax,segNodes))
