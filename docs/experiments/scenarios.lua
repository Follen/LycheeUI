-- Offline Lua 5.1 only. Run each version in a fresh process.
-- lua docs/experiments/scenarios.lua [directory containing embeds.xml]
assert(not _G.CreateFrame and _VERSION=="Lua 5.1")
-- Optional process-time protocol for measure.ps1. Only the inner loop and
-- its two pipe messages are inside the Windows TotalProcessorTime sample.
local processTime=arg[2]=="--cpu"
local batches={["hover-out"]=8,["styled-hover"]=2,["scroll-pixel"]=25,["scroll-row"]=4,["dirty-items"]=8,
 ["patch-content"]=35,["hide-resume"]=100,["grid-row"]=100,["log-batched"]=45,
 ["recycle-row"]=9,["patch-key"]=50,["meter-change"]=15,["plot-400-in-40"]=6,["plot-patch"]=30}
if processTime then io.stdout:setvbuf("no") end
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local base=heap()
local path=(arg[1] or ".").."/"
local ns={}
local xml=assert(io.open(path.."embeds.xml"))
for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(path..name))("Cost",ns) end
xml:close()
local L=ns.LycheeUI
print("Version",L.versionString,"build",L.version,"module KiB",heap()-base)
local anchor={}
local function cold(label,n,build)
 local before=heap()
 local nodes=#S.nodes
 local t=os.clock()
 for i=1,n do anchor[#anchor+1]=build(i) end
 local ms=(os.clock()-t)*1000
 print(("%-18s n=%d ms=%.2f retained_KiB=%.2f nodes=%d"):format(label,n,ms,heap()-before,#S.nodes-nodes))
end
local function trial(label,n,step,check)
 for i=1,200 do step(i) end
 if processTime then
  local repeatCount=batches[label]
  if not repeatCount then return end
  heap()
  local nodes=#S.nodes
  print("BEGIN",label,n*repeatCount)
  assert(io.read("*l")=="go")
  for j=1,repeatCount do for i=1,n do step(i) end end
  print("END")
  assert(io.read("*l")=="ok")
  if check then check() end
  assert(nodes==#S.nodes,"unbounded widgets in "..label)
  return
 end
 local samples={0,0,0,0,0}
 local nodes=#S.nodes
 local before=heap()
 for j=1,5 do
  local t=os.clock()
  for i=1,n do step(i) end
  samples[j]=math.floor((os.clock()-t)*1000+.5)
  if check then check() end
 end
 local settled=heap()
 collectgarbage("stop")
 local start=collectgarbage("count")
 for i=1,n do step(i) end
 local diff=collectgarbage("count")-start
 collectgarbage("restart")
 local raw=table.concat(samples,",")
 table.sort(samples)
 print(("%-18s n=%d ms=%d rounds=%s paused_KiB=%.3f retained_delta=%.3f nodes_delta=%d"):format(label,n,samples[3],raw,diff,settled-before,#S.nodes-nodes))
 assert(#S.nodes==nodes,"native pool grew after warm-up: "..label)
end
cold("context",25,function() return L:CreateContext() end)
local ctx=L:CreateContext({reducedMotion=true})
local C=ctx.C
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(420,400)
local opt={classes="rounded-md bg-card hover:bg-hover pressed:bg-selected label-content"}
cold("button",100,function() return C.Button(host,"Test",100) end)
cold("styled_button",100,function() return C.Button(host,"Test",100,nil,opt) end)
local b=C.Button(host,"Test",100)
trial("hover-out",5000,function() b:Fire("OnEnter");b:Fire("OnLeave") end)
local styled=C.Button(host,"Test",100,nil,opt)
trial("styled-hover",5000,function() styled:Fire("OnEnter");styled:Fire("OnLeave") end)
trial("styled-press",5000,function()
 styled:Fire("OnEnter");styled:Fire("OnMouseDown");styled:Fire("OnMouseUp");styled:Fire("OnLeave")
end)
local secondary="rounded-md bg-card hover:bg-selected pressed:bg-hover label-subtle"
trial("switch-classes",1000,function(i) C.Classes(styled,i%2==0 and opt.classes or secondary) end)
local ids={}
for i=1,10000 do ids[i]=i end
local paints=0
local function paint(row,key) paints=paints+1;row.value=key end
local list=C.List(host,400,400,40)
list:SetItems(ids,paint)
trial("scroll-pixel",3000,function(i) list:SetPixelOffset(i%28+1,false) end,
 function() assert(list.rows[1].value==1 and list.rows[11].value==11) end)
trial("scroll-row",2000,function(i) list:SetPixelOffset((i%100)*40,false) end,
 function() assert(list.rows[1].value==1 and list.rows[11].value==11) end)
local dirty={[3]=true}
trial("dirty-items",2000,function() list:SetItems(ids,paint,dirty) end)
trial("patch-content",20000,function() assert(list:PatchContent(dirty,paint)==1) end)
local virtual=C.List(host,400,400,40,nil,nil,{recycleRows=true})
virtual:SetItems(ids,paint)
trial("recycle-row",2000,function(i) virtual:SetPixelOffset((i%100)*40,false) end,
 function() assert(virtual.rows[1].value==1 and virtual.rows[11].value==11) end)
if virtual.PatchKey then trial("patch-key",20000,function() assert(virtual:PatchKey(3,paint)==1) end) end
local ring=C.ProgressRing(host)
trial("ring-change",20000,function(i) ring:SetValue(i%101,100) end)
local stick=C.IconStrip(host,5)
local roles={"role-tank","role-healer","role-dps","role-dps","role-dps"}
local vacant={[2]={alpha=.54,desaturated=true}}
trial("party-change",20000,function(i) stick:SetItems(roles,i%2==0 and vacant or nil) end)
local stack=C.StackedBar(host,{"primary","blue","track"})
local values={0,50,50}
trial("stack-change",20000,function(i) values[1]=i%100;stack:SetValues(values) end)
local function hide() ctx:Hide();ctx:Resume() end
trial("hide-resume",5000,hide)
if C.VirtualGrid then
 local grid=C.VirtualGrid(host,{width=400,height=400,columns=1,cellHeight=40,gap=0,render=paint})
 grid:SetCount(#ids)
 trial("grid-pixel",3000,function(i) grid:SetPixelOffset(i%28+1) end)
 trial("grid-row",2000,function(i)
  grid:SetPixelOffset((i%100)*40)
 end,function() assert(grid:GetCell(1).value==1) end)
 local after=#S.nodes
 grid:SetPixelOffset(0);paints=0
 for i=1,1000 do grid:SetPixelOffset(i*40) end
 assert(paints==1000 and #S.nodes==after)
 print("one-row moves",1000,"paints",paints,"cells",#grid.cells)
 grid:Release()
 local meter=C.Meter(host,{width=160,total=100,value=40,threshold=30})
 trial("meter-change",20000,function(i) meter:SetValue(i%80,100,80) end)
 trial("meter-same",20000,function() meter:SetValue(50,100,75) end)
 local heat=C.Heatmap(host,{columns=16,rows=16})
 trial("heatmap-1-of-256",20000,function(i) heat:SetCell(17,(i%100)*.01) end)
 local chart=C.RangePlot(host,{capacity=40})
 local samples={}
 for j=1,400 do samples[j]=(j%100)*.01 end
 trial("plot-400-in-40",1000,function(i) samples[400]=(i%100)*.01;chart:SetValues(samples) end)
 if chart.PatchSamples then
  trial("plot-patch",10000,function(i) samples[400]=(i%100)*.01;chart:PatchSamples(samples,400) end)
 end
 local slot=C.ActionSlot(host)
 trial("slot-change",20000,function(i) slot:SetItem(10+i%2,i%2+2,"1","blue",i%3==0) end)
 local lines={"one","two","three","four","five","six","seven","eight"}
 local log=C.LogView(host,{capacity=64,rowHeight=20,height=200})
 trial("log-batched",2000,function() log:AppendBatch(lines) end)
 log:Release()
end
assert(ctx.Motion:Count()==0 and not ctx.Motion.running)
print("idle",ctx.Motion:Count())
