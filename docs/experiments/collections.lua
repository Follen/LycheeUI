-- lua docs/experiments/collections.lua <path to embeds.xml folder>
local pair=...
local now=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local root=(arg[1] or ".").."/"
local xml=assert(io.open(root.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(root..file))("Delta",ns) end
xml:close()
local ui=ns.LycheeUI:CreateContext({reducedMotion=true})
local C=ui.C
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(1100,700)
local calls,points,reads,formats,widths=0,0,0,0,0
local function trial(name,n,step)
 for i=1,202 do step(i) end
 if type(pair)=="function" then return pair(name,n,step) end
 local retained=heap()
 collectgarbage("stop")
 calls,points,reads,formats,widths=0,0,0,0,0
 local count=#S.nodes
 local base=collectgarbage("count")
 local start=now()
 for i=1,n do step(i) end
 local elapsed=now()-start
 local temp=collectgarbage("count")-base
 collectgarbage("restart")
 local keep=heap()-retained
 print(("%s,%d,%.4f,%.4f,%.4f,%d,%d,%d,%d,%d,%d"):format(name,n,elapsed*1e6/n,temp,keep,#S.nodes-count,calls,points,reads,formats,widths))
end
local original=ui.Motion.Selection
function ui.Motion:Selection(...) calls=calls+1;return original(self,...) end
local ids={}
for i=1,2000 do ids[i]=i end
local list=C.VirtualList(host,360,400,40)
list:SetItems(ids,function(row,key) ui:SetText(row.title,key) end)
for _,r in ipairs(list.rows) do
 function r:SetPoint(...) points=points+1;return N.SetPoint(self,...) end
 function r:GetHeight() reads=reads+1;return N.GetHeight(self) end
end
trial("select",6400,function(i) list:Select(1+i%10) end)
trial("same-key",6400,function() list:Select(5) end)
trial("row",3000,function(i) list:SetPixelOffset(40*math.abs(i%200-100)) end)
trial("pixel",3200,function(i) list:SetPixelOffset(i%36) end)
local defs={}
for i=1,10 do defs[i]={key=i,width=100,label="Col "..i} end
local t=C.DataTable(host,defs,{width=1000,height=600,format=function(row,key) formats=formats+1;return row+key end})
t:SetItems(ids)
for _,cell in pairs(t.grid.cells) do
 for _,l in pairs(cell.labels) do
  function l:SetPoint(...) points=points+1;return N.SetPoint(self,...) end
  function l:SetWidth(w) widths=widths+1;return N.SetWidth(self,w) end
 end
end
trial("table-width",400,function(i) t:SetWidth(1000+i%10) end)
local cursor=200
GetCursorPosition=function() return cursor,0 end
IsMouseButtonDown=function() return true end
t.header:StartDrag(3)
trial("drag",600,function(i) cursor=200+i%10;t.header:UpdateDrag() end)
t.header:StopDrag(true)
