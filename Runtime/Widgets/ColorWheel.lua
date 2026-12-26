local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local min,max,abs,sqrt,cos,sin,atan2=math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.atan2
local rad=math.pi/180
local function RGB(h,s,v)
 local n=h/60
 local a=v*s
 local p=v-a
 local q=a*(1-abs(n%2-1))+p
 if n<1 then return v,q,p elseif n<2 then return q,v,p elseif n<3 then return p,v,q
 elseif n<4 then return p,q,v elseif n<5 then return q,p,v end
 return v,p,q
end
local function Place(w)
 if not w.hue then return end
 local angle=w.hue*rad
 local r=w.saturation*min(w:GetWidth(),w:GetHeight())*.5
 w.pointer:SetPoint("CENTER",w,"CENTER",cos(angle)*r,sin(angle)*r)
end
local function SetHSV(w,h,s,v,a)
 if w.released then return false end
 if not H.Finite(h) then error("expected hue in degrees",2) end
 h,s,v,a=h%360,H.Ratio(s),H.Ratio(v),H.Ratio(a or w.opacity or 1)
 local move=w.hue~=h or w.saturation~=s
 if not move and w.brightness==v and w.opacity==a then return false end
 w.hue,w.saturation,w.brightness,w.opacity=h,s,v,a
 w.red,w.green,w.blue=RGB(h,s,v)
 if move then Place(w) end
 return true
end
local function SetValue(w,value)
 if w.released then return false end
 local c=H.Color(w._ui,value)
 local r,g,b,a=H.Ratio(c[1]),H.Ratio(c[2]),H.Ratio(c[3]),H.Ratio(c[4] or 1)
 if r==w.red and g==w.green and b==w.blue and a==w.opacity then return false end
 local v=max(r,g,b)
 local d=v-min(r,g,b)
 local h=w.hue or 0
 if d>0 then
  if v==r then h=(g-b)/d elseif v==g then h=2+(b-r)/d else h=4+(r-g)/d end
  h=(h*60)%360
 end
 local s=v>0 and d/v or w.saturation or 0
 local move=w.hue~=h or w.saturation~=s
 w.hue,w.saturation,w.brightness,w.opacity=h,s,v,a
 w.red,w.green,w.blue=r,g,b
 if move then Place(w) end
 return true
end
local function GetValue(w) return {w.red,w.green,w.blue,w.opacity} end
local function GetHSV(w) return w.hue,w.saturation,w.brightness,w.opacity end
local function Stop(w)
 if w._ui._wheelDrag==w then
  w._ui._wheelDrag=nil
  w:SetScript("OnUpdate",nil)
  w.dragX,w.dragY=nil,nil
 end
end
local function Pick(w,first)
 local x,y=w._ui.Client:Cursor()
 if not x or not y then Stop(w);return end
 if w.dragX==x and w.dragY==y then return end
 w.dragX,w.dragY=x,y
 x,y=(x-w.cx)/w.radius,(y-w.cy)/w.radius
 local s=sqrt(x*x+y*y)
 if first and s>1 then Stop(w);return end
 local h=s==0 and w.hue or atan2(y,x)/rad
 if not SetHSV(w,h,min(s,1),w.brightness==0 and 1 or w.brightness) then return end
 if w.input then w.input(w.red,w.green,w.blue,w.opacity,w) end
 if w.change then w.change(GetValue(w),w) end
end
local function Poll(w)
 local ui=w._ui
 if ui:IsHiding() then Stop(w);return end
 if ui.Client:MouseDown("LeftButton")==false then Stop(w);return end
 Pick(w)
end
local function Start(w,button)
 local ui=w._ui
 if button~="LeftButton" or w.released or ui:IsHiding() then return end
 local left,bottom=w:GetLeft(),w:GetBottom()
 if not left or not bottom then return end
 local width,height,scale=w:GetWidth(),w:GetHeight(),w:GetEffectiveScale()
 local radius=min(width,height)*.5*scale
 if radius<=0 then return end
 if ui._wheelDrag then Stop(ui._wheelDrag) end
 w.cx,w.cy,w.radius=(left+width*.5)*scale,(bottom+height*.5)*scale,radius
 ui._wheelDrag=w
 w:SetScript("OnUpdate",Poll)
 Pick(w,true)
end
local function Finish(w,button)
 if button=="LeftButton" and w._ui._wheelDrag==w then
  if not w._ui:IsHiding() then Pick(w) end
  Stop(w)
 end
end
local function Release(w)
 Stop(w)
 w.released=true
 w.input,w.change=nil,nil
 w:EnableMouse(false);w:Hide();w._ui:_ReleaseColors(w)
end
local function Pointer(ui,parent)
 local p=ui.Client:Unsnap(parent:CreateTexture(nil,"OVERLAY"))
 p:SetTexture(ui._tokens.media.."color-controls.tga")
 p:SetTexCoord(224/256,1,.5,1)
 p:SetSize(ui._tokens.wheelCursor,ui._tokens.wheelCursor)
 return p
end
function F.ColorWheel(ui,parent,options)
 local o=options or H.empty
 local size=o.size or "wheelSize"
 local w=H.Frame(ui,parent,size,size)
 w._ui,w.change,w.input=ui,o.onChange,o.onInput
 w.disk=ui.Client:Unsnap(w:CreateTexture(nil,"ARTWORK"))
 w.disk:SetTexture(ui._tokens.media.."color-wheel.tga")
 w.disk:SetTexCoord(2/256,254/256,2/256,254/256)
 w.disk:SetAllPoints(w)
 w.pointer=Pointer(ui,w)
 if ui._materials or o.materials then ui:BindMaterials(w,"ColorWheel",{disk=w.disk,cursor=w.pointer},o.materials) end
 w.SetValue,w.GetValue,w.SetHSV,w.GetHSV=SetValue,GetValue,SetHSV,GetHSV
 w.Release,w.Stop=Release,Stop
 w:SetValue(o.value or "primary")
 w:EnableMouse(ui.Client:Has("cursor"))
 w:SetScript("OnSizeChanged",Place)
 w:SetScript("OnMouseDown",Start);w:SetScript("OnMouseUp",Finish);w:SetScript("OnHide",Stop)
 return w
end

local function RailSize(slider,width)
 local strip=slider.strip
 strip:SetWidth(width)
 local h=strip:GetHeight()
 H.FitRail(strip,width,h)
 if strip.track then strip.track:SetTexCoord(0,min(222,width*16/h)/256,33/64,49/64) end
end
local function Ramp(ui,host,label,opacity,changed)
 local t=ui._tokens
 local slider=CreateFrame("Slider",nil,host)
 slider:SetSize(t.wheelSize,t.sliderHitHeight)
 slider:SetOrientation("HORIZONTAL")
 slider:SetMinMaxValues(0,255);slider:SetValueStep(1);slider:SetObeyStepOnDrag(true)
 local strip=H.Frame(ui,slider,t.wheelSize,t.wheelRail)
 strip:SetPoint("CENTER");strip:SetFrameLevel(max(0,slider:GetFrameLevel()-1))
 slider.strip=strip
 local path=t.media.."color-controls.tga"
 if opacity then
  strip.track=ui.Client:Unsnap(strip:CreateTexture(nil,"BACKGROUND"))
  strip.track:SetTexture(path);strip.track:SetAllPoints()
 end
 local fill=ui.Client:Unsnap(strip:CreateTexture(nil,"ARTWORK"))
 fill:SetTexture(path);fill:SetAllPoints()
 fill:SetTexCoord(.5/256,255.5/256,opacity and 17/64 or 1/64,opacity and 31/64 or 15/64)
 strip.fill=fill
 if not opacity then strip.parts={fill} end
 H.Rail(ui,strip,H.empty)
 local pointer=Pointer(ui,slider);slider:SetThumbTexture(pointer)
 if ui._materials then ui:BindMaterials(slider,"ColorRamp",{controls={fill,pointer,strip.track},rail=strip.railMask}) end
 slider.title=ui.C.Text(slider,label,"caption","muted")
 slider.title:SetPoint("BOTTOMLEFT",slider,"TOPLEFT",0,t.controlGap*.5)
 slider.amount=ui.C.Text(slider,"","caption","text")
 slider.amount:SetPoint("BOTTOMRIGHT",slider,"TOPRIGHT",0,t.controlGap*.5)
 slider:SetScript("OnSizeChanged",RailSize)
 slider:SetScript("OnValueChanged",changed)
 RailSize(slider,t.wheelSize)
 return slider
end
H.ColorRamp,H.HSVtoRGB=Ramp,RGB
