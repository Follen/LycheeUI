-- Consumers retain their source of truth. Grid cells outlive their bindings.
local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local min,max,floor=math.min,math.max,math.floor
local function Fit(self,w,h)
 self.grid:SetSize(max(1,w),max(1,h-self.inset))
end
local function View(ui,parent,o,inset,init,render,recycle)
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "viewportHeight")
 f._ui,f.inset=ui,inset
 f.grid=ui.C.VirtualGrid(f,{width=f:GetWidth(),height=max(1,f:GetHeight()-inset),columns=1,
  gap=0,cellHeight=o.rowHeight or "collectionRowHeight",owner=f,initialize=init,render=render,recycle=recycle})
 f.grid:SetPoint("BOTTOMLEFT")
 f:SetScript("OnSizeChanged",Fit)
 return f
end
local function Shutdown(self)
 self.released=true
 self:SetScript("OnSizeChanged",nil)
 self.grid:Release()
 self:Hide()
end

local function TableRow(cell,grid)
 local self=grid.owner
 cell.labels={}
 for _,def in ipairs(self.header.definitions) do
  local label=self._ui.C.Text(cell,"",def.font or "label",def.color or "text")
  label:SetWordWrap(false);label:SetJustifyH(def.align or "LEFT")
  cell.labels[def.key]=label
 end
end
local function RowColumns(self,cell,first,last)
 local h,pad=self.header,self._ui._tokens.tablePadding
 for i=first or 1,last or #h.definitions do
  local key=h.definitions[i].key
  local col,label=h.columns[key],cell.labels[key]
  if col and label then
   local x,w=col.x+pad,max(1,col.width-pad*2)
   if label._colX~=x then label:SetPoint("LEFT",x,0);label._colX=x end
   if label._colWidth~=w then label:SetWidth(w);label._colWidth=w end
  end
 end
 cell.revision=self.revision
end
local function TablePaint(cell,i,grid)
 local self=grid.owner
 if cell.revision~=self.revision then RowColumns(self,cell) end
 local row=self.rows[i]
 local definitions=self.header.definitions
 for j=1,#definitions do
  local key=definitions[j].key
  local label=cell.labels[key]
  local value
  if self.format then value=self.format(row,key,i) else value=row[key] end
  self._ui:SetText(label,value)
 end
end
local function TableLayout(header,first,last)
 local self=header:GetParent()
 self.revision=self.revision+1
 for _,cell in pairs(self.grid.cells) do if cell.index then RowColumns(self,cell,first,last) end end
end
local function TableResize(self,w,h)
 Fit(self,w,h);self.header:Layout(w)
end
local function TableData(self,rows)
 if self.released then return end
 self.rows=rows;self.grid:SetCount(rows and #rows or 0)
end
local function ClearTable(self) TableData(self,nil) end
local function ReleaseTable(self)
 if self.released then return end
 self.rows=nil;self.format=nil
 self.callbacks.onSort,self.callbacks.onPreferenceChanged=nil,nil
 self.header:SetColumns(H.empty)
 self._ui.tableHeaders[self.header]=nil
 Shutdown(self)
end
function F.DataTable(ui,parent,columns,options)
 local o=options or H.empty
 H.Slots(#columns)
 local f=View(ui,parent,o,ui._tokens.tableHeight+ui._tokens.stepGap,TableRow,TablePaint)
 f.revision,f.format=0,o.format
 f.callbacks={onLayout=TableLayout,onSort=o.onSort,onPreferenceChanged=o.onPreferenceChanged}
 f.header=ui.C.TableHeader(f,columns,f.callbacks);f.header:SetPoint("TOPLEFT")
 f.header:Layout(f:GetWidth());f:SetScript("OnSizeChanged",TableResize)
 f.SetItems,f.Clear,f.Release=TableData,ClearTable,ReleaseTable
 if o.rows then TableData(f,o.rows) end
 return f
end

-- Rebinding cancels even a press that travels away and back to the same index.
local compact={variant="compact",selectionMark=false}
local function Pick(button)
 local cell=button:GetParent()
 local self=cell.grid.owner
 if not self or not cell.index then return end
 local d=self.flat[cell.index]
 if d.children and #d.children>0 then
  self:Toggle(d.key)
 elseif self.select then self.select(d.key,d,self) end
end
local function PositionChoice(cell)
 local i=cell.index
 if not i then return end
 local grid,b=cell.grid,cell.button
 local self=grid.owner
 local step=self.tree and self.indent or 0
 local x=self.tree and min(self.depths[i]*step,max(0,grid.cellWidth-3*step)) or 0
 local w=max(1,grid.cellWidth-x)
 if cell._indent~=x or cell._buttonWidth~=w then
  b:SetPoint("TOPLEFT",x,0);b:SetWidth(w)
  local pad=self._ui._tokens.controlInset
  b.label:SetPoint("LEFT",pad+step,0);b.label:SetWidth(max(1,w-pad*2-step))
  cell._indent,cell._buttonWidth=x,w
 end
end
local function InitChoice(cell,grid)
 local f=grid.owner
 local b=f._ui.C.Button(cell,"",cell:GetWidth(),Pick,compact)
 b:SetHeight(cell:GetHeight());b.label:SetJustifyH("LEFT");b.label:SetWordWrap(false)
 b.label:ClearAllPoints();b.label:SetPoint("LEFT",f._ui._tokens.controlInset,0)
 cell.button=b
 cell:SetScript("OnSizeChanged",PositionChoice)
 if f.tree then
  cell.arrow=f._ui.C.Sprite(b,"go-right","iconButtonSize")
  cell.arrow:SetPoint("LEFT")
 end
end
local function ResetChoice(cell,index,grid,retire,rebound)
 local b=cell.button
 if b.pressedKey then b.pressCancelled=true end
 -- A query can replace the key at the very same index. Only preserve hover
 -- on an in-place repaint of the same item, such as expanding its subtree.
 if b._inside or b._pressed then
  local item=grid.owner.flat[index]
  if retire or rebound or not item or item.key~=b.targetKey then b._inside=nil end
  if b._pressed or not b._inside then b._pressed=nil;b:RefreshStyle(true) end
 end
 if retire then
  b.targetKey=nil
  grid.owner._ui:SetText(b.label,"")
 end
end
local function RenderChoice(cell,i,grid)
 local self=grid.owner
 local b,d=cell.button,self.flat[i]
 PositionChoice(cell)
 b.targetKey=d.key
 self._ui:SetText(b.label,d.label)
 b:SetAvailable(not d.disabled)
 if cell.arrow then
  local branch=d.children and #d.children>0
  cell.arrow:SetShown(branch and true or false)
  if branch then cell.arrow:SetSprite(self.open[d.key] and "go-down" or "go-right") end
 end
end
local function Flatten(self,items,level,count)
 for i=1,#items do
  local d=items[i]
  self.lookup[d.key]=d
  count=count+1
  self.flat[count],self.depths[count]=d,level
  if self.open[d.key] and d.children then count=Flatten(self,d.children,level+1,count) end
 end
 return count
end
local function Rebuild(self)
 wipe(self.lookup)
 local n=Flatten(self,self.items,0,0)
 for i=n+1,#self.flat do self.flat[i],self.depths[i]=nil,nil end
 self.grid:SetCount(n)
end
local function CountKeys(items,open,current,seen)
 if type(items)~="table" then return nil end
 local n=#items
 for i=1,#items do
  local d=items[i]
  local k=type(d)=="table" and d.key
  if not k or k~=k or current[k] or seen[k] then return nil end
  seen[k]=true
  if d.children then
   if type(d.children)~="table" then return nil end
   if open[k] then
    local more=CountKeys(d.children,open,current,seen)
    if not more then return nil end
    n=n+more
   end
  end
 end
 return n
end
local function ValidateKeys(self,items,open,current)
 local seen=self.pendingKeys
 local count=CountKeys(items,open,current,seen)
 wipe(seen)
 if not count then error("tree requires valid nodes and unique visible keys",3) end
 return count
end
local function Toggle(self,key)
 local d=self.lookup[key]
 if not d or d.disabled or not d.children or #d.children==0 then return false end
 local flat,depths=self.flat,self.depths
 local pos,n=1,#flat
 while pos<=n and flat[pos]~=d do pos=pos+1 end
 if pos>n then return false end
 local depth=depths[pos]
 if self.open[key] then
  self.open[key]=nil
  local last=pos
  while last<n and depths[last+1]>depth do
   last=last+1;self.lookup[flat[last].key]=nil
  end
  local removed=last-pos
  for i=pos+1,n-removed do flat[i],depths[i]=flat[i+removed],depths[i+removed] end
  for i=n-removed+1,n do flat[i],depths[i]=nil,nil end
 else
  local added=ValidateKeys(self,d.children,self.open,self.lookup)
  for i=n,pos+1,-1 do flat[i+added],depths[i+added]=flat[i],depths[i] end
  Flatten(self,d.children,depth+1,pos)
  self.open[key]=true
 end
 self.grid:SetCount(#flat)
 return true
end
local function TreeData(self,items,expanded)
 if self.released then return end
 ValidateKeys(self,items or H.empty,expanded or H.empty,H.empty)
 self.items=items or H.empty
 if expanded~=self.open then
  wipe(self.open)
  if expanded then for key,value in pairs(expanded) do if value then self.open[key]=true end end end
 end
 Rebuild(self)
end
local function ClearTree(self) TreeData(self,nil) end
local function ReleaseChoices(self)
 if self.released then return end
 self:Clear()
 self.select,self.match=nil,nil
 if self.search then self.search:Release() end
 Shutdown(self)
end
function F.Tree(ui,parent,options)
 local o=options or H.empty
 local f=View(ui,parent,o,0,InitChoice,RenderChoice,ResetChoice)
 f.tree,f.indent,f.select=true,H.Measure(ui,o.indent or "treeIndent"),o.onSelect
 f.open,f.lookup,f.flat,f.depths,f.pendingKeys={},{},{},{},{}
 f.SetItems,f.Toggle,f.Clear,f.Release=TreeData,Toggle,ClearTree,ReleaseChoices
 f:SetItems(o.items,o.expanded)
 return f
end

local function Query(self,text)
 local n=0
 local match=self.match
 local previous=self._query
 local source=not match and previous and previous~="" and text:sub(1,#previous)==previous and self.flat or self.items
 self._query=not match and text or nil
 for i=1,#source do
  local d=source[i]
  if text=="" or (match and match(d,text)) or (not match and (d.search or d.label):find(text,1,true)) then
   n=n+1;self.flat[n]=d
  end
 end
 for i=n+1,#self.flat do self.flat[i]=nil end
 self.grid:SetCount(n,0)
end
local function Filter(text,field) Query(field:GetParent(),text) end
local function RunFirst(box)
 local self=box:GetParent():GetParent()
 if not self.select or self._ui:IsHiding() then return end
 for i=1,#self.flat do
  local d=self.flat[i]
  if not d.disabled then self.select(d.key,d,self);return end
 end
end
local function Commands(self,items)
 if self.released then return end
 self._query=nil;self.items=items or H.empty;Query(self,self.search.box:GetText() or "")
end
local function ClearCommands(self)
 if self.released then return end
 self.search:SetValue("");Commands(self,nil)
end
local function PaletteSize(self,w,h)
 self.search:SetWidth(w);Fit(self,w,h)
end
function F.CommandPalette(ui,parent,options)
 local o=options or H.empty
 local f=View(ui,parent,o,ui._tokens.fieldHeight+ui._tokens.controlGap,InitChoice,RenderChoice,ResetChoice)
 f.select,f.match,f.flat=o.onSelect,o.match,{}
 f.search=ui.C.SearchBox(f,f:GetWidth(),o.placeholder,Filter)
 f.search:SetPoint("TOPLEFT");f.search.box:HookScript("OnEnterPressed",RunFirst)
 f:SetScript("OnSizeChanged",PaletteSize)
 f.SetItems,f.Clear,f.Release=Commands,ClearCommands,ReleaseChoices
 f:SetItems(o.items)
 return f
end

-- Bounded log. Batch ingestion writes all records, then presents once.
local function LogInit(cell,grid)
 local f=grid.owner
 cell.label=f._ui.C.Text(cell,"",f.font,"text")
 cell.label:SetAllPoints(cell);cell.label:SetWordWrap(false)
end
local function LogPaint(cell,i,grid)
 local f=grid.owner
 local slot=(f.head+i-2)%f.limit+1
 f._ui:SetText(cell.label,f.lines[slot])
 f._ui:Color(cell.label,f.colors[slot])
end
local function Write(self,text,color)
 local slot=(self.head+self.count-1)%self.limit+1
 self.lines[slot]=tostring(text or "")
 self.colors[slot]=color and H.Color(self._ui,color) or self.default
 if self.count==self.limit then self.head=self.head%self.limit+1;return 1 end
 self.count=self.count+1;return 0
end
local function Present(self,dropped)
 local g=self.grid
 local follow=g.pixelOffset>=g.maxOffset
 local offset=max(0,g.pixelOffset-dropped*g.pitch)
 g:SetCount(self.count,follow and "end" or offset,dropped==0)
end
local function Append(self,text,color)
 if self.released then return end
 Present(self,Write(self,text,color))
end
local function AppendBatch(self,lines,color)
 if self.released or #lines==0 then return end
 local n=0
 for i=1,#lines do n=n+Write(self,lines[i],color) end
 Present(self,n)
end
local function ClearLog(self)
 self.head,self.count=1,0
 wipe(self.lines);wipe(self.colors);self.grid:Clear()
 for _,cell in pairs(self.grid.cells) do self._ui:SetText(cell.label,"") end
end
local function ReleaseLog(self)
 if self.released then return end
 ClearLog(self);Shutdown(self)
end
function F.LogView(ui,parent,options)
 local o=options or H.empty
 local f=View(ui,parent,o,0,LogInit,LogPaint)
 f.head,f.count,f.lines,f.colors=1,0,{},{}
 f.limit=floor(H.Measure(ui,o.capacity or "logCapacity"))
 if f.limit<1 then error("invalid log capacity",2) end
 f.default,f.font=H.Color(ui,o.color or "text"),o.font or "caption"
 f.Append,f.AppendBatch,f.Clear,f.Release=Append,AppendBatch,ClearLog,ReleaseLog
 return f
end
