-- Windows, Lua 5.1. Never included in either game archive.
local stamp=dofile("docs/experiments/counter.lua")
local a=require("alien")
local k=a.load("kernel32")
local times,proc=k.GetProcessTimes,k.GetCurrentProcess
proc:types{ret="pointer",abi="stdcall"}
times:types{ret="int",abi="stdcall","pointer","pointer","pointer","pointer","pointer"}
local handle=proc()
local t1,t2,t3,t4=a.buffer(8),a.buffer(8),a.buffer(8),a.buffer(8)
local function ticks(v) return v:get(5,"uint")*4294967296+v:get(1,"uint") end
local function cpu()
 assert(times(handle,t1,t2,t3,t4)==1)
 return (ticks(t3)+ticks(t4))*.1
end
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local dir=arg[1].."/"
local script=assert(io.open(dir.."StudioKit.toc","rb"))
local chunks={}
for line in script:read("*a"):gmatch("[^\r\n]+") do
 if line:match("%.lua$") then chunks[#chunks+1]=dir..line end
end
script:close()
local ns={}
local function trial(name,n,fn,timed)
 local nodes=#S.nodes
 local init=heap()
 if not timed then collectgarbage("stop") end
 local clock=cpu()
 local t=stamp()
 for i=1,n do fn(i) end
 local elapsed=(stamp()-t)*1e6/n
 local usec=(cpu()-clock)/n
 local diff=collectgarbage("count")-init
 collectgarbage("restart")
 local kept=heap()-init
 print(("%s,%d,%.5f,%s,%s,%s,%d"):format(name,n,elapsed,timed and ("%.5f"):format(usec) or "",
  timed and "" or ("%.4f"):format(diff),timed and "" or ("%.4f"):format(kept),name=="view-cpu" and 0 or #S.nodes-nodes))
end
trial("engine",1,function() dofile("tests/load.lua")("StudioKit",ns,dir.."Libs/LycheeUI/") end)
local function data()
 for i=1,#chunks-1 do assert(loadfile(chunks[i]))("StudioKit",ns) end
end
local function show() assert(loadfile(chunks[#chunks]))("StudioKit",ns) end
trial("data",1,data)
trial("view",1,show)
local f=assert(StudioKitPreview)
local function hover() f.action:Fire("OnEnter");f.action:Fire("OnLeave") end
local function change(i) f:Choose(i%2+1) end
hover();change(1);change(2)
trial("hover",1000,hover)
trial("switch",100,change)
trial("hover-cpu",50000,hover,true)
trial("switch-cpu",2000,change,true)
-- Repeat in the same engine with fresh add-on chunks and contexts. Replace
-- the simulated parent on each run so its children can be collected.
trial("view-cpu",160,function()
 S.Install()
 data();show()
end,true)
