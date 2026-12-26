local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local SolidColor,VertexColor=Library._SolidColor,Library._VertexColor
local attachStyles=Library.AttachStyles
local SetEditValue=Library._SetEditValue
local function SyncText(box,field,text,user,notify)
 local changed=box._lycheeChanged
 local empty=text==""
 if changed then
  if text==box._lycheeText then return end
  box._lycheeText=text
 end
 local toggled=box._lycheeEmpty~=empty
 if toggled then
  box._lycheeEmpty=empty
  if field.placeholder then field.placeholder:SetShown(empty) end
 end
 if changed then changed(field,text,user,notify,toggled) end
end
local function EditFocus(box)
 local field=box._lycheeEdit
 if field then field:SetFocused(true) end
end
local function EditBlur(box)
 local field=box._lycheeEdit
 if field then field:SetFocused(false) end
end
local function EditEnter(box)
 local field=box._lycheeEdit
 if field and not box:HasFocus() then field:SetFocused(false,true) end
end
local function EditLeave(box)
 if not box:HasFocus() then EditBlur(box) end
end
local function EditEscape(box) box:ClearFocus() end
local function EditHide(box)
 box:ClearFocus()
 EditBlur(box)
end
function Library.CreateComponents(UI,C)
local T,client=UI._tokens,UI.Client
C=C or {}
C.listRightInset=T.scrollWidth+T.scrollGap
local function Hook(frame,script,callback) frame:HookScript(script,callback) end
local editLineMeasure
local function Value(value) return UI:ResolveValue(value) end
local function FontStyle(label)
 local style=UI.fontStyles[label]
 if not style then style={};UI.fontStyles[label]=style end
 return style
end
local ApplyLineHeight
local function UpdateFont(label,ui,dirty)
 local style=ui.fontStyles[label]
 local owner=label._lycheeElementOwner
 if not style or owner and not owner:IsOwned() or ui.options.ownsText and not ui.options.ownsText(label) then return end
 if style.size and (dirty.font or dirty[style.size] or dirty.fontSizeDelta) then
  local path=ui.fontPath
  if label._lycheeWeight then path=ui.options.fontWeights and ui.options.fontWeights[label._lycheeWeight] or path end
  if C.FixedValue and (label._lycheeFixedRecords or label._lycheeGlyph) then path=C.FixedValue(label,"font",path) end
  label:SetFont(path,ui:GetFontSize(style.size),style.flags)
 end
 if style.lineHeight then
  local fixed=style.singleLine and label:GetHeight()==style.appliedHeight
  ApplyLineHeight(label,style.lineHeight,fixed,C.FixedFontPreserve and C.FixedFontPreserve(label))
  style.appliedHeight=fixed and label:GetHeight() or nil
 end
 ui:_TokenLayout(label,true)
end
local function WatchFont(label,style)
 UI:_Watch(label,"type",UpdateFont,style.size,style.lineHeight,"font","fontSizeDelta","lineHeightDelta")
end
function C.DefaultFont(label,size,flags,preserve)
 size=size or "bodySize"
 local role=Library.TextStyles[size]
 local effective=UI:GetFontSize(size)
 local style=FontStyle(label)
 style.size,style.flags=role and role.fontSize or size,flags or ""
 local result=label:SetFont(UI.fontPath,effective,style.flags)
 if role then
  style.lineHeight=role.lineHeight
  ApplyLineHeight(label,style.lineHeight,style.singleLine,preserve)
  style.appliedHeight=style.singleLine and label:GetHeight() or nil
 end
 if UI._tokenLive then WatchFont(label,style) end
 return result
end
-- Fixed-style callers protect explicitly owned native derivatives with three
-- bits: spacing, text height and vertical justification. Ordinary setters use nil.
ApplyLineHeight=function(label,height,singleLine,preserve)
 height=UI:GetLineHeight(height)
 local kind=label:GetObjectType()
 if kind~="FontString" and kind~="EditBox" then error("LycheeUI.SetLineHeight expects a FontString or EditBox, got "..kind,2) end
 if not preserve or preserve%2==0 then
 label:SetSpacing(0)
 local nativeHeight
 if kind=="FontString" then
  nativeHeight=label:GetLineHeight()
 elseif kind=="EditBox" then
  if not editLineMeasure then
   editLineMeasure=UI.parent:CreateFontString(nil,"OVERLAY");editLineMeasure:Hide()
  end
  editLineMeasure:SetFont(label:GetFont());editLineMeasure:SetText("Ag");editLineMeasure:SetSpacing(0)
  nativeHeight=editLineMeasure:GetLineHeight()
 end
 label:SetSpacing(height-nativeHeight)
 end
 if singleLine then
  if not preserve or math.floor(preserve/2)%2==0 then label:SetHeight(height) end
  if not preserve or preserve<4 then label:SetJustifyV("MIDDLE") end
 end
end
function C.DefaultLineHeight(label,height,singleLine,preserve)
 UI:GetLineHeight(height)
 local style=FontStyle(label)
 style.lineHeight,style.singleLine=height,singleLine
 ApplyLineHeight(label,height,singleLine,preserve)
 style.appliedHeight=singleLine and label:GetHeight() or nil
 if UI._tokenLive then WatchFont(label,style) end
end
function C.SetFont(label,size,flags) return C.DefaultFont(label,size,flags) end
function C.SetLineHeight(label,height,singleLine) return C.DefaultLineHeight(label,height,singleLine) end
function C.SetTextStyle(label,role,singleLine)
 local definition=Library.TextStyles[role]
 if not definition then error("unknown text style: "..tostring(role),2) end
 C.SetFont(label,role)
 if singleLine~=nil then C.SetLineHeight(label,definition.lineHeight,singleLine) end
 return label
end
function C.RefreshFonts()
 for label,style in pairs(UI.fontStyles) do
  local owner=label._lycheeElementOwner
  if not owner or owner:IsOwned() then
  if not UI.options.ownsText or UI.options.ownsText(label) then
   if style.size then label:SetFont(UI.fontPath,UI:GetFontSize(style.size),style.flags) end
   if style.lineHeight then
    -- A caller may have changed a former single-line label to automatic height.
    local fixed=style.singleLine and label:GetHeight()==style.appliedHeight
    ApplyLineHeight(label,style.lineHeight,fixed,C.FixedFontPreserve and C.FixedFontPreserve(label))
    style.appliedHeight=fixed and label:GetHeight() or nil
   end
  end
  end
 end
end
function C.Text(parent,text,size,color,width,lineHeight)
 local label=parent:CreateFontString(nil,"OVERLAY")
 C.DefaultFont(label,size);label:SetShadowOffset(0,0);label:SetJustifyH("LEFT")
 if width then label:SetWidth(Value(width));if UI._tokenLive and type(width)=="string" then UI:_WatchSize(label,width) end end
 UI:Color(label,Value(color or "text"));UI:SetText(label,text)
 if lineHeight then C.DefaultLineHeight(label,lineHeight) end
 return label
end
function C.Fill(parent,color,layer)
 local texture=parent:CreateTexture(nil,layer or "BACKGROUND")
 texture:SetAllPoints();SolidColor(texture,Value(color))
 if UI._materials then texture._skinSolid=Value(color);UI:BindMaterials(texture,"Fill",{ink=texture}) end
 return texture
end
-- Bind only passive surfaces; child buttons, edits and sliders keep their input.
function C.Draggable(frame,options)
 options=options or {}
 local drag={frame=frame}
 frame:SetMovable(true)
 function drag:Stop()
  if not self.handle then return end
  frame:StopMovingOrSizing();self.handle=nil
  if frame==UI.frame then UI.Motion:CapturePosition();UI.Motion:SetPresence(1) end
  if options.onStop then options.onStop(frame) end
 end
 function drag:AddHandle(handle)
  handle:EnableMouse(true)
  Hook(handle,"OnMouseDown",function(_,button)
   if button~="LeftButton" then return end
   if UI:IsHiding() or (options.onStart and options.onStart(frame)==false) then return end
   if frame==UI.frame then UI.Motion:StopPresence();UI.Motion:CapturePosition();UI.Motion:SetPresence(1) end
   self.handle=handle;frame:StartMoving()
  end)
  Hook(handle,"OnMouseUp",function(_,button) if button=="LeftButton" then self:Stop() end end)
  Hook(handle,"OnHide",function() if self.handle==handle then self:Stop() end end)
 end
 drag:AddHandle(frame)
 Hook(frame,"OnHide",function() drag:Stop() end)
 return drag
end
local panelSides={"LEFT","RIGHT"}
local panelCorners={{"TOPLEFT",0,1,0,1},{"TOPRIGHT",1,0,0,1},{"BOTTOMLEFT",0,1,1,0},{"BOTTOMRIGHT",1,0,1,0}}
local Panel={_lycheePanel=true}
local materialized={__index=Panel}
local MaterializePanel
Panel.__index=function(panel,key)
 if key=="regions" then return MaterializePanel(panel) end
 return Panel[key]
end
local capsuleScale=8/math.log(2)
local function CapsuleCell(panel,w,h)
 if h<=0 or h>52 or w<h or panel.radius<h/2 or w>15*h then return end
 return math.min(31,math.floor(.5+math.log(w/h)*capsuleScale))
end
local function EndCell(r,h)
 if r>0 and h>0 and (h<=52 or r<=12 and h<=64) then return Library.PanelEndCells[h/r] end
end
-- Use the same partition for new and resized controls, including theme resets.
function Panel:_Pieces(w,h)
 if self.radius==0 then return 1 end
 local cell=CapsuleCell(self,w,h)
 if cell then return 1,cell end
 if h>0 and w>=math.min(h,self.radius*2) then
  local ends=EndCell(self.radius,h)
  if ends or self.radius>=h/2 and w>=h then return 3,ends end
 end
 return 7
end
local function SetEnds(panel,regions,cell)
 local left,right=regions[2],regions[3]
 if cell then
  if not panel.endCell then
   if not UI._ends then UI._ends=T.media.."rounded-ends.tga" end
   left:SetTexture(UI._ends);right:SetTexture(UI._ends)
  end
  local x=cell%4*.25+2/128
  local y=math.floor(cell/4)*.25+2/256
  left:SetTexCoord(x,x+28/128,y,y+60/256)
  right:SetTexCoord(x+28/128,x,y,y+60/256)
 else
  local file=T.media.."circle.tga"
  left:SetTexture(file);right:SetTexture(file)
  left:SetTexCoord(0,.5,0,1);right:SetTexCoord(.5,1,0,1)
 end
 panel.endCell,panel.placedRadius=cell,nil
end
function Panel:Place(width,height,parts,cell)
 local parent,regions,inset=self.parent,rawget(self,"regions"),self.inset
 if not regions or self.radius==0 and self.placedRadius==0 then return end
 local r=0
 if self.radius>0 or self.tile then
  width=width or parent._lycheeBodyWidth or parent:GetWidth()
  height=height or parent._lycheeBodyHeight or parent:GetHeight()
  r=math.max(0,math.min(self.radius,width/2-inset,height/2-inset))
 end
 if self.capsule and (self.radius>0 or self.tile) then
  if not parts then parts,cell=self:_Pieces(width-inset*2,height-inset*2) end
  if parts~=#regions or parts==1 and (cell~=nil)~=(self.tile~=nil) then
   MaterializePanel(self,width,height,parts,cell)
   return
  end
  if self.tile then
   local fill=regions[1]
   if self.tile~=cell then
    local x=(cell%2)*.5+2/512
    local y=math.floor(cell/2)/16+2/512
    fill:SetTexCoord(x,x+252/512,y,y+28/512);self.tile=cell
   end
   if self.placedRadius==nil then
    fill:ClearAllPoints();fill:SetPoint("TOPLEFT",inset,-inset);fill:SetPoint("BOTTOMRIGHT",-inset,inset)
   end
   self.placedRadius=r
   return
  end
 end
 local caps=regions[3] and not regions[4]
 if caps and r>0 then
  height=height-inset*2
  if cell~=self.endCell then SetEnds(self,regions,cell) end
 end
 if r==self.placedRadius then return end
 self.placedRadius=r
 regions[1]:ClearAllPoints()
 regions[1]:SetPoint("TOPLEFT",inset+r,-inset);regions[1]:SetPoint("BOTTOMRIGHT",-inset-r,inset)
 if not regions[2] then return end
 if r==0 then
  for i=2,#regions do regions[i]:Hide() end
  self.edgesHidden=true
  return
 end
 if self.edgesHidden then
  if self.shown then for i=2,#regions do regions[i]:Show() end end
  self.edgesHidden=nil
 end
 for i=2,#regions do regions[i]:ClearAllPoints() end
 if caps then
  local left,right=regions[2],regions[3]
  left:SetSize(r,height);left:SetPoint("LEFT",inset,0)
  right:SetSize(r,height);right:SetPoint("RIGHT",-inset,0)
  return
 end
 for i,side in ipairs(panelSides) do
  local edge=regions[i+1];edge:SetWidth(r);edge:SetPoint("TOP"..side,side=="LEFT" and inset or -inset,-inset-r);edge:SetPoint("BOTTOM"..side,side=="LEFT" and inset or -inset,inset+r)
 end
 for i,v in ipairs(panelCorners) do
  local corner=regions[i+3];corner:SetSize(r,r);corner:SetTexCoord(v[2],v[3],v[4],v[5]);corner:SetPoint(v[1],v[1]:find("LEFT") and inset or -inset,v[1]:find("TOP") and -inset or inset)
 end
end
function Panel:SetColor(value)
 if self.color~=value then Library._TrackColor(self,value,Panel.SetColor) end
 self.color=value
 if self._skinSource then value=self._skinSource.color or value end
 local r,g,b=value[1],value[2],value[3];local composed=self.alpha*(value[4] or 1)
 local regions=self._skinNine or rawget(self,"regions");if not regions then return end
 if r~=self.paintedR or g~=self.paintedG or b~=self.paintedB then
  local tint=client.splitAlpha and 1 or composed
  for i=1,#regions do regions[i]:SetVertexColor(r,g,b,tint) end
  if client.splitAlpha and composed~=(self.paintedAlpha or 1) then
   for i=1,#regions do regions[i]:SetAlpha(composed) end
  end
  self.paintedR,self.paintedG,self.paintedB,self.paintedAlpha=r,g,b,composed
 else self:SetAlpha(self.alpha) end
end
function Panel:SetColorTexture(...) self:SetColor({...}) end
function Panel:SetAlpha(value)
 self.alpha=value;local composed=value*((self._skinSource and self._skinSource.color or self.color)[4] or 1)
 local regions=self._skinNine or rawget(self,"regions");if not regions then return end
 if composed~=self.paintedAlpha then
  for i=1,#regions do regions[i]:SetAlpha(composed) end
  self.paintedAlpha=composed
 end
end
function Panel:GetAlpha() return self.alpha end
function Panel:SetShown(value)
 value=not not value
 local changed=value~=self.shown
 self.shown=value
 if self._skinNine then
  if changed then for i=1,#self._skinNine do local t=self._skinNine[i];t:SetShown(value and not t.collapsed) end end
  return
 end
 local regions=rawget(self,"regions")
 if not regions then
  if value then MaterializePanel(self) end
  return
 end
 if changed and not self.edgesHidden then
  for i=1,#regions do regions[i]:SetShown(value) end
 else
  for i=1,#regions do
   local visible=value and (i==1 or not self.edgesHidden)
   if regions[i]:IsShown()~=visible then regions[i]:SetShown(visible) end
  end
 end
end
function Panel:IsShown() if self._skinNine then return self.shown end;local regions=rawget(self,"regions");return regions and regions[1]:IsShown() or not regions and self.shown end
function Panel:Show() self:SetShown(true) end
function Panel:Hide() self:SetShown(false) end
function Panel:SetRadius(value)
 self.radius=Value(value)
 local regions=rawget(self,"regions")
 if regions and self.radius>0 and not regions[2] and not self.tile then MaterializePanel(self)
 else self:Place() end
 if self.syncRadius then self:syncRadius(self.radius) end
end
function Panel:SetInset(value) self.inset=Value(value);self.placedRadius=nil;self:Place() end
MaterializePanel=function(panel,width,height,count,cell)
 local regions=rawget(panel,"regions")
 local layer,sub=panel.layer or "BACKGROUND",panel.sublevel or -7
 if regions then
  layer,sub=regions[1]:GetDrawLayer()
  panel.placedRadius,panel.paintedR,panel.paintedAlpha=nil,nil,nil
 else
  regions={};rawset(panel,"regions",regions);setmetatable(panel,materialized)
 end
 if not count then
  count=panel.radius==0 and 1 or 7
  if panel.capsule and count==7 then
   height=height or panel.parent._lycheeBodyHeight or panel.parent:GetHeight()
   width=width or panel.parent._lycheeBodyWidth or panel.parent:GetWidth()
   count,cell=panel:_Pieces(width-panel.inset*2,height-panel.inset*2)
  end
 end
 -- WoW textures cannot be destroyed. Keep inactive pieces off the paint and
 -- material paths and reuse their masks and anchors on the next expansion.
 local spare=panel.spare
 if #regions>count then
  if not spare then spare={};panel.spare=spare end
  for i=#regions,count+1,-1 do
   regions[i]:Hide();spare[i]=regions[i];regions[i]=nil
  end
 end
 local old=#regions
 for i=old+1,count do
  local region=spare and spare[i]
  if region then
   spare[i]=nil;panel.paintedAlpha=-1
   if panel.shown and not panel._skinNine then region:Show() end
  else
   region=client:Unsnap(panel.parent:CreateTexture(nil,layer,nil,sub))
   if i>1 and regions[1]._lycheeNativeArt then region._lycheeNativeArt=true end
   if i>=4 then region.corner=true;region:SetTexture(T.media.."rounded-corner.tga") end
  end
  regions[i]=region
 end
 panel.edgesHidden,panel.endCell=nil,nil
 if count==1 and cell then
  if not UI._capsules then UI._capsules=T.media.."capsules.tga" end
  regions[1]:SetTexture(UI._capsules);panel.tile=-1
 else
  if old==0 or panel.tile then regions[1]:SetTexture(130871) end
  if panel.tile then regions[1]:SetTexCoord(0,1,0,1);panel.tile=nil end
  if count==3 then SetEnds(panel,regions,cell)
  elseif count==7 then
   for i=2,3 do
    regions[i]:SetTexture(130871)
    if old>=3 or spare then regions[i]:SetTexCoord(0,1,0,1) end
   end
  end
 end
 if client.splitAlpha==nil then client:ProbeTextureAlpha(regions[1]) end
 panel:Place(width,height,count,cell);panel:SetColor(panel.color)
 if not panel.shown then for _,region in ipairs(regions) do region:Hide() end end
 return regions
end
local function ResizePanels(parent,width,height)
 if parent._lycheeList then parent._lycheeBodyWidth,parent._lycheeBodyHeight=width,height end
 for _,visual in ipairs(parent._lycheeVisuals) do if visual._lycheePanel then visual:Place(width,height) end end
end
local function PanelGeometry(p,ui,dirty,record)
 if dirty[record.radius] then
  local r=Value(record.radius)
  if not C.OwnsStyle(p,"root","radius",r) and p.radius==record.r then p:SetRadius(r) end
  record.r=r
 end
 if dirty[record.inset] then p:SetInset(record.inset) end
end
local function CreatePanel(parent,color,radius,inset,layer,hidden,sublevel)
 local panel=setmetatable({parent=parent,alpha=1,radius=Value(radius or "panelRadius"),inset=Value(inset or 0),color=Value(color or "panel"),layer=layer,shown=not hidden},Panel)
 if sublevel then panel.sublevel=sublevel end
 if UI._tokenLive then
  local link=UI:_Watch(panel,"geometry",PanelGeometry,radius or "panelRadius",inset)
  if link then link.radius,link.inset,link.r=radius or "panelRadius",inset,panel.radius end
 end
 if UI._liveColors then Library._TrackColor(panel,panel.color,Panel.SetColor) end
 parent._lycheeVisuals=parent._lycheeVisuals or {};parent._lycheeVisuals[#parent._lycheeVisuals+1]=panel
 if not parent._lycheePanelSizeBound then parent._lycheePanelSizeBound=true;Hook(parent,"OnSizeChanged",ResizePanels) end
 if not hidden then MaterializePanel(panel) end

 return panel
end
function C.Panel(parent,color,radius,inset,layer)
 local p=CreatePanel(parent,color,radius,inset,layer,false)
 if UI._materials then UI:BindMaterials(p,"Panel",{surface=p}) end
 return p
end
function C._Pill(parent,color,radius)
 local panel=CreatePanel(parent,color,radius,nil,nil,true)
 panel.capsule=true
 panel:Show()
 return panel
end
local Shadow={}
Shadow.__index=Shadow
local shadowRadii={12,16,24,28}
function Shadow:SetRadius(value)
 self.radius=value or "windowRadius"
 local r=Value(self.radius)
 local closest=28
 for i=1,#shadowRadii do
  local candidate=shadowRadii[i]
  if math.abs(candidate-r)<math.abs(closest-r) then closest=candidate end
 end
 local extent=T.shadowExtent
 if closest==self.closest and extent==self.extent then return end
 self.closest,self.extent=closest,extent
 local parent,regions=self.parent,self.regions
 local corner=closest+extent
 local first=regions[1]
 if #regions==1 then
  first:SetTexture(self._skinSource and self._skinSource.file or T.media.."shadow-"..closest..".tga")
  if corner<64 and client:Slice(first,corner) then
   first:ClearAllPoints()
   first:SetPoint("TOPLEFT",-extent,extent);first:SetPoint("BOTTOMRIGHT",extent,-extent)
   self.sliced=true
   return
  end
  if self.sliced then
   first:Hide()
   regions[1]=client:Unsnap(parent:CreateTexture(nil,"BACKGROUND",nil,-8))
   self.sliced=nil
  end
  for i=2,9 do regions[i]=client:Unsnap(parent:CreateTexture(nil,"BACKGROUND",nil,-8)) end
  for i=1,9 do
   if self.alpha~=1 then regions[i]:SetAlpha(self.alpha) end
   if not self.shown then regions[i]:Hide() end
  end
 end
 local cut=corner/128
 local uv={0,cut,1-cut,1};local index=0
 for y=1,3 do for x=1,3 do
  index=index+1;local texture=regions[index]
  texture:SetTexture(self._skinSource and self._skinSource.file or T.media.."shadow-"..closest..".tga");texture:SetTexCoord(uv[x],uv[x+1],uv[y],uv[y+1]);texture:ClearAllPoints()
  if x~=2 and y~=2 then
   local anchor=(y==1 and "TOP" or "BOTTOM")..(x==1 and "LEFT" or "RIGHT")
   texture:SetSize(corner,corner);texture:SetPoint(anchor,parent,anchor,x==1 and -extent or extent,y==1 and extent or -extent)
  elseif x==2 and y~=2 then
   local vertical=y==1 and "TOP" or "BOTTOM";local offset=y==1 and extent or -extent
   texture:SetHeight(corner);texture:SetPoint(vertical.."LEFT",parent,vertical.."LEFT",closest,offset);texture:SetPoint(vertical.."RIGHT",parent,vertical.."RIGHT",-closest,offset)
  elseif y==2 and x~=2 then
   local horizontal=x==1 and "LEFT" or "RIGHT";local offset=x==1 and -extent or extent
   texture:SetWidth(corner);texture:SetPoint("TOP"..horizontal,parent,"TOP"..horizontal,offset,-closest);texture:SetPoint("BOTTOM"..horizontal,parent,"BOTTOM"..horizontal,offset,closest)
  else texture:SetPoint("TOPLEFT",parent,"TOPLEFT",closest,-closest);texture:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-closest,closest) end
 end end
end
function Shadow:SetAlpha(value)
 if self.alpha==value then return end
 self.alpha=value
 for i=1,#self.regions do self.regions[i]:SetAlpha(value) end
end
function Shadow:SetShown(value)
 value=not not value
 if self.shown==value then return end
 self.shown=value
 for i=1,#self.regions do self.regions[i]:SetShown(value) end
end
function Shadow:Show() self:SetShown(true) end
function Shadow:Hide() self:SetShown(false) end
local function ShadowGeometry(s)
 s:SetRadius(s.radius)
end
function C.Shadow(parent,radius)
 local regions={client:Unsnap(parent:CreateTexture(nil,"BACKGROUND",nil,-8))}
 local shadow=setmetatable({parent=parent,regions=regions,alpha=1,shown=true},Shadow)
 parent._lycheeVisuals=parent._lycheeVisuals or {};parent._lycheeVisuals[#parent._lycheeVisuals+1]=shadow
 shadow:SetRadius(radius)
 if UI._tokenLive then UI:_Watch(shadow,"geometry",ShadowGeometry,radius or "windowRadius","shadowExtent") end
 if UI._materials then UI:BindMaterials(shadow,"Shadow",{shadow=shadow}) end
 return shadow
end
local function PaintBorder(border,color)
 border.color=color
 for i=1,#border do
  local src=i<=4 and border.edgeArt or i>4 and border.cornerArt
  border[i]:SetVertexColor(unpack(src and src.color or color))
 end
end
local function BorderArt(border,src,slot)
 local edge=slot=="edge"
 if edge then border.edgeArt=src else border.cornerArt=src end
 for i=edge and 1 or 5,math.min(#border,edge and 4 or 8) do
  local t=border[i]
  if src then t:SetTexture(src.file)
  elseif edge then t:SetColorTexture(1,1,1,1)
  else t:SetTexture(T.media.."borders.tga") end
  if edge then if src and src.uv then t:SetTexCoord(unpack(src.uv)) else t:SetTexCoord(0,1,0,1) end end
  t:SetVertexColor(unpack(src and src.color or border.color))
 end
end
local function PlaceBorder(host)
 local border=host._lycheeBorder
 local r=host.radius or 0
 local w,h=host:GetWidth(),host:GetHeight()
 local half=math.max(0,math.min(w,h)*.5)
 r=math.min(r,half)
 local thickness=math.min(half,border.width)
 if border.r==r and border.thickness==thickness and border.w==w and border.h==h then return end
 border.r,border.thickness,border.w,border.h=r,thickness,w,h
 if thickness==0 then for i=1,#border do border[i]:Hide() end;return end
 r=r>0 and math.max(thickness,r) or 0
 local count=r>0 and 8 or 4
 for i=#border+1,count do
  local t=client:Unsnap(host:CreateTexture(nil,"OVERLAY",nil,5))
  if i<5 then t:SetColorTexture(1,1,1,1) else t:SetTexture(T.media.."borders.tga") end
  t:SetVertexColor(unpack(border.color));border[i]=t
  if i==4 and border.edgeArt then BorderArt(border,border.edgeArt,"edge") end
  if i==8 and border.cornerArt then BorderArt(border,border.cornerArt,"border") end
 end
 for i=1,4 do
  local t=border[i];t:ClearAllPoints()
  if i<=2 then
   local y=i==1 and "TOP" or "BOTTOM"
   t:SetHeight(thickness);t:SetPoint(y.."LEFT",host,y.."LEFT",r,0);t:SetPoint(y.."RIGHT",host,y.."RIGHT",-r,0)
   t:SetShown(w>2*r)
  else
   local x=i==3 and "LEFT" or "RIGHT";local gap=r>0 and r or thickness
   t:SetWidth(thickness);t:SetPoint("TOP"..x,host,"TOP"..x,0,-gap);t:SetPoint("BOTTOM"..x,host,"BOTTOM"..x,0,gap)
   t:SetShown(h>2*gap)
  end
 end
 if r==0 then for i=5,#border do border[i]:Hide() end;return end
 local cell=math.max(0,math.min(31,math.floor(thickness/r*32+.5)-1))
 local x,y=(cell%8)*64,math.floor(cell/8)*64
 for i=1,4 do
  local t=border[i+4];local corner=panelCorners[i]
  if not t._borderAnchored then t:SetPoint(corner[1],host,corner[1]);t._borderAnchored=true end
  t:SetSize(r,r)
  t:SetTexCoord((x+2+60*corner[2])/512,(x+2+60*corner[3])/512,(y+2+60*corner[4])/256,(y+2+60*corner[5])/256)
  t:Show()
 end
end
function C._Border(host,width,color)
 local border=host._lycheeBorder
 if not border then
  border={width=0};host._lycheeBorder=border
  Hook(host,"OnSizeChanged",PlaceBorder)
 end
 color=color or border.color or T.border
 if border.color~=color then PaintBorder(border,color);Library._TrackColor(border,color,PaintBorder) end
 if width then border.width=width end
 PlaceBorder(host)
 if UI._materials and not border._lycheeSkin then UI:BindMaterials(border,"Border",{border=border,edge=border},nil,BorderArt) end
end
function C._Shadow(host,alpha)
 local shadow=host._lycheeShadow
 if alpha>0 then
  if not shadow then shadow=C.Shadow(host,host.radius);host._lycheeShadow=shadow end
  shadow:SetAlpha(alpha);shadow:Show()
 elseif shadow then shadow:Hide() end
 host._lycheeShadowAlpha=alpha
end
function C._DecorationRadius(host,r)
 if host.SetRadius then host:SetRadius(r)
 else
  host.radius=r
  local panel=host._lycheeSurface
  if panel then panel:SetRadius(r) end
 end
 if host._lycheeBorder then PlaceBorder(host) end
 if host._lycheeShadow then host._lycheeShadow:SetRadius(r) end
end
function C._UtilitySurface(host)
 local panel=host._lycheeSurface
 if not panel then
  panel=CreatePanel(host,"transparent",host.radius or 0,0,"BACKGROUND",true)
  host._lycheeSurface=panel
 end
 return panel
end
local function InteractionState(self)
 local phase=not self:IsEnabled() and "disabled" or self._pressed and "pressed" or self._inside and "hover" or "rest"
 return phase,self.active==true or self._checked==true,self.expanded==true or self.focused==true
end
local function CancelPress(self)
 if self.pressedKey then self.pressCancelled=true end
 self._inside,self._pressed,self._checkBefore=nil,nil,nil
end
local ButtonMethods={}
local function PointerRefresh(self)
 -- The standard action only changes the feedback layer. Re-enter the full
 -- resolver as soon as a palette, variant or another style owns a channel.
 if not (self._lycheeSkin and self._lycheeSkin.stateful) and self.RefreshStyle==ButtonMethods.RefreshStyle and self._action and not self.active and not self.primary
  and not self.surfaceColors and not self.expanded and not self.focus and not self.icon
  and self.hoverColor=="rowHover" and not self.pressedColor and not self.hoverTextColor and not self.textColor
  and self.fill.color==T.control and self.fill.shown and self.fill.alpha==1 and not UI._motionJobs[self.fill]
  and not self._selectionDot and not self._lycheeFixedRecords and not self.label._lycheeFixedRecords
  and not rawget(self.hover,"_lycheeFixedRecords") and not rawget(self.fill,"_lycheeFixedRecords") then
  if self._lycheeSkin then self._lycheeSkin.code=self._pressed and 2 or self._inside and 1 or 0 end
  local panel=self.hover
  if UI._motionJobs[panel] then UI.Motion:Stop(panel) end
  if self._inside or self._pressed then
   local color=self._pressed and T.pressed or T.rowHover
   if panel.color~=color then panel:SetColor(color) end
   if panel.alpha~=1 then
    if UI.options.reducedMotion==true or T.feedbackDuration==0 then panel:SetAlpha(1)
    else UI.Motion:Alpha(panel,1,"feedbackDuration") end
   end
   if not panel.shown then panel:Show() end
  else
   if panel.shown then panel:Hide() end
   if panel.alpha~=0 then panel:SetAlpha(0) end
  end
  if self.label._color~=T.text then UI:Color(self.label,T.text) end
  return
 end
 if self.RefreshStyle==C._ProtectedRefresh and self._lycheeBusinessRefresh==ButtonMethods.RefreshStyle then return self:RefreshStyle(C._PointerEvent) else return self:RefreshStyle() end
end
local function Enter(self)
 if self._inside or not self:IsEnabled() then return end
 self._inside=true
 PointerRefresh(self)
end
local function Leave(self)
 if not self._inside and not self._pressed then return end
 CancelPress(self)
 PointerRefresh(self)
end
local function Press(self)
 if self._pressed or not self:IsEnabled() then return end
 self.pressedKey=self.targetKey or true
 self.pressCancelled=nil;self._pressed=true;PointerRefresh(self)
end
local function ReleasePress(self)
 if not self._pressed then return end
 self._pressed=nil;PointerRefresh(self)
end
local function Commit(self,button)
 local key,cancelled=self.pressedKey,self.pressCancelled
 self.pressedKey,self.pressCancelled=nil,nil
 if cancelled or (key and key~=(self.targetKey or true)) or not self:IsEnabled() or UI:IsHiding() then return end
 if self._lycheeAction then self._lycheeAction(self,button) end
end
local function HideButton(self)
 CancelPress(self);self.expanded=nil
 self:RefreshStyle(true)
 if UI.CloseMenuFor then UI:CloseMenuFor(self) end
end
local function Availability(self)
 local enabled=self:IsEnabled()
 if self._lycheeEnabled==enabled then return end
 self._lycheeEnabled=enabled
 if not enabled then
  CancelPress(self);self.expanded=nil
  if UI.CloseMenuFor then UI:CloseMenuFor(self) end
 end
 local alpha=enabled and 1 or T.disabledAlpha
 if not C.OwnsStyle(self,"root","alpha",alpha) then self:SetAlpha(alpha) end
 self:RefreshStyle(true)
end
local function SetAvailable(self,enabled)
 enabled=not not enabled
 if self:IsEnabled()~=enabled then self:SetEnabled(enabled) end
 -- Some client wrappers don't deliver OnEnable/OnDisable synchronously.
 if self._lycheeEnabled~=enabled then Availability(self) end
end
local function BindButton(b,action)
 b._lycheeAction=action
 b._lycheeEnabled=true
 b.GetInteractionState=InteractionState
 b.SetAvailable=SetAvailable
 b:SetScript("OnEnter",Enter);b:SetScript("OnLeave",Leave)
 b:SetScript("OnMouseDown",Press);b:SetScript("OnMouseUp",ReleasePress)
 b:SetScript("OnClick",Commit);b:SetScript("OnHide",HideButton)
 b:SetScript("OnDisable",Availability);b:SetScript("OnEnable",Availability)
end
UI._BindButton=BindButton
local function ButtonGeometry(b,ui,dirty,link)
 if dirty[link.radius] then
  local r=Value(link.radius)
  if not C.OwnsStyle(b,"root","radius",r) and b.radius==link.r then b:SetRadius(r) end
  link.r=r
 end
 if dirty.disabledAlpha and not b:IsEnabled() and not C.OwnsStyle(b,"root","alpha",T.disabledAlpha) then b:SetAlpha(T.disabledAlpha) end
 if link.inset and (dirty.buttonInset or dirty.buttonFontSize or dirty.buttonWidth) then
  local inset=math.min(T.buttonInset,math.max(0,(b:GetWidth()-T.buttonFontSize)/2))
  if not C.OwnsStyle(b,"label","points") then b.label:SetPoint("LEFT",inset,0);b.label:SetPoint("RIGHT",-inset,0) end
 end
end
local function WatchButton(b,width,height,radius,inset)
 UI:_WatchSize(b,width,height)
 UI:_DropTokens(b.fill,"geometry");UI:_DropTokens(b.hover,"geometry")
 local link=UI:_Watch(b,"button",ButtonGeometry,radius,"disabledAlpha",inset and "buttonInset",inset and "buttonFontSize",inset and "buttonWidth")
 link.radius,link.r,link.inset,link.width=radius,b.radius,inset,width
end
local function ButtonBase(parent,text,width,action)
 local b=CreateFrame("Button",nil,parent);b:SetSize(Value(width or "buttonWidth"),T.buttonHeight)
 b.label=C.Text(b,text,"font14");C.DefaultLineHeight(b.label,"line20",true);b.label:SetPoint("CENTER")
 BindButton(b,action)
 return b
end
 function ButtonMethods:RefreshStyle(immediate)
  local phase=InteractionState(self)
  if self._lycheeSkin then Library._MaterialState(self,phase,self.active or self._checked,self.expanded or self.focused) end
  local pressed=phase=="pressed"
  local inside=phase=="hover" or pressed
  local duration=not immediate and T.feedbackDuration or nil
  local colors=self.surfaceColors
  if self._variantPalette then colors[1],colors[2],colors[3]=T.secondaryContainer,T.refreshHover,T.secondaryPressed end
  if self._textVariantPalette then colors[1],colors[2],colors[3]=T.transparent,T.transparent,T.transparent end
  local darkChoice=self.isChoice and self.surfaceVariant=="dark"
  local fill=self.primary and (pressed and T.primaryPressed or inside and T.primaryHover or T.primary)
   or self.isChoice and (darkChoice and T.surfaceLow or T.selectBackground)
   or self.active and (self.variant=="text" and T.transparent or self.selectionColor and Value(self.selectionColor) or T.selected)
   or colors and Value(pressed and colors[3] or inside and colors[2] or colors[1]) or self._action and T.control or T.secondaryContainer
  local permanent=self.primary or self.isChoice or self._action or colors~=nil and not self._textVariantPalette
  local selected=self.active and self.selectionFill~=false
  if self._textVariantPalette then selected=false end
  local styled=self._lycheeStyleController and self._lycheeStyleController.hasOverrides
  local fixedFill=rawget(self.fill,"_lycheeFixedRecords") or styled and self._lycheeStyleController.slots.surface~=self.fill
  local ownFillColor=fixedFill and C.OwnsStyle(self,"surface","color",fill)
  local ownFillShown=fixedFill and C.OwnsStyle(self,"surface","shown",permanent or selected==true)
  local ownFillAlpha=fixedFill and C.OwnsStyle(self,"surface","alpha",(permanent or selected) and 1 or 0)
  if permanent then
   self.fill._selMotion=nil
   if not ownFillShown and not self.fill.shown then self.fill:Show() end
   if not ownFillAlpha and self.fill.alpha~=1 then self.fill:SetAlpha(1) end
   if not ownFillColor then
    if self._action and not self.primary and not colors then
     if UI._motionJobs[self.fill] then UI.Motion:Stop(self.fill) end
     if self.fill.color~=fill or fill~=T.control then self.fill:SetColor(fill) end
    else UI.Motion:Color(self.fill,fill,duration) end
   end
  else
   if not ownFillColor then self.fill:SetColor(fill) end
   if ownFillShown or ownFillAlpha then
    if not ownFillShown then self.fill:SetShown(selected) end
    if not ownFillAlpha then self.fill:SetAlpha(selected and 1 or 0) end
   elseif immediate then
    UI.Motion:Stop(self.fill);self.fill._selMotion=selected==true;self.fill:SetShown(selected);self.fill:SetAlpha(selected and 1 or 0)
   else UI.Motion:Selection(self.fill,selected==true,T.buttonSelectionDuration) end
  end
  local hovered=inside and not self.primary and not self.expanded and
    (self.isChoice or not colors or self.active and not self._textVariantPalette)
  local hoverColor=self.isChoice and not darkChoice and (pressed and T.selectPressed or T.selectHover)
   or self.active and not self.isChoice and not self._textVariantPalette and not ownFillColor
    and not self.selectionColor and self.hoverColor=="rowHover" and not self.pressedColor and (pressed and T.selectedPressed or T.selectedHover)
   or pressed and Value(self.pressedColor or "pressed") or Value(self.hoverColor)
  local fixedHover=rawget(self.hover,"_lycheeFixedRecords") or styled and self._lycheeStyleController.slots.hover~=self.hover
  local ownHoverShown=fixedHover and C.OwnsStyle(self,"hover","shown",hovered==true)
  local ownHoverAlpha=fixedHover and C.OwnsStyle(self,"hover","alpha",hovered and 1 or 0)
  local ownHoverColor=fixedHover and C.OwnsStyle(self,"hover","color",hoverColor)
  if hovered and (not ownHoverShown or C.FixedValue(self.hover,"shown",true)) then
   if not ownHoverColor then
    if UI._motionJobs[self.hover] then UI.Motion:Stop(self.hover) end
    if self.hover.color~=hoverColor or type(self.hoverColor)=="table" then self.hover:SetColor(hoverColor) end
   end
   if not ownHoverShown and not self.hover.shown then self.hover:Show() end
   if not ownHoverAlpha then if immediate or UI.options.reducedMotion==true and not UI._motionJobs[self.hover] then self.hover:SetAlpha(1) else UI.Motion:Alpha(self.hover,1,"feedbackDuration") end end
  else
   if not ownHoverAlpha and (self.hover.alpha~=0 or UI._motionJobs[self.hover]) then UI.Motion:Stop(self.hover);self.hover:SetAlpha(0) end
   if not ownHoverShown and self.hover.shown then self.hover:Hide() end
  end
  local textColor=self.primary and T.onPrimary or self.active and Value(self.selectedTextColor or "selectedText")
   or inside and Value(self.hoverTextColor or "text") or Value(self.textColor or "text")
  if self._textVariantPalette and not self.primary and inside then
   if pressed then textColor=T.text elseif self.active then textColor=Value(self.selectedTextColor or "selectedText") end
  end
  if not (styled or self.label._lycheeFixedRecords or self._lycheeFixedRecords) or not C.OwnsStyle(self,"label","color",textColor) then UI:Color(self.label,textColor) end
  if self.selectionMark==true and self.active and not self.mark and not self.isChoice then
   local mark=self._selectionDot
   if not mark then
    mark=self:CreateTexture(nil,"OVERLAY");self._selectionDot=mark
    mark:SetSize(T.buttonMarkSize,T.buttonMarkSize)
    mark:SetPoint("LEFT",T.selectionMarkInset,0)
    mark:SetTexture(T.media.."circle.tga")
   end
   local tint=self.primary and T.onPrimary or T.brand
   if self._markTint~=tint then VertexColor(mark,tint);self._markTint=tint end
   if not mark:IsShown() then mark:Show() end
  elseif self._selectionDot and self._selectionDot:IsShown() then self._selectionDot:Hide() end
  if self.icon and self.icon.SetSelected and self._iconSelection~=false then self.icon:SetSelected(self.active,inside) end
  if self.focus then self.focusInner:SetColor(darkChoice and T.surfaceLow or T.selectBackground);self.focus:SetShown(self.expanded==true);self.focusInner:SetShown(self.expanded==true) end
 end
 function ButtonMethods:SetPrimary(value)
  value=value==true;if self.primary==value then return end
  self.primary=value;self:RefreshStyle(true)
 end
 function ButtonMethods:SetActive(value)
  value=value==true;if self.active==value then return end
  self.active=value;if self:IsVisible() then PointerRefresh(self) else self:RefreshStyle(true) end
 end
 function ButtonMethods:SetSurfaceColors(rest,hover,pressed) self._variantPalette,self._textVariantPalette=nil,nil;self.surfaceColors=rest and {rest,hover or rest,pressed or hover or rest} or nil;self:RefreshStyle(true) end
 function ButtonMethods:SetTextColors(rest,hover,selected) self.textColor,self.hoverTextColor,self.selectedTextColor=rest,hover,selected;self:RefreshStyle(true) end
 function ButtonMethods:SetFeedbackColors(hover,pressed) self.hoverColor,self.pressedColor=hover or "rowHover",pressed;self:RefreshStyle(true) end
 function ButtonMethods:SetRadius(radius)
  radius=Value(radius);self.radius=radius;self.fill:SetRadius(radius);self.hover:SetRadius(radius)
  if self.focus then self.focus:SetRadius(radius);self.focusInner:SetRadius(math.max(0,radius-T.fieldRing)) end
 end
 function ButtonMethods:SetLabelStyle(size,lineHeight)
  C.SetFont(self.label,size);C.SetLineHeight(self.label,lineHeight,true)
 end
 function ButtonMethods:SetVariant(variant)
  self._action=nil;self.variant=variant;self.primary=variant=="primary";self.surfaceColors=nil;self._variantPalette,self._textVariantPalette=nil,nil
  self.hoverColor,self.pressedColor="rowHover",nil
  self.textColor,self.hoverTextColor,self.selectedTextColor="text","text","selectedText"
  self:SetHeight(T.buttonHeight);self:SetRadius(T.buttonRadius);self:SetLabelStyle("buttonFontSize","buttonLineHeight")
  if variant=="compact" then
   self:SetHeight(T.compactHeight);self:SetRadius(T.compactRadius);self:SetLabelStyle("compactSize","compactLineHeight");self.textColor="muted"
  elseif variant=="tonal" then self.surfaceColors={T.secondaryContainer,T.refreshHover,T.secondaryPressed};self._variantPalette=true
  elseif variant=="text" then
   self.surfaceColors={T.transparent,T.transparent,T.transparent};self._textVariantPalette=true;self.textColor,self.hoverTextColor,self.selectedTextColor="muted","brand","selectedText"
  end
  if UI._tokenLive and self._lycheeTokenLinks and self._lycheeTokenLinks.button then
   local link=self._lycheeTokenLinks.button
   WatchButton(self,link.width,variant=="compact" and "compactHeight" or "buttonHeight",variant=="compact" and "compactRadius" or "buttonRadius",link.inset)
  end
  if self._lycheeStyleController then self._lycheeStyleController:SetVariant(variant) end
  self:RefreshStyle(true)
 end
 function ButtonMethods:SetStyle(style)
  if style.selectionFill~=nil then self.selectionFill=style.selectionFill end
  if style.selectionMark~=nil then self.selectionMark=style.selectionMark end
  if style.variant then self:SetVariant(style.variant) end
  if style.selectionColor then self.selectionColor=style.selectionColor end
  if style.backed~=nil then self._action=style.backed end
  if style.height then self:SetHeight(Value(style.height)) end;if style.radius then self:SetRadius(style.radius) end
  if style.fontSize or style.lineHeight then
   local font=UI.fontStyles[self.label]
   self:SetLabelStyle(style.fontSize or font.size,style.lineHeight or font.lineHeight)
  end
  if style.surfaceColors then self:SetSurfaceColors(unpack(style.surfaceColors)) end
  if style.hoverColor or style.pressedColor then self:SetFeedbackColors(style.hoverColor or self.hoverColor,style.pressedColor or self.pressedColor) end
  if style.textColor or style.hoverTextColor or style.selectedTextColor then self:SetTextColors(style.textColor or self.textColor,style.hoverTextColor or self.hoverTextColor,style.selectedTextColor or self.selectedTextColor) end
  if style.selectionFill~=nil or style.selectionMark~=nil or style.backed~=nil or style.selectionColor then self:RefreshStyle(true) end
 end
 function ButtonMethods:SetExpanded(value)
  value=value==true;if self.expanded==value then return end
  self.expanded=value
  if self.expanded and not self.focus then
   -- Keep the label and arrow above surface batches when focus slices toggle.
   self.choiceForeground=CreateFrame("Frame",nil,self);self.choiceForeground:SetAllPoints(self)
   self.choiceForeground:SetFrameLevel(self:GetFrameLevel()+1)
   for _,region in ipairs({self:GetRegions()}) do
    local layer=region:GetDrawLayer()
    if layer=="ARTWORK" or layer=="OVERLAY" then region:SetParent(self.choiceForeground) end
   end
   self.focus=C.Panel(self,"focusBorder",self.radius or "fieldRadius")
   self.focusInner=C.Panel(self,T.selectBackground,math.max(0,(self.radius or T.fieldRadius)-T.fieldRing),T.fieldRing)
   if self._lycheeSkin then UI:_MaterialPart(self,"outline",self.focus);UI:_MaterialPart(self,"surface",self.focusInner) end
   for _,region in ipairs(self.focus.regions) do region:SetDrawLayer("BACKGROUND",-6) end
   for _,region in ipairs(self.focusInner.regions) do region:SetDrawLayer("BACKGROUND",-5) end
  end
  self:RefreshStyle(true)
 end
local function Button(parent,text,width,action,options,deferStyle)
 local b=ButtonBase(parent,text,width,action)
 C.DefaultFont(b.label,"buttonFontSize");C.DefaultLineHeight(b.label,"buttonLineHeight",true)
 b.fill=CreatePanel(b,"primary","buttonRadius",nil,nil,true)
 b.hover=CreatePanel(b,"rowHover","buttonRadius",nil,nil,true,-6)
 b.fill.capsule,b.hover.capsule=true,true
 b.hoverColor="rowHover"
 b.label:SetJustifyH("CENTER");b.label:SetWordWrap(false)
 if not deferStyle then
  b.label:ClearAllPoints()
  local inset=math.min(T.buttonInset,math.max(0,(b:GetWidth()-T.buttonFontSize)/2))
  b.label:SetPoint("LEFT",inset,0);b.label:SetPoint("RIGHT",-inset,0)
  if not options or not (options.variant or options.surfaceColors or options.recipe or options.classes) then
   b._action=true;b.fill:SetColor(T.control);b.fill:Show()
  end
 end
 for name,method in pairs(ButtonMethods) do b[name]=method end
 b.hover:SetAlpha(0)
 b:SetRadius(T.buttonRadius)

 if options then b:SetStyle(options) end
 if UI._tokenLive and not deferStyle then
  local compact=options and options.variant=="compact"
  WatchButton(b,width or "buttonWidth",options and options.height or compact and "compactHeight" or "buttonHeight",options and options.radius or compact and "compactRadius" or "buttonRadius",true)
 end
 if not deferStyle then C.Style(b,{recipe=options and options.recipe or "button",variant=b.variant,legacy=true,trackNative=true,slots={root=b,label=b.label,surface=b.fill,hover=b.hover}}) end
 if not deferStyle and options and options.classes then C.Classes(b,options.classes) end
 if not deferStyle and (UI._materials or options and options.materials) then UI:BindMaterials(b,"Button",{surface=b.fill,hover=b.hover},options and options.materials);Library._MaterialState(b,InteractionState(b)) end
 return b
end
function C.Button(parent,text,width,action,options) return Button(parent,text,width,action,options,false) end
-- Native buttons stay available to callers; the library owns their appearance.
function C.IconButton(parent,icon,size,action,options)
 options=options or {}
 local button=Button(parent,"",size or "buttonHeight",action,options,true)
 button._iconSelection=false
 button:SetHeight(Value(options.height or size or "buttonHeight"));button.label:Hide()
 if UI._tokenLive then WatchButton(button,size or "buttonHeight",options.height or size or "buttonHeight",options.radius or "buttonRadius") end
 local iconSize=Value(options.iconSize or "iconButtonSize")
 if icon then button.icon=C.Glyph(button,icon,iconSize)
 else button.icon=C.Icon(button,iconSize) end
 button.icon:SetPoint("CENTER")
 C.Style(button,{recipe=options.recipe or "iconButton",variant=button.variant,legacy=true,trackNative=true,slots={root=button,label=button.label,surface=button.fill,hover=button.hover,icon=button.icon}})
 if options.classes then C.Classes(button,options.classes) end
 if UI._materials or options.materials then UI:BindMaterials(button,"IconButton",{surface=button.fill,hover=button.hover},options.materials);Library._MaterialState(button,InteractionState(button)) end
 return button
end
function C.Surface(parent,options)
 options=options or {}
 local floating=options.variant=="floating"
 local surface=CreateFrame("Frame",nil,parent);surface:SetAllPoints(parent);surface:EnableMouse(false)
 surface:SetFrameLevel(math.max(0,parent:GetFrameLevel()-1))
 surface.restColor=Value(options.color or (floating and "floatingSurface" or "panel"))
 surface.hoverColor=Value(options.hoverColor or (floating and "floatingHover" or surface.restColor))
 surface.fill=C.Panel(surface,surface.restColor,options.radius or (floating and "floatingRadius" or "panelRadius"))
 function surface:SetHovered(value)
  self.hovered=value==true
  if self._lycheeSkin then Library._MaterialState(self,self.hovered and "hover") end
  local color=self.hovered and self.hoverColor or self.restColor
  if not C.OwnsStyle(self,"surface","color",color) then self.fill:SetColor(color) end
  if self._lycheeStyleController then self._lycheeStyleController:Apply(true) end
 end
 function surface:SetColors(rest,hover) options.color,options.hoverColor=rest,hover or rest;self.restColor,self.hoverColor=Value(rest),Value(hover or rest);self:SetHovered(self.hovered) end

 if UI._materials or options.materials then UI:BindMaterials(surface,"Surface",{surface=surface.fill},options.materials) end
 C.Style(surface,{recipe="surface",variant=options.variant,legacy=true,trackNative=true,slots={root=surface,surface=surface.fill}})
 return surface
end
function C.CheckMark(parent,color)
 local mark=CreateFrame("Frame",nil,parent);mark:SetSize(T.checkMarkWidth,T.checkMarkHeight);mark.strokes={}
 for _,stroke in ipairs({{5,-3,-1,-math.pi/4},{9,1.3,.5,math.pi/4}}) do
  local line=mark:CreateTexture(nil,"ARTWORK");line:SetSize(stroke[1],1.5)
  line:SetPoint("CENTER",stroke[2],stroke[3]);line:SetRotation(stroke[4]);mark.strokes[#mark.strokes+1]=line
 end
 function mark:SetColor(value) self.color=value;for _,line in ipairs(self.strokes) do SolidColor(line,value) end end
 mark:SetColor(Value(color or "onSecondaryContainer"))
 if UI._materials then
  for i=1,#mark.strokes do mark.strokes[i]._skinSolid=mark.color end
  UI:BindMaterials(mark,"CheckMark",{stroke=mark.strokes})
 end

 return mark
end
local function CheckDown(self)
 if not self._pressed and self:IsEnabled() then self._checkBefore=self:GetChecked()==true end
 Press(self)
end
function C.Checkbox(parent,onChange,options)
 options=options or {}
 local size=Value(options.size or "checkboxSize");local boxSize=Value(options.boxSize or "checkboxBoxSize")
 local check=CreateFrame("CheckButton",nil,parent);check:SetSize(size,size)
 check.fill=C.Panel(check,"surfaceHigh",options.radius or "checkboxRadius",(size-boxSize)/2)
 check.mark=C.CheckMark(check,"onPrimary");check.mark:SetPoint("CENTER")
 function check:RefreshStyle()
  local phase=InteractionState(self)
  self._checked=self:GetChecked()==true
  if self._lycheeSkin then Library._MaterialState(self,phase,self._checked) end
  local color=self._checked and (phase=="pressed" and T.primaryPressed or phase=="hover" and T.primaryHover or T.primary)
   or phase=="pressed" and T.outline or phase=="hover" and T.dim or T.controlOff
  if not C.OwnsStyle(self,"surface","color",color) then self.fill:SetColor(color) end
  if not C.OwnsStyle(self,"mark","shown",self._checked) then self.mark:SetShown(self._checked) end
 end
 function check:SetValue(value) self:SetChecked(value==true);self:RefreshStyle() end
 function check:GetValue() return self:GetChecked()==true end
 BindButton(check,function(self)
  local before=self._checkBefore
  self._checkBefore=nil
  if before~=nil and before==self:GetValue() then self:SetChecked(not before) end
  self:RefreshStyle()
  if onChange then onChange(self._checked,self) end
 end)
 check:SetScript("OnMouseDown",CheckDown)
 check:SetValue(false)

 if UI._materials or options.materials then UI:BindMaterials(check,"Checkbox",{surface=check.fill},options.materials) end
 C.Style(check,{recipe="checkbox",legacy=true,trackNative=true,slots={root=check,surface=check.fill,mark=check.mark}})
 return check
end
-- Visual field only: native/registered EditBoxes can be leased into this shell.
function C.Notice(parent,width,onClose)
 local frame=CreateFrame("Frame",nil,parent);frame:SetSize(Value(width),T.noticeHeight);frame.fill=C.Panel(frame,"notice","noticeRadius")
 if UI._materials then UI:BindMaterials(frame,"Notice",{surface=frame.fill}) end

 frame.text=C.Text(frame,"","font14","noticeText",Value(width)-T.noticeTextReserve,"line20");frame.text:SetPoint("LEFT",T.noticeInset,0);frame.text:SetJustifyH("LEFT");frame.text:SetWordWrap(true)
 frame.close=C.IconButton(frame,"close",T.noticeCloseSize,function() if onClose then onClose(frame) else frame:Hide() end end,{iconSize=12})
 frame.close:SetPoint("RIGHT",-T.noticeCloseInset,0)
 function frame:SetMessage(message,actionWidth)
  self.actionWidth=actionWidth or 0;message=message or "";self.text:SetWidth(self:GetWidth()-T.noticeTextReserve-(actionWidth or 0));UI:SetText(self.text,message)
  self:SetHeight(math.max(T.noticeHeight,math.ceil(self.text:GetStringHeight())+T.noticeVerticalPadding));self:SetShown(message~="")
 end

 frame:Hide();return frame
end
local function Field(parent,width,height,search,variant,deferStyle)
 local shell=CreateFrame("Frame",nil,parent);shell:SetSize(Value(width),Value(height or "fieldHeight"))
 local radiusRef=search and "searchRadius" or "fieldRadius"
 local radius=Value(radiusRef)
 local baseColor=variant=="modal" and T.surfaceLow or T.inputSurface
 local hoverColor=variant=="modal" and T.surfaceContainer or T.surfaceHighest
 local focusColor=variant=="modal" and T.field or T.fieldFocus
 if UI._tokenLive then UI:_WatchSize(shell,width,height or "fieldHeight") end
 shell.focus=CreatePanel(shell,"focusBorder",radius,nil,nil,true)
 shell.fill=C.Panel(shell,baseColor,radiusRef)
 function shell.fill:syncRadius(value)
  if not C.OwnsStyle(shell,"outline","radius",value) then shell.focus:SetRadius(value) end
  if shell.inner then shell.inner:SetRadius(math.max(0,value-T.fieldRing)) end
 end
 function shell:SetRadius(value) self.fill:SetRadius(value) end
 function shell:SetFocused(focused,hovered)
  self.focused=focused==true;self.hovered=hovered==true
  if self._lycheeSkin then Library._MaterialState(self,self.hovered and "hover",false,self.focused) end
  if not C.OwnsStyle(self,"outline","shown",self.focused) then self.focus:SetShown(self.focused) end
  local fillColor=self.focused and focusColor or self.hovered and hoverColor or baseColor
  if not C.OwnsStyle(self,"surface","color",fillColor) then self.fill:SetColor(fillColor) end
  -- 1px inner ring, without a constant bright border or outer glow.
  local ownFillShown=C.OwnsStyle(self,"surface","shown",not self.focused)
  if not ownFillShown then self.fill:Hide() end
  if self.inner then self.inner:Hide() end
  if self.focused then
   if not C.OwnsStyle(self,"outline","color",T.focusBorder) then self.focus:SetColor(T.focusBorder) end
   if not self.inner then
    self.inner=C.Panel(self,focusColor,math.max(0,self.fill.radius-T.fieldRing),T.fieldRing)
    if self._lycheeSkin then UI:_MaterialPart(self,"surface",self.inner) end
    -- Texture batching does not preserve creation order within a shared sublayer.
    for _,region in ipairs(self.inner.regions) do region:SetDrawLayer("BACKGROUND",-6) end
   end
   self.inner:Show()
  elseif not ownFillShown then self.fill:Show() end
  if self._lycheeStyleController then self._lycheeStyleController:Apply(true) end
 end
 function shell:SetBackdropColor(...) self.fill:SetColorTexture(...) end
 function shell:SetBackdropBorderColor(r,g,b,a) self.focus:SetColorTexture(r,g,b,a);self.focus:SetShown((a or 1)>0) end
 shell:SetScript("OnHide",function(self) self:SetFocused(false) end)

 if UI._materials then UI:BindMaterials(shell,deferStyle and "Edit" or "Field",{surface=shell.fill,outline=shell.focus}) end
 if not deferStyle then C.Style(shell,{recipe="field",legacy=true,trackNative=true,slots={root=shell,surface=shell.fill,outline=shell.focus}}) end
 return shell
end
function C.Field(parent,width,height,search,variant) return Field(parent,width,height,search,variant,false) end
function C._ObserveEdit(field,changed)
 local box=field._editBox
 local text=box:GetText() or ""
 -- A multiline input with only a placeholder need not retain the full text.
 box._lycheeEmpty=text==""
 box._lycheeText=changed and text or nil
 box._lycheeChanged=changed
 client:_ObserveEdit(field,SyncText)
end
local function ReleaseEdit(self)
 if self.released then return end
 self.released=true
 client:_ReleaseEdit(self)
 self._onQuery,self._onNumber=nil,nil
 self._editBox._lycheeChanged,self._editBox._lycheeText=nil,nil
 self._editBox:ClearFocus()
 for i=#UI.inputs,1,-1 do
  if UI.inputs[i]==self._editBox then table.remove(UI.inputs,i);break end
 end
 if self._lycheeElementContext then C.ReleaseElement(self) end
 local controller=self._lycheeStyleController
 if controller and controller.context==UI then controller:Release() end
 self:Hide();UI:_ReleaseColors(self)
end
local function EditPlaceholder(self,text)
 if self.released then return end
 if not self.placeholder then
  local box,multiline=self._editBox,self.scroll~=nil
  self.placeholder=C.Text(box,"","font14","muted",math.max(1,self:GetWidth()-T.editInset*2))
  C.DefaultLineHeight(self.placeholder,"line20",not multiline)
  self.placeholder:SetPoint(multiline and "TOPLEFT" or "LEFT",0,0)
  self.placeholder:SetWordWrap(multiline)
  if not box._lycheeSync then C._ObserveEdit(self) end
 end
 UI:SetText(self.placeholder,text)
 self.placeholder:SetShown(self._editBox._lycheeEmpty)
end
function C.Edit(parent,width,height,multiline,search,variant)
 local shell=Field(parent,width,height,search,variant,true)
 width,height=shell:GetWidth(),shell:GetHeight()
 local scroll=multiline and CreateFrame("ScrollFrame",nil,shell) or nil
 local box=CreateFrame("EditBox",nil,scroll or shell)
 C.DefaultFont(box,"font14");box:SetShadowOffset(0,0);UI:Color(box,T.text);box:SetAutoFocus(false)
 box:SetJustifyV(multiline and "TOP" or "MIDDLE");box:SetMultiLine(multiline==true);box:SetMaxLetters(0)
 if scroll then
  scroll:SetPoint("TOPLEFT",T.editInset,-T.editMultilineInset);scroll:SetPoint("BOTTOMRIGHT",-T.editInset,T.editMultilineInset)
  box:SetWidth(width-T.editInset*2);box:SetHeight(math.max(1,height-20));scroll:SetScrollChild(box)
  Hook(shell,"OnSizeChanged",function() box:SetWidth(math.max(1,shell:GetWidth()-T.editInset*2)) end)
  box:SetScript("OnCursorChanged",function(_,_,y,_,cursorHeight)
   local top=scroll:GetVerticalScroll();y=-y
   if y<top then scroll:SetVerticalScroll(y) elseif y+cursorHeight>top+scroll:GetHeight() then scroll:SetVerticalScroll(y+cursorHeight-scroll:GetHeight()) end
  end)
  scroll:EnableMouseWheel(true);scroll:SetScript("OnMouseWheel",function(self,delta) self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-delta*T.editScrollStep))) end)
 else box:SetPoint("TOPLEFT",T.editInset,-T.editVerticalInset);box:SetPoint("BOTTOMRIGHT",-T.editInset,T.editVerticalInset) end
 box._lycheeEdit=shell
 box:SetScript("OnEditFocusGained",EditFocus)
 box:SetScript("OnEditFocusLost",EditBlur)
 box:SetScript("OnEnter",EditEnter)
 box:SetScript("OnLeave",EditLeave)
 box:SetScript("OnEscapePressed",EditEscape)
 box:SetScript("OnHide",EditHide)
 shell.box,shell._editBox,shell.scroll,shell.SetValue=box,box,scroll,SetEditValue
 shell.SetPlaceholder=EditPlaceholder
 UI.inputs[#UI.inputs+1]=box
 shell.Release=ReleaseEdit
 C.Style(shell,{recipe="edit",legacy=true,trackNative=true,slots={root=shell,surface=shell.fill,outline=shell.focus,input=box}})
 return shell
end
local function NumberChanged(field,text,user,notify)
 if notify and field._onNumber then field._onNumber(text) end
end
function C.Number(parent,width,height,onChange)
 local shell=C.Edit(parent,width,height or "fieldHeight")
 shell.box:SetNumeric(true)
 shell._onNumber=onChange
 C._ObserveEdit(shell,NumberChanged)
 shell:SetPlaceholder("")
 return shell
end
function C.ChoiceTrigger(parent,width,action,options)
 local b=Button(parent,"",width,action,{variant="ghost"},false)
 b.label:SetJustifyH("LEFT");b:SetHeight(T.fieldHeight);b:SetRadius(T.fieldRadius);b.isChoice=true;b.fill:SetColor(T.selectBackground);b.fill:SetAlpha(1);b.fill:Show()
 b.label:ClearAllPoints();b.label:SetPoint("LEFT",T.choiceInset,0);b.label:SetWidth(math.max(0,b:GetWidth()-T.choiceReserve));b.label:SetWordWrap(false)
 Hook(b,"OnSizeChanged",function(self,value) self.label:SetWidth(math.max(0,value-T.choiceReserve)) end)
 b.arrows={}
 for i=1,2 do local arm=b:CreateTexture(nil,"ARTWORK");b.arrows[i]=arm;SolidColor(arm,T.muted);arm:SetSize(T.choiceArrowWidth,T.choiceArrowThickness);arm:SetPoint("CENTER",b,"RIGHT",i==1 and -T.choiceArrowOuter or -T.choiceArrowInner,0);arm:SetRotation(i==1 and -math.pi/4 or math.pi/4) end

 function b:SetValue(value,label) self.value=value;UI:SetText(self.label,label or tostring(value or "")) end
 function b:SetSurfaceVariant(value) self.surfaceVariant=value;self:RefreshStyle(true) end
 if options then b:SetStyle(options) end
 if UI._tokenLive then WatchButton(b,width,"fieldHeight","fieldRadius") end
 if UI._materials or options and options.materials then UI:BindMaterials(b,"ChoiceTrigger",{surface=b.fill,hover=b.hover},options and options.materials) end
 C.ProtectStyle(b)
 return b
end
function C.Choice(parent,width,entries,onChange)
 return C.ChoiceTrigger(parent,width,function(self)
  UI:OpenMenu(self,type(entries)=="function" and entries() or entries,function(value,label) self:SetValue(value,label);if onChange then onChange(value) end end,{kind="select",selectedValue=self.value})
 end)
end
function C.Check(parent,label,onChange)
 local b=ButtonBase(parent,label,180,function(self) self:SetValue(not self.value,true);if onChange then onChange(self.value) end end)
 b.label:ClearAllPoints();b.label:SetPoint("LEFT",T.switchLabelX,0)
 local track=CreateFrame("Frame",nil,b);track:SetSize(T.switchWidth,T.switchHeight);track:SetPoint("LEFT")
 track.bg=C.Panel(track,"surfaceHigh","switchRadius")
 local knob=CreateFrame("Frame",nil,track);knob:SetSize(T.switchKnobSize,T.switchKnobSize);knob:SetPoint("LEFT",T.switchInset,0);knob.bg=C.Panel(knob,"dim",10)
 function b:RefreshStyle(immediate)
  local phase=InteractionState(self)
  if self._lycheeSkin then Library._MaterialState(self,phase,self.value) end
  local inside,pressed=phase=="hover",phase=="pressed"
  local color=self.value and (pressed and T.primaryPressed or inside and T.primaryHover or T.primary)
   or pressed and T.secondaryPressed or inside and T.outline or T.controlOff
  if not C.OwnsStyle(self,"surface","color",color) then UI.Motion:Color(track.bg,color,not immediate and "feedbackDuration" or nil) end
 end
 function b:SetValue(value,animate)
  local old=self.value;self.value=value==true;self._checked=self.value
  if self.stateLabel then UI:SetText(self.stateLabel,self.value and (UI.L.on or "On") or (UI.L.off or "Off")) end
  if old==self.value then return end
  self:RefreshStyle(true);knob.bg:SetColor(self.value and T.onPrimary or T.dim)
  local x,size=self.value and T.switchActiveX or T.switchInset,self.value and T.switchActiveKnobSize or T.switchKnobSize
  knob:SetSize(size,size)
  if animate and old~=nil then UI.Motion:Switch(knob,old and T.switchActiveX or T.switchInset,x) else UI.Motion:Stop(knob);knob:ClearAllPoints();knob:SetPoint("LEFT",track,"LEFT",x,0);knob._slideX=x end
 end
 b:SetValue(false);b.track=track;b.knob=knob
 if UI._materials then UI:BindMaterials(b,"Check",{track=track.bg,thumb=knob.bg}) end
 if UI._tokenLive then
  UI:_Watch(b,"switch",function(target,ui)
   local t,k=target.track,target.knob
   t:SetSize(T.switchWidth,T.switchHeight)
   local x=target.value and T.switchActiveX or T.switchInset
   local size=target.value and T.switchActiveKnobSize or T.switchKnobSize
   UI.Motion:Stop(k);k:SetSize(size,size);k:SetPoint("LEFT",t,"LEFT",x,0);k._slideX=x
   target.label:SetPoint("LEFT",T.switchLabelX,0);ui:_TokenLayout(target)
  end,"switchWidth","switchHeight","switchActiveKnobSize","switchKnobSize","switchInset","switchActiveX","switchLabelX")
 end
 Hook(b,"OnHide",function(self)
  UI.Motion:Stop(knob)
  local x=self.value and T.switchActiveX or T.switchInset
  if knob._slideX~=x then knob:ClearAllPoints();knob:SetPoint("LEFT",track,"LEFT",x,0);knob._slideX=x end
 end)

 C.Style(b,{recipe="check",legacy=true,trackNative=true,slots={root=b,label=b.label,track=track,knob=knob,surface=track.bg,knobSurface=knob.bg}})
 return b
end

-- Remaining components below share this context and its finite motion driver.

-- Appearance for a native vertical scrollbar. Its owner supplies anchors,
-- content range and value callbacks; no extra driver or scroll state is added.
function C.ScrollBar(parent)
 local slider=CreateFrame("Slider",nil,parent);slider:SetOrientation("VERTICAL");slider:SetWidth(T.scrollWidth)
 slider:SetValueStep(1);slider:SetObeyStepOnDrag(true);slider:SetMinMaxValues(0,0)
 local thumb=slider:CreateTexture(nil,"ARTWORK");SolidColor(thumb,T.accent);thumb:SetSize(T.scrollWidth,T.scrollbarThumbHeight);slider:SetThumbTexture(thumb)
 slider.thumb=thumb
 if UI._tokenLive then UI:_WatchSize(slider,"scrollWidth");UI:_WatchSize(thumb,"scrollWidth","scrollbarThumbHeight") end
 if UI._materials then thumb._skinSolid=T.accent;UI:BindMaterials(slider,"ScrollBar",{thumb=thumb}) end

 return slider
end

-- Pixel virtual list: one clipped viewport, visible rows plus two spare rows.
-- offset stays an integer row index for older page callers; pixelOffset owns motion.
-- One passive visual layer moves; labels and button hit rectangles stay fixed.
local function NewMark(parent,height)
 local mark=parent:CreateTexture(nil,"ARTWORK")
 mark:SetTexture(T.media.."indicator.tga");VertexColor(mark,T.accent)
 mark:SetSize(T.selectionMarkWidth,height);mark:SetPoint("LEFT",T.selectionMarkInset,0)
 return mark
end
local function MarkHeight(height,style)
 if style and style.markHeight then return Value(style.markHeight) end
 if UI.options.theme and UI.options.theme.selectionMarkHeight or UI.themeDefaults.selectionMarkHeight then return T.selectionMarkHeight end
 local cap=style and style.singleLine and T.selectionMarkHeight or T.listMarkMax
 return math.max(1,math.min(height-4,cap,math.max(T.listMarkMin,math.floor(height*T.listMarkHeight/64+.5))))
end
local function RowHeight(row,height)
 row:SetHeight(height)
 local size=MarkHeight(height,row._lycheeList.rowStyle)
 if row.mark:GetHeight()~=size then row.mark:SetHeight(size) end
end
function C.Selection(parent,options)
 options=options or {}
 local frame=CreateFrame("Frame",nil,parent);frame:SetFrameLevel(parent:GetFrameLevel()+1);frame:EnableMouse(false)
 frame.fill=CreatePanel(frame,options.color or "selected",options.radius or "selectionRadius",nil,nil,true)
 frame.fill.capsule=true
 if options.mark then
  frame.mark=NewMark(frame,T.selectionMarkHeight)
 end
 if UI._materials or options.materials then UI:BindMaterials(frame,"Selection",{surface=frame.fill,mark=frame.mark},options.materials) end
 frame:Hide()
 function frame:Select(x,y,width,height,animate)
  if self.mark then
   local size=MarkHeight(height,self.markStyle or options)
   if self.mark:GetHeight()~=size then self.mark:SetHeight(size) end
  end
  local visible=self:IsShown()
  if animate==false then
   UI.Motion:Stop(self);self._selMotion=true;self:SetAlpha(1);self:Show()
  else UI.Motion:Selection(self,true,T.buttonSelectionDuration) end
  UI.Motion:Rect(self,x,y,width,height,visible and animate~=false and T.selectionMoveDuration or 0)
  if not self.fill.shown then self.fill:Show() end
 end
 function frame:Clear(animate)
  if animate and self:IsShown() then
   if self._selMotion~=false then UI.Motion:Stop(self);UI.Motion:Selection(self,false,T.buttonSelectionDuration) end
  else UI.Motion:FinishRect(self);UI.Motion:Stop(self);self._selMotion=nil;self:Hide() end
 end
 frame:SetScript("OnHide",function(self) UI.Motion:FinishRect(self);UI.Motion:Stop(self);self._selMotion=nil end)
 Hook(parent,"OnHide",function() frame:Clear() end)
 return frame
end
-- One opt-in work record per text-flow list; text indices contain numbers,
-- while native rows remain a viewport-sized physical pool.
local FlowWork={}
local flowMeta={__index=FlowWork}
local function FlowNumber(value,fallback,name)
 if value==nil then value=fallback else value=Value(value) end
 if type(value)~="number" or value<0 or value~=value or value==math.huge then error("list flow "..name.." must be finite and nonnegative",3) end
 return value
end
local function FlowRowAt(list,pixel)
 local offsets,indices=list.geometryOffsets,list.geometryIndices
 if not offsets or not indices or #indices==0 then return math.floor(pixel/list.rowHeight)+1 end
 local low,high=1,#indices
 while low<high do local middle=math.floor((low+high+1)/2);if offsets[indices[middle]]<=pixel then low=middle else high=middle-1 end end
 return indices[low]
end
function FlowWork:CaptureAnchor()
 local list=self.host;local index=FlowRowAt(list,list.pixelOffset or 0)
 self.anchorKey=list.ids and list.ids[index];self.anchorFallback=index
 self.anchorOffset=(list.pixelOffset or 0)-(list.geometryOffsets and list.geometryOffsets[index] or (index-1)*list.rowHeight)
 self.anchorItemsVersion=list._flowItemsVersion or 0
 if self.sourceItemsVersion==self.anchorItemsVersion then self.anchorIndex=index else self.anchorIndex=nil end
end
function FlowWork:Signature(save)
 local list=self.host;local label=list.rows[1].title;local opts=self.options
 local left=FlowNumber(opts.insetLeft,T.listTextInset,"insetLeft")
 local right=FlowNumber(opts.insetRight,math.max(0,T.listTextReserve-T.listTextInset-list.gutter),"insetRight")
 local width=math.max(1,list:GetWidth()-list.gutter-left-right)
 local path,size,flags=label:GetFont();local spacing=label:GetSpacing() or 0
 local top=FlowNumber(opts.paddingTop,T.listTextTop,"paddingTop");local bottom=FlowNumber(opts.paddingBottom,T.listTextTop,"paddingBottom")
 local minimum=FlowNumber(opts.minHeight,list.bodyHeight,"minHeight")
 if not save then return self.width==width and self.path==path and self.size==size and self.flags==flags and self.spacing==spacing and self.top==top and self.bottom==bottom and self.minimum==minimum end
 self.width,self.path,self.size,self.flags,self.spacing,self.top,self.bottom,self.minimum,self.left=width,path,size,flags,spacing,top,bottom,minimum,left
end
function FlowWork:Invalidate(reason,preserveAnchor)
 if self.released then return self end
 reason=reason or "content"
 if reason=="hide" or reason=="show" or reason=="size" then
  if self:Signature(false) then
   if self.dirty and UI._QueueLayout then UI:_QueueLayout(self,reason) end
   return self
  end
 end
 if not self.dirty and not preserveAnchor then self:CaptureAnchor() end
 self.dirty=true;self.generation=self.generation+1;self.cursor,self.clearOffset,self.clearIndex=nil,nil,nil;self.sourceIds=nil;self._notifyPending=false
 self.lastInvalidation=reason;self.host.geometryDirty=true
 if UI._QueueLayout then UI:_QueueLayout(self,reason) end
 return self
end
function FlowWork:CheckSignature()
 if not self:Signature(false) then self:Invalidate("metrics") end
end
function FlowWork:ConfigureRow(row)
 local label=row.title;local record=row._flowText
 if not record then
  local font=UI.fontStyles[label]
  record={singleLine=font and font.singleLine,wrap=label:CanWordWrap()};row._flowText=record
  C.DefaultLineHeight(label,font and font.lineHeight or "listTitleLineHeight",false)
  label:SetHeight(0);label:SetWordWrap(true);label:SetJustifyV("TOP")
 end
 local left=self.left or FlowNumber(self.options.insetLeft,T.listTextInset,"insetLeft");local top=self.top or FlowNumber(self.options.paddingTop,T.listTextTop,"paddingTop")
 if record.left~=left or record.top~=top then label:ClearAllPoints();label:SetPoint("TOPLEFT",left,-top);record.left,record.top=left,top end
 local width=self.width or math.max(1,self.host:GetWidth()-T.listTextReserve)
 if label:GetWidth()~=width then label:SetWidth(width) end
 if row.meta:IsShown() then row.meta:Hide() end
end
function FlowWork:RenderRow(row,key,index)
 local list=self.host;local generation=self.generation
 if list.render then list.render(row,key) end
 if self.released or list.flowText~=self or self.generation~=generation then return false end
 if row._lycheeElementContext then C.ApplyElement(row) end
 self:ConfigureRow(row)
 local text=self.resolve(key,index)
 if self.released or list.flowText~=self or self.generation~=generation then return false end
 UI:SetText(row.title,text==nil and "" or tostring(text));return true
end
function FlowWork:StepLayout()
 if self.host and self.host._elementHeightConditions then UI:_PrepareListHeightConditions(self.host) end
 if self.released or not self.dirty then return true end
 local clock=client:ProfileClock()
 local started=clock and clock()
 local list=self.host
 if not list:IsVisible() or UI:IsHiding() then return false end
 if not self:Signature(false) and self.cursor then self:Invalidate("metrics") end
 if not self.cursor then
  self:Signature(true)
  for _,row in ipairs(list.rows) do self:ConfigureRow(row) end
  self.sourceIds=list.ids;self.sourceItemsVersion=list._flowItemsVersion or 0;self.sourceGeneration=self.generation
  self.cursor,self.total,self.visible=1,0,0
  self.gap=math.max(0,list.rowHeight-list.bodyHeight)
  self.offsets=self.offsets or {};self.indices=self.indices or {}
  self.oldOffsetsCount,self.oldIndicesCount=self.offsets._flowLength or #self.offsets,self.indices._flowLength or #self.indices
  self.offsets._flowLength,self.indices._flowLength=self.oldOffsetsCount,self.oldIndicesCount
  if self.anchorItemsVersion==self.sourceItemsVersion then self.anchorIndex=self.anchorFallback else self.anchorIndex=nil end
  if self.sourceIds and #self.sourceIds>0 then
   if not self.probe then
    self.probe=list._flowProbe or list:CreateFontString(nil,"OVERLAY");list._flowProbe=self.probe
    self.probe:Hide();self.probe:SetWordWrap(true)
   end
   self.probe:SetFont(self.path,self.size,self.flags);self.probe:SetSpacing(self.spacing);self.probe:SetWidth(self.width)
  end
 end
 local ids=self.sourceIds;local count=ids and #ids or 0;local generation=self.sourceGeneration
 local batch=FlowNumber(self.options.batchSize,128,"batchSize")
 if batch<1 or batch>512 or batch~=math.floor(batch) then error("list flow batchSize must be an integer from 1 to 512",2) end
 local timeBudget=FlowNumber(self.options.timeBudgetMs,2,"timeBudgetMs")
 if timeBudget<=0 or timeBudget>8 then error("list flow timeBudgetMs must be greater than 0 and at most 8",2) end
 local work=0;self.steps=self.steps+1
 while self.cursor<=count and work<batch and (work==0 or not started or clock()-started<timeBudget) do
  local index=self.cursor;local key=ids[index];local text=self.resolve(key,index)
  if self.released or self.generation~=generation or list.flowText~=self then return false end
  self.probe:SetText(text==nil and "" or tostring(text));local height=math.max(self.minimum,self.probe:GetStringHeight()+self.top+self.bottom)
  self.measurements=self.measurements+1
  if list.rowHeightResolver then height=list.rowHeightResolver(key,index,height) or height end
  if list.elementHeights then height=UI:ResolveListElementHeight(list,key,height,nil,index) end
  height=FlowNumber(height,nil,"row height")
  if self.released or self.generation~=generation or list.flowText~=self then return false end
  self.offsets[index]=self.total
  self.offsets._flowLength=math.max(self.offsets._flowLength,index)
  if height>0 then self.visible=self.visible+1;self.indices[self.visible]=index;self.indices._flowLength=math.max(self.indices._flowLength,self.visible);self.total=self.total+height+self.gap end
  if self.anchorKey~=nil and key==self.anchorKey and not self.anchorIndex then self.anchorIndex=index end
  self.cursor=index+1;work=work+1;self.indexWork=self.indexWork+1
  if not list:IsVisible() or UI:IsHiding() then self.lastBatch=work;self.maxBatch=math.max(self.maxBatch,work);return false end
 end
 if self.cursor>count then
  self.offsets[count+1]=self.total
  self.offsets._flowLength=math.max(self.offsets._flowLength,count+1)
  self.clearOffset=self.clearOffset or count+2;self.clearIndex=self.clearIndex or self.visible+1
  while self.clearOffset<=self.oldOffsetsCount and work<batch and (work==0 or not started or clock()-started<timeBudget) do self.offsets[self.clearOffset]=nil;self.clearOffset=self.clearOffset+1;work=work+1;self.indexWork=self.indexWork+1 end
  while self.clearIndex<=self.oldIndicesCount and work<batch and (work==0 or not started or clock()-started<timeBudget) do self.indices[self.clearIndex]=nil;self.clearIndex=self.clearIndex+1;work=work+1;self.indexWork=self.indexWork+1 end
 end
 self.lastBatch=work;self.maxBatch=math.max(self.maxBatch,work)
 if self.cursor<=count or self.clearOffset<=self.oldOffsetsCount or self.clearIndex<=self.oldIndicesCount then return false end
 if self.released or self.generation~=generation or list.flowText~=self then return false end
 self.offsets._flowLength,self.indices._flowLength=count+1,self.visible
 local oldOffsets,oldIndices=list.geometryOffsets,list.geometryIndices
 list.geometryOffsets,list.geometryIndices=self.offsets,self.indices
 self.offsets,self.indices=oldOffsets,oldIndices
 list.contentHeight=self.visible>0 and self.total-self.gap or 0;list.geometryGap=self.gap
 list.geometryStride,list.geometryBody=list.rowHeight,list.bodyHeight;list.geometryDirty=false
 self.cursor,self.clearOffset,self.clearIndex,self.sourceIds=nil,nil,nil,nil
 self.dirty=false;self.lastError=nil;self.commits=self.commits+1
 local anchor=math.min(count,math.max(1,self.anchorIndex or self.anchorFallback or 1))
 local body=math.max(0,(list.geometryOffsets[anchor+1] or 0)-(list.geometryOffsets[anchor] or 0)-self.gap)
 local within=math.min(self.anchorOffset or 0,math.max(0,body-.000001))
 UI.Motion:Stop(list);list.scrollTarget=nil
 list.pixelOffset=math.max(0,math.min((list.geometryOffsets[anchor] or 0)+within,math.max(0,list.contentHeight-list:GetHeight())))
 list.offset=FlowRowAt(list,list.pixelOffset)-1
 list:Refresh(true)
 if self.released or list.flowText~=self or self.generation~=generation then return false end
 if list._elementHeightConditions then UI:_CompleteListHeightGeometry(list) end
 self._notifyPending=true;return true
end
function FlowWork:NotifyLayout()
 if not self._notifyPending or self.released then return end
 self._notifyPending=false
 local list=self.host;local callback=self.onGeometryChanged
 if callback and list.notifiedContentHeight~=list.contentHeight then list.notifiedContentHeight=list.contentHeight;callback(list,list.contentHeight) end
end
function FlowWork:Release()
 if self.released then return end
 self.released=true;self.dirty=false;self._notifyPending=false
 if UI._ForgetWork then UI:_ForgetWork(self) end
 if self.probe then self.probe:SetText("");self.probe:Hide() end
 self.resolve,self.options,self.offsets,self.indices,self.sourceIds,self.anchorKey,self.onGeometryChanged=nil,nil,nil,nil,nil,nil,nil
 self.host,self.probe=nil,nil
end
local function PaintKey(self,key,paint)
 local rows=self.rows
 if not self.refreshing then
  local index=self._visibleIndex
  if not index then index={};self._visibleIndex=index end
  if not self._indexReady then
   for i=1,#rows do
    local row=rows[i]
    local id=row.key
    if id~=nil then
     if index[id]==nil then index[id]=row else index[id]=false end
    end
   end
   self._indexReady=true
  end
  local row=index[key]
  if row==nil then return 0 end
  if row then paint(row,key);return 1 end
 end
 local count=0
 for i=1,#rows do
  local row=rows[i]
  if row.key==key then paint(row,key);count=count+1 end
 end
 return count
end
function C.List(parent,width,height,rowHeight,onSelect,onHover,options)
 local list=CreateFrame("Frame",nil,parent);list:SetSize(width,height)
 local CreateRow,ApplyRowStyle
 local gutterExplicit=false
 list.bodyHeight=rowHeight or T.listRowHeight
 list.rows={};list.offset=0;list.pixelOffset=0;list.rowHeight=rowHeight or T.listRowHeight;list.viewportHeight=height;list.gutter=C.listRightInset
 list.recycleRows=options~=nil and options.recycleRows==true
 list.capacity=math.ceil(height/list.rowHeight);list.poolCapacity=list.capacity+2
 local clip=CreateFrame("ScrollFrame",nil,list);clip:SetPoint("TOPLEFT");clip:SetPoint("BOTTOMRIGHT",-C.listRightInset,0)
 local canvas=CreateFrame("Frame",nil,clip);canvas:SetSize(width-C.listRightInset,height+list.rowHeight*2);clip:SetScrollChild(canvas)
 list.clip,list.canvas=clip,canvas
 local slider=C.ScrollBar(list);slider:SetPoint("TOPRIGHT",0,-2);slider:SetPoint("BOTTOMRIGHT",0,2)
 list.slider=slider
 local function ClearRecycle()
  list._recycleOffset,list._recycleVisible,list._recycleRowHeight,list._recycleIds,list._recycleRender,list._recyclePixelOffset=nil,nil,nil,nil,nil,nil
 end
 local function ReverseRows(rows,first,last)
  while first<last do
   rows[first],rows[last]=rows[last],rows[first]
   first,last=first+1,last-1
  end
 end
 local function RotateRows(rows,count,delta)
  if delta==1 then
   local first=rows[1]
   for i=1,count-1 do rows[i]=rows[i+1] end
   rows[count]=first
  elseif delta==-1 then
   local last=rows[count]
   for i=count,2,-1 do rows[i]=rows[i-1] end
   rows[1]=last
  else
   local shift=delta>0 and delta or count+delta
   ReverseRows(rows,1,shift)
   ReverseRows(rows,shift+1,count)
   ReverseRows(rows,1,count)
  end
 end
 function list:GetElementKey(key,index)
  if key==nil then return nil end
  if self.rowElementKey then
   if not index then for position,value in ipairs(self.ids or {}) do if value==key then index=position;break end end end
   return self.rowElementKey(key,index)
  end
  return key
 end
 local function Variable() return list.flowText~=nil or list.rowHeightResolver~=nil or list.elementHeights==true end
 local function RowTop(index) return list.geometryOffsets and list.geometryOffsets[index] or (index-1)*list.rowHeight end
 local function FindRow(pixel)
  local offsets=list.geometryOffsets;if not offsets then return math.floor(pixel/list.rowHeight)+1 end
  local indices=list.geometryIndices;local low,high=1,#indices
  if high==0 then return 1,1 end
  while low<high do local middle=math.floor((low+high+1)/2);if offsets[indices[middle]]<=pixel then low=middle else high=middle-1 end end
  return indices[low],low
 end
 local function ClearGeometryRows()
  if list.geometryRows then for key in pairs(list.geometryRows) do list.geometryRows[key]=nil end end
  if list._elementHeightRecord then list._elementHeightRecord.key=nil end
 end
 local function BuildGeometry()
  if list._elementHeightConditions then UI:_PrepareListHeightConditions(list) end
  if list.flowText then list.flowText:CheckSignature();return end
  local variable=Variable()
  if not variable then
   if list.geometryOffsets then
    for index,row in ipairs(list.rows) do RowHeight(row,list.bodyHeight);row:SetPoint("TOPLEFT",0,-(index-1)*list.rowHeight) end
    canvas:SetHeight(list:GetHeight()+list.rowHeight*2)
   end
   list.geometryOffsets=nil;list.geometryIndices=nil;list.geometryDirty=false;ClearGeometryRows();return
  end
  if not list.geometryDirty and list.geometryStride==list.rowHeight and list.geometryBody==list.bodyHeight then return end
  local offsets=list._geometryOffsets or {};list._geometryOffsets=offsets;list.geometryOffsets=offsets
  local rows=list.geometryRows or {};list.geometryRows=rows;for key in pairs(rows) do rows[key]=nil end
  for _,row in ipairs(list.rows) do if row.key then rows[row.key]=row end end
  local gap=math.max(0,list.rowHeight-list.bodyHeight);local top=0;local count=list.ids and #list.ids or 0
  local indices=list._geometryIndices or {};list._geometryIndices=indices;list.geometryIndices=indices;local visible=0
  for index=1,count do
   local key=list.ids[index];local height=list.bodyHeight
   if list.rowHeightResolver then height=list.rowHeightResolver(key,index,height) or height end
   if list.elementHeights then height=UI:ResolveListElementHeight(list,key,height,rows[key],index) end
   if type(height)~="number" or height<0 or height~=height or height==math.huge then error("list row height must be finite and nonnegative",2) end
   offsets[index]=top
   if height>0 then visible=visible+1;indices[visible]=index;top=top+height+gap end
  end
  offsets[count+1]=top;for index=#offsets,count+2,-1 do offsets[index]=nil end
  for index=#indices,visible+1,-1 do indices[index]=nil end
  ClearGeometryRows()
  list.contentHeight=visible>0 and top-gap or 0;list.geometryGap=gap;list.geometryStride,list.geometryBody=list.rowHeight,list.bodyHeight;list.geometryDirty=false
  if list._elementHeightConditions then UI:_CompleteListHeightGeometry(list) end
 end
 local function ContentHeight()
  BuildGeometry()
  local count=list.ids and #list.ids or 0
  return list.geometryOffsets and list.contentHeight or (count>0 and (count-1)*list.rowHeight+(list.flowText and list.bodyHeight or list.rows[1]._lycheeBodyHeight or list.rows[1]:GetHeight()) or 0)
 end
 function list:GetContentHeight() return ContentHeight() end
 local function MaxOffset()
  local overflow=ContentHeight()-list:GetHeight()
  return overflow>.01 and overflow or 0
 end
 function list:RefreshGeometry()
  if self.flowText then self.flowText:Invalidate("geometry") end
  self.geometryDirty=true
  if not self.refreshing then self:Refresh(true) end
 end
 function list:RowGeometryChanged()
  if Variable() then self:RefreshGeometry() end
 end
 function list:SetRowHeightResolver(resolve)
  if self.rowHeightResolver==resolve then return end
  if self.recycleRows then ClearRecycle() end
  self.rowHeightResolver=resolve;self:RefreshGeometry()
 end
 local function ResetSelectionShade(row)
  local panel=row._selectionShade
  if panel then
   row._selectionShade=nil
   if panel._shadeOwner==row then
    panel._shadeOwner=nil
    if not C.OwnsStyle(row,"selected","color",T.selected) then panel:SetColor(T.selected) end
   end
  end
 end
 local function Release(row,rebinding)
  if row._lycheeSkin then UI:ClearMaterials(row) end
  if row._selectionShade then ResetSelectionShade(row) end
  if row.pressedKey then row.pressCancelled=true end
  row.pressedKey=nil
  row._inside,row._pressed,row._selected=nil,nil,nil
  if row._elementCheckedOwned then row._checked=row._elementCheckedBaseline else row._checked=nil end
  row._elementCheckedOwned,row._elementCheckedBaseline=nil,nil
  if row._elementDisabledOwned then
   local enabled=row._elementEnabledBaseline
   row._elementDisabledOwned,row._elementEnabledBaseline=nil,nil
   if row:IsEnabled()~=enabled then row:SetEnabled(enabled) end
  end
  if row._lycheeElementContext and (not rebinding or not row._lycheeElementRegistered or UI.options.onRowRelease
    or not list.elementTemplate or not list.render and not list.flowText or UI.GetMenuAnchor and UI:GetMenuAnchor()) then C.RekeyElement(row,nil) end
  row._lycheeListIndex=nil
  row._boundIndex=nil
  row.key=nil
  if row.noteDot:IsShown() then row.noteDot:Hide() end
  if row.alternate.shown then row.alternate:Hide() end
  if row.hover.shown then row.hover:Hide() end
  if row.hover.alpha~=0 then row.hover:SetAlpha(0) end
  row._inside=nil;row._pressed=nil
  if UI._motionJobs[row.selected] then UI.Motion:Stop(row.selected) end
  if UI._motionJobs[row.mark] then UI.Motion:Stop(row.mark) end
  if UI._motionJobs[row.hover] then UI.Motion:Stop(row.hover) end
  row.selected._selMotion=nil
  if row.selected.alpha~=0 then row.selected:SetAlpha(0) end
  if row.selected.shown then row.selected:Hide() end
  row.mark._selMotion=nil
  if row.mark:GetAlpha()~=0 then row.mark:SetAlpha(0) end
  if row.mark:IsShown() then row.mark:Hide() end
  UI:ReleaseRow(row)
 end
 local function Leave(row)
  if not row._inside and not row._pressed and not row.pressedKey then UI:LeaveRow(row);return end
  if row._lycheeSkin then Library._MaterialState(row,nil,row._selected) end
  if row._selectionShade then ResetSelectionShade(row) end
  row._inside=nil;row._pressed=nil
  local fixed=rawget(row.hover,"_lycheeFixedRecords")
  local ownAlpha=fixed and C.OwnsStyle(row,"hover","alpha",0)
  local ownShown=fixed and C.OwnsStyle(row,"hover","shown",false)
  if not ownAlpha and UI._motionJobs[row.hover] then UI.Motion:Stop(row.hover) end
  if not ownShown and row.hover.shown then row.hover:Hide() end
  if not ownAlpha and row.hover.alpha~=0 then row.hover:SetAlpha(0) end
  if list.idleTextColor then UI:Color(row.title,row.key==list.selectedKey and T.selectedText or Value(list.idleTextColor)) end
  if row.symbol then UI:SetIconState(row.symbol,row.key==list.selectedKey,false) end
  if row.pressedKey then row.pressCancelled=true end
  UI:LeaveRow(row)
  local style=row._lycheeStyleController
  if style and style.hasOverrides then
   C._SyncStyleStates(style)
   style:Apply(true,nil,nil,true,true)
  end
 end
 local function Highlight(row,immediate)
  local selected=row.key==list.selectedKey and list.selectionFill~=false
  row._selected=selected==true
  if row._lycheeSkin then Library._MaterialState(row,InteractionState(row),row._selected) end
  local style=row._lycheeStyleController
  local styled=style and style.hasOverrides
  if styled then C._SyncStyleStates(style) end
  local pointing=row:IsEnabled() and row._hitVisible and (row._inside or row._pressed)
  local hovered=pointing and not selected
  if selected and pointing and list.hoverFill~=false and not list.hoverColor then
   local panel=list.selectionMotion and list.indicator and list.indicator.fill or row.selected
   local color=row._pressed and T.selectedPressed or T.selectedHover
   if (panel.color==T.selected or panel._shadeOwner) and not C.OwnsStyle(row,"selected","color",color) then
    row._selectionShade,panel._shadeOwner=panel,row
    if panel.color~=color then panel:SetColor(color) end
   end
  elseif row._selectionShade then ResetSelectionShade(row) end
  local visible=hovered and list.hoverFill~=false
  local hoverColor=row._pressed and T.pressed or list.hoverColor and Value(list.hoverColor) or T.rowHover
  local fixed=rawget(row.hover,"_lycheeFixedRecords") or styled and row._lycheeStyleController.slots.hover~=row.hover
  local ownColor=fixed and C.OwnsStyle(row,"hover","color",hoverColor)
  local ownShown=fixed and C.OwnsStyle(row,"hover","shown",visible==true)
  local ownAlpha=fixed and C.OwnsStyle(row,"hover","alpha",visible and 1 or 0)
  if visible and (not ownShown or C.FixedValue(row.hover,"shown",true)) then
   if not ownColor and (row.hover.color~=hoverColor or type(list.hoverColor)=="table") then row.hover:SetColor(hoverColor) end
   if not ownShown and not row.hover.shown then row.hover:Show() end
   if not ownAlpha then if immediate then UI.Motion:Stop(row.hover);row.hover:SetAlpha(1) else UI.Motion:Alpha(row.hover,1,T.selectionDuration) end end
  else
   if not ownAlpha and (row.hover.alpha~=0 or UI._motionJobs[row.hover]) then UI.Motion:Stop(row.hover);row.hover:SetAlpha(0) end
   if not ownShown and row.hover.shown then row.hover:Hide() end
  end
  if list.idleTextColor then
   local textColor=selected and T.selectedText or hovered and T.text or Value(list.idleTextColor)
   if not C.OwnsStyle(row,"label","color",textColor) then UI:Color(row.title,textColor) end
  end
  if styled then style:Apply(immediate,nil,nil,true,not immediate) end
 end
 local function ClipRow(row,key,top,height,scroll)
  if scroll and key==nil and not row._hitVisible and not row._inside then return end
  local body=row._lycheeBodyHeight
  if not body then body=row:GetHeight();row._lycheeBodyHeight=body end
  if scroll and row._fullHit and key~=nil and top>=0 and top+body<=height and not row._inside then return end
  local a=math.min(body,math.max(0,-top))
  local b=math.min(body-a,math.max(0,top+body-height))
  local left,right,oldA,oldB=row:GetHitRectInsets()
  if left~=0 or right~=0 or oldA~=a or oldB~=b then row:SetHitRectInsets(0,0,a,b) end
  row._hitVisible=key~=nil and a+b<body
  row._fullHit=row._hitVisible and a==0 and b==0
  if row:IsMouseEnabled()~=row._hitVisible then row:EnableMouse(row._hitVisible) end
  if row._inside and (not row._hitVisible or not clip:IsMouseOver() or not row:IsMouseOver()) then Leave(row) end
 end
 local function UpdateIndicator(self,selectionRow,selectionY)
  if self.indicator then
   if self.selectionMotion and selectionRow then
    local animate=self:IsVisible() and (self.indicatorKey~=self.selectedKey or self.indicatorOffset==self.offset)
    self.indicator:Select(0,selectionY,selectionRow:GetWidth(),selectionRow:GetHeight(),animate)
    self.indicator.fill:SetShown(self.selectionFill~=false)
    self.indicator.mark:SetShown(self.selectionMark~=false)
   else self.indicator:Clear(self:IsVisible() and self.indicatorOffset==self.offset) end
   self.indicatorKey,self.indicatorOffset=self.selectedKey,self.offset
  end
 end
 local function UpdateSelection(self,row,selected)
  local duration=not self:IsVisible() and 0 or nil
  UI.Motion:Selection(row.selected,selected and self.selectionFill~=false and not self.selectionMotion,duration)
  UI.Motion:Selection(row.mark,selected and self.selectionMark~=false and not self.selectionMotion,duration)
  Highlight(row,true)
  if row.symbol then UI:SetIconState(row.symbol,selected,row._inside==true) end
 end
 local function AnchorRows(self,rows,count,delta)
  local shift=self._windowShift or 0
  local start,stop=1,count
  if delta and self._slidingRows and self._previousShift+delta==shift then
   if delta>0 then start=count-delta+1 else stop=-delta end
  end
  for i=start,stop do rows[i]:SetPoint("TOPLEFT",0,-(shift+i-1)*self.rowHeight) end
 end
 local function WindowScroll(self,visible,height,firstTop)
  -- VirtualList uses two adjacent viewport windows. While staying inside
  -- a window, only newly bound rows need a new anchor. Legacy List keeps
  -- its original slot-relative anchors, as do variable and indicator rows.
  local shift,previousShift=0,self._windowShift or 0
  local windowed=not self.geometryOffsets and not self.indicator and not self.elementTemplate
  if windowed then
   shift=self.offset%visible
   if self._windowSize~=visible or self._windowStride~=self.rowHeight or self._windowHeight~=height then
    canvas:SetHeight(math.max(height+self.rowHeight*2,2*visible*self.rowHeight))
    self._windowSize,self._windowStride,self._windowHeight=visible,self.rowHeight,height
   end
  elseif self._windowSize then
   if not self.geometryOffsets then canvas:SetHeight(height+self.rowHeight*2) end
   self._windowSize=nil
  end
  self._windowShift=shift
  clip:SetVerticalScroll(self.pixelOffset-firstTop+shift*self.rowHeight)
  self._previousShift=previousShift
 end
 function list:Refresh(positionOnly,changedKeys,scroll)
  if self.refreshing then return end
  self.refreshing=true
  local ids=self.ids;local maximum=MaxOffset()
  if changedKeys and (Variable() or self.rowElementKey) then changedKeys=nil end
  local selectionRow,selectionY
  if self.offset~=FindRow(self.pixelOffset or 0)-1 then self.pixelOffset=RowTop(self.offset+1) or 0 end
  self.pixelOffset=math.max(0,math.min(self.pixelOffset or 0,maximum));self.offset=FindRow(self.pixelOffset)-1
  if self.scrollTarget and self.pixelOffset==maximum and self.scrollTarget>maximum then UI.Motion:Stop(self);self.scrollTarget=maximum end
  self.updating=true
  local minimum,currentMaximum=slider:GetMinMaxValues()
  if minimum~=0 or currentMaximum~=maximum then slider:SetMinMaxValues(0,maximum) end
  slider:SetValue(self.pixelOffset);self.updating=false
  if slider:IsShown()~=(maximum>0) then slider:SetShown(maximum>0) end
  local firstTop=RowTop(self.offset+1) or 0
  local visible=self.capacity+1;local firstVisible=1
  if self.geometryOffsets then
   local indices=self.geometryIndices
   local _,position=FindRow(self.pixelOffset);firstVisible=position
   local last=firstVisible
   while last<=#indices and RowTop(indices[last])<self.pixelOffset+self:GetHeight() do last=last+1 end
   visible=math.min(#indices-firstVisible+1,last-firstVisible+1)
   while self.poolCapacity<visible+1 do self.poolCapacity=self.poolCapacity+1;CreateRow(self.poolCapacity);if self.initializeRow then self.initializeRow(self.rows[self.poolCapacity]) end end
   visible=math.min(visible,self.poolCapacity)
   local last=indices[firstVisible+visible-1]
   local canvasHeight=math.max(self:GetHeight(),last and self.geometryOffsets[last+1]-firstTop-self.geometryGap or 0)
   if canvas:GetHeight()~=canvasHeight then canvas:SetHeight(canvasHeight) end
  end
  local height=self:GetHeight()
  if self._slidingRows then WindowScroll(self,visible,height,firstTop)
  else clip:SetVerticalScroll(self.pixelOffset-firstTop) end
  local previousPixel=self._recyclePixelOffset
  local pixelMoved=previousPixel~=nil and previousPixel~=self.pixelOffset
  if self.recycleRows and pixelMoved and UI.CloseMenuFor and UI.GetMenuAnchor then
   local menuAnchor=UI:GetMenuAnchor()
   if menuAnchor and (menuAnchor==self or menuAnchor._lycheeList==self) then UI:CloseMenuFor(menuAnchor) end
  end
  local rows=self.rows
  local rowCount=#rows
  if scroll and self._slice==self.offset and self._sliceSelection==self.selectedKey and
    ids and not self.geometryOffsets and not self.rowElementKey and not self.elementTemplate and not self.indicator then
   local stable=true
   for i=1,rowCount do
    local row=rows[i]
    local expectedKey=i<=visible and ids[self.offset+i] or nil
    if row.key~=expectedKey or (self.recycleRows and row._boundIndex~=(expectedKey~=nil and self.offset+i or nil)) then stable=false;break end
   end
   if stable then
    local origin=firstTop-self.pixelOffset
    for i=1,rowCount do
     local row=rows[i]
     if self.recycleRows and pixelMoved and (row.pressedKey or row._pressed) then
      if row.pressedKey then row.pressCancelled=true;row.pressedKey=nil end
      if row._pressed then row._pressed=nil;Highlight(row,true) end
     end
     ClipRow(row,row.key,row.key and origin+(i-1)*self.rowHeight or 0,height,true)
    end
    if self.recycleRows then self._recyclePixelOffset=self.pixelOffset end
    self.refreshing=nil
    return
   end
  end
  local selectionChanged=self._sliceSelection~=self.selectedKey
  local stableKeys=changedKeys and not selectionChanged and self._slice==self.offset and not self.rowElementState and not Variable()
  local recycleCount=math.min(visible,rowCount)
  local rotated=false
  local previousOffset=self._recycleOffset
  if self.recycleRows and positionOnly and not changedKeys and ids and not self.geometryOffsets and not Variable()
    and previousOffset~=nil and self._recycleIds==ids and self._recycleRender==self.render
    and self._recycleVisible==recycleCount and self._recycleRowHeight==self.rowHeight then
   local delta=self.offset-previousOffset
   if delta~=0 and math.abs(delta)<recycleCount then
    RotateRows(rows,recycleCount,delta)
    AnchorRows(self,rows,recycleCount,delta)
    rotated=true
   end
  end
  if not rotated and self._windowShift~=self._previousShift and not self.geometryOffsets then AnchorRows(self,rows,recycleCount) end
  if self.recycleRows then self._recycleOffset=nil end
  self._slice,self._sliceSelection=self.offset,self.selectedKey
  local origin=firstTop-self.pixelOffset
  for i=1,rowCount do
   local row=rows[i]
   local absolute=self.geometryIndices and self.geometryIndices[firstVisible+i-1] or self.offset+i
   local key=ids and i<=visible and ids[absolute] or nil
   local boundIndex=key~=nil and absolute or nil
   local rebound=row.key~=key or (self.recycleRows and row._boundIndex~=boundIndex)
   if stableKeys and not rebound and key and not changedKeys[key] and not row._inside and not row._pressed
     and not row.pressedKey and not (row._lycheeStyleController and row._lycheeStyleController.hasOverrides) and row:IsShown() then
    if self.indicator and key==self.selectedKey and self.render then selectionRow,selectionY=row,-(i-1)*self.rowHeight end
    ClipRow(row,key,origin+(i-1)*self.rowHeight,height,true)
   elseif rotated and not rebound then
    if key~=nil then
     if row._inside or row._pressed then Leave(row) end
     if row.pressedKey then row.pressCancelled=true;row.pressedKey=nil end
     if not row:IsShown() then row:Show() end
     if selectionChanged and (self.render or self.flowText) then
      UpdateSelection(self,row,key==self.selectedKey)
     end
     if self.indicator and key==self.selectedKey and (self.render or self.flowText) then selectionRow,selectionY=row,-(i-1)*self.rowHeight end
     ClipRow(row,key,origin+(i-1)*self.rowHeight,height,scroll)
    else
     if row:IsShown() then row:Hide() end
     ClipRow(row,nil,0,height)
    end
   else
    if rebound and self._indexReady then wipe(self._visibleIndex);self._indexReady=nil end
    if rebound then Release(row,key~=nil);row.key=key;if self.recycleRows then row._boundIndex=boundIndex end;if UI.CloseMenuFor then UI:CloseMenuFor(self) end
    elseif self.recycleRows and pixelMoved and (row.pressedKey or row._pressed) then
     if row.pressedKey then row.pressCancelled=true;row.pressedKey=nil end
     row._pressed=nil
    end
    if self.rowElementKey then row._lycheeListIndex=key~=nil and absolute or nil end
    if key and self.elementHeights and self.rowElementState then
     local checked=self.rowElementState(key,absolute,"checked")
     if checked~=nil then
      if not row._elementCheckedOwned then row._elementCheckedOwned=true;row._elementCheckedBaseline=row._checked end
      row._checked=checked==true
     end
     local disabled=self.rowElementState(key,absolute,"disabled")
     if disabled~=nil then
      if not row._elementDisabledOwned then row._elementDisabledOwned=true;row._elementEnabledBaseline=row:IsEnabled() end
      local enabled=disabled~=true;if row:IsEnabled()~=enabled then row:SetEnabled(enabled) end
     end
    end
    row.alternate:SetShown(key~=nil and self.alternateRows~=false and absolute%2==0)
    local wasShown=row:IsShown()
    if wasShown~=(key~=nil) then row:SetShown(key~=nil) end
    if key and self.geometryOffsets then
     local y=-(RowTop(absolute)-firstTop)
     local p,a,b,x,oldY=row:GetPoint()
     if type(a)=="number" then oldY=b end
     if p~="TOPLEFT" or oldY~=y then row:SetPoint("TOPLEFT",0,y) end
     local body=self.geometryOffsets[absolute+1]-self.geometryOffsets[absolute]-self.geometryGap
     if row:GetHeight()~=body then RowHeight(row,body) end
    end
    if key and (self.render or self.flowText) then
     if rebound or not positionOnly and (not changedKeys or changedKeys[key] or not wasShown) then
      if list.elementTemplate then local elementKey=list:GetElementKey(key,absolute);if not row._lycheeElementRegistered then C.Element(row,list.elementTemplate,{template=list.elementTemplate,key=elementKey,scope=list.elementScope,slots=list.elementRowSlots or row});row._lycheeElementRegistered=true else C.RekeyElement(row,elementKey,list.elementTemplate) end end
      if self.flowText then
       local flow=self.flowText;local ok,result=pcall(flow.RenderRow,flow,row,key,absolute)
       if not ok or not result then
        Release(row);row:Hide();self.refreshing=nil
        if not ok then flow:Invalidate("render error");error(result,0) end
        return
       end
      else if self.render then self.render(row,key) end;if row._lycheeElementContext then C.ApplyElement(row) end end
     end
     local selected=key==self.selectedKey
     UpdateSelection(self,row,selected)
     if selected then selectionRow,selectionY=row,-(RowTop(absolute)-firstTop) end
    end
    -- ScrollFrame clips pixels, while each button still owns its full hit rect.
    -- Keep partial rows visible and clickable only inside the clipped viewport.
    ClipRow(row,key,key and RowTop(absolute)-self.pixelOffset or 0,height)
   end
  end
  UpdateIndicator(self,selectionRow,selectionY)
  if self.recycleRows then
   if not self.geometryOffsets and not Variable() and ids then
    self._recycleOffset,self._recycleVisible,self._recycleRowHeight,self._recycleIds,self._recycleRender,self._recyclePixelOffset=self.offset,recycleCount,self.rowHeight,ids,self.render,self.pixelOffset
   else ClearRecycle() end
  end
  self.refreshing=nil
  if self.geometryDirty and not self.flowText then self:Refresh(true) end
  if Variable() and not self.flowText and options and options.onGeometryChanged then
   local height=ContentHeight()
   if self.notifiedContentHeight~=height then self.notifiedContentHeight=height;options.onGeometryChanged(self,height) end
  end
 end
 local scrollFrom,scrollElapsed=0,0
 local function ScrollStep(dt)
  scrollElapsed=math.min(T.scrollDuration,scrollElapsed+dt);local p=scrollElapsed/T.scrollDuration;p=1-(1-p)*(1-p)
  list.pixelOffset=scrollFrom+(list.scrollTarget-scrollFrom)*p;list.offset=FindRow(list.pixelOffset)-1;list:Refresh(true,nil,true)
  if list.flowText and list.flowText.dirty then list.flowText:CaptureAnchor() end
  return scrollElapsed==T.scrollDuration
 end
 function list:SetPixelOffset(value,animate)
  local target=math.max(0,math.min(value,MaxOffset()))
  UI.Motion:Stop(self);self.scrollTarget=target
  if target==self.pixelOffset or not animate or UI:IsReducedMotion() or T.scrollDuration==0 then self.pixelOffset=target;self.offset=FindRow(target)-1;self:Refresh(true,nil,true);if self.flowText and self.flowText.dirty then self.flowText:CaptureAnchor() end;return end
  scrollFrom,scrollElapsed=self.pixelOffset,0
  UI.Motion:Start(self,ScrollStep)
 end
 local function EnsureRows(height)
  local visible=math.ceil(height/list.rowHeight)
  if list.initializeRow then
   local required=math.min(visible,list.ids and #list.ids or 0)+2
   for i=list.poolCapacity+1,required do CreateRow(i);list.initializeRow(list.rows[i]) end
   list.poolCapacity=math.max(list.poolCapacity,required)
  end
  list.capacity=math.min(list.poolCapacity-1,visible)
 end
 function list:SetItems(ids,render,changedKeys,pixel)
  if self.released then return self end
  if self.recycleRows then ClearRecycle() end
  local flow=self.flowText;if flow then flow:CaptureAnchor() end
  local previousRender=self.render
  self.ids=ids;self.render=render;self.geometryDirty=true
  if self.elementTemplate or self._elementHeightConditions then UI:_SyncListHeightConditions(self) end
  -- Only content updates on a fixed list can reuse the same visible binding.
  if changedKeys and (previousRender~=render or Variable() or self.rowElementKey) then changedKeys=nil end
  if flow then
   self._flowItemsVersion=(self._flowItemsVersion or 0)+1
   self.geometryOffsets,self.geometryIndices=nil,nil
   flow:Invalidate("items",true)
  end
  EnsureRows(self:GetHeight())
  if pixel then
   UI.Motion:Stop(self)
   pixel=math.max(0,math.min(pixel,MaxOffset()))
   self.offset,self.pixelOffset,self.scrollTarget=FindRow(pixel)-1,pixel,pixel
  end
  self:Refresh(false,changedKeys)
 end
 function list:InvalidateTextGeometry(reason)
  if self.flowText then self.flowText:Invalidate(reason or "content") end
  return self
 end
 function list:LayoutFonts() self:InvalidateTextGeometry("font") end
 function list:SetRowTextResolver(resolve,flowOptions)
  if self.released then return self end
  if resolve~=nil and type(resolve)~="function" then error("row text resolver must be a function or nil",2) end
  if flowOptions~=nil and type(flowOptions)~="table" then error("row text options must be a table",2) end
  if self.recycleRows then ClearRecycle() end
  local previous=self.flowText
  if not resolve then
   if previous then
    previous:Release();self.flowText=nil;UI.fontLayouts[self]=nil
    self.geometryOffsets,self.geometryIndices=nil,nil;self.geometryDirty=true
    for index,row in ipairs(self.rows) do local record=row._flowText
     if record then
      local font=UI.fontStyles[row.title]
      local single=record.singleLine;if self.rowStyle and self.rowStyle.singleLine~=nil then single=self.rowStyle.singleLine end
      C.DefaultLineHeight(row.title,font and font.lineHeight or "listTitleLineHeight",single)
      row.title:SetWordWrap(record.wrap);row.title:SetHeight(single and UI:GetLineHeight(font and font.lineHeight or "listTitleLineHeight") or 0)
      row.title:ClearAllPoints();row.title:SetPoint("TOPLEFT",T.listTextInset,-T.listTextTop);row.meta:SetShown(true);row._flowText=nil
     end
     RowHeight(row,self.bodyHeight);row:SetPoint("TOPLEFT",0,-(index-1)*self.rowHeight)
     if self.rowStyle then ApplyRowStyle(row,self.rowStyle) end
    end
    self:Refresh()
   end
   return self
  end
  local opts=flowOptions or previous and previous.options or {}
  local batch=FlowNumber(opts.batchSize,128,"batchSize")
  if batch<1 or batch>512 or batch~=math.floor(batch) then error("list flow batchSize must be an integer from 1 to 512",2) end
  local timeBudget=FlowNumber(opts.timeBudgetMs,2,"timeBudgetMs")
  if timeBudget<=0 or timeBudget>8 then error("list flow timeBudgetMs must be greater than 0 and at most 8",2) end
  if previous then
   if previous.resolve==resolve and (flowOptions==nil or previous.options==flowOptions) then return self end
   local oldOptions=previous.options;previous.options=opts
   local ok,message=pcall(previous.Signature,previous,false)
   if not ok then previous.options=oldOptions;error(message,0) end
   previous:CaptureAnchor();previous.resolve=resolve;previous.options=flowOptions or previous.options
   previous:Invalidate("resolver",true);return self
  end
  local flow=setmetatable({host=self,mode="list-flow",resolve=resolve,options=opts,onGeometryChanged=options and options.onGeometryChanged,dirty=true,generation=1,steps=0,measurements=0,indexWork=0,maxBatch=0,commits=0},flowMeta)
  flow:Signature(true)
  self.flowText=flow;flow:CaptureAnchor()
  for _,row in ipairs(self.rows) do flow:ConfigureRow(row) end
  flow:Signature(true);self.geometryDirty=true;UI.fontLayouts[self]=true
  if UI._TrackWork then UI:_TrackWork(flow) end
  return self
 end
 function list:SetRowHeight(stride,bodyHeight,viewportHeight)
  if type(stride)~="number" or stride<=0 or stride~=stride or stride==math.huge then error("list row stride must be finite and positive",2) end
  local body=bodyHeight or self.rowStyle and Value(self.rowStyle.rowHeight) or stride
  if type(body)~="number" or body<0 or body~=body or body==math.huge then error("list row body height must be finite and nonnegative",2) end
  if self.recycleRows then ClearRecycle() end
  self.rowHeight=stride;self.bodyHeight=body;self._windowShift=nil;self._windowSize=nil
  if viewportHeight~=nil and self.viewportHeight~=viewportHeight then self.viewportHeight=viewportHeight;self:SetHeight(viewportHeight) end
  self.geometryDirty=true
  if self.flowText then self.flowText:Invalidate("row height") end
  if not Variable() then for index,row in ipairs(self.rows) do RowHeight(row,self.bodyHeight);row:SetPoint("TOPLEFT",0,-(index-1)*stride) end end
  EnsureRows(self:GetHeight());canvas:SetHeight(self:GetHeight()+stride*2)
  self:Refresh(true)
 end
 function list:SetRowInitializer(initialize)
  self.initializeRow=initialize
  for _,row in ipairs(self.rows) do initialize(row) end
 end
 local function ResizeContent()
  local width=list:GetWidth()-list.gutter
  canvas:SetWidth(width)
  for _,row in ipairs(list.rows) do row:SetWidth(width) end
  if list.flowText then list.flowText:CheckSignature() end
 end
 function list:_SetViewport(value,width)
  local resize=value and self.viewportHeight~=value
  if width then
   gutterExplicit=true
   if self.gutter~=width then
    self.gutter=width;clip:SetPoint("BOTTOMRIGHT",-width,0)
    if not resize or self:GetHeight()==value then ResizeContent() end
   end
  end
  if resize then
   if self.recycleRows then ClearRecycle() end
   self.viewportHeight=value;self._windowSize=nil;self._windowShift=nil
   self:SetHeight(value);EnsureRows(value);canvas:SetHeight(value+self.rowHeight*2)
  end
 end
 function list:SetViewport(value)
  if self.viewportHeight~=value then self:_SetViewport(value);self:Refresh() end
 end
 function list:SetGutter(width)
  if self.gutter==width then gutterExplicit=true;return end
  self:_SetViewport(nil,width);self:Refresh()
 end
 function list:Select(key,locate)
  local old=self.selectedKey
  self.selectedKey=key
  -- Shared and duplicate keys are valid. Scan only the bounded row pool,
  -- updating visuals solely on rows leaving or entering the selection.
  if not locate and self._slice==self.offset and self._sliceSelection==old and not self.refreshing
   and self.ids and self.render and not Variable() and not self.geometryDirty and not self.rowElementState then
   if key==old then return end
   self.refreshing=true
   self._sliceSelection=key
   local selected,y
   for i=1,#self.rows do
    local row=self.rows[i]
    if row.key~=nil and (row.key==old or row.key==key) then
     local on=row.key==key
     UpdateSelection(self,row,on)
     if on then selected,y=row,-(i-1)*self.rowHeight end
    end
   end
   UpdateIndicator(self,selected,y)
   self.refreshing=nil
   return
  end
  if self.elementHeights then self.geometryDirty=true;BuildGeometry() end
  if locate and self.ids then for i,id in ipairs(self.ids) do if id==key then self:SetPixelOffset(RowTop(i),false);return end end end
  self:Refresh(true)
 end
 function list:Clear()
  if self._elementHeightConditions then UI:_ReleaseListHeightConditions(self) end
  local refreshing=self.refreshing;self.refreshing=true
  UI.Motion:Stop(self);self.scrollTarget=nil;self.ids=nil;self.render=nil;self.selectedKey=nil;self.geometryDirty=true
  self._slice,self._sliceSelection=nil,nil
  if self._visibleIndex then wipe(self._visibleIndex);self._indexReady=nil end
  if self.recycleRows then ClearRecycle() end
  if self.indicator then self.indicator:Clear();self.indicatorKey=nil end
  for _,row in ipairs(self.rows) do Release(row);row:Hide();UI:SetText(row.title,"");UI:SetText(row.meta,"") end
  ClearGeometryRows()
  self._elementHeightRecord=nil;self._elementHeightStates=nil
  if self.flowText then
   local flow=self.flowText;flow.generation=flow.generation+1;flow.dirty=false;flow.cursor=nil;flow.sourceIds=nil;flow.offsets,flow.indices,flow.anchorKey=nil,nil,nil;flow._notifyPending=false
   self.geometryOffsets,self.geometryIndices,self.contentHeight=nil,nil,0
   self._geometryOffsets,self._geometryIndices=nil,nil
   if flow.probe then flow.probe:SetText("") end
   if UI._LayoutSettled then UI:_LayoutSettled(flow) end
  end
  slider:Hide()
  self.refreshing=refreshing
 end
 function list:Release()
  if self.released then return end
  -- Release is terminal; native row scripts survive but must no longer retain
  -- application callbacks or their captured data. Clear keeps these for reuse.
  onSelect,onHover,options=nil,nil,nil
  self.initializeRow=nil
  self:Clear()
  if self._lycheeElementContext then C.ReleaseElement(self) end
  for _,row in ipairs(self.rows) do
   if row._lycheeElementContext then C.ReleaseElement(row) end
   local controller=row._lycheeStyleController
   if controller and controller.context==UI then controller:Release() end
   row._lycheeElementRegistered,row.pressedKey=nil,nil
  end
  local controller=self._lycheeStyleController
  if controller and controller.context==UI then controller:Release() end
  self.released=true
  if self.flowText then self.flowText:Release();self.flowText=nil;UI.fontLayouts[self]=nil end
  self.geometryOffsets,self.geometryIndices,self._geometryOffsets,self._geometryIndices,self.geometryRows=nil,nil,nil,nil,nil
  self.rowHeightResolver,self.rowElementKey,self.rowElementState,self.elementRowSlots=nil,nil,nil,nil
  self._flowProbe=nil
  UI:_ReleaseColors(self)
 end
 function list:PatchKey(key,paint)
  if key==nil or type(paint)~="function" then error("expected a key and content writer",2) end
  if self.released then return 0 end
  if self.flowText or Variable() then error("variable geometry requires SetItems",2) end
  return PaintKey(self,key,paint)
 end
 function list:PatchContent(changed,paint)
  if type(changed)~="table" or type(paint)~="function" then error("expected a key set and content writer",2) end
  if self.released then return 0 end
  if self.flowText or Variable() then error("variable geometry requires SetItems",2) end
  local key,value=next(changed)
  if key==nil then return 0 end
  if value and next(changed,key)==nil and not getmetatable(changed) then return PaintKey(self,key,paint) end
  local count=0
  for i=1,#self.rows do
   local row=self.rows[i]
   local key=row.key
   if key~=nil and changed[key] then paint(row,key);count=count+1 end
  end
  return count
 end
 function list:RefreshKeys(keys,resolve)
  if self.flowText then self.flowText:Invalidate("keys") end
  for _,row in ipairs(self.rows) do if row.key then
   for _,key in ipairs(keys) do if resolve(row.key,key) then self.render(row,row.key);UI:ReleaseRow(row);break end end
  end end
 end
 ApplyRowStyle=function(row,style)
  if style.rowHeight then RowHeight(row,Value(style.rowHeight))
  elseif style.markHeight or style.singleLine~=nil then row.mark:SetHeight(MarkHeight(row:GetHeight(),style)) end
  if style.radius then row.alternate:SetRadius(style.radius);row.selected:SetRadius(style.radius);row.hover:SetRadius(style.radius) end
  if style.titleSize then C.DefaultFont(row.title,style.titleSize) end
  if style.titleLineHeight then C.DefaultLineHeight(row.title,style.titleLineHeight,true) end
  if style.singleLine~=nil then row.meta:SetShown(not style.singleLine) end
  if style.singleLine~=nil or style.titleX then
   row.title:ClearAllPoints()
   if style.singleLine==false then row.title:SetPoint("TOPLEFT",Value(style.titleX or "listTextInset"),-T.listTextTop) else row.title:SetPoint("LEFT",Value(style.titleX or "listTextInset"),0) end
  end
  if style.titleWidth then row.title:SetWidth(Value(style.titleWidth)) end
 end
 function list:SetStyle(style)
  if self.recycleRows then ClearRecycle() end
  self.rowStyle=self.rowStyle or {};for key,value in pairs(style) do self.rowStyle[key]=value end
  if style.selectionMotion~=nil then
   self.selectionMotion=style.selectionMotion
   if style.selectionMotion and not self.indicator then self.indicator=C.Selection(canvas,{radius=style.radius or "selectionRadius",mark=true}) end
  end
  if self.indicator then self.indicator.markStyle=self.rowStyle end
  if self.indicator and style.radius then self.indicator.fill:SetRadius(style.radius) end
  for _,key in ipairs({"alternateRows","selectionFill","selectionMark","hoverFill","idleTextColor","hoverColor"}) do if style[key]~=nil then self[key]=style[key] end end
  if style.rowHeight then self.bodyHeight=Value(style.rowHeight);self.geometryDirty=true end
  for _,row in ipairs(self.rows) do ApplyRowStyle(row,self.rowStyle) end
  if self.flowText then
   for _,row in ipairs(self.rows) do local font=UI.fontStyles[row.title];C.DefaultLineHeight(row.title,font and font.lineHeight or "listTitleLineHeight",false);row.title:SetHeight(0);row.title:SetWordWrap(true) end
   self.flowText:Invalidate("style")
  end
  self:Refresh(true)
 end

 slider:SetScript("OnValueChanged",function(_,value) if not list.updating then list:SetPixelOffset(value,false) end end)
 list:EnableMouseWheel(true);list:SetScript("OnMouseWheel",function(self,delta) self:SetPixelOffset((self.scrollTarget or self.pixelOffset)-delta*self.rowHeight*2,true) end)
 list:SetScript("OnHide",function(self)
  UI.Motion:Stop(self);self.scrollTarget=nil
  if self.recycleRows then ClearRecycle() end
  if self.indicator then self.indicator:Clear();self.indicatorKey=nil end
  for _,row in ipairs(self.rows) do
   UI.Motion:Stop(row.hover);row.hover:Hide();UI.Motion:Stop(row.selected);UI.Motion:Stop(row.mark)
   local selected=row.key~=nil and row.key==self.selectedKey
   row.selected:SetAlpha(selected and 1 or 0);row.mark:SetAlpha(selected and 1 or 0)
  end
 end)
 list:SetScript("OnShow",function(self) self:Refresh(true) end)
 local function RowOnMouseDown(self) if self._pressed then return end;self.pressedKey=self.key;self.pressCancelled=nil;if self:IsEnabled() and self.key and self._hitVisible then self._pressed=true;Highlight(self) else self.pressCancelled=true end end
 local function RowOnMouseUp(self) if not self._pressed then return end;self._pressed=nil;Highlight(self) end
 local function RowOnClick(self,button)
   if UI:IsHiding() or self.pressCancelled or not self:IsEnabled() or not self.key or not self._hitVisible or (self.pressedKey and self.pressedKey~=self.key) then self.pressedKey=nil;self.pressCancelled=nil;return end
   self.pressedKey=nil;list:Select(self.key);if onSelect then onSelect(self.key,button,self) end
  end
 local function RowOnEnter(self) if self._inside or not self:IsEnabled() or not self.key or not self._hitVisible or not clip:IsMouseOver() then return end;self._inside=true;Highlight(self);if self.symbol then UI:SetIconState(self.symbol,self.key==list.selectedKey,true) end;if onHover then onHover(self,self.key) end end
 local function RowOnHide(self) if self._selectionShade then ResetSelectionShade(self) end;self._inside=nil;self._pressed=nil;UI.Motion:Stop(self.hover);self.hover:Hide();if self.pressedKey then self.pressCancelled=true end end
 CreateRow=function(i)
  local row=CreateFrame("Button",nil,canvas);row._lycheeList=list;row:SetSize(list:GetWidth()-list.gutter,list.rowHeight);row:SetPoint("TOPLEFT",0,-(i-1)*list.rowHeight)
  row.alternate=CreatePanel(row,"rowAlternate","listRadius",nil,nil,true)
  row.selected=CreatePanel(row,"selected","listRadius",nil,nil,true,-6)
  row.hover=CreatePanel(row,"rowHover","listRadius",nil,nil,true,-5)
  row.alternate.capsule,row.selected.capsule,row.hover.capsule=true,true,true
  row.hover:SetAlpha(0)
  row.mark=NewMark(row,MarkHeight(list.rowHeight));row.mark:Hide()
  row.title=C.Text(row,"","listTitleSize","text",width-T.listTextReserve);C.DefaultLineHeight(row.title,"listTitleLineHeight",true);row.title:SetPoint("TOPLEFT",T.listTextInset,-T.listTextTop);row.title:SetWordWrap(false)
  row.meta=C.Text(row,"","listMetaSize","muted",width-T.listTextReserve);C.DefaultLineHeight(row.meta,"listMetaLineHeight",true);row.meta:SetPoint("BOTTOMLEFT",T.listTextInset,T.listTextTop);row.meta:SetWordWrap(false)
  row.noteDot=row:CreateTexture(nil,"ARTWORK");SolidColor(row.noteDot,T.accent);row.noteDot:SetSize(T.listDotSize,T.listDotSize);row.noteDot:Hide()
  row:RegisterForClicks("LeftButtonUp","RightButtonUp")
  row:SetScript("OnMouseDown",RowOnMouseDown)
  row:SetScript("OnMouseUp",RowOnMouseUp)
  row:SetScript("OnClick",RowOnClick)
  row:SetScript("OnEnter",RowOnEnter)
  row:SetScript("OnLeave",Leave)
  row:SetScript("OnHide",RowOnHide)
  if UI._materials or options and options.materials then UI:BindMaterials(row,"ListRow",{surface=row.alternate,hover=row.hover,selected=row.selected,mark=row.mark},options and options.materials) end
  if options and options.initializeRow then options.initializeRow(row) end
  C.Style(row,{recipe=options and options.recipe or "listRow",legacy=true,trackNative=true,slots={root=row,label=row.title,meta=row.meta,surface=row.alternate,hover=row.hover,selected=row.selected,mark=row.mark,icon=row.icon,check=row.check}})
  if list.elementTemplate and C.Element then C.Element(row,list.elementTemplate,{template=list.elementTemplate,key=list:GetElementKey(row.key,row._lycheeListIndex),scope=list.elementScope,slots=list.elementRowSlots or row});row._lycheeElementRegistered=true end
  list.rows[i]=row
  if list.rowStyle then ApplyRowStyle(row,list.rowStyle) end
  if list.flowText then list.flowText:ConfigureRow(row) end
 end
 for i=1,list.poolCapacity do CreateRow(i) end
 if UI._tokenLive and not rowHeight then UI:_Watch(list,"rows",function(target) target:SetRowHeight(T.listRowHeight) end,"listRowHeight") end
 Hook(list,"OnSizeChanged",ResizeContent)
 if options and options.rowTextResolver then list:SetRowTextResolver(options.rowTextResolver,options.flowText) end
 return list
end
function C.VirtualList(parent,width,height,rowHeight,onSelect,onHover,options)
 local resolved={recycleRows=true}
 if options then
  for key,value in pairs(options) do resolved[key]=value end
  end
 local list=C.List(parent,width,height,rowHeight,onSelect,onHover,resolved)
 list._slidingRows=list.recycleRows
 return list
end
-- Fixed columns share each row's native objects; scrolling only changes their text.
function C.Columns(list,columns,titleWidth)
 for _,row in ipairs(list.rows) do
  row.title:SetWidth(titleWidth);row.meta:SetWidth(titleWidth)
  row.columns={}
  for _,column in ipairs(columns) do
   local size=column.size or "listMetaSize"
   local text=C.Text(row,"",size,"muted",column.width)
   C.DefaultLineHeight(text,column.lineHeight or (column.size and Value(size)+6 or "listMetaLineHeight"),true)
   text:SetPoint("LEFT",row,"LEFT",column.x,0);text:SetJustifyH(column.align or "RIGHT");text:SetWordWrap(false)
   row.columns[column.key]=text
  end
 end
end

-- Column geometry belongs to the header; applications own rows, data and prefs.
function C.TableHeader(parent,definitions,options)
 options=options or {}
 local h=CreateFrame("Frame",nil,parent);h:SetSize(1,T.tableHeight);h:EnableMouse(true)
 h.columns,h.labels,h.buttons,h.handles={},{},{},{}
 h.state={}
 local function Notify(changes)
  local callback=options.onPreferenceChanged or UI.options.onTablePreferenceChanged
  if callback then callback(h,changes) end
 end
 UI.tableHeaders=UI.tableHeaders or setmetatable({},{__mode="k"});UI.tableHeaders[h]=true
 local function Hover()
  local inside=h.drag~=nil or h:IsMouseOver()
  for i=1,#h.handles do
   local handle=h.handles[i]
   local active=h.drag and h.drag.index==i
   local hovered=not h.drag and handle:IsMouseOver()
   local shown=inside and i<#h.definitions
   local tint=active and T.accent or T.dim
   local alpha=active and 1 or hovered and T.tableHoverAlpha or T.tableIdleAlpha
   local width=(active or hovered) and T.tableActiveLineWidth or T.tableLineWidth
   if handle.lineShown~=shown then handle.line:SetShown(shown);handle.lineShown=shown end
   if handle.lineTint~=tint then SolidColor(handle.line,tint);handle.lineTint=tint end
   if handle.lineAlpha~=alpha then handle.line:SetAlpha(alpha);handle.lineAlpha=alpha end
   if handle.lineWidth~=width then handle.line:SetWidth(width);handle.lineWidth=width end
  end
 end
 local function Paint(first,last)
  local x=first and h.columns[h.definitions[first].key].x or 0
  local height=h:GetHeight()
  for i=first or 1,last or #h.definitions do
   local def=h.definitions[i]
   local cell=h.columns[def.key];cell.x=x
   local button=h.buttons[i]
   if button.colX~=x then button:SetPoint("TOPLEFT",x,0);button.colX=x end
   if button.colW~=cell.width or button.colH~=height then
    button:SetSize(cell.width,height);button.colW,button.colH=cell.width,height
   end
   local sorted=h.state.sortKey==def.key and def.sortable
   UI:Color(button.label,sorted and T.text or T.dim)
   local lw=math.max(1,cell.width-T.tablePadding*2)
   if button.textWidth~=lw then button.label:SetWidth(lw);button.textWidth=lw end
   local handle=h.handles[i]
   local left=x+cell.width-T.tableHandleWidth/2
   if handle.colX~=left then handle:SetPoint("TOPLEFT",left,0);handle.colX=left end
   if handle.colW~=T.tableHandleWidth or handle.colH~=height then
    handle:SetSize(T.tableHandleWidth,height);handle.colW,handle.colH=T.tableHandleWidth,height
   end
   if not first then handle:SetShown(i<#h.definitions) end
   x=x+cell.width
  end
  if not first then Hover() end
  if options.onLayout then options.onLayout(h,first,last) end
 end
 function h:SetSort(key,descending,notify)
  self.state.sortKey,self.state.descending=key,descending==true
  if self.layoutWidth then Paint() end
  if notify==true then Notify({sortKey=key,descending=descending==true}) end
 end
 function h:Layout(width)
  if self.drag then self:StopDrag(true,false) end
  self.layoutWidth=math.max(1,width);self:SetWidth(self.layoutWidth)
  local totalWeight,minimum,defaultTotal=0,0,0
  for _,def in ipairs(self.definitions) do defaultTotal=defaultTotal+Value(def.width) end
  for i,def in ipairs(self.definitions) do
   local cell=self.columns[def.key]
   cell.weight=self.state.widths and self.state.widths[def.key] or Value(def.width)/defaultTotal
   cell.weight=math.max(.001,tonumber(cell.weight) or Value(def.width)/defaultTotal)
   local label=self.buttons[i].label
   if not cell.labelWidth or cell.fontPath~=UI.fontPath or cell.fontScale~=UI.fontScale or cell.caption~=label._text then
    cell.labelWidth,cell.fontPath,cell.fontScale,cell.caption=label:GetUnboundedStringWidth(),UI.fontPath,UI.fontScale,label._text
   end
   cell.minimum=math.max(Value(def.min or 32),cell.labelWidth+T.tablePadding*2);cell.fixed=nil
   minimum=minimum+cell.minimum;totalWeight=totalWeight+cell.weight
  end
  local remaining=self.layoutWidth
  -- Tiny hosts still fit; normal host minima keep each column fully usable.
  local minimumScale=math.min(1,self.layoutWidth/minimum)
  for _,def in ipairs(self.definitions) do self.columns[def.key].minimum=self.columns[def.key].minimum*minimumScale end
  for _=1,#self.definitions do
   local clamped=false
   for _,def in ipairs(self.definitions) do
    local cell=self.columns[def.key]
    if not cell.fixed and remaining*cell.weight/totalWeight<cell.minimum then
     cell.width,cell.fixed=cell.minimum,true;remaining=remaining-cell.width;totalWeight=totalWeight-cell.weight;clamped=true
    end
   end
   if not clamped then break end
  end
  for _,def in ipairs(self.definitions) do
   local cell=self.columns[def.key]
   if not cell.fixed then cell.width=remaining*cell.weight/totalWeight end
  end
  Paint()
 end
 function h:SetState(state)
  if self.state==state then return end
  self:StopDrag(false);self.state=state
  if self.layoutWidth then self:Layout(self.layoutWidth) end
 end
 function h:ResetWidths()
  self:StopDrag(false);self.state.widths=nil
  if self.layoutWidth then self:Layout(self.layoutWidth) end
  Notify({widths=false})
 end
 function h:StopDrag(commit,notify)
  if not self.drag then return end
  self.drag=nil;self:SetScript("OnUpdate",nil)
  if commit then
   local widths={}
   for _,def in ipairs(self.definitions) do widths[def.key]=self.columns[def.key].width/self.layoutWidth end
   self.state.widths=widths
   if notify~=false then Notify({widths=widths}) end
   Hover()
  else self:Layout(self.layoutWidth) end
 end
 function h:UpdateDrag()
  local drag=self.drag
  local cursor=client:Cursor()
  if not cursor then self:StopDrag(false);return end
  local released=not client:MouseDown("LeftButton")
  local left=self.columns[self.definitions[drag.index].key]
  local right=self.columns[self.definitions[drag.index+1].key]
  local delta=cursor/drag.scale-drag.startX
  local width=math.max(left.minimum,math.min(drag.total-right.minimum,drag.width+delta))
  if math.abs(width-left.width)>=.01 then left.width,right.width=width,drag.total-width;Paint(drag.index,drag.index+1) end
  if released then self:StopDrag(true) end
 end
 function h:StartDrag(index)
  if UI:IsHiding() or not client:Has("drag") then return end
  local cursor=client:Cursor()
  if not cursor then return end
  self:StopDrag(true)
  if options.onDragStart then options.onDragStart(self) end
  local left=self.columns[self.definitions[index].key]
  local right=self.columns[self.definitions[index+1].key]
  local scale=self:GetEffectiveScale()
  self.drag={index=index,startX=cursor/scale,scale=scale,width=left.width,total=left.width+right.width}
  self:SetScript("OnUpdate",self.UpdateDrag);Hover()
 end
 function h:SetColumns(defs,width,state)
  self:StopDrag(true,false);self.definitions=defs;wipe(self.labels)
  if state~=nil then self.state=state end
  for i,def in ipairs(defs) do
   local button=self.buttons[i]
   if not button then
    button=CreateFrame("Button",nil,self);self.buttons[i]=button
    button.label=C.Text(button,"","font14","dim");C.DefaultLineHeight(button.label,"line20",true)
    button.label:SetPoint("LEFT",T.tablePadding,0);button.label:SetWordWrap(false)
    button:SetScript("OnEnter",Hover);button:SetScript("OnLeave",Hover)
    button:SetScript("OnClick",function(b)
     local col=b.definition
     if not col or not col.sortable or UI:IsHiding() then return end
     local descending=self.state.sortKey==col.key and not self.state.descending or false
     self:SetSort(col.key,descending,true)
     if options.onSort then options.onSort(col.key,descending) end
    end)
    local handle=CreateFrame("Button",nil,self);self.handles[i]=handle
    handle:SetFrameLevel(button:GetFrameLevel()+2)
    handle.line=handle:CreateTexture(nil,"OVERLAY");handle.line:SetSize(T.tableLineWidth,T.tableLineHeight);handle.line:SetPoint("CENTER")
    handle:SetScript("OnEnter",Hover);handle:SetScript("OnLeave",Hover)
    handle:SetScript("OnMouseDown",function(_,mouse)
     if UI:IsHiding() then return end
     if mouse=="LeftButton" then self:StartDrag(i)
     elseif mouse=="RightButton" then self:ResetWidths() end
    end)
    handle:SetScript("OnMouseUp",function(_,mouse) if mouse=="LeftButton" and self.drag then self:UpdateDrag();self:StopDrag(true) end end)
   end
   self.columns[def.key]=self.columns[def.key] or {x=0,width=Value(def.width)}
   self.columns[def.key].labelWidth=nil
   button.definition=def;button:Show();button.label:SetJustifyH(def.align or "LEFT");UI:SetText(button.label,def.label)
   self.labels[def.key]=button.label
  end
  for key in pairs(self.columns) do if not self.labels[key] then self.columns[key]=nil end end
  for i=#defs+1,#self.buttons do
   local button=self.buttons[i];button.definition=nil;UI:SetText(button.label,"");button:Hide();self.handles[i]:Hide()
  end
  if width~=nil or self.layoutWidth then self:Layout(width or self.layoutWidth) end
 end
 h:SetScript("OnEnter",Hover);h:SetScript("OnLeave",Hover)
 h:SetScript("OnHide",function() h:StopDrag(false) end)
 h:SetColumns(definitions)
 h:SetHeight(T.tableHeight)

 return h
end

function C.Header(parent,label,x,y,width,align)
 local text=C.Text(parent,label,"font14","dim",width)
 C.DefaultLineHeight(text,"line20",true)
 text:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);text:SetJustifyH(align or "LEFT");text:SetWordWrap(false)
 return text
end

function C.Icon(parent,size)
 local texture=parent:CreateTexture(nil,"ARTWORK");texture:SetSize(size,size);return texture
end
function C.GameIcon(parent,size)
 local texture=C.Icon(parent,size);UI:RoundIcon(texture)
 if UI._materials then UI:BindMaterials(texture,"GameIcon",{mask=texture._lycheeMask}) end
 return texture
end
function C.Glyph(parent,kind,size,color)
 local frame=CreateFrame("Frame",nil,parent);frame:SetSize(size,size)
 local image=C.Icon(frame,size);image:SetAllPoints();frame.texture=image;frame._lycheeTexture=image;image._lycheeGlyph=frame
 if UI._spriteIds and UI._spriteIds[kind] then UI:SetSprite(image,kind)
 else image:SetTexture(T.media..kind..".tga");image:SetTexCoord(0,1,0,1) end
 function frame:SetSelected(selected,hovered)
  if self._lycheeSkin then Library._MaterialState(self,hovered and "hover",selected) end
  UI:SetIconState(image,selected,hovered)
 end
 function frame:SetTexture(file)
  if image._lycheeMaterial then image._lycheeSheet,image._lycheeSprite=nil,nil;Library._MaterialImage(image,file);return end
  if image._lycheeSprite then image:SetTexCoord(0,1,0,1);image._lycheeSheet,image._lycheeSprite=nil,nil end
  image:SetTexture(file)
 end
 function frame:SetSprite(name) return UI:SetSprite(image,name) end
 function frame:SetColor(value) VertexColor(image,value) end
 if color then frame:SetColor(color) end
 if UI._materials then UI:BindMaterials(frame,"Glyph",{icon=image}) end
 return frame
end
local function ReleaseSlider(self)
 self._onSlide,self._onSlidePreview=nil,nil
 self:FinishDrag(false)
 self:Hide();UI:_ReleaseColors(self)
end
function C.Slider(parent,width,min,max,step,onChange,options)
 local shell=CreateFrame("Frame",nil,parent);shell:SetSize(Value(width),T.sliderHeight)
 shell.Release,shell._onSlide=ReleaseSlider,onChange
 if options and options.commitOnRelease then
  shell._onSlidePreview=options.onPreview
  min,max,step=min or 0,max or 100,step or 1
  local input=CreateFrame("Frame",nil,shell);input:SetSize(Value(width),T.sliderHitHeight);input:SetPoint("CENTER");input:EnableMouse(true)
  local track=CreateFrame("Frame",nil,input);track:SetHeight(T.sliderTrackHeight);track:SetPoint("LEFT");track:SetPoint("RIGHT");C.Panel(track,"track","sliderTrackRadius")
  local progress=CreateFrame("Frame",nil,track);progress:SetHeight(T.sliderTrackHeight);progress:SetPoint("LEFT");C.Panel(progress,"accent","sliderTrackRadius")
  local thumb=CreateFrame("Button",nil,input);thumb:SetSize(T.sliderThumbWidth,T.sliderThumbHeight)
  local texture=thumb:CreateTexture(nil,"ARTWORK");texture:SetAllPoints();texture:SetTexture(T.media.."circle.tga");VertexColor(texture,T.brand)
  local drag
  local function PaintValue()
   local x=max>min and input:GetWidth()*(shell.value-min)/(max-min) or 0
   progress:SetWidth(x);thumb:ClearAllPoints();thumb:SetPoint("CENTER",input,"LEFT",x,0)
  end
  function shell:SetValue(value)
   value=min+math.floor((value-min)/step+.5)*step
   self.value=math.max(min,math.min(max,value))
   PaintValue()
   if self._onSlidePreview then self._onSlidePreview(self.value) end
  end
  function shell:GetValue() return self.value end
  function shell:IsDragging() return drag~=nil end
  function input:GetValue() return shell:GetValue() end
  function input:SetValue(value) shell:SetValue(value) end
  local function Sample(first)
   local cursor=client:Cursor()
   if not cursor then shell:FinishDrag(false);return end
   local x=cursor/drag.scale-drag.left
   local raw=min+math.max(0,math.min(1,x/drag.width))*(max-min)
   -- Preserve the current step across small cursor jitter at its boundary.
   if first or math.abs(raw-shell.value)>=step*.65 then shell:SetValue(raw) end
  end
  function shell:FinishDrag(commit)
   if not drag then return end
   input:SetScript("OnUpdate",nil)
   local previous=drag.value;drag=nil
   if commit then if self._onSlide then self._onSlide(self.value) end
   else self:SetValue(previous) end
  end
  local function PollDrag()
   Sample(false)
   if drag and not client:MouseDown("LeftButton") then shell:FinishDrag(true) end
  end
  local function Begin(_,button)
   if button~="LeftButton" or drag or not client:Has("cursor") then return end
   local left,width=input:GetLeft(),input:GetWidth()
   if not left or width<=0 then return end
   drag={scale=input:GetEffectiveScale(),left=left,width=width,value=shell.value}
   Sample(true)
   -- Without a button query we can still commit via the native release event.
   if drag and client:Has("mouseButton") then input:SetScript("OnUpdate",PollDrag) end
  end
  local function Release(_,button)
   if button=="LeftButton" and drag then Sample(false);shell:FinishDrag(true) end
  end
  input:SetScript("OnMouseDown",Begin);input:SetScript("OnMouseUp",Release)
  thumb:SetScript("OnMouseDown",Begin);thumb:SetScript("OnMouseUp",Release)
  shell:HookScript("OnHide",function() shell:FinishDrag(false) end)
  shell.slider,shell.track,shell.thumb,shell.progress=input,track,thumb,progress;shell:SetValue(min)
  if UI._materials or options.materials then UI:BindMaterials(shell,"Slider",{track=track._lycheeVisuals[1],fill=progress._lycheeVisuals[1],thumb=texture},options.materials) end
  Hook(shell,"OnSizeChanged",function(self,width)
   if input:GetWidth()~=width then input:SetWidth(width) end
   PaintValue()
  end)

  return shell
 end
 local slider=CreateFrame("Slider",nil,shell);slider:SetPoint("LEFT",0,0);slider:SetPoint("RIGHT",0,0);slider:SetHeight(T.sliderHitHeight)
 slider:SetOrientation("HORIZONTAL");slider:SetMinMaxValues(min or 0,max or 100);slider:SetValueStep(step or 1);slider:SetObeyStepOnDrag(true)
 local track=CreateFrame("Frame",nil,slider);track:SetFrameLevel(slider:GetFrameLevel()-2);track:SetPoint("LEFT");track:SetPoint("RIGHT");track:SetHeight(T.sliderTrackHeight);C.Panel(track,"track","sliderTrackRadius")
 local progress=CreateFrame("Frame",nil,slider);progress:SetFrameLevel(slider:GetFrameLevel()-1);progress:SetPoint("LEFT");progress:SetHeight(T.sliderTrackHeight);C.Panel(progress,"accent","sliderTrackRadius")
 local thumb=slider:CreateTexture(nil,"OVERLAY");thumb:SetTexture(T.media.."circle.tga");VertexColor(thumb,T.brand);thumb:SetSize(T.sliderThumbWidth,T.sliderThumbHeight);slider:SetThumbTexture(thumb)
 local function UpdateProgress(value)
  local low,high=slider:GetMinMaxValues()
  progress:SetWidth(high>low and slider:GetWidth()*(value-low)/(high-low) or 0)
  progress:SetAlpha(value>low and 1 or 0)
 end
 function shell:SetValue(value) self.updating=true;slider:SetValue(value);self.updating=false end
 function shell:GetValue() return slider:GetValue() end
 function shell:IsDragging() return false end
 function shell:FinishDrag() end
 slider:SetScript("OnValueChanged",function(_,value)
  UpdateProgress(value);shell.value=value;if not shell.updating and shell._onSlide then shell._onSlide(value) end
 end)
 slider:SetScript("OnSizeChanged",function() UpdateProgress(slider:GetValue()) end)
  Hook(shell,"OnSizeChanged",function() UpdateProgress(slider:GetValue()) end)
 shell.slider,shell.track,shell.thumb,shell.progress=slider,track,thumb,progress;shell:SetValue(min or 0)
 if UI._materials or options and options.materials then UI:BindMaterials(shell,"Slider",{track=track._lycheeVisuals[1],fill=progress._lycheeVisuals[1],thumb=thumb},options and options.materials) end
 UpdateProgress(slider:GetValue())

 return shell
end
local function SelectSegment(button)
 local frame=button:GetParent()
 frame:SetValue(button.value)
 if frame._onSegment then frame._onSegment(frame.value) end
end
local function ReleaseSegments(self)
 self._onSegment=nil
 UI.fontLayouts[self]=nil
 self:Hide();self.selection:Clear();UI:_ReleaseColors(self)
end
function C.Segmented(parent,width,entries,onChange,options)
 options=options or {}
 local frame=CreateFrame("Frame",nil,parent)
 local setWidth,setHeight=frame.SetWidth,frame.SetHeight
 local widthRef,heightRef=width,options.height or "segmentHeight"
 frame._onSegment,frame.Release=onChange,ReleaseSegments
 frame.buttons={};frame.selection=C.Selection(frame,{radius=options.radius or "segmentRadius",color=options.selectionColor})
 frame.fill=C.Panel(frame,"surfaceContainer",options.radius or "segmentRadius")
 if UI._materials or options.materials then UI:BindMaterials(frame,"Segmented",{surface=frame.fill},options.materials) end
 for _,entry in ipairs(entries) do
  local value=entry.value;if value==nil then value=entry[1] end
  local button=C.Button(frame,entry.label or entry[2],100,SelectSegment,{variant="compact",radius=options.radius or "segmentRadius",selectionFill=options.selectionMotion==false,selectionColor=options.selectionColor,selectionMark=false})
  button.value=value
  if entry.disabled then button:SetAvailable(false) end
  button:SetTextColors("muted","text",options.selectedTextColor or "selectedText")
  button:SetLabelStyle(options.fontSize or "compactSize",options.lineHeight or "compactLineHeight")
  if options.wordWrap~=nil then button.label:SetWordWrap(options.wordWrap) end
  if entry.icon then button.icon=C.Glyph(button,entry.icon,14);button.icon:SetPoint("LEFT",10,0);button.label:ClearAllPoints();button.label:SetPoint("LEFT",button.icon,"RIGHT",6,0) end
  frame.buttons[#frame.buttons+1]=button
 end
 function frame:SetValue(value)
  self.value=value
  local selected
  for _,button in ipairs(self.buttons) do button:SetActive(button.value==value);if button.active then selected=button end end
  if selected and options.selectionMotion~=false then
   self.selection:Select(selected.segmentX,-(self:GetHeight()-selected:GetHeight())/2,selected:GetWidth(),selected:GetHeight(),self:IsVisible())
  else self.selection:Clear() end
 end
 function frame:Layout(newWidth,newHeight)
  if newWidth~=nil then widthRef=newWidth end
  if newHeight~=nil then heightRef=newHeight end
  local padding,gap=Value(options.padding or "segmentPadding"),Value(options.gap or "segmentGap")
  local w,h=Value(widthRef),Value(heightRef)
  setWidth(self,w);setHeight(self,h)
  local itemWidth=(w-padding*2-math.max(0,#self.buttons-1)*gap)/#self.buttons
  for i,button in ipairs(self.buttons) do
   button.segmentX=padding+(i-1)*(itemWidth+gap)
   button:SetSize(itemWidth,h-padding*2);button:ClearAllPoints();button:SetPoint("LEFT",button.segmentX,0)
   if not button.icon then button.label:SetWidth(itemWidth-Value(options.textInset or "segmentTextInset")*2) end
  end
  self:SetValue(self.value)
 end
 function frame:SetWidth(value) self:Layout(value) end
 function frame:SetHeight(value) self:Layout(nil,value) end

 frame:HookScript("OnShow",function(self) self:SetValue(self.value) end)
 frame.LayoutFonts=frame.Layout;UI.fontLayouts[frame]=true
 if UI._tokenLive then UI:_Watch(frame,"segments",function(target,ui) ui._tokenLive.work.text[target]=true end,widthRef,heightRef,options.padding or "segmentPadding",options.gap or "segmentGap",options.textInset or "segmentTextInset") end
 frame:Layout()
 return frame
end
function C.Navigation(parent,text,width,action,iconName,options)
 local button=Button(parent,text,width,action,{height="navigationHeight",radius="navigationRadius",fontSize="navigationFontSize",lineHeight="navigationLineHeight"},true)
 button.label:ClearAllPoints();button.label:SetJustifyH("LEFT");button.label:SetPoint("LEFT",iconName and T.navigationIconTextInset or T.navigationInset,0);button.label:SetPoint("RIGHT",-T.navigationInset,0)
 if iconName then button.icon=C.Glyph(button,iconName,T.railIconSize);button.icon:SetPoint("LEFT",T.navigationInset,0);button.icon:SetSelected(false) end
 button.mark=NewMark(button,T.selectionMarkHeight);button.mark:Hide()
 local setActive=button.SetActive
 function button:SetActive(value) setActive(self,value);UI.Motion:Selection(self.mark,value==true) end
 Hook(button,"OnHide",function(self) UI.Motion:Selection(self.mark,self.active==true,0) end)
 button:SetTextColors("muted","text","selectedText")
 if options then button:SetStyle(options) end

 if UI._tokenLive then WatchButton(button,width or "buttonWidth",options and options.height or "navigationHeight",options and options.radius or "navigationRadius") end
 if UI._materials or options and options.materials then UI:BindMaterials(button,"Navigation",{surface=button.fill,hover=button.hover,mark=button.mark},options and options.materials);Library._MaterialState(button,InteractionState(button)) end
 C.Style(button,{recipe=options and options.recipe or "navigation",legacy=true,trackNative=true,slots={root=button,label=button.label,surface=button.fill,hover=button.hover,icon=button.icon,mark=button.mark}})
 if options and options.classes then C.Classes(button,options.classes) end
 return button
end
-- A generic text tooltip; the caller supplies its content.
function C.Tooltip(parent,width)
 local tip=CreateFrame("Frame",nil,parent or UIParent);tip:SetSize(Value(width or "tooltipWidth"),40);tip:SetFrameStrata("TOOLTIP");tip:SetClampedToScreen(true)
 local shade=C.Shadow(tip,"tooltipRadius");local plate=C.Panel(tip,"raised","tooltipRadius");tip.lines={};tip.count=0;tip:Hide()
 if UI._materials then UI:BindMaterials(tip,"Tooltip",{surface=plate,shadow=shade}) end
 function tip:SetOwner(owner,anchor) self.owner=owner;self.anchor=anchor;self.count=0;for _,line in ipairs(self.lines) do line:Hide() end end
 function tip:AddLine(text,r,g,b,wrap)
  self.count=self.count+1;local line=self.lines[self.count]
  if not line then line=C.Text(self,"","tooltipFontSize","text",self:GetWidth()-T.tooltipPadding*2,"tooltipLineHeight");self.lines[self.count]=line end
  UI:SetText(line,text);UI:Color(line,(r or g or b) and {r or T.text[1],g or T.text[2],b or T.text[3],1} or T.text);line:SetWordWrap(wrap~=false);line:Show()
 end
 local function Layout(self)
  local y=T.tooltipPadding;for i=1,self.count do local line=self.lines[i];line:ClearAllPoints();line:SetPoint("TOPLEFT",T.tooltipPadding,-y);y=y+line:GetStringHeight()+T.tooltipLineGap end
  self:SetHeight(y+T.tooltipBottom);self:ClearAllPoints();self:SetPoint(self.anchor=="ANCHOR_TOP" and "BOTTOM" or "TOPLEFT",self.owner,self.anchor=="ANCHOR_TOP" and "TOP" or "BOTTOMRIGHT",0,T.tooltipOffset)
 end
 local show=tip.Show
 function tip:Show() Layout(self);show(self);UI.Motion:Alpha(self,1,"feedbackDuration",.25) end

 tip.LayoutFonts=function(self) if self.owner then Layout(self) end end;UI.fontLayouts[tip]=true
 function tip:IsOwned(owner) return self.owner==owner and self:IsShown() end
 function tip:LeaveOwner(owner) if self.owner==owner then self:Hide() end end
 tip:SetScript("OnHide",function(self) UI.Motion:Stop(self);self:SetAlpha(1);self.owner=nil end)
 return tip
end
function C.Modal(parent,width,height,title,onClose)
 parent=parent or UI.parent
 local frame=CreateFrame("Frame",nil,parent);frame:SetSize(Value(width or "modalWidth"),Value(height or "modalHeight"))
 frame:SetPoint("CENTER",parent,"CENTER",0,0)
 frame:SetFrameStrata("DIALOG");frame:EnableMouse(true);frame:SetClampedToScreen(true)
 local function Close() if onClose then onClose(frame) else frame:Hide() end end
 local scrim=CreateFrame("Button",nil,parent);scrim:SetAllPoints(parent);scrim:SetFrameStrata("DIALOG")
 local strata=parent:GetFrameStrata()
 if strata=="FULLSCREEN" or strata=="FULLSCREEN_DIALOG" or strata=="TOOLTIP" then
  local overlay=strata=="TOOLTIP" and strata or "FULLSCREEN_DIALOG"
  scrim:SetFrameStrata(overlay);frame:SetFrameStrata(overlay)
 end
 if UI._tokenLive then UI:_WatchSize(frame,width or "modalWidth",height or "modalHeight") end
 local level=math.max(40,parent:GetFrameLevel()+16)
 scrim:SetFrameLevel(level-1);frame:SetFrameLevel(level)
 scrim:EnableMouseWheel(true);frame:EnableMouseWheel(true)
 local radius
 if parent._lycheeVisuals then
  for _,surface in ipairs(parent._lycheeVisuals) do
   if surface._lycheePanel and surface.inset==0 and surface.shown then radius=surface.radius;break end
  end
 end
 if radius and radius>0 then C.Panel(scrim,"modalScrim",radius) else C.Fill(scrim,"modalScrim") end
 scrim:SetScript("OnClick",Close);scrim:Hide();frame.scrim=scrim
 local shade=C.Shadow(frame,"windowRadius");local plate=C.Panel(frame,"surfaceHigh","windowRadius")
 if UI._materials then UI:BindMaterials(frame,"Modal",{surface=plate,shadow=shade}) end
 frame.title=C.Text(frame,title,"font24","text",(Value(width or "modalWidth"))-T.modalTitleReserve);C.DefaultLineHeight(frame.title,"line32",true);frame.title:SetPoint("TOPLEFT",T.modalPadding,-T.modalPadding);frame.title:SetWordWrap(false)
 frame.close=C.IconButton(frame,"close",T.modalCloseSize,Close)
 frame.close:SetPoint("TOPRIGHT",-T.modalPadding,-T.modalPadding)
 frame.content=CreateFrame("Frame",nil,frame);frame.content:SetPoint("TOPLEFT",T.modalPadding,-T.modalContentTop);frame.content:SetPoint("BOTTOMRIGHT",-T.modalPadding,T.modalPadding)
 frame:SetScript("OnShow",function() scrim:Show() end)
 frame:SetScript("OnHide",function(self) scrim:Hide();UI.Motion:FinishPlacement(self) end)

 frame:Hide()
 return frame
end
attachStyles(UI,C)
return C
end

function Library.Context:GetMaskPath(r)
 local file=r<.165 and "mask-10" or r<.275 and "icon-mask" or r<.415 and "mask-33" or "mask-50"
 return self._tokens.media..file..".tga"
end
function Library.Context:RoundIcon(icon,texture)
 if icon._lycheeMask then
  if texture~=nil and icon._lycheeMaskTexture~=texture then
   icon._lycheeMaskTexture=texture
   icon._lycheeMask:SetTexture(texture,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
  end
  return
 end
 if texture~=nil then icon._lycheeMaskTexture=texture end
 if not icon._lycheeMaskTexture and self._tokens.iconRadius==0 then return end
 if not self.Client:Has("mask",icon) then return end
 local mask=icon:GetParent():CreateMaskTexture(nil,"ARTWORK")
 -- Same mask sampler contract as Blizzard's portrait/action-button masks.
 local maskPath=icon._lycheeMaskTexture
 if not maskPath then
  maskPath=self._defaultIconMask
  if not maskPath then
   maskPath=self:GetMaskPath(self._tokens.iconRadius);self._defaultIconMask=maskPath
  end
 end
 mask:SetTexture(maskPath,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
 mask:SetAllPoints(icon);icon:AddMaskTexture(mask);icon._lycheeMask=mask
end
local function ApplyGameCrop(context,icon,left,right,top,bottom)
 local crop=context._tokens.iconCrop;local width,height=right-left,bottom-top
 icon:SetTexCoord(left+width*crop,right-width*crop,top+height*crop,bottom-height*crop)
end
function Library.Context:SetGameTexture(icon,file,left,right,top,bottom)
 icon._lycheeSheet,icon._lycheeSprite=nil,nil
 self:RoundIcon(icon);icon:SetTexture(file)
 ApplyGameCrop(self,icon,left or 0,right or 1,top or 0,bottom or 1)
end
function Library.Context:SetGameAtlas(icon,name,fallback)
 local info,known=self.Client:AtlasInfo(name)
 if not self.Client:Has("atlas",icon) or (known and not info) then
  self:SetGameTexture(icon,fallback)
  return false
 end
 icon._lycheeSheet,icon._lycheeSprite=nil,nil
 self:RoundIcon(icon);icon:SetAtlas(name)
 if info then
  ApplyGameCrop(self,icon,info.leftTexCoord,info.rightTexCoord,info.topTexCoord,info.bottomTexCoord)
 end
 return true
end
local function SameIconChannel(value,target,byte)
 -- Raw float readback can straddle a half-byte rounding boundary such as .9.
 return math.abs(value-target)<=.000001 or math.floor(value*255+.5)==byte
end
function Library.Context:SetIconState(icon,selected,hovered)
 icon=icon._lycheeTexture or icon
 local glyph=icon._lycheeGlyph
 local records=icon._lycheeFixedRecords
 local glyphRecords=glyph and glyph._lycheeFixedRecords
 -- Recheck the actual targets each call, including foreign Context bindings
 -- and emptied maps after release. Ordinary icons need no ownership queries.
 local styled=records and next(records) or glyphRecords and next(glyphRecords)
 local gray=not selected
 if not (styled and self.C._OwnsIconStyle(icon,"desaturated",gray)) then self.Client:Desaturate(icon,gray) end
 local alpha=selected and 1 or hovered and self._tokens.iconHoverAlpha or self._tokens.iconIdleAlpha
 local ownAlpha=styled and self.C._OwnsIconStyle(icon,"alpha",alpha)
 local preserveAlpha=ownAlpha and icon:GetAlpha()
 local value=selected and 1 or hovered and self._tokens.iconHoverTint or self._tokens.iconIdleTint
 local byte=math.floor(value*255+.5)
 if not (styled and self.C._OwnsIconStyle(icon,"color",value)) then
  local r,g,b=icon:GetVertexColor()
  if icon._lycheeMaterial then
   local e=icon._lycheeMaterial
   e.shade=e.shade or {};e.shade[1],e.shade[2],e.shade[3]=value,value,value
   VertexColor(icon,e.shade)
  elseif not SameIconChannel(r,value,byte) or not SameIconChannel(g,value,byte) or not SameIconChannel(b,value,byte) then icon:SetVertexColor(value,value,value) end
 end
 local effectiveAlpha=ownAlpha and preserveAlpha or alpha
 if not SameIconChannel(icon:GetAlpha(),effectiveAlpha,math.floor(effectiveAlpha*255+.5)) then icon:SetAlpha(effectiveAlpha) end
 if styled then self.C._ObserveIconAlpha(icon,alpha) end
end

