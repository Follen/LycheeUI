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
local main=L:CreateContext({liveColors=true,reducedMotion=true,themeDefaults={badge={.2,.6,.7}}})
local C,T=main.C,main.Theme
local ruby={1,.125,.375,1}
local btn=C.Button(parent,"A",96,nil,{classes="bg-accent hover:bg-card label-content"})
local idle=C.Button(parent,"B",80,nil,{classes="bg-card"})
local chips=C.Button(parent,"C",80,nil,{classes="bg-$badge"})
local label=C.Text(parent,"t","body","primary")
local panel=C.Panel(parent,"primary",0)
local bar=C.ProgressBar(parent,{width=120,value=45,total=100,color="primary"})
local primary=T.primary
local before=main:Hex(primary)
local swatch=T.violet500
assert(swatch[1]==149/255 and L:GetColorSchema().neutral950.level==950)
local n=#S.nodes
local old=idle.fill.SetColor
local changed=0
function idle.fill:SetColor(value) changed=changed+1;return old(self,value) end
local writes=main:SetColors({primary=ruby,violet500=ruby,badge=ruby})
assert(writes>=4 and primary==T.primary and T.primary[1]==1 and before~=main:Hex(primary))
assert(T.accent[1]==1 and T.primaryPressed[1]>.8)
assert(btn.fill.regions[1].vertex[1]==1 and panel.regions[1].vertex[1]==1)
assert(chips.fill.regions[1].vertex[1]==1)
assert(label.color[1]==1 and bar.fill.fill[1]==1)
assert(changed==0 and #S.nodes==n)
assert(swatch[1]==1 and ui.Theme.violet500[1]==149/255 and L.Theme.primary[1]==.835)
assert(main:SetColors({primary={1,.125,.375,1}})==0)
assert(not pcall(main.SetColors,main,{primary={2,1,1}}) and primary[1]==1)
assert(not pcall(main.SetColors,main,{panelRadius=1}))
btn:Fire("OnEnter");assert(btn.fill.color==T.surfaceLow)
main:SetColors({primary={.7,.8,.5}})
assert(btn.fill.color==T.surfaceLow and btn.fill.regions[1].vertex[1]==T.surfaceLow[1])
btn:Fire("OnLeave");assert(btn.fill.regions[1].vertex[1]==.7)
local listener={count=0}
main:BindColor(listener,"primary",function(target,value) target.value=value[1];target.count=target.count+1 end)
assert(listener.count==1 and listener.value==.7)
main:ResetColors()
assert(listener.count==2 and listener.value==.835)
main:UnbindColor(listener)
main:SetColors({primary=ruby});assert(listener.count==2)
assert(not pcall(ui.SetColors,ui,{primary=ruby}))
assert(changed==0 and swatch[1]==149/255)
local heat=main.C.Heatmap(parent,{columns=3,rows=1,hot="primary",cold="surfaceHigh"})
heat:SetCell(2,.5);heat:SetCell(3,1)
local function checkHeat()
 for i=1,3 do
  local t=heat.parts[i]
  for c=1,4 do
   local a,b=T.surfaceHigh[c] or 1,T.primary[c] or 1
   assert(math.abs(t.fill[c]-(a+(b-a)*(i-1)*.5))<.000001)
  end
 end
end
checkHeat()
main:SetColors({primary={.5,.2,.3,.75}});checkHeat()
main:SetColors({surfaceHigh={.2,.1,.5,.4}});checkHeat()
main:ResetColors();checkHeat()
assert(not heat:SetCell(2,.5))
print("Live token changes passed, custom and derived colors, no sibling redraw, no new nodes")
