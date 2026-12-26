local _,ns=...
local Library=ns.LycheeUILoad
if not Library then return end
local SolidColor,VertexColor=Library._SolidColor,Library._VertexColor
local factories={}
Library.WidgetFactories=factories
local function Bind(C,name)
 local build=factories[name]
 local ui=C._widgetContext
 if not build then return ui:_LoadComponent(name) end
 local function Construct(...) return build(ui,...) end
 C[name]=Construct
 return Construct
end
local lazy={__index=Bind}
function Library.AttachWidgets(ui)
 ui.C._widgetContext=ui
 setmetatable(ui.C,lazy)
end
function Library.Context:RegisterComponent(name,build)
 if type(name)~="string" or not name:match("^[A-Z][A-Za-z0-9]*$") or type(build)~="function" then error("invalid component registration",2) end
 if factories[name] or self.C[name]~=nil then error("duplicate component: "..name,2) end
 local function Construct(...) return build(self,...) end
 self.C[name]=Construct
 return Construct
end

local mathMin,mathMax,floor=math.min,math.max,math.floor
local EMPTY={}
local DIR_SPEC={
 right={name="right",point="LEFT",dx=1,dy=0,vertical=false},
 RIGHT={name="right",point="LEFT",dx=1,dy=0,vertical=false},
 left={name="left",point="RIGHT",dx=-1,dy=0,vertical=false},
 LEFT={name="left",point="RIGHT",dx=-1,dy=0,vertical=false},
 down={name="down",point="TOP",dx=0,dy=-1,vertical=true},
 DOWN={name="down",point="TOP",dx=0,dy=-1,vertical=true},
 up={name="up",point="BOTTOM",dx=0,dy=1,vertical=true},
 UP={name="up",point="BOTTOM",dx=0,dy=1,vertical=true},
}
local ANCHORS={
 TOPLEFT=true,TOP=true,TOPRIGHT=true,
 LEFT=true,CENTER=true,RIGHT=true,
 BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true,
}
local function DirSpec(value)
 local spec=DIR_SPEC[value or "right"]
 if not spec then error("invalid direction: "..tostring(value),3) end
 return spec
end
local function Anchor(value,fallback)
 local point=value or fallback
 if not ANCHORS[point] then error("invalid anchor point: "..tostring(point),3) end
 return point
end
local type,huge=type,math.huge
local function Finite(n) return type(n)=="number" and n<huge and n> -huge end
local function Positive(n)
 if not Finite(n) or n<=0 then error("expected a positive dimension or range",3) end
 return n
end
local function Slots(n)
 if not Finite(n) or n%1~=0 or n<1 or n>256 then error("expected 1 to 256 slots",3) end
 return n
end
local function ValidateCount(value)
 if value==nil or value==false or type(value)=="string" then return end
 if type(value)=="number" and Finite(value) then return end
 error("invalid stack count",3)
end
local countLabels={}
local function UnitLabel(n)
 local text=countLabels[n]
 if not text then
  text=tostring(n)
  if n>=0 and n<=99 and n%1==0 then countLabels[n]=text end
 end
 return text
end
local function CountText(value)
 if value==nil or value==false then return nil end
 local kind=type(value)
 if kind=="number" then
  -- Badge and timer labels cache 0 and 1 as text, but stack annotations
  -- intentionally suppress both, regardless of which widget ran first.
  if value>1 and value<huge then
   local text=countLabels[value]
   if text then return text end
  elseif value<=1 and value> -huge then return nil
  else error("invalid stack count",3) end
  return UnitLabel(value)
 elseif kind=="string" then
  return value~="" and value or nil
 end
 error("invalid stack count",3)
end
local function Frame(ui,parent,w,h)
 local width,height=Positive(ui:ResolveValue(w)),Positive(ui:ResolveValue(h))
 local f=CreateFrame("Frame",nil,parent)
 f:SetSize(width,height)
 if ui._tokenLive and (type(w)=="string" or type(h)=="string") then ui:_WatchSize(f,w,h) end
 return f
end
local function Color(ui,value)
 local rgba=ui:ResolveValue(value)
 if type(rgba)~="table" then error("invalid color token: "..tostring(value),3) end
 return rgba
end
local function Solid(parent,layer,color)
 local tex=parent:CreateTexture(nil,layer)
 SolidColor(tex,color)
 return tex
end
local function SpriteName(self,name,force)
 return self._spriteOwner:SetSprite(self,name,force)
end
function factories.Sprite(ui,parent,name,width,height,tint)
 if not ui._spriteIds[name] then error("unknown sprite: "..tostring(name),2) end
 local t=ui.C.Icon(parent,Positive(ui:ResolveValue(width or "iconButtonSize")))
 if height then t:SetHeight(Positive(ui:ResolveValue(height))) end
 t._spriteOwner=ui;t.SetSprite=SpriteName
 ui:SetSprite(t,name)
 if tint then VertexColor(t,Color(ui,tint)) end
 return t
end
local function Ratio(value,total)
 if type(value)~="number" or not (value<huge and value> -huge) then error("expected a finite public value",3) end
 total=total or 1
 if type(total)~="number" or not (total>0 and total<huge) then error("expected a positive dimension or range",3) end
 if value>=total then return 1 end
 if value<=0 then return 0 end
 return value/total
end
local railLog=2.5/math.log(2)
local function FitRail(f,w,h)
 local mask=f.railMask
 if not mask or w<=0 or h<=0 then return end
 local upright=h>w
 local index=mathMin(15,floor(.5+math.log(upright and h/w or w/h)*railLog))
 if mask.cell==index and mask.upright==upright then return end
 mask.cell,mask.upright=index,upright
 local x,r=2/512,510/512
 local y,b=(index*16+1)/256,(index*16+15)/256
 if upright then mask:SetTexCoord(x,y,r,y,x,b,r,b) else mask:SetTexCoord(x,r,y,b) end
end
local function Rail(ui,f,o)
 if o.round==false or not ui.Client:Has("mask",f.track or f.parts[1]) then return end
 local mask=f:CreateMaskTexture(nil,"ARTWORK")
 if not mask.SetTexCoord then return end
 if not ui._railPath then ui._railPath=ui._tokens.media.."rails.tga" end
 mask:SetTexture(ui._railPath,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
 mask:SetAllPoints(f)
 f.railMask=mask
 FitRail(f,f:GetWidth(),f:GetHeight())
 if f.track then f.track:AddMaskTexture(mask);f.fill:AddMaskTexture(mask)
 else for i=1,#f.parts do f.parts[i]:AddMaskTexture(mask) end end
end
local function SetProgress(self,value,total)
 local ratio=Ratio(value,total)
 if ratio==self.fraction then return false end
 self.fraction=ratio
 if ratio==0 then self.fill:Hide()
 else
  self.fill:SetWidth(self._width*ratio)
  if not self._visible then self.fill:Show() end
 end
 self._visible=ratio>0
 return true
end
local function ResizeProgress(self,width,height)
 FitRail(self,width,height or self:GetHeight())
 if width==self._width then return end
 self._width=width
 if self._visible then self.fill:SetWidth(width*self.fraction) end
end
local function SetBarColor(self,token)
 local c=Color(self._ui,token)
 if self._barColor==c then return end
 self._barColor=c;SolidColor(self.fill,c)
end
local function BarMaterials(f,o,kind)
 local ui=f._ui
 f.fill._skinSolid=f._barColor or f._fillColor
 f.track._skinSolid=Color(ui,o.track or "track")
 ui:BindMaterials(f,kind,{fill=f.fill,track=f.track,rail=f.railMask},o.materials)
 if o.texture then ui:SetMaterial(f,"fill",o.texture) end
 if o.trackTexture then ui:SetMaterial(f,"track",o.trackTexture) end
end
local function BarTexture(f,source)
 if not f._lycheeSkin then BarMaterials(f,{track=f._trackColor},f._barColor and "ProgressBar" or "Meter") end
 return f._ui:SetMaterial(f,"fill",source)
end
local function TrackTexture(f,source)
 if not f._lycheeSkin then BarMaterials(f,{track=f._trackColor},f._barColor and "ProgressBar" or "Meter") end
 return f._ui:SetMaterial(f,"track",source)
end
local function BarSetup(ui,f,o,kind)
 f.SetTexture,f.SetTrackTexture=BarTexture,TrackTexture
 if o.track then f._trackColor=o.track end
 if ui._materials or o.materials or o.texture or o.trackTexture then BarMaterials(f,o,kind) end
end
function factories.ProgressBar(ui,parent,options)
 local o=options or {}
 local f=Frame(ui,parent,o.width or "progressWidth",o.height or "progressHeight")
 f._ui=ui;f._width=f:GetWidth()
 f.track=Solid(f,"BACKGROUND",Color(ui,o.track or "track"));f.track:SetAllPoints()
 f.fill=f:CreateTexture(nil,"ARTWORK");f.fill:SetPoint("TOPLEFT");f.fill:SetPoint("BOTTOMLEFT")
 f.SetValue=SetProgress;f.SetColor=SetBarColor
 f:SetColor(o.color or "primary");f:SetValue(o.value or 0,o.max)
 Rail(ui,f,o)
 BarSetup(ui,f,o,"ProgressBar")
 f:SetScript("OnSizeChanged",ResizeProgress)
 return f
end

-- A shared sheet holds 25 quarter arcs. Rotate UVs, not the texture object.
local function ArcUV(tex,cell,q)
 local l=(cell%8*128+4)/1024
 local t=(floor(cell/8)*128+4)/512
 local r,b=l+120/1024,t+120/512
 if q==1 then tex:SetTexCoord(l,b,r,b,l,t,r,t)
 elseif q==2 then tex:SetTexCoord(r,b,r,t,l,b,l,t)
 elseif q==3 then tex:SetTexCoord(r,t,l,t,r,b,l,b)
 else tex:SetTexCoord(l,r,t,b) end
end
local corners={"TOPRIGHT","BOTTOMRIGHT","BOTTOMLEFT","TOPLEFT"}
local function RingTexture(frame,layer,tint,path)
 local tex=frame._ui.Client:Unsnap(frame:CreateTexture(nil,layer))
 tex:SetTexture(path);VertexColor(tex,tint)
 return tex
end
local roundSweep=1-math.asin(6/53)/math.pi
local function SetRing(self,value,total)
 local n=floor(Ratio(value,total)*100+.5)
 if n==self.percent then return false end
 self.percent=n
 local capped=self.cap and n>0 and n<100
 local sweep=capped and n*roundSweep or n
 local steps=floor(sweep+.5)
 for i=1,4 do
  local visible=mathMax(0,mathMin(25,steps-(i-1)*25))
  local arc=self.arcs[i]
  if arc._portion~=visible then
   if visible==0 then arc:Hide()
   else
    ArcUV(arc,visible-1,i-1)
    if arc._portion==0 then arc:Show() end
   end
   arc._portion=visible
  end
 end
 if self.cap then
  if self._caps~=capped then self.cap:SetShown(capped);self.start:SetShown(capped);self._caps=capped end
  if capped then
   local angle=sweep*math.pi/50
   self.cap:SetPoint("CENTER",self,"CENTER",math.sin(angle)*self._radius,math.cos(angle)*self._radius)
  end
 end
 return true
end
local function ResizeRing(self,w,h)
 local size=mathMin(w,h)
 if self._size==size then return end
 self._size=size
 self.track:SetSize(size,size)
 for i=1,4 do self.arcs[i]:SetSize(size/2,size/2) end
 if self.cap then
  self._radius=size*53/120
  local d=size/10
  self.start:SetSize(d,d);self.cap:SetSize(d,d)
  self.start:SetPoint("CENTER",self,"CENTER",0,self._radius)
  local n=self.percent
  if n then self.percent=nil;self:SetValue(n,100) end
 end
end
local function SetRingColor(self,value)
 local c=Color(self._ui,value)
 if self._tint==c then return end
 self._tint=c
 for i=1,4 do VertexColor(self.arcs[i],c) end
 if self.cap then VertexColor(self.start,c);VertexColor(self.cap,c) end
end
function factories.ProgressRing(ui,parent,options)
 local o=options or {}
 local size=Positive(ui:ResolveValue(o.size or "ringSize"))
 local f=Frame(ui,parent,size,size)
 if ui._tokenLive then ui:_WatchSize(f,o.size or "ringSize",o.size or "ringSize") end
 local path=ui:GetArcSheet()
 local fg=Color(ui,o.color or "primary")
 f._ui,f._tint=ui,fg
 f.track=RingTexture(f,"BACKGROUND",Color(ui,o.track or "track"),path)
 f.track:SetPoint("CENTER");ArcUV(f.track,25)
 f.arcs={}
 for i=1,4 do
  local arc=RingTexture(f,"ARTWORK",fg,path)
  arc:SetPoint(corners[(i+1)%4+1],f,"CENTER",0,0)
  f.arcs[i]=arc
 end
 if o.round~=false then
  f.start=RingTexture(f,"OVERLAY",fg,path);ArcUV(f.start,26)
  f.cap=RingTexture(f,"OVERLAY",fg,path);ArcUV(f.cap,26)
 end
 f.SetValue,f.SetColor=SetRing,SetRingColor
 ResizeRing(f,size,size);f:SetValue(o.value or 0,o.max)
 if ui._materials or o.materials then ui:BindMaterials(f,"ProgressRing",{ringTrack=f.track,arc=f.arcs,cap=f.cap and {f.start,f.cap}},o.materials) end
 f:SetScript("OnSizeChanged",ResizeRing)
 return f
end

local function RailLayout(self,width,height)
 height=height or self:GetHeight()
 if width==self._width and height==self._height and not self._dirDirty then return end
 self._width,self._height,self._dirDirty=width,height,nil
 FitRail(self,width,height)
 local dir=self._dir
 if dir.vertical then
  local gap=mathMin(self._gap,height/self.count)
  local h=(height-gap*(self.count-1))/self.count
  local step=gap+h
  local p1,p2=dir.dy>0 and "BOTTOMLEFT" or "TOPLEFT",dir.dy>0 and "BOTTOMRIGHT" or "TOPRIGHT"
  for i=1,self.count do
   local t=self.parts[i]
   local y=(i-1)*step*dir.dy
   t:SetHeight(h);t:SetPoint(p1,0,y);t:SetPoint(p2,0,y)
  end
 else
  local gap=mathMin(self._gap,width/self.count)
  local w=(width-gap*(self.count-1))/self.count
  local step=gap+w
  local rightToLeft=dir.dx<0
  for i=1,self.count do
   local t=self.parts[i]
   local x=rightToLeft and (width-w-(i-1)*step) or (i-1)*step
   t:SetWidth(w);t:SetPoint("TOPLEFT",x,0);t:SetPoint("BOTTOMLEFT",x,0)
  end
 end
end
local function PaintThresholdSegments(self,value)
 local vals,ons,offs=self._threshValues,self._threshOn,self._threshOff
 local changed,active=false,0
 for i=1,self.count do
  local on=value>=vals[i]
  if on then active=active+1 end
  local color=on and ons[i] or offs[i]
  local t=self.parts[i]
  if t._segColor~=color then
   SolidColor(t,color);t._segColor=color;changed=true
  end
 end
 self.activeCount=active
 return changed
end
local function SetSegments(self,value)
 if not Finite(value) then error("invalid count",2) end
 if self._threshValues then
  if self.value==value then return false end
  self.value=value
  return PaintThresholdSegments(self,value)
 end
 local new=mathMin(self.count,mathMax(0,floor(value)))
 local old=self.value
 if old==new then return false end
 local color=new>old and self._on or self._off
 for i=mathMin(new,old)+1,mathMax(new,old) do
  local t=self.parts[i]
  SolidColor(t,color);t._segColor=color
 end
 self.value,self.activeCount=new,new
 return true
end
local function SetSegmentThresholds(self,thresholds)
 if thresholds==nil then
  if not self._threshValues then return false end
  self._threshValues,self._threshOn,self._threshOff=nil,nil,nil
  local active=mathMin(self.count,mathMax(0,floor(self.value or 0)))
  for i=1,self.count do
   local color=i<=active and self._on or self._off
   local t=self.parts[i]
   if t._segColor~=color then SolidColor(t,color);t._segColor=color end
  end
  self.value,self.activeCount=active,active
  return true
 end
 if type(thresholds)~="table" or #thresholds>self.count then error("invalid segment thresholds",2) end
 local vals,ons,offs=self._threshValues or {},self._threshOn or {},self._threshOff or {}
 for i=1,self.count do
  local entry=thresholds[i]
  local limit,on,off=i,self._on,self._off
  if type(entry)=="number" then
   if not Finite(entry) then error("invalid threshold at "..i,2) end
   limit=entry
  elseif type(entry)=="table" then
   if entry.value~=nil then
    if not Finite(entry.value) then error("invalid threshold at "..i,2) end
    limit=entry.value
   end
   if entry.color~=nil then on=Color(self._ui,entry.color) end
   if entry.off~=nil then off=Color(self._ui,entry.off) end
  elseif entry~=nil then
   error("invalid threshold at "..i,2)
  end
  vals[i],ons[i],offs[i]=limit,on,off
 end
 self._threshValues,self._threshOn,self._threshOff=vals,ons,offs
 PaintThresholdSegments(self,self.value or 0)
 return true
end
local function SetSegmentDirection(self,direction)
 local dir=DirSpec(direction)
 if self._dir==dir then return false end
 self._dir,self.direction,self._dirDirty=dir,dir.name,true
 for i=1,self.count do self.parts[i]:ClearAllPoints() end
 RailLayout(self,self:GetWidth(),self:GetHeight())
 return true
end
local function SetSegmentColor(self,onToken,offToken)
 local on=onToken and Color(self._ui,onToken) or self._on
 local off=offToken and Color(self._ui,offToken) or self._off
 if on==self._on and off==self._off then return false end
 local prevOn,prevOff=self._on,self._off
 self._on,self._off=on,off
 if self._threshValues then
  for i=1,self.count do
   if self._threshOn[i]==prevOn then self._threshOn[i]=on end
   if self._threshOff[i]==prevOff then self._threshOff[i]=off end
  end
  PaintThresholdSegments(self,self.value or 0)
 else
  for i=1,self.count do
   local color=i<=self.value and on or off
   local t=self.parts[i]
   if t._segColor~=color then SolidColor(t,color);t._segColor=color end
  end
 end
 return true
end
function factories.SegmentedBar(ui,parent,count,options)
 count=Slots(count)
 local o=options or EMPTY
 local dirName=o.direction
 if not dirName then
  if o.vertical then dirName=o.reverse and "down" or "up"
  else dirName=o.reverse and "left" or "right" end
 end
 local dir=DirSpec(dirName)
 local defaultW=dir.vertical and "progressHeight" or "progressWidth"
 local defaultH=dir.vertical and "progressWidth" or "progressHeight"
 local f=Frame(ui,parent,o.width or defaultW,o.height or defaultH)
 f._ui,f._dir,f.direction=ui,dir,dir.name
 f._gap=mathMax(0,ui:ResolveValue(o.gap or "partyIconGap"))
 f._on,f._off=Color(ui,o.color or "primary"),Color(ui,o.track or "track")
 f.parts,f.value,f.activeCount,f.count={},0,0,count
 for i=1,count do
  local t=Solid(f,"ARTWORK",f._off);t._segColor=f._off;f.parts[i]=t
 end
 Rail(ui,f,o)
 if ui._materials or o.materials then
  for i=1,count do f.parts[i]._skinSolid=f._off end
  ui:BindMaterials(f,"SegmentedBar",{fill=f.parts,rail=f.railMask},o.materials)
 end
 f.SetValue,f.SetThresholds,f.SetDirection,f.SetColor=SetSegments,SetSegmentThresholds,SetSegmentDirection,SetSegmentColor
 if o.thresholds then f:SetThresholds(o.thresholds) end
 f:SetValue(o.value or 0)
 RailLayout(f,f:GetWidth(),f:GetHeight());f:SetScript("OnSizeChanged",RailLayout)
 return f
end
local function ArrangeStack(self,width,height)
 if height then FitRail(self,width,height) end
 self._width=width
 local sum,x=0,0
 for i=1,self.count do
  local t=self.parts[i]
  local value=self.values[i]
  if value>0 then
   sum=sum+value
   local right=sum/self.total*width
   if t._left~=x then
    t:SetPoint("TOPLEFT",x,0);t:SetPoint("BOTTOMLEFT",x,0);t._left=x
   end
   if t._right~=right or t._start~=x then t:SetWidth(right-x);t._right,t._start=right,x end
   if not t._present then t:Show() end
   x=right
  elseif t._present~=false then t:Hide() end
  t._present=value>0
 end
end
local function SetStack(self,values)
 local total,changed=0,false
 for i=1,self.count do
  local value=values[i] or 0
  if not Finite(value) or value<0 then error("invalid segment value",2) end
  if self.values[i]~=value then changed=true end
  total=total+value
 end
 if not Finite(total) or #values>self.count then error("invalid stack",2) end
 if not changed then return false end
 self.total=total
 for i=1,self.count do self.values[i]=values[i] or 0 end
 ArrangeStack(self,self._width)
 return true
end
function factories.StackedBar(ui,parent,colors,options)
 local n=Slots(#colors)
 local o=options or {}
 local f=Frame(ui,parent,o.width or "progressWidth",o.height or "progressHeight")
 f.parts,f.values,f.count,f._width={},{},n,f:GetWidth()
 for i=1,n do f.parts[i]=Solid(f,"ARTWORK",Color(ui,colors[i])) end
 Rail(ui,f,o)
 if ui._materials or o.materials then
  for i=1,n do f.parts[i]._skinSolid=Color(ui,colors[i]) end
  ui:BindMaterials(f,"StackedBar",{fill=f.parts,rail=f.railMask},o.materials)
 end
 f.SetValues=SetStack;f:SetValues(o.values or {})
 f:SetScript("OnSizeChanged",ArrangeStack)
 return f
end

local function ToggleValue(self,selected)
 selected=selected==true
 if self.active==selected then return false end
 self:SetActive(selected)
 if self._symbols then self.icon:SetSprite(self._symbols[selected and 2 or 1]) end
 return true
end
local function ToggleClick(self)
 self:SetValue(not self.active)
 if self._change then self._change(self.active,self) end
end
local function ToggleGet(self) return self.active==true end
function factories.ToggleButton(ui,parent,text,onChange,options)
 local o=options or {}
 local b=ui.C.Button(parent,text,o.width or "buttonWidth",ToggleClick,o)
 b._change=onChange;b.SetValue,b.GetValue=ToggleValue,ToggleGet
 b:SetValue(o.value)
 return b
end
function factories.IconToggle(ui,parent,off,on,onChange,options)
 local o=options or {}
 if not ui._spriteIds[off] or not ui._spriteIds[on] then error("expected two named sprites",2) end
 local b=ui.C.IconButton(parent,off,o.size or "buttonHeight",ToggleClick,o)
 b._symbols={off,on};b._change=onChange;b.SetValue,b.GetValue=ToggleValue,ToggleGet
 b.selectionMark=false
 b:SetValue(o.value)
 return b
end

local function StepValue(self,value)
 if not Finite(value) then error("invalid stepper value",2) end
 value=mathMax(self.min,mathMin(self.max,value))
 if self.value==value then return false end
 self.value=value
 self._ui:SetText(self.label,self.format and self.format(value) or tostring(value))
 self.minus:SetAvailable(value>self.min)
 self.plus:SetAvailable(value<self.max)
 return true
end
local function StepClick(button)
 local f=button:GetParent()
 if f:SetValue(f.value+button.delta) and f._change then f._change(f.value,f) end
end
local function GetValue(self) return self.value end
function factories.NumberStepper(ui,parent,options)
 local o=options or {}
 local low,high=o.min or 0,o.max or 100
 if not Finite(low) or not Finite(high) or low>high then error("invalid stepper range",2) end
 local step=Positive(o.step or 1)
 local width=ui:ResolveValue(o.width or "stepperWidth")
 local buttonWidth=ui:ResolveValue(o.buttonWidth or "stepperButtonWidth")
 if width<=buttonWidth*2 then error("stepper needs room for its value",2) end
 local f=Frame(ui,parent,width,"compactHeight")
 f._ui,f.min,f.max,f._change,f.format=ui,low,high,o.onChange,o.format
 f.fill=ui.C.Panel(f,"surfaceHigh","compactRadius")
 if ui._materials or o.materials then ui:BindMaterials(f,"NumberStepper",{surface=f.fill},o.materials) end
 f.label=ui.C.Text(f,"","label","text",width-buttonWidth*2)
 f.label:SetPoint("CENTER");f.label:SetJustifyH("CENTER")
 local style={variant="compact"}
 f.minus=ui.C.Button(f,"−",buttonWidth,StepClick,style);f.minus:SetPoint("LEFT");f.minus.delta=-step
 f.plus=ui.C.Button(f,"+",buttonWidth,StepClick,style);f.plus:SetPoint("RIGHT");f.plus.delta=step
 f.SetValue,f.GetValue=StepValue,GetValue
 f:SetValue(o.value or low)
 return f
end
local function SetSearch(self,value)
 if value==self.box:GetText() then return false end
 self._silent=true
 self.box:SetText(value)
 self._silent=nil
 return true
end
local function ClearSearch(button)
 local self=button:GetParent()
 self.box:SetText("")
end
local function SearchChange(box,user)
 local shell=box:GetParent()
 local text=box:GetText()
 if text==shell._query then return end
 shell._query=text
 shell.clear:SetShown(text~="")
 if not shell._silent and shell._onQuery then shell._onQuery(text,shell,user) end
end
local function SearchWidth(self,width)
 self.placeholder:SetWidth(mathMax(1,width-self._reserve))
end
function factories.SearchBox(ui,parent,width,placeholder,onChange)
 local C,T=ui.C,ui._tokens
 width=Positive(ui:ResolveValue(width or "viewportWidth"))
 local f=C.Edit(parent,width,T.fieldHeight,false,true)
 f._onQuery=onChange;f._query="";f.SetValue=SetSearch
 f.clear=C.IconButton(f,"dismiss",T.compactHeight,ClearSearch,{iconSize=T.railIconSize})
 f.clear:SetPoint("RIGHT",-T.editInset,0);f.clear:Hide()
 f.box:ClearAllPoints()
 f.box:SetPoint("TOPLEFT",T.editInset,-T.editVerticalInset)
 f.box:SetPoint("BOTTOMRIGHT",-T.editInset-T.compactHeight,T.editVerticalInset)
 f:SetPlaceholder(placeholder or "")
 f._reserve=T.editInset*2+T.compactHeight
 SearchWidth(f,width);f:HookScript("OnSizeChanged",SearchWidth)
 f.box:HookScript("OnTextChanged",SearchChange)
 return f
end
local function SetStat(self,value)
 if value==self.value then return false end
 self.value=value
 self._ui:SetText(self.label,self.format and self.format(value) or tostring(value))
 return true
end
function factories.Stat(ui,parent,title,value,options)
 local o=options or {}
 local f=Frame(ui,parent,o.width or "progressWidth",o.height or "listRowHeight")
 f._ui,f.format=ui,o.format
 f.title=ui.C.Text(f,title,"caption","muted");f.title:SetPoint("TOPLEFT")
 f.label=ui.C.Text(f,"","heading",o.color or "text");f.label:SetPoint("BOTTOMLEFT")
 f.SetValue=SetStat;f:SetValue(value)
 return f
end
local function ValidateCooldown(start,duration,rate)
 if start==nil or duration==nil or duration==0 then return false end
 if not Finite(start) or not Finite(duration) or duration<0 then error("invalid cooldown timing",3) end
 if rate~=nil and (not Finite(rate) or rate<=0) then error("invalid cooldown rate",3) end
 return true
end
local function ApplyCooldown(state,ui,host,start,duration,rate,opts)
 if not ValidateCooldown(start,duration,rate) then
  if not state._cdActive then return false end
  state._cooldown:Clear()
  state._cdActive,state._cdStart,state._cdDuration,state._cdRate=false,nil,nil,nil
  return true
 end
 if state._cdActive and state._cdStart==start and state._cdDuration==duration and state._cdRate==rate then return false end
 local cd=state._cooldown
 if not cd then
  local ctor=ui.C.CooldownOverlay
  if type(ctor)~="function" then error("CooldownOverlay component unavailable",3) end
  cd=ctor(host,opts)
  state._cooldown=cd
 end
 cd:SetCooldown(start,duration,rate)
 state._cdActive,state._cdStart,state._cdDuration,state._cdRate=true,start,duration,rate
 return true
end
local function ValidateCooldownSpec(spec)
 if spec==nil or spec==false then return end
 if type(spec)~="table" then error("invalid cooldown options",3) end
 ValidateCooldown(spec.start or spec[1],spec.duration or spec[2],spec.rate or spec[3])
end
local function ApplyCooldownSpec(state,ui,host,spec)
 if spec==nil or spec==false then return ApplyCooldown(state,ui,host,nil) end
 if type(spec)~="table" then error("invalid cooldown options",3) end
 return ApplyCooldown(state,ui,host,spec.start or spec[1],spec.duration or spec[2],spec.rate or spec[3],spec)
end
local function ValidateGlowSpec(spec)
 if spec==nil or spec==false or spec==true or type(spec)=="string" then return end
 if type(spec)~="table" then error("invalid glow options",3) end
 if spec.key~=nil and type(spec.key)~="string" then error("invalid glow key",3) end
end
local function TriggerGlow(state)
 local h=state._glow
 if not h or h.released then return false end
 return h:Trigger()
end
local function ApplyGlow(state,ui,host,spec,defaultKey)
 local glow=state._glow
 if spec==nil or spec==false then return glow and glow:Stop() or false end
 ValidateGlowSpec(spec)
 local changed
 state._glow,changed=Library._SlotGlow(ui,host,glow,spec,defaultKey)
 return changed
end
local function ValidateBadge(ui,value,color,point)
 if type(value)=="table" then
  point=value.point or point
  color=value.color or color
  if value.value~=nil then value=value.value
  elseif value.text~=nil then value=value.text
  elseif value.dot then value=true
  else value=nil end
 end
 if point~=nil and not ANCHORS[point] then error("invalid anchor point: "..tostring(point),3) end
 if value==nil or value==false or value=="" then return end
 if value~=true and type(value)~="string" and type(value)~="number" then error("invalid badge value",3) end
 if color~=nil then Color(ui,color) end
end
local function ApplyBadge(state,ui,host,anchorTo,value,color,point,defaultColor,defaultPoint)
 if type(value)=="table" then
  point=value.point or point
  color=value.color or color
  if value.value~=nil then value=value.value
  elseif value.text~=nil then value=value.text
  elseif value.dot then value=true
  else value=nil end
 end
 if point~=nil and not ANCHORS[point] then error("invalid anchor point: "..tostring(point),3) end
 if value==nil or value==false or value=="" then
  if not state._badgeMode then return false end
  if state.badgeDot then state.badgeDot:Hide() end
  if state.badgeLabel then state.badgeLabel:Hide();ui:SetText(state.badgeLabel,"") end
  state._badgeMode,state._badgeVal,state._badgeColor,state._badgePoint=nil,nil,nil,nil
  return true
 end
 local p=point or defaultPoint or "TOPRIGHT"
 local c=Color(ui,color or defaultColor or (value==true and "primary" or "text"))
 if value==true then
  if state._badgeMode=="dot" and state._badgeColor==c and state._badgePoint==p then return false end
  if state.badgeLabel then state.badgeLabel:Hide();ui:SetText(state.badgeLabel,"") end
  local dot=state.badgeDot
  if not dot then
   dot=ui.C.StatusDot(host,{color=c})
   state.badgeDot=dot
  else
   dot:SetColor(c);dot:Show()
  end
  if state._badgeDotPoint~=p then
   dot:ClearAllPoints()
   if anchorTo and anchorTo~=host then dot:SetPoint(p,anchorTo,p) else dot:SetPoint(p) end
   state._badgeDotPoint=p
  end
  state._badgeMode,state._badgeVal,state._badgeColor,state._badgePoint="dot",true,c,p
  return true
 end
 if type(value)~="string" and type(value)~="number" then error("invalid badge value",3) end
 local text=tostring(value)
 if state._badgeMode=="text" and state._badgeVal==text and state._badgeColor==c and state._badgePoint==p then return false end
 if state.badgeDot then state.badgeDot:Hide() end
 local lbl=state.badgeLabel
 if not lbl then
  lbl=ui.C.Text(host,"","caption",c)
  state.badgeLabel=lbl
 else
  ui:Color(lbl,c);lbl:Show()
 end
 ui:SetText(lbl,text)
 if state._badgeLabelPoint~=p then
  lbl:ClearAllPoints()
  if anchorTo and anchorTo~=host then lbl:SetPoint(p,anchorTo,p) else lbl:SetPoint(p) end
  state._badgeLabelPoint=p
 end
 state._badgeMode,state._badgeVal,state._badgeColor,state._badgePoint="text",text,c,p
 return true
end
local function ClearLayers(state,ui)
 local changed=false
 if ApplyBadge(state,ui,nil,nil,nil) then changed=true end
 if ApplyCooldown(state,ui,nil,nil) then changed=true end
 if ApplyGlow(state,ui,nil,nil) then changed=true end
 return changed
end
local function ReleaseLayers(state,ui)
 ClearLayers(state,ui)
 if state._cooldown then state._cooldown:Release();state._cooldown=nil end
 if state._glow then state._glow:Release();state._glow=nil end
 state._cdActive,state._cdStart,state._cdDuration,state._cdRate=nil,nil,nil,nil
end

-- Presentation is independent of click availability. On slot reuse, absent
-- fields restore full saturation, brightness and opacity in the same update.
local function IconStyle(icon,style)
 local gray=style and style.desaturated==true or false
 local alpha=style and style.alpha or 1
 local shade=style and style.shade or 1
 local changed=false
 if gray~=(icon._gray or false) then
  icon._spriteOwner.Client:Desaturate(icon,gray)
  icon._gray=gray;changed=true
 end
 if shade~=(icon._shade or 1) then
  icon:SetVertexColor(shade,shade,shade)
  icon._shade=shade
  icon:SetAlpha(alpha);icon._opacity=alpha;changed=true
 elseif alpha~=(icon._opacity or 1) then
  icon:SetAlpha(alpha);icon._opacity=alpha;changed=true
 end
 return changed
end
local function Unit(n) return n==nil or Finite(n) and n>=0 and n<=1 end
local function OverflowMode(value)
 if value==nil or value==false or value=="error" then return "error" end
 if value=="clip" then return "clip" end
 if value=="badge" or value==true then return "badge" end
 error("invalid overflow mode: "..tostring(value),3)
end
local function PlaceStripNode(node,dir,index,pitch)
 local offset=(index-1)*pitch
 node:ClearAllPoints()
 node:SetPoint(dir.point,dir.dx*offset,dir.dy*offset)
end
local function EnsureStripHost(self,index)
 local hosts=self._hosts
 if not hosts then hosts={};self._hosts=hosts end
 local host=hosts[index]
 if not host then
  host=CreateFrame("Frame",nil,self)
  host:SetSize(self._size,self._size)
  PlaceStripNode(host,self._dir,index,self._pitch)
  hosts[index]=host
 end
 return host
end
local function ApplyStripStack(self,index,icon,value)
 local stacks=self._stacks
 local label=stacks and stacks[index]
 if label and label._countRaw==value then
  if value==nil or value==false or (type(value)=="number" and value<=1) or value=="" then
   if label:IsShown() then label:Hide();return true end
   return false
  end
  if not label:IsShown() then label:Show();return true end
  return false
 end
 local text=CountText(value)
 if not text then
  if label then
   label._countRaw=value
   if label:IsShown() then label:Hide();self._ui:SetText(label,"");return true end
  end
  return false
 end
 if not label then
  if not stacks then stacks={};self._stacks=stacks end
  label=self._ui.C.Text(self,"","caption","text")
  label:SetPoint(self._countPoint,icon,self._countPoint)
  stacks[index]=label
  label._countRaw=value
  self._ui:SetText(label,text)
  return true
 end
 label._countRaw=value
 local changed=label._text~=text or not label:IsShown()
 self._ui:SetText(label,text)
 if not label:IsShown() then label:Show() end
 return changed
end
local function SetIcons(self,names,styles)
 local total=#names
 local visible,overflowCount=total,0
 if total>self.capacity then
  if self.overflow=="error" then error("icon strip capacity exceeded",2) end
  if self.overflow=="clip" then
   visible=self.capacity;overflowCount=total-visible
  else
   visible=mathMax(0,self.capacity-1);overflowCount=total-visible
  end
 end
 for i=1,visible do
  local entry=names[i]
  local sprite=type(entry)=="table" and (entry.sprite or entry.name or entry[1]) or entry
  if not self._ui._spriteIds[sprite] then error("unknown sprite: "..tostring(sprite),2) end
  local style=styles and styles[i] or (type(entry)=="table" and entry or nil)
  if style then
   if type(style)~="table" or not Unit(style.alpha) or not Unit(style.shade) or
      style.desaturated~=nil and type(style.desaturated)~="boolean" then error("invalid icon style at "..i,2) end
   local stack=style.count~=nil and style.count or style.stacks
   if stack~=nil then ValidateCount(stack) end
   if style.badge~=nil or style.badgeColor~=nil or style.badgePoint~=nil then
    ValidateBadge(self._ui,style.badge,style.badgeColor,style.badgePoint)
   end
   if style.cooldown~=nil then ValidateCooldownSpec(style.cooldown) end
   if style.glow~=nil then ValidateGlowSpec(style.glow) end
  end
 end
 local previous=self.visibleCount
 local changes=0
 local ui=self._ui
 for i=1,visible do
  local entry=names[i]
  local sprite=type(entry)=="table" and (entry.sprite or entry.name or entry[1]) or entry
  local style=styles and styles[i] or (type(entry)=="table" and entry or nil)
  local icon=self.icons[i]
  local changed=false
  if not icon then
   icon=ui.C.Sprite(self,sprite,self._size)
   PlaceStripNode(icon,self._dir,i,self._pitch)
   self.icons[i]=icon;changed=true
   if self._lycheeSkin then ui:_MaterialPart(self,"icon",icon) end
  else changed=icon:SetSprite(sprite) end
  if IconStyle(icon,style) then changed=true end
  local stack=style and (style.count~=nil and style.count or style.stacks)
  if stack~=nil or (self._stacks and self._stacks[i]) then
   if ApplyStripStack(self,i,icon,stack) then changed=true end
  end
  local wantBadge=style and style.badge
  local wantCd=style and style.cooldown
  local wantGlow=style and style.glow
  local layers=self._layers
  local layer=layers and layers[i]
  if wantBadge~=nil or wantCd~=nil or wantGlow~=nil or layer then
   if not layer then
    if not layers then layers={};self._layers=layers end
    layer={};layers[i]=layer
   end
   if ApplyBadge(layer,ui,self,icon,wantBadge,style and style.badgeColor,style and style.badgePoint,self._badgeColor,self._badgePoint) then
    changed=true
   end
   if wantCd~=nil or layer._cooldown then
    local host=(wantCd and wantCd~=false) and EnsureStripHost(self,i) or (self._hosts and self._hosts[i])
    if ApplyCooldownSpec(layer,ui,host,wantCd) then changed=true end
   end
   if wantGlow~=nil or layer._glow then
    local host=(wantGlow and wantGlow~=false) and EnsureStripHost(self,i) or (self._hosts and self._hosts[i])
    if ApplyGlow(layer,ui,host,wantGlow,"slot") then changed=true end
   end
   local host=self._hosts and self._hosts[i]
   if host then host:SetShown(layer._cdActive==true or layer._glow~=nil and layer._glow.active) end
  end
  if i>previous then icon:Show();changed=true end
  if changed then changes=changes+1 end
 end
 for i=visible+1,previous do
  self.icons[i]:Hide()
  if self._stacks and self._stacks[i] then
   local label=self._stacks[i]
   label._countRaw=nil;label:Hide();ui:SetText(label,"")
  end
  if self._layers and self._layers[i] then ClearLayers(self._layers[i],ui) end
  if self._hosts and self._hosts[i] then self._hosts[i]:Hide() end
  changes=changes+1
 end
 if self.overflow=="badge" and overflowCount>0 then
  local badge=self.overflowBadge
  local text=self._overflowFormat and self._overflowFormat(overflowCount) or ("+"..overflowCount)
  if not badge then
   badge=CreateFrame("Frame",nil,self)
   badge:SetSize(self._size,self._size)
   PlaceStripNode(badge,self._dir,self.capacity,self._pitch)
   badge.fill=Solid(badge,"BACKGROUND",self._overflowBg);badge.fill:SetAllPoints(badge)
   badge.label=ui.C.Text(badge,"","caption",self._overflowColor)
   badge.label:SetPoint("CENTER");badge.label:SetJustifyH("CENTER")
   self.overflowBadge=badge
   ui:SetText(badge.label,text)
   changes=changes+1
  else
   local wasShown=badge:IsShown()
   local prevText=badge.label._text
   if not wasShown then badge:Show() end
   ui:SetText(badge.label,text)
   if not wasShown or prevText~=text then changes=changes+1 end
  end
 elseif self.overflowBadge and self.overflowBadge:IsShown() then
  self.overflowBadge:Hide()
  changes=changes+1
 end
 self.count,self.visibleCount,self.overflowCount=visible,visible,overflowCount
 return changes
end
local function SetStripDirection(self,direction)
 local dir=DirSpec(direction)
 if self._dir==dir then return false end
 self._dir,self.direction=dir,dir.name
 local span=self.capacity*self._size+(self.capacity-1)*self._gap
 if dir.vertical then self:SetSize(self._size,span) else self:SetSize(span,self._size) end
 for i=1,#self.icons do PlaceStripNode(self.icons[i],dir,i,self._pitch) end
 if self._hosts then
  for i,host in pairs(self._hosts) do PlaceStripNode(host,dir,i,self._pitch) end
 end
 if self.overflowBadge then PlaceStripNode(self.overflowBadge,dir,self.capacity,self._pitch) end
 return true
end
local function ClearStrip(self)
 return self:SetItems(EMPTY)
end
local function ReleaseStrip(self)
 ClearStrip(self)
 if self._layers then
  for _,layer in pairs(self._layers) do ReleaseLayers(layer,self._ui) end
  self._layers=nil
 end
 self.released=true
 self._ui:_ReleaseColors(self)
end
function factories.IconStrip(ui,parent,capacity,options)
 capacity=Slots(capacity)
 local o=options or EMPTY
 local size=Positive(ui:ResolveValue(o.size or "partyIconSize"))
 local gap=ui:ResolveValue(o.gap or "partyIconGap")
 if not Finite(gap) or gap<0 then error("invalid spacing",2) end
 local dir=DirSpec(o.direction or "right")
 local overflow=OverflowMode(o.overflow)
 local span=capacity*size+(capacity-1)*gap
 local f=Frame(ui,parent,dir.vertical and size or span,dir.vertical and span or size)
 f._ui,f._size,f._gap,f._pitch=ui,size,gap,size+gap
 f._dir,f.direction,f.overflow=dir,dir.name,overflow
 f._countPoint=Anchor(o.countPoint,"BOTTOMRIGHT")
 f._badgePoint=Anchor(o.badgePoint,"TOPRIGHT")
 f._badgeColor=o.badgeColor or "primary"
 f._overflowFormat=o.overflowFormat
 if overflow=="badge" then
  f._overflowBg=Color(ui,o.overflowBackground or "surfaceHigh")
  f._overflowColor=Color(ui,o.overflowColor or "text")
 end
 f.capacity,f.count,f.visibleCount,f.overflowCount=capacity,0,0,0
 f.icons={}
 if ui._materials or o.materials then ui:BindMaterials(f,"IconStrip",{},o.materials) end
 f.SetItems,f.SetDirection,f.Clear,f.Release=SetIcons,SetStripDirection,ClearStrip,ReleaseStrip
 if o.items then f:SetItems(o.items,o.styles) end
 return f
end

local function SetCount(self,count)
 if count==self.count then return false end
 local text=CountText(count)
 self.count=count
 if not text then
  if self.label and not self.label._annotationHidden then self.label:Hide();self.label._annotationHidden=true;self._ui:SetText(self.label,"") end
  return true
 end
 if not self.label then
  self.label=self._ui.C.Text(self,"","caption","text")
  self.label:SetPoint(self._countPoint or "BOTTOMRIGHT")
 end
 if self.label._annotationHidden then self.label:Show();self.label._annotationHidden=nil end
 self._ui:SetText(self.label,text)
 return true
end
local function SlotBadge(self,value,color,point)
 return ApplyBadge(self,self._ui,self,self,value,color,point,self._badgeColor,self._badgePoint)
end
local function SlotCooldown(self,start,duration,rate)
 if type(start)=="table" then return ApplyCooldownSpec(self,self._ui,self,start) end
 return ApplyCooldown(self,self._ui,self,start,duration,rate)
end
local function SlotClearCooldown(self)
 return ApplyCooldown(self,self._ui,self,nil)
end
local function SlotGlow(self,options)
 return ApplyGlow(self,self._ui,self,options,"slot")
end
local function SlotClearGlow(self)
 return ApplyGlow(self,self._ui,self,nil,"slot")
end
local function SlotStyle(self,style)
 if style~=nil and (type(style)~="table" or not Unit(style.alpha) or not Unit(style.shade) or
    style.desaturated~=nil and type(style.desaturated)~="boolean") then error("invalid icon style",2) end
 return IconStyle(self.icon,style)
end
local function SetSlot(self,name,count,opts)
 if opts~=nil and type(opts)~="table" then error("invalid slot options",2) end
 if name~=nil and not self._ui._spriteIds[name] then error("unknown sprite: "..tostring(name),2) end
 if count~=nil then ValidateCount(count) end
 if opts then
  if opts.style~=nil and (type(opts.style)~="table" or not Unit(opts.style.alpha) or not Unit(opts.style.shade) or
     opts.style.desaturated~=nil and type(opts.style.desaturated)~="boolean") then error("invalid icon style",2) end
  if opts.badge~=nil or opts.badgeColor~=nil or opts.badgePoint~=nil then
   ValidateBadge(self._ui,opts.badge,opts.badgeColor,opts.badgePoint)
  end
  if opts.cooldown~=nil then ValidateCooldownSpec(opts.cooldown) end
  if opts.glow~=nil then ValidateGlowSpec(opts.glow) end
 end
 local changed=false
 if name==nil then
  if self.name~=nil or self.icon:IsShown() then self.name=nil;self.icon:Hide();changed=true end
  if SetCount(self,nil) then changed=true end
  if IconStyle(self.icon,nil) then changed=true end
  if ClearLayers(self,self._ui) then changed=true end
  return changed
 end
 if not self.icon:IsShown() then self.icon:Show();changed=true end
 if self.icon:SetSprite(name) or self.name~=name then self.name=name;changed=true end
 if SetCount(self,count) then changed=true end
 if IconStyle(self.icon,opts and opts.style) then changed=true end
 if ApplyBadge(self,self._ui,self,self,opts and opts.badge,opts and opts.badgeColor,opts and opts.badgePoint,self._badgeColor,self._badgePoint) then changed=true end
 if ApplyCooldownSpec(self,self._ui,self,opts and opts.cooldown) then changed=true end
 if ApplyGlow(self,self._ui,self,opts and opts.glow,"slot") then changed=true end
 return changed
end
local function ClearSlot(self)
 return SetSlot(self,nil)
end
local function ReleaseSlot(self)
 if self._lycheeSkin then self._ui:UnbindMaterials(self) end
 SetSlot(self,nil)
 ReleaseLayers(self,self._ui)
 self.released=true
 self._ui:_ReleaseColors(self)
end
function factories.IconSlot(ui,parent,name,options)
 local o=options or EMPTY
 local size=o.size or "buttonHeight"
 local f=Frame(ui,parent,size,size)
 f._ui,f.name=ui,name
 f._countPoint=Anchor(o.countPoint,"BOTTOMRIGHT")
 f._badgePoint=Anchor(o.badgePoint,"TOPRIGHT")
 f._badgeColor=o.badgeColor or "primary"
 f.icon=ui.C.Sprite(f,name,ui:ResolveValue(size))
 f.icon:SetAllPoints(f)
 if o.mask or o.round then ui:RoundIcon(f.icon,o.mask) end
 if ui._materials or o.materials then ui:BindMaterials(f,"IconSlot",{icon=f.icon,mask=f.icon._lycheeMask},o.materials) end
 f.SetCount,f.SetItem=SetCount,SetSlot
 f.SetBadge,f.SetCooldown,f.ClearCooldown=SlotBadge,SlotCooldown,SlotClearCooldown
 f.SetGlow,f.ClearGlow,f.TriggerGlow,f.SetStyle=SlotGlow,SlotClearGlow,TriggerGlow,SlotStyle
 f.Clear,f.Release=ClearSlot,ReleaseSlot
 if o.count~=nil then f:SetCount(o.count) end
 if o.style~=nil then f:SetStyle(o.style) end
 if o.badge~=nil then f:SetBadge(o.badge,o.badgeColor,o.badgePoint) end
 if o.cooldown~=nil then f:SetCooldown(o.cooldown) end
 if o.glow~=nil then f:SetGlow(o.glow) end
 return f
end
local function UpdateEmpty(self,title,detail)
 self._ui:SetText(self.title,title);self._ui:SetText(self.detail,detail or "")
end
function factories.EmptyState(ui,parent,title,detail,options)
 local o=options or {}
 local f=Frame(ui,parent,o.width or "tooltipWidth",o.height or "emptyHeight")
 f._ui=ui
 f.icon=ui.C.Sprite(f,o.icon or "empty-state",ui._tokens.buttonHeight);f.icon:SetPoint("TOP")
 f.title=ui.C.Text(f,"","body","text",f:GetWidth())
 f.title:SetJustifyH("CENTER");f.title:SetPoint("TOP",f.icon,"BOTTOM",0,-ui._tokens.sectionGap)
 f.detail=ui.C.Text(f,"","caption","muted",f:GetWidth())
 f.detail:SetJustifyH("CENTER");f.detail:SetPoint("TOP",f.title,"BOTTOM",0,-ui._tokens.stepGap)
 f.SetContent=UpdateEmpty;f:SetContent(title,detail)
 return f
end
local function Measure(ui,value)
 return Positive(ui:ResolveValue(value))
end
local function Gap(ui,value)
 local n=ui:ResolveValue(value)
 if not Finite(n) or n<0 then error("invalid spacing",3) end
 return n
end
local function SurfaceTexture(ui,parent,layer,color)
 local t=parent:CreateTexture(nil,layer)
 t:SetTexture(ui._tokens.media.."surfaces.tga");VertexColor(t,color)
 return t
end
local function SurfaceShape(t,w,h,tinted)
 local upright=h>w
 local ratio=upright and h/w or w/h
 local index=ratio<2.5 and (ratio<1.25 and 0 or ratio<1.75 and 1 or 2)
  or ratio<7.5 and (ratio<3.5 and 3 or ratio<5 and 4 or 5) or ratio<11.5 and 6 or 7
 if t._tile==index and t._upright==upright then return end
 t._tile,t._upright=index,upright
 local x=index%2*.5+2/512
 local y=floor(index/2)*.25+(tinted and 34 or 2)/256
 local r,b=x+252/512,y+28/256
 if t._lycheeMaterial then
  local uv=t._lycheeMaterial.uv
  if upright then uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=x,y,r,y,x,b,r,b
  else uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=x,r,y,b end
 elseif upright then t:SetTexCoord(x,y,r,y,x,b,r,b) else t:SetTexCoord(x,r,y,b) end
end
ns.LycheeWidgetTools={BarSetup=BarSetup,Rail=Rail,FitRail=FitRail,SurfaceTexture=SurfaceTexture,SurfaceShape=SurfaceShape,Frame=Frame,Color=Color,Solid=Solid,Finite=Finite,Positive=Positive,Slots=Slots,
 Ratio=Ratio,Measure=Measure,Gap=Gap,empty=EMPTY,DirSpec=DirSpec,Anchor=Anchor,
 UnitLabel=UnitLabel,ValidateCount=ValidateCount,CountText=CountText,
 ApplyCooldown=ApplyCooldown,ApplyCooldownSpec=ApplyCooldownSpec,ValidateCooldownSpec=ValidateCooldownSpec,
 ApplyGlow=ApplyGlow,TriggerGlow=TriggerGlow,ValidateGlowSpec=ValidateGlowSpec,
 ApplyBadge=ApplyBadge,ValidateBadge=ValidateBadge,
 ClearLayers=ClearLayers,ReleaseLayers=ReleaseLayers}
