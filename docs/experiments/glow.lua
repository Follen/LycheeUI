local timestamp=dofile("docs/experiments/counter.lua")
assert(not _G.CreateFrame and _VERSION=="Lua 5.1")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
dofile("tests/fixtures/animation.lua")(S)
function N:ClearAllPoints() self.points[1]=nil end
function N:SetAllPoints(parent) self.allPoints=parent end
local ns={}
local path=(arg[1] or ".").."/"
local xml=assert(io.open(path.."embeds.xml"))
local before=heap()
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 if arg[3]~="lean" or not file:match("Glow.lua$") and not file:match("Timers.lua$") and not file:match("Overlays.lua$") and not file:match("Settings.lua$") and not file:match("ColorWheel.lua$") and not file:match("Badges.lua$") then
  assert(loadfile(path..file))("Bench",ns)
 end
end
xml:close()
local loaded=heap()-before
local ui=ns.LycheeUI:CreateContext()
local real=tonumber(arg[2]) or 0
local gallery={}
assert(loadfile("examples/LycheeGallery/Bench.lua"))("Bench",gallery)
gallery.BeginStress(ui)
local run=gallery.Stress
local function drivers()
 local n=0
 for i=1,#S.nodes do if S.nodes[i].scripts.OnUpdate then n=n+1 end end
 return n
end
local function sample(action,times,fn)
 local n=#S.nodes
 local groups,channels=#S.groups,#S.channels
 local before=heap()
 collectgarbage("stop")
 local stamp=timestamp()
 local start=collectgarbage("count")
 for i=1,times do fn(i) end
 local gross=collectgarbage("count")-start
 local ms=1000*(timestamp()-stamp)
 collectgarbage("restart")
 local retained=heap()-before
 local textures,frames=0,0
 for i=n+1,#S.nodes do
  if S.nodes[i]._objectType=="Texture" then textures=textures+1 else frames=frames+1 end
 end
 print(("%s,%d,%d,%.5f,%.4f,%.4f,%d,%d,%d,%d,%d,%.4f"):format(action,real,times,ms,gross,retained,
  frames,textures,#S.groups-groups,#S.channels-channels,drivers(),loaded))
 assert(drivers()==0)
end
sample(arg[3]=="lean" and "lean" or "cold",1,function() if real>0 then run("mount",real) end end)
assert(drivers()==0)
if real==0 then return end
local batch=math.ceil(60000/real)
sample("unchanged",batch,function() run("update",real) end)
for i=1,5 do run("update",real,i) end
sample("switch",math.ceil(12000/real),function(i) run("update",real,i) end)
sample("stop-play",math.ceil(15000/real),function() run("stop",real);run("play",real) end)
sample("hide-resume",math.ceil(10000/real),function() ui:Hide();ui:Resume() end)
sample("release",1,function() run("release") end)
sample("rebind",1,function() run("mount",real) end)
sample("recycle",math.ceil(5000/real),function() run("release");run("mount",real) end)
run("release")
