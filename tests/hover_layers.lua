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
local function layers(panel,slot)
 for _,t in ipairs(panel.regions) do
  local layer,k=t:GetDrawLayer()
  assert(layer=="BACKGROUND" and k==slot,layer.." "..k)
 end
end
local ui=L:CreateContext({liveColors=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local b=C.Button(parent,"Select",130,nil,{classes="w-130 h-32 rounded-md label-content bg-card hover:bg-accent selected:hover:bg-selected-hover"})
local fill=b.fill
assert(#fill.regions==3 and fill.endCell==7)
layers(fill,-7)
b:Fire("OnEnter")
assert(fill.color==T.primary and not b.hover.shown)
ui:SetColors({primary={.12,.55,.77}})
for _,t in ipairs(fill.regions) do assert(t.vertex[1]==.12) end
b:SetActive(true);assert(fill.color==T.selectedHover and not b._selectionDot)
b:Fire("OnLeave")
b:Fire("OnEnter");assert(fill.color==T.selectedHover)
b:SetAvailable(false);assert(not b._inside)
local plain=C.Button(parent,"Default",104)
plain:Fire("OnEnter")
layers(plain.fill,-7);layers(plain.hover,-6)
assert(#plain.fill.regions==1 and #plain.hover.regions==1)
plain:SetRadius(8)
assert(#plain.fill.regions==3 and plain.fill.regions[2]:GetWidth()==8 and plain.fill.regions[2]:GetHeight()==40)
for _,h in ipairs({32,36,40,44,48}) do
 plain:SetHeight(h)
 local edge=plain.fill.regions[2]
 assert(#plain.fill.regions==3 and edge:GetWidth()==8 and edge:GetHeight()==h and plain.fill.endCell)
 assert(edge:GetTexture():match("rounded%-ends.tga$"))
end
plain:SetHeight(40);plain:SetRadius(20)
assert(#plain.fill.regions==1 and plain.fill.tile and plain.fill.regions[1]:GetTexture():match("capsules.tga$"))
plain:SetWidth(800)
assert(#plain.fill.regions==3 and plain.fill.regions[2]:GetTexture():match("circle.tga$"))
plain:SetWidth(104)
plain:SetRadius(7);assert(#plain.fill.regions==7 and not plain.fill.endCell)
layers(plain.hover,-6)
local rows=C.VirtualList(parent,340,400,40)
rows.clip.mouseOver=true;rows:SetItems({1,2,3},function() end)
local row=rows.rows[1]
row:Fire("OnEnter")
assert(row.hover.shown and #row.hover.regions==3)
layers(row.alternate,-7);layers(row.selected,-6);layers(row.hover,-5)
row:Fire("OnLeave");assert(not row.hover.shown)
local n=#S.nodes
local controls={b,plain,row}
for i=1,2000 do
 for _,target in ipairs(controls) do target:Fire("OnEnter");target:Fire("OnLeave") end
end
assert(n==#S.nodes)
print("Hover layers, native region reuse, live palette, exact radius fallback OK")
