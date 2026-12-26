local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local VertexColor=L._VertexColor
local F=L.WidgetFactories
local Frame,Color,Ratio,Measure=H.Frame,H.Color,H.Ratio,H.Measure
local min,max=math.min,math.max

local function Fit(self,w,h)
 if not self.file or w<=0 or h<=0 then return end
 local aspect=self.aspect
 local l,r,t,b=self.left,self.right,self.top,self.bottom
 if self.fit=="contain" then
  w,h=min(w,h*aspect),min(h,w/aspect)
 elseif self.fit=="cover" then
  local dx=(r-l)*max(0,1-(w/h)/aspect)
  local dy=(b-t)*max(0,1-aspect/(w/h))
  l,r,t,b=l+dx*self.fx,r-dx*(1-self.fx),t+dy*self.fy,b-dy*(1-self.fy)
 end
 local icon=self.icon
 if self._w~=w or self._h~=h then icon:SetSize(w,h);self._w,self._h=w,h end
 if l~=self._l or r~=self._r or t~=self._t or b~=self._b then
  if icon._lycheeMaterial then L._MaterialImage(icon,self.file,l,r,t,b) else icon:SetTexCoord(l,r,t,b) end
  self._l,self._r,self._t,self._b=l,r,t,b
 end
end
local function Source(self,file,aspect,l,r,t,b)
 if not file then
  if not self.file then return false end
  self.file=nil;self.icon:Hide()
  if self.icon._lycheeMaterial then L._MaterialImage(self.icon,nil) else self.icon:SetTexture(nil) end
  return true
 end
 if self.file==file and self.aspect==aspect and self.left==l and self.right==r and self.top==t and self.bottom==b then return false end
 if self.file~=file then if not self.icon._lycheeMaterial then self.icon:SetTexture(file) end;self._l=nil end
 if not self.file then self.icon:Show() end
 self.file,self.aspect,self.left,self.right,self.top,self.bottom=file,aspect,l,r,t,b
 Fit(self,self:GetWidth(),self:GetHeight())
 return true
end
local function SetImage(self,file,width,height)
 local aspect=width and H.Positive(width)/H.Positive(height) or 1
 local inset=self.crop or 0
 return Source(self,file,aspect,inset,1-inset,inset,1-inset)
end
local function SetSprite(self,name)
 if not name then return Source(self,nil) end
 local file,l,r,t,b,_,aspect=self._ui:GetSpriteInfo(name)
 if not file then error("unknown sprite: "..tostring(name),2) end
 return Source(self,file,aspect or 1,l,r,t,b)
end
local function SetFit(self,fit,x,y)
 if fit~="cover" and fit~="contain" and fit~="stretch" then error("invalid image fit",2) end
 x,y=Ratio(x or .5),Ratio(y or .5)
 if self.fit==fit and self.fx==x and self.fy==y then return false end
 self.fit,self.fx,self.fy=fit,x,y
 Fit(self,self:GetWidth(),self:GetHeight())
 return true
end
local function Tint(self,value)
 local c=Color(self._ui,value or "onPrimary")
 if self._tint==c then return false end
 VertexColor(self.icon,c);self._tint=c
 return true
end
function F.Image(ui,parent,options)
 local o=options or H.empty
 local f=Frame(ui,parent,o.width or "imageSize",o.height or o.width or "imageSize")
 if o.crop then
  f.crop=H.Gap(ui,o.crop)
  if f.crop>=.5 then error("image crop must be less than .5",2) end
 end
 f._ui=ui;f.icon=f:CreateTexture(nil,"ARTWORK")
 f.icon:SetPoint("CENTER");f.icon:Hide()
 if o.mask or o.round then ui:RoundIcon(f.icon,o.mask) end
 f.SetImage,f.SetSprite,f.SetFit,f.SetTint=SetImage,SetSprite,SetFit,Tint
 f:SetFit(o.fit or "cover",o.focusX,o.focusY)
 if o.tint then f:SetTint(o.tint) end
 if o.sprite then f:SetSprite(o.sprite) elseif o.file then f:SetImage(o.file,o.sourceWidth,o.sourceHeight) end
 if ui._materials or o.materials then ui:BindMaterials(f,"Image",{icon=f.icon,mask=f.icon._lycheeMask},o.materials) end
 f:SetScript("OnSizeChanged",Fit)
 return f
end

local function DotColor(self,value)
 local c=Color(self._ui,value)
 if c==self.color then return false end
 self.color=c;VertexColor(self.fill,c)
 return true
end
function F.StatusDot(ui,parent,options)
 local o=options or H.empty
 local size=Measure(ui,o.size or "statusSize")
 local f=Frame(ui,parent,size,size)
 f._ui,f.color=ui,Color(ui,o.color or "muted")
 f.fill=f:CreateTexture(nil,"ARTWORK")
 f.fill:SetAllPoints(f);f.fill:SetTexture(ui._tokens.media.."circle.tga")
 VertexColor(f.fill,f.color)
 if ui._materials or o.materials then ui:BindMaterials(f,"StatusDot",{fill=f.fill},o.materials) end
 f.SetColor=DotColor
 return f
end
local function Status(self,color)
 if color then
  if not self.status then
   self.status=self._ui.C.StatusDot(self,{color=color})
   self.status:SetPoint("BOTTOMRIGHT")
  else self.status:SetColor(color);self.status:Show() end
 elseif self.status then self.status:Hide() end
end
local function Portrait(self,file,initials)
 local glyph=file and "" or initials or ""
 if self.file==file and glyph==self.initials then return false end
 self.file,self.initials=file,glyph
 self.image:SetImage(file)
 self._ui:SetText(self.label,glyph)
 self.back:SetShown(not file)
 return true
end
function F.Avatar(ui,parent,options)
 local o=options or H.empty
 local size=Measure(ui,o.size or "avatarSize")
 local f=Frame(ui,parent,size,size)
 f._ui=ui;f.back=f:CreateTexture(nil,"BACKGROUND")
 f.back:SetAllPoints(f);f.back:SetTexture(ui._tokens.media.."circle.tga")
 VertexColor(f.back,Color(ui,o.background or "primaryContainer"))
 f.label=ui.C.Text(f,"",o.font or "label",o.color or "text",size)
 f.label:SetWordWrap(false);f.label:SetJustifyH("CENTER");f.label:SetPoint("CENTER")
 f.image=ui.C.Image(f,{width=size,mask=ui._tokens.media.."mask-50.tga"})
 f.image:SetPoint("CENTER");f.SetPortrait,f.SetStatus=Portrait,Status
 f:SetPortrait(o.file,o.initials)
 if ui._materials or o.materials then ui:UnbindMaterials(f.image);ui:BindMaterials(f,"Avatar",{icon=f.image.icon,mask=f.image.icon._lycheeMask,back=f.back},o.materials) end
 if o.status then f:SetStatus(o.status) end
 return f
end

local function Annotation(self,name,point,value)
 local region=self[name]
 if value~=nil then
  if not region then
   region=self._ui.C.Text(self.image,"","caption","text")
   self._ui.C.DefaultFont(region,"caption","OUTLINE")
   region:SetShadowOffset(1,-1)
   local x=point:find("LEFT",1,true) and 2 or point:find("RIGHT",1,true) and -2 or 0
   local y=point:find("TOP",1,true) and -1 or point:find("BOTTOM",1,true) and 1 or 0
   region:SetPoint(point,x,y);self[name]=region
  end
  if region._annotationHidden then region:Show();region._annotationHidden=nil end
  self._ui:SetText(region,value)
 elseif region and not region._annotationHidden then region:Hide();region._annotationHidden=true;self._ui:SetText(region,"") end
end
local CountText=H.CountText
local function ActionCount(self,count)
 if self.count==count then return false end
 local label,text=self.quantity,CountText(count)
 if text and label and not label._annotationHidden then self._ui:SetText(label,text)
 else Annotation(self,"quantity",self._countPoint,text) end
 self.count=count
 return true
end
local function ActionBinding(self,binding)
 if self.binding==binding then return false end
 Annotation(self,"keycap",self._bindingPoint,binding)
 self.binding=binding
 return true
end
local function ActionBorder(self,border)
 local color=border and Color(self._ui,border) or self._border
 if self.color==color then return false end
 VertexColor(self.edge,color);self.color=color
 return true
end
local function ActionDisabled(self,disabled)
 local gray=disabled==true
 if self.disabled==gray then return false end
 local icon=self.image.icon
 self._ui.Client:Desaturate(icon,gray)
 icon:SetAlpha(gray and self._ui._tokens.disabledAlpha or 1)
 self.disabled=gray
 if self._lycheeSkin then L._MaterialState(self,gray and "disabled") end
 return true
end
local function ActionBadge(self,value,color,point)
 return H.ApplyBadge(self,self._ui,self.image,self.image,value,color,point,self._badgeColor,self._badgePoint)
end
local function ActionCooldown(self,start,duration,rate)
 if type(start)=="table" then return H.ApplyCooldownSpec(self,self._ui,self.image,start) end
 return H.ApplyCooldown(self,self._ui,self.image,start,duration,rate)
end
local function ActionClearCooldown(self)
 return H.ApplyCooldown(self,self._ui,self.image,nil)
end
local function ActionGlow(self,options)
 return H.ApplyGlow(self,self._ui,self,options,"slot")
end
local function ActionClearGlow(self)
 return H.ApplyGlow(self,self._ui,self,nil,"slot")
end
local function SetItem(self,file,count,binding,border,disabled,extras)
 if extras~=nil and type(extras)~="table" then error("invalid action slot options",2) end
 if not file then count,binding,border,disabled,extras=nil,nil,nil,nil,nil end
 local stack
 if self.count~=count then stack=H.CountText(count) end
 if extras then
  if extras.badge~=nil or extras.badgeColor~=nil or extras.badgePoint~=nil then
   H.ValidateBadge(self._ui,extras.badge,extras.badgeColor,extras.badgePoint)
  end
  if extras.cooldown~=nil then H.ValidateCooldownSpec(extras.cooldown) end
  if extras.glow~=nil then H.ValidateGlowSpec(extras.glow) end
 end
 local color=border and Color(self._ui,border) or self._border
 local gray=disabled==true
 if self.file==file and self.count==count and self.binding==binding and self.color==color and self.disabled==gray and
    not extras and not self._badgeMode and not self._cdActive and not (self._glow and self._glow.active) then
  return false
 end
 local changed=false
 if self.file~=file then
  local crop=self.crop
  Source(self.image,file,1,crop,1-crop,crop,1-crop)
  self.file=file;changed=true
 end
 if self.count~=count then
  Annotation(self,"quantity",self._countPoint,stack);self.count=count;changed=true
 end
 if self.binding~=binding then
  Annotation(self,"keycap",self._bindingPoint,binding);self.binding=binding;changed=true
 end
 if self.color~=color then VertexColor(self.edge,color);self.color=color;changed=true end
 if self.disabled~=gray then
  local icon=self.image.icon
  self._ui.Client:Desaturate(icon,gray)
  icon:SetAlpha(gray and self._ui._tokens.disabledAlpha or 1)
  self.disabled=gray;changed=true
  if self._lycheeSkin then L._MaterialState(self,gray and "disabled") end
 end
 if extras then
  if H.ApplyBadge(self,self._ui,self.image,self.image,extras.badge,extras.badgeColor,extras.badgePoint,self._badgeColor,self._badgePoint) then changed=true end
  if H.ApplyCooldownSpec(self,self._ui,self.image,extras.cooldown) then changed=true end
  if H.ApplyGlow(self,self._ui,self,extras.glow,"slot") then changed=true end
 elseif self._badgeMode or self._cdActive or self._glow and self._glow.active then
  if H.ClearLayers(self,self._ui) then changed=true end
 end
 return changed
end
local function ClearActionSlot(self)
 return SetItem(self,nil)
end
local function ReleaseActionSlot(self)
 if self._lycheeSkin then self._ui:UnbindMaterials(self) end
 SetItem(self,nil)
 H.ReleaseLayers(self,self._ui)
 self.released=true
 self._ui:_ReleaseColors(self)
end
-- Square slots have fixed geometry. A single white mask makes a tintable
-- silhouette, and distinct sublevels keep the interior above the edge.
local function Surface(f,layer,inset,path,color)
 local t=f:CreateTexture(nil,"BACKGROUND",nil,layer)
 t:SetDrawLayer("BACKGROUND",layer)
 t:SetPoint("TOPLEFT",inset,-inset);t:SetPoint("BOTTOMRIGHT",-inset,inset)
 if path then t:SetTexture(path) else t:SetColorTexture(1,1,1,1) end
 VertexColor(t,color)
 return t
end
function F.ActionSlot(ui,parent,options)
 local o=options or H.empty
 local size,inset=Measure(ui,o.size or "slotSize"),H.Gap(ui,o.inset or "slotBorder")
 local inner=H.Positive(size-2*inset)
 local crop=H.Gap(ui,o.crop or "iconCrop")
 if crop>=.5 then error("slot crop must be less than .5",2) end
 local f=Frame(ui,parent,size,size)
 f.crop=crop
 f._ui,f._border=ui,Color(ui,o.border or "outline")
 f._countPoint=H.Anchor(o.countPoint,"BOTTOMRIGHT")
 f._bindingPoint=H.Anchor(o.bindingPoint,"TOPLEFT")
 f._badgePoint=H.Anchor(o.badgePoint,"TOPRIGHT")
 f._badgeColor=o.badgeColor or "primary"
 f.color,f.disabled=f._border,false
 local radius=H.Gap(ui,o.radius or size*ui._tokens.iconRadius)
 f.radius=radius
 local mask=o.mask
 if not mask and radius>inset then mask=ui:GetMaskPath((radius-inset)/inner) end
 f.edge=Surface(f,-7,0,radius>0 and ui:GetMaskPath(radius/size),f.color)
 f.back=Surface(f,-6,inset,mask,Color(ui,o.background or "surfaceHigh"))
 f.image=ui.C.Image(f,{width=inner,mask=mask});f.image:SetPoint("CENTER")
 if ui._materials or o.materials then ui:UnbindMaterials(f.image);ui:BindMaterials(f,"ActionSlot",{icon=f.image.icon,mask=f.image.icon._lycheeMask,back=f.back,edge=f.edge},o.materials) end
 f.SetItem,f.SetCount,f.SetBinding=SetItem,ActionCount,ActionBinding
 f.SetBorder,f.SetDisabled=ActionBorder,ActionDisabled
 f.SetBadge,f.SetCooldown,f.ClearCooldown=ActionBadge,ActionCooldown,ActionClearCooldown
 f.SetGlow,f.ClearGlow,f.TriggerGlow=ActionGlow,ActionClearGlow,H.TriggerGlow
 f.Clear,f.Release=ClearActionSlot,ReleaseActionSlot
 if o.file then
  local extras=(o.badge~=nil or o.cooldown~=nil or o.glow~=nil) and o or nil
  f:SetItem(o.file,o.count,o.binding,nil,o.disabled,extras)
 else
  if o.badge~=nil then f:SetBadge(o.badge,o.badgeColor,o.badgePoint) end
  if o.cooldown~=nil then f:SetCooldown(o.cooldown) end
  if o.glow~=nil then f:SetGlow(o.glow) end
 end
 return f
end
