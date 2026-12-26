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
local groups=L:GetPaletteCatalog()
local catalog=L:GetUtilityCatalog()
local function rejects(name)
 local ok=pcall(C.Classes,CreateFrame("Frame",nil,parent),name)
 assert(not ok,"unexpected class "..name)
end
local compile=L.CompileUtilities({})
local levels=0
for name,ramp in pairs(groups) do
 local last=4
 for _,n in ipairs(ramp) do
  local color=T[name..n];local brightness=color[1]+color[2]+color[3]
  assert(brightness<last,name..n)
  assert(compile("bg-"..name.."-"..n).base.surface.color==name..n)
  last=brightness;levels=levels+1
 end
end
assert(levels==88 and catalog.palette.brand[6]==500)
local b=C.Button(parent,"A",110,nil,{classes=[[
 rounded-full border-2 border-accent hover:border-warning-500
 shadow-sm group/row opacity-85 bg-selected selected:hover:bg-selected-hover
 text-sm font-medium text-center overflow-hidden strata-dialog z-9
]]})
assert(b._lycheeGroupName=="row")
assert(b:DoesClipChildren() and b:GetFrameLevel()==9 and b:GetFrameStrata()=="DIALOG")
assert(b:GetAlpha()==.85 and b.label._lycheeWeight=="medium")
local border=b._lycheeBorder
assert(border.width==2 and #border==8 and border.color==T.primary)
assert(border[5]:GetTexture():match("borders.tga"))
assert(b._lycheeShadow.regions[1]:GetAlpha()==T.shadowSmallAlpha)
local function width(value) return math.abs(border[5]:GetWidth()-value)<.001 end
assert(width(20))
b:SetSize(22,24);assert(width(11))
b:SetActive(true);b:Fire("OnEnter")
assert(border.color==T.warning500 and b.fill.color==T.selectedHover)
b:Fire("OnLeave");assert(border.color==T.primary)
local n=#S.nodes
for i=1,200 do b:Fire("OnEnter");b:Fire("OnLeave") end
assert(n==#S.nodes)
C.Classes(b,"rounded-none bg-interactive hover:bg-interactive-hover")
assert(not b:DoesClipChildren() and b:GetFrameLevel()==1)
assert(b._lycheeGroupName==nil and not b._lycheeShadow.regions[1]:IsShown())
for _,t in ipairs(border) do assert(not t:IsShown()) end
assert(b.label._lycheeWeight==nil)
C.Container(parent,"frame")
local card=CreateFrame("Frame",nil,parent);card:SetSize(200,80)
local item=CreateFrame("Frame",nil,card);item:SetSize(20,10)
local _,layout=C.Box(card,{items={item},classes=[[
 flex-row items-start p-2 px-12 pb-7 gap-5 rounded-lg bg-brand-900/60
 md:bg-info-900 md:flex-col md:px-6 md:border md:border-info-500
]]})
ui:FlushLayouts()
assert(layout and card._lycheeSurface:IsShown() and card._lycheeSurface.color==T.brand900)
assert(card._lycheeSurface:GetAlpha()==.6 and card._lycheeSurface.radius==T.listRadius)
local _,_,_,x,y=item:GetPoint()
assert(x==12 and y==-2,"padding "..tostring(x)..","..tostring(y))
parent:SetWidth(800);ui:FlushLayouts()
assert(card._lycheeSurface.color==T.info900 and card._lycheeSurface:GetAlpha()==1)
assert(card._lycheeBorder.width==1 and card._lycheeBorder.color==T.info500)
_,_,_,x,y=item:GetPoint();assert(x==6 and y==-2)
parent:SetWidth(300);ui:FlushLayouts()
assert(card._lycheeBorder.width==0 and card._lycheeSurface.color==T.brand900)
local label=C.Text(parent,"Test","label")
C.Classes(label,"text-[#ff8000] text-[17] leading-22 font-bold truncate text-right")
assert(label.color[1]==1 and math.abs(label.color[2]-128/255)<.001)
assert(select(2,label:GetFont())==17 and label:GetJustifyH()=="RIGHT")
local rule=compile("w-1/2 h-[33.5%] min-w-[43.5] opacity-80 duration-120")
assert(rule.base.root.width=="50%" and rule.base.root.height=="33.5%" and rule.base.root.minWidth==43.5)
assert(rule.base.root.alpha==.8 and rule.base.root.transition==.12)
for _,bad in ipairs({"w-2/0","alpha-101","rounded-[-2]","bg-[#23f]","bg-brand-777","scale-0","border-999999"}) do rejects(bad) end
print("88 ramp tokens, decoration reuse, directional spacing, typography, responsive conditions passed")
