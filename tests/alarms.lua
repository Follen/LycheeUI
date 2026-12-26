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
local ui=L:CreateContext({reducedMotion=true})
local C,T=ui.C,ui.Theme
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,300)

local now,live,arms=0,nil,0
local function cancel(a)
 assert(a==live)
 live=nil
end
local function timer(delay,notify)
 assert(not live)
 arms=arms+1
 live={due=now+delay,notify=notify,Cancel=cancel}
 return live
end
local function fire()
 local fired=assert(live)
 live=nil;now=fired.due;fired.notify(fired)
end
local context=L:CreateContext({clientAPI={C_Timer={NewTimer=timer},GetTime=function() return now end}})
local q=context.C.NotificationQueue(parent,{duration=6})
local q2=context.C.NotificationQueue(parent,{duration=3})
q:Push("One","a");local old=live
q:Push("Two","b");q2:Push("Short")
assert(live.due==3 and arms==2 and context.Motion:Count()==0)
old.notify(old);assert(q:Count()==2 and live.due==3)
now=1;q2.notice.mouseOver=true;q2.notice:Fire("OnEnter")
assert(live.due==6 and q2.items[1].remaining==2)
now=4;q2.notice.mouseOver=false;q2.notice:Fire("OnLeave")
assert(live.due==6)
fire();assert(q:Count()==1 and q2:Count()==0 and live.due==12)
now=7;q:Push("Reset","b",9)
assert(live.due==16)
now=9;context:Hide();assert(not live and q.items[1].remaining==7)
now=14;context:Resume();assert(live.due==21)
now=15;q:Hide();assert(not live)
now=20;q:Show();assert(live.due==26)
q:Push("Pinned","b",0);assert(not live and q:Count()==1)
q2:Push("Timed");q:Release();q2:Release();assert(not live)
local broken=L:CreateContext({clientAPI={GetTime=function()return now end,C_Timer={NewTimer=function() error("missing") end}}})
local tmp=broken.C.NotificationQueue(parent,{duration=1})
tmp:Push("Fallback");assert(broken.Motion:Count()==1)
broken.Motion:Tick(1.1);assert(tmp:Count()==0 and broken.Motion:Count()==0)
local timers=context:CreateTimerSet()
local view=context.C.TimerIcon(parent,{timers=timers,id="t",showTime=false})
local first
timers:Start("t",{duration=6})
first=assert(live).notify
for i=1,2000 do
 local prev=live
 timers:Start("t",{duration=6+i*.01})
 assert(live.notify==first and live~=prev)
 prev.notify(prev)
 assert(live and live~=prev)
end
timers:Cancel("t")
assert(not live)
print("One notification alarm, paused queue and 2000 reschedules with one callback passed")

local fired
local bar=context.C.TimerBar(parent,{precision=1,animate=false})
bar:Start({duration=.3})
fired=live;live=nil;now=fired.due-5e-7;fired.notify(fired)
assert(bar.rows[1].units==2 and live.due-now>.099)
bar:Cancel()
local team=context:CreateTimerSet()
local animated=context.C.TimerBar(parent,{id=1,timers=team,width=300,precision=0,animate=true})
local stack=context.C.TimerStack(parent,{timers=team,animate=false,precision=0,maxRows=8})
for i=1,8 do team:Start(i,{duration=8+i}) end
local paint,total=stack.Paint,0
stack.Paint=function(...) total=total+1;return paint(...) end
local start=now
while live and live.due<start+1.001 do fire() end
assert(total==1,"static stack wakes: "..total)
team:Pause(1);assert(total==2)
team:Clear()
bar:Start({duration=2})
local draw=bar.Paint
bar.Paint=function() error("deliberate paint failure") end
local ok,msg=pcall(fire)
assert(not ok and tostring(msg):find("deliberate") and not context._timerClock.busy)
bar.Paint=draw
bar:Start({duration=4})
assert(live and bar.rows[1].units==40)
bar:Cancel()
local messages=context.C.NotificationQueue(parent,{duration=3})
messages:Push("A");messages:Push("B")
local message=messages.notice.SetMessage
messages.notice.SetMessage=function() error("deliberate notification failure") end
ok,msg=pcall(fire)
assert(not ok and tostring(msg):find("deliberate") and not context._noticeClock.firing)
messages.notice.SetMessage=message
messages:Clear();messages:Push("Last")
assert(live);fire();assert(messages:Count()==0 and not live)
local one=C.Button(parent,"Open")
local two=C.Button(parent,"Next")
local p=C.Popover(one,{onClose=function() two:Disable() end})
local other=C.Popover(two)
assert(p:Open() and not other:Open() and not other:IsShown())
print("Timer paint isolation, early wake, per-view deadlines, notification and popover recovery passed")
