local S=dofile("docs/experiments/stub-runtime.lua")
local ns,dir={},arg[1].."/"
SlashCmdList={}
function GetLocale()return "zhCN" end
for line in io.lines(dir.."MoonWatch.toc") do
 if line:match("embeds.xml$") then dofile("tests/load.lua")("MoonWatch",ns,dir.."Libs/LycheeUI/")
 elseif line:match("%.lua$") then assert(loadfile(dir..line))("MoonWatch",ns) end
end
SlashCmdList.MOONWATCH_LYCHEE_PANEL()
local p=MoonWatchPanel
local function click(b) b:Fire("OnClick","LeftButton") end
local function check(height,name)
 local _,_,_,id=p.ui:GetMaterial(p.action,"surface")
 assert(id==name and p.action:GetHeight()==height)
end
local count,peak=#S.nodes
check(40,"mist")
for i=1,10 do
 click(p.action); click(p.palette); click(p.skin);check(52,"rock")
 click(p.skin); click(p.palette); click(p.action);check(40,"mist")
 assert(not peak or #S.nodes==peak,"warmed controls kept creating objects")
 peak=#S.nodes
end
print(count,peak)
