local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F,VertexColor=L.WidgetFactories,L._VertexColor
local abs,min,max,floor,sqrt,sin,cos,pi=math.abs,math.min,math.max,math.floor,math.sqrt,math.sin,math.cos,math.pi
local presets={halo="halo",button="halo",orbit="orbit",autocast="orbit",bloom="bloom",proc="bloom",ant="ant",pixel="pixel"}
local shapes={auto=true,square=true,rect=true,rounded=true,capsule=true,circle=true,ring=true,bar=true,icon=true}
local edges={outer=1,center=0,inner=-1}
local books={
 orbit={file="glow-loop.tga",columns=8,rows=4,rate=.5},
 ant={file="glow-ant.tga",columns=4,rows=4,rate=1},
 pixel={file="glow-pixel.tga",columns=4,rows=4,rate=1},
}
local getmetatable,next=getmetatable,next
local retainedLayers=100
local idleLimit=256
local Glow={}
local retired={released=true}
function Glow.__index(handle,key)
 return Glow[key] or handle.effect[key]
end

local function Disable(layer)
 local running=layer.running
 if running then
  layer.running=nil
  running:Stop()
 end
 if layer.timeout then layer.timeout:Cancel();layer.timeout=nil end
end
local function Complete(h)
 h.handle:Stop()
 h.completed=true
end
local function Finished(group)
 local layer=group:GetParent()
 if layer and layer.running==group and layer.effect then
  layer.running=nil
  Complete(layer.effect)
 end
end
local function Plan(layer,name)
 local state=layer.plans[name]
 if state==false then return end
 if not state then
  local group=layer:CreateAnimationGroup()
  if not group or not group.Play or not group.Stop or not group.SetLooping then
   layer.plans[name]=false
   return
  end
  state={native=group}
  layer.plans[name]=state
 end
 return state
end
local function Channel(layer,plan,index,kind,target)
 local anim=plan[index]
 if not anim then
  anim=layer.effect.ui.Client:Animation(plan.native,kind,target)
  if not anim then error("animation unavailable") end
  plan[index]=anim
 elseif kind=="Translation" then anim:SetTarget(target) end
 return anim
end
local function Animate(layer,h,name,duration)
 local plan=Plan(layer,name)
 if not plan then return end
 local group=plan.native
 local rate=duration/h.speed
 if plan.playrate then h.ui.Client:Rate(plan,group,1) end
 if h.ui._tokenLive then plan.rate=rate end
 group:SetLooping(h.once and "NONE" or name=="halo" and "BOUNCE" or "REPEAT")
 if h.once or plan.once then
  group:SetScript("OnFinished",h.once and Finished or nil)
  plan.once=h.once
 end
 if name=="halo" then
  local a=Channel(layer,plan,1,"Alpha")
  a:SetFromAlpha(.56*h.intensity);a:SetToAlpha(h.intensity);a:SetDuration(rate)
  if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
 elseif name=="spin" then
  local a=Channel(layer,plan,1,"Rotation",layer.parts[1])
  a:SetRadians(h.kind=="ant" and -pi/12 or -2*pi);a:SetDuration(rate)
 elseif name=="book" then
  local a=Channel(layer,plan,1,"FlipBook",layer.parts[1])
  local sheet=books[h.kind]
  a:SetFlipBookColumns(sheet.columns)
  a:SetFlipBookRows(sheet.rows)
  a:SetFlipBookFrames(sheet.columns*sheet.rows)
  a:SetDuration(rate*sheet.rate)
 elseif name=="stream" then
  local amount=h.kind=="orbit" and -1/3 or -1/64
  for i=1,layer.used do
   local a=Channel(layer,plan,i,"TextureCoordTranslation",layer.parts[i])
   a:SetOffset(amount,0);a:SetDuration(rate)
  end
  for i=layer.used+1,#plan do
   plan[i]:SetOffset(0,0);plan[i]:SetDuration(rate)
  end
 elseif name=="bloom" then
  local expand=h.extent*1.72
  local a=Channel(layer,plan,1,"Alpha")
  a:SetFromAlpha(h.intensity);a:SetToAlpha(0);a:SetDuration(rate)
  if a.SetEndDelay then a:SetEndDelay(h.once and 0 or rate*1.8) end
  local b=Channel(layer,plan,2,"Scale")
  if h.side=="inner" then
   b:SetScaleFrom(1,1);b:SetScaleTo(max(.75,1-expand*.5/h.w),max(.75,1-expand*.5/h.h))
  else
   b:SetScaleFrom(1,1);b:SetScaleTo(1+expand/h.w,1+expand/h.h)
  end
  b:SetDuration(rate)
  if b.SetSmoothing then b:SetSmoothing("OUT") end
  for i=layer.gleamStart,layer.used do
   local glint=layer.parts[i]
   local shift=Channel(layer,plan,i-layer.gleamStart+3,"Translation",glint)
   shift:SetOffset(glint.dx,glint.dy);shift:SetDuration(rate)
  end
  for i=layer.used-layer.gleamStart+4,#plan do
   if not layer.spare then layer.spare=layer:CreateTexture();layer.spare:Hide() end
   plan[i]:SetTarget(layer.spare);plan[i]:SetOffset(0,0);plan[i]:SetDuration(rate)
  end
 end
 group:Play()
 layer.running=group
 return true
end
local function Piece(layer,asset,blend)
 local i=layer.used+1
 layer.used=i
 local t=layer.parts[i]
 local h=layer.effect
 if t then
  if t.vertices and not layer.outlining then t:ClearVertexOffsets();t.vertices=nil end
  if not t:IsShown() then t:Show() end
 else
  t=h.ui.Client:Unsnap(layer:CreateTexture(nil,"OVERLAY"))
  layer.parts[i]=t
 end
 local art=layer.art
 if art then
  local slot=asset==layer.atlas and "glow" or h.kind
  t.artSlot=slot
  local src=art[slot]
  if src then asset=src.file end
 end
 if t.glowAsset~=asset then
  t:SetTexture(asset);t.glowAsset=asset
 end
 t.fixedBlend=blend
 blend=blend or h.blend
 if t.glowBlend~=blend then t:SetBlendMode(blend);t.glowBlend=blend end
 local src=art and art[t.artSlot]
 VertexColor(t,src and src.color or h.color)
 return t
end
local function Quad(layer,x,y,w,h,u,v,s,t,blend)
 local part=Piece(layer,layer.atlas,blend)
 part:SetPoint("CENTER",layer,"CENTER",x,-y)
 part:SetSize(w,h)
 part:SetTexCoord(u/1024,(u+s)/1024,v/512,(v+t)/512)
 return part
end
local function Circle(layer,n,diameter,x,y)
 return Quad(layer,x or 0,y or 0,diameter,diameter,n%8*128,floor(n/8)*128,128,128)
end
local function Aura(layer,w,h,r,p)
 local d=min(w,h)
 local scale=p/16
 local i=min(12,floor(r/scale/4+.5))
 if i>0 and i*4*scale>d*.5 then scale=d/(i*8) end
 local x,y=i%8*128,floor(i/8)*128
 local box=96*scale
 if abs(d-box)<.05 then
  if abs(w-h)<.05 then Circle(layer,i,128*scale)
  elseif w>h then
   Quad(layer,-w*.5+16*scale,0,64*scale,128*scale,x,y,64,128)
   Quad(layer,0,0,w-96*scale,128*scale,x+63.8,y,.4,128)
   Quad(layer,w*.5-16*scale,0,64*scale,128*scale,x+64,y,64,128)
  else
   Quad(layer,0,-h*.5+16*scale,128*scale,64*scale,x,y,128,64)
   Quad(layer,0,0,128*scale,h-96*scale,x,y+63.8,128,.4)
   Quad(layer,0,h*.5-16*scale,128*scale,64*scale,x,y+64,128,64)
  end
  return
 end
 local rim=16*scale
 local cap=min(48,i*4+8,d/(2*scale))
 local edge=cap+16
 local e=edge*scale
 local iw,ih=w+rim*2-e*2,h+rim*2-e*2
 local dx,dy=(iw+e)/2,(ih+e)/2
 Quad(layer,-dx,-dy,e,e,x,y,edge,edge)
 Quad(layer,dx,-dy,e,e,x+128-edge,y,edge,edge)
 Quad(layer,-dx,dy,e,e,x,y+128-edge,edge,edge)
 Quad(layer,dx,dy,e,e,x+128-edge,y+128-edge,edge,edge)
 if iw>.01 then
  Quad(layer,0,-dy,iw,e,x+63,y,2,edge)
  Quad(layer,0,dy,iw,e,x+63,y+128-edge,2,edge)
 end
 if ih>.01 then
  Quad(layer,-dx,0,e,ih,x,y+63,edge,2)
  Quad(layer,dx,0,e,ih,x+128-edge,y+63,edge,2)
 end
end

local function Point(nodes,n,x,y)
 local prev=nodes[n]
 if n>0 and abs(prev.x-x)<.001 and abs(prev.y-y)<.001 then return n end
 local item=nodes[n+1]
 if not item then item={};nodes[n+1]=item end
 item.x,item.y=x,y
 return n+1
end
local function Corner(nodes,n,x,y,r,start,steps)
 if r==0 then return Point(nodes,n,x,y) end
 for i=0,steps do
  local a=(start+i/steps)*pi*.5
  n=Point(nodes,n,x+cos(a)*r,y+sin(a)*r)
 end
 return n
end
local function Outline(points,h,w,height,r)
 local n=0
 local x,y=w*.5-r,height*.5-r
 local steps=min(10,max(2,math.ceil(sqrt(r)*1.1)))
 n=Corner(points,n,-x,-y,r,2,steps)
 n=Corner(points,n,x,-y,r,3,steps)
 n=Corner(points,n,x,y,r,0,steps)
 n=Corner(points,n,-x,y,r,1,steps)
 if n>1 and abs(points[1].x-points[n].x)<.001 and abs(points[1].y-points[n].y)<.001 then n=n-1 end
 if n<3 then return 0 end
 local length=0
 for i=1,n do
  local a,b=points[i],points[i%n+1]
  local dx,dy=b.x-a.x,b.y-a.y
  local distance=sqrt(dx*dx+dy*dy)
  a.position=length
  length=length+distance
  a.nx,a.ny=dy/distance,-dx/distance
 end
 local spread=min(h.extent,min(w,height)*.32)
 if r>0 then spread=min(spread,max(r*.86,1)) end
 local prev=points[n]
 for i=1,n do
  local a=points[i]
  local mul=spread/max(.65,1+prev.nx*a.nx+prev.ny*a.ny)
  local vx,vy=(prev.nx+a.nx)*mul,(prev.ny+a.ny)*mul
  a.ox,a.oy,a.ix,a.iy=a.x+vx,a.y+vy,a.x-vx,a.y-vy
  prev=a
 end
 return n,length
end
local upperLeft,lowerLeft=UPPER_LEFT_VERTEX or 1,LOWER_LEFT_VERTEX or 2
local upperRight,lowerRight=UPPER_RIGHT_VERTEX or 3,LOWER_RIGHT_VERTEX or 4
local function Segment(t,layer,a,b,from,to,v)
 local x,y=min(a.ox,a.ix,b.ox,b.ix),min(a.oy,a.iy,b.oy,b.iy)
 local w=max(.01,max(a.ox,a.ix,b.ox,b.ix)-x)
 local h=max(.01,max(a.oy,a.iy,b.oy,b.iy)-y)
 t:SetPoint("CENTER",layer,"CENTER",x+w*.5,-y-h*.5)
 t:SetSize(w,h)
 t:SetVertexOffset(upperLeft,a.ox-x,y-a.oy)
 t:SetVertexOffset(lowerLeft,a.ix-x,y+h-a.iy)
 t:SetVertexOffset(upperRight,b.ox-x-w,y-b.oy)
 t:SetVertexOffset(lowerRight,b.ix-x-w,y+h-b.iy)
 t.vertices=true
 t:SetTexCoord(from,to,v,v+.125)
end
local function Stream(layer,h,w,height,r)
 local first=Piece(layer,layer.atlas)
 if not h.ui.Client:Has("vertices",first) then
  layer.used=0
  h.fallback="no-vertices"
  Aura(layer,w,height,r,h.extent)
  return
 end
 -- Coordinates are copied into the native vertices synchronously. Lend
 -- the scratch array only to this draw, including during nested refreshes.
 local store=h.ui._glowStore
 local points=store.points or {}
 store.points=nil
 local count,length=Outline(points,h,w,height,r)
 if count==0 then store.points=points;h.fallback="no-space";layer.used=0;return end
 local band=h.kind=="ant" and 2 or h.kind=="pixel" and 3 or h.kind=="orbit" and 1 or 0
 local span=band<2 and 1/3 or min(60,max(4,floor(length/max(5,h.extent*1.5)+.5)))/64
 local start=band<2 and 1/3 or 1/64
 layer.outlining=true
 for i=1,count do
  local a,b=points[i],points[i%count+1]
  local u=start+span*a.position/length
  local right=start+span*(i==count and 1 or b.position/length)
  Segment(i==1 and first or Piece(layer,layer.atlas),layer,a,b,u,right,.5+band/8)
 end
 layer.outlining=nil
 store.points=points
 return band~=0 and "stream" or nil
end
local function Burst(layer,h,w,height,r)
 layer.gleamStart=layer.used+1
 if w-2*r<4 then return end
 local span=min(w-2*r,h.extent*9)
 local dy=height*.5
 for sign=-1,1,2 do
  local part=Quad(layer,sign*span*.16,sign*dy,span,h.extent*2.8,768,128,128,128,"ADD")
  part.dx,part.dy=-sign*span*.32,0
 end
end
local function Shape(layer,h,animated)
 local w,height,shape=h.w,h.h,h.shape
 local small=min(w,height)
 local round=shape=="circle" or shape=="ring"
 if round then w,height=small,small end
 local extent=h.width or small/6
 local offset=h.offset+edges[h.side]*extent
 local r=h.radius
 if round or shape=="bar" or shape=="capsule" then r=small*.5
 elseif shape=="square" or shape=="rect" then r=0
 elseif r==nil then
  r=shape=="auto" and tonumber(h.anchor.radius) or shape=="icon" and small*h.ui._tokens.iconRadius or h.ui._tokens.glowRadius
 end
 r=min(small*.5,max(0,r))
 w,height=w+offset*2,height+offset*2
 if w<=.01 or height<=.01 then h.fallback="no-space";return end
 if r>0 then r=max(0,r+offset) end
 h.extent=extent
 local name
 if (h.kind=="orbit" or h.kind=="ant") and abs(w-height)<.05 and abs(extent-w/6)<.05 and abs(r-w*.5)<.05 then
  Circle(layer,h.kind=="ant" and 15 or 13,w+extent*2)
  name="spin"
 elseif books[h.kind] and abs(w-height)<.05 and abs(extent-w/6)<.05 and abs(r-w*20/96)<=min(1.5,w/20) then
  local sheet=books[h.kind]
  local store=h.ui._glowStore
  local asset=store[h.kind]
  if not asset then asset=h.ui._tokens.media..sheet.file;store[h.kind]=asset end
  local t=Piece(layer,asset)
  t:SetPoint("CENTER",layer,"CENTER",0,0);t:SetSize(w+extent*2,height+extent*2)
  if animated then t:SetTexCoord(0,1,0,1) else t:SetTexCoord(0,1/sheet.columns,0,1/sheet.rows) end
  name="book"
 elseif h.kind=="halo" or h.kind=="bloom" then Aura(layer,w,height,r,extent)
 else name=Stream(layer,h,w,height,r) end
 if layer.used==0 then return end
 if not name and h.kind=="bloom" then
  if animated then Burst(layer,h,w,height,r) end
  name="bloom"
 end
 return name or "halo"
end

local function Still(layer,h,name)
 if name=="book" then
  local sheet=books[h.kind]
  layer.parts[1]:SetTexCoord(0,1/sheet.columns,0,1/sheet.rows)
 elseif name=="bloom" and layer.gleamStart then
  for i=layer.gleamStart,layer.used do layer.parts[i]:Hide() end
 end
 if h.once then
  if h.ui.Client:Has("timer") then
   local ok,timer
   ok,timer=pcall(h.ui.Client.api.C_Timer.NewTimer,h.duration/(h.speed>0 and h.speed or 1),function()
    if layer.effect==h and layer.timeout==timer then layer.timeout=nil;Complete(h) end
   end)
   if ok and timer and timer.Cancel then layer.timeout=timer;return end
  end
  h.fallback="no-expiry"
  Complete(h)
 end
end
local function Retire(layer,from)
 for i=from,#layer.parts do
  local t=layer.parts[i]
  if t:IsShown() then t:Hide();L._TrackColor(t,nil) end
 end
end
local function Draw(layer,force)
 local h=layer.effect
 if not h or not h.active or h.ui:IsHiding() or not layer:IsVisible() then return end
 local w,height=h.anchor:GetWidth(),h.anchor:GetHeight()
 local animated=h.speed>0 and not h.static and not h.ui:IsReducedMotion()
 if not force and h.prepared and h.w==w and h.h==height and h.animated==animated then
  if h.rendered then return end
  h.rendered=true
  if h.backend~="static" and h.backend~="none" then
   local group=layer.plans[h.backend].native
   group:Play();layer.running=group
  elseif h.backend=="static" and h.once then Still(layer,h,h.style) end
  return
 end
 Disable(layer)
 h.rendered,h.w,h.h,h.animated,h.fallback=true,w,height,animated,nil
 layer.used,layer.gleamStart=0,nil
 layer:SetAlpha(h.intensity)
 local name
 if w>0 and height>0 and h.intensity>0 then name=Shape(layer,h,animated) end
 Retire(layer,layer.used+1)
 h.backend,h.style,h.prepared=name or "none",name,true
 if not name then return end
 if animated then
  if h.ui.Client:Has("animation",layer) and not layer.unsupported[name] then
   local ok,playing=pcall(Animate,layer,h,name,h.duration)
   if ok and playing then return end
   layer.unsupported[name]=true
  end
  h.fallback=h.fallback or "no-animation"
 end
 h.backend="static"
 Still(layer,h,name)
end
local function Shown(layer) Draw(layer,false) end
local function Hidden(layer)
 Disable(layer)
 if layer.effect then layer.effect.rendered=false end
end
local function Resize(watch)
 if watch.link then Draw(watch.link,false) end
end
local function Watch(layer,h)
 if layer.watch or h.kind~="bloom" then return end
 layer:SetScript("OnSizeChanged",nil)
 local watch=CreateFrame("Frame",nil,h.anchor)
 layer.watch=watch
 watch:EnableMouse(false)
 watch:SetAllPoints(h.anchor)
 watch.link=layer
 watch:SetScript("OnSizeChanged",Resize)
end
local function Attach(h)
 local ui=h.ui
 local pool=ui._glowStore.pool
 local layer=pool[#pool]
 if layer then
  pool[#pool]=nil
  layer:SetParent(h.anchor)
  if layer.watch then
   layer.watch:SetParent(h.anchor);layer.watch:SetAllPoints(h.anchor);layer.watch:Show()
  end
 else
  layer=CreateFrame("Frame",nil,h.anchor)
  layer:Hide();layer:EnableMouse(false)
  layer.plans,layer.parts,layer.unsupported={},{},{}
  layer.atlas=ui._glowStore.atlas
  layer:SetScript("OnSizeChanged",Shown)
  layer:SetScript("OnHide",Hidden)
  layer:SetScript("OnShow",Shown)
 end
 layer:SetAllPoints(h.anchor)
 layer:SetFrameLevel(h.anchor:GetFrameLevel()+h.level)
 layer.effect,h.layer=h,layer
end
local function Duration(T,kind)
 if kind=="bloom" then return T.glowPulseDuration end
 if kind=="pixel" or kind=="ant" then return T.glowDuration*.32 end
 return T.glowDuration
end
local function SetPreset(h,name)
 local kind=presets[name]
 if not kind then error("invalid glow preset",3) end
 local T=h.ui._tokens
 local duration,intensity,speed=Duration(T,kind),T.glowIntensity,T.glowSpeed
 if not H.Finite(duration) or duration<=0 or not H.Finite(intensity) or intensity<0 or intensity>1 or not H.Finite(speed) or speed<0 then
  error("invalid glow theme",3)
 end
 h.preset,h.kind,h.shape,h.color=name,kind,"auto",T.glowColor
 h.offset,h.side,h.intensity,h.speed,h.duration=0,"center",intensity,speed,duration
 h.blend,h.static,h.once,h.level,h.prepared="BLEND",false,name=="proc",2,false
end
local function Configure(h,o)
 local ui=h.ui
 local T=ui._tokens
 local key=o.key or h.key
 if type(key)~="string" or key~=h.key then error("glow key is immutable",3) end
 local preset=o.preset or "halo"
 local kind=presets[preset]
 local shape=o.shape or "auto"
 local side=o.side or "center"
 if not kind or not shapes[shape] or not edges[side] then error("invalid glow preset, shape or side",3) end
 local color=H.Color(ui,o.color or "glowColor")
 local width=ui:ResolveValue(o.width or o.size)
 local radius=ui:ResolveValue(o.radius)
 local intensity=ui:ResolveValue(o.intensity or T.glowIntensity)
 local offset=ui:ResolveValue(o.offset or 0)
 local speed=ui:ResolveValue(o.speed or T.glowSpeed)
 local level=o.level or 2
 local duration=ui:ResolveValue(o.duration or Duration(T,kind))
 local blend=o.blend or "BLEND"
 if not H.Finite(intensity) or intensity<0 or intensity>1 or not H.Finite(speed) or speed<0 or
  not H.Finite(offset) or not H.Finite(duration) or duration<=0 or not H.Finite(level) or level<0 or level%1~=0 or
  (o.width or o.size) and (not H.Finite(width) or width<=0) or o.radius and (not H.Finite(radius) or radius<0) or
  blend~="BLEND" and blend~="ADD" then error("invalid glow geometry, timing or blend",3) end
 if o.overlay and o.overlay~=h.anchor then error("release glow before changing overlay",3) end
 if o.path or o.edge or o.mask then error("use a built-in glow shape",3) end
 for i=1,4 do
  local v=color[i]
  if (i<4 or v~=nil) and (not H.Finite(v) or v<0 or v>1) then error("invalid glow color",3) end
 end
 local once=preset=="proc" or o.once==true
 local static=o.static==true
 local sameColor=h.color==color
 if type(o.color)=="table" and not L._IsLiveColor(color) then
  local current=h.inline
  if not current then current={};h.inline=current end
  local a=color[4] or 1
  sameColor=h.color==current and current[1]==color[1] and current[2]==color[2] and current[3]==color[3] and current[4]==a
  if not sameColor then current[1],current[2],current[3],current[4]=color[1],color[2],color[3],a end
  color=current
 end
 if h.preset==preset and h.shape==shape and h.width==width and h.radius==radius and h.offset==offset
  and h.side==side and h.intensity==intensity and h.speed==speed and h.duration==duration
  and h.static==static and h.once==once then
  if sameColor and h.level==level and h.blend==blend then return false end
  local layer=h.layer
  if layer then
   if level~=h.level then layer:SetFrameLevel(h.anchor:GetFrameLevel()+level) end
   if h.prepared and (not sameColor or h.blend~=blend) then
    for i=1,layer.used do
     local t=layer.parts[i]
     if not sameColor then local src=layer.art and layer.art[t.artSlot];VertexColor(t,src and src.color or color) end
     if not t.fixedBlend and t.glowBlend~=blend then t:SetBlendMode(blend);t.glowBlend=blend end
    end
   end
  end
  h.color,h.level,h.blend=color,level,blend
  return true
 end
 h.preset,h.kind,h.shape,h.color,h.width,h.radius=preset,kind,shape,color,width,radius
 h.offset,h.side,h.intensity,h.speed,h.duration=offset,side,intensity,speed,duration
 h.blend,h.static,h.once=blend,static,once
 if h.layer and level~=h.level then h.layer:SetFrameLevel(h.anchor:GetFrameLevel()+level) end
 h.level,h.prepared=level,false
 return true
end
local function Activate(h)
 h.active,h.completed=true,nil
 if h.ui:IsHiding() then return end
 local layer=h.layer
 Watch(layer,h)
 if layer:IsShown() then Draw(layer,false)
 else layer:Show() end
end
local function Simple(o)
 local first=next(o)
 return (not first or first=="preset" and not next(o,"preset")) and not getmetatable(o)
end
local function GlowArt(h,src,slot)
 local layer=h.layer
 local art=layer.art
 art[slot]=src
 if not h.prepared then return end
 local file=src and src.file or slot=="glow" and layer.atlas or h.ui._tokens.media..books[slot].file
 for i=1,layer.used do
  local t=layer.parts[i]
  if t.artSlot==slot then
   if t.glowAsset~=file then t:SetTexture(file);t.glowAsset=file end
   VertexColor(t,src and src.color or h.color)
  end
 end
end
local function BindGlow(h,o)
 local ui=h.ui
 h.layer.art=h.layer.art or {}
 ui:BindMaterials(h.handle,"Glow",{glow=h,orbit=h,ant=h,pixel=h},o.materials,GlowArt)
 h.materialSpec=o.materials
end
local function GlowTokens(h,ui,dirty,link)
 local t=ui._tokens
 local previous=h.speed
 local before=h.intensity
 if dirty[link.speed] then h.speed=t[link.speed] end
 if dirty[link.duration] then h.duration=link.auto and Duration(t,h.kind) or t[link.duration] end
 if dirty[link.intensity] then h.intensity=t[link.intensity] end
 local geometry=dirty[link.radius] or dirty[link.width] or dirty[link.offset]
 if dirty[link.radius] and link.explicitRadius then h.radius=t[link.radius] end
 if dirty[link.width] then h.width=t[link.width] end
 if dirty[link.offset] then h.offset=t[link.offset] end
 local layer=h.layer
 if geometry or (previous==0)~=(h.speed==0) or (before==0)~=(h.intensity==0) then
  h.prepared=false
  if h.active then Draw(layer,true) end
  return
 end
 local plan=h.prepared and layer.plans[h.backend]
 if dirty[link.intensity] then
  layer:SetAlpha(h.intensity)
  if plan and h.backend=="halo" then plan[1]:SetFromAlpha(.56*h.intensity);plan[1]:SetToAlpha(h.intensity)
  elseif plan and h.backend=="bloom" then plan[1]:SetFromAlpha(h.intensity) end
 end
 if plan and plan.rate and h.speed>0 and (dirty[link.speed] or dirty[link.duration]) then
  if not ui.Client:Rate(plan,plan.native,plan.rate*h.speed/h.duration) then
   h.prepared=false
   if h.active then Draw(layer,true) end
  end
 end
end
local function WatchGlow(h,o)
 local duration=o.duration or (h.kind=="bloom" and "glowPulseDuration" or "glowDuration")
 local speed,intensity=o.speed or "glowSpeed",o.intensity or "glowIntensity"
 local radius=o.radius or (h.shape=="icon" and "iconRadius" or "glowRadius")
 local link=h.ui:_Watch(h,"glow",GlowTokens,duration,speed,intensity,radius,o.width or o.size,o.offset)
 if link then
  link.speed,link.duration,link.intensity=speed,duration,intensity
  link.radius,link.width,link.offset=radius,o.width or o.size,o.offset
  link.explicitRadius,link.auto=o.radius~=nil,o.duration==nil
 end
end
local function Update(handle,options,binding)
 local self=handle.effect
 if self==retired then return false end
 local o=options or H.empty
 local simple=Simple(o)
 local same
 if self.simple and simple then
  local preset=o.preset or "halo"
  same=preset==self.preset
  if not same then SetPreset(self,preset) end
 else
  same=not Configure(self,o)
  self.simple=simple
 end
 if self.ui._tokenLive and (not same or not simple) then WatchGlow(self,o) end
 if (self.ui._materials or o.materials) and self.materialSpec~=o.materials then BindGlow(self,o);same=false end
 if same and binding==true and self.completed then return false end
 if same and self.active and
  (not self.rendered or self.animated==(self.speed>0 and not self.static and not self.ui:IsReducedMotion())) then return false end
 Activate(self)
 return true
end
Glow.Update=Update
function Glow:Refresh()
 local h=self.effect
 if not h.released then h.prepared=false;Draw(h.layer,true) end
end
function Glow:Play()
 local h=self.effect
 if h.released or h.active then return false end
 Activate(h)
 return true
end
function Glow:Trigger()
 if self.released then return false end
 if self.active then self:Stop() end
 return self:Play()
end
function Glow:Stop()
 local h=self.effect
 if not h.active then
  if not h.completed then return false end
  h.completed=nil
  return true
 end
 h.active=false;h.rendered=false
 Disable(h.layer)
 h.layer:Hide()
 return true
end
function Glow:IsPlaying()
 local h=self.effect
 return h.active and h.rendered==true and h.layer.running~=nil
end
function Glow:Release()
 if self.released then return false end
 self:Stop()
 local h=self.effect
 local layer,ui=h.layer,h.ui
 if ui._tokenLive then ui:_DropTokens(h) end
 if self._lycheeSkin then ui:UnbindMaterials(self);layer.art=nil end
 local store=ui._glowStore
 local map=store.hosts[h.host]
 map[h.key]=nil
 if not next(map) then
  store.hosts[h.host]=nil
  if #store.maps<retainedLayers then store.maps[#store.maps+1]=map end
 end
 layer.effect=nil
 for i=1,#layer.parts do
  local t=layer.parts[i]
  ui:UnbindColor(t)
  t:SetTexture(nil);t.glowAsset=nil
 end
 if layer.watch then layer.watch:Hide();layer.watch:ClearAllPoints();layer.watch:SetParent(ui.parent) end
 layer:ClearAllPoints();layer:SetParent(ui.parent)
 if #store.pool<idleLimit then store.pool[#store.pool+1]=layer end
 self.effect=retired
 if #store.pool<=retainedLayers then
  for field in pairs(h) do h[field]=nil end
  layer.freeState=h
 end
 return true
end
local function Acquire(ui,host,o,key)
 local store=ui._glowStore
 local map=store and store.hosts[host]
 local h=map and map[key]
 if h then Update(h.handle,o,false);return h.handle end
 local anchor=o.overlay or host
 if not host or not anchor or not anchor.GetFrameLevel or not anchor.CreateTexture then error("Glow needs a Frame or an overlay Frame",2) end
 if anchor.IsProtected and anchor:IsProtected() then error("glow requires an unprotected overlay",2) end
 local layer=store and store.pool[#store.pool]
 if layer then h=layer.freeState;layer.freeState=nil end
 if not h then h={} end
 h.key,h.ui,h.anchor,h.host=key,ui,anchor,host
 h.simple=Simple(o)
 if h.simple then SetPreset(h,o.preset or "halo") else Configure(h,o) end
 if not store then store={hosts={},pool={},maps={},atlas=ui._tokens.media.."glow.tga"};ui._glowStore=store end
 if not map then
  map=table.remove(store.maps) or {}
  store.hosts[host]=map
 end
 h.handle=setmetatable({effect=h},Glow)
 map[key]=h
 Attach(h)
 if ui._tokenLive then WatchGlow(h,o) end
 if ui._materials or o.materials then BindGlow(h,o) end
 Activate(h)
 return h.handle
end
function F.Glow(ui,host,options)
 local o=options or H.empty
 return Acquire(ui,host,o,o.key or "default")
end
local presetOptions={}
local previousSlot=rawget(L,"_SlotGlow")
function L._SlotGlow(ui,host,current,spec,defaultKey)
 if previousSlot and not rawget(ui,"_tokens") then return previousSlot(ui,host,current,spec,defaultKey) end
 local o=spec
 if type(o)~="table" then
  local name=spec==true and "button" or spec
  o=presetOptions[name]
  if not o then
   if not presets[name] then error("invalid glow preset",3) end
   o={preset=name};presetOptions[name]=o
  end
 end
 local key=o.key or defaultKey or "slot"
 local h=current and current.effect
 if h and not h.released then
  if h.key==key and h.host==host and h.anchor==(o.overlay or host) then
   return current,Update(current,o,true)
  end
  current:Release()
 end
 return Acquire(ui,host,o,key),true
end
function L.Context:ReleaseGlows(host)
 local map=self._glowStore and self._glowStore.hosts[host]
 if not map then return 0 end
 local n=0
 for _,h in pairs(map) do h.handle:Release();n=n+1 end
 return n
end
function L.Context:_SuspendGlows()
 if not self._glowStore then return end
 for _,map in pairs(self._glowStore.hosts) do
  for _,h in pairs(map) do
   if h.active then h.rendered=false;Disable(h.layer);h.layer:Hide() end
  end
 end
end
function L.Context:_ResumeGlows()
 if not self._glowStore then return end
 for _,map in pairs(self._glowStore.hosts) do
  for _,h in pairs(map) do if h.active then Activate(h) end end
 end
end
