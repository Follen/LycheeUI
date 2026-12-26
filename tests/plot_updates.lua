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

local function compare(a,b)
 assert(a.count==b.count and a.sampleCount==b.sampleCount)
 for k=1,a.count do
  local x,y=a.parts[k],b.parts[k]
  assert(x._low==y._low and x._high==y._high and x:IsShown()==y:IsShown())
  if x:IsShown() then assert(x._x==y._x and x._y==y._y and x._w==y._w and x._h==y._h) end
 end
end
local function verify(plot)
 for _,capacity in ipairs({1,3,16,40,91}) do
  local data={}
  local partial=plot(parent,{capacity=capacity})
  local full=plot(parent,{capacity=capacity})
  for _,size in ipairs({1,7,13,39,40,91,101,400,2}) do
   for i=size+1,#data do data[i]=nil end
   for i=1,size do data[i]=i%50-3 end
   partial:SetValues(data,-10,40);full:SetValues(data,-10,40)
   for i=1,size do
    data[i]=i%3==1 and -50 or 54
    local a=partial:PatchSamples(data,i)
    assert(a<=1 and a==full:SetValues(data,-10,40))
    compare(partial,full)
   end
   for start=1,size,7 do
    local last=math.min(start+9,size)
    for j=start,last do data[j]=j%18 end
    assert(partial:PatchSamples(data,start,last)==full:SetValues(data,-10,40))
    compare(partial,full)
   end
   data[size+1]=24
   partial:PatchSamples(data,size+1);full:SetValues(data,-10,40)
   compare(partial,full)
  end
  assert(not pcall(partial.PatchSamples,partial,data,0))
  assert(not pcall(partial.PatchSamples,partial,data,2,1))
  assert(not pcall(partial.PatchSamples,partial,data,1,4))
  data[1]=0/0;assert(not pcall(partial.PatchSamples,partial,data,1))
  data[1]=math.huge;assert(not pcall(partial.PatchSamples,partial,data,1))
  data[1]="x";assert(not pcall(partial.SetValues,partial,data))
  partial:PatchSamples({},1)
  assert(partial.count==0 and not partial.parts[1]:IsShown())
 end
end
verify(C.ColumnChart)
verify(C.RangePlot)
local f=C.RangePlot(parent,{capacity=40})
local data={}
for i=1,400 do data[i]=0 end
f:SetValues(data)
local reads=0
local function read() reads=reads+1;return 200 end
f.GetWidth,f.GetHeight=read,read
for i=1,500 do assert(f:PatchSamples(data,25)==0) end
assert(f:SetValues(data)==0 and reads==0)
local weak=setmetatable({data},{__mode="v"})
data=nil
collectgarbage("collect");assert(not weak[1])
print("RangePlot and ColumnChart: full and partial results match, no idle geometry reads or dataset retained")
