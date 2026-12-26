local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveTokens=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)

local b=C.Badge(host,1)
local slot=C.ActionSlot(host)
local icon=C.IconSlot(host,"find")
local peer=L:CreateContext().C.ActionSlot(host)
for _,n in ipairs({0,1,2,3,1,2,0,1}) do
 b:SetCount(n)
 slot:SetItem(130871,n)
 icon:SetCount(n)
 peer:SetCount(n)
 for _,frame in ipairs({slot,icon,peer}) do
  local label=frame.quantity or frame.label
  if n>1 then assert(label and label:IsShown() and label:GetText()==tostring(n))
  else assert(not label or not label:IsShown()) end
 end
end
for _,value in ipairs({0/0,math.huge,-math.huge}) do assert(not pcall(slot.SetCount,slot,value)) end
print("Stack labels stay isolated from cached counters")
