local now,hz=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local path=(arg[1] or ".").."/"
local natural=arg[3]=="natural"
local lifecycle=natural or arg[3]=="lifecycle"
if lifecycle then io.stdout:setvbuf("no") end
local initial=lifecycle and (natural and collectgarbage("count") or heap())
local started=now()
local function checkpoint(name)
 local elapsed=(now()-started)*1000
 local sampled=collectgarbage("count")-initial
 if natural then
  print(("%s,%.4f,%.4f,,%d"):format(name,elapsed,sampled,#S.nodes))
 else
  local kept=heap()-initial
  print(("%s,%.4f,%.4f,%.4f,%d"):format(name,elapsed,sampled,kept,#S.nodes))
 end
 started=now()
end
local ns={}
local xml=assert(io.open(path.."embeds.xml"))
for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(path..name))("FrameCost",ns) end
xml:close()
local lib=ns.LycheeUI
if lifecycle then checkpoint("load") end
local steps=3600
local ui=lib:CreateContext({reducedMotion=true})
local host=CreateFrame("Frame",nil,UIParent)
host:SetSize(820,520)
local bars,slots,labels={}, {},{}
for i=1,40 do
 bars[i]=ui.C.Meter(host,{width=160,total=100})
 for j=i*2-1,i*2 do
  local slot=ui.C.ActionSlot(host)
  slot:SetItem(1000+j,2)
  slots[j]=slot
 end
end
local ids={}
for i=1,10000 do ids[i]=i;labels[i]="Unit "..i end
local paints=0
local function render(row,id) ui:SetText(row.title,labels[id]);paints=paints+1 end
local list=ui.C.List(host,400,400,40,nil,nil,{recycleRows=true})
list:SetItems(ids,render)
local contexts,buttons={},{}
for i=1,8 do
 local ctx=lib:CreateContext()
 contexts[i]=ctx
 buttons[i]=ctx.C.Button(host,"Button",114,nil,{classes="rounded-md bg-card hover:bg-hover label-content"})
end
local function write(key,value,other,third) key:SetValue(value,other,third) end
local function count(key,value) key:SetCount(value) end
local function input(t,batch)
 for j=1,40 do
  local v=(t+j*13)%80+5
  if batch then ui:QueueUpdate(bars[j],write,v,100,v+10) else bars[j]:SetValue(v,100,v+10) end
 end
 for j=1,80 do
  local value=(t+j*23)%9+2
  if batch then ui:QueueUpdate(slots[j],count,value)
  elseif slots[j].SetCount then slots[j]:SetCount(value) else slots[j]:SetItem(1000+j,value) end
 end
end
local function step(i,party,scroll,multi,burst)
 local active=false
 if party and i%6==0 then
  active=true
  local tick=i/6
  if burst then
   local batch=ui.QueueUpdate~=nil
   for r=1,3 do input(3*tick+r,batch) end
   if batch then assert(ui:FlushUpdates()==120) end
  else input(tick,false) end
 end
 if scroll then
  active=true
  list:SetPixelOffset((i%3600)*5,false)
 end
 if multi then
  for j=1,#contexts do
   if i%30==0 then
    buttons[j]:Fire(i%60==0 and "OnEnter" or "OnLeave")
    active=true
   end
   local m=contexts[j].Motion
   if m.running then m:Tick(1/60);active=true end
  end
 end
 return active
end
local function quantile(t,n,p) return t[math.ceil(n*p)] end
if lifecycle then
 checkpoint("open")
 for i=1,steps do step(i,true,true,true,true) end
 checkpoint("mixed")
 local nodes=#S.nodes
 for r=1,2 do
  for i=1,steps do step(i,true,true,true,true) end
 end
 checkpoint("repeat")
 assert(nodes==#S.nodes)
 for i=1,#contexts do contexts[i]:Hide();assert(not contexts[i].Motion.running) end
 ui:Hide()
 checkpoint("hide")
 return
end
local all,live={},{}
for i=1,steps do all[i],live[i]=0,0 end
local function run(label,round,party,scroll,multi,burst)
 for i=1,360 do step(i,party,scroll,multi,burst) end
 if scroll then list:SetPixelOffset(0,false) end
 local n,miss=0,0
 local nodes=#S.nodes
 paints=0
 heap()
 for i=1,steps do
  local start=now()
  local active=step(i,party,scroll,multi,burst)
  local dt=(now()-start)*1000
  all[i]=dt
  if active then n=n+1;live[n]=dt end
  if dt>1000/60 then miss=miss+1 end
 end
 local painted=paints
 local before=heap()
 collectgarbage("stop")
 for i=1,steps do step(i,party,scroll,multi,burst) end
 local allocated=collectgarbage("count")-before
 collectgarbage("restart")
 local retained=heap()-before
 assert(n>0 and nodes==#S.nodes,label)
 for i=n+1,steps do live[i]=nil end
 table.sort(all);table.sort(live)
 print(("%d,%s,%d,%d,%d,%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%d,%d,%.4f,%.4f"):format(
 lib.version,label,round,hz,steps,n,quantile(all,steps,.95),quantile(all,steps,.99),
 quantile(live,n,.50),quantile(live,n,.95),quantile(live,n,.99),live[n],miss,painted,allocated,retained))
 for i=n+1,steps do live[i]=0 end
end
print("build,scenario,round,clock_hz,frames,active,all_p95_ms,all_p99_ms,active_p50_ms,active_p95_ms,active_p99_ms,max_ms,over_16ms,paints,gc_paused_KiB,post_gc_KiB")
for r=1,tonumber(arg[2]) or 3 do
 run("party",r,true)
 run("scroll",r,false,true)
 run("windows",r,false,false,true)
 run("together",r,true,true,true)
 run("burst",r,true,true,true,true)
end
for i=1,#contexts do contexts[i]:Hide();assert(not contexts[i].Motion.running) end
ui:Hide()
