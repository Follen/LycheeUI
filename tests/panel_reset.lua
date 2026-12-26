-- A restored token must choose the same artwork as a newly created button.
local S=dofile("tests/stubs.lua");S.Install()
local L=dofile("tests/load.lua")("Reset",{})
local root=CreateFrame("Frame",nil,UIParent);root:SetSize(500,400)
for _,mode in ipairs({"plain","material","sliced"}) do
 local art=mode=="material" and {file="private.tga",uv={.1,.7,.2,.6}} or mode=="sliced" and {file="plate.tga",slice={64,64,6,8,6,8}}
 local ui=L:CreateContext({liveTokens=true,reducedMotion=true,materials=art and {Button={surface=art}} or nil})
 local b=ui.C.Button(root,"ready",108)
 local p=b.fill
 local regs,center,tile=p.regions,p.regions[1],p.tile
 local function uv(t) return table.concat({t:GetTexCoord()},",") end
 local file,crop=center:GetTexture(),uv(center)
 assert(tile and #regs==1)
 local peak,edge,corner
 for i=1,12 do
  ui:SetTokens({buttonHeight=52,buttonRadius=6})
  assert(not p.tile and #regs==7)
  if edge then assert(edge==regs[2] and corner==regs[7]) end
  edge,corner=regs[2],regs[7]
  p:SetAlpha(.4)
  ui:ResetTokens()
  assert(p.tile==tile and regs==p.regions and #regs==1 and regs[1]==center,"restoring tokens must restore capsule sampling")
  assert(not edge:IsShown() and not corner:IsShown())
  assert(center:GetTexture()==file and uv(center)==crop)
  p:SetAlpha(1)
  b:SetWidth(900)
  assert(#regs==3 and not p.tile and not corner:IsShown())
  if mode~="sliced" then assert(edge:IsShown() and edge:GetAlpha()==1) end
  b:SetWidth(108)
  assert(#regs==1 and p.tile==tile and center:GetTexture()==file and uv(center)==crop)
  p:Hide();p:SetRadius(6)
  assert(#regs==7 and not edge:IsShown() and not corner:IsShown())
  p:SetRadius(20);p:Show()
  assert(p.tile==tile and not edge:IsShown() and not corner:IsShown())
  assert(not peak or #S.nodes==peak,"warm theme transitions allocated more native regions")
  peak=#S.nodes
 end
 if art then ui:SetMaterials({Button=false});assert(center:GetTexture():match("capsules.tga$") and center:IsShown()) end
end
print("Panel geometry reset preserves capsule samples, hidden pieces, masks and native reuse")
