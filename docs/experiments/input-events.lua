-- Windows + Lua 5.1 + Alien. Compare two real embedded trees in one process.
-- All inputs are public, prebuilt strings. Timed loops exclude GC and setup.
local base,patch=arg[1] or "dist/before-20104/LycheeUI",arg[2] or "."
local rounds,scale=tonumber(arg[3]) or 9,tonumber(arg[4]) or 1
local wall=dofile("docs/experiments/counter.lua")
local a=require("alien")
local kernel=a.load("kernel32")
local times,proc=kernel.GetProcessTimes,kernel.GetCurrentProcess
proc:types{ret="pointer",abi="stdcall"}
times:types{ret="int",abi="stdcall","pointer","pointer","pointer","pointer","pointer"}
local handle=proc()
local t1,t2,t3,t4=a.buffer(8),a.buffer(8),a.buffer(8),a.buffer(8)
local function ticks(v) return v:get(5,"uint")*4294967296+v:get(1,"uint") end
local function cpu()
 assert(times(handle,t1,t2,t3,t4)==1)
 return (ticks(t3)+ticks(t4))*.1
end
local function fixture(dir,version)
 local env=setmetatable({},{__index=_G})
 env._G=env
 function env.loadfile(path) return setfenv(assert(loadfile(path)),env) end
 function env.dofile(path) return env.loadfile(path)() end
 local s=env.dofile("tests/stubs.lua");s.Install()
 local L=env.dofile("tests/load.lua")("Inputs",{},dir.."/")
 assert(L.version==version)
 local ui=L:CreateContext({reducedMotion=true})
 local function create(onChange) return ui.C.SearchBox(env.UIParent,200,"Search",onChange) end
 local count=0
 local function notify() count=count+1 end
 local f=create(notify)
 local box=f.box
 local function step(i) box:UserType(i%2==0 and "blue" or "green") end
 local function set(i) f:SetValue(i%2==0 and "blue" or "green") end
 local function raw(i) box:SetText(i%2==0 and "blue" or "green") end
 local function repeatValue() f:SetValue("blue") end
 local function reset() box:UserType("red");f.clear:Fire("OnClick") end
 local label=ui.C.Text(env.UIParent,"blue")
 local function updateLabel(i) ui:SetText(label,i%2==0 and "blue" or "green") end
 local function sameLabel() ui:SetText(label,"blue") end
 local function createBound() return create(notify) end
 local function createPlain() return ui.C.Edit(env.UIParent,200) end
 local picker=ui.C.ColorPicker(env.UIParent,{mode="channels",value={0,1,0}})
 local red,blue={1,0,0},{0,0,1}
 local function color(i) picker:SetValue(i%2==0 and red or blue) end
 local edit=ui.C.ValidatedInput(env.UIParent,{live=true,placeholder="name",validate=function(text) return #text<2 and "short" or nil end})
 local function validation(i) edit.box:UserType(i%2==0 and "blue" or "green") end
 local function revert(i) edit:SetValue(i%2==0 and "blue" or "green") end
 return {typing=step,prefill=set,raw=raw,same=repeatValue,clear=reset,color=color,validation=validation,reset=revert,
  label=updateLabel,labelSame=sameLabel,mount=create,mountBound=createBound,mountPlain=createPlain,
  nodes=s.nodes,version=version,calls=function() return count end}
end
local before,after=fixture(base,20104),fixture(patch,20105)
local function run(fn,n) for i=1,n do fn(i) end end
local function heap() collectgarbage("collect");collectgarbage("collect");return collectgarbage("count") end
local function trial(x,key,round,n)
 local fn=x[key]
 run(fn,200)
 local nodes,calls=#x.nodes,x.calls()
 local start=heap()
 collectgarbage("stop")
 local cpuStart=cpu()
 local begin=wall()
 run(fn,n)
 local usec=(wall()-begin)*1e6/n
 local process=(cpu()-cpuStart)/n
 local delta=collectgarbage("count")-start
 collectgarbage("restart")
 local kept=heap()-start
 local created=#x.nodes-nodes
 local callbacks=x.calls()-calls
 assert(created==0)
 assert(callbacks==((key=="clear" and 2 or (key=="typing" or key=="raw") and 1 or 0)*n))
 print(("%s,%d,%d,%d,%.6f,%.6f,%.3f,%.3f,%d,%d"):format(key,x.version,round,n,usec,process,delta,kept,created,callbacks))
end
print("case,build,round,n,wall_us,cpu_us,growth_KiB,retained_KiB,nodes,callbacks")
for _,row in ipairs({{"typing",160000},{"prefill",160000},{"same",800000},{"raw",160000},{"clear",50000},
 {"validation",160000},{"reset",160000},{"color",24000},{"label",300000},{"labelSame",800000}}) do
 local n=2*math.max(100,math.floor(row[2]*scale/2))
 for r=1,rounds do
  local first=r%2==1 and before or after
  trial(first,row[1],r,n)
  trial(first==before and after or before,row[1],r,n)
 end
end
local function mount(x,key)
 local n=128
 local count=#x.nodes
 local init=heap()
 local start=wall()
 for i=1,n do x[key]() end
 local elapsed=(wall()-start)*1e6/n
 local size=heap()-init
 print(("%s,%d,1,%d,%.6f,,,%.3f,%d,0"):format(key,x.version,n,elapsed,size,#x.nodes-count))
end
for _,key in ipairs({"mount","mountBound","mountPlain"}) do
 for _,x in ipairs({before,after}) do mount(x,key) end
end
