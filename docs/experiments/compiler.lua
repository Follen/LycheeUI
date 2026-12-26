local scenario,mode,task=arg[1],arg[2],arg[3] or "heap"
local dir="dist/compile-experiment/"..scenario.."/"..mode.."/StyleBench/"
local stamp=task=="first" and dofile("docs/experiments/counter.lua")
local S=dofile("tests/stubs.lua");S.Install()
local N=getmetatable(UIParent)
function N:SetVertexColor(r,g,b,a)
 local v=self.vertex or {}
 v[1],v[2],v[3],v[4]=r,g,b,a or 1;self.vertex=v;self.alpha=a or 1
end
function N:SetTextColor(r,g,b,a)
 local v=self.color or {}
 v[1],v[2],v[3],v[4]=r,g,b,a;self.color=v
end
local function read(path)
 local f=assert(io.open(dir..path,"rb"));local s=f:read("*a");f:close()
 return s:gsub("\\","/")
end
local function code(path,ns) assert(loadfile(dir..path))("StyleBench",ns) end
local paths={}
for line in read("StyleBench.toc"):gmatch("[^\n\r]+") do
 if line:match("%.xml$") then
  local root=line:match("^(.*/)")
  for path in read(line):gmatch('<Script file="([^"]+)"') do paths[#paths+1]=root..path end
 elseif line:match("%.lua$") then paths[#paths+1]=line end
end
local function start(stats)
 _G.LycheeUI2=nil
 local ns={stats=stats}
 for i=1,#paths do code(paths[i],ns) end
 return ns
end
local function heap()
 collectgarbage("collect");collectgarbage("collect")
 return collectgarbage("count")
end
local function bind(ns)
 local buttons,rows,C=ns.buttons,ns.rows,ns.ui.C
 local idx=0
 local function cycle()
  idx=idx%#rows+1
  local b=buttons[idx]
  b:Fire("OnEnter");b:Fire("OnLeave")
 end
 local function reuse()
  idx=idx%#rows+1
  C.Classes(buttons[1],rows[idx].classes)
 end
 return cycle,reuse
end
local function verify(ns)
 local n=scenario=="tiny" and 3 or scenario=="medium" and 32 or scenario=="repeat" and 8 or 240
 assert(#ns.rows==(n==3 and 6 or n==32 and 64 or 240))
 for i=1,#ns.rows do
  local button=ns.buttons[i]
  assert(button:GetWidth()==96+(i-1)%n and button:GetHeight()==32)
  assert(button.fill.color==ns.ui.Theme.surfaceLow)
 end
 local stats=ns.ui:GetStyleStats()
 if not stats then return end
 if mode=="static" then assert(stats.parsed==0 and stats.compiled>=#ns.rows)
 else assert(stats.compiled==0 and stats.parsed>=n) end
 print("counters",stats.parsed,stats.cached,stats.compiled)
end
local function space(label,step,n)
 local old=heap()
 local nodes=#S.nodes
 collectgarbage("stop")
 local before=collectgarbage("count")
 for i=1,n do step(i) end
 local gross=collectgarbage("count")-before
 collectgarbage("restart")
 print("heap",label,n,gross,heap()-old,#S.nodes-nodes)
end
if task=="first" then
 heap()
 local before=stamp()
 local ns=start()
 local ready=stamp()
 ns.Open()
 local shown=stamp()
 verify(ns)
 print(("%.5f,%.5f,%.5f"):format(1000*(ready-before),1000*(shown-ready),1000*(shown-before)))
 return
end
if task=="heap" then
 local ns
 space("load",function() ns=start() end,1)
 space("open",ns.Open,1)
 verify(ns)
 local cycle,reuse=bind(ns)
 for i=1,500 do cycle() end
 space("hover",cycle,3000)
 for i=1,500 do reuse() end
 space("rebind",reuse,600)
 ns=start(true);ns.Open();verify(ns)
 return
end
local processTime=task=="cpu"
io.stdout:setvbuf("no")
local function trial(name,count,step)
 heap()
 print("BEGIN",name,count)
 if processTime then assert(io.read("*l")=="go") end
 local time=os.clock()
 for i=1,count do step(i) end
 local used=os.clock()-time
 print("END")
 if processTime then assert(io.read("*l")=="ok")
 else print("wall",name,math.floor(used*1000000/count+.5)) end
end
local prepared={}
local firsts=scenario=="tiny" and 320 or scenario=="medium" and 48 or 12
local current=start()
current.Open()
verify(current)
if mode=="static" then
 trial("register",scenario=="unique" and 240 or 3000,function() code("Generated/Styles.lua",current) end)
end
trial("load",24,function() current=start() end)
for i=1,firsts do
 local ns={LycheeUI=current.LycheeUI}
 -- Register each sheet before constructing its own context. Otherwise only
 -- the first window pays for expansion of the shared scalar template.
 if mode=="static" then code("Generated/Styles.lua",ns) end
 code("Main.lua",ns)
 prepared[i]=ns
end
trial("open",firsts,function(i) prepared[i].Open() end)
for i=1,firsts do verify(prepared[i]) end
current=prepared[1]
local cycle,reuse=bind(current)
for i=1,600 do cycle() end
local nodes=#S.nodes
trial("hover",12000,cycle)
trial("rebind",12000,reuse)
assert(#S.nodes==nodes)
