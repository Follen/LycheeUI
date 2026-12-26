-- Shared ticker under a frame-quantised client. Count real constructor calls,
-- not the cost of emulating the WoW scheduler or renderer.
local stamp=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local path=(arg[1] or ".").."/"
local ns={}
local xml=assert(io.open(path.."embeds.xml"))
for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(path..name))("TimerBench",ns) end
xml:close()
local L=ns.LycheeUI
local function run(name)
 local now,arms,tickers,cancelled,calls,active,expirations=0,0,0,0,0,nil,0
 local function stop(self)
  cancelled=cancelled+1
  if active==self then active=nil end
 end
 local function new(dt,cb,repeatable)
  assert(not active)
  if repeatable then tickers=tickers+1 else arms=arms+1 end
  active={at=now+dt,step=repeatable and dt,callback=cb,Cancel=stop}
  return active
 end
 local api={GetTime=function() return now end,C_Timer={NewTimer=new,NewTicker=function(dt,cb) return new(dt,cb,true) end}}
 local ui=L:CreateContext({clientAPI=api})
 local bars={}
 local function loop(i,d)
  local b=ui.C.TimerRing(UIParent,{native=false})
  local spec={duration=d}
  spec.onExpire=function() expirations=expirations+1;b:Start(spec) end
  bars[i]=b;b:Start(spec)
 end
 if name=="rings" then loop(1,3);loop(2,4)
 else
  bars[1]=ui.C.TimerBar(UIParent,{native=false,precision=2})
  bars[1]:Start({duration=180,onExpire=function()expirations=expirations+1 end})
 end
 local pre=heap();collectgarbage("stop")
 local mem=collectgarbage("count")
 local started=stamp()
 for frame=1,10800 do
  now=frame/60
  local fire=active
  if fire and fire.at<=now+1e-7 then
   calls=calls+1
   if fire.step then fire.at=now+fire.step else active=nil end
   fire.callback(fire)
  end
 end
 local elapsed=(stamp()-started)*1000
 local gross=collectgarbage("count")-mem
 collectgarbage("restart")
 local delta=heap()-pre
 ui:Hide();assert(not active)
 print(("%d,%s,%.4f,%d,%d,%d,%d,%d,%.4f,%.4f"):format(L.version,name,elapsed,arms,tickers,cancelled,calls,expirations,gross,delta))
 assert(expirations==(name=="rings" and 105 or 1),"lost expiration")
end
run("rings");run("precision")
