local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local SolidColor=L._SolidColor
local F=L.WidgetFactories
local min,max,floor=math.min,math.max,math.floor
local Frame,Color,Solid,Ratio=H.Frame,H.Color,H.Solid,H.Ratio
local function Hide(t)
 if t and t._visible~=false then t:Hide();t._visible=false end
end
local function Rect(t,x,y,w,h)
 if w<=0 or h<=0 then Hide(t);return end
 if t._x~=x or t._y~=y then t:SetPoint("BOTTOMLEFT",x,y);t._x,t._y=x,y end
 if t._w~=w or t._h~=h then t:SetSize(w,h);t._w,t._h=w,h end
 if t._visible==false then t:Show() end
 t._visible=true
end
local function Paint(self,index,color)
 local t=self.parts[index]
 if not t then
  t=Solid(self,"ARTWORK",color);self.parts[index]=t
  if self._lycheeSkin then t._skinSolid=color;self._lycheeSkin.ui:_MaterialPart(self,"fill",t) end
 elseif t._color~=color then SolidColor(t,color) end
 t._color=color
 return t
end
local function Scale(value,lo,span)
 if not H.Finite(value) then error("invalid data point",3) end
 return min(1,max(0,(value-lo)/span))
end
local function Span(lo,hi)
 if not H.Finite(lo) or not H.Finite(hi) then error("invalid data domain",3) end
 return H.Positive(hi-lo)
end
local function AbsorbRatio(value,total)
 if value==nil or value==0 then return 0 end
 if not H.Finite(value) or value<0 then error("expected a non-negative finite absorb value",3) end
 return value/H.Positive(total or 1)
end
local function AbsorbMode(mode)
 if mode==nil or mode=="clamp" then return "clamp" end
 if mode=="overlay" then return "overlay" end
 error("invalid absorb mode: "..tostring(mode),3)
end
local function Band(self,t,a,b,w,h)
 if self.reverse then a,b=1-b,1-a end
 if self.vertical then Rect(t,0,a*h,w,(b-a)*h)
 else Rect(t,a*w,0,(b-a)*w,h) end
end
local function MeterLayer(f,layer,color)
 local t=Solid(f,layer,color)
 if f.railMask then t:AddMaskTexture(f.railMask) end
 return t
end
local function LayoutMeterValues(self,w,h)
 local a,b=self.value,self.forecast
 local low,high=a,b
 if b<a then low,high=b,a end
 Band(self,self.fill,0,low,w,h)
 if a==b then Hide(self.preview)
 else
  local color=a<b and self.gain or self.loss
  if not self.preview then
   self.preview=MeterLayer(self,"ARTWORK",color)
   if self._lycheeSkin then self.preview._skinSolid=color;self._ui:_MaterialPart(self,"forecast",self.preview) end
   self.preview:SetDrawLayer("ARTWORK",1)
  elseif color~=self._previewColor then SolidColor(self.preview,color) end
  self._previewColor=color
  Band(self,self.preview,low,high,w,h)
 end
 local absorb=self.absorb
 if absorb>0 then
  local anchor=high
  local overflow=max(0,anchor+absorb-1)
  self.absorbOverflow=overflow
  local start,finish
  if self.absorbMode=="overlay" then
   start=max(0,min(anchor,1-min(1,absorb)))
   finish=min(1,anchor+absorb)
  else
   start=anchor
   finish=min(1,anchor+absorb)
  end
  if finish>start then
   local layer=self.absorbLayer
   if not layer then
    layer=MeterLayer(self,"ARTWORK",self.absorbColor)
    layer:SetDrawLayer("ARTWORK",2)
    self.absorbLayer=layer
    if self._lycheeSkin then layer._skinSolid=self.absorbColor;self._ui:_MaterialPart(self,"absorb",layer) end
    self._absorbPainted=self.absorbColor
   elseif self._absorbPainted~=self.absorbColor then
    SolidColor(layer,self.absorbColor)
    self._absorbPainted=self.absorbColor
   end
   Band(self,layer,start,finish,w,h)
  else
   Hide(self.absorbLayer)
  end
 elseif self.absorbLayer then
  self.absorbOverflow=0
  Hide(self.absorbLayer)
 else self.absorbOverflow=0
 end
end
local function LayoutMeterMarkers(self,w,h)
 local span=self.vertical and h or w
 if self.threshold then
  if span>0 then
   local size=min(1,self.thickness/span)
   local start=min(1-size,max(0,self.threshold-size/2))
   if not self.marker then self.marker=MeterLayer(self,"OVERLAY",self.markerColor) end
   Band(self,self.marker,start,start+size,w,h)
  end
 else Hide(self.marker) end
 local tickCount=self._tickCount
 if tickCount>0 then
  if span>0 then
   local ticks=self.ticks
   if not ticks then ticks={};self.ticks=ticks end
   local vals,cols,thicks=self._tickValues,self._tickColors,self._tickThickness
   for i=1,tickCount do
    local col=cols[i] or self.markerColor
    local t=ticks[i]
    if not t then
     t=MeterLayer(self,"OVERLAY",col);t._color=col;ticks[i]=t
     if self._lycheeSkin then t._skinSolid=col;self._ui:_MaterialPart(self,"tick",t) end
    elseif t._color~=col then
     SolidColor(t,col);t._color=col
    end
    local size=min(1,(thicks[i] or self.thickness)/span)
    local start=min(1-size,max(0,vals[i]-size/2))
    Band(self,t,start,start+size,w,h)
   end
  end
 end
end
local function LayoutMeter(self,w,h)
 self._mw,self._mh=w,h
 H.FitRail(self,w,h)
 LayoutMeterValues(self,w,h)
 LayoutMeterMarkers(self,w,h)
end
local select=select
local function MeterValue(self,value,total,forecast,...)
 local a=Ratio(value,total)
 local b=a
 if forecast and forecast~=value then
  -- The range has already been validated for the current reading.
  if not H.Finite(forecast) then error("expected a finite public value",2) end
  total=total or 1
  b=forecast<=0 and 0 or forecast>=total and 1 or forecast/total
 end
 local abs=select("#",...)>0 and AbsorbRatio((...),total) or self.absorb
 if self.value==a and self.forecast==b and self.absorb==abs then return false end
 self.value,self.forecast,self.absorb=a,b,abs
 LayoutMeterValues(self,self._mw,self._mh)
 return true
end
local function MeterAbsorb(self,value,total)
 local abs=AbsorbRatio(value,total)
 if self.absorb==abs then return false end
 self.absorb=abs
 LayoutMeterValues(self,self._mw,self._mh)
 return true
end
local function MeterAbsorbMode(self,mode)
 local m=AbsorbMode(mode)
 if self.absorbMode==m then return false end
 self.absorbMode=m
 LayoutMeterValues(self,self._mw,self._mh)
 return true
end
local function MeterReverse(self,reverse)
 reverse=reverse==true
 if (self.reverse==true)==reverse then return false end
 self.reverse=reverse
 LayoutMeter(self,self._mw,self._mh)
 return true
end
local function MeterColor(self,token)
 local c=Color(self._ui,token)
 if self._fillColor==c then return false end
 self._fillColor=c;SolidColor(self.fill,c)
 return true
end
local function MeterAbsorbColor(self,token)
 local c=Color(self._ui,token)
 if self.absorbColor==c then return false end
 self.absorbColor=c
 if self.absorbLayer then SolidColor(self.absorbLayer,c);self._absorbPainted=c end
 return true
end
local function Threshold(self,value,total)
 local t=value and Ratio(value,total) or nil
 if self.threshold==t then return false end
 self.threshold=t;LayoutMeterMarkers(self,self._mw,self._mh)
 return true
end
local function SetTicks(self,ticks,total)
 if ticks==nil or (type(ticks)=="table" and #ticks==0) then
  if self._tickCount==0 then return false end
  if self.ticks then
   for i=1,self._tickCount do Hide(self.ticks[i]) end
  end
  self._tickCount=0
  return true
 end
 if type(ticks)~="table" then error("expected a tick list",2) end
 local n=H.Slots(#ticks)
 local denom=H.Positive(total or 1)
 local same=n==self._tickCount
 local vals,cols,thicks=self._tickValues,self._tickColors,self._tickThickness
 for i=1,n do
  local entry=ticks[i]
  local raw,col,thick
  if type(entry)=="number" then
   raw=entry
  elseif type(entry)=="table" then
   raw=entry.value~=nil and entry.value or entry[1]
   if entry.color~=nil then col=Color(self._ui,entry.color) end
   if entry.thickness~=nil then thick=H.Measure(self._ui,entry.thickness) end
  else
   error("invalid tick at "..i,2)
  end
  local r=Ratio(raw,denom)
  if same and (vals[i]~=r or cols[i]~=col or thicks[i]~=thick) then same=false end
 end
 if same then return false end
 if not vals then
  vals,cols,thicks={},{},{}
  self._tickValues,self._tickColors,self._tickThickness=vals,cols,thicks
 end
 for i=1,n do
  local entry=ticks[i]
  if type(entry)=="number" then
   vals[i],cols[i],thicks[i]=Ratio(entry,denom),nil,nil
  else
   local raw=entry.value~=nil and entry.value or entry[1]
   vals[i]=Ratio(raw,denom)
   cols[i]=entry.color~=nil and Color(self._ui,entry.color) or nil
   thicks[i]=entry.thickness~=nil and H.Measure(self._ui,entry.thickness) or nil
  end
 end
 if self.ticks then
  for i=n+1,self._tickCount do Hide(self.ticks[i]) end
 end
 self._tickCount=n
 LayoutMeterMarkers(self,self._mw,self._mh)
 return true
end
function F.Meter(ui,parent,options)
 local o=options or H.empty
 local f=Frame(ui,parent,o.width or (o.vertical and "progressHeight" or "progressWidth"),
  o.height or (o.vertical and "progressWidth" or "progressHeight"))
 f._ui=ui
 f.vertical,f.reverse=o.vertical,o.reverse==true
 f.absorb,f.absorbOverflow,f.absorbMode=0,0,AbsorbMode(o.absorbMode)
 f._tickCount=0
 f.track=ui.C.Fill(f,o.track or "track")
 local fillColor=Color(ui,o.color or "primary")
 f._fillColor=fillColor
 f.fill=Solid(f,"ARTWORK",fillColor)
 f._mw,f._mh=f:GetWidth(),f:GetHeight()
 H.Rail(ui,f,o)
 H.BarSetup(ui,f,o,"Meter")
 f.gain,f.loss=Color(ui,o.gain or "good"),Color(ui,o.loss or "danger")
 f.absorbColor=Color(ui,o.absorbColor or "blue")
 f.markerColor,f.thickness=Color(ui,o.marker or "text"),H.Measure(ui,o.thickness or "fieldRing")
 f.SetValue,f.SetThreshold,f.SetTicks=MeterValue,Threshold,SetTicks
 f.SetAbsorb,f.SetAbsorbMode,f.SetReverse=MeterAbsorb,MeterAbsorbMode,MeterReverse
 f.SetColor,f.SetAbsorbColor=MeterColor,MeterAbsorbColor
 if o.absorb~=nil then f:SetValue(o.value or 0,o.total,o.forecast,o.absorb)
 else f:SetValue(o.value or 0,o.total,o.forecast) end
 if o.threshold~=nil then f:SetThreshold(o.threshold,o.total) end
 if o.ticks~=nil then f:SetTicks(o.ticks,o.total) end
 f:SetScript("OnSizeChanged",LayoutMeter)
 return f
end

local function Column(self,i,w,h)
 local pitch=(w+self.gap)/self.capacity
 local size=max(pitch-self.gap,pitch*.25)
 size=min(size,w/self.capacity)
 local t=self.parts[i]
 if t._high==0 and not self.range then Hide(t);return end
 local low,high=t._low*h,t._high*h
 local height=min(h,max(high-low,self.range and self.stroke or 0))
 Rect(t,(i-1)*(w-size)/max(1,self.capacity-1),min(h-height,low),size,height)
end
local function DrawColumns(self,w,h)
 for i=1,self.count do Column(self,i,w,h) end
end
local kind,huge,ceil=type,math.huge,math.ceil
local function DrawSamples(self,data,n,lo,span,count,from,to)
 local parts,range,previous=self.parts,self.range,self.count
 local first,changed=1,0
 if from>1 then first=floor((from-1)*n/count)+1 end
 local w,h
 for i=from,to do
  local last=floor(i*n/count)
  local a,b=huge,-huge
  for j=first,last do
   local v=data[j]
   if kind(v)~="number" or not (v>-huge and v<huge) then error("invalid data point",3) end
   if v<a then a=v end
   if v>b then b=v end
  end
  first=last+1
  a=range and (a-lo)/span or 0
  b=(b-lo)/span
  if a<0 then a=0 elseif a>1 then a=1 end
  if b<0 then b=0 elseif b>1 then b=1 end
  local t=parts[i] or Paint(self,i,self.color)
  if t._low~=a or t._high~=b or i>previous then
   if not w then w,h=self:GetWidth(),self:GetHeight() end
   t._low,t._high=a,b
   Column(self,i,w,h);changed=changed+1
  end
 end
 for i=count+1,previous do Hide(parts[i]);changed=changed+1 end
 self.count,self.sampleCount=count,n
 return changed
end
local function Samples(self,data,lo,hi)
 local n=#data
 lo,hi=lo or 0,hi or 1
 local span=Span(lo,hi)
 local count=min(self.capacity,n)
 self.low,self.high,self.span=lo,hi,span
 return DrawSamples(self,data,n,lo,span,count,1,count)
end
local function PatchSamples(self,data,first,last)
 local n=#data
 if n~=self.sampleCount then return Samples(self,data,self.low,self.high) end
 last=last or first
 if not H.Finite(first) or not H.Finite(last) or first<1 or first%1~=0 or last<first or last>n or last%1~=0 then
  error("invalid sample range",2)
 end
 local count=self.count
 return DrawSamples(self,data,n,self.low,self.span,count,ceil(first*count/n),ceil(last*count/n))
end
local function Plot(ui,parent,o,range)
 local f=Frame(ui,parent,o.width or "progressWidth",o.height or "chartHeight")
 f.capacity=H.Slots(o.capacity or ui._tokens.chartColumns)
 f.parts,f.count,f.range={},0,range
 f.color=Color(ui,o.color or "primary")
 f.gap,f.stroke=H.Gap(ui,o.gap or "chartBarGap"),H.Measure(ui,o.stroke or "chartStroke")
 f.SetValues,f.PatchSamples=Samples,PatchSamples;f:SetScript("OnSizeChanged",DrawColumns)
 if ui._materials or o.materials then ui:BindMaterials(f,range and "RangePlot" or "ColumnChart",{},o.materials) end
 if o.values then f:SetValues(o.values,o.min,o.max) end
 return f
end
function F.ColumnChart(ui,parent,options) return Plot(ui,parent,options or H.empty,false) end
function F.RangePlot(ui,parent,options) return Plot(ui,parent,options or H.empty,true) end

local function Tile(self,i,w,h)
 local dx=(w+self.gap)/self.columns
 local dy=(h+self.gap)/self.rows
 local cw=min(w/self.columns,max(dx-self.gap,dx*.25))
 local ch=min(h/self.rows,max(dy-self.gap,dy*.25))
 Rect(self.parts[i],(i-1)%self.columns*(w-cw)/max(1,self.columns-1),
  (self.rows-1-floor((i-1)/self.columns))*(h-ch)/max(1,self.rows-1),cw,ch)
end
local function Tiles(self,w,h)
 for i=1,self.capacity do Tile(self,i,w,h) end
end
local function TintCell(t,v,a,b)
 if t._skinSolid then
  local c=t._skinSolid
  c[1],c[2],c[3],c[4]=a[1]+v*(b[1]-a[1]),a[2]+v*(b[2]-a[2]),a[3]+v*(b[3]-a[3]),(a[4] or 1)+v*((b[4] or 1)-(a[4] or 1))
  SolidColor(t,c);return
 end
 t:SetColorTexture(a[1]+v*(b[1]-a[1]),a[2]+v*(b[2]-a[2]),a[3]+v*(b[3]-a[3]),(a[4] or 1)+v*((b[4] or 1)-(a[4] or 1)))
end
local function Reheat(target)
 local f=target.heatmap or target
 if f._heatEpoch==L._paletteEpoch then return end
 f._heatEpoch=L._paletteEpoch
 local a,b=f.cold,f.hot
 for i=1,f.capacity do
  local t=f.parts[i]
  TintCell(t,t._level,a,b)
 end
end
local function SetCell(self,i,value)
 if self.released then return false end
 local t=self.parts[i]
 if not t then error("invalid heatmap cell",2) end
 local v=value and Ratio(value) or 0
 if v==t._level then return false end
 t._level=v
 TintCell(t,v,self.cold,self.hot)
 return true
end
local function SetHeat(self,values)
 if #values>self.capacity then error("too many heatmap cells",2) end
 local changed=0
 for i=1,self.capacity do if SetCell(self,i,values[i]) then changed=changed+1 end end
 return changed
end
local function ReleaseHeat(f)
 if f.released then return end
 f.released=true
 f._ui:UnbindColor(f)
 f._ui:UnbindColor(f.parts)
 f._ui:_ReleaseColors(f)
 f.parts.heatmap=nil
 f:SetScript("OnSizeChanged",nil)
 f:Hide()
end
function F.Heatmap(ui,parent,options)
 local o=options or H.empty
 local cols,rows=H.Slots(o.columns or 7),H.Slots(o.rows or 4)
 local cap=H.Slots(cols*rows)
 local f=Frame(ui,parent,o.width or "progressWidth",o.height or "chartHeight")
 f.columns,f.rows,f.capacity,f.parts=cols,rows,cap,{}
 f.cold,f.hot=Color(ui,o.cold or "surfaceHigh"),Color(ui,o.hot or "primary")
 f.gap=H.Gap(ui,o.gap or "chartBarGap")
 for i=1,cap do
  local t=f:CreateTexture(nil,"ARTWORK")
  t:SetColorTexture(unpack(f.cold));t._level=0;f.parts[i]=t
 end
 if ui._liveColors then
  L._TrackColor(f,f.cold,Reheat)
  if f.cold~=f.hot then f.parts.heatmap=f;L._TrackColor(f.parts,f.hot,Reheat) end
 end
 if ui._materials or o.materials then
  for i=1,cap do f.parts[i]._skinSolid={unpack(f.cold)} end
  ui:BindMaterials(f,"Heatmap",{fill=f.parts},o.materials)
 end
 f._ui,f.SetCell,f.SetValues,f.Release=ui,SetCell,SetHeat,ReleaseHeat
 Tiles(f,f:GetWidth(),f:GetHeight());f:SetScript("OnSizeChanged",Tiles)
 return f
end

local function Interval(self,t,w,h)
 local a,b=Scale(t._start,self.start,self.span),Scale(t._end,self.start,self.span)
 local dy=h/self.lanes
 local height=max(dy*.25,dy-self.gap)
 Rect(t,a*w,h-t._lane*dy,(b-a)*w,height)
end
local function Intervals(self,w,h)
 for i=1,self.count do Interval(self,self.parts[i],w,h) end
end
local function Window(self,lo,hi)
 local span=Span(lo,hi)
 if lo==self.start and span==self.span then return false end
 self.start,self.span=lo,span;Intervals(self,self:GetWidth(),self:GetHeight())
 return true
end
local function SetIntervals(self,data)
 if #data>self.capacity then error("timeline capacity exceeded",2) end
 for i=1,#data do
  local d=data[i];local lane=d.lane or 1
  if not H.Finite(lane) or lane<1 or lane>self.lanes or lane%1~=0 then error("invalid timeline lane",2) end
  Span(d.start,d.finish)
  local t=Paint(self,i,d.color and Color(self._ui,d.color) or self.color)
  if t._start~=d.start or t._end~=d.finish or t._lane~=lane or i>self.count then
   t._start,t._end,t._lane=d.start,d.finish,lane;Interval(self,t,self:GetWidth(),self:GetHeight())
  end
 end
 for i=#data+1,self.count do Hide(self.parts[i]) end
 self.count=#data
end
function F.Timeline(ui,parent,options)
 local o=options or H.empty
 local f=Frame(ui,parent,o.width or "viewportWidth",o.height or "chartHeight")
 f.capacity,f.lanes=H.Slots(o.capacity or ui._tokens.chartColumns),H.Slots(o.lanes or 1)
 f.color,f.gap=Color(ui,o.color or "primary"),H.Gap(ui,o.gap or "chartBarGap")
 f._ui,f.parts,f.count=ui,{},0
 if ui._materials or o.materials then ui:BindMaterials(f,"Timeline",{},o.materials) end
 f.SetWindow,f.SetIntervals=Window,SetIntervals
 f:SetWindow(o.start or 0,o.finish or 1);f:SetScript("OnSizeChanged",Intervals)
 return f
end
