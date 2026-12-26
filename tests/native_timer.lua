local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)
local N=dofile("tests/fixtures/animation.lua")(S)
local now,alarms,ticks=0,0,0
local api={GetTime=function() return now end,C_Timer={}}
local function timer(dt,callback)
 local t={delay=dt,at=now+dt,callback=callback}
 function t:Cancel() self.cancelled=true end
 return t
end
function api.C_Timer.NewTimer(dt,callback) alarms=alarms+1;return timer(dt,callback) end
function api.C_Timer.NewTicker(dt,callback) ticks=ticks+1;return timer(dt,callback) end
local u=L:CreateContext({clientAPI=api,liveColors=true})
local C=u.C
local set=u:CreateTimerSet()
local clock=set.clock
local function advance(dt)
 now=now+dt
 local alarm=clock.ticker or clock.alarm
 if alarm and now+1e-6>=clock.wake then alarm.callback(alarm) end
end
local bars={}
for i=1,4 do
 local b=C.TimerBar(host,{timers=set,id="a",width=i>2 and 30 or 240,height=i>2 and 240 or 30,reverse=i%2==0,vertical=i>2,imminent=0,showTime=false})
 bars[i]=b
end
local axis=C.EventTimeline(host,{timers=set,window=60,width=450,height=120,showTime=false,itemSize=20,lanes=2})
set:Start("a",{duration=20})
assert(clock.alarm and clock.alarm.at>1 and not clock.driving)
local g=#S.groups
for i,b in ipairs(bars) do
 local row=b.rows[1];local p=row.trackMotion
 assert(p and p.group.playing)
 local shift=i>2 and p[2].y or p[2].x
 assert(shift==(i%2==0 and 120 or -120))
end
assert(axis.rows[1].trackMotion.group.playing)
for i=1,599 do advance(1/60) end
assert(#S.groups==g and alarms<14)
set:Pause("a");assert(not clock.alarm and not axis.rows[1].trackMotion)
set:Resume("a");assert(#S.groups==g)
set:Start("b",{duration=13});set:Pause("b")
assert(axis.rows[1].trackMotion and not axis.rows[2].trackMotion)
set:Cancel("b");assert(axis.rows[1].trackMotion)
bars[1]:SetWidth(100)
local current=bars[1].rows[1].trackMotion
assert(current and current[2].x<0 and current[2].x>-30)
u:Hide();assert(not clock.alarm and not clock.ticker)
for _,b in ipairs(bars) do assert(not b.rows[1].trackMotion) end
advance(5);u:Resume()
assert(math.abs(set:Remaining("a")-5-1/60)<1e-4)
for _,b in ipairs(bars) do b:Release() end;axis:Release()
assert(not clock.alarm and not clock.ticker)
local fallback=C.TimerBar(host,{width=300,height=30,native=false,showTime=false,imminent=0})
fallback:Start({duration=5})
local start=ticks
for i=1,90 do advance(1/30) end
assert(ticks==start and clock.ticker and not clock.alarm)
fallback:Release();assert(not clock.ticker and not clock.alarm)
local all,expired={},0
for i=1,128 do
 local b=C.TimerBar(host,{animate=false,showTime=false,imminent=0})
 b:Start({duration=1+((i*77)%128)*.1,onExpire=function() expired=expired+1 end})
 all[i]=b
end
local function validate()
 local q=clock.sets
 for i,v in ipairs(q) do
  assert(v.position==i and (i<2 or v.deadline>=q[math.floor(i/2)].deadline))
 end
end
for i=1,50 do all[(i*13)%128+1]:Sync(3+i*.1);validate() end
u:Hide();validate();assert(not clock.alarm);u:Resume()
for i=1,150 do advance(.1);validate() end
assert(expired==128 and not clock.alarm and not next(clock.sets),expired)
for _,v in ipairs(all) do v:Release() end
local function create(kind,_,row)
 assert(kind=="Cooldown")
 local n=S.New("Cooldown",nil,row)
 function n:SetCooldown(start,duration,rate) self.deadline=start+duration/rate end
 function n:Clear() self.deadline=nil end
 return n
end
api.CreateFrame=create
local cd=C.CooldownOverlay(host,{showTime=false})
cd:SetCooldown(now,10)
local old=cd.rows[1]
assert(old.native and not old.shade)
cd:Release()
local mark=#S.nodes
for i=1,120 do
 local v=C.CooldownOverlay(host,{showTime=false})
 v:SetCooldown(now,20)
 assert(v~=cd and old==v.rows[1] and not cd:Clear() and not old.shade)
 v:Release()
end
assert(#S.nodes-mark==120 and #u._overlayPool==1)
local glow=C.Glow(host,{preset="orbit",shape="bar"})
local layer=glow.layer
local plays=layer.running.plays
local pts=u._glowStore.points
for i=1,64 do
 glow:Update({preset="orbit",shape="bar",blend=i%2==1 and "BLEND" or "ADD",color={.5,i/64,.9,1},level=i})
 assert(layer.running.plays==plays and u._glowStore.points==pts)
end
glow:Release()
assert(not layer.running and #layer.points==0 and pts and pts[1].ox)
print("Native fill, slides, ticker reuse, 128 independent queues, pool isolation and glow repaint passed")
