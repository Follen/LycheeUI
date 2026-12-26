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

local box=C.Checkbox(parent)
for _,automatic in ipairs({true,false}) do
 box:SetValue(false)
 for i=1,4 do
  box:Fire("OnEnter");box:Fire("OnMouseDown")
  if automatic then box:SetChecked(not box:GetValue()) end
  box:Fire("OnMouseUp");box:Fire("OnClick")
  assert(box:GetValue()==(i%2==1) and box.mark:IsShown()==box:GetValue())
 end
end
box:Fire("OnMouseDown");box:Fire("OnLeave");box:Fire("OnClick");assert(not box:GetValue())
box:Fire("OnMouseDown");box:SetAvailable(false);box:Fire("OnClick");box:SetAvailable(true)
assert(not box:GetValue())
local N=getmetatable(UIParent)
assert(not ui.Client:Has("pixelSnap",box))
function N:SetSnapToPixelGrid(value) self.snap=value end
function N:SetTexelSnappingBias(value) self.bias=value end
local panel=C.Panel(parent,"surface",14)
for _,t in ipairs(panel.regions) do assert(t.snap==false and t.bias==0) end
local b=C.Button(parent,"save",144)
local fill=b.fill
assert(#fill.regions==1 and fill.regions[1]:GetTexture():match("capsules.tga$"))
local cell=fill.tile
b:SetWidth(280);assert(fill.tile~=cell)
fill:SetAlpha(.5);fill:Hide();b:SetRadius(6)
assert(#fill.regions==7 and fill.regions[1]:GetTexture()==130871 and not fill.tile)
for _,t in ipairs(fill.regions) do assert(not t:IsShown() and t:GetAlpha()==.5 and t.snap==false and t.bias==0) end
fill:Show();assert(fill.regions[4]:GetWidth()==6)
local button=C.Button(parent,"wide",80)
button:SetWidth(800)
assert(#button.fill.regions==3 and not button.fill.tile)
button:SetHeight(60)
assert(#button.fill.regions==7 and button.fill.regions[4]:GetWidth()==20)
print("Native and manual checkbox toggle, seam-free tiles and exact promotion passed")
