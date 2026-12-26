-- Offline only. Share the clock and CPU with short alternating blocks while
-- giving the two libraries independent Lua 5.1 globals, widgets and timers.
local now=dofile("docs/experiments/counter.lua")
local function fixture(dir,build)
 local env=setmetatable({arg={dir}},{__index=_G})
 env._G=env
 function env.loadfile(path) return setfenv(assert(loadfile(path)),env) end
 function env.dofile(path) return env.loadfile(path)() end
 local runner=env.loadfile("docs/experiments/collections.lua")
 local nextCase=coroutine.wrap(function() runner(coroutine.yield) end)
 return function()
  local name,n,step=nextCase()
  assert(env.LycheeUI2.version==build)
  return name,n,step
 end
end
local before=fixture(arg[1] or "dist/before-20103/LycheeUI",20103)
local after=fixture(arg[2] or ".",20104)
local function run(fn,n)
 for i=1,n do fn(i) end
end
local function time(fn,n)
 local started=now()
 run(fn,n)
 return (now()-started)*1e6/n
end
local function sample(fn,n)
 local hits=0
 debug.sethook(function() hits=hits+1 end,"",211)
 run(fn,n)
 debug.sethook()
 return hits
end
print("case,round,n,before_us,after_us,ratio,before_samples,after_samples")
while true do
 local name,n,a=before()
 local other,m,b=after()
 assert(name==other and n==m)
 if not name then break end
 local size=math.min(n,400)
 -- Count instruction samples separately. No hook or GC in timed blocks.
 local countA,countB=sample(a,size),sample(b,size)
 collectgarbage("collect");collectgarbage("collect");collectgarbage("stop")
 for round=1,41 do
  local old,new
  if round%2==0 then new=time(b,size);old=time(a,size)
  else old=time(a,size);new=time(b,size) end
  print(("%s,%d,%d,%.5f,%.5f,%.6f,%d,%d"):format(name,round,size,old,new,new/old,countA,countB))
 end
 collectgarbage("restart")
end
