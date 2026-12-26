local stamp=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local dir=(arg[1] or ".").."/"
local ns={}
local function install()
 local xml=assert(io.open(dir.."embeds.xml"))
 for path in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
  assert(loadfile(dir..path))("Probe",ns)
 end
 xml:close()
end
local function measure(key,n,fn)
 local nodes=#S.nodes
 local initial=heap()
 collectgarbage("stop")
 local t=stamp()
 for i=1,n do fn(i) end
 local elapsed=(stamp()-t)*1000
 local diff=collectgarbage("count")-initial
 collectgarbage("restart")
 local kept=heap()-initial
 print(("%s,%d,%.4f,%.4f,%.4f,%d"):format(key,n,elapsed,diff,kept,#S.nodes-nodes))
end
measure("module",1,install)
local L=ns.LycheeUI
local parent=CreateFrame("Frame",nil,UIParent)
parent:SetSize(640,560)
local regular,live,buttons,theme,style={},{},{},{},{}
local options={addon="Probe",reducedMotion=true}
local color={addon="Probe",liveColors=true,reducedMotion=true}
measure("context-first",1,function() regular[1]=L:CreateContext(options) end)
measure("context",24,function(i) regular[i+1]=L:CreateContext(options) end)
measure("live",25,function(i) live[i]=L:CreateContext(color) end)
measure("plain",25,function(i)
 local ui=regular[i]
 local b=ui.C.Button(parent,"Action",120)
 buttons[i]=b
 assert(b:GetWidth()==120 and ui:GetToken("primary")==L.Theme.primary)
end)
measure("styled",25,function(i)
 local ui=regular[i]
 style[i]=ui.C.Button(parent,"Action",120,nil,{classes="rounded-md bg-card hover:bg-accent label-content"})
end)
measure("expose",25,function(i)
 theme[i]=regular[i].Theme
 local n=0
 for k,v in pairs(theme[i]) do n=n+1 end
 assert(n>=320 and theme[i].media:find("Probe"))
end)
measure("hover",25,function(i)
 local b=style[i];b:Fire("OnEnter");b:Fire("OnLeave")
end)
measure("churn",20000,function(i)
 local b=style[(i-1)%25+1];b:Fire("OnEnter");b:Fire("OnLeave")
end)
local single,multi={},{}
for i=1,2400 do
 single[i]="w-["..(i+500).."]"
 multi[i]=single[i].." h-[26]"
end
local compile=L.CompileUtilities({})
measure("single",#single,function(i) assert(compile(single[i]).base.root.width==500+i) end)
measure("multi",#multi,function(i) assert(compile(multi[i]).base.root.width==500+i) end)
measure("embed",5,install)
