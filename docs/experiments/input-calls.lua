-- Count calls across the Lua/native boundary with the same eager event
-- delivery in both builds. The counters run separately from the timer.
local root=arg[1] or "."
local stub=dofile("tests/stubs.lua");stub.Install()
local L=dofile("tests/load.lua")("InputCounts",{},root.."/")
local ui=L:CreateContext({reducedMotion=true})
local c={callbacks=0}
local f=ui.C.SearchBox(UIParent,200,"Search",function() c.callbacks=c.callbacks+1 end)
local function count(obj,method,key)
 local original=obj[method]
 c[key]=0
 obj[method]=function(self,...)
  c[key]=c[key]+1
  return original(self,...)
 end
end
local box=f.box
count(box,"GetText","reads")
count(box,box._lycheeSetText and "_lycheeSetText" or "SetText","writes")
count(f.placeholder,"SetShown","hints")
count(f.clear,"SetShown","clears")
local function repeatCase(name,fn)
 for k in pairs(c) do c[k]=0 end
 local n=10000
 local before=#stub.nodes
 for i=1,n do fn(i%2==0 and "red" or "blue") end
 assert(#stub.nodes==before)
 print(table.concat({L.version,name,n,c.reads,c.writes,c.hints,c.clears,c.callbacks},","))
end
f:SetValue("red")
repeatCase("typing",function(value) box:UserType(value) end)
repeatCase("prefill",function(value) f:SetValue(value) end)
repeatCase("same",function() f:SetValue("red") end)
repeatCase("direct",function(value) box:SetText(value) end)
f:SetValue("")
repeatCase("clear",function() box:UserType("red");f.clear:Fire("OnClick") end)
f:Release()
assert(#ui.inputs==0 and ui.Motion:Count()==0)
