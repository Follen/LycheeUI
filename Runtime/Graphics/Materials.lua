local _,ns=...
local L=ns.LycheeUILoad
if not L then return end
local Context=L.Context
-- The directory is only expanded on request. A renderer owns its UV space.
local directory=[[
Panel surface
Fill ink
CheckMark stroke
Glyph icon
IconStrip icon
ColorWheel disk:wheel cursor:controls
ColorRamp controls:controls rail:rail
ColorPicker mask:mask
GradientPicker rail:rail
Button surface hover
ChoiceTrigger surface hover outline
Navigation surface hover mark
IconButton surface hover
Checkbox surface
Check track thumb
Segmented surface
Surface surface
Badge surface
ListRow surface selected hover mark
Selection surface mark
Field surface outline
Edit surface outline
Notice surface
NumberStepper surface
Popover surface shadow:shadow
Tooltip surface shadow:shadow
Modal surface shadow:shadow
Menu surface shadow:shadow
Shadow shadow:shadow
Border border:border edge
Slider track fill thumb
ScrollBar thumb
ProgressBar track fill rail:rail
SegmentedBar fill rail:rail
StackedBar fill rail:rail
Meter track fill rail:rail absorb forecast tick
ProgressRing arc:arc ringTrack:arc cap:arc
TimerRing arc:arc ringTrack:arc cap:arc
TimerBar track fill
TimerStack track fill
EventTimeline track stripe
TimerIcon base tag mask:mask
CooldownOverlay tag mask:mask
IconSlot icon mask:mask
ActionSlot icon mask:mask back edge
Image icon mask:mask
Avatar icon mask:mask back
GameIcon mask:mask
StatusDot fill
Glow glow:glow orbit:orbit ant:ant pixel:pixel
ColumnChart fill
RangePlot fill
Heatmap fill
Timeline fill
Skeleton fill
Native surface
]]
local schema
function L:GetMaterialSchema()
 local entries={}
 for name,rest in directory:gmatch("(%w+) ([^\n]+)") do
  local slots={}
  for key,format in rest:gmatch("(%w+):?(%w*)") do slots[key]=format~="" and format or "image" end
  entries[name]=slots
 end
 return entries
end
local function Slots(name)
 if not schema then
  schema=L:GetMaterialSchema()
  local defaults={}
  for _,slots in pairs(schema) do for key,format in pairs(slots) do defaults[key]=format end end
  schema.defaults=defaults
 end
 local row=schema[name]
 if not row then error("unknown material component: "..tostring(name),4) end
 return row
end
local function State(key)
 if type(key)=="number" and key>=0 and key<=15 and key%1==0 then return key end
 if not key or key=="rest" then return 0 end
 local selected,focus,phase=0,0,0
 if type(key)~="string" or key=="" or key:sub(1,1)==":" or key:sub(-1)==":" or key:find("::",1,true) then error("invalid material state",4) end
 for word in key:gmatch("[^:]+") do
  if word=="selected" or word=="checked" then selected=4
  elseif word=="focus" or word=="expanded" then focus=8
  elseif word=="hover" and phase==0 then phase=1
  elseif word=="pressed" and phase==0 then phase=2
  elseif word=="disabled" and phase==0 then phase=3
  else error("invalid material state: "..key,4) end
 end
 return selected+focus+phase
end
local white={1,1,1,1}
local function Color(ui,tint)
 if tint==false then return white end
 if tint==nil or tint==true then return end
 local c=ui:ResolveValue(tint)
 if type(c)~="table" then error("invalid material tint: "..tostring(tint),4) end
 for i=1,4 do local n=c[i];if (i~=4 or n~=nil) and not (type(n)=="number" and n>=0 and n<=1) then error("invalid material RGBA",4) end end
 return c
end
local function File(path)
 return type(path)=="number" and path>0 and path%1==0 or type(path)=="string" and path~=""
end
local function Describe(ui,input,assets)
 if type(input)=="string" and input:sub(1,1)=="@" then
  local a=assets[input:sub(2)]
  if not a then error("unknown material: "..input,4) end
  return a
 end
 if File(input) then return {file=input} end
 if type(input)~="table" then error("invalid material source",4) end
 local file,uv=input.file,input.uv
 if input.sprite then
  local path,l,r,t,b
  if input.spriteId and input.spriteId==ui._spriteIds[input.sprite] then path,l,r,t,b=L._SpriteRegion(input.spriteId,ui)
  else path,l,r,t,b=ui:GetSpriteInfo(input.sprite) end
  if not path or file or uv then error("invalid material sprite: "..tostring(input.sprite),4) end
  file,uv=path,{l,r,t,b}
 end
 if not File(file) then error("expected material file or FileID",4) end
 if uv then
  if type(uv)~="table" or #uv~=4 then error("expected four material UV coordinates",4) end
  for i=1,4 do local n=uv[i];if type(n)~="number" or not (n>=0 and n<=1) then error("material UV out of range",4) end end
  if uv[1]>=uv[2] or uv[3]>=uv[4] then error("empty material crop",4) end
 end
 local slice=input.slice
 local grid
 if slice then
  if type(slice)~="table" or #slice~=6 or uv then error("slice requires a full image and {width,height,left,right,top,bottom}",4) end
  for i=1,6 do local n=slice[i];if type(n)~="number" or n<=0 or n%1~=0 then error("invalid material slice",4) end end
  local w,h,x,r,y,b=unpack(slice)
  if x+r>=w or y+b>=h then error("material slice out of bounds",4) end
  grid=input.grid
  if type(grid)~="table" or grid[1]~=x/w or grid[2]~=1-r/w or grid[3]~=y/h or grid[4]~=1-b/h then grid={x/w,1-r/w,y/h,1-b/h} end
 end
 return {file=file,uv=uv,format=input.format,slice=slice,grid=grid,color=Color(ui,input.tint)}
end
local function Check(src,slot,format)
 if not format then error("unknown material slot: "..tostring(slot),4) end
 if src.format and src.format~=format or format~="image" and (src.uv or src.slice) then error("wrong material format for "..slot..", expected "..format,4) end
 if format~="image" then src.fullImage=true end
 if src.slice and slot~="surface" and slot~="hover" and slot~="selected" and slot~="outline" then error("nine-slice requires a panel",4) end
 return src
end
-- Immutable per-layer rules. Compound state lookups are prepared once and
-- shared by instances of a kind. No string parsing in pointer or timer paths.
local function Plan(states,slot,code)
 local phase=code%4
 local flags=code-phase
 local selected=flags%8
 local focus=flags-selected
 if states[code] and states[code][slot] then return code end
 if states[selected+phase] and states[selected+phase][slot] then return selected+phase end
 if states[focus+phase] and states[focus+phase][slot] then return focus+phase end
 if states[phase] and states[phase][slot] then return phase end
 if states[flags] and states[flags][slot] then return flags end
 if states[selected] and states[selected][slot] then return selected end
 if states[focus] and states[focus][slot] then return focus end
 return 0
end
local function Expand(rules,compiled)
 local states=rules.states
 if not states then return rules end
 if compiled then rules.plans=compiled;return rules end
 local plans,ids={},{}
 for _,body in pairs(states) do for slot in pairs(body) do
  if not plans[slot] then
   for code=1,15 do ids[code]=Plan(states,slot,code) end
   plans[slot]=string.char(unpack(ids))
  end
 end end
 rules.plans=plans
 return rules
end
local function Copy(source)
 local out={}
 if source then for k,v in pairs(source) do out[k]=v end end
 return out
end
local function SameArray(a,b)
 if a==b then return true end
 if not a or not b or #a~=#b then return false end
 for i=1,#a do if a[i]~=b[i] then return false end end
 return true
end
-- Keep token identity: two equal colours may change independently later.
local function SameTint(a,b)
 if a==b then return true end
 if not a or not b or L._IsLiveColor(a) or L._IsLiveColor(b) then return false end
 return a[1]==b[1] and a[2]==b[2] and a[3]==b[3] and (a[4] or 1)==(b[4] or 1)
end
local function SameSource(a,b)
 return a==b or a and b and a.name==b.name and a.file==b.file and a.format==b.format and SameTint(a.color,b.color)
  and SameArray(a.uv,b.uv) and SameArray(a.slice,b.slice)
end
local function Patch(ui,kind,layer,patch,assets)
 if patch==false then return nil end
 if type(patch)~="table" then error("invalid materials for "..tostring(kind),4) end
 local slots=Slots(kind)
 local out=Copy(layer)
 local function Write(t,k,v)
  if not slots[k] then error("unknown "..kind.." material slot: "..tostring(k),4) end
  if v==false then t[k]=nil
  else
   local src=Check(Describe(ui,v,assets),k,slots[k])
   if not SameSource(t[k],src) then t[k]=src end
  end
 end
 for k,v in pairs(patch) do
  if k=="_routes" then
   if type(v)~="table" then error("invalid material plan",4) end
  elseif k=="states" then
   if v==false then out.states,out.plans=nil,nil
   else
    local states=Copy(out.states);out.states=states
    for name,body in pairs(v) do
     local code=State(name)
     if body==false then states[code]=nil
     else
      local t=code==0 and out or Copy(states[code])
      if code~=0 then states[code]=t end
      for key,source in pairs(body) do Write(t,key,source) end
     end
    end
   end
  else Write(out,k,v) end
 end
 return Expand(out,not layer and patch._routes)
end
local function Match(layer,code,slot)
 if not layer then return end
 if code~=0 and layer.plans then
  local route=layer.plans[slot]
  if route then
   local state=route:byte(code)
   if state and state~=0 then return layer.states[state][slot] end
  end
 end
 return layer[slot]
end

local function ShowMask(t,mask,show)
 if show then
  if not mask.attached then t:AddMaskTexture(mask);mask.attached=true end
 elseif mask.attached then
  if t.RemoveMaskTexture then t:RemoveMaskTexture(mask);mask.attached=nil
  else mask:SetTexture(130871);mask:SetTexCoord(0,1,0,1) end
 end
end
local function RestorePanel(p)
 local tiles=p._skinTiles
 if not tiles then return end
 for i=1,#tiles do
  local piece=tiles[i]
  if piece.file then
   local t=p.regions[i]
   t:SetTexture(piece.file);t:SetTexCoord(unpack(piece.uv))
   if piece.mask then ShowMask(t,piece.mask,false) end
   piece.file=nil
  end
 end
end
local function HideGrid(grid)
 if grid then for i=1,#grid do grid[i]:Hide() end end
end
local function Nine(p,src,w,h)
 local gate,s=p._skinUI.Client,src.slice
 -- Undersized targets compress both corner axes together in the Lua path.
 if w>=s[3]+s[4] and h>=s[5]+s[6] and not p._sliceDenied and gate:Has("slices",p.regions[1]) then
  local one=p._sliceGrid
  if not one then
   local layer,sub=p.regions[1]:GetDrawLayer()
   one={gate:Unsnap(p.parent:CreateTexture(nil,layer,nil,sub))};p._sliceGrid=one
  end
  local t=one[1]
  if one.file~=src.file then t:SetTexture(src.file);one.file=src.file end
  if SameArray(one.slice,s) or gate:Slice(t,s[3],s[5],s[4],s[6]) then
   one.slice=s
   if one.inset~=p.inset then
    one.inset=p.inset
    t:SetPoint("TOPLEFT",p.inset,-p.inset);t:SetPoint("BOTTOMRIGHT",-p.inset,p.inset)
   end
   if p._skinNine~=one then
    HideGrid(p._skinNine);HideGrid(p.regions)
    p._skinNine=one;t:SetShown(p.shown)
   end
   return
  end
  t:Hide();p._sliceDenied=true
 end
 HideGrid(p._sliceGrid)
 local grid=p._skinGrid
 if not grid then
  grid={};p._skinGrid=grid
  local parent=p.parent
  local layer,sub=p.regions[1]:GetDrawLayer()
  for i=1,9 do grid[i]=p._skinUI.Client:Unsnap(parent:CreateTexture(nil,layer,nil,sub)) end
 end
 local s,uv=src.slice,src.grid
 local scale=math.min(1,w/(s[3]+s[4]),h/(s[5]+s[6]))
 local n,y0,v0=0,0,0
 for y=1,3 do
  local y1=y==1 and s[5]*scale or y==2 and h-s[6]*scale or h
  local v1=y==1 and uv[3] or y==2 and uv[4] or 1
  local x0,u0=0,0
  for x=1,3 do
  local x1=x==1 and s[3]*scale or x==2 and w-s[4]*scale or w
  local u1=x==1 and uv[1] or x==2 and uv[2] or 1
  n=n+1
  local t=grid[n]
  t:SetPoint("TOPLEFT",p.inset+x0,-p.inset-y0)
  local a,b=x1-x0,y1-y0
  t:SetSize(math.max(.001,a),math.max(.001,b))
  t:SetTexture(src.file);t:SetTexCoord(u0,u1,v0,v1)
  x0,u0=x1,u1
  t.collapsed=a<=0 or b<=0
  t:SetShown(p.shown and not t.collapsed)
  end
  y0,v0=y1,v1
 end
 for i=1,#p.regions do p.regions[i]:Hide() end
 p._skinNine=grid
end
local function Crop(p,regs,i,t,a,b,c,d,dx,dy)
 if p.tile then t:SetTexCoord(a,b,c,d)
 elseif i==1 then t:SetTexCoord(a+dx,b-dx,c,d)
 else
  local left=i==2 or i==4 or i==6
  local top=i<=3 and (#regs==3 and c or c+dy) or i<=5 and c or d-dy
  local bot=i<=3 and (#regs==3 and d or d-dy) or i<=5 and c+dy or d
  t:SetTexCoord(left and a or b-dx,left and a+dx or b,top,bot)
 end
end
-- A state change within one atlas only moves the crop. Keep the masks,
-- artwork and layout bound until the panel's geometry actually changes.
local function Recrop(p,uv)
 local regs=p.regions
 local a,b,c,d=0,1,0,1
 if uv then a,b,c,d=uv[1],uv[2],uv[3],uv[4] end
 if p.tile then regs[1]:SetTexCoord(a,b,c,d);return end
 local dx,dy=p._skinX*(b-a),p._skinY*(d-c)
 for i=1,#regs do Crop(p,regs,i,regs[i],a,b,c,d,dx,dy) end
end
local function PanelArt(p,src)
 if not rawget(p,"regions") then return end
 RestorePanel(p)
 if p._skinNine and not (src and src.slice) then
  HideGrid(p._skinNine)
  p._skinNine=nil;p:SetShown(p.shown)
 end
 if src then
  local parent,inset=p.parent,p.inset
  local w,h=math.max(0,parent:GetWidth()-inset*2),math.max(0,parent:GetHeight()-inset*2)
  if src.slice then Nine(p,src,w,h)
  else
   local regs,r=p.regions,p.placedRadius or 0
   local client=p._skinUI.Client
   local a,b,c,d=0,1,0,1
   if src.uv then a,b,c,d=unpack(src.uv) end
   p._skinX,p._skinY=r/math.max(.001,w),r/math.max(.001,h)
   local dx,dy=p._skinX*(b-a),p._skinY*(d-c)
   local tiles=p._skinTiles or {};p._skinTiles=tiles
   for i=1,#regs do
    local t=regs[i]
    local piece=tiles[i]
    if not piece then piece={uv={}};tiles[i]=piece end
    local file=p.tile and p._skinUI._capsules or i==1 and 130871 or i>=4 and p._skinUI._tokens.media.."rounded-corner.tga"
      or #regs==3 and (p.endCell and p._skinUI._ends or p._skinUI._tokens.media.."circle.tga") or 130871
    piece.file=file
    local uv=piece.uv
    local l0,b0,x0,y0,u0,v0,r0,d0=t:GetTexCoord()
    if d0 and l0==x0 and r0==u0 and b0==v0 and d0==y0 then
     uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=l0,r0,b0,d0
    else uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=l0,b0,x0,y0,u0,v0,r0,d0 end
    if file~=130871 and client:Has("mask",t) then
     local mask=piece.mask
     if not mask then mask=parent:CreateMaskTexture(nil,"ARTWORK");mask:SetAllPoints(t);piece.mask=mask end
     mask:SetTexture(file,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
     mask:SetTexCoord(unpack(uv));ShowMask(t,mask,true)
    end
    t:SetTexture(src.file)
    Crop(p,regs,i,t,a,b,c,d,dx,dy)
   end
  end
 end
 p.paintedR,p.paintedAlpha=nil,nil
 p:SetColor(p.color)
end
L._RestorePanelArt,L._PanelArt=RestorePanel,PanelArt
local function Tint(t,c)
 t:SetVertexColor(c[1],c[2],c[3],c[4] or 1)
end
local function Base(t,c)
 local e=t._lycheeMaterial
 if not e then return end
 e.baseColor=c
 if not e.source.color then Tint(t,c) end
end
function L._MaterialColor(t,c,solid)
 local e=t._lycheeMaterial
 e.solid=solid
 Base(t,c);L._TrackColor(t,c,Base)
end
-- Business data continues changing behind a skin (including virtualized icons).
function L._MaterialImage(t,file,l,r,y,b)
 local e=t._lycheeMaterial
 e.file,e.atlas=file,nil
 local uv=e.uv
 uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=l or 0,r or 1,y or 0,b or 1,nil,nil,nil,nil
end
local function Texture(e,src,prev)
 local t=e.target
 if src then
  if not t._lycheeMaterial then
   e.file=t:GetTexture()
   e.atlas=t.GetAtlas and t:GetAtlas()
   if e.format=="image" then
    local l,y,x,b,r,t0,z,d=t:GetTexCoord()
    local uv=e.uv or {};e.uv=uv
    if d and l==x and r==z and y==t0 and d==b then uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=l,r,y,d
    else uv[1],uv[2],uv[3],uv[4],uv[5],uv[6],uv[7],uv[8]=l,y,x,b,r,t0,z,d end
   end
   e.baseColor=L._PaintedColor(t) or t._skinSolid
   if not e.baseColor then
    local rgba=e.saved or {};e.saved=rgba
    rgba[1],rgba[2],rgba[3],rgba[4]=t:GetVertexColor()
    e.baseColor=rgba
   end
   e.solid=t._skinSolid~=nil
   t._lycheeMaterial=e
   L._TrackColor(t,e.baseColor,Base)
  end
  if not prev or prev==src or prev.file~=src.file then t:SetTexture(src.file) end
  if e.format=="image" then
   if src.uv then t:SetTexCoord(unpack(src.uv)) else t:SetTexCoord(0,1,0,1) end
  end
  if not prev or prev==src or prev.color~=src.color then Tint(t,src.color or e.baseColor) end
 elseif t._lycheeMaterial==e then
  t._lycheeMaterial=nil
  if e.atlas and t.SetAtlas then t:SetAtlas(e.atlas) else t:SetTexture(e.file) end
  if e.uv then t:SetTexCoord(unpack(e.uv)) end
  if e.solid then
   t:SetVertexColor(1,1,1,1);L._SolidColor(t,e.baseColor)
  else L._VertexColor(t,e.baseColor) end
  e.baseColor,e.file,e.atlas=nil,nil,nil
 end
end
local function SkinPlace(p,w,h)
 if p._placingArt then return p:_basePlace(w,h) end
 local src=p._skinSource
 if src and not src.slice and p._skinTiles and not p.tile and p.placedRadius and rawget(p,"regions") and #p.regions~=3 then
  local width=(w or p.parent:GetWidth())-p.inset*2
  local height=(h or p.parent:GetHeight())-p.inset*2
  if p.placedRadius==math.max(0,math.min(p.radius,width/2,height/2)) and (not p.capsule or p:_Pieces(width,height)==#p.regions) then
   p._skinX,p._skinY=p.placedRadius/math.max(.001,width),p.placedRadius/math.max(.001,height)
   Recrop(p,src.uv);return
  end
 end
 p._placingArt=true
 RestorePanel(p)
 p:_basePlace(w,h)
 PanelArt(p,p._skinSource)
 p._placingArt=nil
end
local function Apply(e,src)
 local t,prev=e.target,e.source
 e.source=src
 if e.writer then e.writer(t,src,e.slot,e.ui)
 elseif t._lycheePanel then
  if src and not t._basePlace then t._basePlace,t.Place=t.Place,SkinPlace
  elseif not src then t.Place,t._basePlace=nil,nil end
  t._skinUI=src and e.ui or nil
  t._skinSource=src
  if src and prev and not src.slice and not prev.slice and t._skinTiles and rawget(t,"regions") then
   if src.file~=prev.file or src==prev then for i=1,#t.regions do t.regions[i]:SetTexture(src.file) end end
   if src.uv~=prev.uv or src==prev then Recrop(t,src.uv) end
   if src.color~=prev.color or src==prev then t:SetColor(t.color) end
  elseif src and prev and src~=prev and src.slice and prev.slice and t._skinNine and SameArray(src.slice,prev.slice) then
   if src.file~=prev.file then for i=1,#t._skinNine do t._skinNine[i]:SetTexture(src.file) end;t._skinNine.file=src.file end
   if src.color~=prev.color then t:SetColor(t.color) end
  else PanelArt(t,src) end
 elseif e.format=="shadow" then
  t._skinSource=src;t.closest=nil;t:SetRadius(t.radius)
  for i=1,#t.regions do Tint(t.regions[i],src and src.color or white) end
 elseif e.format=="rail" or e.format=="mask" then
  local path=src and src.file or e.file or 130871
  t:SetTexture(path,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
 else Texture(e,src,prev) end
end
local function Retint(e,c)
 local t=e.target
 if e.writer then e.writer(t,e.source,e.slot,e.ui)
 elseif t._lycheePanel then t:SetColor(t.color)
 elseif e.format=="shadow" then for i=1,#t.regions do Tint(t.regions[i],c) end
 else Tint(t,c) end
end
local function Rebind(skin,code,first)
 local ui=skin.ui
 local registry=ui._materials
 local rules=registry.types
 local kind=rules[skin.kind]
 local specific=skin.instance
 local base=skin.initial
 local changed=0
 skin.code=code
 skin.stateful=specific and specific.plans or base and base.plans or kind and kind.plans or rules.defaults and rules.defaults.plans
  or rules.Panel and rules.Panel.plans or rules.Image and rules.Image.plans or rules.Shadow and rules.Shadow.plans
 for i=first or 1,#skin do
  local e=skin[i]
  local key=e.slot
  local src=Match(specific,code,key) or Match(base,code,key) or Match(kind,code,key)
    or e.parentKind and Match(rules[e.parentKind],code,key) or Match(rules.defaults,code,key)
  if src~=e.source or src and src.revision~=e.revision then
   e.revision=src and src.revision
   Apply(e,src)
   L._TrackColor(e,src and src.color,Retint)
   changed=changed+1
  end
 end
 return changed
end
function L._MaterialState(host,phase,selected,focused)
 local skin=host._lycheeSkin
 local code=(phase=="disabled" and 3 or phase=="pressed" and 2 or phase=="hover" and 1 or 0)+(selected and 4 or 0)+(focused and 8 or 0)
 if skin.code~=code then return Rebind(skin,code) end
 return 0
end
function Context:SetMaterialState(host,state)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then error("unbound material host",2) end
 local code=State(state)
 if skin.code==code then return 0 end
 return Rebind(skin,code)
end
function Context:ClearMaterials(host)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then return false end
 skin.instance=nil
 Rebind(skin,0)
 return true
end
function Context:UnbindMaterials(host)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then return false end
 for i=1,#skin do
  local e=skin[i]
  if e.source then Apply(e,nil);L._TrackColor(e,nil) end
  if e.target._skinOwner==skin then e.target._skinOwner=nil end
 end
 self._materials.hosts[host]=nil
 self._materials.byKind[skin.kind][host]=nil
 host._lycheeSkin=nil
 return true
end
function Context:SetMaterials(patch)
 local m=self._materials
 if patch~=false and type(patch)~="table" then error("expected material table",2) end
 local types,assets,replacements={},{},{}
 if patch then
  if m then types,assets=Copy(m.types),Copy(m.assets) end
  if patch.assets then
   for name,source in pairs(patch.assets) do
    if type(name)~="string" or name=="" then error("invalid material asset name",2) end
    local value=Describe(self,source,{})
    value.name=name
    local old=assets[name]
    if old and (old.format~=value.format or not not old.slice~=not not value.slice or old.fullImage and value.uv) then error("asset substitution must preserve sampling format: "..name,2) end
    if not old then assets[name]=value elseif not SameSource(old,value) then replacements[name]=value end
   end
  end
  for name,entry in pairs(patch) do
   if name~="assets" then types[name]=Patch(self,name,types[name],entry,assets) end
  end
 end
 if not m then m={hosts=setmetatable({},{__mode="k"}),byKind={}};self._materials=m end
 if patch and patch.assets and m.assets then
  for name,src in pairs(replacements) do
   local old=m.assets[name]
   if old then
    if old.fullImage and src.uv then error("material needs a full image: "..name,2) end
    old.file,old.color,old.uv,old.slice,old.grid=src.file,src.color,src.uv,src.slice,src.grid
    old.revision=(old.revision or 0)+1
    assets[name]=old
   end
  end
 end
 m.types,m.assets=types,assets
 local n=0
 if patch and not (patch.assets or patch.defaults~=nil or patch.Panel~=nil or patch.Image~=nil or patch.Shadow~=nil) then
  for name in pairs(patch) do
   local hosts=m.byKind[name]
   if hosts then for host in pairs(hosts) do
    local skin=host._lycheeSkin
    n=n+Rebind(skin,skin.code)
   end end
  end
 else
  for host in pairs(m.hosts) do
   local skin=host._lycheeSkin
   n=n+Rebind(skin,skin.code)
  end
 end
 return n
end
local function VerifyPart(ui,host,kind,slot,t)
 if not Slots(kind)[slot] then error("unknown "..kind.." material slot: "..tostring(slot),4) end
 local own=t._skinOwner
 if own and own.host~=host then
  if own.ui~=ui or not (own.kind=="Panel" or own.kind=="Shadow" or own.kind=="Fill" or own.kind=="GameIcon") then
   error("material part owned by another host or context",4)
  end
 end
 if t._lycheeSkin and t._lycheeSkin.ui~=ui then error("material part owned by another context",4) end
end
local function Append(skin,slot,t,writer)
 if not t then return end
 local format=Slots(skin.kind)[slot]
 if not format then error("unknown "..skin.kind.." material slot: "..tostring(slot),4) end
 if t._skinOwner and t._skinOwner~=skin then skin.ui:UnbindMaterials(t._skinOwner.host) end
 t._skinOwner=skin
 local e={target=t,format=format,slot=slot,ui=skin.ui,writer=writer}
 if t._lycheePanel and slot=="surface" then e.parentKind="Panel"
 elseif slot=="icon" and skin.kind~="Image" then e.parentKind="Image"
 elseif format=="shadow" then e.parentKind="Shadow"
 elseif not writer and (format=="mask" or format=="rail") then e.file=t:GetTexture() end
 skin[#skin+1]=e
end
function Context:_MaterialPart(host,slot,target,writer)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then return end
 if not target then return end
 VerifyPart(self,host,skin.kind,slot,target)
 Append(skin,slot,target,writer)
 Rebind(skin,skin.code,#skin)
end
function Context:BindMaterials(host,kind,parts,overrides,writer)
 if not self._materials then self:SetMaterials({}) end
 Slots(kind)
 if host._lycheeSkin and host._lycheeSkin.ui~=self then error("material host owned by another context",2) end
 local initial=overrides and Patch(self,kind,nil,overrides,self._materials.assets)
 -- Check the whole set before detaching any previous artwork.
 for slot,t in pairs(parts) do
  if not writer and type(t)=="table" and t[1] and not t.SetTexture and not t._lycheePanel then
   for i=1,#t do VerifyPart(self,host,kind,slot,t[i]) end
  elseif t then VerifyPart(self,host,kind,slot,t) end
 end
 if host._lycheeSkin then self:UnbindMaterials(host) end
 local skin={kind=kind,ui=self,host=host,initial=initial,code=0}
 local bucket=self._materials.byKind[kind]
 if not bucket then bucket=setmetatable({},{__mode="k"});self._materials.byKind[kind]=bucket end
 bucket[host]=true
 host._lycheeSkin=skin
 self._materials.hosts[host]=true
 for slot,t in pairs(parts) do
  if not writer and type(t)=="table" and t[1] and not t.SetTexture and not t._lycheePanel then
   for i=1,#t do Append(skin,slot,t[i]) end
  else Append(skin,slot,t,writer) end
 end
 Rebind(skin,0)
 return host
end
function Context:SetMaterial(host,slot,source,state)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then error("use materials={} at creation or BindMaterials on this context",2) end
 local body={[slot]=source or false}
 local patch=state and {states={[state]=body}} or body
 skin.instance=Patch(self,skin.kind,skin.instance,patch,self._materials.assets)
 return Rebind(skin,skin.code)
end
function Context:GetMaterial(host,slot)
 local skin=host._lycheeSkin
 if not skin or skin.ui~=self then return end
 for i=1,#skin do
  local e=skin[i]
  if e.slot==slot then local s=e.source;if s then return s.file,s.color,s.uv,s.name end;return end
 end
end
