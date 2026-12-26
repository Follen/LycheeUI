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
local live=L:CreateContext({liveColors=true})
local a={primary={.1,.2,.3,1}}
live:SetColors(a)
for i=1,2 do
 collectgarbage();collectgarbage("stop")
 local before=collectgarbage("count");local t=os.clock()
 for j=1,2000 do if i==2 then a.primary[3]=j/2001 end;live:SetColors(a) end
 local ms,kib=(os.clock()-t)*1000,collectgarbage("count")-before
 print(string.format("%s,2000,%.3f,%.3f",i==1 and "identical" or "drag",ms,kib))
 collectgarbage("restart")
end
