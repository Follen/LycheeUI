local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local max,min,ceil=math.max,math.min,math.ceil
local white={1,1,1,1}
local tones={
 neutral={"control","text","muted","surface","outline"},
 brand={"selected","brand200","primary","onPrimary","brand600"},
 success={"success950","success300","success400","surface","success700"},
 warning={"warning950","warning300","warning400","surface","warning700"},
 danger={"danger950","danger300","danger400","surface","danger700"},
 info={"info950","info300","info400","surface","info700"},
 violet={"violet950","violet300","violet400","surface","violet700"},
 cyan={"cyan950","cyan300","cyan400","surface","cyan700"},
}
local function Palette(ui,tone,variant)
 local row=tones[tone]
 if not row then error("unknown badge tone: "..tostring(tone),3) end
 local t=ui._tokens
 if variant=="solid" then return t[row[3]],t[row[4]] end
 if variant=="soft" then return t[row[1]],t[row[2]] end
 if variant=="outline" then return t.transparent,t[row[2]],t[row[5]] end
 error("unknown badge variant: "..tostring(variant),3)
end
local function Measure(f,resized)
 local iconWidth=f.iconName and f.iconSize or 0
 local pad=f.count~=nil and f.countInset or f.inset
 local label=f.label
 local gap=iconWidth>0 and f._text~="" and f.gap or 0
 local box=f._lycheeBoxValues
 local bound=box and f._ui.C.FixedValue(f,"width")
 local width=resized or bound and bound~="content" and f:GetWidth() or f.fixedWidth
 if not width then
  local size=0
  if f._text~="" then
   size=ceil((label.GetUnboundedStringWidth or label.GetStringWidth)(label))
  end
  width=max(f:GetHeight(),iconWidth+gap+size+pad*2)
  if f.limit then width=min(width,f.limit) end
  if box then
   if type(box.minWidth)=="number" then width=max(width,box.minWidth) end
   if type(box.maxWidth)=="number" then width=min(width,box.maxWidth) end
  end
  if f:GetWidth()~=width then
   f.measuring=true;f:SetWidth(width);f.measuring=nil
  end
 end
 local offset=(iconWidth+gap)*.5
 if f._offset~=offset then
  label:SetPoint("CENTER",offset,0)
  f._offset=offset
 end
 if f.fixedWidth or f.limit or box then
  local available=max(1,width-iconWidth-gap-pad*2)
  if f._available~=available then label:SetWidth(available);f._available=available end
 elseif f._available then label:SetWidth(0);f._available=nil end
 if iconWidth>0 then
  local x=f._text=="" and 0 or pad+iconWidth*.5-width*.5
  if f._iconX~=x then f.icon:SetPoint("CENTER",x,0);f._iconX=x end
 end
end
local function BadgeSize(f,width)
 if not f.measuring and not f.released then Measure(f,width) end
end
local function Tint(f,color)
 if not f._lycheeStyleController or not f._ui.C.OwnsStyle(f,"icon","color",color) then
  L._VertexColor(f.icon,color)
 end
end
local function Icon(f,name)
 if f.iconName==name then return false end
 if name then
  local ui=f._ui
  local file,_,_,_,_,mono=ui:GetSpriteInfo(name)
  if not file then error("unknown badge sprite: "..tostring(name),3) end
  if not f.icon then
   f.icon=ui.C.Sprite(f,name,f.iconSize)
   local c=f._lycheeStyleController
   if c and c.compiled.icon then c:Configure(c.element,c.slots,c.options.variant):Apply(true) end
  else f.icon:SetSprite(name);f.icon:Show() end
  f.mono=mono
  Tint(f,mono and f.ink or white)
 elseif f.icon then f.icon:Hide() end
 f.iconName=name
 return true
end
local function SetIcon(f,name)
 if not Icon(f,name) then return false end
 Measure(f)
 return true
end
local function SetTone(f,tone,variant)
 variant=variant or f.variant
 if f.tone==tone and f.variant==variant then return false end
 local ui=f._ui
 local bg,ink,edge=Palette(ui,tone,variant)
 f.tone,f.variant=tone,variant
 bg,ink=f.background or bg,f.foreground or ink
 if not ui.C.OwnsStyle(f,"surface","color",bg) then f.fill:SetColor(bg) end
 if not ui.C.OwnsStyle(f,"label","color",ink) then ui:Color(f.label,ink) end
 if f.iconName and f.mono and f.ink~=ink then Tint(f,ink) end
 f.ink=ink
 if edge or f._lycheeBorder then
  local width=edge and ui._tokens.borderWidth or 0
  if ui.C.OwnsStyle(f,"root","borderWidth",width) then width=nil end
  if ui.C.OwnsStyle(f,"root","borderColor",edge) then edge=nil end
  if width or edge then ui.C._Border(f,width,edge) end
 end
 return true
end
local function Write(f,text)
 if text==nil then text=""
 elseif type(text)=="number" then text=H.UnitLabel(text)
 elseif type(text)~="string" then error("badge text must be a string or number",3) end
 if f._text==text then return false end
 f._text=text
 f._ui:SetText(f.label,text)
 return true
end
local function SetText(f,text)
 local changed=Write(f,text)
 if f.count~=nil then
  f.count=nil
  if f.hiddenZero then f:Show();f.hiddenZero=nil end
 elseif not changed then return false end
 Measure(f)
 return true
end
local function SetCount(f,value)
 if value==f.count and value~=nil then return false end
 if not H.Finite(value) or value<0 or value%1~=0 then error("expected a non-negative integer",2) end
 local wasCount=f.count~=nil
 f.count=value
 if value==0 and not f.showZero then
  if f:IsShown() then f.hiddenZero=true;f:Hide() end
  return true
 end
 if f.hiddenZero then f.hiddenZero=nil;f:Show() end
 local text
 if value>f.max then
  if not f.overflow then f.overflow=tostring(f.max).."+" end
  text=f.overflow
 else text=H.UnitLabel(value) end
 if Write(f,text) or not wasCount then Measure(f) end
 return true
end
local function AttachTo(f,anchor,point,x,y)
 point=H.Anchor(point,"TOPRIGHT")
 anchor=anchor or f:GetParent()
 if f.anchor==anchor and f.point==point and f.dx==x and f.dy==y then return false end
 f.anchor,f.point,f.dx,f.dy=anchor,point,x,y
 f:ClearAllPoints();f:SetPoint("CENTER",anchor,point,x or 0,y or 0)
 return true
end
local function Release(f)
 if f.released then return end
 f.released=true
 if f.Clear then f:Clear() end
 f._ui.fontLayouts[f]=nil
 if f._lycheeElementRecord then f._ui.C.ReleaseElement(f) end
 f:SetScript("OnSizeChanged",nil)
 f:Hide();f:ClearAllPoints()
 f.anchor=nil
 f._ui:_ReleaseColors(f)
end
local function TokenBadge(f,ui,dirty,link)
 local o=link.options
 local t=ui._tokens
 f.inset=H.Gap(ui,o.inset or t.badgeInset)
 f.countInset=o.inset and f.inset or t.badgeCountInset
 f.gap=H.Gap(ui,o.iconGap or t.badgeGap)
 f.iconSize=H.Measure(ui,o.iconSize or t.badgeIconSize)
 if f.icon then f.icon:SetSize(f.iconSize,f.iconSize) end
 local r=H.Gap(ui,o.radius or (o.height and H.Measure(ui,o.height)*.5 or t.badgeRadius))
 if not ui.C.OwnsStyle(f,"root","radius",r) then f.radius=r;f.fill:SetRadius(r) end
 if f._lycheeBorder and dirty.borderWidth and not ui.C.OwnsStyle(f,"root","borderWidth",t.borderWidth) then ui.C._Border(f,t.borderWidth) end
 if link.group then ui._tokenLive.work.text[f:GetParent()]=true
 elseif ui.fontLayouts[f] then ui._tokenLive.work.text[f]=true
 else Measure(f) end
 ui:_TokenLayout(f)
end
local function Badge(ui,parent,text,o,group)
 local t=ui._tokens
 local numeric=type(text)=="number" and not group
 local tone=o.tone or (numeric and "brand" or "neutral")
 local variant=o.variant or (numeric and "solid" or "soft")
 local bg,ink,edge=Palette(ui,tone,variant)
 local limit=o.max or 99
 if not H.Finite(limit) or limit<1 or limit%1~=0 then error("invalid badge maximum",3) end
 local f=H.Frame(ui,parent,not group and o.width or 1,o.height or "badgeHeight")
 f._ui,f.tone,f.variant=ui,tone,variant
 f.max,f.showZero=limit,o.showZero
 if not group and o.width then f.fixedWidth=f:GetWidth()
 elseif o.maxWidth then f.limit=H.Measure(ui,o.maxWidth) end
 f.inset=H.Gap(ui,o.inset or t.badgeInset)
 f.countInset=o.inset and f.inset or t.badgeCountInset
 f.gap=H.Gap(ui,o.iconGap or t.badgeGap)
 f.iconSize=H.Measure(ui,o.iconSize or t.badgeIconSize)
 f.radius=H.Gap(ui,o.radius or (o.height and f:GetHeight()*.5 or t.badgeRadius))
 f.background=o.background and H.Color(ui,o.background)
 f.foreground=o.color and H.Color(ui,o.color)
 f.ink=f.foreground or ink
 f.label=ui.C.Text(f,"",o.font or "caption",f.ink)
 f.label:SetWordWrap(false);f.label:SetJustifyH("CENTER")
 f.SetText,f.SetCount,f.SetIcon,f.SetTone,f.AttachTo=SetText,SetCount,SetIcon,SetTone,AttachTo
 if not group and o.icon then Icon(f,o.icon) end
 if numeric then
  if text==0 and not f.showZero and not f.fixedWidth then f:SetWidth(f:GetHeight()) end
  SetCount(f,text)
 else SetText(f,text) end
 f.fill=ui.C._Pill(f,f.background or bg,f.radius)
 if ui._materials or o.materials then ui:BindMaterials(f,"Badge",{surface=f.fill},o.materials) end
 if edge then ui.C._Border(f,t.borderWidth,edge) end
 if ui._tokenLive then
  local link=ui:_Watch(f,"badge",TokenBadge,o.inset or "badgeInset",o.iconGap or "badgeGap",o.iconSize or "badgeIconSize",
   o.radius or "badgeRadius",o.height or "badgeHeight","badgeCountInset","borderWidth")
  link.options,link.group=o,group
 end
 if not group then
  f.Release=Release
  f._lycheeSurface=f.fill
  f:HookScript("OnSizeChanged",BadgeSize)
  if not f.fixedWidth then f.LayoutFonts=Measure;ui.fontLayouts[f]=true end
  if o.point then AttachTo(f,parent,o.point,o.x,o.y) end
  if o.classes then
   ui.C.Classes(f,o.classes)
   Measure(f)
  end
 end
 return f
end
function F.Badge(ui,parent,text,options)
 return Badge(ui,parent,text,options or H.empty)
end
F.Tag=F.Badge

local function Wrap(f,width)
 if width==f.laidOut or width<=0 then return end
 f.laidOut=width
 local x,y=0,0
 local cap=f.maxWidth and min(width,f.maxWidth) or width
 for i=1,f.count do
  local item=f.items[i]
  if item.limit~=cap then item.limit=cap;Measure(item) end
  local w=item:GetWidth()
  if x>0 and x+w>width then x=0;y=y+f.rowHeight+f.rowGap end
  if item._x~=x or item._y~=y then
   item:SetPoint("TOPLEFT",x,-y)
   item._x,item._y=x,y
  end
  x=x+w+f.gap
 end
 local height=f.count>0 and y+f.rowHeight or 1
 if f:GetHeight()~=height then f:SetHeight(height) end
end
local function Remeasure(f)
 for i=1,f.count do Measure(f.items[i]) end
 f.laidOut=nil
 Wrap(f,f:GetWidth())
end
local function PaintItem(f,i,d)
 local text,icon,tone,variant
 if type(d)=="table" then text,icon,tone,variant=d.text,d.icon,d.tone,d.variant else text=d end
 local b=f.items[i]
 local fresh=not b
 local defaults=f.defaults
 if fresh then
  b=Badge(f._ui,f,text,defaults,true)
  f.items[i]=b
 elseif b._lycheeSkin and b._lycheeSkin.instance then f._ui:ClearMaterials(b) end
 local paint=SetTone(b,tone or defaults.tone,variant or defaults.variant)
 local sprite=Icon(b,icon)
 local label=not fresh and Write(b,text)
 local resize=false
 if sprite or label or i>f.count and not fresh then
  local old=b:GetWidth()
  Measure(b);resize=old~=b:GetWidth()
 end
 if i>f.count and not fresh then b:Show() end
 return fresh or paint or sprite or label or i>f.count,resize
end
local function SetItem(f,index,d)
 if not H.Finite(index) or index<1 or index>f.count or index%1~=0 then error("invalid badge index",2) end
 local changed,resize=PaintItem(f,index,d)
 if resize then f.laidOut=nil;Wrap(f,f:GetWidth()) end
 return changed
end
local function SetItems(f,items)
 local n=#items
 if n>0 then H.Slots(n) end
 local changed,layout=0,n~=f.count
 for i=1,n do
  local paint,resize=PaintItem(f,i,items[i])
  if paint then changed=changed+1 end
  if resize then layout=true end
 end
 for i=n+1,f.count do
  local b=f.items[i]
  b:Hide()
  Icon(b,nil);Write(b,"")
  changed=changed+1
 end
 f.count=n
 if layout then f.laidOut=nil;Wrap(f,f:GetWidth()) end
 return changed
end
local function Clear(f) return SetItems(f,H.empty) end
function F.BadgeGroup(ui,parent,items,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "badgeHeight")
 f._ui,f.items,f.count,f.rowHeight=ui,{},0,f:GetHeight()
 f.maxWidth=o.maxWidth and H.Measure(ui,o.maxWidth)
 f.defaults={materials=o.materials,tone=o.tone or "neutral",variant=o.variant or "soft",height=o.height,font=o.font,
  iconSize=o.iconSize,iconGap=o.iconGap,inset=o.inset,radius=o.radius,maxWidth=f.maxWidth and min(f:GetWidth(),f.maxWidth) or f:GetWidth()}
 f.gap=H.Gap(ui,o.gap or "controlGap")
 f.rowGap=o.rowGap and H.Gap(ui,o.rowGap) or f.gap
 f.SetItem,f.SetItems,f.Clear,f.LayoutFonts,f.Release=SetItem,SetItems,Clear,Remeasure,Release
 ui.fontLayouts[f]=true
 if ui._tokenLive then ui:_Watch(f,"badgeGroup",function(group,ctx)
  group.gap=H.Gap(ctx,o.gap or "controlGap");group.rowGap=o.rowGap and H.Gap(ctx,o.rowGap) or group.gap
  group.rowHeight=H.Measure(ctx,o.height or "badgeHeight")
  ctx._tokenLive.work.text[group]=true;ctx:_TokenLayout(group)
 end,o.gap or "controlGap",o.rowGap,o.height or "badgeHeight") end
 f:SetScript("OnSizeChanged",Wrap)
 if items and #items>0 then SetItems(f,items) else Wrap(f,f:GetWidth()) end
 return f
end
