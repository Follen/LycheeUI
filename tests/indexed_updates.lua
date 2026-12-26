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

local writes=0
local function paint(row,key)
 writes=writes+1
 row.seen=key
end
local list=C.VirtualList(parent,300,120,40)
local ids={1,2,3,4,5,6,7,8,1,8,8,9}
list:SetItems(ids,paint)
assert(not list._indexReady and list:PatchContent({[1]=true},paint)==1 and list._indexReady)
assert(list:PatchContent({[1]=false},paint)==0)
local indirect=setmetatable({[1]=true},{__index={[2]=true}})
assert(list:PatchContent(indirect,paint)==2)
assert(list:PatchKey(1,paint)==1 and list:PatchKey(9,paint)==0)
list:SetPixelOffset(40,false)
assert(list:PatchKey(1,paint)==0 and list:PatchKey(5,paint)==1)
list:SetPixelOffset(7*40,false)
assert(list:PatchKey(8,paint)==3)
assert(list:PatchContent({[8]=true},paint)==3)
list:SetPixelOffset(2*40,false)
assert(list:PatchKey(8,paint)==0)
list:SetPixelOffset(0,false)
ids[1],ids[2]=ids[2],ids[1]
list:SetItems(ids,paint,{})
assert(list:PatchKey(1,paint)==1 and list.rows[2].seen==1)
list:Clear();assert(list:PatchKey(1,paint)==0 and not next(list._visibleIndex))
list:SetItems({23},paint);assert(list:PatchKey(23,paint)==1)
list:Release();assert(list:PatchKey(23,paint)==0)
local grid=C.VirtualGrid(parent,{columns=2,width=140,height=120,cellHeight=40,gap=0,render=paint})
grid:SetCount(10000);writes=0
assert(grid:PatchContent({[1]=true,[2]=true,[100]=true})==2 and writes==2)
assert(grid:PatchContent({})==0 and writes==2)
grid:SetPixelOffset(40)
assert(grid:PatchContent({[1]=true,[10]=true},paint)==1)
assert(grid:GetCell(10).seen==10)
grid:Release();assert(grid:PatchContent({[2]=true})==0)
print("Lazy visible index and grid content changes passed")
