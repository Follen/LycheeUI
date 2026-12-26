local stamp=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local root=(arg[1] or ".").."/"
local ns={}
local xml=assert(io.open(root.."embeds.xml"))
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(root..file))("Burst",ns) end
xml:close()
local ui=ns.LycheeUI:CreateContext({reducedMotion=true})
local host=CreateFrame("Frame",nil,UIParent)
host:SetSize(620,380)
local bars,slots,keys={},{},{}
for i=1,40 do bars[i]=ui.C.Meter(host,{width=160,total=100}) end
for i=1,80 do slots[i]=ui.C.ActionSlot(host);slots[i]:SetItem(1000+i,2) end
for i=1,120 do keys[i]={} end
local observed=0
local function write(target,a,b,c) observed=observed+a end
local function meter(target,a,b,c) target:SetValue(a,b,c) end
local function count(target,a) target:SetCount(a) end
local function trial(label,n,fn)
 for i=1,60 do fn(i) end
 local size=heap()
 local t=stamp()
 for i=1,n do fn(i) end
 local elapsed=stamp()-t
 local diff=collectgarbage("count")-size
 local live=heap()-size
 print(("%s,%d,%.4f,%.4f,%.4f"):format(label,n,elapsed*1e6/n,diff,live))
end
local function enqueue(i)
 for j=1,120 do ui:QueueUpdate(keys[j],write,i,100,6) end
end
local function assign(i,q)
 for j=1,40 do
  local v=(i+j*13)%80+5
  if q then ui:QueueUpdate(bars[j],meter,v,100,v+10) else bars[j]:SetValue(v,100,v+10) end
 end
 for j=1,80 do
  local v=(i+j*23)%9+2
  if q then ui:QueueUpdate(slots[j],count,v) else slots[j]:SetCount(v) end
 end
end
trial("empty",1800,function(i) enqueue(i);assert(ui:FlushUpdates()==120) end)
trial("replace",1800,function(i) enqueue(i);enqueue(i);enqueue(i);assert(ui:FlushUpdates()==120) end)
trial("bars",1800,function(i)
 for j=1,40 do local v=(i+j*13)%80+5;bars[j]:SetValue(v,100,v+10) end
end)
trial("slots",1800,function(i)
 for j=1,80 do slots[j]:SetCount((i+j*23)%9+2) end
end)
trial("direct",1800,function(i) assign(i,false) end)
trial("burst",1800,function(i)
 for r=1,3 do assign(3*i+r,true) end
 assert(ui:FlushUpdates()==120)
end)
