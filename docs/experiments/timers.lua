local timestamp=dofile("docs/experiments/counter.lua")
assert(_VERSION=="Lua 5.1")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local base=heap()
local path=(arg[1] or ".").."/"
local ns={}
local xml=assert(io.open(path.."embeds.xml"))
for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(path..name))("Cost",ns) end
xml:close()
local L=ns.LycheeUI

local now,alarm,arms=100,nil,0
local function cancel() alarm=nil end
local t={Cancel=cancel}
local function new(delay,fn)
 arms=arms+1
 t.fn,t.at=fn,now+delay;alarm=t
 return t
end
local ui=L:CreateContext({clientAPI={GetTime=function() return now end,C_Timer={NewTimer=new}}})
local events=ui:CreateTimerSet()
local stack=ui.C.TimerStack(UIParent,{capacity=10,timers=events,width=380})
local axis=ui.C.EventTimeline(UIParent,{timers=events,width=750,height=220,lanes=4})
local paints,sorts=0,0
local paint,sort=stack.Paint,table.sort
stack.Paint=function(...) paints=paints+1;return paint(...) end
table.sort=function(...) sorts=sorts+1;return sort(...) end
local specs={}
for i=1,100 do specs[i]={duration=90+i*.11,name=tostring(i),icon=135846} end
local function reset(set)
 set:Clear()
 for i=1,100 do set:Start(i,specs[i]) end
end
local function refill()
 if events.Batch then events:Batch(reset) else reset(events) end
end
local function wake()
 assert(alarm)
 now=t.at;alarm=nil
 t.fn(t)
end
local function measure(name,n,fn)
 paints,sorts,arms=0,0,0
 local frames=#S.nodes
 local pre=heap()
 collectgarbage("stop")
 local tick=timestamp()
 local start=collectgarbage("count")
 for i=1,n do fn() end
 local gross=collectgarbage("count")-start
 local ms=(timestamp()-tick)*1000
 collectgarbage("restart")
 print(("%s,%d,%.4f,%.4f,%.4f,%d,%d,%d,%d"):format(name,n,ms,gross,heap()-pre,arms,paints,sorts,#S.nodes-frames))
end
refill()
measure("refill",80,refill)
measure("steady",300,wake)
assert(stack.count==10 and stack.rows[1].id==1)
ui:Hide()
assert(not alarm)
measure("hidden",80,refill)
ui:Resume()
while alarm do wake() end
assert(stack.count==0 and axis.count==0)
