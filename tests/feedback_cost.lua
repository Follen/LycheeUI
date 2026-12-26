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

local function hover(classes,expected)
 local b=C.Button(parent,"Measure",120)
 local label=b.label
 local r,g,blue,a=label:GetTextColor()
 local gets,sets=0,0
 label.color=nil
 function label:GetTextColor()
  gets=gets+1
  return r,g,blue,a
 end
 function label:SetTextColor(rr,gg,bb,aa)
  sets=sets+1
  r,g,blue,a=rr,gg,bb,aa
 end
 C.Classes(b,classes)
 local function cycle(n)
  for i=1,n or 1000 do b:Fire("OnEnter");b:Fire("OnLeave") end
 end
 cycle()
 collectgarbage("collect");collectgarbage("stop")
 -- A full Lua 5.1 collection may shrink the VM stack. Warm the same call
 -- depth as the measured loop, keeping the <1 KiB steady-state threshold.
 cycle(8)
 sets,gets=0,0
 local base=collectgarbage("count")
 cycle()
 local delta=collectgarbage("count")-base
 collectgarbage("restart")
 print(string.format("%s x 2000, %d writes / %d reads, %.3f KiB",classes,sets,gets,delta))
 if not arg[2] then assert(sets==expected and delta<1) end
 assert(r==T.muted[1] and g==T.muted[2])
 label:SetTextColor(0,0,1,1)
 b._lycheeStyleController:Apply(true)
 assert(r==T.muted[1])
end
hover("text-muted",0)
hover("text-muted hover:text-brand",2000)
if L.version>=20102 then hover("label-muted hover:label-brand",2000) end
if not C.VirtualList then return end
local ids={1,2,3,4,5,6,7,8}
local calls,paint,select=0,0,ui.Motion.Selection
function ui.Motion:Selection(...) calls=calls+1;return select(self,...) end
local function render(row,key) paint=paint+1;ui:SetText(row.title,key) end
for i=1,3 do
 local list=C.VirtualList(parent,200,120,40)
 if i>1 then list.elementTemplate="row" end
 if i~=2 then list:SetStyle({selectionMotion=true}) end
 list:SetItems(ids,render);list:Select(1)
 calls,paint=0,0
 list:SetItems(ids,render,{[2]=true})
 print("Dirty row",i,calls,paint)
 if not arg[2] then assert(calls<=3 and paint==1) end
 if list.indicator then assert(list.indicator.mark:IsShown()) end
end
