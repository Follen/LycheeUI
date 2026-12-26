local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveTokens=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)

local cold=L:CreateContext()
host:SetPoint("TOPLEFT",UIParent,"TOPLEFT",8,-11)
cold:SetWindow(host)
local idle=cold.C.Button(host,"idle")
assert(not rawget(cold,"Motion"))
assert(cold.Motion.originX==8 and cold.Motion.originY==-11)
local ids={}
for i=1,100 do ids[i]=i end
local list=C.VirtualList(host,360,360,40)
list:SetRowInitializer(function() end)
list:SetItems(ids,function() end)
list:SetPixelOffset(200,false)
list:SetViewport(440)
local last
for i,r in ipairs(list.rows) do if r.key then
 local _,_,y=r:GetPoint()
 assert(not last or last-y==40,"overlapping pool row "..i)
 last=y
end end
local u=L:CreateContext({reducedMotion=true,recipes={listRow={base={hover={shown=true,alpha=.5,color="accent"}}}}})
local rows=u.C.VirtualList(host,180,120,40)
rows.clip.mouseOver=true
rows:SetItems(ids,function()end)
local r=rows.rows[1];r.mouseOver=true
for _,event in ipairs({"OnEnter","OnMouseDown","OnMouseUp","OnLeave"}) do
 r:Fire(event);r:Fire(event)
end
assert(r.hover.shown and r.hover.alpha==.5)
local b=C.Button(host,"x",nil,nil,{classes="rounded-md bg-card hover:bg-hover pressed:bg-selected label-content"})
ui.options.reducedMotion=false
for i=1,3 do
 b:Fire("OnEnter");ui.Motion:Tick(1);assert(b.fill.color==T.rowHighlight)
 b:Fire("OnLeave");ui.Motion:Tick(1);assert(b.fill.color==T.surfaceLow)
end
ui.options.reducedMotion=true
b:Fire("OnEnter");assert(b.fill.color==T.rowHighlight)
b:Fire("OnLeave");assert(b.fill.color==T.surfaceLow)
local art=CreateFrame("Frame",nil,host)
local gate=L:CreateContext({liveMaterials=true,clientAPI={Enum={UITextureSliceMode={Stretched=1}}}})
local x=gate.C.Button(art,"slice",180)
local mock=getmetatable(x.fill.regions[1])
function mock:SetTextureSliceMargins(l,t,r,b) self.margins={l,t,r,b} end
function mock:SetTextureSliceMode(mode) self.mode=mode end
gate:SetMaterial(x,"surface",{file=1,slice={64,64,8,12,6,10}})
local one=x.fill._skinNine[1]
assert(#x.fill._skinNine==1 and table.concat(one.margins,",")=="8,6,12,10")
x:SetSize(14,12)
assert(#x.fill._skinNine==9 and not one:IsShown())
x:SetSize(90,30)
assert(#x.fill._skinNine==1 and one:IsShown())
gate:SetMaterial(x,"surface",nil)
assert(not one:IsShown() and not x.fill._skinNine)
print("Panel ownership, flex viewport, delayed motion and slice fallback passed")
