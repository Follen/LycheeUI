local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)
local items={}
for i=1,500 do items[i]=i end
local list=C.VirtualList(host,344,400,40)
local paints,selectCalls,points,reads=0,0,0,0
local function render(row,id) paints=paints+1;ui:SetText(row.title,id) end
list:SetItems(items,render)
local selectFn=ui.Motion.Selection
function ui.Motion:Selection(...) selectCalls=selectCalls+1;return selectFn(self,...) end
list:Select(1)
paints,selectCalls=0,0
list:Select(2)
assert(paints==0 and selectCalls==4 and not list.rows[1].selected:IsShown() and list.rows[2].selected:IsShown())
list:Select(2);assert(selectCalls==4)
for _,row in ipairs(list.rows) do
 local set,get=row.SetPoint,row.GetHeight
 function row:SetPoint(...) points=points+1;return set(self,...) end
 function row:GetHeight() reads=reads+1;return get(self) end
end
local function verify(pixel)
 for i,row in ipairs(list.rows) do
  if row.key then
   local _,_,y=row:GetPoint()
   local top=list.clip:GetVerticalScroll()+y
   assert(math.abs(top-(pixel-(row.key-1)*list.rowHeight))<.001,i.." "..row.key.." "..top)
  end
 end
end
for i=1,100 do list:SetPixelOffset(i*40,false);verify(i*40) end
assert(paints==100 and points<=200 and reads==0,paints.." "..points.." "..reads)
print("100 moves, row SetPoint",points,"height reads",reads)
for _,pixel in ipairs({3976,100.4,1,489,484,1067,1215,11,0}) do list:SetPixelOffset(pixel,false);verify(pixel) end
list:SetPixelOffset(135);list:SetViewport(320);verify(list.pixelOffset)
list:SetRowHeight(48,44,320);verify(list.pixelOffset)
list:SetStyle({selectionMotion=true})
list:Select(6);verify(list.pixelOffset)
assert(list.indicator:IsShown())
list:Select(499);assert(not list.indicator:IsShown())
list:SetItems({9,9,8,9,8},render);list:Select(9)
assert(list.indicator:IsShown())
list:SetStyle({selectionMotion=false})
list:Select(8)
for _,r in ipairs(list.rows) do if r.key then assert(r.selected:IsShown()==(r.key==8)) end end
list:Select(nil);for _,r in ipairs(list.rows) do assert(not r.selected:IsShown()) end
list:Release()
local gridPaint,recycles=0,0
local grid=C.VirtualGrid(host,{columns=2,width=404,height=160,cellHeight=34,gap=2,render=function(cell,i) gridPaint=gridPaint+1;cell.bound=i end,recycle=function() recycles=recycles+1 end})
grid:SetCount(100);grid:SetPixelOffset(700)
local extent=grid:GetCell(grid.first):GetWidth()
gridPaint,recycles=0,0
grid:SetWidth(360)
assert(grid:GetCell(grid.first):GetWidth()<extent and gridPaint==0 and recycles==0)
for i=1,80 do
 grid:SetSize(320+i,40+(i*19)%300)
 for index=grid.first,grid.last do assert(grid:GetCell(index).bound==index) end
end
grid:SetPixelOffset(5000);grid:SetHeight(380);assert(grid.pixelOffset==grid.maxOffset)
local cols,data={},{}
for i=1,6 do cols[i]={key=i,width=120,label="C"..i} end
for i=1,100 do data[i]={1,2,3,4,5,6} end
local formats=0
local t=C.DataTable(host,cols,{width=750,height=420,format=function(row,key) formats=formats+1;return row[key] end})
t:SetItems(data)
formats=0;t:SetWidth(800);assert(formats==0)
local cursor=300
GetCursorPosition=function() return cursor,0 end
IsMouseButtonDown=function() return true end
local label=t.grid:GetCell(1).labels[6]
function label:SetPoint() error("unrelated anchor") end
function label:SetWidth() error("unrelated width") end
local width=t.grid:GetCell(1).labels[2]:GetWidth()
t.header:StartDrag(2);cursor=340;t.header:UpdateDrag();t.header:StopDrag(true)
assert(t.grid:GetCell(1).labels[2]:GetWidth()>width and formats==0)
t:Release()
print("Local selection, sliding anchors, grid and column deltas passed")
