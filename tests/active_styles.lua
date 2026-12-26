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

local live=L:CreateContext({reducedMotion=true,styleStats=true})
local samples,views={},{}
for i=1,240 do
 local key="w-"..(100+i).." h-32 rounded-md label-content bg-card hover:bg-field selected:bg-selected"
 samples[i]=key
 views[i]=live.C.Button(parent,"Test",90,nil,{classes=key})
end
local function heap()
 collectgarbage("collect");collectgarbage("collect")
 return collectgarbage("count")
end
local function cycle()
 for i=1,#samples do live.C.Classes(views[1],samples[i]);assert(views[1]:GetWidth()==100+i) end
end
cycle();cycle()
local parsed=live:GetStyleStats().parsed
local nodes=#S.nodes
local initial=heap()
collectgarbage("stop")
for i=1,3 do cycle() end
local temp=collectgarbage("count")-initial
collectgarbage("restart")
local count=live:GetStyleStats().parsed-parsed
print(("240 live styles x 3 cycles: %d parsed, %.3f KiB temporary, %.3f KiB retained"):format(count,temp,heap()-initial))
if arg[2]~="before" then assert(count<=1 and temp<16 and nodes==#S.nodes) end
for i=1,#views do live.C.ReleaseElement(views[i]) end
local function churn(first)
 for i=first,first+1999 do live.C.Classes(views[1],"w-"..i) end
 return heap()
end
local early=churn(1000)
local retained=churn(3000)-early
print(("2000 new keys after release: %.3f KiB retained"):format(retained))
assert(retained<150)
