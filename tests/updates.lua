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

local errors=0
ui.options.onUpdateError=function(message,key) errors=errors+1;assert(key=="bad") end
local seen={}
local function apply(key,a,b,c)
 seen[#seen+1]=key
 assert(c==nil or c==key)
 seen[key]=a
end
local function driver() return ui.layoutScheduler.driver:GetScript("OnUpdate") end
assert(ui:FlushUpdates()==0 and ui.layoutScheduler==nil)
assert(not pcall(ui.QueueUpdate,ui,nil,apply))
assert(not pcall(ui.QueueUpdate,ui,"x",nil))
assert(ui:QueueUpdate("a",apply,1) and ui:QueueUpdate("b",apply,2))
assert(not ui:QueueUpdate("a",apply,3,0,"a"))
local frame=ui.layoutScheduler.driver
driver()(frame,.016)
assert(seen[1]=="a" and seen[2]=="b" and seen.a==3 and seen.b==2 and not driver())
local function reentrant(key)
 assert(ui:FlushUpdates()==0)
 assert(ui:CancelUpdate("other"))
 assert(not ui:CancelUpdate("missing"))
 ui:QueueUpdate(key,apply,77)
 ui:QueueUpdate("new",apply,13)
end
ui:QueueUpdate("c",reentrant)
ui:QueueUpdate("d",apply,4)
ui:QueueUpdate("other",apply,5)
assert(ui:FlushUpdates()==2 and seen.c==nil and not seen.other and seen.d==4)
assert(driver() and ui:FlushUpdates()==2 and seen.c==77 and seen.new==13 and not driver())
ui:QueueUpdate("bad",function() error("display") end)
ui:QueueUpdate("ok",apply,90)
local success,message=ui:FlushLayouts()
assert(not success and message:find("display") and errors==1 and seen.ok==90 and not driver())
ui:QueueUpdate("x",apply,6)
ui:Hide()
assert(ui:FlushUpdates()==0 and not driver())
ui:QueueUpdate("x",apply,7)
ui:QueueUpdate("y",apply,8)
assert(not driver())
ui:Resume();assert(driver() and ui:FlushUpdates()==2 and seen.x==7 and seen.y==8 and not driver())
ui:QueueUpdate("hide",function() ui:Hide() end)
ui:QueueUpdate("z",apply,9)
assert(ui:FlushUpdates()==1 and seen.z==nil and not driver())
ui:Resume();assert(ui:FlushUpdates()==1 and not driver() and seen.z==9)
for i=1,1000 do ui:QueueUpdate(i,apply,{}) end
ui:ClearUpdates()
local batch=ui.layoutScheduler
assert(not driver() and not next(batch.updates) and not batch.oversize)
assert(not next(batch.records))
-- A retained pending item must not let cancellation holes grow forever.
ui:QueueUpdate("keep",apply,42)
for i=1,4096 do ui:QueueUpdate(i,apply,i);assert(ui:CancelUpdate(i)) end
assert(batch.tail<=256*5 and ui:FlushUpdates()==1 and seen.keep==42)
ui:QueueUpdate(false,function(key)
 assert(key==false)
 ui:ClearUpdates()
 ui:QueueUpdate(false,apply,101)
end)
ui:QueueUpdate("discard",apply,5)
assert(ui:FlushUpdates()==1 and not seen.discard and ui:FlushUpdates()==1 and seen[false]==101)
local calls=0
local function paint(key,value,flag,x) assert(value==x and flag==false);calls=calls+1 end
local function burst()
 for k=1,120 do
  ui:QueueUpdate(k,paint,5,true,0)
  ui:QueueUpdate(k,paint,k,false,k)
 end
 assert(ui:FlushUpdates()==120)
end
for i=1,10 do burst() end
collectgarbage("collect");collectgarbage("stop")
local before=collectgarbage("count")
for i=1,100 do burst() end
local delta=collectgarbage("count")-before;collectgarbage("restart")
assert(calls==13200 and not driver() and delta<2,delta)
print("Queued updates passed, FIFO, replacement, cancellation, hidden, error, bounded reuse. 24k writes KiB",delta)
