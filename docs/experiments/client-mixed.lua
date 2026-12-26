-- Emulator-only driver. This file is never part of the library manifest.
local addon,ns=...
local L=ns.LycheeUI
local ui=L:CreateContext({addon=addon})
local C=ui.C
local bars,slots,buttons,contexts={},{},{},{}
local root=CreateFrame("Frame",nil,UIParent)
root:SetSize(1120,540)
root:SetPoint("CENTER")
C.Panel(root,"surface","windowRadius")
local function put(f,x,y)
 f:SetPoint("TOPLEFT",root,"TOPLEFT",x,-y)
 return f
end
for i=1,8 do
 local ctx=L:CreateContext({addon=addon})
 contexts[i]=ctx
 buttons[i]=put(ctx.C.Button(root,"Group "..i,120,nil,{classes="rounded-md bg-card hover:bg-hover label-content"}),22+(i-1)*136,22)
end
for i=1,40 do
 bars[i]=put(C.Meter(root,{width=154,height=10,total=100,value=i*2}),24+math.floor((i-1)/20)*174,92+(i-1)%20*21)
end
local images={135812,135846,136048,136116,135844}
for i=1,80 do
 local f=put(C.ActionSlot(root,{size=40}),376+(i-1)%10*47,94+math.floor((i-1)/10)*52)
 f:SetItem(images[1+i%#images],2)
 slots[i]=f
end
local ids,labels={},{}
for i=1,10000 do ids[i]=i;labels[i]="Unit "..i end
local n,paints=0,0
local window=put(C.List(root,244,400,40,nil,nil,{recycleRows=true}),854,94)
window:SetItems(ids,function(row,id) ui:SetText(row.title,labels[id]);paints=paints+1 end)
local function write(key,v,total,nextValue) key:SetValue(v,total,nextValue) end
local function count(key,v) key:SetCount(v) end
local function step()
 n=n+1
 if n%6==0 then
  for k=1,3 do
   local t=n/2+k
   for j=1,40 do local v=(t+j*13)%80+5;ui:QueueUpdate(bars[j],write,v,100,v+10) end
   for j=1,80 do ui:QueueUpdate(slots[j],count,(t+j*23)%9+2) end
  end
  assert(ui:FlushUpdates()==120)
 end
 window:SetPixelOffset((n%3600)*5,false)
 if n%30==0 then
  local name=n%60==0 and "OnEnter" or "OnLeave"
  for j=1,#buttons do local f=buttons[j];f:GetScript(name)(f) end
 end
 if n%10800==0 then root:SetScript("OnUpdate",nil) end
end
function ClientMixed(action)
 if action=="start" then root:SetScript("OnUpdate",step)
 elseif action=="hide" then
  root:Hide()
  for i=1,8 do contexts[i]:Hide() end
  ui:Hide()
 elseif action=="collect" then
  assert(pcall(collectgarbage,"collect"))
  assert(pcall(collectgarbage,"collect"))
 elseif action=="show" then
  root:Show()
  ui:Resume()
  for i=1,8 do contexts[i]:Resume() end
 end
 local active=0
 for i=1,8 do
  if contexts[i].Motion.running then active=active+1 end
 end
 local ok,heap=pcall(collectgarbage,"count")
 return L.version,n,paints,active,ok and heap or -1
end
