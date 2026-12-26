local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
local function Drop(self,cell,retire,rebound)
 local i=cell.index
 if i then
  cell.index=nil
  if cell._lycheeSkin then cell._lycheeSkin.ui:ClearMaterials(cell) end
  if self.recycle then self.recycle(cell,i,self,retire,rebound) end
 end
end
local function Bind(self,i,force)
 local slot=(i-1)%self.capacity+1
 local cell=self.cells[slot]
 local fresh=not cell
 if fresh then
  cell=CreateFrame("Frame",nil,self.canvas);self.cells[slot]=cell
  cell.grid=self
 end
 local rebound=cell.index~=i
 if rebound or force then Drop(self,cell,false,rebound) end
 local x=(i-1)%self.columns*(self.cellWidth+self.gap)
 local y=(self.origin-floor((i-1)/self.columns))*self.pitch
 if cell._gridX~=x or cell._gridY~=y then cell:SetPoint("TOPLEFT",x,y);cell._gridX,cell._gridY=x,y end
 if cell._gridWidth~=self.cellWidth then cell:SetSize(self.cellWidth,self.cellHeight);cell._gridWidth=self.cellWidth end
 if fresh and self.initialize then self.initialize(cell,self) end
 if rebound or force then
  cell.index=i
  self.render(cell,i,self)
  if cell._gridHidden then cell:Show();cell._gridHidden=nil end
 end
end
local function Hide(self,cell)
 Drop(self,cell,true)
 if not cell._gridHidden then cell:Hide();cell._gridHidden=true end
end
local function Scroll(self,offset,force,resize)
 local top=floor(offset/self.pitch)
 local first=top*self.columns+1
 local last=min(self.count,first+self.capacity-1)
 if not force and not resize and first==self.first and last==self.last then
  self.pixelOffset=offset
  self:SetVerticalScroll(offset-self.origin*self.pitch)
  return
 end
 local origin=floor(top/self.poolRows)*self.poolRows
 local start,stop=first,last
 if not force and not resize and origin==self.origin then
  if first>=self.first then start=max(first,self.last+1)
  else stop=min(last,self.first-1) end
 end
 self.first,self.last,self.origin,self.pixelOffset=first,last,origin,offset
 for i=start,stop do Bind(self,i,force) end
 if force or resize or last-first+1<self.capacity then
  for slot,cell in pairs(self.cells) do
   local i=cell.index
   if i and (i<first or i>last or (i-1)%self.capacity+1~=slot) then Hide(self,cell) end
  end
 end
 self:SetVerticalScroll(offset-origin*self.pitch)
end
local function SetOffset(self,offset)
 if self.released then return false end
 if not H.Finite(offset) then error("invalid grid offset",2) end
 offset=min(self.maxOffset,max(0,offset))
 if offset==self.pixelOffset then return false end
 Scroll(self,offset,false)
 return true
end
local function SetCount(self,count,offset,append)
 if self.released then return end
 if not H.Finite(count) or count<0 or count%1~=0 then error("invalid grid count",2) end
 if offset~=nil and offset~="end" and not H.Finite(offset) then error("invalid grid offset",2) end
 local preserve=append and count>=self.count and (offset=="end" or offset==nil or offset>=self.pixelOffset)
 self.count=count
 self.maxOffset=max(0,ceil(count/self.columns)*self.pitch-self.gap-self.viewport)
 Scroll(self,offset=="end" and self.maxOffset or min(max(0,offset or self.pixelOffset),self.maxOffset),not preserve)
end
local function Resize(self,w,h)
 if self.released or not w or not h or w<=0 or h<=0 then return end
 local columns=self.fixedColumns or min(self.maxColumns,max(1,floor((w+self.gap)/(self.minWidth+self.gap))))
 local rows=ceil(h/self.pitch)+1
 if columns*rows>self.limit then error("grid viewport exceeds cell budget",2) end
 self.viewport,self.poolRows,self.columns,self.capacity=h,rows,columns,rows*columns
 self.cellWidth=max(1,(w-self.gap*(columns-1))/columns)
 self.canvas:SetSize(w,2*rows*self.pitch)
 -- A resize owns geometry, not data. Bind() already handles newly visible
 -- and remapped indices. Preserve hover, captures and unchanged content.
 self.maxOffset=max(0,ceil(self.count/columns)*self.pitch-self.gap-h)
 Scroll(self,min(self.pixelOffset,self.maxOffset),false,true)
end
local function Wheel(self,delta)
 SetOffset(self,self.pixelOffset-delta*self.step)
end
local function GetCell(self,i)
 if self.released or i<self.first or i>self.last then return end
 local cell=self.cells[(i-1)%self.capacity+1]
 if cell and cell.index==i then return cell end
end
local function RefreshItem(self,i)
 local cell=GetCell(self,i)
 if not cell then return false end
 self.render(cell,i,self)
 return true
end
local function PatchContent(self,changed,paint)
 if type(changed)~="table" or paint~=nil and type(paint)~="function" then error("expected an index set and optional content writer",2) end
 if self.released or not next(changed) then return 0 end
 local count=0
 paint=paint or self.render
 for i=self.first,self.last do
  if changed[i] then
   local cell=GetCell(self,i)
   if cell then paint(cell,i,self);count=count+1 end
  end
 end
 return count
end
local function EnsureVisible(self,i)
 if self.released or i<1 or i>self.count then return false end
 local top=floor((i-1)/self.columns)*self.pitch
 if top<self.pixelOffset then return SetOffset(self,top) end
 if top+self.cellHeight>self.pixelOffset+self.viewport then return SetOffset(self,top+min(0,self.cellHeight-self.viewport)) end
 return false
end
local function Clear(self) SetCount(self,0) end
local function Release(self)
 if self.released then return end
 Clear(self);self.released=true
 self.render,self.initialize,self.recycle,self.owner=nil,nil,nil,nil
 self:SetScript("OnSizeChanged",nil);self:SetScript("OnMouseWheel",nil)
 self:EnableMouseWheel(false);self:Hide()
end
function L.WidgetFactories.VirtualGrid(ui,parent,o)
 if not o or type(o.render)~="function" then error("grid requires render(cell,index,grid)",2) end
 local w,h=H.Measure(ui,o.width or "viewportWidth"),H.Measure(ui,o.height or "viewportHeight")
 local grid=CreateFrame("ScrollFrame",nil,parent);grid:SetSize(w,h)
 grid.canvas=CreateFrame("Frame",nil,grid);grid:SetScrollChild(grid.canvas)
 grid.cellHeight=H.Measure(ui,o.cellHeight or "gridCellSize")
 grid.gap=H.Gap(ui,o.gap or "gridGap")
 grid.pitch=grid.cellHeight+grid.gap
 grid.step=H.Measure(ui,o.step or grid.pitch)
 grid.limit=H.Measure(ui,o.maxCells or "gridCellLimit")
 grid.fixedColumns=o.columns and H.Slots(o.columns)
 grid.maxColumns=H.Slots(o.maxColumns or 256)
 grid.minWidth=H.Measure(ui,o.minWidth or "gridCellSize")
 grid.cells,grid.count,grid.pixelOffset={},0,0
 grid.owner,grid.initialize,grid.render,grid.recycle=o.owner,o.initialize,o.render,o.recycle
 grid.SetCount,grid.SetPixelOffset,grid.GetCell=SetCount,SetOffset,GetCell
 grid.PatchContent=PatchContent
 grid.RefreshItem,grid.EnsureVisible,grid.Clear,grid.Release=RefreshItem,EnsureVisible,Clear,Release
 Resize(grid,w,h)
 grid:SetScript("OnSizeChanged",Resize)
 grid:EnableMouseWheel(true);grid:SetScript("OnMouseWheel",Wheel)
 return grid
end
