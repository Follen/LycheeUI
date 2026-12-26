-- Run in a fresh Lua 5.1 process, optionally against an extracted build.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(dir..file))("LibraryTest",ns)
end
xml:close()
local L=ns.LycheeUI
local function near(actual,want)
 assert(math.abs(actual-want)<.00001,tostring(actual).." ~= "..tostring(want))
end
local function client(noTimer)
 local c={now=100}
 local api={GetTime=function() return c.now end}
 if not noTimer then
  api.C_Timer={NewTimer=function(delay,callback)
   assert(delay>0 and delay<math.huge and not c.alarm,"expected a single positive wake")
   local t={at=c.now+delay,callback=callback}
   function t:Cancel()
    self.cancelled=true
    if c.alarm==self then c.alarm=nil end
   end
   c.alarm=t
   return t
  end}
 end
 function c:advance(seconds)
  self.now=self.now+seconds
  local alarm=self.alarm
  if alarm and alarm.at<=self.now+.00000001 then
   self.alarm=nil
   alarm.callback(alarm)
  end
 end
 local ui=L:CreateContext({clientAPI=api,liveColors=true})
 return ui,c
end
local ui,c=client()
local C=ui.C
local events=ui:CreateTimerSet()
local bar=C.TimerBar(UIParent,{timers=events,id="wave",width=240,height=28,animate=false})
local ring=C.TimerRing(UIParent,{timers=events,id="wave",precision=1,size=64,animate=false})
local expired=0
local function finish(id,owner)
 assert(id=="wave" and owner==events and not owner:Remaining(id))
 expired=expired+1
end
assert(not c.alarm)
bar:Start({name="Wave",duration=10,onExpire=finish})
near(ring:Remaining(),10)
assert(bar.count==1 and ring.count==1)
near(c.alarm.at,100.1)
c:advance(2.25)
near(ring:Remaining(),7.75)
assert(bar.rows[1].time:GetText()=="8" and ring.rows[1].time:GetText()=="7.8")
near(bar.rows[1].fill:GetWidth(),186)
assert(ring.rows[1].percent==78)
local old=c.alarm
assert(events:Pause("wave") and not ring:Pause() and not c.alarm)
c:advance(30);old.callback()
near(bar:Remaining(),7.75)
assert(bar:Sync(2,8))
near(ring:Remaining(),2)
assert(ring.rows[1].percent==25 and not c.alarm)
assert(ring:Resume() and not bar:Resume())
old.callback()
assert(c.alarm and expired==0)
c:advance(2)
assert(expired==1 and not c.alarm and not bar:Remaining())
assert(bar.count==0 and not bar.rows[1]:IsShown() and ring.count==0)
old.callback()
assert(expired==1)
bar:Start({duration=8,onExpire=finish})
bar:Hide()
assert(c.alarm)
ring:Hide()
assert(not c.alarm)
c:advance(9)
assert(expired==1)
bar:Show()
assert(expired==2 and not c.alarm)
ring:Show()
bar:Start({start=140,duration=20,onExpire=finish})
near(ring:Remaining(),160-c.now)
ui:Hide()
assert(not c.alarm)
c:advance(40)
ui:Resume()
assert(expired==3 and not c.alarm)
bar:Start({duration=10,onExpire=finish})
assert(bar:Cancel() and not bar:Cancel() and not c.alarm)
bar:Release();bar:Release();ring:Release()
c:advance(100)
assert(expired==3)
print("timers: shared clock, views and lifecycle OK")

local stack=C.TimerStack(UIParent,{timers=events,width=280,rowHeight=26,gap=4,capacity=3,up=true})
local down=C.TimerStack(UIParent,{timers=events,rowHeight=20,gap=3,capacity=2})
local vertical=C.EventTimeline(UIParent,{timers=events,width=400,height=330,window=30,lanes=2,itemSize=30,vertical=true})
local horizontal=C.EventTimeline(UIParent,{timers=events,width=440,height=100,window=30,lanes=2,itemSize=140,reverse=true})
local function xy(row)
 local _,_,_,x,y=row:GetPoint()
 return x,y
end
local function separate(a,b)
 local x,y=xy(a)
 local u,v=xy(b)
 assert(math.abs(x-u)>=a:GetWidth() or math.abs(y-v)>=a:GetHeight(),"events overlap")
end
stack:Start(1,{duration=52,name="Late"})
assert(vertical.count==0 and horizontal.count==0)
events:Start(2,{duration=15,name="Fire",group="A",icon="timer"})
events:Start(3,{duration=15,name="Ice",icon=1234})
assert(stack.rows[1].id==2 and stack.rows[2].id==3 and stack.rows[3].id==1)
assert(stack.rows[1].title:GetText()=="[A] Fire")
assert(stack.rows[1].icon:GetTexture():find("pictograms") and stack.rows[2].icon:GetTexture()==1234)
near(select(2,xy(stack.rows[1])),0)
near(select(2,xy(stack.rows[2])),30)
assert(select(2,xy(down.rows[1]))>select(2,xy(down.rows[2])))
assert(down.count==2 and down.overflow==1)
assert(vertical.count==2 and horizontal.count==2)
separate(vertical.rows[1],vertical.rows[2]);separate(horizontal.rows[1],horizontal.rows[2])
local _,vy=xy(vertical.rows[1])
local hx=xy(horizontal.rows[1])
near(vy,150);near(hx,150)
events:Start(4,{duration=15,name="Third"})
assert(vertical.count==2 and vertical.overflow==1)
assert(horizontal.count==2 and horizontal.overflow==1)
assert(stack.count==3 and stack.overflow==1)
c:advance(.5)
assert(select(2,xy(vertical.rows[1]))<vy and xy(horizontal.rows[1])>hx)
assert(stack:Sync(4,3))
assert(stack.rows[1].id==4 and stack.rows[1].icon:GetTexture()==nil)
assert(stack.rows[1].title:GetText()=="Third" and stack.rows[1].time:GetText()=="3")
near(stack.rows[1].fill:GetVertexColor(),ui.Theme.warning[1])
assert(vertical.count==3)
vertical:SetHeight(630);near(select(2,xy(vertical.rows[1])),60)
stack:SetWidth(300);near(stack.rows[1].fill:GetWidth(),60)
assert(stack:Pause(4))
c:advance(12)
assert(stack.rows[1].id==2 and stack.rows[3].id==4)
assert(stack:Cancel(4))
local row=stack.rows[3]
stack:Clear()
assert(stack.count==0 and stack.overflow==0 and not c.alarm)
assert(not row:IsShown() and not row.icon:GetTexture() and row.title:GetText()=="")
stack:Start(5,{duration=2})
stack:Start(6,{duration=4})
stack:Start(7,{duration=6})
assert(stack.rows[3]==row and row.id==7)
stack:Release();down:Release();horizontal:Release()
assert(c.alarm and events:Remaining(6)==4)
vertical:Release()
assert(not c.alarm)
events:Clear()
local axis=C.EventTimeline(UIParent,{vertical=true,window=10,itemSize=20})
axis:Start("wait",{duration=90})
near(c.alarm.at,c.now+80)
c:advance(80)
assert(axis.count==1)
c:advance(10)
assert(axis.count==0 and not c.alarm)
axis:Release()
print("timers: dynamic lanes, sorted stacks, reuse and horizon OK")

-- Independent views, bar geometry and precision. A long countdown sleeps
-- through frames that cannot change either a digit or a pixel.
local slow=C.TimerBar(UIParent,{width=120,height=30,reverse=true})
slow:Start({duration=1200,icon="timer",name="Slow"})
near(c.alarm.at,c.now+1)
local first=slow.rows[1]
c:advance(600)
near(first.fill:GetWidth(),60)
local _,x=first.fill:GetPoint()
near(x,60)
slow:SetWidth(240)
near(first.fill:GetWidth(),120)
slow:Release()
local tall=C.TimerBar(UIParent,{vertical=true,reverse=true,height=200,width=70,precision=2})
tall:Start({duration=20,finish=c.now+10,icon="clock"})
assert(tall.rows[1].time:GetText()=="10.00")
local _,_,y=tall.rows[1].fill:GetPoint()
near(y,100);near(tall.rows[1].fill:GetHeight(),100)
near(c.alarm.at,c.now+.01)
c:advance(.05)
assert(tall.rows[1].time:GetText()=="9.95")
tall:Release()
local motion=C.TimerBar(UIParent,{width=300,height=30})
motion:Start({duration=10})
assert(c.alarm.at<c.now+.1)
c:advance(.1)
near(motion.rows[1].fill:GetWidth(),297)
assert(motion.rows[1].time:GetText()=="10")
ui.options.reducedMotion=true
motion:Sync(10)
near(c.alarm.at,c.now+1)
ui.options.reducedMotion=nil
motion:Release()
print("timers: directions, animation, precision and reduced motion OK")

-- Simulate a client whose precise clock and native GetTime have different epochs.
local nativeUI,n=client()
local api=nativeUI.Client.api
api.GetTimePreciseSec=function() return n.now+500 end
local created,updates,clears=0,0,0
api.CreateFrame=function(kind,name,parent,template)
 assert(kind=="Cooldown" and template=="CooldownFrameTemplate")
 created=created+1
 local f=S.New(kind,name,parent)
 function f:SetCooldown(start,duration,rate)
  self.start,self.duration,self.rate=start,duration,rate
  updates=updates+1
 end
 function f:Clear() clears=clears+1 end
 function f:SetHideCountdownNumbers(value) self.hiddenNumbers=value end
 function f:SetSwipeTexture(path,r,g,b,a) self.sweepPath=path;self.sweepAlpha=a end
 return f
end
local host=S.New("Button",nil,UIParent)
host:SetSize(60,60)
local overlay=nativeUI.C.CooldownOverlay(host,{showTime=false})
assert(overlay:GetParent()==host)
assert(overlay:SetCooldown(nativeUI.Client:Now(),20,2))
local native=overlay.rows[1].native
assert(native:IsVisible() and native.hiddenNumbers and created==1 and updates==1)
assert(native.sweepPath==nativeUI:GetMaskPath(nativeUI.Theme.iconRadius) and native.sweepAlpha==overlay.track[4])
assert(not overlay.rows[1].shade and not overlay.rows[1].clip)
near(native.start,100);near(native.duration,20);near(native.rate,2)
near(overlay:Remaining(),10);near(n.alarm.at,110)
n:advance(4)
overlay:Pause()
assert(not native:IsVisible() and clears==1 and not n.alarm)
local shade=overlay.rows[1].shade
assert(shade.mask==overlay.rows[1].clip and overlay.rows[1].clip)
assert(shade:IsVisible())
near(shade:GetHeight(),overlay:GetHeight()*.6)
n:advance(8)
overlay:Resume()
near(native.start,108)
assert(updates==2 and not shade:IsShown())
overlay:Hide();assert(not n.alarm and clears==2)
n:advance(1)
overlay:Show();near(native.start,108)
nativeUI:Hide();assert(not n.alarm and clears==3)
nativeUI:Resume();assert(native:IsVisible() and updates==4)
overlay:Clear()
assert(not overlay:Clear() and not native:IsVisible() and not n.alarm)
overlay:SetCooldown(nativeUI.Client:Now(),5)
assert(created==1 and updates==5)
overlay:SetCooldown(0,0)
assert(not n.alarm and not native:IsVisible())
overlay:Release();overlay:Release()
assert(not overlay:SetCooldown(600,10) and not n.alarm)
local icon=nativeUI.C.TimerIcon(host,{size=56,icon="timer"})
icon:SetCooldown(nativeUI.Client:Now(),10)
assert(icon.rows[1].icon:GetTexture():find("pictograms"))
n:advance(3)
assert(updates==6 and icon.rows[1].time:GetText()=="7")
icon:Start({duration=8,icon=345})
assert(icon.rows[1].icon:GetTexture()==345)
n:advance(8)
assert(not n.alarm and not icon.rows[1].native:IsVisible())
icon:Release()

for _,mode in ipairs({"no type","no method","set fails","disabled"}) do
 api.CreateFrame=function(kind,name,parent)
  if mode=="no type" then error("unsupported") end
  local f=S.New(kind,name,parent)
  if mode=="set fails" then function f:SetCooldown() error("not supported") end end
  return f
 end
 local backup=nativeUI.C.TimerIcon(host,{size=48,native=mode~="disabled"})
 backup:Start({duration=12,icon="clock"})
 n:advance(6)
 local r=backup.rows[1]
 assert(r.shade:IsVisible() and r.time:GetText()=="6" and r.icon:GetTexture())
 near(r.shade:GetHeight(),24)
 backup:Release()
 assert(not n.alarm and not r.shade:IsVisible() and not r.icon:GetTexture())
end
print("timers: native cooldown, rate, clock translation, pause and fallback OK")

-- The model removes an expired id before dispatch. Replacing that id in
-- the callback survives the old wake and does not duplicate the callback.
local recursive=C.TimerStack(UIParent,{animate=false})
local calls={}
local function rearm(id,set)
 assert(not set:Remaining(id))
 calls[#calls+1]=id
 set:Start(id,{duration=20,onExpire=function()
  calls[#calls+1]="new"
  recursive:Release()
 end})
 set:Sync(id,3)
end
recursive:Start("a",{duration=1,onExpire=rearm})
local late=c.alarm
c:advance(1)
assert(#calls==1 and calls[1]=="a" and recursive:Remaining("a")==3)
late.callback()
assert(#calls==1 and recursive.count==1)
c:advance(3)
assert(#calls==2 and calls[2]=="new" and not c.alarm)
local together=C.TimerStack(UIParent)
local count=0
local function clearDue(id,set)
 count=count+1
 set:Clear()
 set:Start("next",{duration=4})
end
together:Start("one",{duration=1,onExpire=clearDue})
together:Start("two",{duration=1,onExpire=clearDue})
c:advance(1)
assert(count==1 and together.count==1 and together.rows[1].id=="next")
together:Start("bad",{duration=2,onExpire=function() error("handler error") end})
local ok,err=pcall(c.advance,c,2)
assert(not ok and err:find("handler error") and c.alarm)
c:advance(2)
assert(together.count==0 and not c.alarm)
together:Start("instant",{start=c.now-10,finish=c.now-1,onExpire=function() count=count+1 end})
assert(count==2 and not c.alarm)
together:Start("zero",{duration=8,onExpire=function() count=count+1 end})
together:Pause("zero")
assert(together:Sync("zero",0) and count==3 and not c.alarm)
local missed=0
local function catchUp(id,set)
 missed=missed+1
 if missed<3 then set:Start(id,{start=c.now-10,duration=5,onExpire=catchUp}) end
end
together:Start("missed",{start=c.now-10,duration=5,onExpire=catchUp})
assert(missed==1 and c.alarm)
c:advance(.01)
assert(missed==2 and c.alarm)
c:advance(.01)
assert(missed==3 and not c.alarm)
together:Release()
print("timers: replacement, cancellation and release during expiry OK")

-- A hidden event is not kept awake by an unrelated visible id in the same set.
local shared=ui:CreateTimerSet()
local short=C.TimerBar(UIParent,{timers=shared,id=0})
local long=C.TimerBar(UIParent,{timers=shared,id="long",showTime=false,animate=false})
short:Start({duration=1,onExpire=function() count=count+1 end})
short:Hide()
long:Start({duration=30})
near(c.alarm.at,c.now+25)
c:advance(25)
assert(count==3 and short:Remaining()==0)
short:Show()
assert(count==4 and not short:Remaining())
short:Release();long:Release()
assert(not c.alarm)
shared:Clear()
local limited=C.TimerStack(UIParent,{capacity=1,animate=false,showTime=false})
limited:Start("paused",{duration=10})
limited:Pause("paused")
limited:Start("next",{duration=12})
near(c.alarm.at,c.now+2)
c:advance(2)
assert(limited.rows[1].id=="next")
limited:Release()
local other,d=client()
local one=C.TimerRing(host)
local two=other.C.TimerBar(UIParent)
one:Start({duration=15})
two:Start({duration=30})
assert(not pcall(other.C.TimerBar,UIParent,{timers=one.timers}))
ui:Hide()
assert(not c.alarm and d.alarm)
d:advance(5);near(two:Remaining(),25)
one:Clear()
ui:Resume()
assert(not c.alarm)
two:Release();one:Release()
assert(not d.alarm)
print("timers: hidden ids, paused row crossings and context isolation OK")

local function drivers()
 local list={}
 for _,node in ipairs(S.nodes) do
  if node:GetScript("OnUpdate") and node:IsVisible() then list[#list+1]=node end
 end
 return list
end
assert(#drivers()==0)
local legacy,t=client(true)
local reads=0
legacy.Client.api.GetTime=function() reads=reads+1;return t.now end
local a=legacy.C.TimerBar(UIParent,{animate=false})
local b=legacy.C.TimerRing(UIParent,{animate=false})
a:Start({duration=90})
b:Start({duration=120})
local running=drivers()
assert(#running==1)
local driver=running[1]
local prior=reads
for i=1,7 do
 t.now=t.now+.125
 driver:Fire("OnUpdate",.125)
end
assert(reads==prior and a.rows[1].time:GetText()=="90")
t.now=t.now+.125
driver:Fire("OnUpdate",.125)
assert(a.rows[1].time:GetText()=="89" and b.rows[1].time:GetText()=="119")
a:Pause();b:Hide()
assert(#drivers()==0 and not driver:GetScript("OnUpdate"))
b:Show()
assert(#drivers()==1 and drivers()[1]==driver)
legacy:Hide();assert(#drivers()==0)
t:advance(200)
legacy:Resume()
assert(#drivers()==0 and b.count==0 and a:Remaining()==89)
a:Resume()
assert(#drivers()==1)
a:Release();b:Release()
assert(#drivers()==0)
local broken,m=client()
broken.Client.api.C_Timer.NewTimer=function() error("unavailable") end
local fallback=broken.C.TimerBar(UIParent)
fallback:Start({duration=1})
assert(#drivers()==1)
m:advance(1)
drivers()[1]:Fire("OnUpdate",1)
assert(not fallback:Remaining() and #drivers()==0)
fallback:Release()
print("timers: one stoppable fallback driver, no polling before boundary OK")

-- No user dataset, closure or completed timer may survive in a recycled row.
local weak=setmetatable({},{__mode="v"})
local pooled=C.TimerStack(UIParent,{capacity=4})
local function cycle(batch)
 for i=1,8 do
  local data={batch=batch}
  local spec={duration=i+10,name="Batch "..batch,onExpire=function() return data end}
  weak[#weak+1]=spec
  weak[#weak+1]=data
  pooled:Start(i,spec)
 end
 pooled:Clear()
end
cycle(1)
local nodeCount=#S.nodes
for i=2,100 do cycle(i) end
collectgarbage("collect");collectgarbage("collect")
assert(next(weak)==nil and #S.nodes==nodeCount and not c.alarm)
local function retainUntilRelease()
 local token={}
 weak[1]=token
 pooled:Start("held",{duration=500,onExpire=function() return token end})
 pooled:Hide()
end
retainUntilRelease()
collectgarbage("collect")
assert(weak[1] and not c.alarm)
pooled:Release()
collectgarbage("collect");collectgarbage("collect")
assert(not weak[1])
local invalid=C.TimerBar(UIParent)
invalid:Start({duration=15})
for _,spec in ipairs({{duration=-1},{duration=0/0},{duration=math.huge},{start=2,finish=1},
 {duration=10,onExpire=true},{duration=5,icon={}},{duration=5,color="missing"},
 {duration=5,color={}},{duration=5,color={1,-1,1}}}) do
 assert(not pcall(invalid.Start,invalid,spec))
 near(invalid:Remaining(),15)
end
assert(not pcall(invalid.Sync,invalid,-1) and not pcall(invalid.Sync,invalid,0/0))
assert(not pcall(C.TimerBar,UIParent,{precision=3}))
assert(not pcall(C.EventTimeline,UIParent,{window=0}))
assert(not pcall(C.TimerStack,UIParent,{capacity=0}))
invalid:Release()
local static=C.Timeline(UIParent)
static:SetIntervals({{start=0,finish=.5}})
assert(static.count==1 and not c.alarm and #drivers()==0)
print("timers: bounded frames, collectable data, input validation and static timeline OK")

local cold,z=client()
cold:Hide()
local sleep=cold.C.TimerRing(UIParent)
sleep:Start({duration=20})
assert(not z.alarm and sleep.count==0)
z:advance(5)
cold:Resume()
assert(z.alarm and sleep.count==1 and sleep.rows[1].percent==75)
cold:SetColors({primary={.1,.5,.7,1}})
near(sleep.rows[1].arcs[1]:GetVertexColor(),.1)
local function recolor()
 local rgba={.2,.6,.9,1}
 weak[1]=rgba
 sleep:Start({duration=30,color=rgba})
 near(sleep.rows[1].arcs[1]:GetVertexColor(),.2)
end
recolor()
sleep:Clear()
collectgarbage("collect")
assert(not weak[1] and not z.alarm)
sleep:Release()
print("timers: first attach while hidden, live colors and ring recycling OK")

do
 local u,tick=client()
 local group=u:CreateTimerSet()
 local bars=u.C.TimerStack(UIParent,{timers=group,capacity=8,up=true})
 local axis=u.C.EventTimeline(UIParent,{timers=group,vertical=true,width=420,height=480,lanes=3,window=10,capacity=30})
 local seen={}
 local function expired(id,owner)
  assert(not seen[id] and not owner:Remaining(id))
  seen[id]=1
 end
 for i=1,100 do
  group:Start(i,{duration=(i%17+1)*.8,onExpire=expired,name=i,icon="timer"})
 end
 local guard=0
 while tick.alarm do
  local prior=0
  for i=1,bars.count do
   local left=group:Remaining(bars.rows[i].id)
   assert(left>=prior)
   prior=left
  end
  for i=1,axis.count do
   for j=i+1,axis.count do
    separate(axis.rows[i],axis.rows[j])
   end
  end
  guard=guard+1; assert(guard<3000)
  tick:advance(tick.alarm.at-tick.now)
 end
 assert(bars.count==0 and axis.count==0)
 for id=1,100 do assert(seen[id]) end
 bars:Release();axis:Release()
 print("100 concurrent timers: no duplicate expiry, row overlaps or residual wakes")
end
