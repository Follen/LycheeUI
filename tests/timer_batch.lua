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
local wakes,arms=0,0
local trigger
local api={GetTime=function() return S.preciseNow end}
api.C_Timer={NewTimer=function(delay,notify)
 assert(not trigger)
 local handle={time=S.preciseNow+delay,callback=notify}
 function handle:Cancel() if trigger==self then trigger=nil end end
 trigger=handle;arms=arms+1
 return handle
end}
local owner=L:CreateContext({clientAPI=api})
local set=owner:CreateTimerSet()
local stack=owner.C.TimerStack(parent,{timers=set,capacity=8})
local single=owner.C.TimerBar(parent)
local paints,sorts=0,0
local p,sort=stack.Paint,table.sort
stack.Paint=function(...) paints=paints+1;return p(...) end
table.sort=function(...) sorts=sorts+1;return sort(...) end
local function batch(items,count)
 local once={}
 for i=1,count do
  items:Start(i,{name=i,duration=20+i/10,onExpire=function(id)
   assert(not once[id]);once[id]=true;wakes=wakes+1
  end})
 end
 return count
end
local count=owner:BatchTimers(function(context)
 assert(context==owner)
 single:Start({duration=50})
 local n=set:Batch(batch,100)
 assert(paints==0 and sorts==0 and stack.count==0 and arms==0)
 return n
end)
assert(count==100 and paints==1 and sorts==1 and arms==1)
local function advance()
 assert(trigger)
 local nextTimer=trigger
 S.preciseNow=trigger.time
 trigger=nil
 nextTimer.callback(nextTimer)
end
for i=1,100 do advance() end
assert(sorts==1 and paints>1 and stack.count==8 and wakes==0)
local wrong=trigger
local ok,err=pcall(set.Batch,set,function(t)
 t:Pause(1)
 t:Sync(2,.001)
 error("interrupted")
end)
assert(not ok and err:find("interrupted") and not set.clock.depth)
assert(stack.rows[1].id==2 and trigger)
assert(trigger~=wrong)
wrong.callback(wrong)
set:Resume(1)
local guard=0
while trigger do advance();guard=guard+1;assert(guard<5000) end
assert(wakes==100 and set.pooled==100)
local held=set.free
set:Start("fresh",{duration=10})
assert(set.events.fresh==held and not held.onExpire and not held.held)
set:Batch(function(t)
 t:Clear()
 for i=1,500 do t:Start(i,{duration=45}) end
end)
assert(stack.count==8)
set:Clear()
assert(set.pooled==128 and not trigger)
local dangling=set.free
while dangling do
 assert(not dangling.owner and not dangling.id and not dangling.label and not dangling.onExpire and not dangling.icon)
 dangling=dangling.link
end
local replaced=0
local function rearm(ignored,t)
 replaced=replaced+1
 t:Batch(function(items)
  items:Clear()
  items:Start("replacement",{duration=.5,onExpire=function() replaced=replaced+1 end})
 end)
end
set:Batch(function(t)
 t:Start("first",{duration=.2,onExpire=rearm})
 t:Start("second",{duration=.2,onExpire=rearm})
end)
local untilTime=S.preciseNow+.3
while trigger and trigger.time<=untilTime do advance() end
assert(replaced==1 and set:Remaining("replacement")>0)
while trigger do advance() end
assert(replaced==2)
local weak=setmetatable({},{__mode="v"})
do
 local memory={}
 weak[1]=memory
 set:Start("a",{duration=90,onExpire=function() return memory end})
 set:Start("a",{duration=80})
 set:Clear()
end
collectgarbage();collectgarbage();assert(not weak[1])
assert(not trigger)
print("timer batches: one sort, shared time, no steady-state sorts, callback replacement, bounded free list OK")
